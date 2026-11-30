#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

required=(
    CMakeLists.txt
    LICENSE
    README.md
    io.github.carlsonjm.Tettegouche.desktop
    io.github.carlsonjm.Tettegouche.Files.desktop
    io.github.carlsonjm.Tettegouche.Apps.desktop
    assets/co.goodinput.tettegouche-apps.svg
    assets/co.goodinput.tettegouche-files.svg
    org.freedesktop.FileManager1.service.in
    applet/main.qml
    applet/ConfigGeneral.qml
    applet/config.qml
    applet/main.xml
    assets/co.goodinput.tettegouche.svg
    assets/co.goodinput.tettegouche-logo.png
    src/TettegoucheApplet.cpp
    src/TettegoucheApplet.h
    src/metadata.json
    src/main.cpp
    people/good-input-people.in
    people/good_input_people/provider.py
    src/ApplicationCatalog.cpp
    src/ApplicationCatalog.h
    src/WorkspaceContext.cpp
    tests/PanelAppletTest.cpp
    tests/run-panel-test.sh
    tests/panel-test-bus.conf
    qml/Launcher.qml
    docs/ARCHITECTURE.md
    install.sh
    uninstall.sh
)

for path in "${required[@]}"; do
    test -f "${project_root}/${path}" || {
        echo "Missing package file: ${path}" >&2
        exit 1
    }
done

test ! -e "${project_root}/tettegouche.service"
rg -q '^Exec=tettegouche$' \
    "${project_root}/io.github.carlsonjm.Tettegouche.desktop"
rg -q '^NoDisplay=true$' \
    "${project_root}/io.github.carlsonjm.Tettegouche.desktop"
# Files answers for folders only when chosen: it offers itself below Dolphin,
# and its D-Bus service is installed aside, never where D-Bus looks.
rg -q '^MimeType=inode/directory;$' "${project_root}/io.github.carlsonjm.Tettegouche.Files.desktop"
! rg -q '^InitialPreference=' "${project_root}/io.github.carlsonjm.Tettegouche.Files.desktop"
rg -q 'DESTINATION \$\{KDE_INSTALL_DATADIR\}/tettegouche\)' "${project_root}/CMakeLists.txt"
! rg -q 'KDE_INSTALL_DBUSSERVICEDIR' "${project_root}/CMakeLists.txt"
rg -q 'plasma_add_applet' "${project_root}/CMakeLists.txt"
rg -q 'KDE_INSTALL_ICONDIR.*/hicolor/512x512/apps' \
    "${project_root}/CMakeLists.txt"
rg -q 'RENAME co.goodinput.tettegouche.png' "${project_root}/CMakeLists.txt"
# Only Apps' and Files' tiles are scalable; a scalable copy of the widget's own icon would
# mask its photo in the widget picker.
! rg -q 'install\(FILES assets/co\.goodinput\.tettegouche\.svg' "${project_root}/CMakeLists.txt"
rg -q '^Exec=tettegouche --drawer apps$' "${project_root}/io.github.carlsonjm.Tettegouche.Apps.desktop"
rg -q '^Icon=co.goodinput.tettegouche-apps$' "${project_root}/io.github.carlsonjm.Tettegouche.Apps.desktop"
rg -q '^Icon=co.goodinput.tettegouche-files$' "${project_root}/io.github.carlsonjm.Tettegouche.Files.desktop"
! rg -q '^NoDisplay=true$' "${project_root}/io.github.carlsonjm.Tettegouche.Apps.desktop"
# Files is listed among the applications, so Search finds it by its name.
! rg -q '^NoDisplay=true$' "${project_root}/io.github.carlsonjm.Tettegouche.Files.desktop"
rg -q 'K_PLUGIN_CLASS_WITH_JSON' \
    "${project_root}/src/TettegoucheApplet.cpp"
rg -qi 'no background service' "${project_root}/README.md"
rg -q 'KF6::KIOGui' "${project_root}/CMakeLists.txt"
rg -q 'KF6::Service' "${project_root}/CMakeLists.txt"

echo "Tettegouche package checks passed."
