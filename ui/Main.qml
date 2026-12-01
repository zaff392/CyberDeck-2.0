import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 1140
    height: 800
    minimumWidth: 940
    minimumHeight: 680
    visible: true
    title: "CyberDeck 20 — Panneau de Commande Multi-Pages IA & Macros"
    color: "#090C14"

    property int selectedButtonIndex: 0
    property var buttonStates: ({})
    property bool showApiKey: false
    property bool showQuickSlotsList: false

    readonly property var actionTypes: ["ia_locale", "ia_cloud", "commande", "url"]
    readonly property var cyberPalette: [
        "#00F5D4", "#FF2A85", "#7B2CBF", "#00BBF9", "#FEE440",
        "#FF5400", "#06D6A0", "#9B5DE5", "#4361EE", "#EF233C"
    ]

    Connections {
        target: deckController
        function onButtonStateChanged(pageId, buttonId, state) {
            var copy = Object.assign({}, window.buttonStates)
            copy[pageId + ":" + buttonId] = state
            window.buttonStates = copy
        }
    }

    function isValidHexColor(str) {
        return /^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/.test((str || "").trim())
    }

    function openSettingsFor(index, createIfEmpty) {
        if (createIfEmpty) {
            deckController.createButtonInSlot(index)
        }
        window.selectedButtonIndex = index
        loadPageIntoForm()
        loadButtonIntoForm(index)
        loadAiIntoForm()
        settingsDrawer.open()
    }

    function loadPageIntoForm() {
        pageNameField.text = deckController.currentPageName || ""
    }

    function loadButtonIntoForm(index) {
        var btn = deckController.buttons[index]
        if (!btn) return
        labelField.text = btn.label || ""
        colorField.text = btn.color || "#00F5D4"
        copyCheck.checked = btn.copy_output !== false

        var typeIdx = window.actionTypes.indexOf(btn.action_type)
        actionTypeCombo.currentIndex = typeIdx >= 0 ? typeIdx : 0

        targetField.text = btn.target || ""
        promptArea.text = btn.prompt || ""
    }

    function loadAiIntoForm() {
        var ai = deckController.aiConfig
        localUrlField.text = ai.local_url || ""
        localModelField.text = ai.local_model || ""
        cloudUrlField.text = ai.cloud_url || ""
        cloudModelField.text = ai.cloud_model || ""
        cloudKeyField.text = ai.cloud_api_key || ""
    }

    function applyFormChanges(forceEnableSlot) {
        if (pageNameField.text.trim().length > 0 && pageNameField.text.trim().toUpperCase() !== deckController.currentPageName) {
            deckController.renamePage(deckController.currentPageIndex, pageNameField.text)
        }

        var currentBtn = deckController.buttons[window.selectedButtonIndex]
        if (forceEnableSlot || (currentBtn && currentBtn.enabled !== false)) {
            deckController.updateButton(
                window.selectedButtonIndex,
                labelField.text,
                colorField.text,
                window.actionTypes[actionTypeCombo.currentIndex],
                targetField.text,
                promptArea.text,
                copyCheck.checked
            )
        }

        deckController.updateAiConfig(
            localUrlField.text,
            localModelField.text,
            cloudUrlField.text,
            cloudModelField.text,
            cloudKeyField.text
        )
    }

    // Fond dégradé + grille cyberpunk subtile sur Canvas
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#0B101D" }
            GradientStop { position: 0.55; color: "#080B14" }
            GradientStop { position: 1.0; color: "#05070D" }
        }

        Canvas {
            anchors.fill: parent
            opacity: 0.16
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.strokeStyle = "#1E325C"
                ctx.lineWidth = 1
                var step = 36
                for (var x = 0; x < width; x += step) {
                    ctx.beginPath()
                    ctx.moveTo(x, 0)
                    ctx.lineTo(x, height)
                    ctx.stroke()
                }
                for (var y = 0; y < height; y += step) {
                    ctx.beginPath()
                    ctx.moveTo(0, y)
                    ctx.lineTo(width, y)
                    ctx.stroke()
                }
            }
        }
    }

    // Ligne lumineuse néon tout en haut de la fenêtre
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#00F5D4" }
            GradientStop { position: 0.5; color: "#7B2CBF" }
            GradientStop { position: 1.0; color: "#FF2A85" }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        // Barre supérieure (Titre + Paramètres)
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                width: 6
                height: 40
                radius: 3
                color: "#00F5D4"
            }

            ColumnLayout {
                spacing: 2
                Text {
                    text: "CYBERDECK // 20"
                    color: "#00F5D4"
                    font.pixelSize: 22
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "CONSOLE STREAM DECK MULTI-PAGES • MACROS WINDOWS & IA"
                    color: "#8C9EFF"
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 0.6
                }
            }

            Item { Layout.fillWidth: true }

            // Rappel astuce
            Rectangle {
                visible: window.width >= 1020
                height: 32
                implicitWidth: hintLabel.implicitWidth + 20
                radius: 6
                color: "#101729"
                border.width: 1
                border.color: "#223052"

                Text {
                    id: hintLabel
                    anchors.centerIn: parent
                    text: "Clic sur '+' : Créer  •  Clic droit : Renommer / Supprimer"
                    color: "#8EA2C8"
                    font.pixelSize: 11
                }
            }

            Button {
                id: topSettingsBtn
                text: "⚙ PARAMÈTRES"
                font.bold: true
                font.pixelSize: 12
                onClicked: window.openSettingsFor(window.selectedButtonIndex, false)
                background: Rectangle {
                    implicitWidth: 160
                    implicitHeight: 40
                    radius: 8
                    color: topSettingsBtn.down ? "#00F5D4" : (topSettingsBtn.hovered ? "#1A2844" : "#111A2E")
                    border.width: 1.5
                    border.color: "#00F5D4"
                }
                contentItem: Text {
                    text: topSettingsBtn.text
                    color: topSettingsBtn.down ? "#090C14" : "#00F5D4"
                    font: topSettingsBtn.font
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        // Barre d'onglets des Pages (façon Stream Deck)
        Rectangle {
            Layout.fillWidth: true
            height: 46
            radius: 10
            color: "#0B1120"
            border.width: 1
            border.color: "#1E2F54"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 8

                Text {
                    text: "PAGES :"
                    color: "#7E93BA"
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 0.8
                }

                // Liste horizontale défilante des pages
                ListView {
                    id: pagesBar
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 6
                    Layout.bottomMargin: 6
                    orientation: ListView.Horizontal
                    spacing: 8
                    clip: true
                    model: deckController.pageNames

                    delegate: Rectangle {
                        readonly property bool isCurrent: index === deckController.currentPageIndex
                        width: pageTabText.implicitWidth + 28
                        height: pagesBar.height
                        radius: 7
                        color: isCurrent ? "#16294A" : (tabMouse.containsMouse ? "#121C34" : "#0D1426")
                        border.width: isCurrent ? 1.5 : 1
                        border.color: isCurrent ? "#00F5D4" : "#24365C"

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            Rectangle {
                                width: 6
                                height: 6
                                radius: 3
                                color: isCurrent ? "#00F5D4" : "#445A85"
                            }

                            Text {
                                id: pageTabText
                                text: (index + 1) + ". " + modelData
                                color: isCurrent ? "#FFFFFF" : "#9BB0D6"
                                font.pixelSize: 12
                                font.bold: isCurrent
                            }
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: deckController.selectPage(index)
                        }
                    }
                }

                // Bouton + Nouvelle Page
                Button {
                    id: addPageBtn
                    text: "+ NOUVELLE PAGE"
                    font.pixelSize: 11
                    font.bold: true
                    onClicked: newPageDialog.open()
                    background: Rectangle {
                        implicitWidth: 138
                        implicitHeight: 32
                        radius: 7
                        color: addPageBtn.hovered ? "#2B1430" : "#171126"
                        border.width: 1.5
                        border.color: "#FF2A85"
                    }
                    contentItem: Text {
                        text: addPageBtn.text
                        color: "#FF5C9E"
                        font: addPageBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }

        // Grille des 20 emplacements (5 colonnes x 4 lignes) de la page active
        GridLayout {
            id: deckGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 5
            rowSpacing: 14
            columnSpacing: 14

            Repeater {
                model: deckController.buttons

                CyberButton3D {
                    id: btnItem
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    buttonIndex: index
                    isEnabledSlot: modelData.enabled !== false
                    labelText: modelData.label
                    baseColor: modelData.color
                    actionType: modelData.action_type
                    execState: window.buttonStates[deckController.currentPageIndex + ":" + index] || "idle"
                    onClicked: {
                        if (modelData.enabled === false) {
                            window.openSettingsFor(index, true)
                        } else {
                            deckController.triggerButton(index)
                        }
                    }
                    onRightClicked: {
                        if (modelData.enabled === false) {
                            window.openSettingsFor(index, true)
                        } else {
                            slotContextMenu.targetSlotIndex = index
                            slotContextMenu.popup()
                        }
                    }
                }
            }
        }

        // Console de retour / statut (Terminal Cyberpunk)
        Rectangle {
            Layout.fillWidth: true
            height: 88
            radius: 10
            color: "#0B101E"
            border.width: 1.5
            border.color: deckController.statusOk ? "#22355C" : "#FF2A55"

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12

                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    spacing: 4

                    Text {
                        text: deckController.statusOk ? "TERMINAL >" : "ERREUR >"
                        color: deckController.statusOk ? "#FF2A85" : "#FF2A55"
                        font.bold: true
                        font.pixelSize: 12
                    }

                    Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        color: deckController.statusOk ? "#00F5D4" : "#FF2A55"
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    TextArea {
                        id: terminalArea
                        readOnly: true
                        selectByMouse: true
                        text: deckController.statusMessage
                        color: deckController.statusOk ? "#E2ECFF" : "#FF99AD"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        background: null
                    }
                }

                Button {
                    id: copyTermBtn
                    Layout.alignment: Qt.AlignTop
                    text: "COPIER"
                    font.pixelSize: 10
                    font.bold: true
                    onClicked: deckController.copyTerminalOutput()
                    background: Rectangle {
                        implicitWidth: 68
                        implicitHeight: 28
                        radius: 6
                        color: copyTermBtn.hovered ? "#1E2B4A" : "#131C31"
                        border.width: 1
                        border.color: "#334A7C"
                    }
                    contentItem: Text {
                        text: copyTermBtn.text
                        color: "#A8B8D0"
                        font: copyTermBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }

    // Menu contextuel rapide au clic droit sur n'importe quel bouton 3D
    Menu {
        id: slotContextMenu
        property int targetSlotIndex: 0
        width: 240
        padding: 6

        background: Rectangle {
            color: "#0C1324"
            radius: 8
            border.width: 1.5
            border.color: "#00F5D4"
        }

        MenuItem {
            text: "⚙ Configurer l'action..."
            onTriggered: window.openSettingsFor(slotContextMenu.targetSlotIndex, false)
            background: Rectangle {
                radius: 5
                color: parent.highlighted ? "#192A4C" : "transparent"
            }
            contentItem: Text {
                text: parent.text
                color: "#E8F0FF"
                font.pixelSize: 12
                font.bold: true
                leftPadding: 8
                verticalAlignment: Text.AlignVCenter
            }
        }

        MenuItem {
            text: "✏ Renommer à la volée..."
            onTriggered: {
                quickRenamePopup.slotIndex = slotContextMenu.targetSlotIndex
                quickRenamePopup.open()
            }
            background: Rectangle {
                radius: 5
                color: parent.highlighted ? "#192A4C" : "transparent"
            }
            contentItem: Text {
                text: parent.text
                color: "#00F5D4"
                font.pixelSize: 12
                leftPadding: 8
                verticalAlignment: Text.AlignVCenter
            }
        }

        MenuSeparator {
            contentItem: Rectangle { implicitHeight: 1; color: "#223459" }
        }

        MenuItem {
            text: "🗑 Supprimer ce bouton"
            onTriggered: deckController.deleteButton(slotContextMenu.targetSlotIndex)
            background: Rectangle {
                radius: 5
                color: parent.highlighted ? "#381222" : "transparent"
            }
            contentItem: Text {
                text: parent.text
                color: "#FF6B8B"
                font.pixelSize: 12
                font.bold: true
                leftPadding: 8
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    // Composant champ texte sombre réutilisable
    component CyberTextField : TextField {
        color: "#F0F5FF"
        placeholderTextColor: "#5D6F91"
        selectionColor: "#00F5D4"
        selectedTextColor: "#090C14"
        font.pixelSize: 13
        leftPadding: 12
        rightPadding: 12
        topPadding: 9
        bottomPadding: 9
        background: Rectangle {
            implicitHeight: 38
            radius: 7
            color: parent.activeFocus ? "#131D35" : "#0E1526"
            border.width: parent.activeFocus ? 1.5 : 1
            border.color: parent.activeFocus ? "#00F5D4" : "#263659"
        }
    }

    // Modale de renommage rapide à la volée d'un bouton
    Popup {
        id: quickRenamePopup
        property int slotIndex: 0
        anchors.centerIn: parent
        width: 370
        modal: true
        focus: true
        padding: 20
        onOpened: {
            var b = deckController.buttons[slotIndex]
            quickRenameInput.text = b ? b.label : ""
            quickRenameInput.selectAll()
            quickRenameInput.forceActiveFocus()
        }

        Overlay.modal: Rectangle { color: "#B003050A" }

        background: Rectangle {
            color: "#0C1324"
            radius: 12
            border.width: 1.5
            border.color: "#00F5D4"
        }

        contentItem: ColumnLayout {
            spacing: 12

            Text {
                text: "RENOMMER LE BOUTON #" + (quickRenamePopup.slotIndex + 1 < 10 ? "0" : "") + (quickRenamePopup.slotIndex + 1)
                color: "#00F5D4"
                font.pixelSize: 15
                font.bold: true
            }

            CyberTextField {
                id: quickRenameInput
                Layout.fillWidth: true
                placeholderText: "Nouveau nom du bouton..."
                onAccepted: confirmQuickRenameBtn.clicked()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Item { Layout.fillWidth: true }

                Button {
                    id: cancelQuickRenameBtn
                    text: "ANNULER"
                    font.pixelSize: 11
                    font.bold: true
                    onClicked: quickRenamePopup.close()
                    background: Rectangle {
                        implicitWidth: 90
                        implicitHeight: 34
                        radius: 7
                        color: cancelQuickRenameBtn.hovered ? "#1B2640" : "#121A2D"
                        border.width: 1
                        border.color: "#2D3D63"
                    }
                    contentItem: Text {
                        text: cancelQuickRenameBtn.text
                        color: "#C8D6F0"
                        font: cancelQuickRenameBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    id: confirmQuickRenameBtn
                    text: "✓ RENOMMER"
                    font.pixelSize: 11
                    font.bold: true
                    onClicked: {
                        deckController.renameButton(quickRenamePopup.slotIndex, quickRenameInput.text)
                        if (settingsDrawer.opened && window.selectedButtonIndex === quickRenamePopup.slotIndex) {
                            labelField.text = quickRenameInput.text
                        }
                        quickRenamePopup.close()
                    }
                    background: Rectangle {
                        implicitWidth: 115
                        implicitHeight: 34
                        radius: 7
                        color: confirmQuickRenameBtn.hovered ? "#26FFE3" : "#00F5D4"
                    }
                    contentItem: Text {
                        text: confirmQuickRenameBtn.text
                        color: "#070B12"
                        font: confirmQuickRenameBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }

    // Modale de création rapide d'une nouvelle Page
    Popup {
        id: newPageDialog
        anchors.centerIn: parent
        width: 390
        modal: true
        focus: true
        padding: 20
        onOpened: {
            newPageTitleInput.text = ""
            newPageTitleInput.forceActiveFocus()
        }

        Overlay.modal: Rectangle { color: "#B003050A" }

        background: Rectangle {
            color: "#0C1324"
            radius: 12
            border.width: 1.5
            border.color: "#FF2A85"
        }

        contentItem: ColumnLayout {
            spacing: 12

            Text {
                text: "CRÉER UNE NOUVELLE PAGE"
                color: "#FF5C9E"
                font.pixelSize: 16
                font.bold: true
                font.letterSpacing: 0.8
            }

            Text {
                Layout.fillWidth: true
                text: "Chaque nouvelle page dispose de 20 emplacements libres prêts à accueillir vos macros ou prompts IA."
                color: "#93A7CC"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }

            CyberTextField {
                id: newPageTitleInput
                Layout.fillWidth: true
                placeholderText: "Ex: DÉVELOPPEMENT, STREAMING, BUREAUTIQUE..."
                onAccepted: confirmCreatePageBtn.clicked()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Item { Layout.fillWidth: true }

                Button {
                    id: cancelPageModalBtn
                    text: "ANNULER"
                    font.pixelSize: 11
                    font.bold: true
                    onClicked: newPageDialog.close()
                    background: Rectangle {
                        implicitWidth: 92
                        implicitHeight: 36
                        radius: 7
                        color: cancelPageModalBtn.hovered ? "#1B2640" : "#121A2D"
                        border.width: 1
                        border.color: "#2D3D63"
                    }
                    contentItem: Text {
                        text: cancelPageModalBtn.text
                        color: "#C8D6F0"
                        font: cancelPageModalBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    id: confirmCreatePageBtn
                    text: "+ CRÉER LA PAGE"
                    font.pixelSize: 11
                    font.bold: true
                    onClicked: {
                        deckController.addPage(newPageTitleInput.text)
                        newPageDialog.close()
                    }
                    background: Rectangle {
                        implicitWidth: 138
                        implicitHeight: 36
                        radius: 7
                        color: confirmCreatePageBtn.hovered ? "#FF4796" : "#FF2A85"
                    }
                    contentItem: Text {
                        text: confirmCreatePageBtn.text
                        color: "#FFFFFF"
                        font: confirmCreatePageBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }

    // Panneau latéral Paramètres
    Drawer {
        id: settingsDrawer
        edge: Qt.RightEdge
        width: Math.min(window.width * 0.62, 610)
        height: window.height
        modal: true

        Overlay.modal: Rectangle {
            color: "#AA03050A"
        }

        background: Rectangle {
            color: "#0A0F1D"
            border.width: 1.5
            border.color: "#00F5D4"
        }

        readonly property bool currentSlotIsEnabled: {
            var b = deckController.buttons[window.selectedButtonIndex]
            return b ? (b.enabled !== false) : false
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12

            // En-tête fixe du tiroir
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                ColumnLayout {
                    spacing: 2
                    Text {
                        text: "CONFIGURATION DU DECK"
                        color: "#00F5D4"
                        font.pixelSize: 18
                        font.bold: true
                        font.letterSpacing: 1
                    }
                    Text {
                        text: "Renommage et suppression à la volée des boutons & pages"
                        color: "#8094B8"
                        font.pixelSize: 11
                    }
                }

                Item { Layout.fillWidth: true }

                Button {
                    id: closeTopBtn
                    text: "✕"
                    onClicked: settingsDrawer.close()
                    background: Rectangle {
                        implicitWidth: 32
                        implicitHeight: 32
                        radius: 6
                        color: closeTopBtn.hovered ? "#2A1526" : "#131C30"
                        border.width: 1
                        border.color: closeTopBtn.hovered ? "#FF2A85" : "#28395E"
                    }
                    contentItem: Text {
                        text: closeTopBtn.text
                        color: closeTopBtn.hovered ? "#FF2A85" : "#A8B8D0"
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "#1E2D4D" }

            // Zone défilante du formulaire
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: availableWidth

                ColumnLayout {
                    width: parent.width
                    spacing: 12

                    // =====================================================
                    // SECTION 1 : GESTION DE LA PAGE ACTIVE
                    // =====================================================
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: pageBoxCol.implicitHeight + 20
                        radius: 8
                        color: "#0E162A"
                        border.width: 1
                        border.color: "#22365E"

                        ColumnLayout {
                            id: pageBoxCol
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "PAGE ACTIVE (" + (deckController.currentPageIndex + 1) + "/" + deckController.pageCount + ")"
                                    color: "#8C9EFF"
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.6
                                }
                                Item { Layout.fillWidth: true }
                                Button {
                                    id: delPageBtn
                                    visible: deckController.pageCount > 1
                                    text: "🗑 SUPPRIMER LA PAGE"
                                    font.pixelSize: 10
                                    font.bold: true
                                    onClicked: {
                                        if (deckController.deletePage(deckController.currentPageIndex)) {
                                            window.selectedButtonIndex = 0
                                            window.loadPageIntoForm()
                                            window.loadButtonIntoForm(0)
                                        }
                                    }
                                    background: Rectangle {
                                        implicitWidth: 145
                                        implicitHeight: 26
                                        radius: 5
                                        color: delPageBtn.hovered ? "#381222" : "#1C1222"
                                        border.width: 1
                                        border.color: "#FF2A55"
                                    }
                                    contentItem: Text {
                                        text: delPageBtn.text
                                        color: "#FF6B8B"
                                        font: delPageBtn.font
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                CyberTextField {
                                    id: pageNameField
                                    Layout.fillWidth: true
                                    placeholderText: "Nom de la page (ex. PRINCIPAL)"
                                    onAccepted: deckController.renamePage(deckController.currentPageIndex, pageNameField.text)
                                }
                                Button {
                                    id: renamePageBtn
                                    text: "RENOMMER"
                                    font.pixelSize: 10
                                    font.bold: true
                                    onClicked: deckController.renamePage(deckController.currentPageIndex, pageNameField.text)
                                    background: Rectangle {
                                        implicitWidth: 92
                                        implicitHeight: 38
                                        radius: 7
                                        color: renamePageBtn.hovered ? "#1B2A4A" : "#121D36"
                                        border.width: 1
                                        border.color: "#35508A"
                                    }
                                    contentItem: Text {
                                        text: renamePageBtn.text
                                        color: "#C4D6FA"
                                        font: renamePageBtn.font
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }
                    }

                    // =====================================================
                    // SECTION 1-BIS : GESTION À LA VOLÉE DES 20 BOUTONS
                    // =====================================================
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: quickMgrCol.implicitHeight + 20
                        radius: 8
                        color: "#0C1324"
                        border.width: 1
                        border.color: window.showQuickSlotsList ? "#00F5D4" : "#22365E"

                        ColumnLayout {
                            id: quickMgrCol
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: "⚡ GESTION À LA VOLÉE DES 20 BOUTONS"
                                    color: "#00F5D4"
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.5
                                }

                                Item { Layout.fillWidth: true }

                                Button {
                                    id: toggleQuickListBtn
                                    text: window.showQuickSlotsList ? "▲ MASQUER LA LISTE" : "▼ DÉPLIER LES 20 BOUTONS"
                                    font.pixelSize: 10
                                    font.bold: true
                                    onClicked: window.showQuickSlotsList = !window.showQuickSlotsList
                                    background: Rectangle {
                                        implicitWidth: 168
                                        implicitHeight: 26
                                        radius: 5
                                        color: toggleQuickListBtn.hovered ? "#192A4C" : "#111B33"
                                        border.width: 1
                                        border.color: "#00F5D4"
                                    }
                                    contentItem: Text {
                                        text: toggleQuickListBtn.text
                                        color: "#00F5D4"
                                        font: toggleQuickListBtn.font
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }

                            Text {
                                visible: window.showQuickSlotsList
                                Layout.fillWidth: true
                                text: "Renommez (Entrée ou ✓), supprimez (🗑) ou ajoutez (+) n'importe quel bouton avec effet immédiat :"
                                color: "#8DA2C9"
                                font.pixelSize: 11
                                wrapMode: Text.WordWrap
                            }

                            ColumnLayout {
                                visible: window.showQuickSlotsList
                                Layout.fillWidth: true
                                spacing: 5

                                Repeater {
                                    model: deckController.buttons

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 36
                                        radius: 6
                                        color: index === window.selectedButtonIndex ? "#152342" : "#0A101E"
                                        border.width: 1
                                        border.color: index === window.selectedButtonIndex ? "#00F5D4" : "#1B2947"

                                        readonly property bool slotActive: modelData.enabled !== false

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 6
                                            spacing: 6

                                            Rectangle {
                                                width: 8
                                                height: 8
                                                radius: 4
                                                color: slotActive ? modelData.color : "#314266"
                                            }

                                            Text {
                                                text: "#" + (index + 1 < 10 ? "0" : "") + (index + 1)
                                                color: slotActive ? "#D0DEFA" : "#556A91"
                                                font.pixelSize: 11
                                                font.bold: true
                                                Layout.preferredWidth: 28
                                            }

                                            TextField {
                                                id: inlineRenameInput
                                                visible: slotActive
                                                Layout.fillWidth: true
                                                text: modelData.label
                                                color: "#FFFFFF"
                                                font.pixelSize: 12
                                                leftPadding: 8
                                                rightPadding: 8
                                                topPadding: 4
                                                bottomPadding: 4
                                                selectByMouse: true
                                                onAccepted: {
                                                    deckController.renameButton(index, inlineRenameInput.text)
                                                    if (index === window.selectedButtonIndex) {
                                                        labelField.text = inlineRenameInput.text
                                                    }
                                                }
                                                background: Rectangle {
                                                    radius: 4
                                                    color: inlineRenameInput.activeFocus ? "#131F3B" : "#0E1629"
                                                    border.width: 1
                                                    border.color: inlineRenameInput.activeFocus ? "#00F5D4" : "#243559"
                                                }
                                            }

                                            Text {
                                                visible: !slotActive
                                                Layout.fillWidth: true
                                                text: "[Emplacement libre]"
                                                color: "#556A91"
                                                font.pixelSize: 11
                                                font.italic: true
                                            }

                                            // Valider renommage à la volée
                                            Button {
                                                id: rowRenameBtn
                                                visible: slotActive
                                                text: "✓"
                                                onClicked: {
                                                    deckController.renameButton(index, inlineRenameInput.text)
                                                    if (index === window.selectedButtonIndex) {
                                                        labelField.text = inlineRenameInput.text
                                                    }
                                                }
                                                background: Rectangle {
                                                    implicitWidth: 26
                                                    implicitHeight: 26
                                                    radius: 5
                                                    color: rowRenameBtn.hovered ? "#00F5D4" : "#12243A"
                                                    border.width: 1
                                                    border.color: "#00F5D4"
                                                }
                                                contentItem: Text {
                                                    text: "✓"
                                                    color: rowRenameBtn.hovered ? "#070B12" : "#00F5D4"
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                    horizontalAlignment: Text.AlignHCenter
                                                    verticalAlignment: Text.AlignVCenter
                                                }
                                                ToolTip.visible: hovered
                                                ToolTip.text: "Appliquer le nouveau nom immédiatement"
                                            }

                                            // Sélectionner pour éditer l'action détaillée
                                            Button {
                                                id: rowEditBtn
                                                visible: slotActive
                                                text: "⚙"
                                                onClicked: {
                                                    window.selectedButtonIndex = index
                                                    window.loadButtonIntoForm(index)
                                                }
                                                background: Rectangle {
                                                    implicitWidth: 26
                                                    implicitHeight: 26
                                                    radius: 5
                                                    color: rowEditBtn.hovered ? "#1F3159" : "#121B30"
                                                    border.width: 1
                                                    border.color: "#324A7D"
                                                }
                                                contentItem: Text {
                                                    text: "⚙"
                                                    color: "#C4D6FA"
                                                    font.pixelSize: 12
                                                    horizontalAlignment: Text.AlignHCenter
                                                    verticalAlignment: Text.AlignVCenter
                                                }
                                                ToolTip.visible: hovered
                                                ToolTip.text: "Configurer l'action de ce bouton ci-dessous"
                                            }

                                            // Supprimer le bouton à la volée
                                            Button {
                                                id: rowDelBtn
                                                visible: slotActive
                                                text: "🗑"
                                                onClicked: deckController.deleteButton(index)
                                                background: Rectangle {
                                                    implicitWidth: 26
                                                    implicitHeight: 26
                                                    radius: 5
                                                    color: rowDelBtn.hovered ? "#421325" : "#1E1222"
                                                    border.width: 1
                                                    border.color: "#FF2A55"
                                                }
                                                contentItem: Text {
                                                    text: "🗑"
                                                    color: "#FF6B8B"
                                                    font.pixelSize: 11
                                                    horizontalAlignment: Text.AlignHCenter
                                                    verticalAlignment: Text.AlignVCenter
                                                }
                                                ToolTip.visible: hovered
                                                ToolTip.text: "Supprimer ce bouton à la volée"
                                            }

                                            // Créer un bouton à la volée si emplacement libre
                                            Button {
                                                id: rowAddBtn
                                                visible: !slotActive
                                                text: "+ AJOUTER"
                                                font.pixelSize: 9
                                                font.bold: true
                                                onClicked: {
                                                    deckController.createButtonInSlot(index)
                                                    window.selectedButtonIndex = index
                                                    window.loadButtonIntoForm(index)
                                                }
                                                background: Rectangle {
                                                    implicitWidth: 74
                                                    implicitHeight: 24
                                                    radius: 5
                                                    color: rowAddBtn.hovered ? "#00F5D4" : "#112438"
                                                    border.width: 1
                                                    border.color: "#00F5D4"
                                                }
                                                contentItem: Text {
                                                    text: rowAddBtn.text
                                                    color: rowAddBtn.hovered ? "#070B12" : "#00F5D4"
                                                    font: rowAddBtn.font
                                                    horizontalAlignment: Text.AlignHCenter
                                                    verticalAlignment: Text.AlignVCenter
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // =====================================================
                    // SECTION 2 : ÉDITION DÉTAILLÉE DE L'EMPLACEMENT CHOISI
                    // =====================================================
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: "Bouton sélectionné pour configuration détaillée :"
                            color: "#D0DEFA"
                            font.bold: true
                            font.pixelSize: 13
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            visible: settingsDrawer.currentSlotIsEnabled
                            width: 14
                            height: 14
                            radius: 4
                            color: window.isValidHexColor(colorField.text) ? colorField.text : "#00F5D4"
                            border.width: 1
                            border.color: "#FFFFFF"
                        }

                        Text {
                            text: "#" + (window.selectedButtonIndex + 1 < 10 ? "0" : "") + (window.selectedButtonIndex + 1)
                            color: "#00F5D4"
                            font.bold: true
                            font.pixelSize: 13
                        }
                    }

                    ComboBox {
                        id: buttonSelector
                        Layout.fillWidth: true
                        model: 20
                        currentIndex: window.selectedButtonIndex
                        displayText: {
                            var b = deckController.buttons[currentIndex]
                            var num = (currentIndex + 1 < 10 ? "0" : "") + (currentIndex + 1)
                            if (!b || b.enabled === false) {
                                return "Emplacement #" + num + " — [LIBRE / VIDE]"
                            }
                            return "Emplacement #" + num + " — " + b.label
                        }
                        background: Rectangle {
                            implicitHeight: 40
                            radius: 7
                            color: buttonSelector.hovered ? "#15203A" : "#0E1526"
                            border.width: 1.5
                            border.color: "#00F5D4"
                        }
                        contentItem: Text {
                            leftPadding: 12
                            rightPadding: 28
                            text: buttonSelector.displayText
                            color: "#F0F5FF"
                            font.pixelSize: 13
                            font.bold: true
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                        popup: Popup {
                            y: buttonSelector.height + 2
                            width: buttonSelector.width
                            implicitHeight: Math.min(contentItem.implicitHeight + 8, 300)
                            padding: 4
                            background: Rectangle {
                                color: "#0D1426"
                                radius: 7
                                border.width: 1
                                border.color: "#00F5D4"
                            }
                            contentItem: ListView {
                                clip: true
                                implicitHeight: contentHeight
                                model: buttonSelector.popup.visible ? buttonSelector.delegateModel : null
                                currentIndex: buttonSelector.highlightedIndex
                                ScrollIndicator.vertical: ScrollIndicator { }
                            }
                        }
                        delegate: ItemDelegate {
                            width: buttonSelector.width - 8
                            highlighted: buttonSelector.highlightedIndex === index
                            background: Rectangle {
                                radius: 5
                                color: highlighted ? "#1C2C4E" : "transparent"
                            }
                            contentItem: RowLayout {
                                spacing: 8
                                Rectangle {
                                    width: 10
                                    height: 10
                                    radius: 3
                                    color: {
                                        var b = deckController.buttons[index]
                                        return (b && b.enabled !== false) ? b.color : "#2B3A59"
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: {
                                        var num = (index + 1 < 10 ? "0" : "") + (index + 1)
                                        var b = deckController.buttons[index]
                                        if (!b || b.enabled === false) return "#" + num + " — [Emplacement libre]"
                                        return "#" + num + " — " + b.label
                                    }
                                    color: {
                                        var b = deckController.buttons[index]
                                        return (b && b.enabled !== false) ? "#E8F0FF" : "#6F83A8"
                                    }
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        onActivated: function(idx) {
                            window.applyFormChanges(false)
                            window.selectedButtonIndex = idx
                            window.loadButtonIntoForm(idx)
                        }
                    }

                    // Encart si l'emplacement choisi est actuellement vide
                    Rectangle {
                        visible: !settingsDrawer.currentSlotIsEnabled
                        Layout.fillWidth: true
                        implicitHeight: emptyNoticeCol.implicitHeight + 24
                        radius: 8
                        color: "#0D1528"
                        border.width: 1
                        border.color: "#283D69"

                        ColumnLayout {
                            id: emptyNoticeCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                Layout.fillWidth: true
                                text: "Cet emplacement est actuellement libre sur la grille."
                                color: "#A8B8D0"
                                font.pixelSize: 12
                                horizontalAlignment: Text.AlignHCenter
                            }

                            Button {
                                id: activateSlotBtn
                                Layout.alignment: Qt.AlignHCenter
                                text: "+ CRÉER UN BOUTON SUR CET EMPLACEMENT"
                                font.pixelSize: 11
                                font.bold: true
                                onClicked: {
                                    deckController.createButtonInSlot(window.selectedButtonIndex)
                                    window.loadButtonIntoForm(window.selectedButtonIndex)
                                }
                                background: Rectangle {
                                    implicitWidth: 280
                                    implicitHeight: 36
                                    radius: 7
                                    color: activateSlotBtn.hovered ? "#26FFE3" : "#00F5D4"
                                }
                                contentItem: Text {
                                    text: activateSlotBtn.text
                                    color: "#070B12"
                                    font: activateSlotBtn.font
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }
                    }

                    // Formulaire d'édition du bouton (visible si l'emplacement est actif)
                    ColumnLayout {
                        visible: settingsDrawer.currentSlotIsEnabled
                        Layout.fillWidth: true
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Nom du bouton (affiché en 3D) :"
                                color: "#A8B8D0"
                                font.pixelSize: 12
                            }
                            Item { Layout.fillWidth: true }
                            Button {
                                id: deleteSlotBtn
                                text: "🗑 SUPPRIMER À LA VOLÉE"
                                font.pixelSize: 10
                                font.bold: true
                                onClicked: {
                                    deckController.deleteButton(window.selectedButtonIndex)
                                }
                                background: Rectangle {
                                    implicitWidth: 168
                                    implicitHeight: 28
                                    radius: 6
                                    color: deleteSlotBtn.hovered ? "#3B1323" : "#1D1222"
                                    border.width: 1
                                    border.color: "#FF2A55"
                                }
                                contentItem: Text {
                                    text: deleteSlotBtn.text
                                    color: "#FF6B8B"
                                    font: deleteSlotBtn.font
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            CyberTextField {
                                id: labelField
                                Layout.fillWidth: true
                                placeholderText: "Ex: RÉSUMÉ IA, BLOC-NOTES, GITHUB..."
                                onAccepted: deckController.renameButton(window.selectedButtonIndex, labelField.text)
                            }

                            Button {
                                id: instantRenameBtn
                                text: "✓ RENOMMER"
                                font.pixelSize: 10
                                font.bold: true
                                onClicked: deckController.renameButton(window.selectedButtonIndex, labelField.text)
                                background: Rectangle {
                                    implicitWidth: 104
                                    implicitHeight: 38
                                    radius: 7
                                    color: instantRenameBtn.hovered ? "#19334D" : "#102036"
                                    border.width: 1
                                    border.color: "#00F5D4"
                                }
                                contentItem: Text {
                                    text: instantRenameBtn.text
                                    color: "#00F5D4"
                                    font: instantRenameBtn.font
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }

                        Text { text: "Couleur néon 3D (Hexadécimal ou palette rapide) :"; color: "#A8B8D0"; font.pixelSize: 12 }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            CyberTextField {
                                id: colorField
                                Layout.preferredWidth: 120
                                placeholderText: "#00F5D4"
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: window.cyberPalette
                                    Rectangle {
                                        width: 26
                                        height: 26
                                        radius: 6
                                        color: modelData
                                        border.width: colorField.text.toUpperCase() === modelData ? 2.5 : 1
                                        border.color: colorField.text.toUpperCase() === modelData ? "#FFFFFF" : "#33FFFFFF"
                                        scale: swatchMouse.containsMouse ? 1.1 : 1.0
                                        Behavior on scale { NumberAnimation { duration: 90 } }

                                        MouseArea {
                                            id: swatchMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: colorField.text = modelData
                                        }
                                    }
                                }
                            }
                        }

                        Text { text: "Type d'action :"; color: "#A8B8D0"; font.pixelSize: 12 }
                        ComboBox {
                            id: actionTypeCombo
                            Layout.fillWidth: true
                            model: [
                                "IA Locale (Ollama / serveur local)",
                                "IA Cloud (API compatible OpenAI)",
                                "Commande / Application Windows",
                                "Ouvrir une URL dans le navigateur"
                            ]
                            background: Rectangle {
                                implicitHeight: 38
                                radius: 7
                                color: actionTypeCombo.hovered ? "#15203A" : "#0E1526"
                                border.width: 1
                                border.color: "#2C3F68"
                            }
                            contentItem: Text {
                                leftPadding: 12
                                rightPadding: 28
                                text: actionTypeCombo.displayText
                                color: "#F0F5FF"
                                font.pixelSize: 13
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                            popup: Popup {
                                y: actionTypeCombo.height + 2
                                width: actionTypeCombo.width
                                padding: 4
                                background: Rectangle {
                                    color: "#0D1426"
                                    radius: 7
                                    border.width: 1
                                    border.color: "#00F5D4"
                                }
                                contentItem: ListView {
                                    clip: true
                                    implicitHeight: contentHeight
                                    model: actionTypeCombo.popup.visible ? actionTypeCombo.delegateModel : null
                                    currentIndex: actionTypeCombo.highlightedIndex
                                }
                            }
                            delegate: ItemDelegate {
                                width: actionTypeCombo.width - 8
                                highlighted: actionTypeCombo.highlightedIndex === index
                                background: Rectangle {
                                    radius: 5
                                    color: highlighted ? "#1C2C4E" : "transparent"
                                }
                                contentItem: Text {
                                    text: modelData
                                    color: "#E8F0FF"
                                    font.pixelSize: 12
                                }
                            }
                        }

                        Text {
                            text: actionTypeCombo.currentIndex === 2
                                  ? "Commande ou application Windows à exécuter :"
                                  : "Adresse URL à ouvrir :"
                            color: "#A8B8D0"
                            font.pixelSize: 12
                            visible: actionTypeCombo.currentIndex >= 2
                        }
                        CyberTextField {
                            id: targetField
                            Layout.fillWidth: true
                            visible: actionTypeCombo.currentIndex >= 2
                            placeholderText: actionTypeCombo.currentIndex === 2
                                             ? "Ex: notepad.exe, calc.exe, explorer C:\\Projets"
                                             : "Ex: https://github.com"
                        }

                        Text {
                            text: "Instruction / Prompt envoyé à l'IA :"
                            color: "#A8B8D0"
                            font.pixelSize: 12
                            visible: actionTypeCombo.currentIndex < 2
                        }
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 92
                            visible: actionTypeCombo.currentIndex < 2
                            clip: true

                            TextArea {
                                id: promptArea
                                color: "#F0F5FF"
                                placeholderTextColor: "#5D6F91"
                                selectionColor: "#00F5D4"
                                selectedTextColor: "#090C14"
                                font.pixelSize: 13
                                padding: 10
                                wrapMode: Text.WordWrap
                                placeholderText: "Écris ici l'instruction envoyée à l'intelligence artificielle..."
                                background: Rectangle {
                                    radius: 7
                                    color: promptArea.activeFocus ? "#131D35" : "#0E1526"
                                    border.width: promptArea.activeFocus ? 1.5 : 1
                                    border.color: promptArea.activeFocus ? "#00F5D4" : "#263659"
                                }
                            }
                        }

                        CheckBox {
                            id: copyCheck
                            visible: actionTypeCombo.currentIndex < 2
                            checked: true
                            text: "Copier automatiquement la réponse IA dans le presse-papiers"
                            indicator: Rectangle {
                                implicitWidth: 18
                                implicitHeight: 18
                                x: copyCheck.leftPadding
                                y: parent.height / 2 - height / 2
                                radius: 4
                                color: copyCheck.checked ? "#00F5D4" : "#0E1526"
                                border.width: 1.5
                                border.color: "#00F5D4"
                                Text {
                                    anchors.centerIn: parent
                                    visible: copyCheck.checked
                                    text: "✓"
                                    color: "#090C14"
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                            }
                            contentItem: Text {
                                text: copyCheck.text
                                color: "#D0DEFA"
                                font.pixelSize: 12
                                leftPadding: copyCheck.indicator.width + copyCheck.spacing + 6
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.bottomMargin: 4
                        height: 1
                        color: "#223052"
                    }

                    // =====================================================
                    // SECTION 3 : PARAMÈTRES GLOBAUX IA
                    // =====================================================
                    Text {
                        text: "PARAMÈTRES GLOBAUX IA"
                        color: "#FF2A85"
                        font.pixelSize: 15
                        font.bold: true
                        font.letterSpacing: 0.8
                    }

                    Text { text: "URL serveur IA locale (ex. Ollama) :"; color: "#A8B8D0"; font.pixelSize: 12 }
                    CyberTextField {
                        id: localUrlField
                        Layout.fillWidth: true
                        placeholderText: "http://localhost:11434/api/generate"
                    }

                    Text { text: "Modèle IA locale :"; color: "#A8B8D0"; font.pixelSize: 12 }
                    CyberTextField {
                        id: localModelField
                        Layout.fillWidth: true
                        placeholderText: "llama3"
                    }

                    Text { text: "URL API IA Cloud (compatible OpenAI) :"; color: "#A8B8D0"; font.pixelSize: 12 }
                    CyberTextField {
                        id: cloudUrlField
                        Layout.fillWidth: true
                        placeholderText: "https://api.openai.com/v1/chat/completions"
                    }

                    Text { text: "Modèle IA Cloud :"; color: "#A8B8D0"; font.pixelSize: 12 }
                    CyberTextField {
                        id: cloudModelField
                        Layout.fillWidth: true
                        placeholderText: "gpt-4o-mini"
                    }

                    Text { text: "Clé API Cloud :"; color: "#A8B8D0"; font.pixelSize: 12 }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        CyberTextField {
                            id: cloudKeyField
                            Layout.fillWidth: true
                            echoMode: window.showApiKey ? TextInput.Normal : TextInput.Password
                            placeholderText: "sk-..."
                        }

                        Button {
                            id: toggleKeyBtn
                            text: window.showApiKey ? "MASQUER" : "AFFICHER"
                            font.pixelSize: 10
                            font.bold: true
                            onClicked: window.showApiKey = !window.showApiKey
                            background: Rectangle {
                                implicitWidth: 78
                                implicitHeight: 38
                                radius: 7
                                color: toggleKeyBtn.hovered ? "#1A2744" : "#0E1526"
                                border.width: 1
                                border.color: "#2C3F68"
                            }
                            contentItem: Text {
                                text: toggleKeyBtn.text
                                color: "#A8B8D0"
                                font: toggleKeyBtn.font
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        text: "Fichier de sauvegarde : " + deckController.configFilePath
                        color: "#5D7096"
                        font.pixelSize: 10
                        wrapMode: Text.WrapAnywhere
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "#1E2D4D" }

            // Barre d'actions fixe en bas du tiroir
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Button {
                    id: resetBtn
                    text: "RÉINITIALISER"
                    font.pixelSize: 11
                    font.bold: true
                    onClicked: {
                        deckController.resetDefaultSettings()
                        window.selectedButtonIndex = 0
                        window.loadPageIntoForm()
                        window.loadButtonIntoForm(0)
                        window.loadAiIntoForm()
                    }
                    background: Rectangle {
                        implicitWidth: 118
                        implicitHeight: 42
                        radius: 8
                        color: resetBtn.hovered ? "#2B1422" : "#141A2C"
                        border.width: 1
                        border.color: resetBtn.hovered ? "#FF2A55" : "#2D3D63"
                    }
                    contentItem: Text {
                        text: resetBtn.text
                        color: resetBtn.hovered ? "#FF6B8B" : "#9AAECF"
                        font: resetBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Item { Layout.fillWidth: true }

                Button {
                    id: cancelBtn
                    text: "FERMER"
                    font.pixelSize: 12
                    font.bold: true
                    onClicked: settingsDrawer.close()
                    background: Rectangle {
                        implicitWidth: 96
                        implicitHeight: 42
                        radius: 8
                        color: cancelBtn.hovered ? "#1B2640" : "#121A2D"
                        border.width: 1
                        border.color: "#2D3D63"
                    }
                    contentItem: Text {
                        text: cancelBtn.text
                        color: "#C8D6F0"
                        font: cancelBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    id: saveBtn
                    text: "💾 SAUVEGARDER"
                    font.pixelSize: 12
                    font.bold: true
                    onClicked: {
                        window.applyFormChanges(false)
                        deckController.saveAllSettings()
                        settingsDrawer.close()
                    }
                    background: Rectangle {
                        implicitWidth: 165
                        implicitHeight: 42
                        radius: 8
                        color: saveBtn.down ? "#00C4AA" : (saveBtn.hovered ? "#26FFE3" : "#00F5D4")
                    }
                    contentItem: Text {
                        text: saveBtn.text
                        color: "#070B12"
                        font: saveBtn.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
