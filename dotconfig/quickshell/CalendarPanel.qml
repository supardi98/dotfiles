import QtQuick
import QtQuick.Layouts

Rectangle {
    id: calRoot
    color: "#26FFFFFF"
    radius: 14
    border.color: "#1FFFFFFF"
    border.width: 1

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth() // 0-11

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var shortMonthNames: [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ]
    readonly property var weekdayNames: ["M", "T", "W", "T", "F", "S", "S"]

    function prevMonth() {
        if (viewMonth === 0) {
            viewMonth = 11;
            viewYear--;
        } else {
            viewMonth--;
        }
    }

    function nextMonth() {
        if (viewMonth === 11) {
            viewMonth = 0;
            viewYear++;
        } else {
            viewMonth++;
        }
    }

    function buildDays(year, month) {
        let firstDay = new Date(year, month, 1).getDay(); // 0=Sun..6=Sat
        let startOffset = (firstDay + 6) % 7; // Monday=0..Sunday=6
        let daysInMonth = new Date(year, month + 1, 0).getDate();
        let daysInPrev = new Date(year, month, 0).getDate();

        let now = new Date();
        let cells = [];

        for (let i = startOffset - 1; i >= 0; i--) {
            cells.push({ day: daysInPrev - i, inMonth: false, isToday: false });
        }
        for (let d = 1; d <= daysInMonth; d++) {
            let today = (year === now.getFullYear() && month === now.getMonth() && d === now.getDate());
            cells.push({ day: d, inMonth: true, isToday: today });
        }
        let remaining = 42 - cells.length;
        for (let n = 1; n <= remaining; n++) {
            cells.push({ day: n, inMonth: false, isToday: false });
        }
        return cells;
    }

    readonly property var dayCells: buildDays(viewYear, viewMonth)
    property double _lastSwipe: 0

    WheelHandler {
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            let now = Date.now();
            if (now - calRoot._lastSwipe < 220) {
                event.accepted = true;
                return;
            }
            let dx = event.angleDelta.x !== 0 ? event.angleDelta.x : event.pixelDelta.x;
            if (dx < 0) {
                calRoot.nextMonth();
                calRoot._lastSwipe = now;
                event.accepted = true;
            } else if (dx > 0) {
                calRoot.prevMonth();
                calRoot._lastSwipe = now;
                event.accepted = true;
            }
        }
    }

    WheelHandler {
        orientation: Qt.Vertical
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if ((event.modifiers & Qt.ShiftModifier) !== 0) {
                if (event.angleDelta.y < 0) {
                    calRoot.nextMonth();
                    event.accepted = true;
                } else if (event.angleDelta.y > 0) {
                    calRoot.prevMonth();
                    event.accepted = true;
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // Header: Calendar • Dec 2026
        Text {
            text: "Calendar • " + shortMonthNames[viewMonth] + " " + viewYear
            color: "#F2EDE4"
            font.family: "GeistMono Nerd Font"
            font.pixelSize: 13
            font.bold: true
        }

        // Month switcher
        RowLayout {
            Layout.fillWidth: true

            Rectangle {
                width: 24; height: 24; radius: 6
                color: prevMa.containsMouse ? "#33FFFFFF" : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    color: "#D0C8BA"
                    font.pixelSize: 16
                }
                MouseArea {
                    id: prevMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: calRoot.prevMonth()
                }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: monthNames[viewMonth] + " " + viewYear
                color: "#EAE2D4"
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 12
                font.bold: true
            }

            Rectangle {
                width: 24; height: 24; radius: 6
                color: nextMa.containsMouse ? "#33FFFFFF" : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: "›"
                    color: "#D0C8BA"
                    font.pixelSize: 16
                }
                MouseArea {
                    id: nextMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: calRoot.nextMonth()
                }
            }
        }

        // Weekday labels
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 4
            columnSpacing: 4

            Repeater {
                model: calRoot.weekdayNames
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: "#9E9689"
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                }
            }

            Repeater {
                model: calRoot.dayCells
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 26
                    radius: 7
                    color: modelData.isToday ? SystemMonitor.themePrimary : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: modelData.day
                        color: modelData.isToday ? SystemMonitor.themeOnPrimary : (modelData.inMonth ? SystemMonitor.themeOnSurface : Qt.rgba(SystemMonitor.themeOnSurface.r, SystemMonitor.themeOnSurface.g, SystemMonitor.themeOnSurface.b, 0.35))
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: modelData.isToday
                    }
                }
            }
        }
    }
}
