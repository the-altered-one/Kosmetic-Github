import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_panelIconStyle: panelStyleBox.currentIndex

    Kirigami.FormLayout {
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Icon customization")
        }

        QQC2.ComboBox {
            id: panelStyleBox
            Kirigami.FormData.label: i18n("Panel icon:")
            model: [
                i18n("Today dot"),
                i18n("Streak counter"),
                i18n("Today's number"),
                i18n("Profile picture")
            ]
        }

        QQC2.Label {
            Kirigami.FormData.label: i18n("Styles:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            textFormat: Text.RichText
            font: Kirigami.Theme.defaultFont
            opacity: 0.8
            text: "<ul style='margin-left:-20px'>"
            + "<li>" + i18n("<b>Today dot:</b> a circle that is filled when you've made a contribution today and an outline when you haven't.") + "</li>"
            + "<li>" + i18n("<b>Streak counter:</b> an outlined circle showing how many days in a row you've contributed.") + "</li>"
            + "<li>" + i18n("<b>Today's number:</b> a plain number showing how many contributions you've made today.") + "</li>"
            + "<li>" + i18n("<b>Profile picture:</b> your GitHub avatar inside a round ring.") + "</li>"
            + "</ul>"
        }
    }
}
