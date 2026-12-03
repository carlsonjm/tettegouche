/* SPDX-License-Identifier: GPL-2.0-or-later */

#include "TettegoucheApplet.h"
#include "ActivityModel.h"
#include "DockLayoutPins.h"
#include "IslandShare.h"
#include "LauncherKeys.h"
#include "NotesDoor.h"
#include "NotesIslandProvider.h"
#include "ProductName.h"
#include "QuickNote.h"
#include "shared/SuiteSettings.h"

#include <KConfigGroup>
#include <KConfigLoader>
#include <KSharedConfig>
#include <KPluginFactory>
#include <KIO/CommandLauncherJob>
#include <KService>
#include <QStandardPaths>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QDBusVariant>
#include <QElapsedTimer>
#include <QQuickItem>
#include <QTime>
#include <QTimer>
#include <Plasma/Containment>
#include <PlasmaQuick/AppletQuickItem>
#include <LayerShellQt/Window>
#include <QQuickWindow>
#include <QScreen>
#include <QWindow>

#include <algorithm>
#include <cmath>
#include <chrono>

namespace
{
const QString LauncherService = QStringLiteral("io.github.carlsonjm.Tettegouche");
// How long a launcher just started is taken to be on its way, until its name
// is on the bus.
constexpr int StartingMs = 5000;
// How long after the panel starts a launcher is warmed, so it does not
// compete with the desktop's own first frames.
constexpr int WarmAfterMs = 1500;
// One launcher serves every widget in a Plasma process; the first widget with
// a dot warms it.
bool warmed = false;
}

namespace
{
// Every Search in this shell, for sharing the islands out on each panel.
QList<TettegoucheApplet *> &everySearch()
{
    static QList<TettegoucheApplet *> widgets;
    return widgets;
}
}

