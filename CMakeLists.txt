cmake_minimum_required(VERSION 3.22)

project(tettegouche VERSION 1.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(ECM 6.26 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(CTest)
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

find_package(Qt6 6.10 REQUIRED COMPONENTS Core DBus Gui Qml Quick Test)
find_package(KF6 6.26 REQUIRED COMPONENTS Bookmarks Config CoreAddons FileMetaData GlobalAccel I18n KIO Runner Service BluezQt Solid)
find_package(KF6Kirigami 6.26 REQUIRED)
find_package(KF6KirigamiPlatform 6.26 REQUIRED)
find_package(LayerShellQt 6.7 REQUIRED)
find_package(Plasma 6.7 REQUIRED)
# The applet links PlasmaQuick, so a build without tests needs it too.
find_package(PlasmaQuick REQUIRED)
find_package(LibNotificationManager REQUIRED)
find_package(LibTaskManager REQUIRED)
find_package(PlasmaActivitiesStats REQUIRED)
find_package(AppStreamQt 1.0 REQUIRED)

# The screen being shared: Ambient's island, and Search keeping what was used
# lately out of sight meanwhile.
add_library(tettegouche-screenshare STATIC
    src/ScreenShareProvider.cpp src/ScreenShareProvider.h src/ActivityUtils.h)
target_include_directories(tettegouche-screenshare PUBLIC src)
set_target_properties(tettegouche-screenshare PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_link_libraries(tettegouche-screenshare PUBLIC Qt6::DBus Qt6::Core)

# Split Rock's Core: its facts, for Ambient's island and Search's results.
add_library(tettegouche-core STATIC src/CoreFactProvider.cpp src/CoreFactProvider.h)
target_include_directories(tettegouche-core PUBLIC src)
set_target_properties(tettegouche-core PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_link_libraries(tettegouche-core PUBLIC Qt6::DBus Qt6::Core Qt6::Gui KF6::Service)

# The quick note's island: a door to a quick note while Gooseberry is
# installed, and the note pinned there.
add_library(tettegouche-notes-island STATIC src/NotesIslandProvider.cpp src/NotesIslandProvider.h src/BusValue.h)
target_include_directories(tettegouche-notes-island PUBLIC src)
set_target_properties(tettegouche-notes-island PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_link_libraries(tettegouche-notes-island PUBLIC Qt6::DBus Qt6::Core KF6::KIOGui KF6::Service)

add_library(tettegouche-activities STATIC
    src/MprisActivityProvider.cpp src/MprisActivityProvider.h
    src/DesktopJobProvider.cpp src/DesktopJobProvider.h
    src/IncomingFileProvider.cpp src/IncomingFileProvider.h
    src/TetteTransferProvider.cpp src/TetteTransferProvider.h
    src/FinishNotices.cpp src/FinishNotices.h
    src/DriveActivityProvider.cpp src/DriveActivityProvider.h src/DriveRules.h
    src/WaitingAppProvider.cpp src/WaitingAppProvider.h
    src/ShowDesktopProvider.cpp src/ShowDesktopProvider.h
    src/ActivityModel.cpp src/ActivityModel.h src/ActivityUtils.h src/PlasmaMatch.h)
target_include_directories(tettegouche-activities PUBLIC src)
set_target_properties(tettegouche-activities PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_link_libraries(tettegouche-activities PUBLIC tettegouche-screenshare tettegouche-core tettegouche-notes-island Qt6::DBus Qt6::Core Qt6::Gui KF6::I18n KF6::Service KF6::Solid PW::LibNotificationManager PW::LibTaskManager)
# Ambient's words are the panel widget's, in the catalog Plasma gives it.
target_compile_definitions(tettegouche-activities PRIVATE TRANSLATION_DOMAIN="plasma_applet_co.goodinput.tettegouche")
# The Plasma whose window list and job list this build reads; on another,
# ActivityModel::readsPlasma() leaves both off (src/PlasmaMatch.h).
target_compile_definitions(tettegouche-activities PRIVATE TETTE_BUILT_PLASMA="${LibTaskManager_VERSION}")

add_library(tettegouche-context STATIC
    src/WorkspaceContext.cpp
    src/WorkspaceContext.h
)
target_link_libraries(tettegouche-context PUBLIC Qt6::Core)
target_include_directories(tettegouche-context PUBLIC src)

add_library(tettegouche-related STATIC
    src/BluetoothContext.h
    src/RelatedInfo.h
    src/RelatedInfo.cpp
)
target_include_directories(tettegouche-related PUBLIC src)
target_link_libraries(tettegouche-related PUBLIC Qt6::DBus KF6::BluezQt KF6::I18n KF6::Solid KF6::Service)
target_compile_definitions(tettegouche-related PRIVATE TRANSLATION_DOMAIN="tettegouche")

# Everything the launcher is but its start, so its tests build the same code.
add_library(tettegouche-launcher STATIC
    src/LauncherController.cpp
    src/LauncherController.h
    src/AskClient.cpp
    src/AskClient.h
    src/KadunceClient.h
    src/OpenWindows.cpp
    src/OpenWindows.h
    src/ProductName.h
    src/shared/SuitePresence.h
    src/DockBand.h
    src/OmniResults.h
    src/ApplicationCatalog.cpp
    src/ApplicationCatalog.h
    src/RecentUse.cpp
    src/SavedSites.cpp
    src/SavedSites.h
    src/RecentUse.h
    src/NotesDoor.cpp
    src/NotesDoor.h
    src/PeopleClient.cpp
    src/PeopleClient.h
    src/QuickNote.cpp
    src/QuickNote.h
    src/QuickActions.h
    src/QuickSwitches.h
    src/BusValue.h
    src/UseRecord.h
    src/FileBrowser.h src/FileDevices.h src/FileQuestions.h src/PlaceBook.h
    src/FileDetails.cpp src/FileDetails.h
    src/FileThumbnails.cpp src/FileThumbnails.h
    src/TransferActivityBridge.cpp src/TransferActivityBridge.h
    src/FileChooserPortal.cpp src/FileChooserPortal.h
)
target_include_directories(tettegouche-launcher PUBLIC src)
target_link_libraries(tettegouche-launcher PUBLIC
    tettegouche-context
    tettegouche-notes-island
    tettegouche-related
    tettegouche-screenshare
    Plasma::ActivitiesStats
    Qt6::Core
    Qt6::DBus
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    KF6::Bookmarks
    KF6::ConfigCore
    KF6::CoreAddons
    KF6::FileMetaData
    KF6::I18n
    KF6::I18nQml
    KF6::KIOGui
    KF6::Runner
    KF6::Service
    KF6::BluezQt
    KF6::Solid
    PW::LibNotificationManager
    AppStreamQt
    KF6Kirigami
    KF6::KirigamiPlatform
    LayerShellQt::Interface
)
target_compile_definitions(tettegouche-launcher PRIVATE TRANSLATION_DOMAIN="tettegouche")

qt_add_executable(tettegouche
    src/main.cpp
)
qt_add_resources(tettegouche "tettegouche_qml"
    PREFIX "/"
    FILES qml/Launcher.qml qml/SearchField.qml qml/ModeRow.qml qml/DotMark.qml qml/RecentRow.qml qml/SavedFavorites.qml qml/SavedPills.qml qml/PageDots.qml qml/SavedShelves.qml qml/SavedSiteFace.qml qml/HelpersRow.qml
        qml/SearchResults.qml qml/QuickActionRow.qml qml/AppsGrid.qml qml/FilesPane.qml qml/NotesPane.qml qml/PeoplePane.qml qml/ModePill.qml qml/SuiteIcon.qml
        qml/WindowActions.qml qml/FilesWindow.qml qml/AppsWindow.qml
        qml/AskWindow.qml qml/PeopleWindow.qml qml/WindowField.qml
        qml/SheetMenu.qml qml/SheetMenuItem.qml qml/SheetConfirm.qml qml/SearchColors.qml qml/SizePill.qml qml/AskAnswer.qml qml/RaisedKey.qml qml/FlatKey.qml qml/FieldWell.qml qml/AppName.qml
        assets/icons/lucide/chevron-down.svg
        assets/icons/lucide/chevron-left.svg
        assets/icons/suite/shuffle-expand.svg
        assets/icons/suite/shuffle-make-smaller.svg
        assets/icons/suite/shuffle-pop-out.svg
        assets/icons/suite/shuffle-close.svg
        assets/icons/suite/shuffle-add.svg
        assets/icons/suite/shuffle-more.svg
        assets/icons/suite/notes.svg
        assets/icons/lucide/square.svg
        assets/icons/lucide/skip-back.svg
        assets/icons/lucide/play.svg
        assets/icons/lucide/pause.svg
        assets/icons/lucide/skip-forward.svg
        assets/icons/lucide/download.svg
        assets/icons/lucide/x.svg
        assets/icons/lucide/search.svg
        assets/icons/lucide/plus.svg
        assets/icons/lucide/arrow-left.svg
        assets/icons/lucide/arrow-right.svg
        assets/icons/lucide/refresh-cw.svg
        assets/icons/lucide/check.svg
        assets/icons/lucide/bell.svg
        assets/icons/lucide/ellipsis.svg
        assets/icons/lucide/folder.svg
        assets/icons/lucide/list-checks.svg
        assets/icons/lucide/search.svg
        assets/icons/lucide/triangle-alert.svg
        assets/icons/lucide/circle.svg
        assets/icons/lucide/eject.svg
        assets/icons/lucide/panel-left-open.svg
        assets/icons/lucide/panel-left-close.svg
        assets/icons/lucide/eye.svg
        assets/icons/lucide/list-filter.svg
        assets/icons/lucide/globe.svg
        assets/icons/lucide/arrow-up-down.svg
        assets/icons/lucide/eye-off.svg
        assets/icons/lucide/folder-open.svg
        assets/icons/lucide/sparkles.svg
        assets/icons/lucide/sticky-note.svg
        assets/icons/lucide/layout-grid.svg
        assets/icons/lucide/folder.svg
        assets/icons/lucide/chevron-right.svg
        assets/icons/lucide/minus.svg
        assets/icons/lucide/grip-vertical.svg
        assets/icons/lucide/shopping-bag.svg
        assets/icons/lucide/hard-drive.svg
        assets/icons/lucide/heart-pulse.svg
        assets/icons/lucide/undo-2.svg
        assets/icons/lucide/folder-down.svg
        assets/icons/lucide/history.svg
        assets/icons/lucide/users.svg
        assets/icons/lucide/panels-top-left.svg
        assets/icons/lucide/settings.svg
        assets/icons/lucide/zap.svg
        assets/icons/lucide/chevron-up.svg
        assets/icons/lucide/wrench.svg
        assets/folders/paper-code.svg
        assets/folders/paper-games.svg
        assets/folders/paper-graphics.svg
        assets/folders/paper-internet.svg
        assets/folders/paper-media.svg
        assets/folders/paper-office.svg
        assets/folders/paper-plain.svg
        assets/folders/paper-system.svg
        assets/folders/paper-tools.svg
)
target_link_libraries(tettegouche PRIVATE
    tettegouche-core
    tettegouche-launcher
    Plasma::Plasma
)

target_compile_definitions(tettegouche PRIVATE TRANSLATION_DOMAIN="tettegouche")
install(TARGETS tettegouche RUNTIME DESTINATION ${KDE_INSTALL_BINDIR})
# Translations, one catalog for the launcher and one for the panel widget, as
# po/<language>/<catalog>.po; tools/extract-messages.sh makes their templates.
ki18n_install(po)
install(PROGRAMS data/io.github.carlsonjm.Tettegouche.desktop data/io.github.carlsonjm.Tettegouche.Files.desktop
        data/io.github.carlsonjm.Tettegouche.Apps.desktop
        data/io.github.carlsonjm.Tettegouche.Ask.desktop data/io.github.carlsonjm.Tettegouche.People.desktop
        DESTINATION ${KDE_INSTALL_APPDIR})
# Offered, not switched on: answering "Show in folder" is the product's choice,
# made by placing this where D-Bus looks for services.
configure_file(data/org.freedesktop.FileManager1.service.in org.freedesktop.FileManager1.service @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/org.freedesktop.FileManager1.service
        DESTINATION ${KDE_INSTALL_DATADIR}/tettegouche)
# The file chooser for applications' Open and Save, offered the same way: its
# service and the desktop portal's file for it are installed aside, and the
# product places them, with the portal setting that names Tettegouche for the
# file chooser.
configure_file(data/org.freedesktop.impl.portal.desktop.tettegouche.service.in
               org.freedesktop.impl.portal.desktop.tettegouche.service @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/org.freedesktop.impl.portal.desktop.tettegouche.service
        data/tettegouche.portal
        DESTINATION ${KDE_INSTALL_DATADIR}/tettegouche)
# Widget Explorer prefers an icon named after the plugin ID over metadata.Icon.
# The live panel dimple is drawn independently in applet/main.qml.
install(FILES assets/co.goodinput.tettegouche-logo.png
        DESTINATION ${KDE_INSTALL_ICONDIR}/hicolor/512x512/apps
        RENAME co.goodinput.tettegouche.png)
install(FILES assets/co.goodinput.tettegouche-logo.png
        DESTINATION ${KDE_INSTALL_ICONDIR}/hicolor/512x512/apps)
# Apps', Files', Ask's and People's tiles, drawn at any size; named apart from the widget's
# plugin ID so the widget picker keeps the photo above.
install(FILES assets/co.goodinput.tettegouche-apps.svg assets/co.goodinput.tettegouche-files.svg
        assets/co.goodinput.tettegouche-ask.svg assets/co.goodinput.tettegouche-people.svg
        DESTINATION ${KDE_INSTALL_ICONDIR}/hicolor/scalable/apps)
# The people provider PeopleClient asks: plain Python, read from the
# installed folder through the command on the path.
set(PEOPLE_DIR ${CMAKE_INSTALL_PREFIX}/${KDE_INSTALL_DATADIR}/tettegouche/people)
configure_file(people/good-input-people.in good-input-people @ONLY)
install(PROGRAMS ${CMAKE_CURRENT_BINARY_DIR}/good-input-people DESTINATION ${KDE_INSTALL_BINDIR})
install(FILES people/good_input_people/__init__.py people/good_input_people/model.py
              people/good_input_people/provider.py people/good_input_people/vcard.py
        DESTINATION ${KDE_INSTALL_DATADIR}/tettegouche/people/good_input_people)
plasma_add_applet(co.goodinput.tettegouche
    CPP_SOURCES
        src/TettegoucheApplet.cpp
        src/TettegoucheApplet.h
        src/DockLayoutPins.cpp
        src/DockLayoutPins.h
        src/LauncherKeys.cpp
        src/LauncherKeys.h
        src/ProductName.h
        src/QuickNote.cpp
        src/QuickNote.h
        src/BusValue.h
        src/shared/PanelRoom.h
        src/shared/SuitePresence.h
        src/shared/SuiteSettings.h
    QML_SOURCES
        applet/main.qml
        applet/AmbientSurface.qml
        applet/IslandRoom.js
        applet/SuiteIcon.qml
        applet/DotMark.qml
        applet/AmbientColors.qml
        applet/KeyFace.qml
        applet/AmbientIsland.qml
        applet/ConfigGeneral.qml
        applet/config.qml
    RESOURCES
        applet/main.xml
        assets/co.goodinput.tettegouche.svg
        assets/icons/lucide/skip-back.svg
        assets/icons/lucide/play.svg
        assets/icons/lucide/pause.svg
        assets/icons/lucide/skip-forward.svg
        assets/icons/lucide/download.svg
        assets/icons/lucide/x.svg
        assets/icons/lucide/search.svg
        assets/icons/lucide/check.svg
        assets/icons/lucide/folder-open.svg
        assets/icons/lucide/sparkles.svg
        assets/icons/lucide/plus.svg
        assets/icons/lucide/bell-off.svg
        assets/icons/lucide/panels-top-left.svg
        assets/icons/suite/notes.svg
        assets/icons/suite/show-desktop.svg
)
target_link_libraries(co.goodinput.tettegouche PRIVATE
    LayerShellQt::Interface
    tettegouche-activities
    Qt6::Core
    Qt6::DBus
    KF6::ConfigGui
    KF6::CoreAddons
    KF6::GlobalAccel
    KF6::I18n
    KF6::KIOGui
    KF6::Service
    Plasma::Plasma
    Plasma::PlasmaQuick
)
target_compile_definitions(co.goodinput.tettegouche PRIVATE TRANSLATION_DOMAIN="plasma_applet_co.goodinput.tettegouche")

if(BUILD_TESTING)
    add_test(NAME people-provider-test COMMAND python3 -m unittest discover -s tests
             WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}/people)
    set_tests_properties(people-provider-test PROPERTIES ENVIRONMENT PYTHONPATH=${CMAKE_CURRENT_SOURCE_DIR}/people)
    qt_add_executable(activity-provider-test tests/ActivityProviderTest.cpp
        src/TransferActivityBridge.cpp src/TransferActivityBridge.h src/FileBrowser.h src/FileDevices.h src/FileQuestions.h src/PlaceBook.h)
    target_link_libraries(activity-provider-test PRIVATE tettegouche-activities KF6::Bookmarks KF6::KIOCore KF6::Service KF6::Solid Qt6::Test Qt6::Quick)
    add_test(NAME activity-provider-test COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/run-panel-test.sh
        $<TARGET_FILE:activity-provider-test> ${CMAKE_LIBRARY_OUTPUT_DIRECTORY})
    set_tests_properties(activity-provider-test PROPERTIES TIMEOUT 45
        ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software")
    qt_add_executable(file-browser-test tests/FileBrowserTest.cpp src/FileBrowser.h src/FileDevices.h src/FileQuestions.h src/PlaceBook.h
        src/FileDetails.cpp src/FileDetails.h src/FileThumbnails.cpp src/FileThumbnails.h)
    target_include_directories(file-browser-test PRIVATE src)
    target_link_libraries(file-browser-test PRIVATE KF6::Bookmarks KF6::I18n KF6::KIOCore KF6::KIOGui KF6::FileMetaData KF6::Service KF6::Solid Qt6::Test Qt6::Quick)
    target_compile_definitions(file-browser-test PRIVATE TRANSLATION_DOMAIN="tettegouche" FILES_PANE_SOURCE="${CMAKE_CURRENT_SOURCE_DIR}/qml/FilesPane.qml"
        FILES_DESKTOP="${CMAKE_CURRENT_SOURCE_DIR}/data/io.github.carlsonjm.Tettegouche.Files.desktop"
        FIXTURES_DIR="${CMAKE_CURRENT_SOURCE_DIR}/tests/fixtures")
    # A private bus that starts no desktop service: on an ordinary one, Recent
    # started KDE's activity service on the person's own record.
    add_test(NAME file-browser-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:file-browser-test>)
    set_tests_properties(file-browser-test PROPERTIES TIMEOUT 60 ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software")
    add_test(NAME files-recent-test COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/verify-recent.sh $<TARGET_FILE:file-browser-test>)
    set_tests_properties(files-recent-test PROPERTIES TIMEOUT 150 SKIP_RETURN_CODE 77)
    add_test(NAME words-test COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/verify-words.sh $<TARGET_FILE:file-browser-test>)
    set_tests_properties(words-test PROPERTIES TIMEOUT 60)
    add_test(NAME files-sealed-test COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/verify-files-sealed.sh $<TARGET_FILE:file-browser-test>)
    set_tests_properties(files-sealed-test PROPERTIES TIMEOUT 150)
    qt_add_executable(application-catalog-test tests/ApplicationCatalogTest.cpp
        src/ApplicationCatalog.cpp src/ApplicationCatalog.h src/UseRecord.h)
    target_include_directories(application-catalog-test PRIVATE src)
    target_link_libraries(application-catalog-test PRIVATE KF6::CoreAddons KF6::KIOGui KF6::Service KF6::I18n AppStreamQt Qt6::DBus Qt6::Test)
    target_compile_definitions(application-catalog-test PRIVATE TRANSLATION_DOMAIN="tettegouche")
    add_test(NAME application-catalog-test COMMAND application-catalog-test)
    qt_add_executable(launcher-controller-test tests/LauncherControllerTest.cpp)
    target_link_libraries(launcher-controller-test PRIVATE tettegouche-launcher Qt6::Test)
    target_compile_definitions(launcher-controller-test PRIVATE TRANSLATION_DOMAIN="tettegouche")
    # A private bus with a stand-in Kadunce on KWin's name.
    add_test(NAME launcher-controller-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:launcher-controller-test>)
    set_tests_properties(launcher-controller-test PROPERTIES TIMEOUT 60
        ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software")
    qt_add_executable(file-chooser-portal-test tests/FileChooserPortalTest.cpp)
    target_link_libraries(file-chooser-portal-test PRIVATE tettegouche-launcher Qt6::Test)
    # A private bus: the portal takes its name there, never on the desktop's.
    add_test(NAME file-chooser-portal-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:file-chooser-portal-test>)
    set_tests_properties(file-chooser-portal-test PROPERTIES TIMEOUT 60)
    qt_add_executable(saved-sites-test tests/SavedSitesTest.cpp src/SavedSites.cpp src/SavedSites.h)
    target_include_directories(saved-sites-test PRIVATE src)
    target_link_libraries(saved-sites-test PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME saved-sites-test COMMAND saved-sites-test)
    qt_add_executable(recent-use-test tests/RecentUseTest.cpp src/RecentUse.cpp src/RecentUse.h src/UseRecord.h)
    target_include_directories(recent-use-test PRIVATE src)
    target_link_libraries(recent-use-test PRIVATE KF6::KIOGui KF6::Service Plasma::ActivitiesStats Qt6::DBus Qt6::Test)
    # A private bus that starts no desktop service, so nothing reaches the
    # person's own record; the record itself is read by recent-use-record-test.
    add_test(NAME recent-use-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:recent-use-test>)
    set_tests_properties(recent-use-test PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
    qt_add_executable(notes-door-test tests/NotesDoorTest.cpp src/NotesDoor.cpp src/NotesDoor.h)
    target_include_directories(notes-door-test PRIVATE src)
    target_link_libraries(notes-door-test PRIVATE tettegouche-notes-island KF6::KIOGui KF6::Service Qt6::Test)
    # A private bus, so starting the stand-in reaches no desktop service.
    add_test(NAME notes-door-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:notes-door-test>)
    set_tests_properties(notes-door-test PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen" TIMEOUT 60)
    # People, over a stand-in for the people provider in a temporary folder.
    qt_add_executable(people-client-test tests/PeopleClientTest.cpp src/PeopleClient.cpp src/PeopleClient.h)
    target_include_directories(people-client-test PRIVATE src)
    target_link_libraries(people-client-test PRIVATE KF6::KIOGui KF6::Service Qt6::DBus Qt6::Gui Qt6::Test)
    add_test(NAME people-client-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:people-client-test>)
    set_tests_properties(people-client-test PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen" TIMEOUT 60)
    qt_add_executable(quick-note-test tests/QuickNoteTest.cpp src/QuickNote.cpp src/QuickNote.h src/BusValue.h)
    target_include_directories(quick-note-test PRIVATE src)
    target_link_libraries(quick-note-test PRIVATE Qt6::DBus Qt6::Test)
    # The real notes application on a private bus, in a home of its own.
    add_test(NAME quick-note-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:quick-note-test>)
    set_tests_properties(quick-note-test PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen" TIMEOUT 90 SKIP_RETURN_CODE 77)
    add_test(NAME recent-use-record-test COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/verify-recent-use.sh $<TARGET_FILE:recent-use-test>)
    set_tests_properties(recent-use-record-test PROPERTIES TIMEOUT 90 SKIP_RETURN_CODE 77)
    # Split Rock's Core, as a stand-in on a private bus.
    qt_add_executable(core-fact-provider-test tests/CoreFactProviderTest.cpp)
    target_link_libraries(core-fact-provider-test PRIVATE tettegouche-core Qt6::Test)
    add_test(NAME core-fact-provider-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:core-fact-provider-test>)
    set_tests_properties(core-fact-provider-test PROPERTIES TIMEOUT 60)
    # The quick note's island, over a stand-in for Gooseberry on a private bus
    # and its entry in a temporary home.
    qt_add_executable(notes-island-provider-test tests/NotesIslandProviderTest.cpp)
    target_link_libraries(notes-island-provider-test PRIVATE tettegouche-notes-island Qt6::Test)
    add_test(NAME notes-island-provider-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:notes-island-provider-test>)
    set_tests_properties(notes-island-provider-test PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen" TIMEOUT 60)
    qt_add_executable(related-info-test tests/RelatedInfoTest.cpp)
    target_link_libraries(related-info-test PRIVATE tettegouche-related Qt6::Test)
    add_test(NAME related-info-test COMMAND related-info-test)
    qt_add_executable(quick-actions-test tests/QuickActionsTest.cpp src/QuickActions.h)
    target_include_directories(quick-actions-test PRIVATE src)
    target_link_libraries(quick-actions-test PRIVATE Qt6::Test)
    add_test(NAME quick-actions-test COMMAND quick-actions-test)
    qt_add_executable(omni-results-test tests/OmniResultsTest.cpp src/OmniResults.h)
    target_include_directories(omni-results-test PRIVATE src)
    target_link_libraries(omni-results-test PRIVATE KF6::Runner KF6::Service KF6::CoreAddons KF6::ConfigCore KF6::I18n Qt6::Gui Qt6::DBus)
    add_test(NAME omni-results-test COMMAND omni-results-test)
    set_tests_properties(omni-results-test PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
    # Split Rock's Ask, as a stand-in on a private bus.
    qt_add_executable(ask-client-test tests/AskClientTest.cpp src/AskClient.cpp src/AskClient.h)
    target_include_directories(ask-client-test PRIVATE src)
    target_link_libraries(ask-client-test PRIVATE Qt6::DBus Qt6::Test)
    add_test(NAME ask-client-test COMMAND dbus-run-session
        --config-file=${CMAKE_CURRENT_SOURCE_DIR}/tests/panel-test-bus.conf -- $<TARGET_FILE:ask-client-test>)
    set_tests_properties(ask-client-test PROPERTIES TIMEOUT 60)
    qt_add_executable(dock-band-test tests/DockBandTest.cpp src/DockBand.h)
    target_include_directories(dock-band-test PRIVATE src)
    target_link_libraries(dock-band-test PRIVATE Qt6::Core)
    add_test(NAME dock-band-test COMMAND dock-band-test)
    qt_add_executable(island-share-test tests/IslandShareTest.cpp src/IslandShare.h)
    target_include_directories(island-share-test PRIVATE src)
    target_link_libraries(island-share-test PRIVATE Qt6::Core)
    add_test(NAME island-share-test COMMAND island-share-test)
    qt_add_executable(plasma-match-test tests/PlasmaMatchTest.cpp src/PlasmaMatch.h)
    target_include_directories(plasma-match-test PRIVATE src)
    target_link_libraries(plasma-match-test PRIVATE Qt6::Core)
    add_test(NAME plasma-match-test COMMAND plasma-match-test)
    qt_add_executable(runner-identity-test tests/RunnerIdentityTest.cpp)
    target_include_directories(runner-identity-test PRIVATE src)
    target_link_libraries(runner-identity-test PRIVATE KF6::Runner Qt6::Core)
    add_test(NAME runner-identity-test COMMAND runner-identity-test)
    find_package(Qt6 REQUIRED COMPONENTS Widgets)
    find_package(PlasmaQuick REQUIRED)
    find_package(KF6Package REQUIRED)
    find_program(DBUS_RUN_SESSION dbus-run-session REQUIRED)

    qt_add_executable(tettegouche-suite-icon-test tests/SuiteIconRenderTest.cpp)
    target_compile_definitions(tettegouche-suite-icon-test PRIVATE
        SUITE_ICON_QML="${CMAKE_CURRENT_SOURCE_DIR}/qml/SuiteIcon.qml")
    target_link_libraries(tettegouche-suite-icon-test PRIVATE
        Qt6::Widgets Qt6::Quick Qt6::Test)
    add_test(NAME suite-icon-render-test COMMAND tettegouche-suite-icon-test)
    set_tests_properties(suite-icon-render-test PROPERTIES
        ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
        TIMEOUT 30)

    qt_add_executable(workspace-context-test tests/WorkspaceContextTest.cpp)
    target_link_libraries(workspace-context-test PRIVATE
        tettegouche-context Qt6::Test)
    add_test(NAME workspace-context-test COMMAND workspace-context-test)

    qt_add_executable(panel-applet-test tests/PanelAppletTest.cpp src/LauncherKeys.cpp src/LauncherKeys.h src/ProductName.h)
    target_include_directories(panel-applet-test PRIVATE src)
    target_link_libraries(panel-applet-test PRIVATE
        Qt6::Widgets Qt6::Quick Qt6::Test Qt6::DBus Plasma::Plasma Plasma::PlasmaQuick KF6::ConfigGui KF6::Package KF6::GlobalAccel KF6::I18n KF6::Service)
    target_compile_definitions(panel-applet-test PRIVATE TRANSLATION_DOMAIN="plasma_applet_co.goodinput.tettegouche")
    add_dependencies(panel-applet-test co.goodinput.tettegouche)
    add_test(NAME panel-applet-test
        COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/run-panel-test.sh
            $<TARGET_FILE:panel-applet-test> ${CMAKE_LIBRARY_OUTPUT_DIRECTORY})
    # Room for a slow computer, where install.sh runs it too: KDE's
    # application list is built afresh for the test's own home.
    set_tests_properties(panel-applet-test PROPERTIES TIMEOUT 120)
    add_test(NAME ambient-fixture-applet-test
        COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/run-panel-test.sh
            $<TARGET_FILE:panel-applet-test> ${CMAKE_LIBRARY_OUTPUT_DIRECTORY} normalAndFixtureSources)
    set_tests_properties(ambient-fixture-applet-test PROPERTIES TIMEOUT 30
        ENVIRONMENT "TETTE_AMBIENT_FIXTURE=transfer-media")
    add_test(NAME ambient-island-open-test
        COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/tests/run-panel-test.sh
            $<TARGET_FILE:panel-applet-test> ${CMAKE_LIBRARY_OUTPUT_DIRECTORY} islandOpensFromThePanel)
    set_tests_properties(ambient-island-open-test PROPERTIES TIMEOUT 30
        ENVIRONMENT "TETTE_AMBIENT_FIXTURE=transfer-media")
    find_program(QMLTESTRUNNER_EXECUTABLE NAMES qmltestrunner
        HINTS /usr/lib/qt6/bin)
    if(QMLTESTRUNNER_EXECUTABLE)
        add_test(NAME ambient-surface-test
            COMMAND ${QMLTESTRUNNER_EXECUTABLE}
                -input ${CMAKE_CURRENT_SOURCE_DIR}/tests/tst_Ambient.qml)
        # Each island's case waits out its settling; the whole file runs
        # about a minute on a shared runner.
        set_tests_properties(ambient-surface-test PROPERTIES
            ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
            TIMEOUT 120)
        add_test(NAME launcher-controls-test
            COMMAND ${QMLTESTRUNNER_EXECUTABLE}
                -input ${CMAKE_CURRENT_SOURCE_DIR}/tests/tst_Launcher.qml)
        set_tests_properties(launcher-controls-test PROPERTIES
            ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software"
            TIMEOUT 180)
    endif()
endif()
