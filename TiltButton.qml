// The button in a widget's controls, next to the shell's own.
import QtQuick
import qs
import qs.reusables

Item {
    id: root

    property var main: null
    property var redactor: null       // the editor, set by the shell
    property var widgetData: null     // the widget's saved values, set by the shell
    readonly property bool usable: !!(redactor && redactor.workspaceArea && redactor.redactorWindow && redactor.setWidgetProperty)
    readonly property bool tilted: !!(widgetData && (widgetData.tiltAngle || widgetData.tiltCorners))

    implicitWidth: usable ? button.width : 0
    implicitHeight: usable ? button.height : 0
    visible: usable
    onUsableChanged: if (usable && main) main.seeEditor(redactor)

    IconButton {
        id: button
        size: Scaler.s(34)
        cornerRadius: ThemeBackend.borderRadius
        buttonIcon: "󰑵"
        iconFontSize: Scaler.s(15)
        accentColor: root.tilted ? ThemeBackend.mauve : ThemeBackend.surface0
        textColor: root.tilted ? ThemeBackend.crust : ThemeBackend.text
        onClicked: root.main.startTilting(root)
    }
}