TettegoucheApplet::TettegoucheApplet(QObject *parent,
                                     const KPluginMetaData &data,
                                     const QVariantList &args)
    : Plasma::Applet(parent, data, args)
    , m_productName(tettegouche::productName())
{
    everySearch().append(this);
    // Menus and the widget's title read the shown name; where Shuffle is
    // absent, the title stays the one metadata.json gives.
    if (tettegouche::shuffleInstalled()) {
        setTitle(m_productName);
    }
    setHasConfigurationInterface(true);
    suite::openConfigureInSuiteSettings(this, QStringLiteral("search"));

    // The launcher is a process of its own, started in a scope of its own,
    // so restarting or removing the panel leaves it and its work running. It
    // is known by its name on the bus.
    auto *launcher = new QDBusServiceWatcher(LauncherService, QDBusConnection::sessionBus(),
        QDBusServiceWatcher::WatchForRegistration | QDBusServiceWatcher::WatchForUnregistration, this);
    connect(launcher, &QDBusServiceWatcher::serviceRegistered, this, [this] { setLauncherRunning(true); });
    connect(launcher, &QDBusServiceWatcher::serviceUnregistered, this, [this] { setLauncherRunning(false); });
    if (QDBusConnectionInterface *bus = QDBusConnection::sessionBus().interface()) {
        auto *watcher = new QDBusPendingCallWatcher(bus->asyncCall(QStringLiteral("NameHasOwner"), LauncherService), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher] {
            watcher->deleteLater();
            const QDBusPendingReply<bool> reply = *watcher;
            if (reply.isError()) return;
            if (reply.value()) setLauncherRunning(true);
            // None running as Plasma starts: one is started hidden, so the
            // first touch finds Search ready rather than starting it.
            else QTimer::singleShot(WarmAfterMs, this, &TettegoucheApplet::warmLauncher);
        });
    }
    m_starting.setSingleShot(true);
    m_starting.setInterval(StartingMs);
    connect(&m_starting, &QTimer::timeout, this, [this] {
        // Started, it never came: nothing is open.
        if (m_launcherRunning) return;
        m_launcherShown = false;
        Q_EMIT launcherActiveChanged();
    });
    QDBusConnection::sessionBus().connect(LauncherService,
        QStringLiteral("/Launcher"), LauncherService,
        QStringLiteral("shown"), this, SLOT(launcherShown(bool)));
    QDBusConnection::sessionBus().connect(LauncherService,
        QStringLiteral("/Launcher"), LauncherService,
        QStringLiteral("showing"), this, SLOT(launcherShowing(QString,bool)));
    QDBusConnection::sessionBus().connect(LauncherService,
        QStringLiteral("/Launcher"), LauncherService,
        QStringLiteral("islandRequested"), this, SLOT(launcherIslandRequested(QString,QString)));

    // Search's key, bare Meta, activates the widget; its button launches it.
    connect(this, &Plasma::Applet::activated, this, [this] {
        startLauncher(setting(QStringLiteral("useKadunce"), true), {}, {}, {}, true);
    });
    m_keys = LauncherKeys::acquire();
    m_keys->attach(this, [this](const QString &drawer) { openDrawer(drawer); });
    // Once the widget's settings are read.
    QTimer::singleShot(0, this, &TettegoucheApplet::refreshPearlDoors);

    const QString fixture = qEnvironmentVariable("TETTE_AMBIENT_FIXTURE");
    if (fixture == QStringLiteral("transfer-media") || fixture == QStringLiteral("paused")) {
        const QVariantMap transfer{
            {QStringLiteral("id"), QStringLiteral("transfer-1")},
            {QStringLiteral("generation"), 1},
            {QStringLiteral("kind"), QStringLiteral("transfer")},
            {QStringLiteral("state"), QStringLiteral("running")},
            {QStringLiteral("source"), QStringLiteral("Files")},
            {QStringLiteral("icon"), QStringLiteral("folder-download-symbolic")},
            {QStringLiteral("title"), QStringLiteral("Fedora.iso")},
            {QStringLiteral("progress"), 0.68},
            {QStringLiteral("processedBytes"), 3200000000.0},
            {QStringLiteral("totalBytes"), 4700000000.0},
            {QStringLiteral("capabilities"), QVariantMap{{QStringLiteral("cancel"), true}}},
        };
        const QVariantMap media{
            {QStringLiteral("id"), QStringLiteral("media-1")},
            {QStringLiteral("generation"), 1},
            {QStringLiteral("kind"), QStringLiteral("media")},
            {QStringLiteral("state"), fixture == QStringLiteral("paused")
                 ? QStringLiteral("paused") : QStringLiteral("playing")},
            {QStringLiteral("source"), QStringLiteral("Player")},
            {QStringLiteral("icon"), QStringLiteral("audio-x-generic-symbolic")},
            {QStringLiteral("title"), QStringLiteral("Houdini")},
            {QStringLiteral("artist"), QStringLiteral("Dua Lipa")},
            {QStringLiteral("positionUs"), 161000000.0},
            {QStringLiteral("sampledAtMonotonicUs"), static_cast<double>(monotonicNowUs())},
            {QStringLiteral("durationUs"), 185000000.0},
            {QStringLiteral("rate"), 1.0},
            {QStringLiteral("capabilities"), QVariantMap{
                 {QStringLiteral("play"), true}, {QStringLiteral("pause"), true},
                 {QStringLiteral("previous"), true}, {QStringLiteral("next"), true}}},
        };
        m_ambientActivities = {transfer, media};
    } else {
        m_activities = ActivityModel::acquire();
        m_quickNote = new QuickNote(this);
        m_dockLayouts = new DockLayoutPins(QDBusConnection::sessionBus(), this);
        connect(m_dockLayouts, &DockLayoutPins::changed, this, &TettegoucheApplet::dockLayoutsChanged);
        connect(m_dockLayouts, &DockLayoutPins::layoutsRequested, this,
                [this](const QString &output) { Q_EMIT islandRequested(QStringLiteral("layouts"), output); });
        connect(m_activities.get(), &ActivityModel::changed, this, [this] {
            setAmbientActivities(m_activities->activities());
        });
        connect(m_activities.get(), &ActivityModel::driveOpenRequested, this, [this](const QString &udi) {
            startLauncher(setting(QStringLiteral("useKadunce"), true), {}, {}, udi);
        });
        connect(m_activities.get(), &ActivityModel::revealRequested, this, [this](const QString &path) {
            startLauncher(setting(QStringLiteral("useKadunce"), true), path);
        });
        connect(m_activities->core(), &CoreFactProvider::layoutsChanged, this, &TettegoucheApplet::layoutsChanged);
        connect(m_activities->core(), &CoreFactProvider::currentLayoutRead, this, &TettegoucheApplet::nameWorkspace);
        setAmbientActivities(m_activities->activities());
    }
}

