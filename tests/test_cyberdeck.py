import json
import tempfile
import unittest
from pathlib import Path

from config_manager import ConfigManager, build_default_config, sanitize_hex_color


class TestCyberDeckConfig(unittest.TestCase):
    def test_default_config_has_pages_and_20_slots_each(self) -> None:
        cfg = build_default_config()
        self.assertGreaterEqual(len(cfg["pages"]), 2)
        self.assertEqual(len(cfg["pages"][0]["buttons"]), 20)
        self.assertEqual(len(cfg["pages"][1]["buttons"]), 20)
        self.assertTrue(cfg["pages"][0]["buttons"][0]["enabled"])
        # Les emplacements 19 et 20 de la page 1 sont libres par défaut
        self.assertFalse(cfg["pages"][0]["buttons"][18]["enabled"])
        self.assertFalse(cfg["pages"][0]["buttons"][19]["enabled"])

    def test_sanitize_hex_color(self) -> None:
        self.assertEqual(sanitize_hex_color("#00f5d4"), "#00F5D4")
        self.assertEqual(sanitize_hex_color("invalide", "#FF2A85"), "#FF2A85")

    def test_save_and_reload_multi_page_persistence(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            cfg_path = Path(tmp) / "config.json"
            mgr = ConfigManager(custom_path=cfg_path)
            mgr.data["pages"][0]["buttons"][5]["label"] = "MON SCRIPT"
            mgr.data["pages"][0]["buttons"][5]["color"] = "#ff2a85"
            mgr.data["pages"][0]["buttons"][5]["enabled"] = False
            mgr.data["ai"]["local_model"] = "mistral"
            self.assertTrue(mgr.save())

            reloaded = ConfigManager(custom_path=cfg_path)
            self.assertEqual(reloaded.data["pages"][0]["buttons"][5]["label"], "MON SCRIPT")
            self.assertEqual(reloaded.data["pages"][0]["buttons"][5]["color"], "#FF2A85")
            self.assertFalse(reloaded.data["pages"][0]["buttons"][5]["enabled"])
            self.assertEqual(reloaded.data["ai"]["local_model"], "mistral")

    def test_legacy_v1_buttons_migration(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            cfg_path = Path(tmp) / "config.json"
            legacy_v1 = {
                "ai": {"local_model": "phi3"},
                "buttons": [{"id": 0, "label": "ANCIEN BOUTON", "color": "#00F5D4", "action_type": "url", "target": "https://example.com"}],
            }
            cfg_path.write_text(json.dumps(legacy_v1), encoding="utf-8")
            mgr = ConfigManager(custom_path=cfg_path)
            self.assertEqual(len(mgr.data["pages"]), 1)
            self.assertEqual(mgr.data["pages"][0]["buttons"][0]["label"], "ANCIEN BOUTON")
            self.assertTrue(mgr.data["pages"][0]["buttons"][0]["enabled"])

    def test_corrupted_json_falls_back_to_default(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            cfg_path = Path(tmp) / "config.json"
            cfg_path.write_text("{json_corrompu", encoding="utf-8")
            mgr = ConfigManager(custom_path=cfg_path)
            self.assertGreaterEqual(len(mgr.data["pages"]), 1)
            self.assertEqual(len(mgr.data["pages"][0]["buttons"]), 20)


if __name__ == "__main__":
    unittest.main()
