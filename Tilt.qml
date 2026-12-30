// Turns and tilts one widget, or its preview in the editor. Only the drawing moves: the widget's own box stays as the
// shell placed it.
import QtQuick
import "warp.js" as Warp

Item {
    id: tilt

    required property var main
    required property Item owner     // the widget, or its preview's frame in the editor
    required property Item face      // what is drawn
    property var live: null          // the shape while a handle is dragged

    readonly property var props: (owner ? (owner.wProps !== undefined ? owner.wProps : owner.customProps) : null) || ({})
    readonly property var shape: live || Warp.read(props)
    readonly property bool active: Warp.active(shape)
    // for other plugins: the map from the widget's box to where it is drawn, or null
    readonly property var tiltMap: active && face ? Warp.map(face.width, face.height, shape) : null

    property bool off: false
    readonly property bool applied: active && !off

    function sync() {
        if (face) face.transform = applied ? [matrix] : [];
    }

    visible: false
    onAppliedChanged: sync()
    Component.onCompleted: if (applied) sync()
    Component.onDestruction: if (main) main.dropTilt(tilt)

    Matrix4x4 {
        id: matrix
        matrix: {
            const m = tilt.tiltMap;
            if (!m) return Qt.matrix4x4();
            const drawn = Qt.matrix4x4(m[0], m[1], 0, m[2], m[3], m[4], 0, m[5], 0, 0, 1, 0, m[6], m[7], 0, 1);
            // the shell's own quarter turns come first on the desktop and last in the editor: make both last
            if (!tilt.face || tilt.face.rotation % 360 === 0) return drawn;
            const x = tilt.face.width / 2, y = tilt.face.height / 2;
            const there = Qt.matrix4x4(), back = Qt.matrix4x4();
            there.translate(Qt.vector3d(x, y, 0));
            there.rotate(tilt.face.rotation, Qt.vector3d(0, 0, 1));
            there.translate(Qt.vector3d(-x, -y, 0));
            back.translate(Qt.vector3d(x, y, 0));
            back.rotate(-tilt.face.rotation, Qt.vector3d(0, 0, 1));
            back.translate(Qt.vector3d(-x, -y, 0));
            return there.times(drawn).times(back);
        }
    }
}
