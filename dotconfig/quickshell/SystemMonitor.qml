pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: root

    property int cpuPercent: 0
    property int cpuTemp: 0
    property string cpuName: "CPU"
    property string ramText: "0.0 / 0 GB"
    property int ramPercent: 0
    property string diskText: "0 / 0 GB"
    property int diskPercent: 0
    property string wifiSsid: "Disconnected"
    property bool wifiConnected: false
    property string netSpeedText: ""
    property var _prevRx: 0
    property var _prevTx: 0
    property bool btEnabled: false
    property string btDevice: ""
    property int batteryPercent: 100
    property string batteryStatus: "Full"
    property int brightnessPercent: 50
    property string powerProfile: "balanced"
    property string themeMode: "dark"
    property bool caffeineEnabled: false

    // Dynamic Matugen / Noctalia theme colors
    property color themePrimary: "#E1C46D"
    property color themeOnPrimary: "#3C2F00"
    property color themeSurface: "#16130B"
    property color themeOnSurface: "#EAE2D4"
    property color themeMuted: "#CEC6B4"
    property color themeError: "#FFB4AB"
    property color themeSecondary: "#D4C5A1"
    property int volumePercent: 50
    property bool volumeMuted: false
    property var notifications: []
    property int unreadCount: 0
    property bool dndEnabled: false
    property var activeBanner: null
    property bool bannerVisible: false
    property bool volumeOsdVisible: false
    property bool _volInitialized: false
    property bool brightnessOsdVisible: false
    property bool _briInitialized: false
    property bool mediaBannerVisible: false
    property string _lastMediaKey: ""
    property bool capsLock: false
    property bool capsBannerVisible: false
    property bool _capsInitialized: false
    property bool micActive: false
    property bool camActive: false
    property var micApps: []
    property var camApps: []
    property int timerSeconds: 0
    property bool timerRunning: false
    readonly property string timerText: {
        let m = Math.floor(timerSeconds / 60);
        let s = timerSeconds % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }
    property string workspaceLabel: ""
    property bool workspaceBannerVisible: false
    property bool _wsInitialized: false

    // Media via MPRIS
    readonly property var activePlayer: {
        let players = Mpris.players.values;
        if (!players || players.length === 0) return null;
        for (let i = 0; i < players.length; i++) {
            if (players[i].playbackState === MprisPlaybackState.Playing)
                return players[i];
        }
        return players[0];
    }
    readonly property bool hasMedia: activePlayer !== null && (activePlayer.trackTitle || "") !== ""
    readonly property string mediaTitle: activePlayer ? (activePlayer.trackTitle || "No media playing") : "No media playing"
    readonly property string mediaArtist: activePlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string mediaArtUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""
    readonly property bool mediaPlaying: activePlayer ? (activePlayer.playbackState === MprisPlaybackState.Playing) : false
    readonly property real mediaProgress: (activePlayer && activePlayer.length > 0)
        ? Math.max(0.0, Math.min(1.0, activePlayer.position / activePlayer.length))
        : 0.0

    onMediaPlayingChanged: _checkMediaBanner(true)
    onMediaTitleChanged: _checkMediaBanner(false)

    function _checkMediaBanner(fromPlayToggle) {
        if (!mediaPlaying || !hasMedia) return;
        let key = mediaTitle + "|" + mediaArtist;
        if (fromPlayToggle || key !== _lastMediaKey) {
            _lastMediaKey = key;
            mediaBannerVisible = true;
            mediaBannerTimer.restart();
        }
    }

    function dismissMediaBanner() {
        mediaBannerTimer.stop();
        mediaBannerVisible = false;
    }

    property var _prevIdle: 0
    property var _prevTotal: 0

    function setVolume(pct) {
        let clamped = Math.max(0, Math.min(100, Math.round(pct)));
        root.volumePercent = clamped;
        root.volumeOsdVisible = true;
        volumeOsdTimer.restart();
        volSetProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (clamped / 100.0).toFixed(2)];
        volSetProc.running = true;
    }

    function toggleMute() {
        volSetProc.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"];
        volSetProc.running = true;
        if (!volGetProc.running) volGetProc.running = true;
    }

    function mediaPlayPause() {
        if (activePlayer) activePlayer.togglePlaying();
    }

    function mediaNext() {
        if (activePlayer && activePlayer.canGoNext) activePlayer.next();
    }

    function mediaPrev() {
        if (activePlayer && activePlayer.canGoPrevious) activePlayer.previous();
    }

    function seekMedia(ratio) {
        if (activePlayer && activePlayer.canSeek && activePlayer.length > 0) {
            let clamped = Math.max(0.0, Math.min(1.0, ratio));
            activePlayer.position = clamped * activePlayer.length;
        }
    }

    function cycleTimer() {
        if (!timerRunning) {
            timerSeconds = 15 * 60;
            timerRunning = true;
        } else if (timerSeconds > 15 * 60) {
            // 25m -> 5m
            timerSeconds = 5 * 60;
        } else if (timerSeconds > 5 * 60) {
            // 15m -> 25m
            timerSeconds = 25 * 60;
        } else {
            // 5m -> Off
            timerRunning = false;
            timerSeconds = 0;
        }
    }

    Timer {
        id: pomoTimer
        interval: 1000
        repeat: true
        running: root.timerRunning
        onTriggered: {
            if (root.timerSeconds > 1) {
                root.timerSeconds--;
            } else {
                root.timerSeconds = 0;
                root.timerRunning = false;
                actionProc.command = ["notify-send", "Timer", "Focus session completed!"];
                actionProc.running = true;
            }
        }
    }

    function openNotifications() {
        actionProc.command = ["noctalia", "msg", "panel-toggle", "notifications"];
        actionProc.running = true;
    }

    function openControlCenter() {
        actionProc.command = ["noctalia", "msg", "panel-toggle", "control-center"];
        actionProc.running = true;
    }

    function openSettings() {
        actionProc.command = ["noctalia", "msg", "settings-open"];
        actionProc.running = true;
    }

    function toggleBluetooth() {
        root.btEnabled = !root.btEnabled;
        actionProc.command = ["noctalia", "msg", "bluetooth-toggle"];
        actionProc.running = true;
    }

    function cyclePowerProfile() {
        actionProc.command = ["sh", "-c", "noctalia msg power-cycle >/dev/null 2>&1; powerprofilesctl get"];
        powerProc.running = true;
    }

    function toggleCaffeine() {
        root.caffeineEnabled = !root.caffeineEnabled;
        actionProc.command = ["noctalia", "msg", "caffeine-toggle"];
        actionProc.running = true;
    }

    function toggleThemeMode() {
        root.themeMode = root.themeMode === "dark" ? "light" : "dark";
        actionProc.command = ["noctalia", "msg", "theme-mode-toggle"];
        actionProc.running = true;
    }

    function lockSession() {
        actionProc.command = ["noctalia", "msg", "session", "lock"];
        actionProc.running = true;
    }

    function openSessionMenu() {
        actionProc.command = ["noctalia", "msg", "panel-toggle", "session"];
        actionProc.running = true;
    }

    function openClipboard() {
        actionProc.command = ["noctalia", "msg", "panel-toggle", "clipboard"];
        actionProc.running = true;
    }

    function takeScreenshot() {
        actionProc.command = ["noctalia", "msg", "screenshot-region"];
        actionProc.running = true;
    }

    Process {
        id: powerProc
        command: ["sh", "-c", "noctalia msg power-cycle >/dev/null 2>&1; powerprofilesctl get"]
        stdout: StdioCollector {
            onStreamFinished: {
                let p = this.text.trim();
                if (p !== "") root.powerProfile = p;
            }
        }
    }

    function setBrightness(pct) {
        let clamped = Math.max(5, Math.min(100, Math.round(pct)));
        root.brightnessPercent = clamped;
        root.brightnessOsdVisible = true;
        brightnessOsdTimer.restart();
        briSetProc.command = ["brightnessctl", "set", clamped + "%"];
        briSetProc.running = true;
    }

    Process {
        id: briSetProc
    }

    Process {
        id: briGetProc
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                let parts = this.text.trim().split(",");
                if (parts.length >= 4) {
                    let b = parseInt(parts[3].replace("%", "").trim());
                    if (!isNaN(b)) root._applyBrightness(b);
                }
            }
        }
    }

    FileView {
        id: backlightFile
        path: "/sys/class/backlight/amdgpu_bl1/brightness"
        watchChanges: true
        onFileChanged: {
            if (!briGetProc.running) briGetProc.running = true;
        }
    }

    function _applyBrightness(newBri) {
        if (root._briInitialized && newBri !== root.brightnessPercent) {
            root.brightnessOsdVisible = true;
            brightnessOsdTimer.restart();
        }
        root.brightnessPercent = newBri;
        root._briInitialized = true;
    }

    FileView {
        id: colorsFile
        path: "/home/supardi/.config/gtk-4.0/noctalia.css"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let txt = text();
            function pick(name, fallback) {
                let re = new RegExp("@define-color\\s+" + name + "\\s+(#[0-9a-fA-F]{6})\\s*;");
                let m = txt.match(re);
                return m ? m[1] : fallback;
            }
            root.themePrimary = pick("accent_bg_color", root.themePrimary);
            root.themeOnPrimary = pick("accent_fg_color", root.themeOnPrimary);
            root.themeSurface = pick("popover_bg_color", pick("card_bg_color", root.themeSurface));
            root.themeOnSurface = pick("window_fg_color", root.themeOnSurface);
            root.themeError = pick("error_bg_color", root.themeError);
            root.themeSecondary = pick("accent_color", root.themeSecondary);
        }
    }

    function toggleDnd() {
        root.dndEnabled = !root.dndEnabled;
    }

    function clearNotifications() {
        root.notifications = [];
        root.unreadCount = 0;
        actionProc.command = ["noctalia", "msg", "notification-clear-history"];
        actionProc.running = true;
    }

    function markAllRead() {
        root.unreadCount = 0;
    }

    function dismissBanner() {
        bannerTimer.stop();
        root.bannerVisible = false;
    }

    function removeNotification(idx) {
        let list = root.notifications.slice();
        if (idx >= 0 && idx < list.length) {
            list.splice(idx, 1);
            root.notifications = list;
        }
    }

    function activateNotification(item, idx) {
        let app = (item && item.app ? item.app : "").replace(/'/g, "");
        if (app !== "") {
            actionProc.command = [
                "python3", "-c",
                "import json, subprocess, sys\n" +
                "app = sys.argv[1].lower()\n" +
                "wins = json.loads(subprocess.check_output(['niri', 'msg', '-j', 'windows']))\n" +
                "for w in wins:\n" +
                "    aid = (w.get('app_id') or '').lower()\n" +
                "    ttl = (w.get('title') or '').lower()\n" +
                "    if app in aid or app in ttl:\n" +
                "        subprocess.run(['niri', 'msg', 'action', 'focus-window', '--id', str(w['id'])])\n" +
                "        break\n",
                app
            ];
            actionProc.running = true;
        }
        removeNotification(idx);
    }

    Process {
        id: dndProc
        command: ["noctalia", "msg", "notification-dnd-set", "on"]
        running: true
    }

    Process {
        id: notifProc
        command: ["python3", "/home/supardi/.config/quickshell/notif-watcher.py"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                let trimmed = line.trim();
                if (trimmed === "") return;
                try {
                    let item = JSON.parse(trimmed);
                    let list = root.notifications.slice(0, 19);
                    list.unshift(item);
                    root.notifications = list;
                    root.unreadCount = root.unreadCount + 1;
                    if (!root.dndEnabled) {
                        root.activeBanner = item;
                        root.bannerVisible = true;
                        bannerTimer.restart();
                    }
                } catch (e) {}
            }
        }
        onExited: notifRestartTimer.restart()
    }

    Timer {
        id: notifRestartTimer
        interval: 2000
        repeat: false
        onTriggered: notifProc.running = true
    }

    Timer {
        id: bannerTimer
        interval: 4500
        repeat: false
        onTriggered: root.bannerVisible = false
    }

    Timer {
        id: volumeOsdTimer
        interval: 1600
        repeat: false
        onTriggered: root.volumeOsdVisible = false
    }

    Timer {
        id: brightnessOsdTimer
        interval: 1600
        repeat: false
        onTriggered: root.brightnessOsdVisible = false
    }

    Timer {
        id: mediaBannerTimer
        interval: 3500
        repeat: false
        onTriggered: root.mediaBannerVisible = false
    }

    Timer {
        id: wsBannerTimer
        interval: 1200
        repeat: false
        onTriggered: root.workspaceBannerVisible = false
    }

    Timer {
        id: capsBannerTimer
        interval: 1200
        repeat: false
        onTriggered: root.capsBannerVisible = false
    }

    Process {
        id: capsProc
        command: ["sh", "-c", "grep -q 1 /sys/class/leds/*capslock*/brightness 2>/dev/null && echo 1 || echo 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                let state = this.text.trim() === "1";
                if (root._capsInitialized && state !== root.capsLock) {
                    root.capsBannerVisible = true;
                    capsBannerTimer.restart();
                }
                root.capsLock = state;
                root._capsInitialized = true;
            }
        }
    }

    Timer {
        id: capsPollTimer
        interval: 250
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!capsProc.running) capsProc.running = true;
        }
    }

    Process {
        id: wsGetProc
        command: ["niri", "msg", "-j", "workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let list = JSON.parse(this.text);
                    for (let i = 0; i < list.length; i++) {
                        if (list[i].is_focused) {
                            let lbl = (list[i].name ? list[i].name + " " : "") + "Workspace " + list[i].idx;
                            root.workspaceLabel = lbl.trim();
                            if (root._wsInitialized) {
                                root.workspaceBannerVisible = true;
                                wsBannerTimer.restart();
                            }
                            root._wsInitialized = true;
                            break;
                        }
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: niriStreamProc
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("WorkspaceActivated")) {
                    if (!wsGetProc.running) wsGetProc.running = true;
                }
            }
        }
        onExited: niriStreamRestartTimer.restart()
    }

    Timer {
        id: niriStreamRestartTimer
        interval: 2000
        repeat: false
        onTriggered: niriStreamProc.running = true
    }

    function _applyVolumeLine(vLine) {
        let newMuted = vLine.includes("[MUTED]");
        let match = vLine.match(/Volume:\s*([0-9.]+)/);
        let newPct = match ? Math.round(parseFloat(match[1]) * 100) : root.volumePercent;

        if (root._volInitialized && (newPct !== root.volumePercent || newMuted !== root.volumeMuted)) {
            root.volumeOsdVisible = true;
            volumeOsdTimer.restart();
        }
        root.volumePercent = newPct;
        root.volumeMuted = newMuted;
        root._volInitialized = true;
    }

    Process {
        id: volGetProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                let txt = this.text.trim();
                if (txt.startsWith("Volume:")) {
                    root._applyVolumeLine(txt);
                }
            }
        }
    }

    Process {
        id: volSubProc
        command: ["sh", "-c", "pactl subscribe | grep --line-buffered \"Event 'change' on sink\""]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (!volGetProc.running) volGetProc.running = true;
            }
        }
        onExited: volSubRestartTimer.restart()
    }

    Timer {
        id: volSubRestartTimer
        interval: 2000
        repeat: false
        onTriggered: volSubProc.running = true
    }

    Process {
        id: actionProc
    }

    Process {
        id: volSetProc
    }

    Process {
        id: sysProc
        command: [
            "sh", "-c",
            "head -n 1 /proc/stat; " +
            "awk '/MemTotal|MemAvailable/ {print $1, $2}' /proc/meminfo; " +
            "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo 'Volume: 0.50'; " +
            "echo \"WIFI:$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes:' | head -n 1 | cut -d: -f2-)\"; " +
            "echo \"CPU:$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2-)\"; " +
            "echo \"DISK:$(df -BG --output=used,size,pcent / 2>/dev/null | tail -n 1)\"; " +
            "echo \"BTPWR:$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2}')\"; " +
            "echo \"BTDEV:$(bluetoothctl devices Connected 2>/dev/null | head -n 1 | cut -d' ' -f3-)\"; " +
            "echo \"BATCAP:$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n 1)\"; " +
            "echo \"BATSTAT:$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n 1)\"; " +
            "echo \"BRI:$(brightnessctl -m 2>/dev/null | cut -d, -f4)\"; " +
            "echo \"PWR:$(powerprofilesctl get 2>/dev/null)\"; " +
            "echo \"THM:$(noctalia msg theme-mode-get 2>/dev/null)\"; " +
            "echo \"MICAPPS:$(pactl list source-outputs 2>/dev/null | awk -F' = ' '/application\\.name/ {gsub(/\"/, \"\", $2); print $2}' | sort -u | paste -sd ',' -)\"; " +
            "echo \"CAMAPPS:$(lsof -F c /dev/video* 2>/dev/null | sed -n 's/^c//p' | sort -u | paste -sd ',' -)\"; " +
            "echo \"TEMP:$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)\"; " +
            "echo \"NET:$(awk '/wlan|enp|eth/ {rx+=$2; tx+=$10} END {print rx+0, tx+0}' /proc/net/dev 2>/dev/null)\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = this.text.trim().split("\n");
                if (lines.length < 4) return;

                // 1. CPU from /proc/stat
                let cpuParts = lines[0].trim().split(/\s+/);
                if (cpuParts[0] === "cpu" && cpuParts.length >= 5) {
                    let user = parseInt(cpuParts[1]) || 0;
                    let nice = parseInt(cpuParts[2]) || 0;
                    let sys = parseInt(cpuParts[3]) || 0;
                    let idle = parseInt(cpuParts[4]) || 0;
                    let iowait = parseInt(cpuParts[5]) || 0;
                    let total = user + nice + sys + idle + iowait;
                    let idleAll = idle + iowait;
                    if (root._prevTotal > 0) {
                        let diffTotal = total - root._prevTotal;
                        let diffIdle = idleAll - root._prevIdle;
                        if (diffTotal > 0) {
                            root.cpuPercent = Math.round(((diffTotal - diffIdle) * 100) / diffTotal);
                        }
                    }
                    root._prevTotal = total;
                    root._prevIdle = idleAll;
                }

                // 2. RAM from /proc/meminfo
                let memTotalKb = 0;
                let memAvailKb = 0;
                for (let i = 1; i < lines.length; i++) {
                    let ln = lines[i];
                    if (ln.startsWith("MemTotal:")) {
                        memTotalKb = parseInt(ln.split(/\s+/)[1]) || 0;
                    } else if (ln.startsWith("MemAvailable:")) {
                        memAvailKb = parseInt(ln.split(/\s+/)[1]) || 0;
                    } else if (ln.startsWith("Volume:")) {
                        root._applyVolumeLine(ln);
                    } else if (ln.startsWith("WIFI:")) {
                        let ssid = ln.slice(5).trim();
                        root.wifiConnected = ssid !== "";
                        root.wifiSsid = ssid !== "" ? ssid : "Disconnected";
                    } else if (ln.startsWith("CPU:")) {
                        let raw = ln.slice(4).trim()
                            .replace(/AMD |Intel\(R\) |Core\(TM\) |Processor|CPU|with Radeon.*/g, "")
                            .trim();
                        if (raw.length > 16) raw = raw.slice(0, 16);
                        if (raw !== "") root.cpuName = raw;
                    } else if (ln.startsWith("DISK:")) {
                        let dParts = ln.slice(5).trim().split(/\s+/);
                        if (dParts.length >= 3) {
                            let used = dParts[0].replace("G", "");
                            let total = dParts[1].replace("G", "");
                            let pct = parseInt(dParts[2].replace("%", "")) || 0;
                            root.diskPercent = pct;
                            root.diskText = used + "/" + total + "G (" + pct + "%)";
                        }
                    } else if (ln.startsWith("BTPWR:")) {
                        root.btEnabled = ln.slice(6).trim() === "yes";
                    } else if (ln.startsWith("BTDEV:")) {
                        root.btDevice = ln.slice(6).trim();
                    } else if (ln.startsWith("BATCAP:")) {
                        let cap = parseInt(ln.slice(7).trim());
                        if (!isNaN(cap)) root.batteryPercent = cap;
                    } else if (ln.startsWith("BATSTAT:")) {
                        let st = ln.slice(8).trim();
                        if (st !== "") root.batteryStatus = st;
                    } else if (ln.startsWith("BRI:")) {
                        let b = parseInt(ln.slice(4).replace("%", "").trim());
                        if (!isNaN(b)) root._applyBrightness(b);
                    } else if (ln.startsWith("PWR:")) {
                        let p = ln.slice(4).trim();
                        if (p !== "") root.powerProfile = p;
                    } else if (ln.startsWith("THM:")) {
                        let t = ln.slice(4).trim();
                        if (t !== "") root.themeMode = t;
                    } else if (ln.startsWith("MICAPPS:")) {
                        let rawMic = ln.slice(8).trim();
                        root.micApps = rawMic !== "" ? rawMic.split(",") : [];
                        root.micActive = root.micApps.length > 0;
                    } else if (ln.startsWith("CAMAPPS:")) {
                        let rawCam = ln.slice(8).trim();
                        root.camApps = rawCam !== "" ? rawCam.split(",") : [];
                        root.camActive = root.camApps.length > 0;
                    } else if (ln.startsWith("TEMP:")) {
                        let t = parseInt(ln.slice(5).trim());
                        if (!isNaN(t)) root.cpuTemp = Math.round(t / 1000);
                    } else if (ln.startsWith("NET:")) {
                        let np = ln.slice(4).trim().split(/\s+/);
                        if (np.length >= 2) {
                            let rx = parseFloat(np[0]) || 0;
                            let tx = parseFloat(np[1]) || 0;
                            if (root._prevRx > 0) {
                                let rxRate = Math.max(0, (rx - root._prevRx) / 2.0);
                                let txRate = Math.max(0, (tx - root._prevTx) / 2.0);
                                function fmt(b) {
                                    if (b >= 1048576) return (b / 1048576).toFixed(1) + "M";
                                    if (b >= 1024) return Math.round(b / 1024) + "K";
                                    return Math.round(b) + "B";
                                }
                                root.netSpeedText = "↓" + fmt(rxRate) + " ↑" + fmt(txRate);
                            }
                            root._prevRx = rx;
                            root._prevTx = tx;
                        }
                    }
                }

                if (memTotalKb > 0) {
                    let usedGb = (memTotalKb - memAvailKb) / 1048576.0;
                    let totalGb = memTotalKb / 1048576.0;
                    root.ramPercent = Math.round(((memTotalKb - memAvailKb) * 100) / memTotalKb);
                    root.ramText = usedGb.toFixed(1) + "/" + Math.round(totalGb) + "G (" + root.ramPercent + "%)";
                }
            }
        }
    }

    Timer {
        id: pollTimer
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!sysProc.running) sysProc.running = true;
        }
    }
}
