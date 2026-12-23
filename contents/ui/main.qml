import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components as KirigamiComponents

PlasmoidItem {
    id: root

    property bool loading: false
    property string errorText: ""
    property var stats: null
    property string quoteText: ""
    property string quoteAuthor: ""
    property var quoteCache: []

    readonly property string token: Plasmoid.configuration.token || ""
    readonly property color textCol: (Plasmoid.configuration.colorText || "") !== ""
        ? Plasmoid.configuration.colorText : Kirigami.Theme.textColor
    readonly property color iconCol: (Plasmoid.configuration.colorIcons || "") !== ""
        ? Plasmoid.configuration.colorIcons : Kirigami.Theme.textColor
    readonly property color graphActiveCol: (Plasmoid.configuration.colorGraphActive || "") !== ""
        ? Plasmoid.configuration.colorGraphActive : Kirigami.Theme.highlightColor
    readonly property color graphEmptyCol: (Plasmoid.configuration.colorGraphEmpty || "") !== ""
        ? Plasmoid.configuration.colorGraphEmpty
        : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1)
    readonly property bool quoteEnabled: Plasmoid.configuration.showQuote !== false

    Plasmoid.icon: "applications-development-web"
    toolTipMainText: stats ? (stats.name || stats.login) : i18n("Kosmetic Github")
    toolTipSubText: stats
    ? i18n("%1 contributions in the last year\n%2 repositories",
           stats.contributionsCollection.contributionCalendar.totalContributions,
           stats.repositories.totalCount)
    : errorText

    readonly property string viewerQuery: "
        query {
            viewer {
                login name avatarUrl
                repositories(ownerAffiliations: OWNER) { totalCount }
                contributionsCollection {
                    totalCommitContributions
                    totalPullRequestContributions
                    totalIssueContributions
                    totalPullRequestReviewContributions
                    contributionCalendar {
                        totalContributions
                        weeks { contributionDays { contributionCount date color } }
                }
            }
        }
    }"

    readonly property int todayCount: {
        if (!stats) return -1
            const weeks = stats.contributionsCollection.contributionCalendar.weeks
            if (weeks.length === 0) return -1
                const days = weeks[weeks.length - 1].contributionDays
                return days.length ? days[days.length - 1].contributionCount : -1
    }

    readonly property int streak: {
        if (!stats) return 0
            const counts = []
            for (const w of stats.contributionsCollection.contributionCalendar.weeks)
                for (const d of w.contributionDays) counts.push(d.contributionCount)
                    let i = counts.length - 1
                    if (i >= 0 && counts[i] === 0) i--      // today not contributed yet: don't break the streak
                        let n = 0
                        while (i >= 0 && counts[i] > 0) { n++; i-- }
                        return n
    }

    function refresh() {
        if (!token) {
            errorText = i18n("Set an access token in the configuration.")
            stats = null
            return
        }
        fetchQuote()
        loading = true
        errorText = ""
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
                loading = false
                if (xhr.status !== 200) {
                    errorText = xhr.status === 401 ? i18n("Invalid token (HTTP 401)")
                    : i18n("Request failed (HTTP %1)", xhr.status)
                    return
                }
                try {
                    const res = JSON.parse(xhr.responseText)
                    if (res.errors && res.errors.length) {
                        errorText = res.errors[0].message
                        return
                    }
                    stats = res.data.viewer
                    if (!stats) errorText = i18n("User not found")
                } catch (e) {
                    errorText = i18n("Bad response: %1", e.message)
                }
        }
        xhr.open("POST", "https://api.github.com/graphql")
        xhr.setRequestHeader("Authorization", "bearer " + token)
        xhr.setRequestHeader("Content-Type", "application/json")
        xhr.send(JSON.stringify({ query: viewerQuery }))
    }

    function showDailyQuote() {
        if (quoteCache.length === 0) return
        const offset = new Date().getTimezoneOffset() * 60000
        const slot = Math.floor((Date.now() - offset) / quotePeriodMs)
        const key = String(slot)
        let h = 7
        for (let i = 0; i < key.length; i++) h = (h * 31 + key.charCodeAt(i)) % 4294967296
        const pick = quoteCache[h % quoteCache.length]
        quoteText = pick.text || ""
        quoteAuthor = (pick.author && pick.author.name) ? pick.author.name : ""
    }

    function fetchQuote() {
        if (!quoteEnabled) return
        console.log("[githubstats] fetchQuote called, cache size:", quoteCache.length)
        if (quoteCache.length > 0) { showDailyQuote(); return }
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            console.log("[githubstats] quote status:", xhr.status, "length:", xhr.responseText.length)
            console.log("[githubstats] quote head:", xhr.responseText.substring(0, 200))
            if (xhr.status !== 200) return
            try {
                const res = JSON.parse(xhr.responseText)
                console.log("[githubstats] keys:", Object.keys(res).join(","))
                quoteCache = res.quotes || []
                console.log("[githubstats] quotes loaded:", quoteCache.length)
                showDailyQuote()
                console.log("[githubstats] picked:", quoteText, "/", quoteAuthor)
            } catch (e) {
                console.log("[githubstats] quote parse error:", e)
            }
        }
        xhr.open("GET", "https://fullstackbulletin.github.io/tech-quotes/quotes/all.json")
        xhr.send()
    }

    readonly property real quotePeriodMs: {
        const n = Math.max(1, Plasmoid.configuration.quoteEvery || 1)
        const u = Plasmoid.configuration.quoteUnit === undefined ? 2 : Plasmoid.configuration.quoteUnit
        return n * [60000, 3600000, 86400000][u]
    }

    Timer {
        interval: 30000
        running: root.quoteEnabled
        repeat: true
        onTriggered: root.fetchQuote()
    }

    Timer {
        interval: Math.max(5, Plasmoid.configuration.refreshMinutes) * 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    Connections {
        target: Plasmoid.configuration
        function onTokenChanged() { root.refresh() }
        function onShowQuoteChanged() { root.fetchQuote() }
        function onQuoteEveryChanged() { root.fetchQuote() }
        function onQuoteUnitChanged() { root.fetchQuote() }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh")
            icon.name: "view-refresh"
            onTriggered: root.refresh()
        }
    ]

    // Panel design
    compactRepresentation: MouseArea {
        id: compact
        Layout.minimumWidth: Kirigami.Units.iconSizes.small
        Layout.minimumHeight: Kirigami.Units.iconSizes.small
        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium * 1.4
        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium * 1.4
        implicitWidth: Layout.preferredWidth
        implicitHeight: Layout.preferredHeight
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        readonly property int style: Plasmoid.configuration.panelIconStyle || 0
        readonly property real size: Math.min(width, height)
        readonly property real ring: 1

        // Panel icon style: Dot
        Rectangle {
            visible: compact.style === 0 || compact.style === 1
            anchors.centerIn: parent
            width: compact.size - 2
            height: width
            radius: width / 2
            color: compact.style === 0 && root.todayCount > 0 ? root.iconCol : "transparent"
            border.width: compact.ring
            border.color: root.iconCol
        }

        // Panel icon style: Number + Dot
        Text {
            visible: compact.style === 1
            anchors.centerIn: parent
            width: compact.size * 0.62
            height: width
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.streak
            color: root.textCol
            font.bold: true
            font.pixelSize: compact.size * 0.5
            fontSizeMode: Text.Fit
            minimumPixelSize: 6
        }

        // Panel icon style: Streak number
        Text {
            visible: compact.style === 2
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.todayCount >= 0 ? root.todayCount : "–"
            color: root.textCol
            font.bold: true
            font.pixelSize: compact.size * 0.7
            fontSizeMode: Text.Fit
            minimumPixelSize: 6
        }

        // Panel icon style: Profile picture
        Item {
            visible: compact.style === 3
            anchors.centerIn: parent
            width: compact.size - 2
            height: width
            KirigamiComponents.Avatar {
                anchors.fill: parent
                anchors.margins: compact.ring + 2
                source: root.stats ? root.stats.avatarUrl : ""
                name: root.stats ? root.stats.login : ""
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: compact.ring
                border.color: root.iconCol
            }
        }
    }

    // Desktop design
    fullRepresentation: Item {
        id: popup
        readonly property real contentHeight: full.implicitHeight + Kirigami.Units.gridUnit * 2.4

        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.minimumHeight: contentHeight
        Layout.preferredHeight: contentHeight
        Layout.maximumHeight: contentHeight

        ColumnLayout {
            id: full
            anchors.fill: parent
            anchors.margins: Kirigami.Units.gridUnit * 0.6
            spacing: Kirigami.Units.gridUnit * 0.8

            // Profile topbar + Refresh button
            RowLayout {
                Layout.fillWidth: true
                visible: root.stats !== null
                spacing: Kirigami.Units.largeSpacing
                KirigamiComponents.Avatar {
                    source: root.stats ? root.stats.avatarUrl : ""
                    implicitWidth: Kirigami.Units.gridUnit * 2.2
                    implicitHeight: Kirigami.Units.gridUnit * 2.2
                }
                ColumnLayout {
                    spacing: 0
                    Kirigami.Heading {
                        level: 3
                        text: root.stats ? (root.stats.name || root.stats.login) : ""
                        color: root.textCol
                    }
                    PlasmaComponents.Label {
                        text: root.stats ? "@" + root.stats.login : ""
                        opacity: 0.5
                        color: root.textCol
                    }
                }
                Item { Layout.fillWidth: true }
                PlasmaComponents.ToolButton {
                    id: toolButton
                    icon.name: "view-refresh"
                    icon.color: root.iconCol
                    enabled: !root.loading
                    onClicked: root.refresh()
                    PlasmaComponents.ToolTip { text: i18n("Refresh") }
                }
            }

            // Horizontal separator
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                visible: root.stats !== null && (statRows.count > 0 || Plasmoid.configuration.showGraph)
                color: "#cccccc"
                opacity: 0.1
            }

            // Detailed stats
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.stats !== null && statRows.count > 0
                spacing: Kirigami.Units.largeSpacing
                Repeater {
                    id: statRows
                    model: {
                        if (!root.stats) return []
                            const c = root.stats.contributionsCollection
                            const defs = {
                                commits: { icon: "vcs-commit", label: i18n("Commits (this year)"), value: c.totalCommitContributions },
                                repos: { icon: "folder", label: i18n("Repositories"), value: root.stats.repositories.totalCount },
                                prs: { icon: "vcs-merge", label: i18n("Pull Requests"), value: c.totalPullRequestContributions },
                                issues: { icon: "tools-report-bug", label: i18n("Issues"), value: c.totalIssueContributions },
                                reviews: { icon: "view-preview", label: i18n("Reviews"), value: c.totalPullRequestReviewContributions }
                            }
                            const out = []
                            const seen = {}
                            const rowsCfg = Plasmoid.configuration.rows || "commits:1,repos:1,prs:1,issues:1,reviews:1"
                            for (const part of rowsCfg.split(",")) {
                                const [id, on] = part.split(":")
                                if (defs[id] && !seen[id]) {
                                    seen[id] = true
                                    if (on !== "0") out.push(defs[id])
                                }
                            }
                            for (const id in defs) if (!seen[id]) out.push(defs[id])
                                return out
                    }
                    delegate: RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.largeSpacing
                        Kirigami.Icon {
                            source: modelData.icon
                            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                            color: root.iconCol
                        }
                        PlasmaComponents.Label {
                            text: modelData.label
                            Layout.fillWidth: true
                            color: root.textCol
                        }
                        PlasmaComponents.Label {
                            text: modelData.value
                            font.bold: true
                            color: root.textCol
                        }
                    }
                }
            }

            // Horizontal separator
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                visible: root.stats !== null && statRows.count > 0 && Plasmoid.configuration.showGraph
                color: "#cccccc"
                opacity: 0.1
            }

            // Graph's header
            RowLayout {
                Layout.fillWidth: true
                visible: root.stats !== null && Plasmoid.configuration.showGraph
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    source: "view-calendar"
                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    color: root.iconCol
                }
                Kirigami.Heading {
                    level: 5
                    text: i18n("Contributions")
                    Layout.fillWidth: true
                    color: root.textCol
                }
            }

            // Github contributions graph (within a year)
            Flickable {
                id: graphFlick
                Layout.fillWidth: true
                Layout.preferredHeight: graph.height + Kirigami.Units.largeSpacing
                Layout.topMargin: -Kirigami.Units.smallSpacing
                visible: root.stats !== null && Plasmoid.configuration.showGraph
                contentWidth: graph.width
                contentHeight: graph.height
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                QQC2.ScrollBar.horizontal: PlasmaComponents.ScrollBar {}

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse
                    onWheel: event => {
                        const dx = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y
                        graphFlick.contentX = Math.max(0, Math.min(graphFlick.contentWidth - graphFlick.width,
                                                                graphFlick.contentX - dx))
                    }
                }

                function scrollToEnd() { contentX = Math.max(0, contentWidth - width) }
                onContentWidthChanged: Qt.callLater(scrollToEnd)
                Component.onCompleted: Qt.callLater(scrollToEnd)

                Canvas {
                    id: graph
                    height: 7 * cell + 6 * gap + 2 * cell
                    width: Math.max(graphFlick.width, weeks.length * (cell + gap) - gap)

                    readonly property int weekStart: Plasmoid.configuration.weekStart
                    property var allWeeks: root.stats ? root.stats.contributionsCollection.contributionCalendar.weeks : []

                    property var weeks: {
                        const cols = []
                        let cur = null
                        for (const w of allWeeks) {
                            for (const day of w.contributionDays) {
                                const p = day.date.split("-")
                                const wd = new Date(+p[0], +p[1] - 1, +p[2]).getDay()
                                const row = (wd - weekStart + 7) % 7
                                if (cur === null || row === 0) {
                                    cur = [null, null, null, null, null, null, null]
                                    cols.push(cur)
                                }
                                cur[row] = day
                            }
                        }
                        return cols
                    }

                    readonly property real cell: 12
                    readonly property real gap: 2
                    readonly property real radius: 3
                    readonly property real x0: Math.max(0, width - (weeks.length * (cell + gap) - gap))

                    property int hoverWeek: -1
                    property int hoverDay: -1
                    readonly property var hoverData: (hoverWeek >= 0 && hoverDay >= 0) ? weeks[hoverWeek][hoverDay] : null
                    readonly property string hoverText: {
                        if (!hoverData) return ""
                            const p = hoverData.date.split("-")
                            const dt = new Date(+p[0], +p[1] - 1, +p[2])
                            return Qt.formatDate(dt, "ddd, d MMM yyyy") + " — "
                            + i18np("%1 contribution", "%1 contributions", hoverData.contributionCount)
                    }

                    onWeeksChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onHoverDataChanged: requestPaint()
                    onAvailableChanged: if (available) requestPaint()
                    onVisibleChanged: if (visible) requestPaint()
                    onCellChanged: requestPaint()
                    Kirigami.Theme.colorSet: Kirigami.Theme.View
                    Kirigami.Theme.inherit: false
                    property color watchActive: root.graphActiveCol
                    property color watchEmpty: root.graphEmptyCol
                    property int watchMode: Plasmoid.configuration.graphIntensity || 0
                    onWatchModeChanged: requestPaint()
                    onWatchActiveChanged: requestPaint()
                    onWatchEmptyChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        if (!weeks || weeks.length === 0) return
                            let max = 1
                            for (const col of weeks) for (const d of col) if (d) max = Math.max(max, d.contributionCount)
                                const hl = root.graphActiveCol
                                const tc = Kirigami.Theme.textColor
                                const empty = root.graphEmptyCol
                                for (let i = 0; i < weeks.length; i++) {
                                    for (let j = 0; j < 7; j++) {
                                        const d = weeks[i][j]
                                        if (!d) continue
                                            const c = d.contributionCount
                                            const stepAlpha = [0.2, 0.4, 0.6, 0.8, 1.0]
                                            let alpha
                                            if (watchMode === 1)
                                                alpha = c === 0 ? 0 : stepAlpha[Math.min(c, 5) - 1]
                                            
                                            else
                                                alpha = 0.25 + 0.75 * Math.min(1, c / max)
                                            
                                            ctx.fillStyle = c === 0 ? empty : Qt.rgba(hl.r, hl.g, hl.b, alpha)
                                            ctx.beginPath()
                                            ctx.roundedRect(x0 + i * (cell + gap), j * (cell + gap), cell, cell, radius, radius)
                                            ctx.fill()
                                    }
                                }
                                if (hoverData) {
                                    ctx.strokeStyle = Qt.rgba(tc.r, tc.g, tc.b, 0.9)
                                    ctx.lineWidth = 1
                                    ctx.beginPath()
                                    ctx.roundedRect(x0 + hoverWeek * (cell + gap) + 0.5, hoverDay * (cell + gap) + 0.5,
                                                    cell - 1, cell - 1, radius, radius)
                                    ctx.stroke()
                                }
                    }

                    MouseArea {
                        id: hoverArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton

                        function update() {
                            const step = graph.cell + graph.gap
                            if (!containsMouse) { graph.hoverWeek = -1; graph.hoverDay = -1; return }
                            const fx = mouseX - graph.x0
                            const i = Math.floor(fx / step)
                            const j = Math.floor(mouseY / step)
                            const inCell = fx >= 0 && (fx - i * step) <= graph.cell && (mouseY - j * step) <= graph.cell
                            if (inCell && i >= 0 && i < graph.weeks.length && j >= 0 && j < 7 && graph.weeks[i][j]) {
                                graph.hoverWeek = i
                                graph.hoverDay = j
                            } else {
                                graph.hoverWeek = -1
                                graph.hoverDay = -1
                            }
                        }
                        onPositionChanged: update()
                        onContainsMouseChanged: update()

                        PlasmaComponents.ToolTip {
                            visible: hoverArea.containsMouse && graph.hoverData !== null
                            text: graph.hoverText
                            x: hoverArea.mouseX + Kirigami.Units.smallSpacing
                            y: hoverArea.mouseY - height - Kirigami.Units.smallSpacing
                        }
                    }
                }
            }

            // Information & Error states
            PlasmaComponents.BusyIndicator {
                visible: root.loading && root.stats === null
                running: visible
                Layout.alignment: Qt.AlignHCenter
            }

            Kirigami.PlaceholderMessage {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(implicitHeight, Kirigami.Units.gridUnit * 10)
                Layout.minimumHeight: implicitHeight
                visible: root.errorText !== ""
                icon.name: "dialog-error"
                text: root.errorText
                helpfulAction: Kirigami.Action {
                    text: i18n("Configure…")
                    icon.name: "configure"
                    onTriggered: Plasmoid.internalAction("configure").trigger()
                }
            }

            // Quote of the day
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.quoteEnabled && root.quoteText !== ""
                spacing: 0

                PlasmaComponents.Label {
                    text: "“" + root.quoteText + "”"
                    font.italic: true
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    color: root.textCol
                    opacity: 0.85
                }

                PlasmaComponents.Label {
                    text: "— " + root.quoteAuthor
                    font: Kirigami.Theme.smallFont
                    Layout.alignment: Qt.AlignRight
                    color: root.textCol
                    opacity: 0.6
                }
            }
        }
    }
}