QString TettegoucheApplet::productName() const
{
    return m_productName;
}

bool TettegoucheApplet::launcherActive() const
{
    return (m_launcherRunning || m_starting.isActive()) && m_launcherShown;
}

void TettegoucheApplet::launcherShown(bool visible)
{
    if ((!m_launcherRunning && !m_starting.isActive()) || visible == m_launcherShown) return;
    m_launcherShown = visible;
    if (!visible) clearLauncherShowing();
    Q_EMIT launcherActiveChanged();
}

void TettegoucheApplet::launcherShowing(const QString &mode, bool loading)
{
    if (mode == m_launcherMode && loading == m_launcherLoading) return;
    m_launcherMode = mode;
    m_launcherLoading = loading;
    Q_EMIT launcherShowingChanged();
}

void TettegoucheApplet::clearLauncherShowing()
{
    launcherShowing(QString(), false);
}

void TettegoucheApplet::setLauncherRunning(bool running)
{
    if (running == m_launcherRunning) return;
    m_launcherRunning = running;
    if (running) {
        m_starting.stop();
    } else {
        m_launcherShown = false;
        clearLauncherShowing();
        // A launcher that left for one with the widget's new settings.
        if (m_leaving) {
            m_leaving = false;
            const Request request = m_pending;
            m_pending = {};
            start(request);
        }
    }
    Q_EMIT launcherActiveChanged();
}

QVariantList TettegoucheApplet::ambientActivities() const
{
    return m_ambientActivities;
}

void TettegoucheApplet::setAmbientActivities(const QVariantList &activities)
{
    if (m_ambientActivities == activities) {
        return;
    }
    m_ambientActivities = activities;
    Q_EMIT ambientActivitiesChanged();
}

int TettegoucheApplet::availablePanelWidth(QQuickItem *visualParent, int minimumWidth, int gap) const
{
    return suite::panelRoom(const_cast<TettegoucheApplet *>(this), visualParent, minimumWidth, gap,
                            suite::Toward::After);
}

void TettegoucheApplet::watchPanelGeometry(QQuickItem *visualParent)
{
    m_panelWatch.follow(this, visualParent, [this] { Q_EMIT panelGeometryChanged(); });
}

void TettegoucheApplet::invokeActivity(const QString &id, int generation, const QString &action,
                                       const QVariant &value)
{
    if (id.isEmpty() || generation < 0 || action.isEmpty()) {
        return;
    }
    Q_EMIT activityActionInvoked(id, generation, action);
    if (!m_activities) return;
    if (action == QLatin1String("showInFiles")) {
        const auto url = m_activities->destinationForReveal(id, generation);
        if (url.isLocalFile()) {
            m_activities->revealed(id, generation);
            startLauncher(setting(QStringLiteral("useKadunce"), true), url.toLocalFile());
        }
    } else m_activities->invoke(id, generation, action, value);
}

void TettegoucheApplet::setIslandsShown(const QStringList &sorts)
{
    if (sorts == m_islandsShown) {
        return;
    }
    m_islandsShown = sorts;
    Q_EMIT islandsShownChanged();
    shareIslands();
}

void TettegoucheApplet::shareIslands()
{
    // Panel by panel, in the widgets' own order there: the order they were
    // added in, which their ids keep.
    QList<TettegoucheApplet *> pending = everySearch();
    while (!pending.isEmpty()) {
        const Plasma::Containment *panel = pending.first()->containment();
        QList<TettegoucheApplet *> onPanel;
        for (TettegoucheApplet *widget : std::as_const(pending)) {
            if (widget->containment() == panel) onPanel.append(widget);
        }
        for (TettegoucheApplet *widget : std::as_const(onPanel)) pending.removeAll(widget);
        std::sort(onPanel.begin(), onPanel.end(), [](const TettegoucheApplet *a, const TettegoucheApplet *b) {
            return a->id() < b->id();
        });
        QList<QStringList> shown;
        for (const TettegoucheApplet *widget : std::as_const(onPanel)) shown.append(widget->m_islandsShown);
        // A widget with no panel yet shares with no one.
        const QList<QStringList> left = panel ? islandsLeftToOthers(shown) : QList<QStringList>(shown.size());
        for (qsizetype i = 0; i < onPanel.size(); ++i) {
            if (onPanel.at(i)->m_islandsLeft != left.at(i)) {
                onPanel.at(i)->m_islandsLeft = left.at(i);
                Q_EMIT onPanel.at(i)->islandsLeftChanged();
            }
        }
    }
}

