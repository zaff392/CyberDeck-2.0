import copy
import os
import sys
from pathlib import Path
from typing import Any, Dict, List, Tuple

from PySide6.QtCore import QObject, QThreadPool, QTimer, QUrl, Property, Signal, Slot
from PySide6.QtGui import QClipboard, QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuickControls2 import QQuickStyle

from action_runner import ActionWorker
from config_manager import (
    DEFAULT_COLORS,
    ConfigManager,
    build_default_config,
    build_empty_page,
    make_active_slot,
    make_empty_slot,
    sanitize_hex_color,
)


def resource_path(relative_path: str) -> Path:
    base = getattr(sys, "_MEIPASS", Path(__file__).resolve().parent)
    return Path(base) / relative_path


class DeckController(QObject):
    pagesChanged = Signal()
    currentPageChanged = Signal()
    buttonsChanged = Signal()
    aiConfigChanged = Signal()
    statusChanged = Signal(str, bool)
    buttonStateChanged = Signal(int, int, str)  # page_index, button_id, state: idle|running|success|error

    def __init__(self, app: QGuiApplication) -> None:
        super().__init__()
        self._app = app
        self._config_manager = ConfigManager()
        self._thread_pool = QThreadPool.globalInstance()
        self._active_workers: Dict[Tuple[int, int], ActionWorker] = {}
        self._reset_timers: Dict[Tuple[int, int], QTimer] = {}
        self._status_message = (
            "Prêt — Clic gauche : exécuter (ou créer sur '+') • Clic droit : renommer / éditer / supprimer."
        )
        self._status_ok = True

    @Property("QVariantList", notify=pagesChanged)
    def pageNames(self) -> List[str]:
        return [str(p.get("name", f"PAGE {i + 1}")) for i, p in enumerate(self._config_manager.data["pages"])]

    @Property(int, notify=pagesChanged)
    def pageCount(self) -> int:
        return len(self._config_manager.data["pages"])

    @Property(int, notify=currentPageChanged)
    def currentPageIndex(self) -> int:
        idx = int(self._config_manager.data.get("current_page", 0))
        pages = self._config_manager.data["pages"]
        return max(0, min(idx, len(pages) - 1))

    @Property(str, notify=currentPageChanged)
    def currentPageName(self) -> str:
        pages = self._config_manager.data["pages"]
        return str(pages[self.currentPageIndex].get("name", "PRINCIPAL"))

    @Property("QVariantList", notify=buttonsChanged)
    def buttons(self) -> List[Dict[str, Any]]:
        pages = self._config_manager.data["pages"]
        return pages[self.currentPageIndex]["buttons"]

    @Property("QVariantMap", notify=aiConfigChanged)
    def aiConfig(self) -> Dict[str, Any]:
        return self._config_manager.data["ai"]

    @Property(str, notify=statusChanged)
    def statusMessage(self) -> str:
        return self._status_message

    @Property(bool, notify=statusChanged)
    def statusOk(self) -> bool:
        return self._status_ok

    @Property(str, constant=True)
    def configFilePath(self) -> str:
        return str(self._config_manager.path)

    def _set_status(self, message: str, ok: bool = True) -> None:
        self._status_message = message
        self._status_ok = ok
        self.statusChanged.emit(message, ok)

    def _cancel_reset_timer(self, key: Tuple[int, int]) -> None:
        timer = self._reset_timers.pop(key, None)
        if timer is not None:
            timer.stop()
            timer.deleteLater()

    def _schedule_idle_reset(self, page_idx: int, button_id: int, delay_ms: int = 3500) -> None:
        key = (page_idx, button_id)
        self._cancel_reset_timer(key)
        timer = QTimer(self)
        timer.setSingleShot(True)
        timer.timeout.connect(lambda p=page_idx, b=button_id: self._reset_button_to_idle(p, b))
        self._reset_timers[key] = timer
        timer.start(delay_ms)

    def _reset_button_to_idle(self, page_idx: int, button_id: int) -> None:
        key = (page_idx, button_id)
        self._reset_timers.pop(key, None)
        if key not in self._active_workers:
            self.buttonStateChanged.emit(page_idx, button_id, "idle")

    # --- Gestion des Pages (façon Stream Deck) ---

    @Slot(int)
    def selectPage(self, page_index: int) -> None:
        pages = self._config_manager.data["pages"]
        if not (0 <= page_index < len(pages)):
            return
        if page_index == self.currentPageIndex:
            return
        self._config_manager.data["current_page"] = page_index
        self._config_manager.save()
        self.currentPageChanged.emit()
        self.buttonsChanged.emit()
        self._set_status(f"Page active : {pages[page_index]['name']} ({page_index + 1}/{len(pages)}).", True)

    @Slot(str, result=int)
    def addPage(self, name: str = "") -> int:
        pages = self._config_manager.data["pages"]
        clean_name = name.strip().upper() or f"PAGE {len(pages) + 1}"
        pages.append(build_empty_page(clean_name))
        new_idx = len(pages) - 1
        self._config_manager.data["current_page"] = new_idx
        self._config_manager.save()
        self.pagesChanged.emit()
        self.currentPageChanged.emit()
        self.buttonsChanged.emit()
        self._set_status(
            f"Nouvelle page « {clean_name} » créée (20 emplacements libres prêts à programmer).",
            True,
        )
        return new_idx

    @Slot(int, str)
    def renamePage(self, page_index: int, new_name: str) -> None:
        pages = self._config_manager.data["pages"]
        if not (0 <= page_index < len(pages)):
            return
        clean = new_name.strip().upper()
        if not clean:
            return
        pages[page_index]["name"] = clean
        self._config_manager.save()
        self.pagesChanged.emit()
        self.currentPageChanged.emit()
        self._set_status(f"Page renommée en « {clean} ».", True)

    @Slot(int, result=bool)
    def deletePage(self, page_index: int) -> bool:
        pages = self._config_manager.data["pages"]
        if len(pages) <= 1:
            self._set_status("Impossible de supprimer la dernière page du CyberDeck.", False)
            return False
        if not (0 <= page_index < len(pages)):
            return False
        if any(p == page_index for (p, _) in self._active_workers):
            self._set_status("Une action est encore en cours sur cette page. Patientez avant de la supprimer.", False)
            return False

        removed_name = pages[page_index].get("name", f"PAGE {page_index + 1}")
        pages.pop(page_index)
        new_curr = min(self.currentPageIndex, len(pages) - 1)
        self._config_manager.data["current_page"] = new_curr
        self._config_manager.save()

        self.pagesChanged.emit()
        self.currentPageChanged.emit()
        self.buttonsChanged.emit()
        self._set_status(f"Page « {removed_name} » supprimée.", True)
        return True

    # --- Gestion à la volée des Boutons (Créer / Renommer / Supprimer / Exécuter) ---

    @Slot(int)
    def createButtonInSlot(self, button_id: int) -> None:
        buttons = self.buttons
        if not (0 <= button_id < len(buttons)):
            return
        if not buttons[button_id].get("enabled", True):
            buttons[button_id] = make_active_slot(
                button_id,
                label=f"BOUTON {button_id + 1:02d}",
                color=DEFAULT_COLORS[button_id % len(DEFAULT_COLORS)],
                action_type="url",
                target="https://www.google.fr",
            )
            self._config_manager.save()
            self.buttonsChanged.emit()
            self._set_status(
                f"Bouton #{button_id + 1:02d} ajouté à la volée.",
                True,
            )

    @Slot(int, str)
    def renameButton(self, button_id: int, new_label: str) -> None:
        buttons = self.buttons
        if not (0 <= button_id < len(buttons)):
            return
        clean = new_label.strip() or f"BOUTON {button_id + 1:02d}"
        buttons[button_id]["enabled"] = True
        buttons[button_id]["label"] = clean
        self._config_manager.save()
        self.buttonsChanged.emit()
        self._set_status(f"Bouton #{button_id + 1:02d} renommé en « {clean} ».", True)

    @Slot(int)
    def deleteButton(self, button_id: int) -> None:
        buttons = self.buttons
        if not (0 <= button_id < len(buttons)):
            return
        key = (self.currentPageIndex, button_id)
        if key in self._active_workers:
            self._set_status(
                f"Impossible de supprimer le bouton #{button_id + 1:02d} pendant son exécution.",
                False,
            )
            return
        old_label = buttons[button_id].get("label", f"#{button_id + 1:02d}")
        buttons[button_id] = make_empty_slot(button_id)
        self._cancel_reset_timer(key)
        self.buttonStateChanged.emit(self.currentPageIndex, button_id, "idle")
        self._config_manager.save()
        self.buttonsChanged.emit()
        self._set_status(
            f"Bouton « {old_label} » supprimé à la volée — emplacement #{button_id + 1:02d} libre (+).",
            True,
        )

    @Slot(int)
    def triggerButton(self, button_id: int) -> None:
        page_idx = self.currentPageIndex
        buttons = self.buttons
        if not (0 <= button_id < len(buttons)):
            return
        if not buttons[button_id].get("enabled", True):
            return

        key = (page_idx, button_id)
        if key in self._active_workers:
            self._set_status(
                f"Le bouton #{button_id + 1:02d} est déjà en cours d'exécution...",
                True,
            )
            return

        self._cancel_reset_timer(key)
        btn_cfg = copy.deepcopy(buttons[button_id])
        ai_cfg = copy.deepcopy(self._config_manager.data["ai"])

        self.buttonStateChanged.emit(page_idx, button_id, "running")
        self._set_status(f"Exécution [#{button_id + 1:02d} {btn_cfg.get('label', '')}] en cours...", True)

        worker = ActionWorker(page_idx, btn_cfg, ai_cfg)
        worker.signals.finished.connect(self._on_action_finished)
        self._active_workers[key] = worker
        self._thread_pool.start(worker)

    @Slot(int, int, bool, str)
    def _on_action_finished(self, page_idx: int, button_id: int, success: bool, message: str) -> None:
        key = (page_idx, button_id)
        self._active_workers.pop(key, None)
        pages = self._config_manager.data["pages"]
        copied_suffix = ""

        if 0 <= page_idx < len(pages):
            buttons = pages[page_idx]["buttons"]
            if 0 <= button_id < len(buttons):
                action_type = buttons[button_id].get("action_type", "url")
                should_copy = buttons[button_id].get("copy_output", True)
                if success and should_copy and action_type in ("ia_locale", "ia_cloud"):
                    clipboard: QClipboard = self._app.clipboard()
                    clipboard.setText(message)
                    copied_suffix = "\n\n[✓ Réponse copiée dans le presse-papiers]"

        state = "success" if success else "error"
        self.buttonStateChanged.emit(page_idx, button_id, state)
        self._set_status(f"{message}{copied_suffix}", success)
        self._schedule_idle_reset(page_idx, button_id, 4000 if success else 5500)

    @Slot(int, str, str, str, str, str, bool)
    def updateButton(
        self,
        button_id: int,
        label: str,
        color: str,
        action_type: str,
        target: str,
        prompt: str,
        copy_output: bool,
    ) -> None:
        buttons = self.buttons
        if not (0 <= button_id < len(buttons)):
            return

        fallback_color = buttons[button_id].get("color", "#00F5D4")
        buttons[button_id].update({
            "enabled": True,
            "label": label.strip() or f"BOUTON {button_id + 1:02d}",
            "color": sanitize_hex_color(color, fallback_color),
            "action_type": action_type,
            "target": target.strip(),
            "prompt": prompt.strip(),
            "copy_output": bool(copy_output),
        })
        self.buttonsChanged.emit()

    @Slot(str, str, str, str, str)
    def updateAiConfig(
        self,
        local_url: str,
        local_model: str,
        cloud_url: str,
        cloud_model: str,
        cloud_api_key: str,
    ) -> None:
        self._config_manager.data["ai"].update({
            "local_url": local_url.strip() or "http://localhost:11434/api/generate",
            "local_model": local_model.strip() or "llama3",
            "cloud_url": cloud_url.strip() or "https://api.openai.com/v1/chat/completions",
            "cloud_model": cloud_model.strip() or "gpt-4o-mini",
            "cloud_api_key": cloud_api_key.strip(),
        })
        self.aiConfigChanged.emit()

    @Slot()
    def saveAllSettings(self) -> None:
        ok = self._config_manager.save()
        if ok:
            self._set_status(f"Paramètres sauvegardés avec succès ({self._config_manager.path}).", True)
        else:
            self._set_status("Échec de la sauvegarde des paramètres.", False)

    @Slot()
    def resetDefaultSettings(self) -> None:
        self._config_manager.data = build_default_config()
        ok = self._config_manager.save()
        self.pagesChanged.emit()
        self.currentPageChanged.emit()
        self.buttonsChanged.emit()
        self.aiConfigChanged.emit()
        if ok:
            self._set_status("Configuration par défaut restaurée et sauvegardée.", True)
        else:
            self._set_status("Configuration restaurée en mémoire (erreur d'écriture disque).", False)

    @Slot()
    def copyTerminalOutput(self) -> None:
        clipboard: QClipboard = self._app.clipboard()
        clipboard.setText(self._status_message)
        self._set_status("Contenu du terminal copié dans le presse-papiers.", True)


def main() -> int:
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
    QQuickStyle.setStyle("Basic")

    app = QGuiApplication(sys.argv)
    app.setApplicationName("CyberDeck 20")
    app.setOrganizationName("CyberDeckLocal")

    controller = DeckController(app)
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("deckController", controller)

    qml_file = resource_path("ui/Main.qml")
    engine.load(QUrl.fromLocalFile(str(qml_file)))

    if not engine.rootObjects():
        return -1
    exit_code = app.exec()
    del engine
    return exit_code


if __name__ == "__main__":
    sys.exit(main())
