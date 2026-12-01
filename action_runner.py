import subprocess
import webbrowser
from typing import Any, Dict

import requests
from PySide6.QtCore import QObject, QRunnable, Signal, Slot


class WorkerSignals(QObject):
    finished = Signal(int, int, bool, str)  # page_index, button_id, success, message


class ActionWorker(QRunnable):
    def __init__(self, page_index: int, button_cfg: Dict[str, Any], ai_cfg: Dict[str, Any]) -> None:
        super().__init__()
        self.page_index = page_index
        self.button_cfg = button_cfg
        self.ai_cfg = ai_cfg
        self.signals = WorkerSignals()

    @Slot()
    def run(self) -> None:
        p_idx = int(self.page_index)
        btn_id = int(self.button_cfg.get("id", 0))
        action_type = self.button_cfg.get("action_type", "url")
        target = str(self.button_cfg.get("target", "")).strip()
        prompt = str(self.button_cfg.get("prompt", "")).strip()

        try:
            if action_type == "url":
                if not target:
                    raise ValueError("Aucune URL configurée sur ce bouton.")
                if not target.startswith(("http://", "https://", "mailto:", "file://")):
                    target = f"https://{target}"
                opened = webbrowser.open(target)
                if not opened:
                    raise RuntimeError(f"Impossible d'ouvrir le navigateur pour : {target}")
                self.signals.finished.emit(p_idx, btn_id, True, f"URL ouverte : {target}")

            elif action_type == "commande":
                if not target:
                    raise ValueError("Aucune commande ou application configurée.")
                subprocess.Popen(target, shell=True)
                self.signals.finished.emit(p_idx, btn_id, True, f"Commande exécutée : {target}")

            elif action_type == "ia_locale":
                if not prompt:
                    raise ValueError("Aucun prompt IA configuré pour ce bouton.")
                url = str(self.ai_cfg.get("local_url", "")).strip() or "http://localhost:11434/api/generate"
                model = str(self.ai_cfg.get("local_model", "")).strip() or "llama3"

                if url.rstrip("/").endswith("/chat/completions"):
                    payload: Dict[str, Any] = {
                        "model": model,
                        "messages": [{"role": "user", "content": prompt}],
                        "stream": False,
                    }
                else:
                    payload = {
                        "model": model,
                        "prompt": prompt,
                        "stream": False,
                    }

                resp = requests.post(url, json=payload, timeout=60)
                resp.raise_for_status()
                body = resp.json()

                if "choices" in body and body["choices"]:
                    text = str(body["choices"][0].get("message", {}).get("content", "")).strip()
                else:
                    text = str(body.get("response", "")).strip()

                self.signals.finished.emit(p_idx, btn_id, True, text or "Réponse vide de l'IA locale.")

            elif action_type == "ia_cloud":
                if not prompt:
                    raise ValueError("Aucun prompt IA configuré pour ce bouton.")
                api_key = str(self.ai_cfg.get("cloud_api_key", "")).strip()
                if not api_key:
                    raise ValueError("Clé API Cloud manquante dans les paramètres.")
                url = str(self.ai_cfg.get("cloud_url", "")).strip() or "https://api.openai.com/v1/chat/completions"
                model = str(self.ai_cfg.get("cloud_model", "")).strip() or "gpt-4o-mini"
                headers = {
                    "Authorization": f"Bearer {api_key}",
                    "Content-Type": "application/json",
                }
                payload = {
                    "model": model,
                    "messages": [{"role": "user", "content": prompt}],
                }
                resp = requests.post(url, headers=headers, json=payload, timeout=60)
                resp.raise_for_status()
                choices = resp.json().get("choices", [])
                text = str(choices[0]["message"]["content"]).strip() if choices else ""
                self.signals.finished.emit(p_idx, btn_id, True, text or "Réponse vide de l'IA cloud.")

            else:
                raise ValueError(f"Type d'action inconnu : {action_type}")

        except requests.exceptions.ConnectionError:
            if action_type == "ia_locale":
                self.signals.finished.emit(
                    p_idx,
                    btn_id,
                    False,
                    "Erreur réseau : impossible de joindre le serveur IA local (vérifiez qu'Ollama est lancé).",
                )
            else:
                self.signals.finished.emit(
                    p_idx,
                    btn_id,
                    False,
                    "Erreur réseau : impossible de contacter le serveur distant. Vérifiez votre connexion Internet.",
                )
        except requests.exceptions.Timeout:
            self.signals.finished.emit(
                p_idx,
                btn_id,
                False,
                "Erreur : délai d'attente dépassé (60 s) lors de la requête IA.",
            )
        except requests.exceptions.HTTPError as http_err:
            code = http_err.response.status_code if http_err.response is not None else "?"
            detail = ""
            if http_err.response is not None:
                try:
                    err_json = http_err.response.json()
                    if isinstance(err_json.get("error"), dict):
                        detail = err_json["error"].get("message", "")
                    elif isinstance(err_json.get("error"), str):
                        detail = err_json["error"]
                except Exception:
                    detail = http_err.response.text[:160]
            suffix = f" — {detail}" if detail else ""
            self.signals.finished.emit(p_idx, btn_id, False, f"Erreur HTTP {code}{suffix}")
        except Exception as exc:
            self.signals.finished.emit(p_idx, btn_id, False, f"Erreur : {exc}")