TettegoucheApplet::~TettegoucheApplet()
{
    everySearch().removeAll(this);
    shareIslands();
    if (m_activities) m_activities->showNoteIsland(this, false);
}

void TettegoucheApplet::showNoteIsland(bool shown)
{
    if (m_activities) m_activities->showNoteIsland(this, shown);
}

qint64 TettegoucheApplet::monotonicNowUs() const
{
    using namespace std::chrono;
    return duration_cast<microseconds>(steady_clock::now().time_since_epoch()).count();
}

QRectF TettegoucheApplet::screenRect(QQuickItem *item) const
{
    if (!item || !item->window()) {
        return {};
    }
    const QPointF topLeft = item->mapToGlobal(QPointF(0, 0));
    const QScreen *screen = item->window()->screen();
    const QPointF origin = screen ? QPointF(screen->geometry().topLeft()) : QPointF();
    return QRectF(topLeft - origin, QSizeF(item->width(), item->height()));
}

QString TettegoucheApplet::screenName(QQuickItem *item) const
{
    const QScreen *screen = item && item->window() ? item->window()->screen() : nullptr;
    return screen ? screen->name() : QString();
}

bool TettegoucheApplet::claimIsland(const QString &kind)
{
    static QElapsedTimer since;
    static QString lastKind;
    if (since.isValid() && lastKind == kind && since.elapsed() < 1000) return false;
    lastKind = kind;
    since.start();
    return true;
}

void TettegoucheApplet::typeInSearch(const QString &words)
{
    const QString executable = QStandardPaths::findExecutable(QStringLiteral("tettegouche"));
    if (executable.isEmpty() || words.trimmed().isEmpty()) return;
    // A launcher already running takes the words from this one, which then
    // leaves; otherwise this one opens with them.
    QStringList flags = launchFlags();
    flags << QStringLiteral("--typed") << words;
    auto *job = new KIO::CommandLauncherJob(executable, flags, this);
    job->setDesktopName(QStringLiteral("io.github.carlsonjm.Tettegouche"));
    job->start();
}

void TettegoucheApplet::launcherIslandRequested(const QString &kind, const QString &output)
{
    Q_EMIT islandRequested(kind, output);
}

bool TettegoucheApplet::keepsLayouts() const
{
    return m_activities && m_activities->core()->keepsLayouts();
}

QVariantList TettegoucheApplet::layouts() const
{
    QVariantList listed;
    if (!m_activities) return listed;
    for (const auto &layout : m_activities->core()->layouts()) listed.append(layout);
    return listed;
}

QObject *TettegoucheApplet::quickNote() const
{
    return m_quickNote;
}

bool TettegoucheApplet::dockPinsLayouts() const
{
    return m_dockLayouts && m_dockLayouts->present();
}

QStringList TettegoucheApplet::dockLayouts() const
{
    return m_dockLayouts ? m_dockLayouts->pinned() : QStringList();
}

void TettegoucheApplet::pinLayoutToDock(const QString &id, bool pin)
{
    if (m_dockLayouts) m_dockLayouts->pin(id, pin);
}

int TettegoucheApplet::layoutsAway() const
{
    return m_activities ? m_activities->core()->layoutsAway() : 0;
}

void TettegoucheApplet::readCurrentLayout()
{
    m_currentLayout.clear();
    Q_EMIT currentLayoutChanged();
    if (m_activities) m_activities->core()->readCurrentLayout();
    else nameWorkspace({{QStringLiteral("available"), false}});
}

