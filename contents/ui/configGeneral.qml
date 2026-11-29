import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    property alias cfg_token: tokenField.text
    property alias cfg_refreshMinutes: refreshSpin.value

    Kirigami.Separator {
        Kirigami.FormData.isSection: true
        Kirigami.FormData.label: i18n("Initial setup:")
    }

    QQC2.TextField {
        id: tokenField
        Kirigami.FormData.label: i18n("Access token:")
        echoMode: TextInput.Password
        placeholderText: "ghp_..."
    }

    QQC2.SpinBox {
        id: refreshSpin
        Kirigami.FormData.label: i18n("Refresh every (min):")
        from: 5
        to: 1440
    }

    Kirigami.Separator {
        Kirigami.FormData.isSection: true
        Kirigami.FormData.label: i18n("How to get access token:")
    }

    QQC2.Label {
        Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        wrapMode: Text.WordWrap
        textFormat: Text.RichText
        font: Kirigami.Theme.defaultFont
        opacity: 0.8
        text: "<ul style='margin-left:-20px'>"
        + "<li>" + i18n("Open <a href='https://github.com/settings/tokens'>github.com/settings/tokens</a> (Settings → Developer settings → Personal access tokens → Tokens (classic)).") + "</li>"
        + "<li>" + i18n("Click <b>Generate new token → Generate new token (classic)</b>.") + "</li>"
        + "<li>" + i18n("Give it any name and choose an expiration date.") + "</li>"
        + "<li>" + i18n("No scopes are needed for public data. Add the <b>'repo'</b> scope to include private repositories and contributions.") + "</li>"
        + "<li>" + i18n("Click <b>Generate token</b> and copy it.") + "</li>"
        + "<li>" + i18n("Paste it into the <b>Access token</b> field above, and you're done.") + "</li>"
        + "</ul>"
        onLinkActivated: link => Qt.openUrlExternally(link)
    }
}
