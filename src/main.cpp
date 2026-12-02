/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "ApplicationCatalog.h"
#include "AskClient.h"
#include "CoreFactProvider.h"
#include "FileBrowser.h"
#include "FileDetails.h"
#include "FileThumbnails.h"
#include "LauncherController.h"
#include "NotesDoor.h"
#include "PeopleClient.h"
#include "OmniResults.h"
#include "OpenWindows.h"
#include "ProductName.h"
#include "QuickNote.h"
#include "QuickSwitches.h"
#include "RecentUse.h"
#include "SavedSites.h"
#include "RunnerIdentity.h"
#include "TransferActivityBridge.h"

#include <KIO/ApplicationLauncherJob>
#include <KIO/CommandLauncherJob>
#include <KIO/OpenUrlJob>
#include <KLocalizedString>
#include <KRunner/RunnerManager>
#include <KService/KService>
#include <KShell>
#include <LayerShellQt/Window>
#include <Plasma/Theme>

#include <QCursor>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QElapsedTimer>
#include <QFile>
#include <QGuiApplication>
#include <QPalette>
#include <QLockFile>
#include <QLoggingCategory>
#include <QProcess>
#include <QQmlEngine>
#include <QQuickView>
#include <QScreen>
#include <QStandardPaths>
#include <QThread>
#include <QTime>
#include <QTimer>

#include <unistd.h>

#include <functional>
#include <memory>

namespace
{
constexpr auto ServiceName = "io.github.carlsonjm.Tettegouche";

QStringList applicationRunnerIds()
{
    QStringList ids;
    const auto metadata = KRunner::RunnerManager::runnerMetaDataList();
    for (const KPluginMetaData &plugin : metadata) {
        if (searchTier(plugin.pluginId()) < 3) {
            ids.append(plugin.pluginId());
        }
    }
    ids.removeDuplicates();
    return ids;
}

QScreen *preferredScreen()
{
    if (QScreen *screen = QGuiApplication::screenAt(QCursor::pos())) {
        return screen;
    }
    return QGuiApplication::primaryScreen();
}

void configureSurface(QQuickView *view, QScreen *screen)
{
    view->setScreen(screen);
    view->setColor(Qt::transparent);
    view->setResizeMode(QQuickView::SizeRootObjectToView);
    view->setGeometry(screen->geometry());

    auto *surface = LayerShellQt::Window::get(view);
    surface->setScreen(screen);
    // KWin types a layer surface by its scope, and one it does not know
    // becomes a normal window, which its open and close animation zooms from
    // four fifths with a fade and a blur. Search is one size where it rests
    // from its first frame, so it asks as a utility surface, which no such
    // animation takes.
    surface->setScope(QStringLiteral("utility"));
    // Top, not overlay: KWin keeps the on-screen keyboard in the overlay layer,
    // and a later overlay surface stacks above it and takes every touch meant
    // for the keys. Opening activates the launcher, which takes a full-screen
    // window out of the layer above, so nothing covers the search either.
    surface->setLayer(LayerShellQt::Window::LayerTop);
    LayerShellQt::Window::Anchors anchors;
    anchors.setFlag(LayerShellQt::Window::AnchorTop);
    anchors.setFlag(LayerShellQt::Window::AnchorBottom);
    anchors.setFlag(LayerShellQt::Window::AnchorLeft);
    anchors.setFlag(LayerShellQt::Window::AnchorRight);
    surface->setAnchors(anchors);
    surface->setDesiredSize(QSize(0, 0));
    surface->setExclusiveZone(-1);
    surface->setKeyboardInteractivity(
        LayerShellQt::Window::KeyboardInteractivityExclusive);
    surface->setActivateOnShow(true);
}
}

// org.freedesktop.FileManager1, which a desktop asks to show folders and
// files, as in another application's "Show in folder". Each request goes to
// answer by the name of the launcher's own method for it.
class FileManagerService final : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.FileManager1")
public:
    using Answer = std::function<void(const QString &method, const QStringList &locations)>;
    explicit FileManagerService(Answer answer, QObject *parent = nullptr)
        : QObject(parent), m_answer(std::move(answer)) {}
