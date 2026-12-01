# CyberDeck 20

Application Windows autonome (`.exe`) de type **Stream Deck multi-pages à 20 emplacements 3D par page**, intégralement en **français**, dotée d'une interface **cyberpunk néon sombre** et d'une intégration **IA locale (Ollama / LM Studio)** et **IA Cloud (API compatible OpenAI)**.

---

## Fonctionnalités principales

- **Pages multiples façon Stream Deck** :
  - Barre d'onglets `PAGES` pour basculer instantanément entre vos profils (`PRINCIPAL`, `IA & PROMPTS`, etc.).
  - Bouton **`+ NOUVELLE PAGE`** pour créer autant de pages de 20 boutons que souhaité, avec renommage et suppression de page dans les paramètres.
- **Ajout, renommage et suppression de boutons à la volée** :
  - **Sur la grille** : les emplacements vides affichent une cavité libre `+ AJOUTER` (un clic crée immédiatement un bouton). Un **clic droit** sur n'importe quel bouton actif ouvre un menu rapide (`⚙ Configurer`, `✏ Renommer à la volée`, `🗑 Supprimer ce bouton`).
  - **Dans les Paramètres** : encart dédié **`⚡ GESTION À LA VOLÉE DES 20 BOUTONS`** permettant de renommer (`✓`), supprimer (`🗑`) ou ajouter (`+ AJOUTER`) n'importe lequel des 20 boutons avec effet et sauvegarde immédiats, sans fermer le panneau.
- **4 types d'actions par bouton** :
  1. **IA Locale** : requête HTTP POST vers Ollama (`http://localhost:11434/api/generate`) ou serveur local compatible `/v1/chat/completions`.
  2. **IA Cloud** : requête HTTP POST vers toute API compatible OpenAI (`/v1/chat/completions`).
  3. **Commande / Application Windows** : exécution non bloquante (`notepad.exe`, `calc.exe`, scripts `.bat` / PowerShell, etc.).
  4. **URL** : ouverture dans le navigateur par défaut.
- **Sauvegarde persistante automatique** : enregistrée dans `%APPDATA%\CyberDeck20\config.json` (compatibilité et migration transparente des anciens fichiers de configuration).

---

## Structure du projet

```text
cyberdeck20/
├── main.py                              # Point d'entrée PySide6/QML et contrôleur DeckController
├── config_manager.py                    # Chargement, migration et sauvegarde JSON (%APPDATA%)
├── action_runner.py                     # Exécution asynchrone QThreadPool (IA, commandes, URL)
├── ui/
│   ├── Main.qml                         # Fenêtre principale, onglets Pages, menu clic droit et Paramètres
│   └── CyberButton3D.qml                # Composant bouton 3D actif + cavité emplacement libre (+)
├── tests/
│   └── test_cyberdeck.py                # Tests unitaires multi-pages, persistance et tolérance aux pannes
├── .github/workflows/build-windows.yml  # Compilation automatique de CyberDeck20.exe sur GitHub Actions
├── build_exe.bat                        # Script de compilation locale en un clic sous Windows
└── requirements.txt                     # Dépendances Python
```

---

## Compiler l'exécutable Windows (`CyberDeck20.exe`)

### Option A — Sur votre PC Windows (en 1 clic)
Double-cliquez sur **`build_exe.bat`**. Votre exécutable autonome sera généré dans :
```text
dist\CyberDeck20.exe
```

### Option B — Compilation automatique via GitHub Actions
Poussez ce dossier dans un dépôt GitHub : le workflow `.github/workflows/build-windows.yml` compilera automatiquement `CyberDeck20.exe` et le publiera dans **Actions → Artifacts (`CyberDeck20-Windows-x64`)**.
