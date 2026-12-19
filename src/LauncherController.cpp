/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "LauncherController.h"
#include "QuickActions.h"

#include "ApplicationCatalog.h"
#include "DockBand.h"
#include "FileBrowser.h"
#include "KadunceClient.h"
#include "NotesDoor.h"
#include "OmniResults.h"
#include "OpenWindows.h"
#include "RecentUse.h"
#include "RunnerIdentity.h"

#include <KIO/ApplicationLauncherJob>
#include <KIO/CommandLauncherJob>
#include <KLocalizedString>
#include <KConfigGroup>
#include <KRunner/ResultsModel>
#include <KRunner/RunnerManager>
#include <KService/KApplicationTrader>
#include <KService/KService>
#include <KSharedConfig>
#include <KShell>
#include <KUrlMimeData>
#include <LayerShellQt/Window>

#include <QClipboard>
#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusError>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusReply>
#include <QDBusServiceWatcher>
#include <QDesktopServices>
#include <QDir>
#include <QDrag>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QInputMethod>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMimeData>
#include <QMimeDatabase>
#include <QProcess>
#include <QQuickItem>
#include <QQuickView>
#include <QRegularExpression>
#include <QRegion>
#include <QScreen>
#include <QUrlQuery>
#include <QUuid>

#include <algorithm>
#include <utility>

namespace
{
// How long Search waits on Kadunce's answer to its guest before it shows on
// its own. Kadunce answers from KWin, which a busy moment can hold up.
constexpr int GuestWait = 500;

QDBusMessage bottomSurfaceMethod(const QString &method)
{
    return QDBusMessage::createMethodCall(
        QStringLiteral("co.goodinput.BottomSurface"), QStringLiteral("/BottomSurface"),
        QStringLiteral("co.goodinput.BottomSurface"), method);
}
}

LauncherController::LauncherController(QQuickView *view,
                                       KRunner::RunnerManager *runnerManager,
                                       OmniResults *results,
                                       ApplicationCatalog *catalog,
                                       bool guestAllowed,
                                       QObject *parent)
    : QObject(parent)
    , m_view(view)
    , m_screen(view->screen())
    , m_runnerManager(runnerManager)
    , m_results(results)
    , m_catalog(catalog)
    , m_shares(QDBusConnection::sessionBus())
    , m_guestAllowed(guestAllowed)
{
    setProgram(QCoreApplication::applicationFilePath());
    // In Spread, what Search starts may come forward as a window already open,
    // on this display or another, and no new window ever arrives for Kadunce
    // to hand Search's card to. Another window taking the keys while that
    // start waits is the start done: Search goes, as it does once it lands.
    connect(m_view, &QWindow::activeChanged, this, [this] {
        if (m_view->isActive() || !m_guestMode || m_launchToken.isEmpty()) return;
        QTimer::singleShot(700, this, [this, token = m_launchToken] {
            if (!m_guestMode || m_view->isActive() || m_launchToken != token) return;
            cancelGuestApplicationLaunch();
            Q_EMIT guestLaunchElsewhere();
        });
    });
    connect(&m_related, &RelatedInfo::changed, this, [this]() { ++m_relatedRevision; Q_EMIT relatedChanged(); });
    m_lateQuit.setSingleShot(true);
    m_lateQuit.setInterval(1000);
    connect(&m_lateQuit, &QTimer::timeout, qApp, &QCoreApplication::quit);
    m_release.setSingleShot(true);
    m_release.setInterval(10 * 60 * 1000);
    connect(&m_release, &QTimer::timeout, this, [this] {
        if (!m_view->isVisible()) m_view->releaseResources();
    });
    // Search hidden by any way but close, as a launch does, while an
    // application waits for a file: it is told nothing was chosen.
    connect(m_view, &QWindow::visibleChanged, this, [this](bool visible) {
        if (!visible && !m_opening && !m_pick.isEmpty()) endPick(1);
    });
    m_guestWait.setSingleShot(true);
    m_guestWait.setInterval(GuestWait);
    connect(&m_guestWait, &QTimer::timeout, this, [this] {
        if (m_opening) present();
    });
    auto bus = QDBusConnection::sessionBus();
    Kadunce::follow(QStringLiteral("workspaceContextChanged"), this, SLOT(workspaceUpdated()));
    Kadunce::follow(QStringLiteral("bridgeUnavailable"), this, SLOT(bridgeLost()));
    bus.connect(QStringLiteral("co.goodinput.BottomSurface"), QStringLiteral("/BottomSurface"),
                QStringLiteral("co.goodinput.BottomSurface"), QStringLiteral("pinnedApplicationsChanged"),
                this, SLOT(askPinned()));
    bus.connect(QStringLiteral("co.goodinput.BottomSurface"), QStringLiteral("/BottomSurface"),
                QStringLiteral("co.goodinput.BottomSurface"), QStringLiteral("dockExtentChanged"),
                this, SLOT(dockExtentUpdated()));
    bus.connect(QStringLiteral("co.goodinput.ContextBar"), QStringLiteral("/ContextBar"),
                QStringLiteral("co.goodinput.ContextBar"), QStringLiteral("clockExtentChanged"),
                this, SLOT(contextBarUpdated()));
    auto *owner = new QDBusServiceWatcher(Kadunce::service(), bus,
        QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(owner, &QDBusServiceWatcher::serviceOwnerChanged, this,
            [this]() { bridgeLost(); });
    // Every display, those plugged in later included.
    for (QScreen *screen : QGuiApplication::screens()) watchScreen(screen);
    connect(qGuiApp, &QGuiApplication::screenAdded, this, &LauncherController::watchScreen);
    // Read before the first open, so that open is drawn above the dock.
    readDockBand();
}

LauncherController::~LauncherController() = default;

void LauncherController::watchScreen(QScreen *screen)
{
    const auto boundsChanged = [this, screen] {
        if (screen != placedScreen()) return;
        const bool expanded = m_requestedExpanded;
        const bool chosen = m_expansionChosen;
        endGuestLease();
        m_requestedExpanded = expanded;
        m_expansionChosen = chosen;
        m_drawerExpanded = expanded && (chosen || tabletSurface());
        m_view->setGeometry(screen->geometry());
        readDockBand();
        Q_EMIT guestChanged();
    };
    connect(screen, &QScreen::geometryChanged, this, boundsChanged);
    connect(screen, &QScreen::availableGeometryChanged, this, boundsChanged);
}

bool LauncherController::catalogPinned(int row) const
{
    return m_catalog && m_pinned.contains(m_catalog->applicationId(row));
}

void LauncherController::pinCatalog(int row, bool pin)
{
    const QString id = m_catalog ? m_catalog->applicationId(row) : QString();
    if (id.isEmpty() || !m_dockPresent) return;
    QDBusMessage request = bottomSurfaceMethod(pin ? QStringLiteral("pinApplication") : QStringLiteral("unpinApplication"));
    request << id;
    QDBusConnection::sessionBus().asyncCall(request, 500);
    if (pin) m_pinned.insert(id);
    else m_pinned.remove(id);
    if (m_recent) m_recent->refilter();
    Q_EMIT pinnedChanged();
}

QString LauncherController::relatedOptionLabel(int row)
{
    const auto match = m_results->getQueryMatch(m_results->index(row, 0));
    const auto key = RelatedInfo::keyForSetting(settingsProviderMatch(match) ? namedModule(match.id()) : match.id());
    const QHash<QString, QString> labels = {
        {QStringLiteral("bluetooth"), i18n("Open Bluetooth settings")},
        {QStringLiteral("audio"), i18n("Open Sound settings")},
        {QStringLiteral("network"), i18n("Open Network settings")},
        {QStringLiteral("display"), i18n("Open Display settings")},
        {QStringLiteral("power"), i18n("Open Power settings")},
        {QStringLiteral("printers"), i18n("Open Printer settings")},
        {QStringLiteral("storage"), i18n("Open Device Actions")},
        {QStringLiteral("defaults"), i18n("Open Default Applications")},
        {QStringLiteral("nightlight"), i18n("Open Night Light settings")},
        {QStringLiteral("connect"), i18n("Open KDE Connect")}};
    if (runnerApplicationId(match) == QStringLiteral("org.kde.kdeconnect.app.desktop"))
        return i18n("Open KDE Connect");
    return labels.value(key);
}

QVariantList LauncherController::relatedItems(int row)
{
    const auto match = m_results->getQueryMatch(m_results->index(row, 0));
    if (runnerApplicationId(match) == QStringLiteral("org.kde.kdeconnect.app.desktop"))
        return m_related.items(QStringLiteral("connect"));
    // A settings app's page for one of KDE's keeps that page's detail rows.
    if (settingsProviderMatch(match)) return m_related.items(RelatedInfo::keyForSetting(namedModule(match.id())));
    if (!match.runner() || !match.runner()->id().contains(QStringLiteral("systemsettings"))) return {};
    return m_related.items(RelatedInfo::keyForSetting(match.id()));
}

// An application's own actions as its entry lists them, separators and
// hidden ones left out, at most four.
static QList<int> shownServiceActions(const KService::Ptr &service)
{
    QList<int> shown;
    if (!service) return shown;
    const auto own = service->actions();
    for (int i = 0; i < own.size() && shown.size() < 4; ++i)
        if (!own.at(i).isSeparator() && !own.at(i).noDisplay() && !own.at(i).text().trimmed().isEmpty()) shown.append(i);
    return shown;
}

QVariantList LauncherController::resultActions(int row) const
{
    const QModelIndex index = m_results->index(row, 0);
    if (!index.isValid()) return {};
    const auto match = m_results->getQueryMatch(index);
    QVariantList actions;
    auto add = [&actions](const QString &label, const QString &action) {
        actions.append(QVariantMap{{QStringLiteral("label"), label}, {QStringLiteral("action"), action}});
    };
    if (searchTier(match) == 0) {
        const auto service = KService::serviceByStorageId(resultApplicationId(row));
        for (const int i : shownServiceActions(service))
            add(service->actions().at(i).text().trimmed(), QStringLiteral("app:%1").arg(i));
        return actions;
    }
    if (searchTier(match) != 1) return {};
    const QFileInfo file(matchFilePath(match));
    if (!file.isAbsolute() || !file.exists()) return {};
    if (file.isFile()) add(i18n("Open With…"), QStringLiteral("open-with"));
    if (m_fileBrowser) add(i18n("Show in Folder"), QStringLiteral("show-in-folder"));
    add(i18n("Copy Path"), QStringLiteral("copy-path"));
    if (m_fileBrowser) add(i18n("Move to Trash"), QStringLiteral("trash"));
    return actions;
}

int LauncherController::runResultAction(int row, const QString &action)
{
    const QModelIndex index = m_results->index(row, 0);
    if (!index.isValid()) return -1;
    const auto match = m_results->getQueryMatch(index);
    if (action.startsWith(QStringLiteral("app:"))) {
        const auto service = KService::serviceByStorageId(resultApplicationId(row));
        bool known = false;
        const int i = action.mid(4).toInt(&known);
        if (!known || !shownServiceActions(service).contains(i)) return -1;
        // A fresh start, never the open window brought forward.
        (new KIO::ApplicationLauncherJob(service->actions().at(i), this))->start();
        return 1;
    }
    if (searchTier(match) != 1) return -1;
    const auto path = QDir::cleanPath(QFileInfo(matchFilePath(match)).absoluteFilePath());
    if (!QFileInfo::exists(path)) return -1;
    if (action == QStringLiteral("copy-path")) {
        QGuiApplication::clipboard()->setText(path);
        return 1;
    }
    if (!m_fileBrowser) return -1;
    if (action == QStringLiteral("show-in-folder")) reveal({path}, false);
    else if ((action == QStringLiteral("open-with") && QFileInfo(path).isFile())
             || action == QStringLiteral("trash")) reveal({path}, false, action);
    else return -1;
    return 0;
}

bool LauncherController::tabletSurface() const
{
    const QScreen *screen = placedScreen();
    return screen && screen->name().startsWith(QStringLiteral("eDP"), Qt::CaseInsensitive);
}

void LauncherController::setDrawerExpanded(bool expanded, bool chosen)
{
    const quint64 generation = ++m_presentationGeneration;
    m_requestedExpanded = expanded;
    m_expansionChosen = chosen;
    if (!m_guestMode) {
        m_drawerExpanded = expanded && (chosen || tabletSurface());
        Q_EMIT guestChanged();
        return;
    }
    if (!m_guestExpansionSupported || !m_activeGuestRect.isValid()) {
        endGuestLease();
        m_requestedExpanded = expanded;
        m_expansionChosen = chosen;
        m_drawerExpanded = expanded && (chosen || tabletSurface());
        Q_EMIT guestChanged();
        return;
    }
    if (!expanded) {
        m_drawerExpanded = false;
        m_guestRect = m_compactGuestRect;
        Q_EMIT guestChanged();
        // Keep the expanded input envelope until the visual collapse ends.
        QTimer::singleShot(260, this, [this, generation] {
            if (generation != m_presentationGeneration || !m_guestMode) return;
            Kadunce::tell(QStringLiteral("setLauncherGuestExpanded"), {false});
            m_view->setMask(QRegion(m_guestRect.adjusted(-16, -16, 16, 16)));
        });
        return;
    }
    auto *watcher = new QDBusPendingCallWatcher(
        Kadunce::ask(QStringLiteral("setLauncherGuestExpanded"), {true}, 700), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, generation] {
        const QDBusPendingReply<bool> reply = *watcher;
        watcher->deleteLater();
        if (generation != m_presentationGeneration || !m_guestMode) return;
        if (reply.isError() || !reply.value()) {
            const bool chosen = m_expansionChosen;
            endGuestLease();
            m_requestedExpanded = true;
            m_expansionChosen = chosen;
            m_drawerExpanded = chosen || tabletSurface();
        } else {
            m_drawerExpanded = true;
            // Expanded input ends at the same dock-safe boundary as paint.
            m_view->setMask(QRegion(m_activeGuestRect));
            m_guestRect = m_activeGuestRect;
        }
        Q_EMIT guestChanged();
    });
}

