// takes the place of a widget's face for a moment, to find the window the desktop widgets live in
import QtQuick
import "Bridge.js" as Bridge

Item {
    property var plugin: null
    Component.onCompleted: if (Bridge.report) Bridge.report(this)
}