// KWin names its virtual desktops; Core gives the one in use by its id.
void TettegoucheApplet::nameWorkspace(QVariantMap layout)
{
    const auto id = layout.value(QStringLiteral("workspace")).toString();
    const auto show = [this](const QVariantMap &named) {
        m_currentLayout = named;
        Q_EMIT currentLayoutChanged();
    };
    if (id.isEmpty()) {
        show(layout);
        return;
    }
    auto get = QDBusMessage::createMethodCall(QStringLiteral("org.kde.KWin"), QStringLiteral("/VirtualDesktopManager"),
        QStringLiteral("org.freedesktop.DBus.Properties"), QStringLiteral("Get"));
    get.setArguments({QStringLiteral("org.kde.KWin.VirtualDesktopManager"), QStringLiteral("desktops")});
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(get, 1000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [watcher, layout, id, show]() mutable {
        watcher->deleteLater();
        const QDBusPendingReply<QDBusVariant> reply = *watcher;
        const auto desktops = reply.isError() ? QVariant() : reply.value().variant();
        if (desktops.canConvert<QDBusArgument>()) {
            // Each desktop is (position, id, name).
            const auto argument = desktops.value<QDBusArgument>();
            argument.beginArray();
            while (!argument.atEnd()) {
                uint position = 0;
                QString desktop, name;
                argument.beginStructure();
                argument >> position >> desktop >> name;
                argument.endStructure();
                if (desktop == id) layout.insert(QStringLiteral("workspaceName"), name);
            }
            argument.endArray();
        }
        show(layout);
    });
}

void TettegoucheApplet::saveLayout(const QString &name, const QVariantList &groups, bool atSignIn)
{
    if (m_activities) m_activities->core()->saveLayout(name, groups, atSignIn);
}

void TettegoucheApplet::openLayout(const QString &id)
{
    if (m_activities) m_activities->core()->openLayout(id);
}

void TettegoucheApplet::removeLayout(const QString &id)
{
    if (m_activities) m_activities->core()->removeLayout(id);
}

void TettegoucheApplet::setLayoutAtSignIn(const QString &id, bool on)
{
    if (m_activities) m_activities->core()->setLayoutAtSignIn(id, on);
}

bool TettegoucheApplet::prepareIslandSurface(QWindow *window, QQuickItem *panelItem) const
{
    // The open island goes on the display the panel is on. The panel's window
    // knows it; asked from QML, a panel window gives no screen at all.
    QScreen *screen = panelItem && panelItem->window() ? panelItem->window()->screen() : nullptr;
    if (!window || !screen) {
        return false;
    }
    window->setScreen(screen);
    // A clear top-layer surface over the whole display, as the launcher's:
    // it reserves nothing, stays under the on-screen keys in the overlay
    // layer, and takes the keyboard so Esc closes it.
    auto *surface = LayerShellQt::Window::get(window);
    surface->setScreen(screen);
    surface->setScope(QStringLiteral("tettegouche-island"));
    surface->setLayer(LayerShellQt::Window::LayerTop);
    LayerShellQt::Window::Anchors anchors;
    anchors.setFlag(LayerShellQt::Window::AnchorTop);
    anchors.setFlag(LayerShellQt::Window::AnchorBottom);
    anchors.setFlag(LayerShellQt::Window::AnchorLeft);
    anchors.setFlag(LayerShellQt::Window::AnchorRight);
    surface->setAnchors(anchors);
    surface->setDesiredSize(QSize(0, 0));
    surface->setExclusiveZone(-1);
    surface->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityExclusive);
    surface->setActivateOnShow(true);
    window->setGeometry(screen->geometry());
    return true;
}

void TettegoucheApplet::launch(bool useKadunce)
{
    startLauncher(useKadunce);
}

void TettegoucheApplet::openDrawer(const QString &drawer)
{
    // "note" is the quick note, and "note:" with a note's id that note, each
    // on the notes application's own card; on its page in Search's Notes
    // where the application cannot take it.
    const bool note = drawer == QLatin1String("note")
        || (drawer.startsWith(QLatin1String("note:")) && drawer.size() > 5);
    if (drawer != QLatin1String("apps") && drawer != QLatin1String("files")
        && drawer != QLatin1String("notes") && drawer != QLatin1String("helpers") && !note) return;
    if (note && NotesIslandProvider::openOnCard(drawer.mid(5), this)) return;
    startLauncher(setting(QStringLiteral("useKadunce"), true), {}, drawer);
}

void TettegoucheApplet::refreshPearlDoors()
{
    setPearlDoors();
}

