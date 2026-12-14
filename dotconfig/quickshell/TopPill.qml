import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: pillWin
    required property var screen

    screen: screen
    anchors.top: true
    margins.top: 0
    exclusiveZone: 40
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-pill"

    implicitWidth: 480
    implicitHeight: 46
    mask: Region { item: hoverZone }

    property bool popupOpen: false
    readonly property bool showBanner: SystemMonitor.bannerVisible && SystemMonitor.activeBanner !== null
    readonly property bool showVolumeOsd: SystemMonitor.volumeOsdVisible && !showBanner
    readonly property bool showBrightnessOsd: SystemMonitor.brightnessOsdVisible && !showBanner && !showVolumeOsd
    readonly property bool showMediaBanner: SystemMonitor.mediaBannerVisible && !showBanner && !showVolumeOsd && !showBrightnessOsd
    readonly property bool showWorkspaceBanner: SystemMonitor.workspaceBannerVisible && !showBanner && !showVolumeOsd && !showBrightnessOsd && !showMediaBanner
    readonly property bool showCapsBanner: SystemMonitor.capsBannerVisible && !showBanner && !showVolumeOsd && !showBrightnessOsd && !showMediaBanner && !showWorkspaceBanner
    readonly property bool pillExpanded: showBanner || showVolumeOsd || showBrightnessOsd || showMediaBanner || showWorkspaceBanner || showCapsBanner
    property int rightPage: 0 // 0 = Sistem & Media, 1 = Notifikasi
    property int sysTab: 0 // 0 = Overview, 1 = Action Center
    property string timeShort: Qt.formatTime(new Date(), "HH:mm")
    property string fullDateTime: ""

    readonly property var dayNames: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var monthNames: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    function updateClock() {
        let now = new Date();
        timeShort = Qt.formatTime(now, "HH:mm");
        fullDateTime = dayNames[now.getDay()] + ", " + monthNames[now.getMonth()] + " " + now.getDate() + " • " + Qt.formatTime(now, "HH:mm:ss");
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: pillWin.updateClock()
    }

    Timer {
        id: closeTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (!pillHover.hovered && !popupHover.hovered) {
                pillWin.popupOpen = false;
            }
        }
    }

    function checkHover() {
        if (pillHover.hovered || popupHover.hovered) {
            closeTimer.stop();
            popupOpen = true;
        } else {
            closeTimer.restart();
        }
    }

    // Hover zone covering top edge (y=0) down to bottom of pill + gap
    Item {
        id: hoverZone
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: pillRect.width

        HoverHandler {
            id: pillHover
            onHoveredChanged: pillWin.checkHover()
        }

        property double _pillLastHorizSwipe: 0

        WheelHandler {
            orientation: Qt.Horizontal
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                let now = Date.now();
                if (now - hoverZone._pillLastHorizSwipe < 220) {
                    event.accepted = true;
                    return;
                }
                let dx = event.angleDelta.x !== 0 ? event.angleDelta.x : event.pixelDelta.x;
                if (dx < 0) {
                    pillWin.rightPage = 0;
                    pillWin.sysTab = Math.min(2, pillWin.sysTab + 1);
                    pillWin.popupOpen = true;
                    hoverZone._pillLastHorizSwipe = now;
                    event.accepted = true;
                } else if (dx > 0) {
                    pillWin.rightPage = 0;
                    pillWin.sysTab = Math.max(0, pillWin.sysTab - 1);
                    pillWin.popupOpen = true;
                    hoverZone._pillLastHorizSwipe = now;
                    event.accepted = true;
                }
            }
        }

        WheelHandler {
            orientation: Qt.Vertical
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                let shiftHeld = (event.modifiers & Qt.ShiftModifier) !== 0;
                let altHeld = (event.modifiers & Qt.AltModifier) !== 0;
                if (altHeld) {
                    let step = event.angleDelta.y > 0 ? 5 : -5;
                    SystemMonitor.setVolume(SystemMonitor.volumePercent + step);
                    event.accepted = true;
                } else if (shiftHeld) {
                    if (event.angleDelta.y < 0) {
                        pillWin.rightPage = 0;
                        pillWin.sysTab = Math.min(2, pillWin.sysTab + 1);
                        pillWin.popupOpen = true;
                        event.accepted = true;
                    } else if (event.angleDelta.y > 0) {
                        pillWin.rightPage = 0;
                        pillWin.sysTab = Math.max(0, pillWin.sysTab - 1);
                        pillWin.popupOpen = true;
                        event.accepted = true;
                    }
                } else if (event.angleDelta.y < 0) {
                    pillWin.rightPage = 1;
                    pillWin.popupOpen = true;
                    SystemMonitor.markAllRead();
                    event.accepted = true;
                } else if (event.angleDelta.y > 0) {
                    pillWin.rightPage = 0;
                    event.accepted = true;
                }
            }
        }

        // Top Pill
        Rectangle {
            id: pillRect
            anchors.top: parent.top
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            width: pillWin.showBanner
                ? Math.min(460, bannerRow.implicitWidth + 28)
                : (pillWin.showMediaBanner
                    ? Math.min(440, mediaBannerRow.implicitWidth + 28)
                    : (pillWin.showWorkspaceBanner
                        ? Math.min(240, wsBannerRow.implicitWidth + 28)
                        : (pillWin.showCapsBanner
                            ? Math.min(220, capsBannerRow.implicitWidth + 28)
                            : ((pillWin.showVolumeOsd || pillWin.showBrightnessOsd) ? 220 : (pillRow.implicitWidth + 24)))))
            height: 32
            radius: 16
            color: pillWin.popupOpen
                ? Qt.rgba(SystemMonitor.themeSurface.r, SystemMonitor.themeSurface.g, SystemMonitor.themeSurface.b, 0.92)
                : (pillWin.pillExpanded
                    ? Qt.rgba(SystemMonitor.themeSurface.r, SystemMonitor.themeSurface.g, SystemMonitor.themeSurface.b, 0.95)
                    : Qt.rgba(SystemMonitor.themeSurface.r, SystemMonitor.themeSurface.g, SystemMonitor.themeSurface.b, 0.82))
            border.color: pillWin.pillExpanded
                ? Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.55)
                : (pillWin.popupOpen ? "#4DFFFFFF" : "#2EFFFFFF")
            border.width: 1
            scale: pillHover.hovered ? 1.03 : 1.0

            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            // Normal Pill Content
            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                spacing: 10
                opacity: pillWin.pillExpanded ? 0.0 : 1.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            // Clock (clean text, no icon)
            Text {
                text: pillWin.timeShort
                color: SystemMonitor.themeOnSurface
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 12
                font.bold: true
            }

            // Active Timer Badge (only shown while running)
            Item {
                visible: SystemMonitor.timerRunning
                implicitWidth: timerPillTxt.implicitWidth
                implicitHeight: timerPillTxt.implicitHeight

                Text {
                    id: timerPillTxt
                    text: "󰔟 " + SystemMonitor.timerText
                    color: SystemMonitor.themePrimary
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SystemMonitor.cycleTimer()
                }
            }

            // Active Media Indicator (pulsing, click to Play/Pause)
            Item {
                visible: SystemMonitor.mediaPlaying
                implicitWidth: mediaNoteTxt.implicitWidth
                implicitHeight: mediaNoteTxt.implicitHeight

                Text {
                    id: mediaNoteTxt
                    text: "󰎈"
                    color: SystemMonitor.themePrimary
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 12

                    SequentialAnimation on opacity {
                        running: SystemMonitor.mediaPlaying && !pillWin.pillExpanded
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.4; duration: 750; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SystemMonitor.mediaPlayPause()
                }
            }

            // Mic & Camera Privacy Indicators (click to open Privacy tab)
            Item {
                visible: SystemMonitor.micActive
                implicitWidth: micPillTxt.implicitWidth
                implicitHeight: micPillTxt.implicitHeight
                Text {
                    id: micPillTxt
                    text: "󰍬"
                    color: "#FAB387"
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 12
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        pillWin.rightPage = 0;
                        pillWin.sysTab = 2;
                        pillWin.popupOpen = true;
                    }
                }
            }

            Item {
                visible: SystemMonitor.camActive
                implicitWidth: camPillTxt.implicitWidth
                implicitHeight: camPillTxt.implicitHeight
                Text {
                    id: camPillTxt
                    text: "󰕧"
                    color: "#A6E3A1"
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 12
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        pillWin.rightPage = 0;
                        pillWin.sysTab = 2;
                        pillWin.popupOpen = true;
                    }
                }
            }

            // Low Battery Alert (only shown when <= 20% and not charging)
            Text {
                visible: SystemMonitor.batteryPercent <= 20 && SystemMonitor.batteryStatus !== "Charging"
                text: "󰂃 " + SystemMonitor.batteryPercent + "%"
                color: SystemMonitor.themeError
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 11
                font.bold: true
            }

            // Notification Bell (only shown when unread notifications exist or DND is on)
            Item {
                visible: SystemMonitor.unreadCount > 0 || SystemMonitor.dndEnabled
                implicitWidth: bellRow.implicitWidth
                implicitHeight: bellRow.implicitHeight

                RowLayout {
                    id: bellRow
                    spacing: 3
                    Text {
                        text: SystemMonitor.dndEnabled ? "󰂛" : "󰂚"
                        color: SystemMonitor.dndEnabled ? "#F38BA8" : (SystemMonitor.unreadCount > 0 ? "#F9E2AF" : "#9E9689")
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 13
                    }
                    Text {
                        visible: SystemMonitor.unreadCount > 0
                        text: SystemMonitor.unreadCount > 9 ? "9+" : SystemMonitor.unreadCount
                        color: "#F9E2AF"
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 10
                        font.bold: true
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        pillWin.rightPage = 1;
                        pillWin.popupOpen = true;
                        SystemMonitor.markAllRead();
                    }
                }
            }

            // Wi-Fi (only shown when disconnected)
            Text {
                visible: !SystemMonitor.wifiConnected
                text: "󰤭"
                color: "#F38BA8"
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 13
            }
        }

            // Notification Banner Content (Dynamic Island morph)
            Item {
                anchors.centerIn: parent
                implicitWidth: bannerRow.implicitWidth
                implicitHeight: bannerRow.implicitHeight
                opacity: pillWin.showBanner ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                RowLayout {
                    id: bannerRow
                    spacing: 8

                    Rectangle {
                        implicitWidth: appBadge.implicitWidth + 10
                        implicitHeight: 18
                        radius: 9
                        color: Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.22)

                        Text {
                            id: appBadge
                            anchors.centerIn: parent
                            text: SystemMonitor.activeBanner ? (SystemMonitor.activeBanner.app || "Notif") : "Notif"
                            color: SystemMonitor.themePrimary
                            font.family: "GeistMono Nerd Font"
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }

                    Text {
                        readonly property var b: SystemMonitor.activeBanner
                        text: b ? (b.summary + (b.body ? " — " + b.body : "")) : ""
                        color: SystemMonitor.themeOnSurface
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.maximumWidth: 310
                    }

                    Item {
                        implicitWidth: 16
                        implicitHeight: 16
                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: dismissMa.containsMouse ? SystemMonitor.themeOnSurface : SystemMonitor.themeMuted
                            font.family: "GeistMono Nerd Font"
                            font.pixelSize: 10
                        }
                        MouseArea {
                            id: dismissMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: SystemMonitor.dismissBanner()
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.rightMargin: 20
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        SystemMonitor.dismissBanner();
                        pillWin.rightPage = 1;
                        pillWin.popupOpen = true;
                        SystemMonitor.markAllRead();
                    }
                }
            }

            // Volume OSD Content (Dynamic Island morph)
            RowLayout {
                id: volumeOsdRow
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 10
                opacity: pillWin.showVolumeOsd ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                Text {
                    text: SystemMonitor.volumeMuted ? "󰖁" : (SystemMonitor.volumePercent > 50 ? "󰕾" : "󰖀")
                    color: SystemMonitor.volumeMuted ? "#F38BA8" : "#89DCEB"
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 14
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 5
                    radius: 3
                    color: "#33FFFFFF"

                    Rectangle {
                        width: parent.width * (SystemMonitor.volumeMuted ? 0 : Math.min(1.0, SystemMonitor.volumePercent / 100.0))
                        height: parent.height
                        radius: 3
                        color: SystemMonitor.volumeMuted ? "#F38BA8" : "#89DCEB"
                        Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                }

                Text {
                    text: SystemMonitor.volumeMuted ? "Mute" : (SystemMonitor.volumePercent + "%")
                    color: "#EAE2D4"
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                    Layout.preferredWidth: 34
                    horizontalAlignment: Text.AlignRight
                }
            }

            // Brightness OSD Content (Dynamic Island morph)
            RowLayout {
                id: brightnessOsdRow
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 10
                opacity: pillWin.showBrightnessOsd ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                Text {
                    text: "󰃠"
                    color: SystemMonitor.themePrimary
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 14
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 5
                    radius: 3
                    color: "#33FFFFFF"

                    Rectangle {
                        width: parent.width * Math.min(1.0, SystemMonitor.brightnessPercent / 100.0)
                        height: parent.height
                        radius: 3
                        color: SystemMonitor.themePrimary
                        Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                }

                Text {
                    text: SystemMonitor.brightnessPercent + "%"
                    color: SystemMonitor.themeOnSurface
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                    Layout.preferredWidth: 34
                    horizontalAlignment: Text.AlignRight
                }
            }

            // Now Playing Media Banner (Dynamic Island morph)
            Item {
                anchors.centerIn: parent
                implicitWidth: mediaBannerRow.implicitWidth
                implicitHeight: mediaBannerRow.implicitHeight
                opacity: pillWin.showMediaBanner ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                RowLayout {
                    id: mediaBannerRow
                    spacing: 8

                    Text {
                        text: "󰎈"
                        color: SystemMonitor.themePrimary
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 13
                    }

                    Text {
                        text: SystemMonitor.mediaTitle + (SystemMonitor.mediaArtist !== "" ? " — " + SystemMonitor.mediaArtist : "")
                        color: SystemMonitor.themeOnSurface
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.maximumWidth: 360
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        SystemMonitor.dismissMediaBanner();
                        pillWin.rightPage = 0;
                        pillWin.popupOpen = true;
                    }
                }
            }

            // Workspace Switch Banner (Dynamic Island morph)
            RowLayout {
                id: wsBannerRow
                anchors.centerIn: parent
                spacing: 6
                opacity: pillWin.showWorkspaceBanner ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                Text {
                    text: "󰍹"
                    color: SystemMonitor.themePrimary
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 13
                }

                Text {
                    text: SystemMonitor.workspaceLabel
                    color: SystemMonitor.themeOnSurface
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                }
            }

            // Caps Lock Banner (Dynamic Island morph)
            RowLayout {
                id: capsBannerRow
                anchors.centerIn: parent
                spacing: 6
                opacity: pillWin.showCapsBanner ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                Text {
                    text: "󰪛"
                    color: SystemMonitor.capsLock ? SystemMonitor.themePrimary : SystemMonitor.themeMuted
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 13
                }

                Text {
                    text: SystemMonitor.capsLock ? "Caps Lock On" : "Caps Lock Off"
                    color: SystemMonitor.themeOnSurface
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                }
            }
        }
    }

    // Hover Popup Dashboard
    PopupWindow {
        id: hoverPopup
        visible: pillWin.popupOpen || popupCard.opacity > 0.01
        color: "transparent"

        anchor.window: pillWin
        anchor.rect: Qt.rect(0, pillWin.height, pillWin.width, 1)
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom

        implicitWidth: 680
        implicitHeight: 332

        Rectangle {
            id: popupCard
            width: parent.width
            height: 320
            y: pillWin.popupOpen ? 0 : -8
            opacity: pillWin.popupOpen ? 1.0 : 0.0
            radius: 18
            color: Qt.rgba(SystemMonitor.themeSurface.r, SystemMonitor.themeSurface.g, SystemMonitor.themeSurface.b, 0.93)
            border.color: Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.28)
            border.width: 1
            layer.enabled: true
            layer.smooth: true

            Behavior on y { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            // Timer button next to Settings in top-right corner
            Rectangle {
                z: 10
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 10
                anchors.rightMargin: 38
                implicitWidth: timerBtnRow.implicitWidth + 10
                height: 24; radius: 7
                color: SystemMonitor.timerRunning
                    ? Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.22)
                    : (timerBtnMa.containsMouse ? "#33FFFFFF" : "transparent")
                Behavior on color { ColorAnimation { duration: 120 } }
                RowLayout {
                    id: timerBtnRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        text: "󰔟"
                        color: SystemMonitor.timerRunning ? SystemMonitor.themePrimary : (timerBtnMa.containsMouse ? "#EAE2D4" : "#9E9689")
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 12
                    }
                    Text {
                        visible: SystemMonitor.timerRunning
                        text: SystemMonitor.timerText
                        color: SystemMonitor.themePrimary
                        font.family: "GeistMono Nerd Font"
                        font.pixelSize: 10
                        font.bold: true
                    }
                }
                MouseArea {
                    id: timerBtnMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SystemMonitor.cycleTimer()
                }
            }

            // Settings button pinned to top-right corner
            Rectangle {
                z: 10
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 10
                anchors.rightMargin: 10
                width: 24; height: 24; radius: 7
                color: settingsMa.containsMouse ? "#33FFFFFF" : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                Text {
                    anchors.centerIn: parent
                    text: "󰒓"
                    color: settingsMa.containsMouse ? "#EAE2D4" : "#9E9689"
                    font.family: "GeistMono Nerd Font"
                    font.pixelSize: 13
                }
                MouseArea {
                    id: settingsMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        pillWin.popupOpen = false;
                        SystemMonitor.openSettings();
                    }
                }
            }

            HoverHandler {
                id: popupHover
                onHoveredChanged: pillWin.checkHover()
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                // Left: Calendar
                CalendarPanel {
                    Layout.preferredWidth: 240
                    Layout.fillHeight: true
                }

                // Right: Date + System/Media or Notifications
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    property double _lastHorizSwipe: 0

                    WheelHandler {
                        orientation: Qt.Horizontal
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: event => {
                            if (pillWin.rightPage !== 0) return;
                            let now = Date.now();
                            if (now - parent._lastHorizSwipe < 220) {
                                event.accepted = true;
                                return;
                            }
                            let dx = event.angleDelta.x !== 0 ? event.angleDelta.x : event.pixelDelta.x;
                            if (dx < 0) {
                                pillWin.sysTab = Math.min(2, pillWin.sysTab + 1);
                                parent._lastHorizSwipe = now;
                                event.accepted = true;
                            } else if (dx > 0) {
                                pillWin.sysTab = Math.max(0, pillWin.sysTab - 1);
                                parent._lastHorizSwipe = now;
                                event.accepted = true;
                            }
                        }
                    }

                    WheelHandler {
                        orientation: Qt.Vertical
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: event => {
                            let shiftHeld = (event.modifiers & Qt.ShiftModifier) !== 0;
                            if (shiftHeld && pillWin.rightPage === 0) {
                                if (event.angleDelta.y < 0) {
                                    pillWin.sysTab = Math.min(2, pillWin.sysTab + 1);
                                    event.accepted = true;
                                } else if (event.angleDelta.y > 0) {
                                    pillWin.sysTab = Math.max(0, pillWin.sysTab - 1);
                                    event.accepted = true;
                                }
                            } else if (event.angleDelta.y < 0 && pillWin.rightPage === 0) {
                                pillWin.rightPage = 1;
                                SystemMonitor.markAllRead();
                                event.accepted = true;
                            } else if (event.angleDelta.y > 0 && pillWin.rightPage === 1 && notifList.atYBeginning) {
                                pillWin.rightPage = 0;
                                event.accepted = true;
                            }
                        }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10

                    // Top Date & Time
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "󰃭  " + pillWin.fullDateTime
                            color: "#D0C8BA"
                            font.family: "GeistMono Nerd Font"
                            font.pixelSize: 11
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                    }

                    // Page 0: Sistem & Media
                    ColumnLayout {
                        opacity: pillWin.rightPage === 0 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        // Sub-tab header: System & Media | Action Center
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                implicitWidth: tab0Txt.implicitWidth + 14
                                implicitHeight: 22
                                radius: 7
                                color: pillWin.sysTab === 0
                                    ? Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.22)
                                    : (tab0Ma.containsMouse ? "#1FFFFFFF" : "transparent")
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Text {
                                    id: tab0Txt
                                    anchors.centerIn: parent
                                    text: "System & Media"
                                    color: pillWin.sysTab === 0 ? SystemMonitor.themePrimary : SystemMonitor.themeMuted
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                                MouseArea {
                                    id: tab0Ma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: pillWin.sysTab = 0
                                }
                            }

                            Rectangle {
                                implicitWidth: tab1Txt.implicitWidth + 14
                                implicitHeight: 22
                                radius: 7
                                color: pillWin.sysTab === 1
                                    ? Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.22)
                                    : (tab1Ma.containsMouse ? "#1FFFFFFF" : "transparent")
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Text {
                                    id: tab1Txt
                                    anchors.centerIn: parent
                                    text: "Action Center"
                                    color: pillWin.sysTab === 1 ? SystemMonitor.themePrimary : SystemMonitor.themeMuted
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                                MouseArea {
                                    id: tab1Ma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: pillWin.sysTab = 1
                                }
                            }

                            Rectangle {
                                implicitWidth: tab2Row.implicitWidth + 14
                                implicitHeight: 22
                                radius: 7
                                color: pillWin.sysTab === 2
                                    ? Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.22)
                                    : (tab2Ma.containsMouse ? "#1FFFFFFF" : "transparent")
                                Behavior on color { ColorAnimation { duration: 140 } }
                                RowLayout {
                                    id: tab2Row
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Rectangle {
                                        visible: SystemMonitor.micActive || SystemMonitor.camActive
                                        width: 6; height: 6; radius: 3
                                        color: SystemMonitor.camActive ? "#A6E3A1" : "#FAB387"
                                    }
                                    Text {
                                        text: "Privacy"
                                        color: pillWin.sysTab === 2 ? SystemMonitor.themePrimary : SystemMonitor.themeMuted
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 12
                                        font.bold: true
                                    }
                                }
                                MouseArea {
                                    id: tab2Ma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: pillWin.sysTab = 2
                                }
                            }

                            Item { Layout.fillWidth: true }
                        }

                    // Swipeable Container for Overview (sysTab 0) & Action Center (sysTab 1)
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                    ColumnLayout {
                        id: overviewCol
                        width: parent.width
                        height: parent.height
                        x: pillWin.sysTab === 0 ? 0 : -parent.width * 0.25
                        opacity: pillWin.sysTab === 0 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        spacing: 10
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    // 2x3 Grid: (CPU, RAM, Storage) + (Wi-Fi, Bluetooth, Volume)
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 8
                        columnSpacing: 8

                        // CPU Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2
                                Text {
                                    text: "󰍛  CPU: " + SystemMonitor.cpuPercent + "%" + (SystemMonitor.cpuTemp > 0 ? " • " + SystemMonitor.cpuTemp + "°" : "")
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                Text {
                                    text: SystemMonitor.cpuName
                                    color: "#9E9689"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // RAM Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2
                                Text {
                                    text: "󰘚  RAM"
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                Text {
                                    text: SystemMonitor.ramText
                                    color: "#9E9689"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Storage Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2
                                Text {
                                    text: "󰋊  Storage"
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                Text {
                                    text: SystemMonitor.diskText
                                    color: "#9E9689"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Wi-Fi Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: 10
                            color: wifiMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            MouseArea {
                                id: wifiMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SystemMonitor.openControlCenter()
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2
                                Text {
                                    text: (SystemMonitor.wifiConnected ? "󰤨  Wi-Fi" : "󰤭  Wi-Fi")
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                Text {
                                    text: SystemMonitor.wifiConnected
                                        ? (SystemMonitor.netSpeedText !== "" ? SystemMonitor.netSpeedText : SystemMonitor.wifiSsid)
                                        : "Disconnected"
                                    color: "#9E9689"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Bluetooth Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: 10
                            color: btMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            MouseArea {
                                id: btMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SystemMonitor.toggleBluetooth()
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2
                                Text {
                                    text: SystemMonitor.btEnabled ? "󰂯  Bluetooth" : "󰂲  Bluetooth"
                                    color: SystemMonitor.btEnabled ? "#89DCEB" : "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                Text {
                                    text: !SystemMonitor.btEnabled ? "Off" : (SystemMonitor.btDevice !== "" ? SystemMonitor.btDevice : "On")
                                    color: "#9E9689"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Volume Card (clean, no mode badge)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: (SystemMonitor.volumeMuted ? "󰖁  Muted" : "󰕾  Volume")
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: SystemMonitor.toggleMute()
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: SystemMonitor.volumePercent + "%"
                                        color: "#9E9689"
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 10
                                    }
                                }

                                // Volume Slider Track
                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: 14

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width
                                        height: 4
                                        radius: 2
                                        color: "#44FFFFFF"

                                        Rectangle {
                                            width: parent.width * (SystemMonitor.volumePercent / 100.0)
                                            height: parent.height
                                            radius: 2
                                            color: SystemMonitor.themePrimary
                                            Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                                        }

                                        Rectangle {
                                            x: Math.max(0, Math.min(parent.width - width, parent.width * (SystemMonitor.volumePercent / 100.0) - width / 2))
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 10
                                            height: 10
                                            radius: 5
                                            color: SystemMonitor.themeOnSurface
                                            Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: mouse => SystemMonitor.setVolume((mouse.x / width) * 100)
                                        onPositionChanged: mouse => {
                                            if (pressed) SystemMonitor.setVolume((mouse.x / width) * 100);
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Bottom Row: Media Player (2 cols) + Battery (1 col)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                    // Media Player Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 2
                        implicitHeight: 54
                        radius: 10
                        color: "#22FFFFFF"
                        border.color: "#1AFFFFFF"
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 10

                            Rectangle {
                                width: 38; height: 38; radius: 6
                                color: "#33FFFFFF"
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    source: SystemMonitor.mediaArtUrl
                                    fillMode: Image.PreserveAspectCrop
                                    visible: SystemMonitor.mediaArtUrl !== ""
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰎈"
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 16
                                    visible: SystemMonitor.mediaArtUrl === ""
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: SystemMonitor.mediaTitle
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: SystemMonitor.mediaArtist !== "" ? SystemMonitor.mediaArtist : "MPRIS Player"
                                    color: "#9E9689"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            RowLayout {
                                spacing: 6
                                Text {
                                    text: "󰒮"
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 14
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: SystemMonitor.mediaPrev()
                                    }
                                }
                                Text {
                                    text: SystemMonitor.mediaPlaying ? "󰏤" : "󰐊"
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 16
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: SystemMonitor.mediaPlayPause()
                                    }
                                }
                                Text {
                                    text: "󰒭"
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 14
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: SystemMonitor.mediaNext()
                                    }
                                }
                            }
                        }

                        // Interactive media seek bar at bottom of Media card
                        Item {
                            visible: SystemMonitor.hasMedia
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.bottomMargin: 1
                            height: 8

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 3
                                radius: 1.5
                                color: "#22FFFFFF"

                                Rectangle {
                                    width: parent.width * SystemMonitor.mediaProgress
                                    height: parent.height
                                    radius: 1.5
                                    color: SystemMonitor.themePrimary
                                    Behavior on width { NumberAnimation { duration: 200 } }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => SystemMonitor.seekMedia(mouse.x / width)
                                onPositionChanged: mouse => {
                                    if (pressed) SystemMonitor.seekMedia(mouse.x / width);
                                }
                            }
                        }
                    }

                    // Battery Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 54
                        radius: 10
                        color: "#22FFFFFF"
                        border.color: "#1AFFFFFF"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 2
                            Text {
                                readonly property string batIcon: SystemMonitor.batteryStatus === "Charging"
                                    ? "󰂄"
                                    : (SystemMonitor.batteryPercent > 80 ? "󰁹" : (SystemMonitor.batteryPercent > 40 ? "󰁿" : "󰁻"))
                                text: batIcon + "  " + SystemMonitor.batteryPercent + "%"
                                color: SystemMonitor.batteryStatus === "Charging" ? "#A6E3A1" : (SystemMonitor.batteryPercent <= 20 ? "#F38BA8" : "#EAE2D4")
                                font.family: "GeistMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                text: SystemMonitor.batteryStatus
                                color: "#9E9689"
                                font.family: "GeistMono Nerd Font"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                    }
                    } // end overviewCol

                    // Action Center (sysTab 1)
                    ColumnLayout {
                        id: actionCol
                        width: parent.width
                        height: parent.height
                        x: pillWin.sysTab === 1 ? 0 : parent.width * 0.25
                        opacity: pillWin.sysTab === 1 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        spacing: 10
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                        // Full-width Volume Slider Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 54
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: SystemMonitor.volumeMuted ? "󰖁  Volume (Muted)" : "󰕾  Volume"
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: SystemMonitor.toggleMute()
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: SystemMonitor.volumePercent + "%"
                                        color: SystemMonitor.themeMuted
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 11
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: 14
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width; height: 5; radius: 3; color: "#44FFFFFF"
                                        Rectangle {
                                            width: parent.width * (SystemMonitor.volumePercent / 100.0)
                                            height: parent.height; radius: 3; color: SystemMonitor.themePrimary
                                            Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                                        }
                                        Rectangle {
                                            x: Math.max(0, Math.min(parent.width - width, parent.width * (SystemMonitor.volumePercent / 100.0) - width / 2))
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 11; height: 11; radius: 6; color: SystemMonitor.themeOnSurface
                                            Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: mouse => SystemMonitor.setVolume((mouse.x / width) * 100)
                                        onPositionChanged: mouse => { if (pressed) SystemMonitor.setVolume((mouse.x / width) * 100); }
                                    }
                                }
                            }
                        }

                        // Full-width Brightness Slider Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 54
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "󰃠  Brightness"
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: SystemMonitor.brightnessPercent + "%"
                                        color: SystemMonitor.themeMuted
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 11
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: 14
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width; height: 5; radius: 3; color: "#44FFFFFF"
                                        Rectangle {
                                            width: parent.width * (SystemMonitor.brightnessPercent / 100.0)
                                            height: parent.height; radius: 3; color: SystemMonitor.themePrimary
                                            Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                                        }
                                        Rectangle {
                                            x: Math.max(0, Math.min(parent.width - width, parent.width * (SystemMonitor.brightnessPercent / 100.0) - width / 2))
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 11; height: 11; radius: 6; color: SystemMonitor.themeOnSurface
                                            Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: mouse => SystemMonitor.setBrightness((mouse.x / width) * 100)
                                        onPositionChanged: mouse => { if (pressed) SystemMonitor.setBrightness((mouse.x / width) * 100); }
                                    }
                                }
                            }
                        }

                        // 3x2 Quick Toggles Grid (Power Profile, Caffeine, Theme, Screenshot, Clipboard, Power)
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            rowSpacing: 6
                            columnSpacing: 6

                            // Power Profile
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 42
                                radius: 10
                                color: pwrMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                                border.color: "#1AFFFFFF"; border.width: 1
                                Behavior on color { ColorAnimation { duration: 120 } }
                                MouseArea {
                                    id: pwrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: SystemMonitor.cyclePowerProfile()
                                }
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text {
                                        text: SystemMonitor.powerProfile === "performance" ? "󰓅" : (SystemMonitor.powerProfile === "power-saver" ? "󰌪" : "󰾅")
                                        color: SystemMonitor.themePrimary
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 14
                                    }
                                    Text {
                                        text: SystemMonitor.powerProfile === "power-saver" ? "Saver" : (SystemMonitor.powerProfile === "performance" ? "Perf" : "Balanced")
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 10
                                    }
                                }
                            }

                            // Caffeine
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 42
                                radius: 10
                                color: SystemMonitor.caffeineEnabled
                                    ? Qt.rgba(SystemMonitor.themePrimary.r, SystemMonitor.themePrimary.g, SystemMonitor.themePrimary.b, 0.25)
                                    : (cafMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF")
                                border.color: "#1AFFFFFF"; border.width: 1
                                Behavior on color { ColorAnimation { duration: 120 } }
                                MouseArea {
                                    id: cafMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: SystemMonitor.toggleCaffeine()
                                }
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text {
                                        text: "󰅶"
                                        color: SystemMonitor.caffeineEnabled ? SystemMonitor.themePrimary : SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 14
                                    }
                                    Text {
                                        text: SystemMonitor.caffeineEnabled ? "Awake" : "Caffeine"
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 10
                                    }
                                }
                            }

                            // Theme Mode
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 42
                                radius: 10
                                color: thmMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                                border.color: "#1AFFFFFF"; border.width: 1
                                Behavior on color { ColorAnimation { duration: 120 } }
                                MouseArea {
                                    id: thmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: SystemMonitor.toggleThemeMode()
                                }
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text {
                                        text: SystemMonitor.themeMode === "dark" ? "󰖔" : "󰖨"
                                        color: SystemMonitor.themePrimary
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 14
                                    }
                                    Text {
                                        text: SystemMonitor.themeMode === "dark" ? "Dark" : "Light"
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 10
                                    }
                                }
                            }

                            // Screenshot
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 42
                                radius: 10
                                color: ssMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                                border.color: "#1AFFFFFF"; border.width: 1
                                Behavior on color { ColorAnimation { duration: 120 } }
                                MouseArea {
                                    id: ssMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        pillWin.popupOpen = false;
                                        SystemMonitor.takeScreenshot();
                                    }
                                }
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text {
                                        text: "󰄀"
                                        color: SystemMonitor.themePrimary
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 14
                                    }
                                    Text {
                                        text: "Shot"
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 10
                                    }
                                }
                            }

                            // Clipboard
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 42
                                radius: 10
                                color: clipMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                                border.color: "#1AFFFFFF"; border.width: 1
                                Behavior on color { ColorAnimation { duration: 120 } }
                                MouseArea {
                                    id: clipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        pillWin.popupOpen = false;
                                        SystemMonitor.openClipboard();
                                    }
                                }
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text {
                                        text: "󰅌"
                                        color: SystemMonitor.themePrimary
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 14
                                    }
                                    Text {
                                        text: "Clip"
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 10
                                    }
                                }
                            }

                            // Power / Session Menu
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 42
                                radius: 10
                                color: lockMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                                border.color: "#1AFFFFFF"; border.width: 1
                                Behavior on color { ColorAnimation { duration: 120 } }
                                MouseArea {
                                    id: lockMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        pillWin.popupOpen = false;
                                        SystemMonitor.openSessionMenu();
                                    }
                                }
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text {
                                        text: "󰐥"
                                        color: SystemMonitor.themeError
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 14
                                    }
                                    Text {
                                        text: "Power"
                                        color: SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"; font.pixelSize: 10
                                    }
                                }
                            }
                        }
                    } // end actionCol

                    // Privacy Monitor (sysTab 2)
                    ColumnLayout {
                        id: privacyCol
                        width: parent.width
                        height: parent.height
                        x: pillWin.sysTab === 2 ? 0 : parent.width * 0.25
                        opacity: pillWin.sysTab === 2 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        spacing: 10
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                        // Microphone Card
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: SystemMonitor.micActive ? "#66FAB387" : "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "󰍬  Microphone"
                                        color: SystemMonitor.micActive ? "#FAB387" : SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 12
                                        font.bold: true
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: SystemMonitor.micActive ? "In Use" : "Idle"
                                        color: SystemMonitor.micActive ? "#FAB387" : SystemMonitor.themeMuted
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: SystemMonitor.micActive ? SystemMonitor.micApps.join(", ") : "No app using microphone"
                                    color: SystemMonitor.micActive ? SystemMonitor.themeOnSurface : SystemMonitor.themeMuted
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Camera Card
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 10
                            color: "#22FFFFFF"
                            border.color: SystemMonitor.camActive ? "#66A6E3A1" : "#1AFFFFFF"
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "󰕧  Camera"
                                        color: SystemMonitor.camActive ? "#A6E3A1" : SystemMonitor.themeOnSurface
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 12
                                        font.bold: true
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: SystemMonitor.camActive ? "In Use" : "Idle"
                                        color: SystemMonitor.camActive ? "#A6E3A1" : SystemMonitor.themeMuted
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: SystemMonitor.camActive ? SystemMonitor.camApps.join(", ") : "No app using camera"
                                    color: SystemMonitor.camActive ? SystemMonitor.themeOnSurface : SystemMonitor.themeMuted
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    } // end privacyCol
                    } // end swipe container

                    }

                    // Page 1: Notifikasi
                    ColumnLayout {
                        opacity: pillWin.rightPage === 1 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: "Notifications (" + SystemMonitor.notifications.length + ")"
                                color: "#F2EDE4"
                                font.family: "GeistMono Nerd Font"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                implicitWidth: dndLabel.implicitWidth + 14
                                implicitHeight: 22
                                radius: 6
                                color: SystemMonitor.dndEnabled ? "#4DF38BA8" : "#22FFFFFF"
                                Text {
                                    id: dndLabel
                                    anchors.centerIn: parent
                                    text: SystemMonitor.dndEnabled ? "󰂛 DND On" : "󰂚 DND Off"
                                    color: SystemMonitor.dndEnabled ? "#F38BA8" : "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: SystemMonitor.toggleDnd()
                                }
                            }

                            Rectangle {
                                implicitWidth: clearLabel.implicitWidth + 14
                                implicitHeight: 22
                                radius: 6
                                color: clearMa.containsMouse ? "#33FFFFFF" : "#22FFFFFF"
                                Text {
                                    id: clearLabel
                                    anchors.centerIn: parent
                                    text: "Clear"
                                    color: "#EAE2D4"
                                    font.family: "GeistMono Nerd Font"
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    id: clearMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: SystemMonitor.clearNotifications()
                                }
                            }
                        }

                        ListView {
                            id: notifList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: SystemMonitor.notifications

                            Text {
                                anchors.centerIn: parent
                                visible: SystemMonitor.notifications.length === 0
                                text: "No notifications yet"
                                color: "#7A7368"
                                font.family: "GeistMono Nerd Font"
                                font.pixelSize: 11
                            }

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: ListView.view.width
                                implicitHeight: notifCol.implicitHeight + 14
                                radius: 10
                                color: cardMa.containsMouse ? "#30FFFFFF" : "#22FFFFFF"
                                border.color: "#1AFFFFFF"
                                border.width: 1
                                Behavior on color { ColorAnimation { duration: 120 } }

                                MouseArea {
                                    id: cardMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        pillWin.popupOpen = false;
                                        SystemMonitor.activateNotification(modelData, index);
                                    }
                                }

                                ColumnLayout {
                                    id: notifCol
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 2

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: modelData.app || "System"
                                            color: SystemMonitor.themePrimary
                                            font.family: "GeistMono Nerd Font"
                                            font.pixelSize: 10
                                            font.bold: true
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: modelData.time || ""
                                            color: "#7A7368"
                                            font.family: "GeistMono Nerd Font"
                                            font.pixelSize: 9
                                        }
                                        Item {
                                            implicitWidth: 16
                                            implicitHeight: 16
                                            Text {
                                                anchors.centerIn: parent
                                                text: "✕"
                                                color: itemCloseMa.containsMouse ? SystemMonitor.themeOnSurface : "#7A7368"
                                                font.family: "GeistMono Nerd Font"
                                                font.pixelSize: 9
                                            }
                                            MouseArea {
                                                id: itemCloseMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: SystemMonitor.removeNotification(index)
                                            }
                                        }
                                    }

                                    Text {
                                        visible: (modelData.summary || "") !== ""
                                        text: modelData.summary || ""
                                        color: "#EAE2D4"
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        visible: (modelData.body || "") !== ""
                                        text: modelData.body || ""
                                        color: "#B8B0A2"
                                        font.family: "GeistMono Nerd Font"
                                        font.pixelSize: 10
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 24
                            radius: 6
                            color: backMa.containsMouse ? "#1FFFFFFF" : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "↑ Click / Scroll for System & Media"
                                color: "#9E9689"
                                font.family: "GeistMono Nerd Font"
                                font.pixelSize: 10
                            }

                            MouseArea {
                                id: backMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pillWin.rightPage = 0
                                onWheel: wheel => {
                                    if (wheel.angleDelta.y > 0) pillWin.rightPage = 0;
                                }
                            }
                        }
                    }
                    }
                }

                // Vertical page indicator dots on the right edge
                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6

                    Rectangle {
                        width: 6
                        height: pillWin.rightPage === 0 ? 14 : 6
                        radius: 3
                        color: pillWin.rightPage === 0 ? SystemMonitor.themePrimary : "#44FFFFFF"
                        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 150 } }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pillWin.rightPage = 0
                        }
                    }

                    Rectangle {
                        width: 6
                        height: pillWin.rightPage === 1 ? 14 : 6
                        radius: 3
                        color: pillWin.rightPage === 1 ? SystemMonitor.themePrimary : "#44FFFFFF"
                        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 150 } }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                pillWin.rightPage = 1;
                                SystemMonitor.markAllRead();
                            }
                        }
                    }
                }
            }
        }
    }
}
