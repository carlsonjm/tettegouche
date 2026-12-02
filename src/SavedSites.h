/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <QFileSystemWatcher>
#include <QJsonArray>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>

#include <functional>

// The web browser's saved sites, for Search's first screen: its favorites
// and its shelves, as Output Browser writes them for others to read in one
// small file, saved-sites.json in its kit folder, output-browser-gecko. Search reads the file
// when it starts and again whenever the browser writes it; it never writes
// it. Without the file, as on a machine without the browser, nothing is
// offered and both sections stay hidden.
//
// The file: {"v":1, "favorites":[node...], "shelves":[{"t":name,"k":[node...]}...],
// "app":desktop id, "all":address of the browser's All saved sites page}.
// A node is {"t":title,"u":address,"i":icon file} for a site, or
// {"t":title,"k":[node...]} for a folder.
class SavedSites final : public QObject
{
    Q_OBJECT
    // Whether the browser has written its saved sites here at all.
    Q_PROPERTY(bool available READ available NOTIFY changed)
    // The favorites, each {title, url, icon} or a folder {title, items}.
    Q_PROPERTY(QVariantList favorites READ favorites NOTIFY changed)
    // The shelves, each {title, items}, its items as the favorites are.
    Q_PROPERTY(QVariantList shelves READ shelves NOTIFY changed)
    // Whether the browser has a page of every saved site to open.
    Q_PROPERTY(bool allSitesOffered READ allSitesOffered NOTIFY changed)

public:
    explicit SavedSites(QObject *parent = nullptr);
    // Read from this file instead of the browser's, as a test does.
    explicit SavedSites(const QString &path, QObject *parent = nullptr);

    // Where the browser writes its saved sites.
    static QString defaultPath();

    [[nodiscard]] bool available() const { return m_available; }
    [[nodiscard]] QVariantList favorites() const { return m_favorites; }
    [[nodiscard]] QVariantList shelves() const { return m_shelves; }
    [[nodiscard]] bool allSitesOffered() const { return !m_allSites.isEmpty(); }
    [[nodiscard]] QString applicationId() const { return m_applicationId; }

    // Opens a saved site in the browser.
    Q_INVOKABLE bool open(const QString &url);
    // Opens a shelf's sites together, as one stack in the browser.
    Q_INVOKABLE bool openStack(const QString &title, const QStringList &urls);
    // Opens the browser's page of every saved site.
    Q_INVOKABLE bool openAllSites();

    // How a site or a stack is opened: by the browser's desktop id with the
    // addresses, and for a stack its name. Set by Search; a test records.
    void setOpener(std::function<bool(const QString &applicationId, const QStringList &urls, const QString &stack)> opener)
    {
        m_opener = std::move(opener);
    }

    // Reads the file again now.
    void reload();

Q_SIGNALS:
    void changed();

private:
    void watch();
    static QVariantList nodes(const QJsonArray &array, int depth);

    QString m_path;
    QFileSystemWatcher m_watcher;
    QTimer m_settle;
    bool m_available = false;
    QVariantList m_favorites;
    QVariantList m_shelves;
    QString m_allSites;
    QString m_applicationId;
    std::function<bool(const QString &, const QStringList &, const QString &)> m_opener;
};