void TettegoucheApplet::setPearlDoors()
{
    QStringList doors{QStringLiteral("apps"), QStringLiteral("files")};
    // Notes as Search's first screen shows its pill: offered, the pill
    // shown, and the notes application installed with its Capture action.
    if (setting(QStringLiteral("offerNotes"), true) && setting(QStringLiteral("showNotesPill"), true)) {
        if (const auto notes = KService::serviceByStorageId(QString::fromLatin1(NotesDoor::ApplicationId))) {
            const auto actions = notes->actions();
            if (std::any_of(actions.cbegin(), actions.cend(), [](const KServiceAction &action) {
                    return action.name() == QLatin1String(NotesDoor::ActionName);
                })) {
                doors << QStringLiteral("notes");
            }
        }
    }
    // The Helpers as Search shows their pill: the pill shown, and Split
    // Rock's Core running or ready to start on the session bus. With Split
    // Rock's Ask there too, the door reads Ask.
    bool ask = false;
    if (setting(QStringLiteral("showHelpersPill"), true)) {
        QDBusConnectionInterface *bus = QDBusConnection::sessionBus().interface();
        const QStringList activatable = bus ? bus->activatableServiceNames().value() : QStringList();
        const auto onBus = [bus, &activatable](const QString &name) {
            return bus && (bus->isServiceRegistered(name).value() || activatable.contains(name));
        };
        if (onBus(QStringLiteral("io.github.carlsonjm.splitrock.Core"))) {
            doors << QStringLiteral("helpers");
            ask = onBus(QStringLiteral("io.github.carlsonjm.splitrock.Ask"));
        }
    }
    if (doors == m_pearlDoors && ask == m_askOffered) return;
    m_pearlDoors = doors;
    m_askOffered = ask;
    Q_EMIT pearlDoorsChanged();
}

bool TettegoucheApplet::setting(const QString &key, bool fallback)
{
    // The values Plasmoid.configuration and Plasma's scripting both change,
    // kept under the applet's Configuration group rather than beside it.
    if (KConfigLoader *scheme = configScheme()) {
        if (KConfigSkeletonItem *item = static_cast<KCoreConfigSkeleton *>(scheme)->findItem(key)) return item->property().toBool();
    }
    return config().group(QStringLiteral("Configuration")).group(QStringLiteral("General")).readEntry(key, fallback);
}

QString TettegoucheApplet::setting(const QString &key, const QString &fallback)
{
    if (KConfigLoader *scheme = configScheme()) {
        if (KConfigSkeletonItem *item = static_cast<KCoreConfigSkeleton *>(scheme)->findItem(key)) return item->property().toString();
    }
    return config().group(QStringLiteral("Configuration")).group(QStringLiteral("General")).readEntry(key, fallback);
}