void LauncherController::sizeGuest(int width, int height)
{
    if (!guestSizesItself() || !m_guestCardRect.isValid() || width <= 0 || height <= 0) return;
    // Centred on the card exactly: at the card's height it meets its edges.
    const QRect place(m_guestCardRect.x() + (m_guestCardRect.width() - width) / 2,
                      m_guestCardRect.y() + (m_guestCardRect.height() - height) / 2, width, height);
    if (place == m_compactGuestRect && m_guestRect == place) return;
    // Kadunce stands the cards by its width and takes a tap inside its size
    // as Search's, so a change of either is said.
    const bool sizeChanged = place.size() != m_compactGuestRect.size();
    m_compactGuestRect = place;
    m_guestRect = place;
    m_view->setMask(QRegion(m_guestRect.adjusted(-16, -16, 16, 16)));
    Q_EMIT guestChanged();
    if (sizeChanged || !m_guestSized) {
        m_guestSized = true;
        Kadunce::tell(QStringLiteral("resizeLauncherGuest"), {double(width), double(height)});
    }
}

QRect LauncherController::availableArea() const
{
    const auto *screen = placedScreen();
    return screen ? workArea(screen->availableGeometry().translated(-screen->geometry().topLeft()),
                             screen->geometry().size(), m_dockBand, m_contextBar)
                  : QRect(0, 0, m_view->width(), m_view->height());
}

bool LauncherController::resultIsOpen(int row) const
{
    const QModelIndex index = m_results->index(row, 0);
    if (searchTier(m_results->getQueryMatch(index)) != 0) return false;
    return index.isValid() && !openWindowFor(
        runnerApplicationId(m_results->data(index, KRunner::ResultsModel::QueryMatchRole).value<KRunner::QueryMatch>())).isEmpty();
}

// The open window of an application, by the name its window gives. Most
// windows give their desktop entry's own name; some give another, such as an
// application started from an AppImage or one whose window keeps an older
// class: their entry names that class in StartupWMClass, or it is the
// program its entry starts. Without these, Search took such an open
// application for a closed one and started a second.
QString LauncherController::openWindowFor(const QString &applicationId, bool elsewhere) const
{
    const auto lookUp = [this, elsewhere](const QString &id) {
        return elsewhere ? m_context.windowElsewhereForApplication(id) : m_context.windowIdForApplication(id);
    };
    QString windowId = lookUp(applicationId);
    if (!windowId.isEmpty() || applicationId.isEmpty()) return windowId;
    const KService::Ptr service = QFileInfo(applicationId).isAbsolute()
        ? KService::serviceByDesktopPath(applicationId)
        : KService::serviceByStorageId(applicationId);
    if (!service) return {};
    QStringList aliases;
    const QString windowClass = service->property<QString>(QStringLiteral("StartupWMClass")).trimmed();
    if (!windowClass.isEmpty()) aliases.append(windowClass);
    const QStringList command = KShell::splitArgs(service->exec());
    if (!command.isEmpty()) {
        const QString program = QFileInfo(command.first()).fileName();
        // A wrapper says nothing of the application it starts.
        static const QStringList wrappers{QStringLiteral("env"), QStringLiteral("flatpak"), QStringLiteral("sh"),
                                          QStringLiteral("bash"), QStringLiteral("snap"), QStringLiteral("gtk-launch")};
        if (!program.isEmpty() && !wrappers.contains(program)) aliases.append(program);
    }
    for (const QString &alias : std::as_const(aliases)) {
        windowId = lookUp(alias);
        if (!windowId.isEmpty()) return windowId;
    }
    return {};
}

QString LauncherController::resultApplicationId(int row) const
{
    const QModelIndex index = m_results->index(row, 0);
    if (!index.isValid() || searchTier(m_results->getQueryMatch(index)) != 0) return {};
    const QString id = QFileInfo(runnerApplicationId(m_results->getQueryMatch(index))).fileName();
    return id.endsWith(QStringLiteral(".desktop")) && !id.startsWith(QStringLiteral("kcm_")) ? id : QString();
}

int LauncherController::activateIfOpen(int row)
{
    const QModelIndex index = m_results->index(row, 0);
    if (!index.isValid()) return 0;
    if (searchTier(m_results->getQueryMatch(index)) != 0) return 0;
    return bringForward(
        runnerApplicationId(m_results->data(index, KRunner::ResultsModel::QueryMatchRole).value<KRunner::QueryMatch>()));
}

int LauncherController::activateCatalogIfOpen(int row)
{
    if (!m_catalog) return 0;
    return bringForward(m_catalog->applicationId(row));
}

