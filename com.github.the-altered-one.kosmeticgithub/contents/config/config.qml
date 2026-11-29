import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "configure"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Panel Appearance")
        icon: "view-list-icons"
        source: "configPanel.qml"
    }
    ConfigCategory {
        name: i18n("Desktop Appearance")
        icon: "preferences-desktop-theme"
        source: "configDesktop.qml"
    }
}