QStringList TettegoucheApplet::launchFlags()
{
    QStringList flags = setting(QStringLiteral("useKadunce"), true) ? QStringList{} : QStringList{QStringLiteral("--standalone")};
    // Search's first screen offers recent apps and recent files, each unless
    // its setting is off; "offerRecent" off, as older settings say, leaves
    // out both.
    const bool recent = setting(QStringLiteral("offerRecent"), true);
    const bool apps = recent && setting(QStringLiteral("recentApps"), true);
    const bool files = recent && setting(QStringLiteral("recentFiles"), true);
    if (!apps && !files) flags << QStringLiteral("--no-recent");
    else if (!apps) flags << QStringLiteral("--no-recent-apps");
    else if (!files) flags << QStringLiteral("--no-recent-files");
    // The web browser's favorites and shelves, where it is installed, each
    // unless its setting is off.
    if (!setting(QStringLiteral("savedFavorites"), true)) flags << QStringLiteral("--no-favorites");
    if (!setting(QStringLiteral("savedShelves"), true)) flags << QStringLiteral("--no-shelves");
    // It offers Notes, where the notes application is installed, unless that is off.
    if (!setting(QStringLiteral("offerNotes"), true)) {
        flags << QStringLiteral("--no-notes");
    } else {
        // The Notes mode and notes among the results are each left out on
        // their own: without the pill notes still answer a search, and
        // without the results the mode still opens.
        if (!setting(QStringLiteral("showNotesPill"), true)) flags << QStringLiteral("--no-notes-pill");
        if (!setting(QStringLiteral("notesInResults"), true)) flags << QStringLiteral("--no-notes-results");
    }
    // The Files mode can be left out too; files still answer a search.
    if (!setting(QStringLiteral("showFilesPill"), true)) flags << QStringLiteral("--no-files-pill");
    // The modes and the sections, in the order Settings gives them, where
    // it is not their first order.
    const QString modes = setting(QStringLiteral("modeOrder"), QString()).remove(QLatin1Char(' '));
    if (!modes.isEmpty() && modes != QLatin1String("apps,files,notes,people,helpers"))
        flags << QStringLiteral("--modes=") + modes;
    const QString sections = setting(QStringLiteral("sectionOrder"), QString()).remove(QLatin1Char(' '));
    if (!sections.isEmpty() && sections != QLatin1String("apps,files")
        && sections != QLatin1String("apps,favorites,shelves,files"))
        flags << QStringLiteral("--sections=") + sections;
    // Past its largest size Search rests tall, unless Compact is on.
    if (setting(QStringLiteral("compactWhenFull"), false)) flags << QStringLiteral("--compact");
    // The Helpers pill can be left out; Helpers still answer a search.
    if (!setting(QStringLiteral("showHelpersPill"), true)) flags << QStringLiteral("--no-helpers-pill");
    // The People pill is off until it is turned on.
    if (setting(QStringLiteral("showPeoplePill"), false)) flags << QStringLiteral("--people-pill");
    // Quick actions, where they are not as they come: off altogether, or
    // where the row shows, what a switch's row does, the time a day alone
    // means and the actions left out, in one argument.
    if (!setting(QStringLiteral("quickActions"), true)) {
        flags << QStringLiteral("--quick-actions=off");
    } else {
        QStringList quick;
        if (setting(QStringLiteral("quickActionsPlace"), QStringLiteral("above")) == QLatin1String("among"))
            quick << QStringLiteral("among");
        if (setting(QStringLiteral("quickSwitchesOpenPage"), false)) quick << QStringLiteral("open");
        const QString time = setting(QStringLiteral("quickReminderTime"), QStringLiteral("09:00"));
        if (time != QLatin1String("09:00") && QTime::fromString(time, QStringLiteral("HH:mm")).isValid())
            quick << QStringLiteral("at") + time;
        for (const QString &kind : {QStringLiteral("Reminder"), QStringLiteral("Note"), QStringLiteral("KeepAwake"),
                                    QStringLiteral("DoNotDisturb"), QStringLiteral("Bluetooth")}) {
            if (!setting(QStringLiteral("quickAction") + kind, true))
                quick << QStringLiteral("no") + kind;
        }
        if (!quick.isEmpty()) flags << QStringLiteral("--quick-actions=") + quick.join(QLatin1Char(','));
    }
    return flags;
}

void TettegoucheApplet::startLauncher(bool useKadunce, const QString &showFile, const QString &drawer,
                                      const QString &drive, bool toType)
{
    QStringList flags = launchFlags();
    // Activation asks for its own way into Kadunce, whatever the setting says.
    flags.removeAll(QStringLiteral("--standalone"));
    if (!useKadunce) flags.prepend(QStringLiteral("--standalone"));
    request({flags, showFile, drawer, drive, toType});
}

void TettegoucheApplet::warmLauncher()
{
    if (warmed || m_launcherRunning || m_starting.isActive() || m_leaving) return;
    // A widget without the dot only shows islands; the one with it starts
    // Search, and with its settings, so the launcher is not asked to leave
    // for them at the first touch.
    if (KConfigLoader *scheme = configScheme()) {
        if (KConfigSkeletonItem *item = static_cast<KCoreConfigSkeleton *>(scheme)->findItem(QStringLiteral("launcherPlacement"))) {
            if (item->property().toString() == QLatin1String("none")) return;
        }
    }
    // A launcher that leaves as it hides would only start and stay.
    if (qEnvironmentVariableIsSet("TETTEGOUCHE_QUIT_ON_CLOSE")
        || !KSharedConfig::openConfig(QStringLiteral("tettegoucherc"))->group(QStringLiteral("Launcher"))
                .readEntry("StayReady", true))
        return;
    const QString executable = QStandardPaths::findExecutable(QStringLiteral("tettegouche"));
    if (executable.isEmpty()) return;
    warmed = true;
    QStringList flags = launchFlags();
    flags.removeAll(QStringLiteral("--standalone"));
    if (!setting(QStringLiteral("useKadunce"), true)) flags.prepend(QStringLiteral("--standalone"));
    (new KIO::CommandLauncherJob(executable, flags << QStringLiteral("--ready"), this))->start();
}