int LauncherController::bringForward(const QString &applicationId)
{
    // What is open is read as Search opens and again at each change, so a
    // tap reads it afresh only while that reading has not answered.
    if (m_contextPending) refreshContextBlocking();
    QString windowId = openWindowFor(applicationId);
    // Open on another workspace only: brought here, as Settings says apps
    // come, rather than started again. An application that keeps one
    // process, such as Krita, never came for a second start.
    if (windowId.isEmpty() && m_contextFromKadunce) windowId = openWindowFor(applicationId, true);
    if (windowId.isEmpty()) return 0;
    bool brought = false;
    if (m_contextFromKadunce) {
        const QDBusReply<bool> reply = Kadunce::call(QStringLiteral("activateApplicationWindow"), {windowId}, 500);
        brought = reply.isValid() && reply.value();
    } else {
        brought = m_openWindows && m_openWindows->activate(windowId);
    }
    if (brought) return 1;
    refreshContextBlocking();
    return openWindowFor(applicationId).isEmpty() ? 0 : -1;
}

void LauncherController::workspaceUpdated()
{
    if (m_view->isVisible() || filesWindowOpen()) refreshContext();
}

void LauncherController::askPinned()
{
    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::sessionBus().asyncCall(bottomSurfaceMethod(QStringLiteral("pinnedApplications")), 500), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher] {
        watcher->deleteLater();
        const QDBusPendingReply<QStringList> reply = *watcher;
        const bool present = !reply.isError();
        QSet<QString> pinned;
        if (!reply.isError()) {
            for (QString id : reply.value()) {
                if (id.startsWith(QStringLiteral("applications:"))) id.remove(0, 13);
                pinned.insert(id);
            }
        }
        if (pinned == m_pinned && present == m_dockPresent) return;
        m_dockPresent = present;
        m_pinned = pinned;
        if (m_recent) m_recent->refilter();
        Q_EMIT pinnedChanged();
    });
}

void LauncherController::contextBarUpdated()
{
    readContextBar();
}

void LauncherController::dockExtentUpdated()
{
    if (!m_view->isVisible()) return;
    readDockBand();
    Q_EMIT guestChanged();
}

void LauncherController::bridgeLost()
{
    ++m_presentationGeneration;
    m_drawerExpanded = m_requestedExpanded && (m_expansionChosen || tabletSurface());
    m_launchToken.clear();
    ++m_contextGeneration;
    m_contextPending = false;
    m_context.clear();
    m_contextFromKadunce = false;
    m_guestMode = false;
    m_guestRect = {};
    m_view->setMask(QRegion());
    // A Kadunce gone answers nothing, and the next may speak another protocol.
    ++m_guestGeneration;
    m_guestAsking = false;
    m_guestProtocol = 0;
    Q_EMIT contextChanged();
    Q_EMIT guestChanged();
    Q_EMIT guestBridgeLost();
    if (m_opening) present();
    // Kadunce gone, what is open comes from Plasma's window list.
    if (m_view->isVisible() || filesWindowOpen()) refreshContext();
}

void LauncherController::toggle()
{
    if (handOver({})) return;
    if (openOrOpening()) close();
    else open();
}

void LauncherController::toggleToType()
{
    if (handOver({QStringLiteral("--type")})) return;
    if (openOrOpening()) {
        close();
        return;
    }
    openFor(true);
}

void LauncherController::typeToSearch(const QString &text)
{
    if (text.isEmpty()) return;
    if (handOver({QStringLiteral("--typed"), text})) return;
    if (m_view->isVisible() && !m_opening) {
        Q_EMIT typedAhead(text);
        return;
    }
    m_typedAhead += text;
    if (!m_opening) openFor(true);
}

void LauncherController::showDrive(const QString &id)
{
    if (handOver({QStringLiteral("--drive"), id})) return;
    if (!m_fileBrowser) { open(); return; }
    showFiles();
    whenShown([this, id] { filesTarget()->openDrive(id); });
}

void LauncherController::showFile(const QString &file)
{
    if (handOver({QStringLiteral("--show-file"), file})) return;
    const QFileInfo info(file);
    if (!m_fileBrowser || !info.isAbsolute() || !info.isFile() || info.isSymLink()) { open(); return; }
    if (filesWindowOpen()) {
        showFilesWindow();
        filesTarget()->reveal({info.absoluteFilePath()});
        return;
    }
    open();
    whenShown([this, path = info.absoluteFilePath()] {
        m_fileBrowser->reveal({path});
        Q_EMIT filesRequested();
    });
}

void LauncherController::showFolder(const QString &location)
{
    showFolders({location});
}

void LauncherController::showFolders(const QStringList &locations)
{
    // The new program is given one folder; several stay with this one.
    if (locations.size() == 1 && handOver({QStringLiteral("--folder"), locations.first()})) return;
    QStringList folders, phones;
    QList<QUrl> elsewhere;
    bool recent = false;
    for (const auto &location : locations) {
        const QUrl url = QUrl::fromUserInput(location, QString(), QUrl::AssumeLocalFile);
        const auto phone = m_fileBrowser ? m_fileBrowser->phoneForAddress(url) : QString();
        if (url.isLocalFile()) folders.append(QDir::cleanPath(QFileInfo(url.toLocalFile()).absoluteFilePath()));
        else if (url.scheme() == QLatin1String("recentlyused")) recent = true;
        // Trash is one of Files' own places, so it never goes on to Dolphin.
        else if (url.scheme() == QLatin1String("trash")) folders.append(PlaceBook::trashLocation());
        else if (!phone.isEmpty()) phones.append(phone);
        else if (url.isValid()) elsewhere.append(url);
    }
    if (!elsewhere.isEmpty()) handOn(elsewhere);
    if (!m_fileBrowser || (folders.isEmpty() && !recent && phones.isEmpty())) return;
    showFiles();
    whenShown([this, folders, phones, recent] {
        FileBrowser *files = filesTarget();
        if (recent) files->navigate(FileBrowser::recentLocation());
        for (int i = 0; i < folders.size(); ++i) {
            if (i == 0 && !recent) files->navigate(folders[i]);
            else files->openTab(folders[i]);
        }
        if (folders.isEmpty() && !recent) files->openDrive(phones.first());
    });
}

void LauncherController::openFilesWindow()
{
    // --folder last and alone is Files' own window.
    if (handOver({QStringLiteral("--folder")})) return;
    if (!m_fileBrowser) { open(); return; }
    if (openOrOpening()) close();
    showFilesWindow();
}

void LauncherController::openFilesWindowAt(const QString &location)
{
    if (handOver({QStringLiteral("--folder"), location, QStringLiteral("--window")})) return;
    const QFileInfo info(location);
    if (!m_fileBrowser || !info.isDir()) { showFolder(location); return; }
    if (openOrOpening()) close();
    if (!showFilesWindow()) { showFolder(location); return; }
    filesTarget()->navigate(QDir::cleanPath(info.absoluteFilePath()));
}

void LauncherController::revealItems(const QStringList &locations)
{
    if (!locations.isEmpty() && handOver(QStringList{QStringLiteral("--reveal")} + locations)) return;
    reveal(locations, false);
}

void LauncherController::showItemProperties(const QStringList &locations)
{
    if (locations.size() == 1 && handOver({QStringLiteral("--properties"), locations.first()})) return;
    reveal(locations, true);
}

void LauncherController::openDrawer(const QString &drawer)
{
    if (handOver({QStringLiteral("--drawer"), drawer})) return;
    if (drawer == QLatin1String("files") && filesWindowOpen()) {
        if (openOrOpening()) close();
        showFilesWindow();
        return;
    }
    if (!openOrOpening()) open();
    // "note" is a new quick note, and "note:" with a note's id that note.
    const bool note = drawer == QLatin1String("note")
        || (drawer.startsWith(QLatin1String("note:")) && drawer.size() > 5);
    if (drawer == QLatin1String("apps") || drawer == QLatin1String("files")
        || drawer == QLatin1String("notes") || drawer == QLatin1String("notes-back")
        || drawer == QLatin1String("helpers") || note)
        whenShown([this, drawer] { Q_EMIT drawerRequested(drawer); });
}

void LauncherController::open()
{
    openFor(false);
}

void LauncherController::openFor(bool toType)
{
    m_quitAfterFiles = false;
    m_lateQuit.stop();
    if (m_opening) return;
    m_openedToType = toType;
    m_opening = true;
    m_openClock.start();
    m_release.stop();
    m_launchToken.clear();
    endGuestLease();
    m_guestRect = {};
    m_view->setMask(QRegion());
    refreshContext();
    m_runnerManager->setupMatchSession();
    m_results->setQueryString(QString());
    if (m_recent) {
        m_recent->setWithheld(!m_shares.activities().isEmpty());
        m_recent->refresh();
    }
    askPinned();
    if (m_notes) m_notes->refresh();
    askGuest();
}

void LauncherController::present()
{
    m_opening = false;
    m_guestWait.stop();
    readDockBand();
    Q_EMIT guestChanged();
    // Search sets out its first screen before the window shows, since the
    // window's first frame can be drawn as it is shown: what it held when it
    // last closed never reaches the screen. It takes the keys once shown.
    const qint64 asked = m_openClock.elapsed();
    Q_EMIT aboutToOpen();
    const qint64 laidOut = m_openClock.elapsed();
    m_view->show();
    m_view->requestActivate();
    Q_EMIT opened();
    const qint64 shown = m_openClock.elapsed();
    connect(m_view, &QQuickWindow::frameSwapped, this, [this, asked, laidOut, shown] {
        qInfo("tettegouche open: ready to show %lld ms, first screen set out %lld ms, shown %lld ms, first frame %lld ms",
              asked, laidOut - asked, shown - laidOut, m_openClock.elapsed());
    }, Qt::SingleShotConnection);
    keepTheKeys();
    const auto steps = std::exchange(m_whenShown, {});
    for (const auto &step : steps) step();
}

