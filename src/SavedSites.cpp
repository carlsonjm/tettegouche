/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "SavedSites.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QUrl>

namespace
{
// Only addresses a browser opens: the web, and its own pages.
bool openable(const QString &url)
{
    const QUrl parsed(url);
    const QString scheme = parsed.scheme().toLower();
    return parsed.isValid()
        && (scheme == QLatin1String("https") || scheme == QLatin1String("http") || scheme == QLatin1String("about")
            || scheme == QLatin1String("resource") || scheme == QLatin1String("file"));
}

// The browser's desktop id, where the file does not name it.
const QString FallbackApplication = QStringLiteral("output-browser-gecko.desktop");
}

SavedSites::SavedSites(QObject *parent)
    : SavedSites(defaultPath(), parent)
{
}

SavedSites::SavedSites(const QString &path, QObject *parent)
    : QObject(parent)
    , m_path(path)
{
    // The browser writes the file whole and renames it into place, often a
    // few times in a row; read once it has settled.
    m_settle.setSingleShot(true);
    m_settle.setInterval(150);
    connect(&m_settle, &QTimer::timeout, this, &SavedSites::reload);
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, &m_settle, qOverload<>(&QTimer::start));
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, &m_settle, qOverload<>(&QTimer::start));
    reload();
}

QString SavedSites::defaultPath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + QStringLiteral("/output-browser-gecko/saved-sites.json");
}

void SavedSites::watch()
{
    // The folder, so the file is seen when it first arrives or is replaced;
    // the file, so a write in place is seen too.
    const QString folder = QFileInfo(m_path).absolutePath();
    if (QFileInfo::exists(folder) && !m_watcher.directories().contains(folder)) m_watcher.addPath(folder);
    if (QFileInfo::exists(m_path) && !m_watcher.files().contains(m_path)) m_watcher.addPath(m_path);
    // Until the browser's folder exists, its parent is watched for it.
    const QString parentFolder = QFileInfo(folder).absolutePath();
    if (!QFileInfo::exists(folder) && QFileInfo::exists(parentFolder) && !m_watcher.directories().contains(parentFolder))
        m_watcher.addPath(parentFolder);
}

QVariantList SavedSites::nodes(const QJsonArray &array, int depth)
{
    QVariantList found;
    for (const QJsonValue &value : array) {
        const QJsonObject node = value.toObject();
        const QString title = node.value(QStringLiteral("t")).toString().trimmed();
        if (node.contains(QStringLiteral("k"))) {
            // Folders inside folders are kept to a sensible depth.
            if (depth >= 8) continue;
            found.append(QVariantMap{{QStringLiteral("title"), title},
                                     {QStringLiteral("folder"), true},
                                     {QStringLiteral("items"), nodes(node.value(QStringLiteral("k")).toArray(), depth + 1)}});
            continue;
        }
        const QString url = node.value(QStringLiteral("u")).toString();
        if (!openable(url)) continue;
        QString icon = node.value(QStringLiteral("i")).toString();
        if (!icon.isEmpty() && (!QFileInfo(icon).isAbsolute() || !QFileInfo::exists(icon))) icon.clear();
        found.append(QVariantMap{{QStringLiteral("title"), title.isEmpty() ? QUrl(url).host() : title},
                                 {QStringLiteral("url"), url},
                                 {QStringLiteral("icon"), icon.isEmpty() ? QString() : QUrl::fromLocalFile(icon).toString()},
                                 {QStringLiteral("folder"), false},
                                 // Shown as its picture alone, as the browser's own bar shows it.
                                 {QStringLiteral("iconOnly"), node.value(QStringLiteral("o")).toBool()}});
    }
    return found;
}

void SavedSites::reload()
{
    watch();
    bool available = false;
    QVariantList favorites, shelves;
    QString allSites, applicationId;
    QFile file(m_path);
    if (file.open(QIODevice::ReadOnly)) {
        QJsonParseError error;
        const QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &error);
        // Caught half written: what was read stays until it is whole.
        if (error.error != QJsonParseError::NoError) return;
        const QJsonObject root = document.object();
        if (!root.isEmpty()) {
            available = true;
            favorites = nodes(root.value(QStringLiteral("favorites")).toArray(), 0);
            for (const QJsonValue &value : root.value(QStringLiteral("shelves")).toArray()) {
                const QJsonObject shelf = value.toObject();
                shelves.append(QVariantMap{{QStringLiteral("title"), shelf.value(QStringLiteral("t")).toString().trimmed()},
                                           {QStringLiteral("folder"), true},
                                           {QStringLiteral("items"), nodes(shelf.value(QStringLiteral("k")).toArray(), 1)}});
            }
            const QString all = root.value(QStringLiteral("all")).toString();
            if (openable(all)) allSites = all;
            applicationId = root.value(QStringLiteral("app")).toString();
        }
    }
    if (available == m_available && favorites == m_favorites && shelves == m_shelves
        && allSites == m_allSites && applicationId == m_applicationId) return;
    m_available = available;
    m_favorites = favorites;
    m_shelves = shelves;
    m_allSites = allSites;
    m_applicationId = applicationId;
    Q_EMIT changed();
}

bool SavedSites::open(const QString &url)
{
    if (!m_opener || !openable(url)) return false;
    return m_opener(m_applicationId.isEmpty() ? FallbackApplication : m_applicationId, {url}, QString());
}

bool SavedSites::openGroup(const QString &title, const QStringList &urls)
{
    QStringList kept;
    for (const QString &url : urls) if (openable(url)) kept.append(url);
    if (!m_opener || kept.isEmpty()) return false;
    return m_opener(m_applicationId.isEmpty() ? FallbackApplication : m_applicationId, kept,
                    title.isEmpty() ? QStringLiteral("Group") : title);
}

bool SavedSites::openAllSites()
{
    if (m_allSites.isEmpty()) return false;
    return open(m_allSites);
}
