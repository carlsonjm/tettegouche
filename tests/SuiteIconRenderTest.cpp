/* SPDX-License-Identifier: GPL-2.0-or-later */

#include <QImage>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickItemGrabResult>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

#include <memory>

class SuiteIconRenderTest : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void packagedGlyphsRender()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine, QUrl::fromLocalFile(QStringLiteral(SUITE_ICON_QML)),
            QQmlComponent::PreferSynchronous);
        QVERIFY2(component.isReady(), qPrintable(component.errorString()));

        QQuickWindow window;
        window.setColor(Qt::transparent);
        window.resize(64, 64);
        window.show();

        const QStringList glyphs{
            QStringLiteral("skip-back"), QStringLiteral("play"), QStringLiteral("pause"),
            QStringLiteral("skip-forward"), QStringLiteral("download"), QStringLiteral("x"),
            QStringLiteral("plus"), QStringLiteral("arrow-left"), QStringLiteral("arrow-right"),
            QStringLiteral("refresh-cw"), QStringLiteral("check"),
            QStringLiteral("chevron-down"), QStringLiteral("chevron-left"), QStringLiteral("square"),
            QStringLiteral("circle"), QStringLiteral("eye"), QStringLiteral("eye-off"),
            QStringLiteral("sticky-note"), QStringLiteral("notes"),
            QStringLiteral("shuffle-expand"), QStringLiteral("shuffle-make-smaller"),
            QStringLiteral("shuffle-pop-out"), QStringLiteral("shuffle-close"),
            QStringLiteral("shuffle-add"), QStringLiteral("shuffle-more"),
            QStringLiteral("minus"), QStringLiteral("grip-vertical")
        };
        // Stand-ins for a dark and a light colour scheme. The software renderer
        // the test runs on draws no layer effects, so the light glyph's
        // recolour is checked by its settings and the drawing by the dark one.
        const auto makeTheme = [&](const QString &ground, const QString &text) {
            QQmlComponent themeComponent(&engine);
            themeComponent.setData(QStringLiteral("import QtQuick\nQtObject { property color backgroundColor: \"%1\"; "
                "property color textColor: \"%2\" }").arg(ground, text).toUtf8(), QUrl());
            return std::unique_ptr<QObject>(themeComponent.create());
        };
        const auto darkTheme = makeTheme(QStringLiteral("#141414"), QStringLiteral("#E0E0E0"));
        const auto lightTheme = makeTheme(QStringLiteral("#F2F2F2"), QStringLiteral("#102729"));
        QVERIFY(darkTheme && lightTheme);
        for (const QString &glyph : glyphs) {
            QScopedPointer<QObject> icon(component.createWithInitialProperties(
                {{QStringLiteral("glyph"), glyph}}));
            auto *item = qobject_cast<QQuickItem *>(icon.data());
            QVERIFY2(item, qPrintable(glyph));
            item->setSize(QSizeF(20, 20));
            item->setParentItem(window.contentItem());
            QVERIFY2(item->isVisible() && item->width() >= 20 && item->height() >= 20,
                qPrintable(QStringLiteral("Zero-size or invisible SuiteIcon: ") + glyph));
            auto *imageItem = item->findChild<QQuickItem *>(QStringLiteral("suiteIconImage"));
            auto *tone = item->findChild<QObject *>(QStringLiteral("searchColors"), Qt::FindDirectChildrenOnly);
            QVERIFY2(imageItem && tone, qPrintable(glyph));
            tone->setProperty("theme", QVariant::fromValue(lightTheme.get()));
            auto *layer = imageItem->property("layer").value<QObject *>();
            QVERIFY2(layer && layer->property("enabled").toBool()
                && item->property("ink").value<QColor>() == QColor(QStringLiteral("#102729")),
                qPrintable(QStringLiteral("Not recoloured to a light scheme's text: ") + glyph));
            tone->setProperty("theme", QVariant::fromValue(darkTheme.get()));
            QVERIFY2(!layer->property("enabled").toBool(),
                qPrintable(QStringLiteral("Recoloured on a dark scheme: ") + glyph));
            QTRY_COMPARE_WITH_TIMEOUT(imageItem->property("status").toInt(), 1, 3000);
            QVERIFY(imageItem->isVisible());

            const auto grab = item->grabToImage(QSize(40, 40));
            QSignalSpy ready(grab.data(), &QQuickItemGrabResult::ready);
            QVERIFY2(ready.wait(3000), qPrintable(glyph));
            const QImage rendered = grab->image();
            bool hasVisibleInk = false;
            for (int y = 0; y < rendered.height() && !hasVisibleInk; ++y) {
                for (int x = 0; x < rendered.width(); ++x) {
                    const QColor pixel = rendered.pixelColor(x, y);
                    if (pixel.alpha() > 32 && pixel.red() > 180
                        && pixel.green() > 180 && pixel.blue() > 180) {
                        hasVisibleInk = true;
                        break;
                    }
                }
            }
            QVERIFY2(hasVisibleInk,
                qPrintable(QStringLiteral("No visible Ghost White ink for ") + glyph));
            item->setParentItem(nullptr);
        }
    }
};

QTEST_MAIN(SuiteIconRenderTest)
#include "SuiteIconRenderTest.moc"