void LauncherController::keepTheKeys()
{
    m_shownAt.start();
    // Started cold, or as the desktop is still settling, the window may not
    // be on screen yet when it first asks to take the keys, and the ask is
    // lost: it asks again once its first frame is shown, and a few times
    // more while it still has not been given them.
    // Tied to the window itself, so nothing is asked of a window that is
    // gone.
    const auto ask = [view = m_view] {
        if (view->isVisible() && !view->isActive()) view->requestActivate();
    };
    connect(m_view, &QQuickWindow::frameSwapped, m_view, ask, Qt::SingleShotConnection);
    for (const int after : {100, 300, 700})
        QTimer::singleShot(after, m_view, ask);
    // Another window made active just as Search opens, as one the desktop
    // was still raising, gives the keys straight back: what is typed then
    // was meant for Search.
    if (m_keysKept) return;
    m_keysKept = true;
    connect(m_view, &QWindow::activeChanged, this, [this, ask] {
        if (!m_view->isActive() && m_view->isVisible() && !m_guestMode
                && m_shownAt.isValid() && m_shownAt.elapsed() < 1500)
            QTimer::singleShot(0, m_view, ask);
    });
}

bool LauncherController::openOrOpening() const
{
    return m_opening || m_view->isVisible();
}

void LauncherController::whenShown(std::function<void()> step)
{
    if (m_opening) m_whenShown.append(std::move(step));
    else step();
}

bool LauncherController::leaveFor(const QStringList &settings)
{
    QStringList mine = m_startedWith;
    QStringList theirs = settings;
    mine.sort();
    theirs.sort();
    // Shown, or holding Files' window, a copy or a carry, it stays as it is.
    // With the same settings it stays too, unless its program was replaced.
    if ((mine == theirs && !programReplaced()) || openOrOpening() || ownWindowOpen() || m_carrying
        || filesWorking())
        return false;
    // After this answer has gone.
    QTimer::singleShot(0, qApp, &QCoreApplication::quit);
    return true;
}

void LauncherController::close()
{
    // Put away while an application waits for a file: it is told nothing
    // was chosen.
    if (!m_pick.isEmpty()) endPick(1);
    m_opening = false;
    m_guestWait.stop();
    m_whenShown.clear();
    m_typedAhead.clear();
    m_shownAt.invalidate();
    endGuestLease();
    m_results->clear();
    m_runnerManager->matchSessionComplete();
    m_view->hide();
    finishOrDeferQuit();
}

void LauncherController::pickFiles(const QVariantMap &request)
{
    const QString handle = request.value(QStringLiteral("handle")).toString();
    if (handle.isEmpty()) return;
    if (!m_pick.isEmpty()) endPick(1);
    if (!m_fileBrowser) {
        Q_EMIT pickAnswered(handle, 2, {}, -1);
        return;
    }
    m_pick = request;
    m_pickParent = QRectF();
    // Where the asking window stands, so the chooser opens over it.
    auto *where = new QDBusPendingCallWatcher(Kadunce::ask(QStringLiteral("workspaceContext")), this);
    connect(where, &QDBusPendingCallWatcher::finished, this, [this, where, handle]() {
        where->deleteLater();
        const QDBusPendingReply<QString> reply = *where;
        if (reply.isError() || m_pick.value(QStringLiteral("handle")).toString() != handle) return;
        m_pickParent = parentFrame(reply.value(), m_pick.value(QStringLiteral("appId")).toString());
        Q_EMIT pickChanged();
    });
    const bool folders = request.value(QStringLiteral("directory")).toBool();
    m_fileBrowser->setPicking(true, folders);
    choosePickFilter(request.value(QStringLiteral("filter"), -1).toInt());
    Q_EMIT pickChanged();
    // Always Search's own Files sheet, even while Files has a window.
    if (!openOrOpening()) open();
    whenShown([this, handle] {
        if (m_pick.value(QStringLiteral("handle")).toString() != handle) return;
        const QString folder = m_pick.value(QStringLiteral("folder")).toString();
        if (!folder.isEmpty()) m_fileBrowser->navigate(folder);
        // Trash and a search are no place to save, so Home stands in.
        else if (m_pick.value(QStringLiteral("kind")).toString() != QLatin1String("open")
                     ? !m_fileBrowser->inFolder() : m_fileBrowser->placeKind() == QLatin1String("trash"))
            m_fileBrowser->navigate(QDir::homePath());
        Q_EMIT drawerRequested(QStringLiteral("files"));
    });
}

QRectF LauncherController::parentFrame(const QString &context, const QString &appId)
{
    const QJsonArray applications = QJsonDocument::fromJson(context.toUtf8())
        .object().value(QStringLiteral("applications")).toArray();
    const auto frameOf = [](const QJsonObject &application) {
        // "x,y wxh", as Kadunce writes it.
        static const QRegularExpression shape(QStringLiteral("^(-?[\\d.]+),(-?[\\d.]+) ([\\d.]+)x([\\d.]+)$"));
        const QRegularExpressionMatch m = shape.match(application.value(QStringLiteral("corners")).toObject()
                                                         .value(QStringLiteral("frame")).toString());
        return m.hasMatch() ? QRectF(m.captured(1).toDouble(), m.captured(2).toDouble(),
                                     m.captured(3).toDouble(), m.captured(4).toDouble())
                            : QRectF();
    };
    const auto shown = [](const QJsonObject &application) {
        return !application.value(QStringLiteral("minimized")).toBool();
    };
    QRectF focused;
    QRectF own;
    qint64 ownOrder = -1;
    for (const QJsonValue &value : applications) {
        const QJsonObject application = value.toObject();
        if (!shown(application)) continue;
        const QRectF frame = frameOf(application);
        if (frame.isEmpty()) continue;
        if (application.value(QStringLiteral("focused")).toBool()) focused = frame;
        // The application's latest window, when it has several.
        const qint64 order = application.value(QStringLiteral("lastActivated")).toInteger();
        if (!appId.isEmpty() && application.value(QStringLiteral("appId")).toString() == appId && order > ownOrder) {
            own = frame;
            ownOrder = order;
        }
    }
    return own.isEmpty() ? focused : own;
}

QRectF LauncherController::pickParent() const
{
    if (m_pickParent.isEmpty() || !m_view) return {};
    const QRectF here(m_view->geometry());
    if (!here.contains(m_pickParent.center())) return {};
    return m_pickParent.translated(-here.topLeft());
}

void LauncherController::withdrawPick(const QString &handle)
{
    if (m_pick.value(QStringLiteral("handle")).toString() != handle) return;
    m_pick.clear();
    if (m_fileBrowser) m_fileBrowser->setPicking(false);
    Q_EMIT pickChanged();
    if (openOrOpening()) close();
}

void LauncherController::finishPick(const QStringList &paths, int filter)
{
    if (m_pick.isEmpty() || paths.isEmpty()) return;
    endPick(0, paths, filter);
    close();
}

void LauncherController::cancelPick()
{
    if (m_pick.isEmpty()) return;
    endPick(1);
    close();
}

void LauncherController::choosePickFilter(int filter)
{
    if (!m_fileBrowser || m_pick.isEmpty()) return;
    const QVariantList filters = m_pick.value(QStringLiteral("filters")).toList();
    if (filter < 0 || filter >= filters.size()) {
        m_fileBrowser->setAccepted({}, {});
        filter = -1;
    } else {
        const QVariantMap chosen = filters.at(filter).toMap();
        m_fileBrowser->setAccepted(chosen.value(QStringLiteral("patterns")).toStringList(),
                                   chosen.value(QStringLiteral("mimeTypes")).toStringList());
    }
    if (m_pick.value(QStringLiteral("filter")).toInt() == filter) return;
    m_pick.insert(QStringLiteral("filter"), filter);
    Q_EMIT pickChanged();
}

bool LauncherController::pickTaken(const QString &path) const
{
    return QFileInfo::exists(path);
}

void LauncherController::endPick(uint response, const QStringList &paths, int filter)
{
    const QString handle = m_pick.value(QStringLiteral("handle")).toString();
    m_pick.clear();
    if (m_fileBrowser) m_fileBrowser->setPicking(false);
    Q_EMIT pickChanged();
    Q_EMIT pickAnswered(handle, response, paths, filter);
}

void LauncherController::carryOut(const QStringList &paths, const QRectF &sheet, QObject *from)
{
    FileBrowser *files = from ? qobject_cast<FileBrowser *>(from) : m_fileBrowser;
    if (m_carrying || !files) return;
    QMimeData *mime = files->carriedFiles(paths);
    if (!mime) return;
    // KDE's document portal lets a sandboxed application read them too.
    KUrlMimeData::exportUrlsToPortal(mime);
    const QIcon icon = QIcon::fromTheme(QMimeDatabase().mimeTypeForFile(paths.first()).iconName(),
        QIcon::fromTheme(QStringLiteral("text-x-generic")));
    carry(mime, icon, sheet);
}

