import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    property alias cfg_token: tokenField.text
    property alias cfg_refreshMinutes: refreshSpin.value
    property alias cfg_showGraph: graphCheck.checked
    property alias cfg_weekStart: weekStartBox.currentIndex
    property string cfg_rows
    property string cfg_rowsDefault

    readonly property var rowInfo: ({
        commits: { label: i18n("Total Commits"), icon: "vcs-commit" },
        repos:   { label: i18n("Total Repositories"), icon: "folder-git" },
        prs:     { label: i18n("PRs"), icon: "vcs-merge" },
        issues:  { label: i18n("Issues"), icon: "tools-report-bug" },
        reviews: { label: i18n("Reviews"), icon: "view-preview" }
    })
    property bool syncing: false

    ListModel { id: rowsModel }

    function loadRows() {
        rowsModel.clear()
        const seen = {}
        for (const part of (cfg_rows || "").split(",")) {
            const [id, on] = part.split(":")
            if (rowInfo[id] && !seen[id]) {
                seen[id] = true
                rowsModel.append({ rid: id, shown: on !== "0" })
            }
        }
        for (const id in rowInfo)
            if (!seen[id]) rowsModel.append({ rid: id, shown: true })
    }
    function saveRows() {
        const parts = []
        for (let i = 0; i < rowsModel.count; i++) {
            const r = rowsModel.get(i)
            parts.push(r.rid + ":" + (r.shown ? "1" : "0"))
        }
        syncing = true
        cfg_rows = parts.join(",")
        syncing = false
    }
    onCfg_rowsChanged: if (!syncing) loadRows()
    Component.onCompleted: loadRows()

    QQC2.TextField {
        id: tokenField
        Kirigami.FormData.label: i18n("Access token:")
        echoMode: TextInput.Password
        placeholderText: "ghp_..."
    }
    QQC2.Label {
        text: i18n("A personal access token is required.\nA fine-grained or classic token with no extra scopes works for public data;\nadd the \"repo\" scope to include private contributions/repositories.")
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        Layout.maximumWidth: Kirigami.Units.gridUnit * 22
    }
    QQC2.SpinBox {
        id: refreshSpin
        Kirigami.FormData.label: i18n("Refresh every (min):")
        from: 5
        to: 1440
    }
    QQC2.CheckBox {
        id: graphCheck
        Kirigami.FormData.label: i18n("Display:")
        text: i18n("Show contribution graph")
    }

    QQC2.ComboBox {
        id: weekStartBox
        Kirigami.FormData.label: i18n("Week starts on:")
        model: [i18n("Sunday"), i18n("Monday")]
    }

    ColumnLayout {
        Kirigami.FormData.label: i18n("Stat rows:")
        Kirigami.FormData.labelAlignment: Qt.AlignTop
        spacing: 0
        Repeater {
            model: rowsModel
            delegate: RowLayout {
                required property int index
                required property string rid
                required property bool shown
                spacing: Kirigami.Units.smallSpacing
                QQC2.CheckBox {
                    checked: shown
                    onToggled: { rowsModel.setProperty(index, "shown", checked); page.saveRows() }
                }
                Kirigami.Icon {
                    source: page.rowInfo[rid].icon
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                    opacity: shown ? 1 : 0.4
                }
                QQC2.Label {
                    text: page.rowInfo[rid].label
                    opacity: shown ? 1 : 0.4
                    Layout.fillWidth: true
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 9
                }
                QQC2.ToolButton {
                    icon.name: "go-up"
                    enabled: index > 0
                    onClicked: { rowsModel.move(index, index - 1, 1); page.saveRows() }
                }
                QQC2.ToolButton {
                    icon.name: "go-down"
                    enabled: index < rowsModel.count - 1
                    onClicked: { rowsModel.move(index, index + 1, 1); page.saveRows() }
                }
            }
        }
    }
}