public Q_SLOTS:
    Q_SCRIPTABLE void ShowFolders(const QStringList &uris, const QString &) { m_answer(QStringLiteral("showFolders"), uris); }
    Q_SCRIPTABLE void ShowItems(const QStringList &uris, const QString &) { m_answer(QStringLiteral("revealItems"), uris); }
    Q_SCRIPTABLE void ShowItemProperties(const QStringList &uris, const QString &) { m_answer(QStringLiteral("showItemProperties"), uris); }
private:
    Answer m_answer;
};

// The palette call Plasma makes when a look or its colour changes passes by a
// program that names its own scheme, as Search does with the Plasma style's
// colours, so a new colour would show only once Search started again. On that
// call Search hands the change on itself: the Plasma style rereads its colours
// and says so, and the palette that follows it is set again.
class StyleColours final : public QObject
{
    Q_OBJECT
public:
    explicit StyleColours(QObject *parent)
        : QObject(parent)
    {
        QDBusConnection::sessionBus().connect(QString(), QStringLiteral("/KGlobalSettings"), QStringLiteral("org.kde.KGlobalSettings"),
                                              QStringLiteral("notifyChange"), this, SLOT(notifyChange(int, int)));
    }

public Q_SLOTS:
    void notifyChange(int type, int)
    {
        // KGlobalSettings' PaletteChanged; a program that names no scheme of
        // its own has already been told.
        if (type != 0 || qApp->property("KDE_COLOR_SCHEME_PATH").toString().isEmpty()) {
            return;
        }
        QEvent change(QEvent::ApplicationPaletteChange);
        QCoreApplication::sendEvent(qApp, &change);
    }
};

namespace
{
// Asks the running launcher; false when it did not answer.
bool launcherCall(const QString &method, const QVariantList &arguments)
{
    QDBusMessage request = QDBusMessage::createMethodCall(
        QString::fromLatin1(ServiceName), QStringLiteral("/Launcher"),
        QString::fromLatin1(ServiceName), method);
    request.setArguments(arguments);
    return QDBusConnection::sessionBus().call(request, QDBus::Block, 1000).type() != QDBusMessage::ErrorMessage;
}

// Another process holds the launcher's lock. One still starting holds it
// before its name is on the bus, and one leaving lets go of it as its name
// goes, so this asks until the launcher answers or the lock is free, for a
// few seconds at most. True when the lock was taken and this process is now
// the launcher.
bool forwardOrTakeOver(QLockFile &lock, const QString &method, const QVariantList &request)
{
    QElapsedTimer waited;
    waited.start();
    while (waited.elapsed() < 10000) {
        if (launcherCall(method, request)) return false;
        if (lock.tryLock(0)) return true;
        QThread::msleep(100);
    }
    return false;
}

// The words after a flag such as --modes=apps,files, in order.
QStringList listAfter(const QStringList &arguments, const QString &flag)
{
    for (const QString &argument : arguments) {
        if (argument.startsWith(flag))
            return argument.mid(flag.size()).split(QLatin1Char(','), Qt::SkipEmptyParts);
    }
    return {};
}

// The widget's settings among a launcher's arguments, which it compares with
// the widget's own when it is asked to leave for them.
QStringList settingsIn(const QStringList &arguments)
{
    const QStringList settings{QStringLiteral("--standalone"), QStringLiteral("--no-recent"),
                               QStringLiteral("--no-recent-apps"), QStringLiteral("--no-recent-files"),
                               QStringLiteral("--no-notes"), QStringLiteral("--no-notes-pill"),
                               QStringLiteral("--no-notes-results"),
                               QStringLiteral("--no-helpers-pill"), QStringLiteral("--people-pill"),
                               QStringLiteral("--no-files-pill"), QStringLiteral("--compact"),
                               QStringLiteral("--no-favorites"), QStringLiteral("--no-shelves")};
    QStringList given;
    for (const QString &argument : arguments) {
        if ((settings.contains(argument) || argument.startsWith(QLatin1String("--quick-actions="))
                || argument.startsWith(QLatin1String("--modes=")) || argument.startsWith(QLatin1String("--sections=")))
                && !given.contains(argument))
            given.append(argument);
    }
    return given;
}

// Started by D-Bus as the file manager while a launcher already runs: each
// request goes on to it, and this process leaves once nothing has come for a
// few seconds. A launcher that left meanwhile is started again for the request.
int answerForRunningLauncher(QGuiApplication &application)
{
    QTimer idle;
    idle.setSingleShot(true);
    idle.setInterval(3000);
    QObject::connect(&idle, &QTimer::timeout, &application, &QCoreApplication::quit);
    FileManagerService service([&idle](const QString &method, const QStringList &locations) {
        idle.start();
        if (launcherCall(method, {locations}) || locations.isEmpty()) return;
        QStringList arguments;
        if (method == QLatin1String("showFolders")) arguments = {QStringLiteral("--folder"), locations.first()};
        else if (method == QLatin1String("showItemProperties")) arguments = {QStringLiteral("--properties"), locations.first()};
        else arguments = QStringList{QStringLiteral("--reveal")} + locations;
        QProcess::startDetached(QCoreApplication::applicationFilePath(), arguments);
    });
    auto session = QDBusConnection::sessionBus();
    session.registerObject(QStringLiteral("/org/freedesktop/FileManager1"), &service, QDBusConnection::ExportScriptableSlots);
    if (!session.registerService(QStringLiteral("org.freedesktop.FileManager1"))) return 1;
    idle.start();
    return application.exec();
}
}