void LauncherController::carryApplication(int row, const QRectF &sheet)
{
    if (m_carrying || !m_catalog) return;
    const QUrl url = m_catalog->applicationUrl(row);
    if (!url.isValid()) return;
    auto *mime = new QMimeData;
    mime->setUrls({url});
    // Apps itself reads which application it is, to make a folder.
    mime->setData(QStringLiteral("application/x-tettegouche-application"),
                  m_catalog->applicationId(row).toUtf8());
    carry(mime, QIcon::fromTheme(m_catalog->applicationIcon(row),
        QIcon::fromTheme(QStringLiteral("application-x-executable"))), sheet);
}

void LauncherController::carryFolder(int row, const QRectF &sheet)
{
    if (m_carrying || !m_catalog) return;
    const QList<QUrl> urls = m_catalog->folderUrls(row);
    if (urls.isEmpty()) return;
    auto *mime = new QMimeData;
    mime->setUrls(urls);
    mime->setData(QStringLiteral("application/x-tettegouche-folder"),
                  QJsonDocument(QJsonObject{{QStringLiteral("name"), m_catalog->folderName(row)}})
                      .toJson(QJsonDocument::Compact));
    carry(mime, QIcon::fromTheme(QStringLiteral("folder")), sheet);
}

void LauncherController::carry(QMimeData *mime, const QIcon &icon, const QRectF &sheet)
{
    m_carrying = true;
    // Standalone, the launcher's surface covers the display so a press
    // outside the sheet can close it. Carrying, that cover would take
    // the drop meant for the windows beside the sheet. A changed input
    // region reaches the compositor only with the next frame, so each
    // change asks for one; without it the cover stayed away after a drop.
    const bool uncovered = !m_guestMode && m_view->isVisible();
    if (uncovered) { m_view->setMask(QRegion(sheet.toAlignedRect())); m_view->update(); }
    QMetaObject::invokeMethod(this, [this, mime, icon, uncovered]() {
        auto *drag = new QDrag(this);
        drag->setMimeData(mime);
        drag->setPixmap(icon.pixmap(QSize(48, 48), m_view->devicePixelRatio()));
        drag->exec(Qt::CopyAction, Qt::CopyAction);
        drag->deleteLater();
        m_carrying = false;
        if (uncovered && !m_guestMode) { m_view->setMask(QRegion()); m_view->update(); }
        if (m_quitAfterFiles) finishOrDeferQuit();
    }, Qt::QueuedConnection);
}

void LauncherController::finishLaunch()
{
    // Runner actions may finish their launch asynchronously. Hide the
    // launcher immediately, but keep its event loop and match session
    // alive long enough for Plasma to dispatch the selected action. A
    // folder found by search comes back to this launcher's Files, which
    // may show it before then; it stays.
    endGuestLease();
    m_view->hide();
    QTimer::singleShot(750, this, [this]() {
        if (openOrOpening()) return;
        m_runnerManager->matchSessionComplete();
        finishOrDeferQuit();
    });
}

void LauncherController::warmUp()
{
    if (openOrOpening()) return;
    if (m_recent) m_recent->refresh();
    if (m_notes) m_notes->refresh();
}

void LauncherController::leaveIfUnused()
{
    if (!openOrOpening()) finishOrDeferQuit(false);
}

void LauncherController::updateGuestDrag(double horizontalDelta)
{
    if (!m_guestMode) return;
    Kadunce::tell(QStringLiteral("updateLauncherGuest"), {horizontalDelta});
}

bool LauncherController::finishGuestDrag(double horizontalDelta)
{
    if (!m_guestMode) return false;
    const QDBusReply<bool> reply = Kadunce::call(QStringLiteral("finishLauncherGuest"), {horizontalDelta}, 500);
    return reply.isValid() && reply.value();
}

bool LauncherController::beginGuestApplicationLaunch(int row, bool catalog)
{
    if (!m_guestMode) return false;
    const auto match = m_results->getQueryMatch(m_results->index(row, 0));
    QString appId = catalog && m_catalog ? m_catalog->applicationId(row)
        : (searchTier(match) == 0 ? runnerApplicationId(match) : QString());
    if (!catalog && searchTier(match) == 1) {
        auto urls = match.urls();
        if (urls.isEmpty() && match.data().canConvert<QUrl>()) urls.append(match.data().toUrl());
        if (!urls.isEmpty() && urls.first().isLocalFile()) {
            const auto service = KApplicationTrader::preferredService(
                QMimeDatabase().mimeTypeForUrl(urls.first()).name());
            if (service) appId = service->storageId();
        }
    }
    if (!catalog && match.runner()
        && (match.runner()->id().contains(QStringLiteral("systemsettings")) || settingsProviderMatch(match))) {
        const auto standIn = settingsModuleApplication();
        appId = standIn.isEmpty() ? QStringLiteral("systemsettings.desktop") : standIn;
    }
    return prepareGuestIdentity(appId);
}

bool LauncherController::prepareGuestIdentity(QString appId, const QStringList &aliases)
{
    if (!m_guestMode) return false;
    if (appId.isEmpty()) return false;
    if (appId.startsWith(QStringLiteral("services_"))) appId.remove(0, 9);
    if (appId.startsWith(QStringLiteral("applications:"))) appId.remove(0, 13);
    QStringList identities{appId};
    identities.append(aliases);
    if (const auto service = KService::serviceByStorageId(appId)) {
        const auto wmClass = service->property<QString>(QStringLiteral("StartupWMClass"));
        if (!wmClass.isEmpty()) identities.append(wmClass);
    }
    m_launchToken = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QDBusReply<bool> reply = Kadunce::call(QStringLiteral("prepareLauncherGuestLaunch"),
                                                 {identities, m_launchToken}, 500);
    const bool accepted = reply.isValid() && reply.value();
    if (!accepted) m_launchToken.clear();
    return accepted;
}

bool LauncherController::beginGuestNotesLaunch()
{
    return prepareGuestIdentity(QString::fromLatin1(NotesDoor::ApplicationId));
}

void LauncherController::cancelGuestApplicationLaunch()
{
    m_launchToken.clear();
    if (!m_guestMode) return;
    Kadunce::tell(QStringLiteral("cancelLauncherGuestLaunch"));
}

bool LauncherController::filesWindowOpen() const
{
    return frontFilesWindow() != nullptr;
}

LauncherController::FilesWindow *LauncherController::frontFilesWindow() const
{
    FilesWindow *open = nullptr;
    for (const auto &window : m_filesWindows) {
        if (!window->view->isVisible()) continue;
        if (window->view.get() == m_lastFilesWindow) return window.get();
        open = window.get();
    }
    return open;
}

FileBrowser *LauncherController::filesTarget() const
{
    const FilesWindow *window = frontFilesWindow();
    return window ? window->files(m_fileBrowser) : m_fileBrowser;
}

bool LauncherController::showFilesWindow()
{
    if (!filesWindowOpen()) return popOutFilesWindow();
    m_lateQuit.stop();
    raiseFilesWindow();
    return true;
}

bool LauncherController::popOutFilesWindow()
{
    if (!m_fileBrowser) return false;
    m_lateQuit.stop();
    // Without a Files of its own to give each window, the one window shares
    // Search's and is brought forward again.
    if (!m_makeFileBrowser && filesWindowOpen()) {
        raiseFilesWindow();
        return true;
    }
    FilesWindow *window = nullptr;
    for (const auto &kept : m_filesWindows) {
        if (!kept->view->isVisible() && !(kept->browser && kept->browser->working())) {
            window = kept.get();
            break;
        }
    }
    if (!window) {
        auto made = std::make_unique<FilesWindow>();
        if (m_makeFileBrowser) {
            made->browser = m_makeFileBrowser();
            if (!made->browser) return false;
            made->browser->setRemembered(false);
        }
        FileBrowser *files = made->files(m_fileBrowser);
        made->view = std::make_unique<QQuickView>(m_view->engine(), nullptr);
        QQuickView *view = made->view.get();
        view->setTitle(i18n("Files"));
        view->setIcon(QIcon::fromTheme(QStringLiteral("co.goodinput.tettegouche-files"), QIcon::fromTheme(QStringLiteral("system-file-manager"))));
        view->setResizeMode(QQuickView::SizeRootObjectToView);
        view->setMinimumSize(QSize(420, 320));
        view->setInitialProperties({
            {QStringLiteral("fileBrowser"), QVariant::fromValue<QObject *>(files)},
            {QStringLiteral("launcherController"), QVariant::fromValue<QObject *>(this)},
        });
        view->setSource(QUrl(QStringLiteral("qrc:/qml/FilesWindow.qml")));
        if (view->status() == QQuickView::Error) return false;
        connect(view->rootObject(), SIGNAL(dismissed()), view, SLOT(close()));
        connect(view, &QWindow::visibleChanged, this, [this](bool visible) {
            if (!visible) ownWindowHidden();
            Q_EMIT filesWindowChanged();
            // The last closed with Search gone too, the launcher's work is done.
            if (!visible && !m_view->isVisible()) finishOrDeferQuit();
        });
        connect(view, &QWindow::activeChanged, this, [this, view] {
            if (view->isActive()) m_lastFilesWindow = view;
        });
        if (made->browser) watchFiles(made->browser.get(), made.get());
        window = made.get();
        m_filesWindows.push_back(std::move(made));
    }
    // It starts where Search's Files is, with its places and drives beside.
    if (window->browser) {
        window->browser->adopt(*m_fileBrowser);
        window->browser->open();
    }
    QQuickView *view = window->view.get();
    const QRect area = availableArea();
    const QSize size = m_guestMode && m_guestCardRect.isValid()
        ? m_guestCardRect.size()
        : QSize(qRound(area.width() * 0.64), qRound(area.height() * 0.64));
    view->resize(size.expandedTo(view->minimumSize()));
    view->setScreen(placedScreen());
    // A window takes the application's identity as it is shown.
    m_lastFilesWindow = view;
    showOwnWindow(view, QString::fromLatin1(FilesApplicationId));
    view->requestActivate();
    Q_EMIT filesWindowChanged();
    return true;
}