void TettegoucheApplet::request(const Request &request)
{
    // Asked again while a launcher leaves, the latest request waits for the
    // one that takes its place.
    if (m_leaving) {
        m_pending = request;
        return;
    }
    if (!m_launcherRunning) {
        start(request);
        return;
    }
    // A launcher kept ready with other settings leaves for one started with
    // these, unless something keeps it; one that cannot be asked keeps going.
    auto leave = QDBusMessage::createMethodCall(LauncherService, QStringLiteral("/Launcher"),
        LauncherService, QStringLiteral("leaveFor"));
    leave.setArguments({request.flags});
    m_leaving = true;
    m_pending = request;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(leave, 1000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher] {
        watcher->deleteLater();
        const QDBusPendingReply<bool> reply = *watcher;
        if (!reply.isError() && reply.value()) {
            // It is going; its name leaving starts the next one. A launcher
            // that is slow to go is not waited on for ever.
            QTimer::singleShot(3000, this, [this] {
                if (!m_leaving) return;
                m_leaving = false;
                const Request waiting = m_pending;
                m_pending = {};
                forward(waiting);
            });
            return;
        }
        m_leaving = false;
        const Request waiting = m_pending;
        m_pending = {};
        forward(waiting);
    });
}

void TettegoucheApplet::forward(const Request &request)
{
    if (!m_launcherRunning) {
        start(request);
        return;
    }
    auto call = QDBusMessage::createMethodCall(LauncherService, QStringLiteral("/Launcher"), LauncherService,
        !request.showFile.isEmpty() ? QStringLiteral("showFile")
            : !request.drive.isEmpty() ? QStringLiteral("showDrive")
            : !request.drawer.isEmpty() ? QStringLiteral("openDrawer")
            : request.toType ? QStringLiteral("toggleToType") : QStringLiteral("toggle"));
    if (!request.showFile.isEmpty()) call.setArguments({request.showFile});
    else if (!request.drive.isEmpty()) call.setArguments({request.drive});
    else if (!request.drawer.isEmpty()) call.setArguments({request.drawer});
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(call), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, request] {
        watcher->deleteLater();
        // A launcher that went as it was asked is started again for it.
        const QDBusPendingReply<> reply = *watcher;
        if (reply.isError() && (reply.error().type() == QDBusError::ServiceUnknown
                                || (reply.error().type() == QDBusError::NoReply && !m_launcherRunning)))
            start(request);
    });
}

void TettegoucheApplet::start(const Request &request)
{
    const QString executable = QStandardPaths::findExecutable(QStringLiteral("tettegouche"));
    if (executable.isEmpty()) {
        return;
    }
    QStringList arguments = request.flags;
    if (!request.showFile.isEmpty()) arguments << QStringLiteral("--show-file") << request.showFile;
    else if (!request.drive.isEmpty()) arguments << QStringLiteral("--drive") << request.drive;
    else if (!request.drawer.isEmpty()) arguments << QStringLiteral("--drawer") << request.drawer;
    else if (request.toType) arguments << QStringLiteral("--type");
    // Started while another is still on its way, the new process hands its
    // request to that one once it answers.
    m_launcherShown = true;
    m_starting.start();
    Q_EMIT launcherActiveChanged();
    Q_EMIT invocationRequested();
    // In a scope of its own, as a command started from a launcher is, so the
    // panel going does not take the launcher with it. It is started as a
    // command, not as its desktop entry, so no startup is announced for it.
    auto *job = new KIO::CommandLauncherJob(executable, arguments, this);
    connect(job, &KJob::result, this, [this](KJob *started) {
        if (!started->error() || m_launcherRunning) return;
        m_starting.stop();
        m_launcherShown = false;
        Q_EMIT launcherActiveChanged();
    });
    job->start();
}

K_PLUGIN_CLASS_WITH_JSON(TettegoucheApplet, "metadata.json")

#include "TettegoucheApplet.moc"
