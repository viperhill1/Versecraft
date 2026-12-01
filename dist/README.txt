Versecraft — quick guide
Coded and maintained by Viperhill
(Version française plus bas)

A companion app for Star Citizen: crafting, configuring your ships, knowing what to mine,
where to mine it and where to buy what can't be crafted.
The full guide is inside the app: ? button at the top right, or F1.
The app starts in English; switch to French with the ⚙ button (Settings).

INSTALL
  1. Extract the Versecraft folder wherever you like (Desktop, C:\Games…). Avoid "Program Files":
     the app saves your data next to it, in the data folder.
  2. Run Versecraft.exe. If Windows SmartScreen warns you: "More info" → "Run anyway".
  3. Click UPDATE at the top right. The app reads the data from your Star Citizen installation.
     Do it again after every game patch.

TABS
  Crafting       : pick a blueprint, see the materials, the effect of quality and the missions that give it.
  Craft queue    : what you want to craft, grouped by setup, with the list of missing materials.
  Cart           : what can't be crafted, and where to buy it (shops, route, total).
  Mining route   : the fewest places to mine what you are missing.
  Inventory      : your materials and refining orders, by hand or from screenshots.
  Ships          : configurator (components, qualities, power, weapon alpha and armor), your hangar,
                   send to crafting. Mining and salvage cards, rock simulator, salvage calculator.
  Ores, Locations, Refineries : reference sheets.
  Scanner        : reads the mining scanner's signature live and tells you which rock it is,
                   in the app or in an overlay on top of the game (game in Borderless mode).

SHORTCUTS
  1 to 9   switch tab        F1   help        F5   update the data
  Backspace / Esc : go back

YOUR DATA
  Everything you enter is in the data folder: inventory, craft queue, owned blueprints, hangar, settings.
  To move to another computer, copy the whole app folder (or use the ☁ sync in the app).