QString LauncherController::modeApplicationId(const QString &mode)
{
    if (mode == QLatin1String("apps")) return QStringLiteral("io.github.carlsonjm.Tettegouche.Apps");
    if (mode == QLatin1String("helpers")) return QStringLiteral("io.github.carlsonjm.Tettegouche.Ask");
    if (mode == QLatin1String("people")) return QStringLiteral("io.github.carlsonjm.Tettegouche.People");
    return {};
}

bool LauncherController::modeWindowOpen(const QString &mode) const
{
    for (const auto &[name, view] : m_modeWindows) {
        if ((mode.isEmpty() || name == mode) && view && view->isVisible()) return true;
    }
    return false;
}

bool LauncherController::beginGuestWindowLaunch(const QString &mode)
{
    const QString id = modeApplicationId(mode);
    return !id.isEmpty() && prepareGuestIdentity(id);
}

void LauncherController::showOwnWindow(QQuickView *view, const QString &applicationId)
{
    // A window takes the application's identity as it is shown: Kadunce
    // makes it a card by it, where Search's own is never one.
    if (!ownWindowOpen()) m_launcherApplicationId = QGuiApplication::desktopFileName();
    QGuiApplication::setDesktopFileName(applicationId);
    view->show();
}

void LauncherController::ownWindowHidden()
{
    if (!ownWindowOpen() && !m_launcherApplicationId.isEmpty())
        QGuiApplication::setDesktopFileName(m_launcherApplicationId);
}

bool LauncherController::popOutModeWindow(const QString &mode)
{
    const QString applicationId = modeApplicationId(mode);
    if (applicationId.isEmpty()) return false;
    m_lateQuit.stop();
    auto &kept = m_modeWindows[mode];
    if (kept && kept->isVisible()) {
        kept->showNormal();
        kept->raise();
        kept->requestActivate();
        return true;
    }
    if (!kept) {
        QObject *search = m_view->rootObject();
        auto view = std::make_unique<QQuickView>(m_view->engine(), nullptr);
        QString source;
        QVariantMap properties{{QStringLiteral("launcherController"), QVariant::fromValue<QObject *>(this)}};
        if (mode == QLatin1String("apps")) {
            view->setTitle(i18n("Apps"));
            source = QStringLiteral("qrc:/qml/AppsWindow.qml");
            properties.insert(QStringLiteral("applicationCatalog"), QVariant::fromValue<QObject *>(m_catalog));
        } else if (mode == QLatin1String("helpers")) {
            view->setTitle(i18n("Ask"));
            source = QStringLiteral("qrc:/qml/AskWindow.qml");
            properties.insert(QStringLiteral("searchResults"), QVariant::fromValue<QObject *>(m_results));
            properties.insert(QStringLiteral("askClient"), search ? search->property("askClient") : QVariant());
        } else {
            view->setTitle(i18n("People"));
            source = QStringLiteral("qrc:/qml/PeopleWindow.qml");
            properties.insert(QStringLiteral("peopleClient"), search ? search->property("peopleClient") : QVariant());
        }
        // The icon its desktop file names, from Good Input's own set.
        const auto service = KService::serviceByStorageId(applicationId + QStringLiteral(".desktop"));
        view->setIcon(QIcon::fromTheme(service ? service->icon() : QStringLiteral("co.goodinput.tettegouche")));
        view->setResizeMode(QQuickView::SizeRootObjectToView);
        view->setMinimumSize(QSize(420, 320));
        view->setInitialProperties(properties);
        view->setSource(QUrl(source));
        if (view->status() == QQuickView::Error) return false;
        connect(view->rootObject(), SIGNAL(dismissed()), view.get(), SLOT(close()));
        connect(view.get(), &QWindow::visibleChanged, this, [this](bool visible) {
            if (visible) return;
            ownWindowHidden();
            // The last closed with Search gone too, the launcher's work is done.
            if (!m_view->isVisible()) finishOrDeferQuit();
        });
        kept = std::move(view);
    }
    const QRect area = availableArea();
    const QSize size = m_guestMode && m_guestCardRect.isValid()
        ? m_guestCardRect.size()
        : QSize(qRound(area.width() * 0.64), qRound(area.height() * 0.64));
    kept->resize(size.expandedTo(kept->minimumSize()));
    kept->setScreen(placedScreen());
    showOwnWindow(kept.get(), applicationId);
    kept->requestActivate();
    return true;
}

bool LauncherController::beginGuestFilesLaunch()
{
    return prepareGuestIdentity(QString::fromLatin1(FilesApplicationId));
}

void LauncherController::showInputMethod()
{
    if (QInputMethod *inputMethod = QGuiApplication::inputMethod()) {
        inputMethod->show();
    }
}

QVariantMap LauncherController::quickAction(const QString &typed) const
{
    return QuickActions::describe(typed, QDateTime::currentDateTime(), QLocale(), m_quickReminderTime);
}

bool LauncherController::searchWeb(const QString &query, bool chosen)
{
    if (query.trimmed().isEmpty()) return false;
    if (!chosen && (m_results->querying() || m_results->rowCount() != 0)) return false;
    QUrl url(QStringLiteral("https://duckduckgo.com/"));
    QUrlQuery parameters;
    parameters.addQueryItem(QStringLiteral("q"), query.trimmed());
    url.setQuery(parameters);
    // URL activation is deliberate; never run text as a shell command.
    const auto browser = KApplicationTrader::preferredService(QStringLiteral("x-scheme-handler/https"));
    bool opened = false;
    if (browser) {
        auto args = KShell::splitArgs(browser->exec());
        // A browser installed by hand runs as zen-bin or firefox-bin.
        QString name = args.isEmpty() ? QString() : QFileInfo(args.first()).fileName().toLower();
        if (name.endsWith(QStringLiteral("-bin"))) name.chop(4);
        const QStringList identities{browser->storageId(),
                                     browser->property<QString>(QStringLiteral("StartupWMClass")), name};
        // A running browser asked by a token KWin does not grant takes the
        // tab behind, and the island offers it; once it is started, it is
        // brought forward by name as an open card is.
        const auto raise = [this, url, identities](KJob *done) {
            if (done->error()) QDesktopServices::openUrl(url);
            else raiseBrowser(identities);
        };
        if (!args.isEmpty()) {
            const QString program = args.takeFirst();
            if (name == QStringLiteral("zen") || name == QStringLiteral("zen-browser")
                || name == QStringLiteral("firefox") || name == QStringLiteral("librewolf")
                || name == QStringLiteral("floorp")) {
                args.removeIf([](const QString &arg) { return arg.startsWith(QLatin1Char('%')); });
                args << QStringLiteral("--new-tab") << url.toString(QUrl::FullyEncoded);
                // Launched as a job, the browser carries an activation token
                // from Search's window where KWin grants one.
                auto *job = new KIO::CommandLauncherJob(program, args, this);
                job->setDesktopName(browser->desktopEntryName());
                connect(job, &KJob::result, this, raise);
                job->start();
                opened = true;
            }
        }
        if (!opened) {
            // Any other browser is started as its own entry with the address,
            // so it too carries Search's activation token.
            auto *job = new KIO::ApplicationLauncherJob(browser, this);
            job->setUrls({url});
            connect(job, &KJob::result, this, raise);
            job->start();
            opened = true;
        }
    }
    if (!opened) opened = QDesktopServices::openUrl(url);
    if (!opened) return false;
    if (m_launchToken.isEmpty()) finishLaunch();
    return true;
}

void LauncherController::raiseBrowser(const QStringList &identities)
{
    // Only a browser already open is raised; one starting fresh arrives as
    // a new card and comes forward with it.
    if (m_contextPending) refreshContextBlocking();
    for (const auto &identity : identities) {
        if (openWindowFor(identity).isEmpty()) continue;
        bringForward(identity);
        return;
    }
}

bool LauncherController::beginGuestWebLaunch()
{
    const auto browser = KApplicationTrader::preferredService(QStringLiteral("x-scheme-handler/https"));
    if (!browser) return false;
    const auto args = KShell::splitArgs(browser->exec());
    const auto executable = args.isEmpty() ? QString() : QFileInfo(args.first()).fileName();
    return prepareGuestIdentity(browser->storageId(), {executable});
}

void LauncherController::completeGuestHandoff()
{
    m_guestMode = false;
    m_view->hide();
    QTimer::singleShot(340, this, [this]() {
        finishOrDeferQuit();
    });
}

void LauncherController::dismissGuest()
{
    m_guestMode = false;
    m_view->hide();
    finishOrDeferQuit();
}

void LauncherController::completeGuestLaunch(const QString &requestToken)
{
    if (m_guestMode && !m_launchToken.isEmpty() && requestToken == m_launchToken) {
        m_launchToken.clear();
        Q_EMIT guestLaunchReady();
    }
}

void LauncherController::reportShowing(const QString &mode, bool loading)
{
    m_showingMode = mode;
    m_showingLoading = loading;
    Q_EMIT showing(mode, loading);
}