int main(int argc, char **argv)
{
    // How long Search takes to open, from the start of the process: one line
    // in the journal for each step, so a slower start can be traced.
    QElapsedTimer started;
    started.start();
    {
        // And how long the process ran before main: loading its libraries.
        QFile stat(QStringLiteral("/proc/self/stat")), uptime(QStringLiteral("/proc/uptime"));
        if (stat.open(QIODevice::ReadOnly) && uptime.open(QIODevice::ReadOnly)) {
            const QByteArray line = stat.readAll();
            const QList<QByteArray> fields = line.mid(line.lastIndexOf(')') + 2).split(' ');
            const double since = uptime.readAll().split(' ').value(0).toDouble();
            const long ticks = sysconf(_SC_CLK_TCK);
            if (fields.size() > 19 && ticks > 0)
                qInfo("tettegouche startup: %.0f ms before main",
                      (since - fields.at(19).toDouble() / ticks) * 1000.0);
        }
    }
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", QByteArrayLiteral("wayland"));
    }

    // KIO's file worker runs in this process and writes a debug line for each
    // file it copies, which on a large copy floods the system journal. Its
    // debug output stays off unless QT_LOGGING_RULES asks for it.
    QLoggingCategory::setFilterRules(QStringLiteral("kf.kio.*.debug=false"));
    QGuiApplication application(argc, argv);
    // The launcher's words, in C++ and in QML through KI18n, come from this catalog.
    KLocalizedString::setApplicationDomain(QByteArrayLiteral("tettegouche"));
    application.setApplicationName(QStringLiteral("tettegouche"));
    application.setDesktopFileName(
        QStringLiteral("io.github.carlsonjm.Tettegouche"));
    application.setOrganizationDomain(QStringLiteral("github.com/carlsonjm"));
    application.setQuitOnLastWindowClosed(false); // a hidden Files job still owns this process
    // Search and Files are Plasma surfaces: while the Plasma style brings
    // colours of its own, they paint in those rather than the programs'
    // scheme, and name them as their scheme so Files' title bar matches.
    Plasma::Theme surfaces;
    const auto followSurfaces = [&surfaces] {
        const QString colors = QStandardPaths::locate(QStandardPaths::GenericDataLocation,
                                                      QStringLiteral("plasma/desktoptheme/%1/colors").arg(surfaces.themeName()));
        const bool had = qApp->property("KDE_COLOR_SCHEME_PATH").isValid();
        if (colors.isEmpty()) {
            if (had) {
                qApp->setProperty("KDE_COLOR_SCHEME_PATH", QVariant());
                QGuiApplication::setPalette(QPalette());
            }
            return;
        }
        qApp->setProperty("KDE_COLOR_SCHEME_PATH", colors);
        QGuiApplication::setPalette(surfaces.palette());
    };
    followSurfaces();
    QObject::connect(&surfaces, &Plasma::Theme::themeChanged, &application, followSurfaces);
    new StyleColours(&application);
    const QStringList arguments = application.arguments();
    const auto valueAfter = [&arguments](const QString &flag) {
        const int index = arguments.indexOf(flag);
        return index >= 0 ? arguments.value(index + 1) : QString();
    };
    const QString showFile = valueAfter(QStringLiteral("--show-file"));
    const QString drawer = valueAfter(QStringLiteral("--drawer"));
    // Typed in Kadunce's Spread: Search opens with it in the field.
    const QString typed = valueAfter(QStringLiteral("--typed"));
    // A folder another application asks to open, and the items it asks to
    // show, all given after --reveal, or whose Properties it asks for.
    const QString folder = valueAfter(QStringLiteral("--folder"));
    // Files' own entry with no folder given, as a pinned Files on the dock
    // starts it: Files in its own window rather than Search.
    const bool filesWindow = arguments.contains(QStringLiteral("--folder")) && folder.isEmpty();
    // A drive by its device identifier, to open in Files.
    const QString drive = valueAfter(QStringLiteral("--drive"));
    const QString properties = valueAfter(QStringLiteral("--properties"));
    const int revealIndex = arguments.indexOf(QStringLiteral("--reveal"));
    QStringList reveal = revealIndex >= 0 ? arguments.mid(revealIndex + 1) : QStringList();
    reveal.removeIf([](const QString &argument) { return argument.startsWith(QLatin1String("--")); });
    // Opened by Search's key rather than its button: ready to type.
    const bool toType = arguments.contains(QStringLiteral("--type"));
    // Started by D-Bus to answer as the file manager.
    const bool fileManager = arguments.contains(QStringLiteral("--file-manager"));
    // Started as Plasma starts, to wait hidden for the first touch.
    const bool ready = arguments.contains(QStringLiteral("--ready"));

    const QByteArray runtime = qgetenv("XDG_RUNTIME_DIR");
    QLockFile instanceLock(QString::fromLocal8Bit(runtime)
                           + QStringLiteral("/tettegouche.lock"));
    instanceLock.setStaleLockTime(0);
    if (!instanceLock.tryLock()) {
        if (fileManager) return answerForRunningLauncher(application);
        // One already runs, or is on its way: it is the one kept ready.
        if (ready) return 0;
        QString method = toType ? QStringLiteral("toggleToType") : QStringLiteral("toggle");
        QVariantList request;
        if (!showFile.isEmpty()) { method = QStringLiteral("showFile"); request = {showFile}; }
        else if (!folder.isEmpty()) { method = QStringLiteral("showFolder"); request = {folder}; }
        else if (filesWindow) method = QStringLiteral("openFilesWindow");
        else if (!drive.isEmpty()) { method = QStringLiteral("showDrive"); request = {drive}; }
        else if (!reveal.isEmpty()) { method = QStringLiteral("revealItems"); request = {reveal}; }
        else if (!properties.isEmpty()) { method = QStringLiteral("showItemProperties"); request = {QStringList{properties}}; }
        else if (!drawer.isEmpty()) { method = QStringLiteral("openDrawer"); request = {drawer}; }
        else if (!typed.isEmpty()) { method = QStringLiteral("typeToSearch"); request = {typed}; }
        // This forwarding process exits once its request is delivered: it
        // waits for delivery, not an asynchronous call whose connection may
        // disappear before dispatch. A launcher on its way out lets go of the
        // lock; this process then takes its place.
        if (!forwardOrTakeOver(instanceLock, method, request)) return 0;
    }

    const QStringList runners = applicationRunnerIds();
    if (runners.isEmpty()) {
        qCritical("The installed-application search provider is unavailable.");
        return 2;
    }

    KRunner::RunnerManager runnerManager;
    runnerManager.setAllowedRunners(runners);
    OmniResults results;
    results.setRunnerManager(&runnerManager);
    results.setLimit(0);
    ApplicationCatalog catalog;
    catalog.setUseReader(&RecentUse::readApplicationUse);
    FileDevices fileDevices;
    // Search's Files and each Files window's own are set up alike.
    const auto prepareFiles = [&fileDevices](FileBrowser &files) {
        files.setDevices(&fileDevices);
        files.setThumbnailSource([](const QString &path, const QString &mimeType, qint64 modified) {
            return FileThumbnails::covers(mimeType) ? FileThumbnails::source(path, mimeType, modified) : QString();
        });
        files.setDetailReader(readMediaDetails);
    };
    FileBrowser fileBrowser;
    prepareFiles(fileBrowser);
    const bool guestAllowed =
        !application.arguments().contains(QStringLiteral("--standalone"));

    QScreen *screen = preferredScreen();
    if (!screen) {
        return 1;
    }

    QQuickView view;
    view.setTitle(tettegouche::productName());
    view.engine()->addImageProvider(QStringLiteral("thumbnail"), new FileThumbnails);
    configureSurface(&view, screen);
    LauncherController controller(&view, &runnerManager, &results, &catalog,
                                  guestAllowed);
    controller.setStartedWith(settingsIn(arguments));
    controller.setFileBrowser(&fileBrowser);
    // Where Kadunce does not say what is open, Plasma's window list does.
    OpenWindows openWindows(OpenWindows::plasmaWindowList(view.engine()));
    controller.setOpenWindows(&openWindows);
    // Recent apps and recent files each have a setting; with both off,
    // nothing used lately is read or offered.
    const bool recentApps = !application.arguments().contains(QStringLiteral("--no-recent"))
        && !application.arguments().contains(QStringLiteral("--no-recent-apps"));
    const bool recentFiles = !application.arguments().contains(QStringLiteral("--no-recent"))
        && !application.arguments().contains(QStringLiteral("--no-recent-files"));
    const bool offerRecent = recentApps || recentFiles;
    RecentUse recent;
    recent.setOffered(recentApps, recentFiles);
    recent.setThumbnails([](const QString &path, const QString &mimeType, qint64 modified) {
        return FileThumbnails::covers(mimeType) ? FileThumbnails::source(path, mimeType, modified) : QString();
    });
    if (offerRecent) controller.setRecentUse(&recent);
    // With the setting off, the Notes door is never offered.
    const bool offerNotes = !application.arguments().contains(QStringLiteral("--no-notes"));
    NotesDoor notes;
    if (offerNotes) controller.setNotesDoor(&notes);
    // Notes found by their words are listed among the results, as Gooseberry
    // answers, while Notes is offered and that is not left out on its own.
    // The Notes mode and the quick note stay either way.
    results.setNotesOffered(offerNotes && !application.arguments().contains(QStringLiteral("--no-notes-results")));
    // Split Rock's Core, where it is installed: its facts and its upkeep
    // cards are found by their words, and Core opens the card.
    CoreFactProvider core(QDBusConnection::sessionBus());
    // Split Rock's Ask, where installed, answers a question typed under the
    // Helpers chip, which is then named Ask.
    AskClient ask(QDBusConnection::sessionBus());
    // People, offered only while a people provider is installed.
    PeopleClient people;
    results.setCoreFacts([&core] { return core.facts(); }, [&core](const QString &topic) { core.open(topic); });
    results.setCoreActions([&core] { return core.actions(); },
                           [&core](const QString &id, const QString &query) { core.openAction(id, query); });
    QObject::connect(&core, &CoreFactProvider::actionsChanged, &results, &OmniResults::helpersChanged);
    // Layouts joins the Helpers behind More while Core keeps layouts.
    QObject::connect(&core, &CoreFactProvider::layoutsChanged, &results, &OmniResults::helpersChanged);
    // Core's saved layouts: Layouts opens its island in the band, through
    // the widget there, and Search closes; a layout found by name opens.
    results.setCoreLayouts([&core] { return core.keepsLayouts(); }, [&core] { return core.layouts(); },
                           [&controller] { controller.requestIsland(QStringLiteral("layouts")); },
                           [&core](const QString &id) { core.openLayout(id); });
    // Quick actions, the last Helper, opens its island in the band through
    // the widget there, as Layouts does, and Search closes; found by its
    // words it does the same, never a settings window.
    results.setQuickActionsIsland([&controller] { controller.requestIsland(QStringLiteral("quickActions")); });
    // Apps found by the names Windows gives its own tools, such as Task
    // Manager, where they are installed.
    results.setApplications([](const QString &name) {
        const auto service = KService::serviceByDesktopName(name);
        if (!service || service->noDisplay()) return QVariantMap();
        return QVariantMap{{QStringLiteral("id"), service->storageId()}, {QStringLiteral("name"), service->name()},
                           {QStringLiteral("icon"), service->icon()}, {QStringLiteral("description"), service->genericName()}};
    }, [](const QString &id) {
        const auto service = KService::serviceByStorageId(id);
        if (!service) return false;
        (new KIO::ApplicationLauncherJob(service))->start();
        return true;
    });
    // Where Core removes apps, an application's Uninstall goes to it.
    catalog.setRemover([&core] { return core.removesApps(); },
                       [&core](const QString &id, const QString &name) { core.removeApp(id, name); });
    // The quick note itself, written in Search's window and kept by the notes
    // application; asked for only while Notes is offered.
    std::unique_ptr<QuickNote> quickNote;
    if (offerNotes) quickNote = std::make_unique<QuickNote>();
    // A note handed from Notes to the notes application's card leads back to
    // Notes from there, at the size Notes had.
    if (quickNote) {
        QObject::connect(quickNote.get(), &QuickNote::backRequested, &controller,
                         [&controller] { controller.openDrawer(QStringLiteral("notes-back")); });
    }
    // The switches a quick action sets: Do not disturb and Bluetooth.
    QuickSwitches quickSwitches;
    // Quick actions as the setting has them: "off", or any of "among",
    // "open", "atHH:mm" and "no" with an action's name.
    QStringList quickSettings;
    for (const QString &argument : arguments) {
        if (argument.startsWith(QLatin1String("--quick-actions=")))
            quickSettings = argument.mid(16).split(QLatin1Char(','), Qt::SkipEmptyParts);
    }
    QStringList quickActionsLeftOut;
    for (const QString &word : std::as_const(quickSettings)) {
        if (word.startsWith(QLatin1String("at"))) {
            controller.setQuickReminderTime(QTime::fromString(word.mid(2), QStringLiteral("HH:mm")));
        } else if (word.startsWith(QLatin1String("no")) && word.size() > 2) {
            // "noKeepAwake" leaves out the action the row calls "keepAwake".
            quickActionsLeftOut << word.at(2).toLower() + word.mid(3);
        }
    }
    QObject::connect(&application, &QGuiApplication::lastWindowClosed,
                     &controller, &LauncherController::close);
    const auto openFrom = [&controller](FileBrowser *files) {
        QObject::connect(files, &FileBrowser::openRequested, &controller, [files, &controller](const QUrl &url) {
            auto *job = new KIO::OpenUrlJob(url);
            job->setRunExecutables(false);
            job->setShowOpenOrExecuteDialog(false);
            QObject::connect(job, &KJob::result, files, [files, &controller](KJob *completed) {
                const QString error = completed->error() ? completed->errorString() : QString();
                files->finishOpen(error);
                if (!completed->error()) controller.finishLaunch();
            });
            job->start();
        });
        QObject::connect(files, &FileBrowser::openWithRequested, &controller,
                         [files, &controller](const QUrl &url, const QString &applicationId) {
            auto *job = new KIO::ApplicationLauncherJob(KService::serviceByStorageId(applicationId));
            job->setUrls({url});
            QObject::connect(job, &KJob::result, files, [files, &controller](KJob *completed) {
                const QString error = completed->error() ? completed->errorString() : QString();
                files->finishOpen(error);
                if (!completed->error()) controller.finishLaunch();
            });
            job->start();
        });
    };
    openFrom(&fileBrowser);
    // The web browser's favorites and shelves, each section unless its
    // setting is off; with both off the browser's file is never read.
    const bool savedFavorites = !application.arguments().contains(QStringLiteral("--no-favorites"));
    const bool savedShelves = !application.arguments().contains(QStringLiteral("--no-shelves"));
    std::unique_ptr<SavedSites> savedSites;
    if (savedFavorites || savedShelves) {
        savedSites = std::make_unique<SavedSites>();
        savedSites->setOpener([](const QString &applicationId, const QStringList &urls, const QString &group) {
            const KService::Ptr browser = KService::serviceByStorageId(applicationId);
            if (!browser) return false;
            if (group.isEmpty()) {
                // One site, as any address handed to the browser.
                auto *job = new KIO::ApplicationLauncherJob(browser);
                job->setUrls({QUrl(urls.constFirst())});
                job->start();
                return true;
            }
            // Several, as one group: the browser's own launcher, never a
            // shell, found on the path or else as its desktop file starts it.
            QString program = QStandardPaths::findExecutable(QStringLiteral("output-browser-gecko"));
            if (program.isEmpty()) {
                const QStringList words = KShell::splitArgs(browser->exec());
                if (!words.isEmpty()) program = words.constFirst();
            }
            if (program.isEmpty()) return false;
            // Launched as a job, the browser carries Search's activation
            // token, so it comes forward with the group.
            auto *job = new KIO::CommandLauncherJob(program, QStringList{QStringLiteral("--group"), group} + urls);
            job->setDesktopName(browser->desktopEntryName());
            job->start();
            return true;
        });
    }
    view.setInitialProperties({
        {QStringLiteral("fileBrowser"), QVariant::fromValue(static_cast<QObject *>(&fileBrowser))},
        {QStringLiteral("launcherController"),
         QVariant::fromValue(static_cast<QObject *>(&controller))},
        {QStringLiteral("searchResults"),
         QVariant::fromValue(static_cast<QObject *>(&results))},
        {QStringLiteral("applicationCatalog"),
         QVariant::fromValue(static_cast<QObject *>(&catalog))},
        // What is not offered is passed as null; an empty QVariant would
        // reach QML as undefined, which its "!== null" checks let through.
        {QStringLiteral("recentUse"), QVariant::fromValue<QObject *>(offerRecent ? &recent : nullptr)},
        // Which sections the first screen shows, and so how tall it rests.
        {QStringLiteral("recentApps"), recentApps},
        {QStringLiteral("recentFiles"), recentFiles},
        // The browser's saved sites, where it is installed and either section is on.
        {QStringLiteral("savedSites"), QVariant::fromValue<QObject *>(savedSites.get())},
        {QStringLiteral("savedFavorites"), savedFavorites},
        {QStringLiteral("savedShelves"), savedShelves},
        {QStringLiteral("notesDoor"), QVariant::fromValue<QObject *>(offerNotes ? &notes : nullptr)},
        // The Notes pill can be left off the first screen on its own.
        {QStringLiteral("notesPillShown"),
         !application.arguments().contains(QStringLiteral("--no-notes-pill"))},
        // So can the Helpers pill.
        {QStringLiteral("helpersPillShown"),
         !application.arguments().contains(QStringLiteral("--no-helpers-pill"))},
        // The People pill shows only once it is turned on.
        {QStringLiteral("peoplePillShown"),
         application.arguments().contains(QStringLiteral("--people-pill"))},
        // The Files mode can be left off the row too, where a file browser is.
        {QStringLiteral("filesPillShown"),
         !application.arguments().contains(QStringLiteral("--no-files-pill"))},
        // The order of the modes and of the sections, as Settings gives them.
        {QStringLiteral("modeOrder"), listAfter(application.arguments(), QStringLiteral("--modes="))},
        {QStringLiteral("sectionOrder"), listAfter(application.arguments(), QStringLiteral("--sections="))},
        // Past its largest size, Search rests compact rather than tall.
        {QStringLiteral("whenFull"),
         application.arguments().contains(QStringLiteral("--compact")) ? QStringLiteral("compact") : QStringLiteral("tall")},
        {QStringLiteral("quickNote"), QVariant::fromValue<QObject *>(quickNote.get())},
        {QStringLiteral("quickSwitches"), QVariant::fromValue<QObject *>(&quickSwitches)},
        {QStringLiteral("quickActionsOffered"), !quickSettings.contains(QStringLiteral("off"))},
        {QStringLiteral("quickActionsAmong"), quickSettings.contains(QStringLiteral("among"))},
        {QStringLiteral("quickSwitchesOpenPage"), quickSettings.contains(QStringLiteral("open"))},
        {QStringLiteral("quickActionsLeftOut"), quickActionsLeftOut},
        {QStringLiteral("askClient"), QVariant::fromValue<QObject *>(&ask)},
        {QStringLiteral("peopleClient"), QVariant::fromValue<QObject *>(&people)},
    });
    const qint64 beforeQml = started.elapsed();
    view.setSource(QUrl(QStringLiteral("qrc:/qml/Launcher.qml")));
    if (view.status() == QQuickView::Error) {
        return 3;
    }
    qInfo("tettegouche startup: set up %lld ms, Search made %lld ms, at %lld ms",
          beforeQml, started.elapsed() - beforeQml, started.elapsed());
    QObject::connect(&view, &QQuickWindow::frameSwapped, &view, [&started] {
        static bool first = true;
        if (!first) return;
        first = false;
        qInfo("tettegouche startup: first frame at %lld ms", started.elapsed());
    }, Qt::QueuedConnection);

    QDBusConnection session = QDBusConnection::sessionBus();
    TransferActivityBridge activities(&fileBrowser);
    // Each Files window has a Files of its own, whose copies Ambient hears of
    // too.
    controller.setFileBrowserMaker([&prepareFiles, &openFrom, &activities] {
        auto files = std::make_unique<FileBrowser>();
        prepareFiles(*files);
        openFrom(files.get());
        activities.add(files.get());
        return files;
    });
    session.registerObject(QStringLiteral("/Activities"), &activities,
                           QDBusConnection::ExportAllSlots | QDBusConnection::ExportAllSignals);
    session.registerObject(QStringLiteral("/Launcher"), &controller,
                           QDBusConnection::ExportScriptableSlots | QDBusConnection::ExportScriptableSignals);
    QObject::connect(&view, &QWindow::visibleChanged, &controller, &LauncherController::shown);
    QObject::connect(&view, &QWindow::visibleChanged, &controller, [&controller](bool visible) {
        if (visible) controller.repeatShowing();
    });
    session.registerService(QString::fromLatin1(ServiceName));
    // Answering as the file manager is switched on by pointing D-Bus at this
    // launcher; a launcher started any other way leaves it to whoever answers
    // now.
    FileManagerService fileManagerService([&controller](const QString &method, const QStringList &locations) {
        if (method == QLatin1String("showFolders")) controller.showFolders(locations);
        else if (method == QLatin1String("revealItems")) controller.revealItems(locations);
        else if (method == QLatin1String("showItemProperties")) controller.showItemProperties(locations);
    });
    if (fileManager) {
        session.registerObject(QStringLiteral("/org/freedesktop/FileManager1"), &fileManagerService,
                               QDBusConnection::ExportScriptableSlots);
        session.registerService(QStringLiteral("org.freedesktop.FileManager1"));
        QTimer::singleShot(5000, &controller, &LauncherController::leaveIfUnused);
    }

    QTimer::singleShot(0, &controller, [&controller, showFile, drawer, folder, filesWindow, drive, reveal, properties, fileManager, toType, typed, ready] {
        if (!showFile.isEmpty()) controller.showFile(showFile);
        else if (!folder.isEmpty()) controller.showFolder(folder);
        else if (filesWindow) controller.openFilesWindow();
        else if (!drive.isEmpty()) controller.showDrive(drive);
        else if (!reveal.isEmpty()) controller.revealItems(reveal);
        else if (!properties.isEmpty()) controller.showItemProperties({properties});
        else if (!drawer.isEmpty()) controller.openDrawer(drawer);
        else if (!typed.isEmpty()) controller.typeToSearch(typed);
        else if (toType) controller.toggleToType();
        else if (ready) controller.warmUp();
        else if (!fileManager) controller.open();
    });
    const int result = application.exec();
    view.setSource(QUrl());
    return result;
}

#include "main.moc"
