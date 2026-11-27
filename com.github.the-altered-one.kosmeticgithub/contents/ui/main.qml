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

    readonly property string username: Plasmoid.configuration.username
    readonly property string token: Plasmoid.configuration.token

    Plasmoid.icon: "applications-development-web"
    toolTipMainText: stats ? (stats.name || stats.login) : i18n("Kosmetic Github")
    toolTipSubText: stats
    ? i18n("%1 contributions in the last year\n%2 repositories",
           stats.contributionsCollection.contributionCalendar.totalContributions,
           stats.repositories.totalCount)
    : errorText

    anchors.fill: parent
    anchors.margins: Kirigami.Units.gridUnit * 1.2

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

    function refresh() {
        if (!token) {
            errorText = i18n("Set an access token in the configuration.")
            stats = null
            return
        }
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

    Timer {
        interval: Math.max(5, Plasmoid.configuration.refreshMinutes) * 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    Connections {
        target: Plasmoid.configuration
        function onUsernameChanged() { root.refresh() }
        function onTokenChanged() { root.refresh() }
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
        Layout.minimumWidth: Kirigami.Units.iconSizes.small
        onClicked: root.expanded = !root.expanded
        RowLayout {
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                source: Plasmoid.icon
                Layout.fillHeight: true
                Layout.preferredWidth: height
            }
            PlasmaComponents.Label {
                visible: root.stats !== null && Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                text: root.stats ? root.stats.contributionsCollection.contributionCalendar.totalContributions : ""
            }
        }
    }

    // Desktop design
    fullRepresentation: ColumnLayout {
        id: full
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.minimumHeight: Kirigami.Units.gridUnit * 22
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
                }
                PlasmaComponents.Label {
                    text: root.stats ? "@" + root.stats.login : ""
                    opacity: 0.5
                }
            }
            Item { Layout.fillWidth: true }
            PlasmaComponents.ToolButton {
                icon.name: "view-refresh"
                enabled: !root.loading
                onClicked: root.refresh()
                PlasmaComponents.ToolTip { text: i18n("Refresh") }
            }
        }

        // Horizontal separator
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            visible: root.stats !== null
            color: "#cccccc"
            opacity: 0.1
        }

        // Detailed stats
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.stats !== null
            spacing: Kirigami.Units.largeSpacing
            Repeater {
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
                    }
                    PlasmaComponents.Label {
                        text: modelData.label
                        Layout.fillWidth: true
                    }
                    PlasmaComponents.Label {
                        text: modelData.value
                        font.bold: true
                    }
                }
            }
        }

        // Horizontal separator
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            visible: root.stats !== null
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
            }
            Kirigami.Heading {
                level: 5
                text: i18n("Contributions")
                Layout.fillWidth: true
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
                            const wd = new Date(+p[0], +p[1] - 1, +p[2]).getDay()   // 0 = Sunday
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

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    if (!weeks || weeks.length === 0) return
                        let max = 1
                        for (const col of weeks) for (const d of col) if (d) max = Math.max(max, d.contributionCount)
                            const hl = Kirigami.Theme.highlightColor
                            const tc = Kirigami.Theme.textColor
                            const empty = Qt.rgba(tc.r, tc.g, tc.b, 0.1)
                            for (let i = 0; i < weeks.length; i++) {
                                for (let j = 0; j < 7; j++) {
                                    const d = weeks[i][j]
                                    if (!d) continue
                                        const c = d.contributionCount
                                        ctx.fillStyle = c === 0 ? empty
                                        : Qt.rgba(hl.r, hl.g, hl.b, 0.25 + 0.75 * Math.min(1, c / max))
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
            Layout.fillHeight: true
            visible: root.errorText !== ""
            icon.name: "dialog-error"
            text: root.errorText
            helpfulAction: Kirigami.Action {
                text: i18n("Configure…")
                icon.name: "configure"
                onTriggered: Plasmoid.internalAction("configure").trigger()
            }
        }
        Item { Layout.fillHeight: true; visible: root.stats !== null }
    }
}