void LauncherController::repeatShowing()
{
    Q_EMIT showing(m_showingMode, m_showingLoading);
}

void LauncherController::requestIsland(const QString &kind)
{
    const QScreen *screen = placedScreen();
    Q_EMIT islandRequested(kind, screen ? screen->name() : QString());
}

void LauncherController::completeGuestNavigation(int slot)
{
    if (m_guestMode && slot != 0) {
        Q_EMIT guestNavigationReady(slot);
    }
}

void LauncherController::setFileBrowser(FileBrowser *browser)
{
    m_fileBrowser = browser;
    watchFiles(browser, nullptr);
}

void LauncherController::watchFiles(FileBrowser *browser, FilesWindow *window)
{
    connect(browser, &FileBrowser::operationChanged, this, [this] {
        if (m_quitAfterFiles && !filesWorking()) finishOrDeferQuit();
    });
    // A copy that meets a name already taken waits for an answer; the
    // launcher comes back to the Files that started it to ask it rather
    // than wait unseen.
    connect(browser, &FileBrowser::questionChanged, this, [this, browser, window] {
        if (browser->question().isEmpty()) return;
        if (!window) {
            if (m_view->isVisible()) return;
            open();
            whenShown([this] { Q_EMIT filesRequested(); });
            return;
        }
        if (!window->view->isVisible()) window->view->show();
        m_lastFilesWindow = window->view.get();
        raiseFilesWindow();
    });
}

bool LauncherController::filesWorking() const
{
    if (m_fileBrowser && m_fileBrowser->working()) return true;
    return std::any_of(m_filesWindows.cbegin(), m_filesWindows.cend(),
                       [](const auto &window) { return window->browser && window->browser->working(); });
}

void LauncherController::setRecentUse(RecentUse *recent)
{
    m_recent = recent;
    recent->setExcluded([this](const QString &applicationId, const QString &) {
        return m_pinned.contains(applicationId) || !openWindowFor(applicationId).isEmpty()
            || (m_catalog && m_catalog->isHiddenApplication(applicationId));
    });
    connect(this, &LauncherController::contextChanged, recent, &RecentUse::refilter);
    connect(&m_shares, &ScreenShareProvider::changed, recent, [this] {
        m_recent->setWithheld(!m_shares.activities().isEmpty());
    });
}

void LauncherController::setOpenWindows(OpenWindows *windows)
{
    m_openWindows = windows;
    // A window opening or closing while Search is seen, where Kadunce does
    // not say what is open; a burst of changes is read once.
    auto *settle = new QTimer(this);
    settle->setSingleShot(true);
    settle->setInterval(150);
    connect(windows, &OpenWindows::changed, settle, qOverload<>(&QTimer::start));
    connect(settle, &QTimer::timeout, this, [this] {
        if (m_contextFromKadunce || m_contextPending || !(m_view->isVisible() || filesWindowOpen())) return;
        takeContext(false, QString());
    });
}

int LauncherController::activateRecentIfOpen(int row)
{
    // Only a recent application: a recent file opens in its application,
    // even when that application is open.
    if (!m_recent || m_recent->kindFor(row) != QStringLiteral("application")) return 0;
    return bringForward(m_recent->applicationFor(row));
}

bool LauncherController::beginGuestRecentLaunch(int row)
{
    return m_recent ? prepareGuestIdentity(m_recent->applicationFor(row)) : false;
}

void LauncherController::showFiles()
{
    if (filesWindowOpen()) {
        showFilesWindow();
        return;
    }
    if (!openOrOpening()) open();
    whenShown([this] { Q_EMIT filesRequested(); });
}

void LauncherController::raiseFilesWindow()
{
    FilesWindow *window = frontFilesWindow();
    if (!window) return;
    // Through the window list, which also brings a minimized window back;
    // the window itself, where that list cannot.
    if (bringForward(QString::fromLatin1(FilesApplicationId)) == 1) return;
    window->view->showNormal();
    window->view->raise();
    window->view->requestActivate();
}

void LauncherController::reveal(const QStringList &locations, bool properties, const QString &action)
{
    QStringList paths;
    QList<QUrl> elsewhere;
    for (const auto &location : locations) {
        const QUrl url = QUrl::fromUserInput(location, QString(), QUrl::AssumeLocalFile);
        if (url.isLocalFile()) paths.append(QDir::cleanPath(QFileInfo(url.toLocalFile()).absoluteFilePath()));
        else if (url.isValid()) elsewhere.append(url.adjusted(QUrl::RemoveFilename));
    }
    if (!elsewhere.isEmpty()) handOn(elsewhere);
    if (paths.isEmpty() || !m_fileBrowser) return;
    showFiles();
    whenShown([this, paths, properties, action] { filesTarget()->reveal(paths, properties, action); });
}

void LauncherController::handOn(const QList<QUrl> &urls)
{
    const auto dolphin = KService::serviceByDesktopName(QStringLiteral("org.kde.dolphin"));
    if (!dolphin) {
        if (!m_fileBrowser) return;
        showFiles();
        whenShown([this, place = urls.first().toDisplayString()] {
            filesTarget()->setStatus(i18n("Files cannot open %1, and Dolphin is not installed.", place));
        });
        return;
    }
    auto *job = new KIO::ApplicationLauncherJob(dolphin);
    job->setUrls(urls);
    connect(job, &KJob::result, this, [this]() { if (!m_view->isVisible()) finishOrDeferQuit(); });
    job->start();
}

void LauncherController::finishOrDeferQuit(bool keepReady)
{
    m_quitAfterFiles = true;
    // Files' and the modes' own windows keep the launcher, and with it Files,
    // running.
    if (ownWindowOpen()) return;
    if (m_carrying || filesWorking()) return;
    // Closed, the launcher stays ready, hidden, so the next open shows at
    // once; it gives back what it drew with. One whose program was
    // replaced since it started leaves, so an update takes effect.
    if (keepReady && stayReady()) {
        m_release.start();
        return;
    }
    // A copy that just failed is told to Ambient before the launcher goes.
    if (m_fileBrowser && m_fileBrowser->failedJustNow()) m_lateQuit.start();
    else QCoreApplication::quit();
}

bool LauncherController::stayReady() const
{
    if (qEnvironmentVariableIsSet("TETTEGOUCHE_QUIT_ON_CLOSE")) return false;
    if (!KSharedConfig::openConfig(QStringLiteral("tettegoucherc"))->group(QStringLiteral("Launcher"))
             .readEntry("StayReady", true)) return false;
    const QFileInfo program(m_program);
    return program.exists() && program.lastModified() == m_programModified;
}

void LauncherController::setProgram(const QString &path)
{
    // Qt reads the program's path once, so it stays the installed program's
    // even after the file this process runs from was replaced.
    m_program = path;
    m_programModified = QFileInfo(path).lastModified();
}

bool LauncherController::programReplaced() const
{
    const QFileInfo program(m_program);
    return program.exists() && program.lastModified() != m_programModified;
}

bool LauncherController::handOver(const QStringList &request)
{
    // Shown, or holding Files' window, a copy or a carry, it keeps the
    // request, and leaves once it closes.
    if (openOrOpening() || ownWindowOpen() || m_carrying || filesWorking() || !programReplaced())
        return false;
    // Its name goes first, so the new program finds no launcher to hand the
    // request back to and waits for this one's lock instead.
    auto session = QDBusConnection::sessionBus();
    const QString name = QStringLiteral("io.github.carlsonjm.Tettegouche");
    const bool named = session.unregisterService(name);
    if (!QProcess::startDetached(m_program, m_startedWith + request)) {
        if (named) session.registerService(name);
        return false;
    }
    // After this answer has gone.
    QTimer::singleShot(0, qApp, &QCoreApplication::quit);
    return true;
}

// The Context Bar along the top of Search's display, which a full Search
// stops below as it stops above the dock. Each display has its own bar, so a
// display that has none takes none. Read with the dock's band, whenever that
// is read.
void LauncherController::readContextBar()
{
    const auto *screen = placedScreen();
    const quint64 generation = ++m_barGeneration;
    m_barRetried = false;
    if (!screen) {
        m_contextBar = 0;
        return;
    }
    askContextBar(screen->name(), generation, 250);
}

// The bar's shell can be slow to answer, most of all just after sign-in. An
// unanswered read keeps the height already known and asks once more, longer,
// rather than letting a full Search run over the bar. Only an answer, or no
// bar on the bus at all, sets it to none.
void LauncherController::askContextBar(const QString &outputName, quint64 generation, int timeout)
{
    QDBusMessage request = QDBusMessage::createMethodCall(
        QStringLiteral("co.goodinput.ContextBar"), QStringLiteral("/ContextBar"),
        QStringLiteral("co.goodinput.ContextBar"), QStringLiteral("clockExtent"));
    request << outputName;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(request, timeout), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, generation, outputName] {
        watcher->deleteLater();
        const QDBusPendingReply<QString> reply = *watcher;
        if (generation != m_barGeneration) return;
        if (reply.isError() && reply.error().type() != QDBusError::ServiceUnknown) {
            if (!m_barRetried) {
                m_barRetried = true;
                askContextBar(outputName, generation, 1500);
            }
            return;
        }
        const int bar = reply.isError() ? 0 : contextBarHeight(reply.value().toUtf8());
        if (bar == m_contextBar) return;
        m_contextBar = bar;
        Q_EMIT guestChanged();
    });
}

