// The handles, over the editor: four corners to pull and a round one to turn. Esc leaves.
import QtQuick
import QtQuick.Layouts
import qs
import qs.reusables
import "warp.js" as Warp

Item {
    id: over

    required property var main
    required property Item editor
    required property Item controls     // the widget's own controls, hidden meanwhile
    readonly property var plugin: main.plugin
    readonly property Item proxy: editor.selectedProxy
    readonly property var tilt: proxy ? main.tiltOf(proxy) : null
    readonly property var shape: tilt ? tilt.shape : ({ angle: 0, warp: null })
    property bool leaving: false

    function s(value) { return Scaler.s(value); }

    function show(angle, warp) {
        if (tilt) tilt.live = { angle: angle, warp: warp };
    }

    function save(angle, warp) {
        if (!proxy) return;
        const flat = !warp || warp.every(p => p[0] === 0 && p[1] === 0);
        editor.setWidgetProperty("tiltAngle", angle, proxy.wId);
        editor.setWidgetProperty("tiltCorners", flat ? "" : JSON.stringify(warp), proxy.wId);
        if (tilt) tilt.live = null;
    }

    function keep() {
        if (tilt && tilt.live) save(tilt.live.angle, tilt.live.warp);
    }

    // the bindings below have to let go before they are destroyed
    function done() {
        if (leaving) return;
        leaving = true;
        keep();
        main.overlay = null;
        over.destroy();
    }

    anchors.fill: parent
    z: 200000
    focus: true
    Component.onCompleted: forceActiveFocus()
    onProxyChanged: if (!proxy) done()
    // the editor's own Esc, arrow and delete shortcuts would act on the widget underneath
    Keys.onShortcutOverride: event => event.accepted = !(event.modifiers & Qt.ControlModifier)
    Keys.onEscapePressed: done()

    Binding { target: over.controls; property: "opacity"; value: 0; when: !over.leaving }
    Binding { target: over.editor.toolbar; property: "opacity"; value: 0; when: !over.leaving }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: wheel => wheel.accepted = true }

    Item {
        id: box

        readonly property var points: Warp.corners(width, height, over.shape)
        // the middle of the top edge, and the handle a bit further out
        readonly property real topX: (points[0][0] + points[1][0]) / 2
        readonly property real topY: (points[0][1] + points[1][1]) / 2
        readonly property var out: Warp.turn(0, -over.s(38), over.shape.angle)

        width: over.proxy ? over.proxy.wWidth : 0
        height: over.proxy ? over.proxy.wHeight : 0
        x: over.proxy ? over.proxy.x + (over.proxy.width - width) / 2 : 0
        y: over.proxy ? over.proxy.y + (over.proxy.height - height) / 2 : 0
        rotation: over.proxy ? over.proxy.wRotation : 0

        component Line: Rectangle {
            required property real x1
            required property real y1
            required property real x2
            required property real y2
            x: x1
            y: y1 - height / 2
            width: Math.hypot(x2 - x1, y2 - y1)
            height: 2
            transformOrigin: Item.Left
            rotation: Math.atan2(y2 - y1, x2 - x1) * 180 / Math.PI
            antialiasing: true
            color: ThemeBackend.mauve
        }

        component Grip: Rectangle {
            id: grip
            signal pulled(real x, real y, bool snap)
            property int shapeOfCursor: Qt.CrossCursor
            width: over.s(18)
            height: width
            radius: width / 2
            color: area.containsMouse || area.pressed ? ThemeBackend.text : ThemeBackend.mauve

            MouseArea {
                id: area
                anchors.fill: parent
                anchors.margins: -over.s(6)
                hoverEnabled: true
                preventStealing: true
                cursorShape: grip.shapeOfCursor
                onPositionChanged: mouse => {
                    if (!pressed) return;
                    const point = mapToItem(box, mouse.x, mouse.y);
                    grip.pulled(point.x, point.y, (mouse.modifiers & Qt.ShiftModifier) !== 0);
                }
                onReleased: over.keep()
                onCanceled: over.keep()
            }
        }

        Repeater {
            model: 4
            Line {
                required property int index
                x1: box.points[index][0]
                y1: box.points[index][1]
                x2: box.points[(index + 1) % 4][0]
                y2: box.points[(index + 1) % 4][1]
            }
        }

        Line {
            x1: box.topX
            y1: box.topY
            x2: box.topX + box.out[0]
            y2: box.topY + box.out[1]
        }

        Repeater {
            model: 4
            Grip {
                required property int index
                x: box.points[index][0] - width / 2
                y: box.points[index][1] - height / 2
                onPulled: (px, py, snap) => {
                    const w = box.width, h = box.height;
                    const flat = Warp.turn(px - w / 2, py - h / 2, -over.shape.angle);
                    const grid = value => snap ? Math.round(value / 10) * 10 : value;
                    const share = (value, size) => Math.round(grid(value) / size * 10000) / 10000;
                    const right = index === 1 || index === 2 ? w : 0, bottom = index > 1 ? h : 0;
                    const warp = (over.shape.warp || [[0, 0], [0, 0], [0, 0], [0, 0]]).slice();
                    warp[index] = [share(flat[0] + w / 2 - right, w), share(flat[1] + h / 2 - bottom, h)];
                    if (Warp.valid(w, h, warp)) over.show(over.shape.angle, warp);
                }
            }
        }

        Grip {
            x: box.topX + box.out[0] - width / 2
            y: box.topY + box.out[1] - height / 2
            shapeOfCursor: Qt.ClosedHandCursor
            onPulled: (px, py, snap) => {
                const angle = Math.atan2(py - box.height / 2, px - box.width / 2) * 180 / Math.PI + 90;
                over.show(Warp.degrees(snap ? Math.round(angle / 15) * 15 : angle), over.shape.warp);
            }
        }
    }

    component Tool: ClickButton {
        property bool on: false
        implicitHeight: over.s(36)
        horizontalPadding: over.s(14)
        cornerRadius: ThemeBackend.borderRadius
        textFontSize: over.s(12)
        accentColor: on ? ThemeBackend.mauve : ThemeBackend.surface0
        textColor: on ? ThemeBackend.crust : ThemeBackend.text
        Layout.alignment: Qt.AlignVCenter
    }

    component Note: Text {
        font.family: ThemeBackend.fontFamily
        font.pixelSize: over.s(12)
        font.bold: true
        color: ThemeBackend.text
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: over.s(24)
        anchors.horizontalCenter: parent.horizontalCenter
        width: rows.implicitWidth + over.s(24)
        height: rows.implicitHeight + over.s(20)
        radius: ThemeBackend.borderRadius + over.s(6)
        color: ThemeBackend.base
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        ColumnLayout {
            id: rows
            anchors.centerIn: parent
            spacing: over.s(8)

            Note {
                Layout.alignment: Qt.AlignHCenter
                text: over.plugin.t("help")
                font.bold: false
                color: ThemeBackend.subtext0
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: over.s(6)

                Tool { buttonText: "−"; onClicked: over.save(Warp.degrees(over.shape.angle - 1), over.shape.warp) }
                Note { text: over.shape.angle + "°"; Layout.preferredWidth: over.s(60) }
                Tool { buttonText: "+"; onClicked: over.save(Warp.degrees(over.shape.angle + 1), over.shape.warp) }
                Tool { buttonText: over.plugin.t("straighten"); onClicked: over.save(0, null) }
                Tool { buttonText: over.plugin.t("done"); on: true; onClicked: over.done() }
            }
        }
    }
}
