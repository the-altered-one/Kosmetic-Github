import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property alias cfg_showGraph: graphCheck.checked
    property alias cfg_weekStart: weekStartBox.currentIndex
    property string cfg_rows
    property string cfg_rowsDefault
    property alias cfg_colorText: textPicker.value
    property alias cfg_colorIcons: iconPicker.value
    property alias cfg_colorGraphActive: graphActivePicker.value
    property alias cfg_colorGraphEmpty: graphEmptyPicker.value
    property alias cfg_showQuote: quoteCheck.checked
    property alias cfg_quoteEvery: quoteEverySpin.value
    property alias cfg_quoteUnit: quoteUnitBox.currentIndex
    property alias cfg_graphIntensity: intensityBox.currentIndex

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
    onCfg_rowsChanged: if (!syncing) Qt.callLater(loadRows)
    Component.onCompleted: Qt.callLater(loadRows)

    Kirigami.FormLayout {
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Github Stats")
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
                        source: (page.rowInfo[rid] || {}).icon || ""
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        opacity: shown ? 1 : 0.4
                    }
                    QQC2.Label {
                        text: (page.rowInfo[rid] || {}).label || ""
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

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Github Graph")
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
            enabled: graphCheck.checked
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Theme customization")
        }

        ColorPicker { id: textPicker; Kirigami.FormData.label: i18n("Text:") }
        ColorPicker { id: iconPicker; Kirigami.FormData.label: i18n("Icons:") }
        ColorPicker { id: graphActivePicker; Kirigami.FormData.label: i18n("Graph (active):");  fallback: Kirigami.Theme.highlightColor; enabled: graphCheck.checked }
        ColorPicker { id: graphEmptyPicker; Kirigami.FormData.label: i18n("Graph (empty):");   fallback: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1); enabled: graphCheck.checked }

        QQC2.ComboBox {
            id: intensityBox
            Kirigami.FormData.label: i18n("Graph intensity:")
            enabled: graphCheck.checked
            model: [i18n("Percentage-based"), i18n("Static (Github default)")]
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Quote")
        }

        QQC2.CheckBox {
            id: quoteCheck
            Kirigami.FormData.label: i18n("Quote:")
            text: i18n("Show quote")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Change every:")
            enabled: quoteCheck.checked
            
            QQC2.SpinBox {
                id: quoteEverySpin
                from: 1
                to: 999
            }

            QQC2.ComboBox {
                id: quoteUnitBox
                model: [i18n("minutes"), i18n("hours"), i18n("days")]
            }
        }
    }
}