void LauncherController::readDockBand()
{
    readContextBar();
    const auto *screen = placedScreen();
    if (!screen) {
        m_dockBand = 0;
        return;
    }
    // One dock answers on the bus for the display it presents; the others are
    // its copies, so a display it does not answer for takes the same band.
    // A display it answers for as not presenting there has none: Search
    // fills down to the screen's edge.
    const quint64 generation = ++m_dockGeneration;
    const auto ask = [](const QString &outputName) {
        QDBusMessage request = bottomSurfaceMethod(QStringLiteral("dockExtent"));
        request << outputName;
        return QDBusConnection::sessionBus().asyncCall(request, 250);
    };
    const auto settle = [this, generation](int band) {
        if (generation != m_dockGeneration || band == m_dockBand) return;
        m_dockBand = band;
        Q_EMIT guestChanged();
    };
    auto *here = new QDBusPendingCallWatcher(ask(screen->name()), this);
    connect(here, &QDBusPendingCallWatcher::finished, this, [this, here, ask, settle] {
        here->deleteLater();
        const QDBusPendingReply<QString> reply = *here;
        const QByteArray payload = reply.isError() ? QByteArray() : reply.value().toUtf8();
        if (payload.isEmpty()) {
            settle(0);
            return;
        }
        const int band = dockBandHeight(payload);
        if (band != 0 || isDockExtent(payload)) {
            settle(band);
            return;
        }
        auto *any = new QDBusPendingCallWatcher(ask(QString()), this);
        connect(any, &QDBusPendingCallWatcher::finished, this, [any, settle] {
            any->deleteLater();
            const QDBusPendingReply<QString> elsewhere = *any;
            settle(elsewhere.isError() ? 0 : dockBandHeight(elsewhere.value().toUtf8()));
        });
    });
}

void LauncherController::floatOn(const QString &outputName)
{
    if (outputName.isEmpty()) return;
    for (QScreen *screen : QGuiApplication::screens()) {
        if (screen->name() != outputName) continue;
        placeOn(screen);
        return;
    }
}

void LauncherController::placeOn(QScreen *screen)
{
    m_screen = screen;
    m_view->setScreen(screen);
    if (auto *surface = LayerShellQt::Window::get(m_view)) surface->setScreen(screen);
    // The whole display, where it sits: a window left at the origin is taken
    // by Qt for whichever display is there.
    m_view->setGeometry(screen->geometry());
}

QScreen *LauncherController::placedScreen() const
{
    return m_screen ? m_screen.data() : m_view->screen();
}

void LauncherController::askGuest()
{
    m_guestMode = false;
    if (!m_guestAllowed) {
        present();
        return;
    }
    m_guestWait.start();
    // An answer still on its way, asked by an open closed before it came,
    // answers this open too: a second ask would cross with it.
    if (m_guestAsking) return;
    m_guestAsking = true;
    const quint64 generation = m_guestGeneration;
    const auto answered = [this, generation](QDBusPendingCallWatcher *watcher) {
        watcher->deleteLater();
        return generation == m_guestGeneration;
    };
    // Kadunce knows the launcher by its own connection's name. Its answer is
    // heard however late it comes, so a place it made is always given back.
    const auto begin = [this, answered] {
        auto *watcher = new QDBusPendingCallWatcher(Kadunce::ask(QStringLiteral("beginLauncherGuest"),
            {QDBusConnection::sessionBus().baseService()}), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, answered] {
            if (!answered(watcher)) return;
            m_guestAsking = false;
            const QDBusPendingReply<QString> reply = *watcher;
            takeGuest(reply.isError() ? QByteArray() : reply.value().toUtf8());
        });
    };
    // Launcher-guest protocols 3 and 4 are spoken; 4 adds sizeGuest.
    if (m_guestProtocol == 3 || m_guestProtocol == 4) {
        begin();
        return;
    }
    auto *watcher = new QDBusPendingCallWatcher(
        Kadunce::ask(QStringLiteral("launcherGuestProtocolVersion"), {}, 350), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, answered, begin] {
        if (!answered(watcher)) return;
        const QDBusPendingReply<int> reply = *watcher;
        if (!reply.isError()) m_guestProtocol = reply.value();
        if ((m_guestProtocol == 3 || m_guestProtocol == 4) && m_opening) {
            begin();
            return;
        }
        m_guestAsking = false;
        takeGuest({});
    });
}

void LauncherController::takeGuest(const QByteArray &answer)
{
    QJsonParseError error;
    const QJsonDocument document = QJsonDocument::fromJson(answer, &error);
    const QJsonObject root = document.object();
    const QJsonObject card = root.value(QStringLiteral("card")).toObject();
    const bool accepted = error.error == QJsonParseError::NoError
        && root.value(QStringLiteral("protocol")).toInt() == m_guestProtocol
        && root.value(QStringLiteral("accepted")).toBool();
    if (!m_opening) {
        // Closed, or shown on its own, before Kadunce answered: the place it
        // made in Spread is given back.
        if (accepted) Kadunce::tell(QStringLiteral("endLauncherGuest"));
        return;
    }
    if (!accepted || card.isEmpty()) {
        if (accepted) Kadunce::tell(QStringLiteral("endLauncherGuest"));
        // Declined, Kadunce may name the display the person is working
        // on; the launcher floats there.
        else if (error.error == QJsonParseError::NoError)
            floatOn(root.value(QStringLiteral("output")).toString());
        present();
        return;
    }
    m_guestMode = true;

    const QString outputName =
        root.value(QStringLiteral("output")).toString();
    QScreen *guestScreen = nullptr;
    for (QScreen *screen : QGuiApplication::screens()) {
        if (screen->name() == outputName) {
            guestScreen = screen;
            break;
        }
    }
    if (!guestScreen) {
        endGuestLease();
        present();
        return;
    }

    placeOn(guestScreen);
    const QRect globalCard(
        card.value(QStringLiteral("x")).toInt(),
        card.value(QStringLiteral("y")).toInt(),
        card.value(QStringLiteral("width")).toInt(),
        card.value(QStringLiteral("height")).toInt());
    m_guestRect = globalCard.translated(
        -guestScreen->geometry().topLeft());
    m_compactGuestRect = m_guestRect;
    // Protocol 4 names the row's middle card, which Search centres on and
    // meets top and bottom at Medium; the guest's own place may be larger.
    const auto row = root.value(QStringLiteral("row")).toObject();
    m_guestCardRect = row.isEmpty() ? m_guestRect
        : QRect(row.value(QStringLiteral("x")).toInt(), row.value(QStringLiteral("y")).toInt(),
                row.value(QStringLiteral("width")).toInt(), row.value(QStringLiteral("height")).toInt())
              .translated(-guestScreen->geometry().topLeft());
    m_guestSized = false;
    const auto active = root.value(QStringLiteral("active")).toObject();
    m_activeGuestRect = QRect(active.value(QStringLiteral("x")).toInt(),
        active.value(QStringLiteral("y")).toInt(),
        active.value(QStringLiteral("width")).toInt(),
        active.value(QStringLiteral("height")).toInt()).translated(-guestScreen->geometry().topLeft());
    m_guestExpansionSupported = root.value(QStringLiteral("presentationCapability")).toInt() == 1
        && QRect(QPoint(), guestScreen->geometry().size()).contains(m_activeGuestRect);
    if (!m_guestRect.isValid()) {
        endGuestLease();
        present();
        return;
    }
    constexpr int InputSafety = 16;
    m_view->setMask(QRegion(m_guestRect.adjusted(
        -InputSafety, -InputSafety, InputSafety, InputSafety)));
    m_guestMode = true;
    present();
}

void LauncherController::endGuestLease()
{
    ++m_presentationGeneration;
    const bool wasExpanded = m_drawerExpanded;
    m_drawerExpanded = false;
    m_requestedExpanded = false;
    m_expansionChosen = false;
    // Search is told it is back at its own size as it goes, so it opens next
    // at that size rather than shrinking into it from full screen.
    if (!m_guestMode) {
        if (wasExpanded) Q_EMIT guestChanged();
        return;
    }
    Kadunce::tell(QStringLiteral("endLauncherGuest"));
    m_guestMode = false;
    m_view->setMask(QRegion());
    Q_EMIT guestChanged();
}

void LauncherController::takeContext(bool answered, const QString &payload)
{
    if (answered && m_context.update(payload)) {
        m_contextFromKadunce = true;
    } else {
        m_contextFromKadunce = false;
        if (m_openWindows && m_openWindows->available()) m_context.update(m_openWindows->context());
        else m_context.clear();
    }
    Q_EMIT contextChanged();
}

void LauncherController::refreshContextBlocking()
{
    ++m_contextGeneration;
    m_contextPending = false;
    const QDBusReply<QString> reply = Kadunce::call(QStringLiteral("workspaceContext"), {}, 500);
    takeContext(reply.isValid(), reply.isValid() ? reply.value() : QString());
}

void LauncherController::refreshContext()
{
    const auto generation = ++m_contextGeneration;
    m_contextPending = true;
    auto *watcher = new QDBusPendingCallWatcher(Kadunce::ask(QStringLiteral("workspaceContext")), this);
    connect(watcher, &QDBusPendingCallWatcher::finished,
            this, [this, watcher, generation]() {
        watcher->deleteLater();
        if (generation != m_contextGeneration) return;
        m_contextPending = false;
        const QDBusPendingReply<QString> reply = *watcher;
        takeContext(!reply.isError(), reply.isError() ? QString() : reply.value());
    });
}
