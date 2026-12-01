import QtQuick
import QtQuick.Controls

Item {
    id: root

    property int buttonIndex: 0
    property bool isEnabledSlot: true
    property string labelText: "BOUTON"
    property color baseColor: "#00F5D4"
    property string actionType: "url"
    property string execState: "idle" // idle | running | success | error

    signal clicked()
    signal rightClicked()

    property bool isPressed: mouseArea.pressed && (mouseArea.pressedButtons & Qt.LeftButton)
    property bool isHovered: mouseArea.containsMouse
    property real depthOffset: isPressed ? 1.5 : (isHovered ? 8.5 : 6.0)
    readonly property string slotNumberText: "#" + (root.buttonIndex + 1 < 10 ? "0" : "") + (root.buttonIndex + 1)

    // =========================================================================
    // MODE 1 : EMPLACEMENT VIDE (façon cavité Stream Deck avec bouton "+")
    // =========================================================================
    Rectangle {
        id: emptySlotSocket
        visible: !root.isEnabledSlot
        anchors.fill: parent
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        radius: 12
        color: root.isHovered ? "#0E1629" : "#080C17"
        border.width: root.isHovered ? 1.5 : 1
        border.color: root.isHovered ? "#00F5D4" : "#1C2947"

        Behavior on color { ColorAnimation { duration: 120 } }

        // Numéro discret de l'emplacement
        Text {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 9
            text: root.slotNumberText
            color: root.isHovered ? "#7EA0CC" : "#384B70"
            font.pixelSize: 10
            font.bold: true
        }

        // Icône "+" centrale et libellé d'ajout
        Column {
            anchors.centerIn: parent
            spacing: 4

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 30
                height: 30
                radius: 15
                color: root.isHovered ? "#162845" : "#0D1424"
                border.width: 1.5
                border.color: root.isHovered ? "#00F5D4" : "#283B63"

                Text {
                    anchors.centerIn: parent
                    text: "+"
                    color: root.isHovered ? "#00F5D4" : "#556E9C"
                    font.pixelSize: 18
                    font.bold: true
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.isHovered ? "AJOUTER" : "LIBRE"
                color: root.isHovered ? "#00F5D4" : "#41567D"
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 0.8
            }
        }
    }

    // =========================================================================
    // MODE 2 : BOUTON 3D ACTIF
    // =========================================================================
    Item {
        id: active3DContainer
        visible: root.isEnabledSlot
        anchors.fill: parent

        // Ombre portée profonde sous le socle
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            anchors.bottomMargin: -2
            height: parent.height - 6
            radius: 13
            color: "#88000000"
        }

        // Socle 3D inférieur (extrusion mécanique)
        Rectangle {
            id: baseExtrusion
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height - 6
            radius: 12
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.darker(root.baseColor, 2.2) }
                GradientStop { position: 1.0; color: Qt.darker(root.baseColor, 3.4) }
            }
            border.width: 1
            border.color: Qt.darker(root.baseColor, 1.7)
        }

        // Halo néon subtil au survol ou exécution
        Rectangle {
            id: neonHalo
            anchors.fill: topFace
            anchors.margins: -3
            radius: 14
            color: "transparent"
            border.width: root.execState !== "idle" ? 2.5 : (root.isHovered ? 2 : 0)
            border.color: {
                if (root.execState === "running") return "#FEE440"
                if (root.execState === "error") return "#FF2A55"
                if (root.execState === "success") return "#00FF88"
                return root.baseColor
            }
            opacity: root.isHovered || root.execState !== "idle" ? 0.9 : 0.0

            Behavior on opacity { NumberAnimation { duration: 140 } }

            SequentialAnimation on opacity {
                running: root.isEnabledSlot && root.execState === "running"
                loops: Animation.Infinite
                NumberAnimation { from: 0.95; to: 0.35; duration: 480; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.35; to: 0.95; duration: 480; easing.type: Easing.InOutSine }
            }
        }

        // Face supérieure 3D du bouton
        Rectangle {
            id: topFace
            width: parent.width
            height: parent.height - 8
            y: 8 - root.depthOffset
            radius: 12

            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Qt.lighter(root.baseColor, root.isHovered ? 1.28 : 1.12)
                }
                GradientStop {
                    position: 0.38
                    color: Qt.darker(root.baseColor, 1.55)
                }
                GradientStop {
                    position: 1.0
                    color: "#0F1420"
                }
            }

            border.width: 2
            border.color: {
                if (root.isPressed) return "#FFFFFF"
                if (root.execState === "running") return "#FEE440"
                if (root.execState === "success") return "#00FF88"
                if (root.execState === "error") return "#FF2A55"
                return root.baseColor
            }

            Behavior on y {
                NumberAnimation { duration: 75; easing.type: Easing.OutQuad }
            }

            // Reflet biseauté supérieur
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.topMargin: 3
                height: 2
                radius: 1
                color: "#88FFFFFF"
            }

            // Détail cyber : encoche décorative coin inférieur gauche
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.margins: 8
                width: 6
                height: 6
                radius: 1
                color: "transparent"
                border.width: 1
                border.color: "#55FFFFFF"
            }

            // Badge type d'action
            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 8
                width: badgeText.implicitWidth + 12
                height: 18
                radius: 5
                color: "#CC090D16"
                border.width: 1
                border.color: root.baseColor

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: {
                        if (root.actionType === "ia_locale") return "IA LOCALE"
                        if (root.actionType === "ia_cloud") return "IA CLOUD"
                        if (root.actionType === "commande") return "CMD"
                        return "URL"
                    }
                    color: "#EAF2FF"
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: 0.5
                }
            }

            // Numéro du bouton
            Text {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 9
                text: root.slotNumberText
                color: "#D0DEFA"
                font.pixelSize: 10
                font.bold: true
            }

            // Libellé principal
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 5
                width: parent.width - 18
                text: root.labelText
                color: "#FFFFFF"
                font.pixelSize: 14
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            // Indicateur LED d'état en bas
            Rectangle {
                id: statusLed
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: 7
                width: root.execState === "running" ? 38 : 28
                height: 4
                radius: 2
                color: {
                    if (root.execState === "running") return "#FEE440"
                    if (root.execState === "success") return "#00FF88"
                    if (root.execState === "error") return "#FF2A55"
                    return root.baseColor
                }

                Behavior on width { NumberAnimation { duration: 150 } }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                root.rightClicked()
            } else {
                root.clicked()
            }
        }
    }

    ToolTip.visible: root.isHovered
    ToolTip.delay: 650
    ToolTip.text: root.isEnabledSlot
                  ? ("Clic gauche : Exécuter  |  Clic droit : Configurer ou supprimer " + root.slotNumberText)
                  : ("Emplacement " + root.slotNumberText + " libre — Cliquez pour créer un nouveau bouton")
}
