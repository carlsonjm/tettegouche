/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "SavedSites.h"

#include <QFile>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

namespace
{
void write(const QString &path, const QByteArray &text)
{
    QFile file(path + QStringLiteral(".part"));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write(text);
    file.close();
    // Whole, then renamed into place, as the browser writes it.
    QFile::remove(path);
    QVERIFY(QFile::rename(path + QStringLiteral(".part"), path));
}
}

class SavedSitesTest : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    // The browser's favorites and shelves, read as it writes them; an
    // address no browser opens is left out, and a missing picture too.
    void readsTheBrowsersFile()
    {
        QTemporaryDir folder;
        const QString path = folder.filePath(QStringLiteral("saved-sites.json"));
        const QString icon = folder.filePath(QStringLiteral("yt.png"));
        QFile picture(icon);
        QVERIFY(picture.open(QIODevice::WriteOnly));
        picture.write("png");
        picture.close();
        write(path,
              QStringLiteral("{\"v\":1,\"all\":\"file:///kit/start.html\","
                             "\"favorites\":[{\"t\":\"YouTube\",\"u\":\"https://youtube.com/\",\"i\":\"%1\",\"o\":true},"
                             "{\"t\":\"Bad\",\"u\":\"javascript:alert(1)\"},"
                             "{\"t\":\"News\",\"k\":[{\"t\":\"Herald\",\"u\":\"https://herald.example/\",\"i\":\"/gone.png\"}]}],"
                             "\"shelves\":[{\"t\":\"Code Tools\",\"k\":[{\"t\":\"MDN\",\"u\":\"https://developer.mozilla.org/\"}]}]}")
                  .arg(icon)
                  .toUtf8());
        SavedSites sites(path);
        QVERIFY(sites.available());
        QVERIFY(sites.allSitesOffered());
        QCOMPARE(sites.favorites().size(), 2);
        const QVariantMap youtube = sites.favorites().at(0).toMap();
        QCOMPARE(youtube.value(QStringLiteral("title")).toString(), QStringLiteral("YouTube"));
        QCOMPARE(youtube.value(QStringLiteral("icon")).toString(), QUrl::fromLocalFile(icon).toString());
        QVERIFY(youtube.value(QStringLiteral("iconOnly")).toBool());
        const QVariantMap news = sites.favorites().at(1).toMap();
        QVERIFY(news.value(QStringLiteral("folder")).toBool());
        const QVariantMap herald = news.value(QStringLiteral("items")).toList().at(0).toMap();
        QVERIFY(herald.value(QStringLiteral("icon")).toString().isEmpty());
        QVERIFY(!herald.value(QStringLiteral("iconOnly")).toBool());
        QCOMPARE(sites.shelves().size(), 1);
        QCOMPARE(sites.shelves().at(0).toMap().value(QStringLiteral("title")).toString(), QStringLiteral("Code Tools"));
    }

    // Without the file there is nothing; once the browser writes it, it is
    // read, and a half-written file changes nothing.
    void followsTheBrowser()
    {
        QTemporaryDir folder;
        const QString path = folder.filePath(QStringLiteral("saved-sites.json"));
        SavedSites sites(path);
        QVERIFY(!sites.available());
        QSignalSpy changed(&sites, &SavedSites::changed);
        write(path, "{\"v\":1,\"favorites\":[{\"t\":\"KDE\",\"u\":\"https://kde.org/\"}],\"shelves\":[]}");
        QTRY_VERIFY_WITH_TIMEOUT(sites.available(), 5000);
        QCOMPARE(sites.favorites().size(), 1);
        QFile half(path);
        QVERIFY(half.open(QIODevice::WriteOnly));
        half.write("{\"v\":1,\"favorites\":[");
        half.close();
        sites.reload();
        QVERIFY(sites.available());
        QCOMPARE(sites.favorites().size(), 1);
    }

    // A site opens through the browser's desktop file; a group takes only
    // addresses a browser opens, with the shelf's name.
    void opensThroughTheBrowser()
    {
        QTemporaryDir folder;
        const QString path = folder.filePath(QStringLiteral("saved-sites.json"));
        write(path, "{\"v\":1,\"favorites\":[],\"shelves\":[]}");
        SavedSites sites(path);
        QStringList calls;
        sites.setOpener([&calls](const QString &application, const QStringList &urls, const QString &group) {
            calls << application + QLatin1Char('|') + urls.join(QLatin1Char(' ')) + QLatin1Char('|') + group;
            return true;
        });
        QVERIFY(sites.open(QStringLiteral("https://kde.org/")));
        QVERIFY(!sites.open(QStringLiteral("javascript:alert(1)")));
        QVERIFY(sites.openGroup(QStringLiteral("Tools"), {QStringLiteral("https://a.example/"), QStringLiteral("data:text/html,x")}));
        QVERIFY(!sites.openAllSites());
        QCOMPARE(calls, (QStringList{QStringLiteral("output-browser-gecko.desktop|https://kde.org/|"),
                                     QStringLiteral("output-browser-gecko.desktop|https://a.example/|Tools")}));
    }
};

QTEST_GUILESS_MAIN(SavedSitesTest)
#include "SavedSitesTest.moc"
