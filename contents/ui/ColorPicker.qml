import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

RowLayout {
    id: root
    property string value: ""
    property color fallback: Kirigami.Theme.textColor

    spacing: Kirigami.Units.smallSpacing

    Rectangle {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 1.5
        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.5
        radius: 3
        color: root.value !== "" ? root.value : root.fallback
        border.width: 1
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.4)
    }
    QQC2.Button {
        text: root.value !== "" ? root.value.toUpperCase() : i18n("Choose color")
        onClicked: dialog.open()
    }
    QQC2.ToolButton {
        icon.name: "edit-undo"
        visible: root.value !== ""
        onClicked: root.value = ""
        QQC2.ToolTip.text: i18n("Reset to default theme")
        QQC2.ToolTip.visible: hovered
    }
    ColorDialog {
        id: dialog
        selectedColor: root.value !== "" ? root.value : root.fallback
        onAccepted: root.value = selectedColor.toString()
    }
}
