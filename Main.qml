// Turned and tilted desktop widgets. The shell has no plugin hook for changing its own widgets, so this uses two things it has:
//  - WidgetRegistry's table of editor controls takes any component: that's the tilt button, and the button is handed
//    the editor.
//  - the same table names the file of every widget face. Pointing it at Probe.qml and straight back, before anything is
//    drawn, tells which window the widgets are in.
// No shell file is changed. If a later version works differently, widgets are simply shown straight.
import QtQuick
import Quickshell
import qs
import qs.sdk
import qs.widgets
import "Bridge.js" as Bridge

PluginMain {
    id: root
    property var hosts: ({})          // screen name -> the item all its widgets are in
    property var tilts: []
    property Item editor: null
    property Item overlay: null
    property bool touching: false     // the table is being changed by us
    property int tries: 0
    property bool gone: false

    readonly property string mark: "ignatiliya.widget-tilt"
    readonly property url probeUrl: Qt.resolvedUrl("Probe.qml")

    Component { id: buttonComp; TiltButton { main: root } }
    Component { id: tiltComp; Tilt {} }
    Component { id: overlayComp; TiltOverlay {} }
    Component {
        id: watchComp
        Connections {
            property string screenName: ""
            function onChildrenChanged() { Qt.callLater(root.scan); }
        }
    }

    // ---- the tilt button: one more control for every kind of widget
    function setTypes(map) { touching = true; WidgetRegistry.pluginTypes = map; touching = false; }
    // fresh = the shell made its own entries anew (another language): start from those, ours hold the old names
    function addButtons(fresh) {
        if (gone) return;
        let map = Object.assign({}, WidgetRegistry.pluginTypes), types = WidgetRegistry.types, changed = false;
        for (let key in types) {
            let type = fresh === true && WidgetRegistry.builtinTypes[key] || types[key];
            let list = type.additionalSettings || [];
            if (list.some(x => x.mark === mark)) continue;
            map[key] = Object.assign({}, type, { additionalSettings: list.concat([{ mark: mark, row: "top", component: buttonComp }]) });
            changed = true;
        }
        if (changed) setTypes(map);
    }
    function renewButtons() { addButtons(true); }
    function removeButtons() {
        let map = {}, all = WidgetRegistry.pluginTypes;
        for (let key in all) {
            if (!WidgetRegistry.isPluginType(key)) continue;
            map[key] = Object.assign({}, all[key], { additionalSettings: (all[key].additionalSettings || []).filter(x => x.mark !== mark) });
        }
        setTypes(map);
    }
    Connections {
        target: WidgetRegistry
        function onPluginTypesChanged() { if (!root.touching) Qt.callLater(root.addButtons); }
        function onBuiltinTypesChanged() { Qt.callLater(root.renewButtons); }
    }

    // ---- the desktop's widgets
    function missing() { return Quickshell.screens.map(screen => screen.name).filter(name => !hosts[name]); }
    function look() { tries = 0; lookTimer.restart(); }
    Timer {
        id: lookTimer
        interval: 100 + 400 * root.tries
        onTriggered: {
            if (root.missing().length === 0) return;
            root.probe();
            if (root.missing().length > 0 && ++root.tries < 3) restart();
        }
    }
    function probe() {
        let before = WidgetRegistry.pluginTypes, types = WidgetRegistry.types, fake = {}, found = {};
        for (let key in types) {
            let variants = {};
            for (let v in types[key].variants) variants[v] = Object.assign({}, types[key].variants[v], { file: String(probeUrl) });
            fake[key] = Object.assign({}, types[key], { variants: variants });
        }
        Bridge.report = item => {
            let loader = item.parent, widget = loader ? loader.parent : null;
            if (widget && widget.parent && widget.customProps !== undefined && widget.screen) found[widget.screen.name] = widget.parent;
        };
        try { setTypes(fake); } finally { setTypes(before); Bridge.report = null; }
        for (let name in found) if (hosts[name] !== found[name]) watchComp.createObject(root, { target: found[name] });
        hosts = Object.assign({}, hosts, found);
        scan();
    }

    // ---- the widgets' shapes
    function scan() {
        if (gone) return;
        for (let name in hosts) {
            let host = hosts[name];
            for (let w of host ? Array.from(host.children) : []) {
                if (w.customProps === undefined || w.wId === undefined) continue;
                addTilt(w, Array.from(w.children).find(c => c.faceUrl !== undefined));
            }
        }
        if (!editor) return;
        for (let p of Array.from(editor.workspaceArea.children))
            if (p.wProps !== undefined && p.preview) addTilt(p, p.preview);
    }
    function tiltOf(owner) { return tilts.find(m => m.owner === owner) || null; }
    function addTilt(owner, face) {
        if (!face || tiltOf(owner)) return;
        let m = tiltComp.createObject(owner, { main: root, owner: owner, face: face });
        if (m) tilts = tilts.concat([m]);
    }
    function dropTilt(m) { if (gone) return; tilts = tilts.filter(x => x !== m); }

    // ---- the editor
    function seeEditor(ed) {
        if (editor === ed) return;
        editor = ed;
        watchComp.createObject(root, { target: ed.workspaceArea });
        scan();
    }
    Connections {
        target: WidgetSync
        function onWidgetAdded() { if (root.missing().length > 0) root.look(); }
        function onPresetApplied() { if (root.missing().length > 0) root.look(); }
        // the editor is only known through a button, and those show up with a selection: select a widget for no longer
        // than this function runs, so the previews have their shape from the start
        function onRedactModeChanged(monitor, active) {
            if (!active || root.editor) return;
            let name = Object.keys(root.hosts).find(n => WidgetSync.matchesMonitor(n, monitor));
            let w = name && root.hosts[name] ? Array.from(root.hosts[name].children).find(c => c.customProps !== undefined && !c.faceMissing) : null;
            if (!w) return;
            WidgetSync.openRedactor(monitor, String(w.wId));
            if (!root.editor) return;
            root.editor.selectedId = "";
            root.editor.host.targetSelectedWidgetId = "";
        }
    }
    function startTilting(button) {
        if (overlay || !editor || !editor.selectedProxy) return;
        let controls = button;
        while (controls.parent && controls.parent !== editor) controls = controls.parent;
        overlay = overlayComp.createObject(editor, { main: root, editor: editor, controls: controls });
    }

    onLoaded: { addButtons(); look(); }
    Connections { target: Quickshell; function onScreensChanged() { root.look(); } }
    // unloading comes while everything still works; on destruction the shapes could not be taken off any more
    onUnloading: leave()
    Component.onDestruction: leave()
    function leave() {
        if (gone) return;
        gone = true;
        if (overlay) overlay.done();
        for (let m of tilts) if (m) { m.off = true; m.destroy(); }
        removeButtons();
    }
}
