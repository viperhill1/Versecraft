<p align="center"><img src="docs/icon.png" width="128" alt="Versecraft"></p>

# Versecraft

**A Star Citizen companion app, focused on crafting.** Windows · English / français · free
Coded and maintained by **Viperhill**. *Formerly SC Companion.*

👉 **[Download the latest version](../../releases/latest)**

*[Version française plus bas](#français)*

---

### ✨ New in v0.61
**Versecraft is now open source (GPL-3.0).** New **Missions** tab: contracts by guild and contractor, rank ladders and mission series · mining: laser crafting quality, enter your rock scan, "can I crack it?" and in-game test reports · weapon attachments (game 5.0) · much lighter on your PC while you play.

**v0.60:** SC Companion became Versecraft · remove (unequip) a ship component · blueprint sync no longer freezes with large game logs.

<p align="center">
  <img src="docs/screen-crafting.png" width="49%" alt="Crafting filters">
  <img src="docs/screen-mining.png" width="49%" alt="Mining card (MOLE)">
  <img src="docs/screen-weapons.png" width="49%" alt="Weapons vs armor">
  <img src="docs/screen-salvage.png" width="49%" alt="Salvage calculator">
</p>

## What it does

- **Crafting**: pick a blueprint, set your target qualities, and the app tells you exactly which materials you are missing, and which missions give that blueprint.
- **Craft queue**: your projects grouped by ship or setup, with the shopping list of materials.
- **Mining route**: the fewest stops to get what you are missing, with the real chance of finding each ore and the signatures to look for on the scanner.
- **Ships**: a configurator (components, crafting qualities, pip-based power management, sustained DPS, shields, signatures, quantum range). Weapons with alpha, penetration and armor check against a target ship. Send your setup to crafting in one click.
- **Mining and salvage ships**: heads and modules with their stats, a rock simulator, salvage measurements you can share with the community, and an operation calculator (RMC and aUEC per hour).
- **Cart**: what can't be crafted, and where to buy it (UEX community prices, route, total).
- **Inventory and refining**: by hand or from screenshots of the freight manager and the refinery. Your owned blueprints are ticked automatically while you play.
- **Live signature scanner**: the app reads the number shown by the mining scanner and tells you which rock it is ("7 080 → 2 × Beryl"), in the app or in an overlay on top of the game. Rocks with an ore you need are marked ★. Game in Borderless mode.

The data is read **straight from your installed game files**: the app is up to date with every patch, and it never modifies the game.

## Install

1. Download `Versecraft-vX.XX.zip` from [Releases](../../releases).
2. "Extract all" wherever you like (Desktop, `C:\Games`…). Avoid `Program Files`: the app keeps your data next to it, in `data`.
3. Run `Versecraft.exe`, then click **UPDATE** at the top right. Do it again after every game patch.

Windows may show a SmartScreen warning the first time (the exe is not signed yet): "More info" → "Run anyway".

The full guide is inside the app: **?** button or **F1**. The app starts in English; switch to French with the **⚙** button.

## Security check

Every release is scanned on VirusTotal, and the result is posted here.

| Version | File | VirusTotal | SHA-256 |
|---|---|---|---|
| v0.61 | `Versecraft-v0.61.zip` | [0 / 66 detections](https://www.virustotal.com/gui/file/fcce3313f8e1bb7b14348e9478789ff96ad0c4be02e5e7ca8ee271a955239124) | `fcce3313f8e1bb7b14348e9478789ff96ad0c4be02e5e7ca8ee271a955239124` |
| v0.60 | `Versecraft-v0.60.zip` | [0 / 65 detections](https://www.virustotal.com/gui/file/8dcf9bc014e9d4701bb0279bf57797218befe6708865ed0c9fc6e774f28ef3e2) | `8dcf9bc014e9d4701bb0279bf57797218befe6708865ed0c9fc6e774f28ef3e2` |

To check that your download is the original, compare its SHA-256 with the one above (PowerShell: `Get-FileHash Versecraft-v0.61.zip`).

The DLLs shipped next to `Versecraft.exe` are byte-identical to the official [LÖVE 11.5](https://github.com/love2d/love/releases/tag/11.5) and [Zstandard 1.5.6](https://github.com/facebook/zstd/releases/tag/v1.5.6) downloads. Each release also has a **source pack** (`Versecraft-vX.YY-source.zip`): the full code, the official LÖVE engine and a launcher, to read and run the app yourself.

**Two isolated alerts inside the zip (false positives):**
- [`Versecraft.exe`](https://www.virustotal.com/gui/file/bcbfb736334c04f6edcbd142f1a5c0f18e0fbf915c4fdf2369b4929b329219ec): 1 / 68, SecureAge only, a machine-learning engine known for false positives on new, unsigned programs; Microsoft, Kaspersky, ESET, Bitdefender and the 63 others find nothing. Signing the app is planned.
- [`OpenAL32.dll`](https://www.virustotal.com/gui/file/d328341339ed44cbbfc9203d4cb8110db0cca3ad8ce1247fe160cf411d130240): 1 / 70, SecureAge again (its APEX engine). It's the stock audio library shipped with the LÖVE engine, first seen on VirusTotal in 2024 and submitted hundreds of times by other LÖVE games.

## Updating

**New version of the app** — the app tells you when one is out.
1. Download the new `Versecraft-vX.XX.zip` from [Releases](../../releases) and "Extract all" to a temporary folder.
2. Close Versecraft.
3. Copy all the extracted files into your current app folder and choose "Replace the files in the destination".
4. Run `Versecraft.exe`: the new version shows at the top left. Coming from SC Companion (the old name)? Delete the old `SCCompanion.exe`: your data is kept.
5. Click **UPDATE** once.

⚠️ Never delete the `data` folder: it holds your inventory, queue, blueprints, hangar and settings (language, folders). The zip doesn't contain one, so it is never overwritten. To be safe, you can copy it first.

**After a game patch**: no new app version needed. Click **UPDATE** (or F5).

## More

- [Overview](DEVELOPMENT.md): features, requirements, version history ([version française](DEVELOPPEMENT.md)).
- **Open source** under [GPL-3.0](LICENSE): read the code, build it yourself ([BUILDING.md](BUILDING.md)), contribute. The name and logo stay reserved ([TRADEMARKS.md](TRADEMARKS.md)).
- Support the project: ☕ https://buymeacoffee.com/viperhill

### Code signing policy

Free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org) *(application in progress)*.

- Releases are built automatically from this repository by [GitHub Actions](.github/workflows/build.yml), using only the official LÖVE and Zstandard binaries.
- Team: [Viperhill](https://github.com/viperhill1) — author, reviewer and approver of every release. Changes from other contributors are reviewed before they are merged.
- Privacy: Versecraft never sends your data anywhere; it only downloads public data (version check, shop prices). See [PRIVACY.md](PRIVACY.md).
- Uninstall: close the app and delete its folder. Your data is in the `data` folder inside it.

### 🎯 Funding goal

**Goal 1 — Sign the app (US$10 / month).** A code signing certificate removes the "Windows protected your PC" warning when you download and run Versecraft. Every coffee goes straight to it. Thank you!

Credits: [UEX](https://uexcorp.space) community prices, Aaron Halo bands by CaptSheppard, rock resistance and instability model from community research by Evergr3n and Mort13, ship power management based on the logic published by [erkul.games](https://www.erkul.games).

---

## Français

**Une app compagnon pour Star Citizen, centrée sur le crafting.** Windows · gratuit · codée et entretenue par **Viperhill**. *Anciennement SC Companion.*

👉 **[Télécharger la dernière version](../../releases/latest)**

### ✨ Nouveau dans la v0.61
**Versecraft est maintenant open source (GPL-3.0).** Nouvel onglet **Missions** : contrats par guilde et par donneur, échelles de rangs et séries de missions · minage : qualité des lasers, entre ton scan de roche, « peut-on la casser ? » et envoi de tes essais en jeu · accessoires d'arme (jeu 5.0) · beaucoup plus léger pour ton PC pendant que tu joues.

**v0.60 :** SC Companion est devenu Versecraft · retirer (déséquiper) un composant de vaisseau · la synchro des plans ne fige plus avec de gros journaux du jeu.

### Ce qu'elle fait

- **Crafting** : choisis un plan, règle les qualités visées, et l'app te dit exactement quels matériaux il te manque, et quelles missions donnent ce plan.
- **File de craft** : tes projets groupés par vaisseau ou par setup, avec la liste de courses des matériaux.
- **Route de minage** : le moins d'arrêts possible pour aller chercher ce qui manque, avec la vraie chance de trouver chaque minerai et les signatures à repérer au scanner.
- **Vaisseaux** : un configurateur (composants, qualités de fabrication, gestion d'énergie par pastilles, DPS soutenu, bouclier, signatures, portée quantique). Armes avec alpha, pénétration et test du blindage d'un vaisseau cible. Envoie ton setup au crafting en un clic.
- **Vaisseaux de minage et de récupération** : têtes et modules avec leurs stats, un simulateur de roche, des mesures de récupération à partager avec la communauté, et un calculateur d'opération (RMC et aUEC à l'heure).
- **Panier** : ce qui ne se fabrique pas, et où l'acheter (prix de la communauté UEX, itinéraire, total).
- **Inventaire et raffinage** : à la main ou par captures d'écran du gestionnaire de fret et de la raffinerie. Tes plans possédés sont cochés tout seuls pendant que tu joues.
- **Scanner de signatures en direct** : l'app lit le nombre affiché par le scanner de minage et te dit quelle roche c'est (« 7 080 → 2 × Beryl »), dans l'app ou dans un overlay au-dessus du jeu. Les roches qui contiennent un minerai dont tu as besoin sont marquées ★. Jeu en mode Borderless.

Les données sont lues **directement dans les fichiers du jeu installé** : l'app est à jour à chaque patch, et elle ne modifie jamais le jeu.

### Installer

1. Télécharge `Versecraft-vX.XX.zip` dans les [Releases](../../releases).
2. Fais « Extraire tout » où tu veux (Bureau, `C:\Jeux`…). Évite `Program Files` : l'app garde tes données à côté d'elle, dans `data`.
3. Lance `Versecraft.exe`, puis clique **UPDATE** (**METTRE À JOUR** en français) en haut à droite. Refais-le après chaque patch du jeu.

Windows peut afficher un avertissement SmartScreen au premier lancement (l'exe n'est pas encore signé) : « Informations complémentaires » → « Exécuter quand même ».

L'app démarre en anglais : passe-la en français avec le bouton **⚙**. Le guide complet est dans l'app : bouton **?** ou touche **F1**.

### Vérification de sécurité

Chaque version est analysée sur VirusTotal, et le résultat est publié ici.

| Version | Fichier | VirusTotal | SHA-256 |
|---|---|---|---|
| v0.61 | `Versecraft-v0.61.zip` | [0 / 66 détections](https://www.virustotal.com/gui/file/fcce3313f8e1bb7b14348e9478789ff96ad0c4be02e5e7ca8ee271a955239124) | `fcce3313f8e1bb7b14348e9478789ff96ad0c4be02e5e7ca8ee271a955239124` |
| v0.60 | `Versecraft-v0.60.zip` | [0 / 65 détections](https://www.virustotal.com/gui/file/8dcf9bc014e9d4701bb0279bf57797218befe6708865ed0c9fc6e774f28ef3e2) | `8dcf9bc014e9d4701bb0279bf57797218befe6708865ed0c9fc6e774f28ef3e2` |

Pour vérifier que ton téléchargement est l'original, compare son SHA-256 avec celui ci-dessus (PowerShell : `Get-FileHash Versecraft-v0.61.zip`).

Les DLL livrées à côté de `Versecraft.exe` sont identiques à l'octet près aux téléchargements officiels de [LÖVE 11.5](https://github.com/love2d/love/releases/tag/11.5) et de [Zstandard 1.5.6](https://github.com/facebook/zstd/releases/tag/v1.5.6). Chaque version a aussi un **paquet du code source** (`Versecraft-vX.YY-source.zip`) : tout le code, le moteur LÖVE officiel et un lanceur, pour lire et lancer l'app toi-même.

**Deux alertes isolées dans le zip (faux positifs) :**
- [`Versecraft.exe`](https://www.virustotal.com/gui/file/bcbfb736334c04f6edcbd142f1a5c0f18e0fbf915c4fdf2369b4929b329219ec) : 1 / 68, seulement SecureAge, un moteur par apprentissage automatique connu pour ses faux positifs sur les programmes récents et non signés ; Microsoft, Kaspersky, ESET, Bitdefender et les 63 autres ne trouvent rien. La signature de l'app est prévue.
- [`OpenAL32.dll`](https://www.virustotal.com/gui/file/d328341339ed44cbbfc9203d4cb8110db0cca3ad8ce1247fe160cf411d130240) : 1 / 70, encore SecureAge (son moteur APEX). C'est la bibliothèque de son standard livrée avec le moteur LÖVE, vue sur VirusTotal depuis 2024 et soumise des centaines de fois par d'autres jeux LÖVE.

### Mettre à jour

**Nouvelle version de l'app** — l'app t'avertit quand il y en a une.
1. Télécharge le nouveau `Versecraft-vX.XX.zip` dans les [Releases](../../releases) et fais « Extraire tout » dans un dossier temporaire.
2. Ferme Versecraft.
3. Copie tous les fichiers extraits dans ton dossier actuel de l'app et choisis « Remplacer les fichiers dans la destination ».
4. Lance `Versecraft.exe` : la nouvelle version s'affiche en haut à gauche. Tu viens de SC Companion (l'ancien nom) ? Supprime l'ancien `SCCompanion.exe` : tes données sont gardées.
5. Clique **METTRE À JOUR** une fois.

⚠️ Ne supprime jamais le dossier `data` : il contient ton inventaire, ta file, tes plans, ton hangar et tes réglages (langue, dossiers). Le zip n'en contient pas, il n'est donc jamais écrasé. Par prudence, tu peux en faire une copie avant.

**Après un patch du jeu** : pas besoin de nouvelle version de l'app. Clique **METTRE À JOUR** (ou F5).

### Plus d'infos

- [Présentation](DEVELOPPEMENT.md) ([English](DEVELOPMENT.md)) : fonctionnalités, configuration requise, historique des versions.
- **Open source** sous [GPL-3.0](LICENSE) : lis le code, compile-le toi-même ([BUILDING.md](BUILDING.md)), contribue. Le nom et le logo restent réservés ([TRADEMARKS.md](TRADEMARKS.md)).
- Soutenir le projet : ☕ https://buymeacoffee.com/viperhill

### Politique de signature du code (Code signing policy)

Free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org) *(demande en cours)*.

- Les versions sont compilées automatiquement à partir de ce dépôt par [GitHub Actions](.github/workflows/build.yml), avec seulement les binaires officiels de LÖVE et Zstandard.
- Équipe : [Viperhill](https://github.com/viperhill1) — auteur, réviseur et approbateur de chaque version. Les changements proposés par d'autres sont relus avant d'être intégrés.
- Confidentialité : Versecraft n'envoie jamais tes données ; il télécharge seulement des données publiques (vérification de version, prix des boutiques). Voir [PRIVACY.md](PRIVACY.md).
- Désinstaller : ferme l'app et supprime son dossier. Tes données sont dans le dossier `data` à l'intérieur.

**🎯 Objectif 1 — Signer l'app (10 $ US / mois).** Un certificat de signature de code enlève l'avertissement « Windows a protégé votre ordinateur » quand tu télécharges et lances Versecraft. Chaque café va directement là. Merci !

Crédits : prix de la communauté [UEX](https://uexcorp.space), bandes de l'Aaron Halo par CaptSheppard, modèle de résistance et d'instabilité des roches issu de la recherche communautaire d'Evergr3n et Mort13, gestion de l'énergie des vaisseaux d'après la logique publiée par [erkul.games](https://www.erkul.games).

---

*Star Citizen is a trademark of Cloud Imperium Rights LLC. Versecraft is an unofficial fan tool, not affiliated with Cloud Imperium Games. · Star Citizen est une marque de Cloud Imperium Rights LLC. Versecraft est un outil de fan non officiel, sans lien avec Cloud Imperium Games.*