NEW VERSION OF THE APP
  The app tells you when a new version is out.
  1. Download the new Versecraft-vX.XX.zip from https://github.com/viperhill1/Versecraft/releases
     and "Extract all" to a temporary folder.
  2. Close Versecraft.
  3. Copy all the extracted files into your current app folder
     and choose "Replace the files in the destination".
  4. Run Versecraft.exe: the new version shows at the top left.
     Coming from SC Companion (the app's old name)? Delete the old SCCompanion.exe: your data is kept.
  5. Click UPDATE once.
  Never delete the data folder: it holds your data and settings (language, folders).
  The zip doesn't contain one, so it is never overwritten. To be safe, you can copy it first.

AFTER A GAME PATCH
  No new app version needed: click UPDATE (or F5).

FILES
  Versecraft.exe         the application (its code is built into the exe)
  *.dll                  libraries it needs to run (LÖVE, LuaJIT, SDL, OpenAL, zstd…)
  data\                  your data (created on first launch)
  LICENCE.txt            licence: GPL-3.0 (open source) — code: https://github.com/viperhill1/Versecraft
  LICENCES-TIERS.txt     licences of the open-source components used

Star Citizen is a trademark of Cloud Imperium Rights LLC. Versecraft is an unofficial fan tool.
Prices: UEX community (uexcorp.space). Aaron Halo bands: CaptSheppard.
Rock resistance and instability model: community research by Evergr3n and Mort13.
Ship power management: based on the logic published by erkul.games.

Support the project: https://buymeacoffee.com/viperhill

------------------------------------------------------------------------------------------------------------
Versecraft — guide rapide (français)
Codé et entretenu par Viperhill

Une app compagnon pour Star Citizen : fabriquer (crafting), configurer tes vaisseaux, savoir quoi miner,
où le miner et où acheter ce qui ne se fabrique pas.
Le guide complet est dans l'app : bouton ? en haut à droite, ou touche F1.
L'app démarre en anglais : passe-la en français avec le bouton ⚙ (Settings / Réglages).

INSTALLER
  1. Dézippe le dossier Versecraft où tu veux (Bureau, C:\Jeux…). Évite « Program Files » :
     l'app enregistre tes données à côté d'elle, dans le dossier data.
  2. Lance Versecraft.exe. Si Windows SmartScreen avertit : « Informations complémentaires » → « Exécuter quand même ».
  3. Clique UPDATE (METTRE À JOUR) en haut à droite. L'app lit les données dans ton installation de Star Citizen.
     Refais-le après chaque patch du jeu.

LES ONGLETS
  Crafting       : choisis un plan, vois les matériaux, l'effet de la qualité et les missions qui le donnent.
  File de craft  : ce que tu veux fabriquer, groupé par setup, avec la liste des matériaux qui manquent.
  Panier         : ce qui ne se fabrique pas, et où l'acheter (boutiques, itinéraire, total).
  Route de minage: le moins d'endroits possible pour miner ce qui manque.
  Inventaire     : tes matériaux et tes raffinages, à la main ou par captures d'écran.
  Vaisseaux      : configurateur (composants, qualités, énergie, alpha des armes et blindage), ton hangar,
                   envoi au crafting. Fiches minage et récupération, simulateur de roche, calculateur de salvage.
  Minerais, Lieux, Raffineries : les fiches de référence.
  Scanner        : lit en direct la signature du scanner de minage et te dit quelle roche c'est,
                   dans l'app ou dans un overlay au-dessus du jeu (jeu en mode Borderless).

RACCOURCIS
  1 à 9   changer d'onglet        F1   aide        F5   mettre à jour les données
  Retour arrière / Échap : revenir en arrière

TES DONNÉES
  Tout ce que tu saisis est dans le dossier data : inventaire, file de craft, plans possédés, hangar, réglages.
  Pour changer d'ordinateur, copie tout le dossier de l'app (ou utilise la synchro ☁ dans l'app).

NOUVELLE VERSION DE L'APP
  L'app t'avertit quand une nouvelle version sort.
  1. Télécharge le nouveau Versecraft-vX.XX.zip sur https://github.com/viperhill1/Versecraft/releases
     et fais « Extraire tout » dans un dossier temporaire.
  2. Ferme Versecraft.
  3. Copie tous les fichiers extraits dans ton dossier actuel de l'app
     et choisis « Remplacer les fichiers dans la destination ».
  4. Lance Versecraft.exe : la nouvelle version s'affiche en haut à gauche.
     Tu viens de SC Companion (l'ancien nom de l'app) ? Supprime l'ancien SCCompanion.exe : tes données sont gardées.
  5. Clique METTRE À JOUR une fois.
  Ne supprime jamais le dossier data : il contient tes données et tes réglages (langue, dossiers).
  Le zip n'en contient pas, il n'est donc jamais écrasé. Par prudence, tu peux en faire une copie avant.

APRÈS UN PATCH DU JEU
  Pas besoin de nouvelle version de l'app : clique METTRE À JOUR (ou F5).

FICHIERS
  Versecraft.exe         l'application (son code est intégré à l'exe)
  *.dll                  bibliothèques nécessaires au fonctionnement (LÖVE, LuaJIT, SDL, OpenAL, zstd…)
  data\                  tes données (créé au premier lancement)
  LICENCE.txt            licence : GPL-3.0 (open source) — code : https://github.com/viperhill1/Versecraft
  LICENCES-TIERS.txt     licences des composants libres utilisés

Star Citizen est une marque de Cloud Imperium Rights LLC. Versecraft est un outil de fan non officiel.
Prix : communauté UEX (uexcorp.space). Bandes de l'Aaron Halo : CaptSheppard.
Modèle de résistance et d'instabilité des roches : recherche communautaire d'Evergr3n et Mort13.
Gestion de l'énergie des vaisseaux : d'après la logique publiée par erkul.games.

Soutenir le projet : https://buymeacoffee.com/viperhill
