import QtQuick
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        TopPill {
            required property var modelData
            screen: modelData
        }
    }
}
