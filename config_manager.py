import copy
import json
import os
import re
from pathlib import Path
from typing import Any, Dict, List


DEFAULT_COLORS = [
    "#00F5D4", "#FF2A85", "#7B2CBF", "#00BBF9", "#FEE440",
    "#00F5D4", "#FF5400", "#9B5DE5", "#00BBF9", "#38B000",
    "#F15BB5", "#00F5D4", "#FF9E00", "#4361EE", "#EF233C",
    "#06D6A0", "#B5179E", "#3A86FF", "#FFBE0B", "#8338EC",
]

HEX_COLOR_RE = re.compile(r"^#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$")
VALID_ACTION_TYPES = {"ia_locale", "ia_cloud", "commande", "url"}
SLOTS_PER_PAGE = 20


def sanitize_hex_color(value: str, fallback: str = "#00F5D4") -> str:
    candidate = str(value or "").strip()
    if HEX_COLOR_RE.match(candidate):
        return candidate.upper()
    return fallback


def get_config_path() -> Path:
    appdata = os.getenv("APPDATA")
    base_dir = Path(appdata) / "CyberDeck20" if appdata else Path.home() / ".cyberdeck20"
    base_dir.mkdir(parents=True, exist_ok=True)
    return base_dir / "config.json"


def make_empty_slot(slot_id: int) -> Dict[str, Any]:
    return {
        "id": slot_id,
        "enabled": False,
        "label": f"BOUTON {slot_id + 1:02d}",
        "color": DEFAULT_COLORS[slot_id % len(DEFAULT_COLORS)],
        "action_type": "url",
        "target": "https://www.google.fr",
        "prompt": "",
        "copy_output": True,
    }


def make_active_slot(
    slot_id: int,
    label: str | None = None,
    color: str | None = None,
    action_type: str = "url",
    target: str = "https://www.google.fr",
    prompt: str = "",
    copy_output: bool = True,
) -> Dict[str, Any]:
    fallback_color = DEFAULT_COLORS[slot_id % len(DEFAULT_COLORS)]
    return {
        "id": slot_id,
        "enabled": True,
        "label": (label or "").strip() or f"BOUTON {slot_id + 1:02d}",
        "color": sanitize_hex_color(color or fallback_color, fallback_color),
        "action_type": action_type if action_type in VALID_ACTION_TYPES else "url",
        "target": target.strip(),
        "prompt": prompt.strip(),
        "copy_output": bool(copy_output),
    }


def build_empty_page(name: str = "NOUVELLE PAGE") -> Dict[str, Any]:
    return {
        "name": name.strip() or "NOUVELLE PAGE",
        "buttons": [make_empty_slot(i) for i in range(SLOTS_PER_PAGE)],
    }


def build_default_page(name: str = "PRINCIPAL") -> Dict[str, Any]:
    buttons: List[Dict[str, Any]] = [
        make_active_slot(i) for i in range(SLOTS_PER_PAGE)
    ]

    # Exemples préconfigurés sur les premiers emplacements
    buttons[0].update({
        "label": "IA LOCALE",
        "action_type": "ia_locale",
        "prompt": "Donne-moi une idée de productivité en 2 phrases en français.",
    })
    buttons[1].update({
        "label": "IA CLOUD",
        "action_type": "ia_cloud",
        "prompt": "Résume les bonnes pratiques de sécurité Windows en 3 points.",
    })
    buttons[2].update({
        "label": "BLOC-NOTES",
        "action_type": "commande",
        "target": "notepad.exe",
    })
    buttons[3].update({
        "label": "CALCULETTE",
        "action_type": "commande",
        "target": "calc.exe",
    })
    buttons[4].update({
        "label": "GITHUB",
        "action_type": "url",
        "target": "https://github.com",
    })

    # Laisser quelques emplacements libres en fin de grille pour illustrer l'ajout (+)
    for empty_idx in (18, 19):
        buttons[empty_idx]["enabled"] = False

    return {
        "name": name,
        "buttons": buttons,
    }


def build_default_config() -> Dict[str, Any]:
    ai_page = build_empty_page("IA & PROMPTS")
    ai_page["buttons"][0] = make_active_slot(
        0,
        label="RÉSUMÉ TEXTE",
        color="#00F5D4",
        action_type="ia_locale",
        prompt="Résume de façon claire et structurée les points clés suivants :",
    )
    ai_page["buttons"][1] = make_active_slot(
        1,
        label="EMAIL PRO",
        color="#FF2A85",
        action_type="ia_cloud",
        prompt="Rédige un email professionnel courtois et concis en français pour :",
    )
    ai_page["buttons"][2] = make_active_slot(
        2,
        label="IDÉES CODE",
        color="#7B2CBF",
        action_type="ia_locale",
        prompt="Donne 3 astuces Python modernes pour écrire du code plus propre.",
    )

    return {
        "version": 2,
        "current_page": 0,
        "ai": {
            "local_url": "http://localhost:11434/api/generate",
            "local_model": "llama3",
            "cloud_url": "https://api.openai.com/v1/chat/completions",
            "cloud_model": "gpt-4o-mini",
            "cloud_api_key": "",
        },
        "pages": [
            build_default_page("PRINCIPAL"),
            ai_page,
        ],
    }


def _sanitize_buttons_list(raw_buttons: Any) -> List[Dict[str, Any]]:
    sanitized = [make_empty_slot(i) for i in range(SLOTS_PER_PAGE)]
    if not isinstance(raw_buttons, list):
        return sanitized

    for idx in range(min(SLOTS_PER_PAGE, len(raw_buttons))):
        raw_btn = raw_buttons[idx]
        if isinstance(raw_btn, dict):
            fallback_color = DEFAULT_COLORS[idx % len(DEFAULT_COLORS)]
            action_type = str(raw_btn.get("action_type", "url"))
            if action_type not in VALID_ACTION_TYPES:
                action_type = "url"
            sanitized[idx] = {
                "id": idx,
                "enabled": bool(raw_btn.get("enabled", True)),
                "label": str(raw_btn.get("label", "")).strip() or f"BOUTON {idx + 1:02d}",
                "color": sanitize_hex_color(raw_btn.get("color", ""), fallback_color),
                "action_type": action_type,
                "target": str(raw_btn.get("target", "")),
                "prompt": str(raw_btn.get("prompt", "")),
                "copy_output": bool(raw_btn.get("copy_output", True)),
            }
    return sanitized


class ConfigManager:
    def __init__(self, custom_path: Path | None = None) -> None:
        self.path = custom_path if custom_path is not None else get_config_path()
        self.data = self.load()

    def load(self) -> Dict[str, Any]:
        default_cfg = build_default_config()
        if not self.path.exists():
            self.save(default_cfg)
            return default_cfg

        try:
            with open(self.path, "r", encoding="utf-8") as f:
                loaded = json.load(f)
            if not isinstance(loaded, dict):
                return default_cfg

            merged = copy.deepcopy(default_cfg)

            if isinstance(loaded.get("ai"), dict):
                for key in merged["ai"]:
                    if key in loaded["ai"] and isinstance(loaded["ai"][key], str):
                        merged["ai"][key] = loaded["ai"][key]

            # Migration transparente v1 (clé "buttons" à la racine) -> v2 ("pages")
            if isinstance(loaded.get("pages"), list) and len(loaded["pages"]) > 0:
                pages: List[Dict[str, Any]] = []
                for p_idx, raw_page in enumerate(loaded["pages"]):
                    if isinstance(raw_page, dict):
                        p_name = str(raw_page.get("name", "")).strip() or f"PAGE {p_idx + 1}"
                        pages.append({
                            "name": p_name,
                            "buttons": _sanitize_buttons_list(raw_page.get("buttons")),
                        })
                if pages:
                    merged["pages"] = pages
            elif isinstance(loaded.get("buttons"), list):
                merged["pages"] = [{
                    "name": "PRINCIPAL",
                    "buttons": _sanitize_buttons_list(loaded["buttons"]),
                }]

            raw_curr = loaded.get("current_page", 0)
            curr_idx = int(raw_curr) if isinstance(raw_curr, int) else 0
            merged["current_page"] = max(0, min(curr_idx, len(merged["pages"]) - 1))
            return merged
        except Exception:
            return default_cfg

    def save(self, data: Dict[str, Any] | None = None) -> bool:
        if data is not None:
            self.data = data
        try:
            self.path.parent.mkdir(parents=True, exist_ok=True)
            with open(self.path, "w", encoding="utf-8") as f:
                json.dump(self.data, f, indent=2, ensure_ascii=False)
            return True
        except Exception:
            return False
