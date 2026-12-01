-- English translation of Versecraft.
-- exact    : French text of the app -> English text (keys must match the French text exactly)
-- patterns : for texts built at runtime (update log, numbers…) — Lua patterns, applied in order
-- To maintain: add any new French text of the interface here (tools/i18n_check.lua lists missing ones).
local E = {}

E.exact = {
  -- onglets / en-tête
  ["Crafting"] = "Crafting", ["File de craft"] = "Craft queue", ["Route de minage"] = "Mining route",
  ["Inventaire"] = "Inventory", ["Minerais"] = "Ores", ["Lieux"] = "Locations", ["Raffineries"] = "Refineries",
  ["STAR CITIZEN · MINAGE & CRAFT · v"] = "STAR CITIZEN · MINING & CRAFTING · v",
  ["Mise à jour…"] = "Updating…", ["Mettre à jour"] = "Update",
  ["File : "] = "Queue: ", ["Ajouté à la file : "] = "Added to queue: ",
  ["Mise à jour ("] = "Update (", [") depuis les fichiers du jeu : "] = ") from the game files: ",
  [") depuis scmdb.net…"] = ") from scmdb.net…", ["(jeu "] = "(game ",
  [" introuvable sur ce PC : données prises sur scmdb.net)"] = " not found on this PC: data taken from scmdb.net)",
  ["Données à jour : "] = "Data updated: ", ["ERREUR : "] = "ERROR: ",
  ["Échec de la mise à jour — voir le journal"] = "Update failed — see the log",
  ["Capture lue : "] = "Screenshot read: ", ["  (onglet Inventaire pour valider)"] = "  (Inventory tab to confirm)",
  ["Synchro : "] = "Sync: ", ["Plan reçu en jeu : "] = "Blueprint received in game: ",
  ["Données du "] = "Data from the ", ["Données SCMDB "] = "SCMDB data ",
  ["%s%s  ·  extraites le %s  ·  %d minerais · %d plans  ·  %s"] = "%s%s  ·  extracted %s  ·  %d ores · %d blueprints  ·  %s",
  ["Aucune donnée — clique « Mettre à jour » pour lire les fichiers du jeu  ·  "] = "No data — click “Update” to read the game files  ·  ",
  ["Bienvenue"] = "Welcome", ["Aucune donnée de jeu n'est encore chargée."] = "No game data loaded yet.",
  ["L'app lit les données directement dans les fichiers de Star Citizen installé sur ce PC (minerais, lieux, "] =
    "The app reads its data directly from the Star Citizen files installed on this PC (ores, locations, ",
  ["plans de fabrication, missions) — le jeu est seulement lu, jamais modifié. Si le jeu n'est pas sur ce PC, "] =
    "blueprints, missions) — the game is only read, never modified. If the game is not on this PC, ",
  ["elle les télécharge sur scmdb.net (Internet requis). Choisis LIVE ou PTU en haut à droite, puis lance la "] =
    "it downloads them from scmdb.net (Internet required). Pick LIVE or PTU at the top right, then start the ",
  ["mise à jour. Besoin d'aide ? Bouton « ? » en haut, ou F1."] = "update. Need help? The “?” button at the top, or F1.",
  ["Charger les données "] = "Load data ", ["Journal de mise à jour"] = "Update log", ["Fermer"] = "Close",
  ["Réglages"] = "Settings", ["Langue de l'application"] = "Application language",
  ["Noms du jeu (minerais, objets, missions)"] = "Game names (ores, items, missions)",
  ["Anglais (comme dans le jeu)"] = "English (as in the game)", ["Français (traduction officielle du jeu)"] = "French (official game translation)",
  ["Source des données"] = "Data source", ["Fichiers du jeu installé (sinon scmdb.net)"] = "Installed game files (otherwise scmdb.net)",
  ["scmdb.net seulement"] = "scmdb.net only",
  ["Changer la langue redémarre l'application."] = "Changing the language restarts the application.",
  ["La traduction française officielle du jeu ne couvre pas tout : les noms manquants restent en anglais. Fais « Mettre à jour » pour créer la liste des noms français."] =
    "The game's official French translation does not cover everything: missing names stay in English. Run “Update” to build the list of French names.",
  ["Appliquer et redémarrer"] = "Apply and restart",
  ["☕ Soutenir le projet"] = "☕ Support the project",
  ["Codé et entretenu par Viperhill"] = "Coded and maintained by Viperhill",
  ["Merci ! La page de don s'ouvre dans ton navigateur."] = "Thank you! The donation page opens in your browser.",
  ["Soutenir le projet"] = "Support the project",
  ["Versecraft est gratuit. Si l'app te sert, tu peux m'offrir un café : ça aide à la garder à jour à chaque patch."] =
    "Versecraft is free. If the app helps you, you can buy me a coffee: it helps keep it updated with every patch.",
  ["☕ M'offrir un café"] = "☕ Buy me a coffee",

  -- synchro Drive
  ["Synchroniser entre mes ordinateurs"] = "Sync between my computers",
  ["Partage ton inventaire, tes plans possédés, ta file de craft et tes configurations de vaisseaux entre ton PC de jeu et ton autre PC, "] =
    "Share your inventory, owned blueprints, craft queue and ship configurations between your gaming PC and your other PC, ",
  ["à travers un dossier Google Drive (ou OneDrive, Dropbox)."] = "through a Google Drive folder (or OneDrive, Dropbox).",
  ["CE QU'IL FAUT"] = "WHAT YOU NEED",
  ["1. Installe « Google Drive pour ordinateur » sur les deux PC, avec le même compte Google. "] =
    "1. Install “Google Drive for desktop” on both PCs, with the same Google account. ",
  ["Ton Drive apparaît comme un disque (souvent G:\\Mon Drive).\n"] = "Your Drive shows up as a disk (often G:\\My Drive).\n",
  ["2. Sur chaque PC, choisis le même dossier ci-dessous, puis clique « Synchroniser maintenant »."] =
    "2. On each PC, choose the same folder below, then click “Sync now”.",
  ["DOSSIER DE SYNCHRONISATION"] = "SYNC FOLDER", ["Détecter"] = "Detect",
  [" emplacement(s) trouvé(s)."] = " location(s) found.",
  ["Aucun Google Drive trouvé : installe Google Drive pour ordinateur, ou colle le chemin d'un dossier synchronisé."] =
    "No Google Drive found: install Google Drive for desktop, or paste the path of a synced folder.",
  ["⇅ Synchroniser maintenant"] = "⇅ Sync now", ["● Automatique (démarrage + 5 min)"] = "● Automatic (startup + 5 min)",
  ["○ Synchro automatique"] = "○ Automatic sync", ["Garder la version de CE PC"] = "Keep THIS PC's version",
  ["Prendre la version du Drive"] = "Take the Drive version", ["Dernière synchronisation : "] = "Last sync: ",
  ["COMMENT ÇA FUSIONNE"] = "HOW IT MERGES",
  ["• Plans possédés, inventaire, file de craft et configurations de vaisseaux : la version modifiée le plus récemment remplace l'autre "] =
    "• Owned blueprints, inventory, craft queue and ship configurations: the most recently changed version replaces the other ",
  ["(un seul compte de jeu = une seule liste, rien n'est additionné).\n"] = "(one game account = one list, nothing is added up).\n",
  ["• Les données du jeu (minerais, plans, missions) ne sont pas synchronisées : fais « Mettre à jour » sur chaque PC."] =
    "• Game data (ores, blueprints, missions) is not synced: run “Update” on each PC.",
  ["cet ordinateur"] = "this computer", ["fichier de synchro illisible"] = "unreadable sync file",
  ["Choisis d'abord le dossier de synchronisation."] = "Choose the sync folder first.",
  ["Première synchronisation : le Drive contient déjà des données différentes (plans, inventaire ou file). Choisis quelle version garder."] =
    "First sync: the Drive already holds different data (blueprints, inventory or queue). Choose which version to keep.",
  [" récupéré(e) de "] = " received from ", ["l'autre ordinateur"] = "the other computer",
  ["file de craft"] = "craft queue", ["plans possédés"] = "owned blueprints", ["inventaire"] = "inventory",
  ["ERREUR : impossible d'écrire dans "] = "ERROR: cannot write to ", ["Synchronisé à %s.%s"] = "Synced at %s.%s",
  [" Rien de nouveau."] = " Nothing new.",

  -- crafting
  ["Prêt"] = "Ready", ["Partiel"] = "Partial", ["Manque"] = "Missing", [" plan"] = " blueprint", ["Plan"] = "Blueprint",
  ["Taille"] = "Size", ["Grade"] = "Grade", ["Classe"] = "Class", ["Temps"] = "Time", ["Stock"] = "Stock",
  ["Choisis une catégorie à gauche, puis un plan\npour voir les matériaux, ton stock et l'effet de la qualité."] =
    "Pick a category on the left, then a blueprint\nto see the materials, your stock and the effect of quality.",
  ["✓ J'ai ce plan"] = "✓ I own this blueprint", ["☐ Je n'ai pas ce plan"] = "☐ I don't own this blueprint",
  ["Plan marqué comme possédé : "] = "Blueprint marked as owned: ", ["Plan retiré de tes plans : "] = "Blueprint removed from yours: ",
  ["Taille "] = "Size ", ["Grade "] = "Grade ", ["Quantité"] = "Quantity", ["Ajouter à la file"] = "Add to queue",
  ["Fabriqué : retirer du stock"] = "Crafted: remove from stock",
  ["Matériaux retirés de l'inventaire pour "] = "Materials removed from inventory for ",
  ["Matériaux et qualité"] = "Materials and quality", ["Obtenir le plan — déjà possédé"] = "Get the blueprint — already owned",
  ["Obtenir le plan — "] = "Get the blueprint — ", [" mission"] = " mission", ["Obtenir le plan — aucune mission"] = "Get the blueprint — no mission",
  ["MATÉRIAUX"] = "MATERIALS", ["Emplacement"] = "Slot", ["Matériau"] = "Material", ["Requis"] = "Required",
  ["Qual. min."] = "Min. qual.", ["En stock"] = "In stock", ["QUALITÉ DES MATÉRIAUX"] = "MATERIAL QUALITY",
  ["Simulateur"] = "Simulator", ["Mon inventaire"] = "My inventory", ["Aucun effet de qualité pour ce plan."] = "No quality effect for this blueprint.",
  ["Toutes"] = "All", [" (stock)"] = " (stock)", ["pas en stock — passe en mode Simulateur"] = "not in stock — switch to Simulator mode",
  [" à "] = " to ", ["RÉSULTAT SIMULÉ SUR L'OBJET"] = "SIMULATED RESULT ON THE ITEM", ["RÉSULTAT AVEC TON STOCK"] = "RESULT WITH YOUR STOCK",
  [" (total)"] = " (total)", ["Mercenaire"] = "Mercenary", ["Chasseur de primes"] = "Bounty hunter", ["Récupération"] = "Salvage",
  ["Collecte"] = "Collection", ["Livraison"] = "Delivery", ["Transport"] = "Hauling", ["Transport interstellaire"] = "Interstellar hauling",
  ["Ravitaillement"] = "Refueling", ["Coursier"] = "Courier", ["Enquête"] = "Investigation", ["Minage à pied"] = "Hand mining",
  ["Minage en vaisseau"] = "Ship mining", ["Prioritaire"] = "Priority",
  ["✓ Tu possèdes ce plan : tu peux le fabriquer dès que tu as les matériaux."] = "✓ You own this blueprint: you can craft it as soon as you have the materials.",
  ["Aucune mission de la base SCMDB ne donne ce plan. C'est probablement un plan de départ "] = "No mission in the data gives this blueprint. It is probably a starter blueprint ",
  ["(déjà débloqué) ou il s'obtient autrement (événement, achat…). Si tu l'as en jeu, marque-le "] = "(already unlocked) or it is obtained another way (event, purchase…). If you have it in game, mark it ",
  ["avec le bouton « J'ai ce plan » en haut."] = "with the “I own this blueprint” button at the top.",
  ["MISSIONS QUI PEUVENT DONNER CE PLAN (%d)"] = "MISSIONS THAT CAN GIVE THIS BLUEPRINT (%d)",
  ["Garanti"] = "Guaranteed", ["Illégal"] = "Illegal", ["Rang min. : "] = "Min. rank: ", ["1 plan tiré parmi "] = "1 blueprint drawn from ",
  [" de chance de plan"] = " blueprint chance", ["donné à l'acceptation"] = "given on accept", ["Fabrication"] = "Crafting",
  ["⟳ Synchroniser mes plans"] = "⟳ Sync my blueprints", ["Rechercher un plan ou un matériau…"] = "Search a blueprint or material…",
  ["Rechercher dans « "] = "Search in “", [" »…"] = "”…", ["Afficher : tous"] = "Show: all", ["Afficher : prêts"] = "Show: ready",
  ["Afficher : prêts ou partiels"] = "Show: ready or partial", ["Afficher : plans possédés"] = "Show: owned blueprints",
  ["Afficher : plans à obtenir"] = "Show: blueprints to get", [" plan(s)"] = " blueprint(s)",

  -- catégories
  ["Civil"] = "Civilian", ["Militaire"] = "Military", ["Industriel"] = "Industrial", ["Compétition"] = "Competition",
  ["Furtif"] = "Stealth", ["Léger"] = "Light", ["Moyen"] = "Medium", ["Lourd"] = "Heavy", ["Casques"] = "Helmets",
  ["Torses"] = "Torsos", ["Bras"] = "Arms", ["Jambes"] = "Legs", ["Sacs à dos"] = "Backpacks", ["Combinaisons"] = "Suits",
  ["Boucliers"] = "Shields", ["Générateurs"] = "Power plants", ["Refroidisseurs"] = "Coolers", ["Moteurs quantiques"] = "Quantum drives",
  ["Radars"] = "Radars", ["Armes"] = "Weapons", ["Minage"] = "Mining", ["Rayons tracteurs"] = "Tractor beams", ["Lasers"] = "Lasers",
  ["Modules"] = "Modules", ["Nacelles"] = "Pods", ["Fusils de précision"] = "Sniper rifles", ["Fusils à pompe"] = "Shotguns",
  ["Pistolets-mitrailleurs"] = "SMGs", ["Mitrailleuses"] = "Machine guns", ["Pistolets"] = "Pistols", ["Arbalètes"] = "Crossbows",
  ["Lance-roquettes"] = "Launchers", ["Lourdes"] = "Heavy", ["Fusils"] = "Rifles", ["Taille ?"] = "Size ?", ["Grade ?"] = "Grade ?",
  ["Vaisseau"] = "Ship", ["Sans classe"] = "No class", ["Équipement FPS"] = "FPS gear", ["Armures"] = "Armor", ["Autre"] = "Other",
  ["Autres pièces"] = "Other pieces", ["Autres armes"] = "Other weapons", ["Munitions"] = "Ammo", ["Objets de mission"] = "Mission items",

  -- aide
  ["Guide d'utilisation"] = "User guide", ["Premiers pas"] = "Getting started",
  ["Versecraft t'aide à fabriquer (crafting) dans Star Citizen : quoi fabriquer, quels matériaux il faut, "] =
    "Versecraft helps you craft in Star Citizen: what to craft, which materials are needed, ",
  ["ce que tu as déjà, et où aller les miner."] = "what you already have, and where to mine them.",
  ["La première fois"] = "The first time",
  ["Clique « METTRE À JOUR » en haut à droite. L'app lit les données (minerais, plans, missions) directement dans les fichiers de Star Citizen installé sur ce PC — environ 10 secondes, sans Internet, et le jeu n'est jamais modifié. Si le jeu n'est pas sur ce PC, elle les télécharge sur scmdb.net. Garde « LIVE » sauf si tu joues sur le PTU. Refais la mise à jour après chaque mise à jour du jeu."] =
    "Click “UPDATE” at the top right. The app reads the data (ores, blueprints, missions) directly from the Star Citizen files installed on this PC — about 10 seconds, no Internet, and the game is never modified. If the game is not on this PC, it downloads them from scmdb.net. Keep “LIVE” unless you play on the PTU. Update again after every game patch.",
  ["Va dans « CRAFTING » et choisis un objet à fabriquer."] = "Go to “CRAFTING” and pick an item to craft.",
  ["Clique « Ajouter à la file » : l'objet va dans la « FILE DE CRAFT »."] = "Click “Add to queue”: the item goes into the “CRAFT QUEUE”.",
  ["Ouvre « ROUTE DE MINAGE » : l'app te dit où aller miner ce qui te manque."] = "Open “MINING ROUTE”: the app tells you where to mine what you are missing.",
  ["Note tes matériaux dans « INVENTAIRE » (à la main ou par captures d'écran) : l'app sait alors ce que tu peux déjà fabriquer."] =
    "Enter your materials in “INVENTORY” (by hand or with screenshots): the app then knows what you can already craft.",
  ["Refais « METTRE À JOUR » après chaque patch du jeu."] = "Run “UPDATE” again after every game patch.",
  ["Raccourcis clavier"] = "Keyboard shortcuts", ["1 à 7"] = "1 to 7", ["changer d'onglet"] = "switch tab",
  ["mettre à jour les données"] = "update the data", ["Retour arrière / Échap"] = "Backspace / Esc",
  ["revenir en arrière (catégories, fenêtres)"] = "go back (categories, windows)", ["Ctrl + R"] = "Ctrl + R",
  ["recharger l'app (après une nouvelle version)"] = "reload the app (after a new version)", ["Molette"] = "Mouse wheel",
  ["faire défiler les listes, ajuster un curseur"] = "scroll lists, adjust a slider",
  ["Trouver et fabriquer un objet"] = "Find and craft an item", ["Chercher un plan"] = "Find a blueprint",
  ["Dans « CRAFTING », clique les tuiles pour descendre : par exemple Vaisseau › Boucliers › Militaire › Grade A."] =
    "In “CRAFTING”, click the tiles to drill down: for example Ship › Shields › Military › Grade A.",
  ["Ou tape un nom dans la barre de recherche (objet ou matériau)."] = "Or type a name in the search bar (item or material).",
  ["Le chemin en haut (Crafting › Vaisseau › …) est cliquable pour remonter. Le bouton ◀ revient d'un cran."] =
    "The path at the top (Crafting › Ship › …) is clickable to go back up. The ◀ button goes back one level.",
  ["Lire la liste"] = "Reading the list",
  ["Pastille « Stock » : verte = tu as tout, jaune = il te manque une partie, rouge = il te manque tout."] =
    "“Stock” dot: green = you have everything, yellow = you are missing some, red = you are missing everything.",
  ["Colonne « BP » : ✓ = tu as le plan, M = une mission peut te le donner, · = source inconnue."] =
    "“BP” column: ✓ = you own the blueprint, M = a mission can give it, · = unknown source.",
  ["La fiche d'un plan"] = "A blueprint's page",
  ["Choisis la quantité avec − et +. Le tableau montre ce qu'il faut et ce que tu as."] = "Choose the quantity with − and +. The table shows what is needed and what you have.",
  ["« Ajouter à la file » pour le planifier. « Fabriqué : retirer du stock » quand tu l'as fabriqué en jeu (retire les matériaux de ton inventaire)."] =
    "“Add to queue” to plan it. “Crafted: remove from stock” once you crafted it in game (removes the materials from your inventory).",
  ["« J'ai ce plan » : coche-le si tu possèdes ce plan (ou utilise la synchronisation automatique, voir plus loin)."] =
    "“I own this blueprint”: tick it if you own this blueprint (or use automatic sync, see below).",
  ["« Obtenir le plan » : liste les missions qui donnent ce plan, avec le rang demandé, la récompense et la chance de l'obtenir."] =
    "“Get the blueprint”: lists the missions that give this blueprint, with the required rank, the reward and the chance to get it.",
  ["Qualité des matériaux"] = "Material quality",
  ["Plus un matériau est de bonne qualité (0 à 1000), meilleur est l'objet fabriqué."] = "The better a material's quality (0 to 1000), the better the crafted item.",
  ["Mode « Simulateur » : glisse les curseurs pour voir l'effet. Rouge = malus, gris = neutre, vert = bonus."] =
    "“Simulator” mode: drag the sliders to see the effect. Red = penalty, grey = neutral, green = bonus.",
  ["Mode « Mon inventaire » : le même calcul avec tes vrais matériaux."] = "“My inventory” mode: the same calculation with your real materials.",
  ["File de craft et route de minage"] = "Craft queue and mining route", ["La file de craft"] = "The craft queue",
  ["C'est ta liste de courses : tous les objets que tu veux fabriquer, et le total de ce qui te manque."] =
    "It is your shopping list: every item you want to craft, and the total of what you are missing.",
  ["Change les quantités avec − et +, ou retire un objet avec ✕."] = "Change quantities with − and +, or remove an item with ✕.",
  ["Quand tout est fabriqué en jeu : « Tout fabriqué : retirer de l'inventaire »."] = "When everything is crafted in game: “All crafted: remove from inventory”.",
  ["La route de minage"] = "The mining route",
  ["Clique « Planifier la route de minage » (ou l'onglet « ROUTE DE MINAGE »)."] = "Click “Plan the mining route” (or the “MINING ROUTE” tab).",
  ["L'app trouve le plus petit nombre d'endroits où miner tout ce qui manque."] = "The app finds the smallest number of places to mine everything you are missing.",
  ["À gauche, choisis comment tu mines (Vaisseau, ROC, À pied) et les systèmes où tu veux aller."] =
    "On the left, choose how you mine (Ship, ROC, On foot) and the systems you want to go to.",
  ["Pour chaque arrêt : la signature à chercher au scanner. ×2, ×3… = la signature quand plusieurs roches sont collées ensemble."] =
    "For each stop: the signature to look for on the scanner. ×2, ×3… = the signature when several rocks are clustered.",
  ["Clique le nom d'un arrêt pour ouvrir son guide (toutes les roches de l'endroit)."] = "Click a stop's name to open its guide (all the rocks of that place).",
  ["Une signature de 2 000 au scanner = de la récupération (épave), pas du minage."] = "A 2,000 signature on the scanner = salvage (wreck), not mining.",
  ["Aaron Halo"] = "Aaron Halo",
  ["La ceinture est très large : l'app indique où sortir du quantum pour tomber dans une bande précise."] =
    "The belt is very wide: the app tells you where to drop out of quantum to land in a specific band.",
  ["Choisis ta raffinerie de départ et la bande voulue."] = "Choose your starting refinery and the band you want.",
  ["Lance le quantum vers la destination indiquée et sors quand il reste la distance affichée (en km)."] =
    "Quantum toward the listed destination and drop out when the displayed distance remains (in km).",
  ["Inventaire et captures d'écran"] = "Inventory and screenshots", ["Ajouter à la main"] = "Add by hand",
  ["Tape le matériau (des suggestions apparaissent), la quantité en SCU et la qualité, puis « Ajouter »."] =
    "Type the material (suggestions appear), the quantity in SCU and the quality, then “Add”.",
  ["Ajouter par captures d'écran (plus rapide)"] = "Add with screenshots (faster)",
  ["Dans l'app, onglet « INVENTAIRE », clique « Surveiller mes captures ». Le dossier doit être celui des captures du jeu (…\\StarCitizen\\LIVE\\screenshots)."] =
    "In the app, “INVENTORY” tab, click “Watch my screenshots”. The folder must be the game's screenshot folder (…\\StarCitizen\\LIVE\\screenshots).",
  ["En jeu, ouvre le gestionnaire de fret (Freight Manager) et passe la souris sur une caisse : l'infobulle avec le nom, la capacité et la qualité doit être visible."] =
    "In game, open the Freight Manager and hover a crate: the tooltip with the name, capacity and quality must be visible.",
  ["Appuie sur la touche de capture d'écran du jeu."] = "Press the game's screenshot key.",
  ["Passe à la caisse suivante et recommence : une capture par caisse."] = "Move to the next crate and repeat: one screenshot per crate.",
  ["De retour dans l'app : chaque caisse lue apparaît dans la liste. Vérifie, puis ✓ (ajouter), ✕ (ignorer) ou « Ajouter les sûres »."] =
    "Back in the app: every crate read appears in the list. Check, then ✓ (add), ✕ (ignore) or “Add the sure ones”.",
  ["En orange = mal lu : « Voir » ouvre la capture, clique le nom pour corriger. Une capture ajoutée part à la Corbeille (option)."] =
    "Orange = badly read: “View” opens the screenshot, click the name to fix it. An added screenshot goes to the Recycle Bin (option).",
  ["Raffinerie (REFINEMENT CENTER)"] = "Refinery (REFINEMENT CENTER)",
  ["Avant de lancer la commande, fais une capture de la préparation (minerais, qualité, QTY et méthode). Si la liste défile, une capture en haut et une en bas."] =
    "Before starting the order, take a screenshot of the setup (ores, quality, QTY and method). If the list scrolls, one screenshot at the top and one at the bottom.",
  ["Une fois la commande lancée, fais une capture de l'écran des commandes en cours (PROCESSING) : même chose si la liste défile."] =
    "Once the order is started, take a screenshot of the orders in progress (PROCESSING): same thing if the list scrolls.",
  ["L'app crée « Mes raffinages » (onglet Inventaire) avec le temps restant. Quand c'est prêt et récupéré en jeu : « Récupéré → inventaire »."] =
    "The app creates “My refining” (Inventory tab) with the time left. When it is ready and collected in game: “Collected → inventory”.",
  ["Préparation + commande en cours = rendement réel mesuré : la route de minage l'utilise pour calculer combien miner."] =
    "Setup + order in progress = real measured yield: the mining route uses it to compute how much to mine.",
  ["Les captures prises avant d'activer la surveillance : bouton « Lire les anciennes »."] = "Screenshots taken before watching was on: “Read existing” button.",
  ["La lecture utilise la reconnaissance de texte de Windows 10/11. Rien n'est installé et le jeu n'est jamais modifié."] =
    "Reading uses the text recognition built into Windows 10/11. Nothing is installed and the game is never modified.",
  ["Synchroniser mes plans"] = "Sync my blueprints",
  ["Le jeu note chaque plan que tu reçois dans un fichier (Game.log). L'app peut le lire pour cocher tes plans toute seule."] =
    "The game writes every blueprint you receive to a file (Game.log). The app can read it to tick your blueprints on its own.",
  ["Dans « CRAFTING », clique « ⟳ Synchroniser mes plans »."] = "In “CRAFTING”, click “⟳ Sync my blueprints”.",
  ["Clique « Détecter » : l'app cherche où le jeu est installé. Choisis la ligne « LIVE »."] = "Click “Detect”: the app finds where the game is installed. Choose the “LIVE” line.",
  ["Clique « Lire Game.log + logbackups »."] = "Click “Read Game.log + logbackups”.",
  ["Clique aussi « Ajouter les plans de départ » (les plans que tout le monde a au début)."] = "Also click “Add starter blueprints” (the blueprints everyone has at the start).",
  ["Optionnel : « Surveiller Game.log pendant que je joue » coche les nouveaux plans en direct."] = "Optional: “Watch Game.log while I play” ticks new blueprints live.",
  ["Si le jeu est sur un autre ordinateur"] = "If the game is on another computer",
  ["Copie le dossier …\\StarCitizen\\LIVE\\logbackups (et le fichier Game.log) sur une clé ou un partage."] =
    "Copy the …\\StarCitizen\\LIVE\\logbackups folder (and the Game.log file) to a USB stick or a share.",
  ["Glisse ce dossier ou ces fichiers directement sur la fenêtre de l'app."] = "Drag that folder or those files straight onto the app window.",
  ["Problèmes fréquents"] = "Common problems", ["« Aucune donnée »"] = "“No data”",
  ["Clique « METTRE À JOUR ». Il faut Internet."] = "Click “UPDATE”.",
  ["La mise à jour échoue"] = "The update fails",
  ["Le détail est dans le journal qui s'affiche. Si la lecture des fichiers du jeu échoue, l'app se replie sur scmdb.net : vérifie alors ta connexion (le site est peut-être en maintenance). L'app trouve le jeu grâce au dossier choisi dans « Synchroniser mes plans » (Crafting)."] =
    "The details are in the log that appears. If reading the game files fails, the app falls back to scmdb.net: then check your connection (the site may be under maintenance). The app finds the game through the folder chosen in “Sync my blueprints” (Crafting).",
  ["Une capture n'est pas lue"] = "A screenshot is not read",
  ["L'infobulle de la caisse était-elle visible ? Le dossier est-il bien celui des captures du jeu ? Si un message rouge apparaît sous les boutons, il explique le problème."] =
    "Was the crate's tooltip visible? Is the folder really the game's screenshot folder? If a red message appears below the buttons, it explains the problem.",
  ["Des plans « non reconnus »"] = "“Unrecognized” blueprints",
  ["Le nom écrit par le jeu ne correspond à aucun plan connu (jeu traduit, ou plan pas encore dans la base). Coche-les à la main avec « J'ai ce plan »."] =
    "The name written by the game matches no known blueprint (translated game, or blueprint not yet in the data). Tick them by hand with “I own this blueprint”.",
  ["Sauvegarder ou changer d'ordinateur"] = "Back up or change computer",
  ["Tout ce que tu as saisi est dans le dossier « data » (inventaire, file de craft, plans possédés). "] =
    "Everything you entered is in the “data” folder (inventory, craft queue, owned blueprints). ",
  ["Pour changer d'ordinateur, copie tout le dossier de l'app."] = "To change computer, copy the whole app folder.",
  ["Utiliser l'app sur deux ordinateurs"] = "Using the app on two computers",
  ["Installe « Google Drive pour ordinateur » (ou OneDrive, Dropbox) sur les deux PC, avec le même compte."] =
    "Install “Google Drive for desktop” (or OneDrive, Dropbox) on both PCs, with the same account.",
  ["Dans l'app, clique le nuage ☁ en haut à droite, puis « Détecter » (ou colle le chemin d'un dossier du Drive)."] =
    "In the app, click the cloud ☁ at the top right, then “Detect” (or paste the path of a Drive folder).",
  ["Clique « Synchroniser maintenant » sur chaque PC. Active « Automatique » pour que ça se fasse tout seul."] =
    "Click “Sync now” on each PC. Turn on “Automatic” so it happens on its own.",
  ["La version modifiée le plus récemment remplace l'autre. La première fois, si les deux PC ont des données différentes, l'app te demande laquelle garder."] =
    "The most recently changed version replaces the other. The first time, if both PCs have different data, the app asks which one to keep.",
  ["D'où viennent les informations ?"] = "Where does the information come from?",
  ["Minerais, plans et missions : lus dans les fichiers du jeu installé ; scmdb.net en secours. Prix des boutiques : communauté UEX (uexcorp.space). Décompression : bibliothèque libre Zstandard (licence BSD). Positions des bandes de l'Aaron Halo : CaptSheppard. Modèle de résistance et d'instabilité des roches : recherche communautaire d'Evergr3n et Mort13. Gestion de l'énergie des vaisseaux : d'après la logique publiée par erkul.games. "] =
    "Ores, blueprints and missions: read from the installed game files; scmdb.net as a fallback. Shop prices: UEX community (uexcorp.space). Decompression: the free Zstandard library (BSD license). Aaron Halo band positions: CaptSheppard. Rock resistance and instability model: community research by Evergr3n and Mort13. Ship power management: based on the logic published by erkul.games. ",
  ["Ce sont des données de la communauté : elles peuvent différer un peu du jeu."] = "Some of this is community data: it may differ a little from the game.",

  -- inventaire / captures / raffinage
  ["%dj %dh"] = "%dd %dh", ["%dh %02dm"] = "%dh %02dm", ["%d min"] = "%d min", ["Mes raffinages"] = "My refining",
  [" · commande "] = " · order ", [" · rendement mesuré "] = " · measured yield ", ["prêt dans "] = "ready in ",
  ["✓ prêt"] = "✓ ready", ["durée inconnue"] = "unknown time", ["Récupéré → inventaire"] = "Collected → inventory",
  [" matériau(x) raffiné(s) ajouté(s) à l'inventaire"] = " refined material(s) added to the inventory",
  [" qualité(s) illisible(s) mise(s) à 0 : corrige-les dans la liste"] = " unreadable quality(ies) set to 0: fix them in the list",
  ["Complète la qualité à gauche puis « Ajouter » (la ligne a été retirée de la commande)"] = "Fill in the quality on the left then “Add” (the line was removed from the order)",
  ["ERREUR : choisis d'abord le dossier des captures (bouton « Parcourir… »)."] = "ERROR: choose the screenshot folder first (“Browse…” button).",
  ["ERREUR : ce dossier n'existe pas : "] = "ERROR: this folder does not exist: ", ["Dossier choisi : "] = "Folder chosen: ",
  ["IMPORT PAR CAPTURES D'ÉCRAN"] = "IMPORT FROM SCREENSHOTS", ["Comment faire ?"] = "How to?",
  ["Dans le gestionnaire de fret, survole une caisse (infobulle visible) et prends une capture "] = "In the Freight Manager, hover a crate (tooltip visible) and take a screenshot ",
  ["avec la touche du jeu. L'app lit le nom, la qualité et la quantité."] = "with the game's key. The app reads the name, quality and quantity.",
  ["Dossier des captures…"] = "Screenshot folder…", ["Parcourir…"] = "Browse…",
  ["Choisis le dossier où sont tes captures d'écran (ex. StarCitizen\\LIVE\\screenshots)"] = "Choose the folder holding your screenshots (e.g. StarCitizen\\LIVE\\screenshots)",
  ["Dossier trouvé : "] = "Folder found: ",
  ["Pas trouvé : clique « Parcourir… », glisse le dossier dans la fenêtre, ou colle son chemin (Ctrl+V)."] = "Not found: click “Browse…”, drag the folder onto the window, or paste its path (Ctrl+V).",
  ["● Surveillance active — arrêter"] = "● Watching — stop", ["Surveiller mes captures"] = "Watch my screenshots",
  ["Lecture en cours…"] = "Reading…", ["Lire les anciennes"] = "Read existing",
  ["Capture ajoutée = envoyée à la Corbeille"] = "Added screenshot = sent to the Recycle Bin",
  [" caisse(s) lue(s) à valider"] = " crate(s) read to confirm", ["Ajouter les sûres"] = "Add the sure ones",
  [" caisse(s) ajoutée(s)"] = " crate(s) added", [" à vérifier (en orange)"] = " to check (in orange)",
  ["capture de "] = "screenshot from ", [" — clique « Voir »"] = " — click “View”", ["Voir"] = "View",
  ["Ajouté : "] = "Added: ", [" SCU de "] = " SCU of ",
  ["Orange = mal lu : « Voir » ouvre la capture, clic sur le nom = corriger. « SCU ? » = taille de la caisse."] = "Orange = badly read: “View” opens the screenshot, click the name = fix. “SCU ?” = crate size.",
  ["Ajouter au stock"] = "Add to stock", ["ex. Titanium, Quantainium…"] = "e.g. Titanium, Quantainium…",
  ["Quantité (SCU, ou unités pour un objet)"] = "Quantity (SCU, or units for an item)", ["ex. 12.5"] = "e.g. 12.5",
  ["Qualité (0 – 1000)"] = "Quality (0 – 1000)", ["ex. 700"] = "e.g. 700",
  ["Matériau inconnu des données (sera quand même ajouté)"] = "Material unknown to the data (will be added anyway)",
  ["Ajouter"] = "Add", [" de "] = " of ", ["Astuce : le fichier data/inventaire.lua peut aussi être modifié à la main."] = "Tip: the data/inventaire.lua file can also be edited by hand.",
  ["Filtrer…"] = "Filter…", ["Qualité"] = "Quality", ["Inventaire vide."] = "Inventory empty.", ["Total : %s SCU"] = "Total: %s SCU",
  ["Infobulle introuvable"] = "Tooltip not found",
  ["La lecture d'images utilise l'OCR de Windows : disponible seulement sous Windows."] = "Image reading uses Windows OCR: only available on Windows.",
  ["Lecture des captures existantes…"] = "Reading existing screenshots…", ["Surveillance des captures démarrée"] = "Screenshot watching started",
  ["Impossible de lancer PowerShell"] = "Cannot start PowerShell", ["Surveillance arrêtée"] = "Watching stopped",
  ["Raffinerie "] = "Refinery ", ["Raffinerie : tableau illisible"] = "Refinery: unreadable table",
  ["ERREUR : la lecture n'a pas démarré (PowerShell). Note le message et écris-moi."] = "ERROR: reading did not start (PowerShell).",
  ["Lecture des captures… %d image(s) lue(s)"] = "Reading screenshots… %d image(s) read",
  ["Aucune image lue dans ce dossier."] = "No image read in this folder.",
  ["ERREUR : %d image(s) n'ont pas pu être lues par l'OCR de Windows. Détail : %s"] = "ERROR: %d image(s) could not be read by Windows OCR. Details: %s",
  ["ERREUR : %d image(s) lue(s), mais aucune infobulle de caisse reconnue. Vérifie que l'infobulle "] = "ERROR: %d image(s) read, but no crate tooltip recognized. Check that the tooltip ",
  ["(nom, Capacity, quantité) est bien visible sur la capture."] = "(name, Capacity, quantity) is visible on the screenshot.",
  ["Terminé : %d image(s) lue(s), %d caisse(s) reconnue(s)%s — à valider ci-dessous."] = "Done: %d image(s) read, %d crate(s) recognized%s — confirm below.",
  [" écran(s) de raffinerie (voir « Mes raffinages »)"] = " refinery screen(s) (see “My refining”)",
  ["préparation (%d minerais)"] = "setup (%d ores)", ["commande %s (%d matériaux%s)"] = "order %s (%d materials%s)",
  [", rendement mesuré "] = ", measured yield ",

  -- lieux / minerais / file / raffineries
  ["Ceinture"] = "Belt", ["Lune"] = "Moon", ["Planète"] = "Planet", ["Grotte"] = "Cave", ["Amas"] = "Cluster",
  ["Lagrange"] = "Lagrange", ["Spécial"] = "Special", ["Événement"] = "Event", ["Lieux de minage"] = "Mining locations",
  ["Tous"] = "All", ["Système : "] = "System: ", ["Lieu ou minerai…"] = "Location or ore…", ["Lieu"] = "Location",
  ["Système"] = "System", ["Type"] = "Type", ["Min."] = "Min.", ["Minage en véhicule (ROC)"] = "Vehicle mining (ROC)",
  ["Guide du lieu"] = "Location guide", ["Sélectionne un lieu."] = "Select a location.",
  ["Note : une signature de 2 000 au scanner = salvage (épave ou débris), pas du minage. Non affichée ici."] = "Note: a 2,000 signature on the scanner = salvage (wreck or debris), not mining. Not shown here.",
  [" type"] = " type", [" de roche"] = " of rock", ["Roche"] = "Rock", ["Part"] = "Share", ["Signature"] = "Signature",
  ["Aucune donnée de gisement pour ce lieu (fais Mettre à jour pour les obtenir)."] = "No deposit data for this location (run Update to get it).",
  ["Part = proportion des roches de ce type à cet endroit. Amas = chance qu'elles soient regroupées · nombre "] = "Share = proportion of rocks of this type at this place. Cluster = chance they are grouped · number ",
  ["de roches par amas. Les colonnes ×N donnent la signature affichée au scanner pour N roches groupées : "] = "of rocks per cluster. The ×N columns give the scanner signature for N grouped rocks: ",
  ["pratique pour reconnaître le minerai avant même d'approcher. Clique une roche pour sa fiche."] = "handy to recognize the ore before getting close. Click a rock for its page.",
  ["Commun"] = "Common", ["Peu commun"] = "Uncommon", ["Rare"] = "Rare", ["Épique"] = "Epic", ["Légendaire"] = "Legendary",
  ["Minerais minables"] = "Mineable ores", ["Rechercher un minerai…"] = "Search an ore…", ["Minerai"] = "Ore",
  ["Rareté"] = "Rarity", ["Instabilité"] = "Instability", ["Résistance"] = "Resistance", ["Densité"] = "Density", ["Fiche"] = "Details",
  ["Sélectionne un minerai pour voir où le trouver\net où le raffiner."] = "Select an ore to see where to find it\nand where to refine it.",
  ["Fenêtre optimale"] = "Optimal window", ["Signature scan"] = "Scan signature", ["Mult. explosion"] = "Explosion mult.",
  ["OÙ LE TROUVER"] = "WHERE TO FIND IT", ["Méthode"] = "Method", ["Probabilité"] = "Probability", ["Aucun lieu connu"] = "No known location",
  ["clique un lieu pour ouvrir son guide (signatures, bandes…)"] = "click a location to open its guide (signatures, bands…)",
  ["RAFFINERIES (BONUS DE RENDEMENT)"] = "REFINERIES (YIELD BONUS)", ["Raffinerie"] = "Refinery", ["Bonus"] = "Bonus",
  ["Aucune donnée de raffinerie"] = "No refinery data", ["File de fabrication"] = "Crafting queue",
  ["La file est vide.\nAjoute des plans depuis l'onglet Crafting\npour obtenir la liste de matériaux à miner."] = "The queue is empty.\nAdd blueprints from the Crafting tab\nto get the list of materials to mine.",
  ["Plan introuvable"] = "Blueprint not found", ["Vider la file"] = "Clear the queue",
  ["Tout fabriqué : retirer de l'inventaire"] = "All crafted: remove from inventory", ["Matériaux retirés, file vidée."] = "Materials removed, queue cleared.",
  ["Matériaux nécessaires"] = "Materials needed", ["Temps total de fabrication : "] = "Total crafting time: ",
  ["   ·   brut : "] = "   ·   raw: ", [" % (Route de minage)"] = " % (Mining route)",
  ["Planifier la route de minage  →"] = "Plan the mining route  →", ["Qualité min."] = "Min. quality", ["Alloué"] = "Allocated",
  ["À miner (brut)"] = "To mine (raw)", ["non raffiné"] = "not refined", ["env. "] = "approx. ", ["Rien à prévoir"] = "Nothing to plan",
  ["Bonus de rendement"] = "Yield bonus",
  ["Sélectionne une raffinerie.\nAstuce : la fiche d'un minerai (onglet Minerais)\nclasse les raffineries du meilleur au pire bonus."] = "Select a refinery.\nTip: an ore's page (Ores tab)\nranks refineries from best to worst bonus.",

  -- route de minage
  ["Lieu : auto (le plus efficace)"] = "Location: auto (most efficient)", [" (hors filtres)"] = " (outside filters)",
  ["Minerais à récolter"] = "Ores to gather", ["DEPUIS LA FILE DE CRAFT"] = "FROM THE CRAFT QUEUE",
  ["Rien ne manque dans la file (ou file vide)."] = "Nothing missing in the queue (or empty queue).", ["manque "] = "missing ",
  ["miner env. "] = "mine approx. ", [" brut"] = " raw", ["Non minable (objets) : "] = "Not mineable (items): ",
  ["AJOUTÉS À LA MAIN"] = "ADDED BY HAND", ["Ajouter un minerai…"] = "Add an ore…", ["MÉTHODES"] = "METHODS", ["SYSTÈMES"] = "SYSTEMS",
  ["PART MINIMALE DES ROCHES QUI CONTIENNENT LE MINERAI"] = "MINIMUM SHARE OF ROCKS CONTAINING THE ORE", ["Seuil : "] = "Threshold: ",
  ["ignore les lieux où le minerai est trop rare"] = "skips places where the ore is too rare", ["RAFFINAGE (PERTE ESTIMÉE)"] = "REFINING (ESTIMATED LOSS)",
  ["Rendement utilisé : %d %% du brut + bonus de la raffinerie, puis la marge, arrondi vers le haut. "] = "Yield used: %d %% of raw + refinery bonus, then the margin, rounded up. ",
  ["Calibre avec un vrai raffinage pour plus de précision."] = "Calibrate with a real refining job for more accuracy.",
  ["Mon raffinage :"] = "My refining:", ["brut"] = "raw", ["obtenu"] = "refined", ["Calibrer"] = "Calibrate", ["Rendement %s calibré : %d %%"] = "%s yield calibrated: %d %%",
  ["Revenir au rendement par défaut"] = "Back to default yield", ["Route théorique"] = "Theoretical route",
  ["Ajoute des plans dans la File de craft (ou des minerais à la main) : la route indiquera le plus petit "] = "Add blueprints to the Craft queue (or ores by hand): the route will show the smallest ",
  ["nombre de lieux où l'on trouve tous les minerais qui te manquent."] = "number of places where all the ores you are missing can be found.",
  ["%d arrêt%s pour %d minerai%s"] = "%d stop%s for %d ore%s", ["Solution minimale (recherche exhaustive)"] = "Minimal solution (exhaustive search)",
  ["Solution approchée (trop de combinaisons)"] = "Approximate solution (too many combinations)",
  ["Lieu imposé ignoré (exclu par les filtres) : "] = "Pinned location ignored (excluded by filters): ",
  ["Introuvable avec ces filtres : "] = "Not found with these filters: ", ["→ saut vers "] = "→ jump to ",
  ["voir le guide ›"] = "see the guide ›", ["dans les roches de "] = "in rocks of ", ["aussi présent : "] = "also present: ",
  ["Ordre suggéré par système puis type de lieu (les données ne donnent pas les distances). "] = "Suggested order by system then location type (the data has no distances). ",
  ["Le % = part des roches de ce lieu (et de cette méthode) qui contiennent le minerai : voir l'onglet Lieux pour les signatures à repérer au scanner."] =
    "The % = share of the rocks at this place (and with this method) that contain the ore: see the Locations tab for the signatures to spot on the scanner.",
  ["très lent"] = "very slow", ["élevé"] = "high", ["très rapide"] = "very fast", ["lent"] = "slow", ["rapide"] = "fast",
  ["moyen"] = "medium", ["faible"] = "low", ["bas"] = "low", ["À pied"] = "On foot", ["Français"] = "Français", ["Marge de sécurité : aucune"] = "Safety margin: none",
  ["Marge de sécurité : +10 %"] = "Safety margin: +10 %", ["Marge de sécurité : +20 %"] = "Safety margin: +20 %",
  ["Marge de sécurité : +30 %"] = "Safety margin: +30 %", ["Marge de sécurité : +50 %"] = "Safety margin: +50 %",
  ["Marge de sécurité : le double"] = "Safety margin: double", ["%s · %d %% · %s · coût %s%s"] = "%s · %d %% · %s · cost %s%s",
  [" (calibré)"] = " (calibrated)", ["Meilleure raffinerie pour chaque minerai"] = "Best refinery for each ore",
  ["Sans bonus de raffinerie"] = "No refinery bonus",

  -- synchro Game.log
  ["%s : %d fichier(s) lus, %d plan(s) reconnu(s), dont %d nouveau(x)%s."] = "%s: %d file(s) read, %d blueprint(s) recognized, %d new%s.",
  [" nom(s) non reconnu(s)"] = " unrecognized name(s)", ["Indique le dossier LIVE de Star Citizen."] = "Enter the Star Citizen LIVE folder.",
  ["Aucun fichier lu : vérifie le chemin ("] = "No file read: check the path (", ["Scan de "] = "Scan of ",
  ["Dossier logbackups"] = "logbackups folder", ["Fichier "] = "File ",
  ["Synchroniser mes plans depuis le jeu"] = "Sync my blueprints from the game",
  ["Star Citizen écrit chaque plan reçu dans Game.log (notification « Received Blueprint »). "] = "Star Citizen writes every blueprint received to Game.log (“Received Blueprint” notification). ",
  ["L'app lit seulement ce fichier texte et ses copies dans logbackups : le jeu n'est jamais modifié."] = "The app only reads this text file and its copies in logbackups: the game is never modified.",
  ["DOSSIER DU JEU (LIVE)"] = "GAME FOLDER (LIVE)", [" installation(s) trouvée(s). Clique celle à utiliser."] = " installation(s) found. Click the one to use.",
  ["Pas trouvé automatiquement. Dans le RSI Launcher : Paramètres › Games, le chemin de la bibliothèque "] = "Not found automatically. In the RSI Launcher: Settings › Games, the library path ",
  ["est indiqué (et cliquable). Colle ici le dossier …\\StarCitizen\\LIVE, ou glisse-le sur cette fenêtre."] = "is shown (and clickable). Paste the …\\StarCitizen\\LIVE folder here, or drag it onto this window.",
  ["  (pas encore de Game.log)"] = "  (no Game.log yet)", ["Lire Game.log + logbackups"] = "Read Game.log + logbackups",
  ["Ajouter les plans de départ ("] = "Add starter blueprints (",
  [" plans de départ marqués (P4-AR, S-38, chargeurs, Field Recon Suit)."] = " starter blueprints marked (P4-AR, S-38, magazines, Field Recon Suit).",
  ["…ou glisse ici Game.log, des fichiers .log ou le dossier logbackups (ou LIVE)"] = "…or drag Game.log, .log files or the logbackups (or LIVE) folder here",
  ["● Surveillance active : nouveaux plans ajoutés automatiquement"] = "● Watching: new blueprints added automatically",
  ["○ Surveiller Game.log pendant que je joue"] = "○ Watch Game.log while I play", ["Surveillance de "] = "Watching ",
  ["/Game.log démarrée."] = "/Game.log started.", ["Game.log introuvable dans ce dossier."] = "Game.log not found in this folder.",
  ["Plans possédés au total : %d"] = "Owned blueprints in total: %d",
  ["Les données de crafting ne sont pas chargées : fais d'abord la mise à jour des données (bouton Mettre à jour), puis relis le log."] = "Crafting data is not loaded: run the data update first (Update button), then read the log again.",
  ["Aucune notification « Received Blueprint » dans ces fichiers (%d notifications lues). Le jeu écrit seulement les plans reçus pendant les sessions encore présentes dans Game.log et logbackups."] = "No “Received Blueprint” notification in these files (%d notifications read). The game only logs blueprints received during sessions still present in Game.log and logbackups.",
  ["Diagnostic copié : colle-le (Ctrl+V) dans un message à Viperhill."] = "Diagnostic copied: paste it (Ctrl+V) in a message to Viperhill.",
  ["Copier le diagnostic"] = "Copy diagnostic",
  [" prêt(s)"] = " ready",
  ["Clique une mission pour voir le détail"] = "Click a mission for details",
  ["Donneur"] = "Contractor",
  ["Faction (réputation)"] = "Faction (reputation)",
  ["Systèmes"] = "Systems",
  ["Rang minimum"] = "Minimum rank",
  ["Récompense"] = "Reward",
  ["Mise de départ"] = "Buy-in",
  ["Quand le plan est donné"] = "When the blueprint is given",
  ["à l'acceptation du contrat"] = "when you accept the contract",
  ["à la réussite du contrat"] = "when you complete the contract",
  ["Chance d'obtenir un plan"] = "Chance of getting a blueprint",
  ["partageable en groupe"] = "shareable with a party",
  ["une seule fois"] = "one time only",
  ["illégal"] = "illegal",
  ["À savoir"] = "Good to know",
  ["MÊME TIRAGE QUE CE PLAN (%d)"] = "SAME DRAW AS THIS BLUEPRINT (%d)",
  ["PLANS QUE CETTE MISSION PEUT DONNER (%d)"] = "BLUEPRINTS THIS MISSION CAN GIVE (%d)",
  ["tu en as %d / %d"] = "you have %d / %d",
  ["Autres tirages de cette mission : %d plans"] = "Other draws of this mission: %d blueprints",
  ["Clique « UPDATE » pour voir exactement quels plans sortent du même tirage."] = "Click “UPDATE” to see exactly which blueprints come from the same draw.",
  ["Clique un plan pour l'ouvrir."] = "Click a blueprint to open it.",
  ["L'app vérifie au démarrage s'il y a une nouvelle version et ouvre une fenêtre avec les étapes. Pour vérifier toi-même : bouton ⚙ en haut, puis « Vérifier les mises à jour »."] = "At startup the app checks for a new version and opens a window with the steps. To check yourself: ⚙ button at the top, then “Check for updates”.",
  ["Version de l'app"] = "App version",
  ["Vérifier les mises à jour"] = "Check for updates",
  ["Vérification…"] = "Checking…",
  ["⬆ Installer la "] = "⬆ Install ",
  ["Tu as la dernière version (v%s)."] = "You have the latest version (v%s).",
  ["Impossible de vérifier : vérifie ta connexion Internet."] = "Could not check: check your Internet connection.",
  ["Objectif 1 : signer l'app (10 $ US / mois) pour enlever l'avertissement de Windows au téléchargement."] = "Goal 1: sign the app (US$10 / month) to remove the Windows warning on download.",
  ["M'offrir un café"] = "Buy me a coffee",
  ["Le scanner lit en direct le nombre affiché par le scanner de minage du jeu et te dit ce que c'est (ex. « 7 080 → 2 × Beryl »). Le résultat s'affiche dans l'onglet « SCANNER » et, si tu veux, dans un petit encadré au-dessus du jeu (overlay)."] = "The scanner reads the number shown by the game's mining scanner live and tells you what it is (e.g. “7 080 → 2 × Beryl”). The result shows in the “SCANNER” tab and, if you want, in a small box on top of the game (overlay).",
  ["Avant de commencer"] = "Before you start",
  ["Dans les options graphiques du jeu, mets le mode d'affichage sur « Borderless » (fenêtré sans bordure). En plein écran, Windows ne laisse ni lire l'écran ni afficher l'overlay."] = "In the game's graphics options, set the display mode to “Borderless”. In fullscreen, Windows lets neither the screen be read nor the overlay be shown.",
  ["Lance le jeu, puis ouvre l'onglet « SCANNER » de l'app."] = "Start the game, then open the app's “SCANNER” tab.",
  ["Utiliser le scanner"] = "Using the scanner",
  ["Clique « Zone du scanner (conseillé) » : l'app trouve la fenêtre de Star Citizen (même sur un 2e écran) et lit la zone au-dessus du réticule, là où la signature s'affiche."] = "Click “Scanner area (recommended)”: the app finds the Star Citizen window (even on a 2nd screen) and reads the area above the crosshair, where the signature shows.",
  ["Choisis où tu mines. Avec une route de minage en place, l'app prend ses arrêts toute seule."] = "Choose where you are mining. With a mining route set up, the app uses its stops automatically.",
  ["Clique « Démarrer la lecture en direct », retourne dans le jeu et scanne."] = "Click “Start live reading”, go back to the game and scan.",
  ["« ★ à miner » = la roche contient un minerai de ta route (il te manque pour ta file de craft)."] = "“★ to mine” = the rock contains an ore from your route (you need it for your craft queue).",
  ["Plusieurs possibilités ? Les plus probables au lieu choisi sont en premier. Un multiple de 2 000 = épave ou débris (salvage)."] = "Several possibilities? The most likely at the chosen location come first. A multiple of 2 000 = wreck or debris (salvage).",
  ["Si la lecture se trompe"] = "If the reading is wrong",
  ["Regarde « Ce que l'app voit » : les chiffres doivent être noirs et nets sur fond blanc. Sinon, change le contraste, ou dessine ta zone avec « Dessiner la zone… » (ouvre le scanner dans le jeu : la photo est prise 5 s après le clic)."] = "Look at “What the app sees”: the digits must be black and sharp on a white background. If not, change the contrast, or draw your area with “Draw the area…” (open the scanner in game: the picture is taken 5 s after the click).",
  ["L'app lit seulement les pixels de l'écran avec la reconnaissance de texte de Windows : rien n'est envoyé au jeu et sa mémoire n'est jamais lue."] = "The app only reads the screen pixels with Windows text recognition: nothing is sent to the game and its memory is never read.",
  ["Écran "] = "Screen ",
  ["Si le jeu n'est pas trouvé : "] = "If the game isn't found: ",
  ["Zone placée sur la fenêtre de Star Citizen. Clique « Démarrer la lecture en direct »."] = "Area placed on the Star Citizen window. Click “Start live reading”.",
  ["Star Citizen introuvable : zone placée sur l'écran choisi. Lance le jeu ou choisis l'écran, puis recommence."] = "Star Citizen not found: area placed on the chosen screen. Start the game or choose the screen, then try again.",
  ["HUD de Star Citizen (conseillé)"] = "Star Citizen HUD (recommended)",
  ["À côté du nombre"] = "Next to the number",
  ["Zone du scanner (conseillé)"] = "Scanner area (recommended)",
  ["Dessiner la zone…"] = "Draw the area…",
  ["Les signatures suivent les roches à l'écran : une grande zone au centre les attrape toutes. Pour dessiner ta zone, ouvre le scanner dans le jeu : la photo est prise 5 s après le clic."] = "Signatures follow the rocks on screen: a large area in the centre catches them all. To draw your own area, open the scanner in game: the picture is taken 5 s after the click.",
  ["Zone : position de la signature du scanner. Clique « Démarrer la lecture en direct »."] = "Area: where the scanner shows the signature. Click “Start live reading”.",
  ["La signature s'affiche toujours au même endroit, au-dessus du réticule : le bouton conseillé prend cette zone. Sinon, dessine la tienne (ouvre le scanner dans le jeu : la photo est prise 5 s après le clic)."] = "The signature always shows in the same place, above the crosshair: the recommended button uses that area. Otherwise, draw your own (open the scanner in game: the picture is taken 5 s after the click).",
  ["Route de minage : "] = "Mining route: ",
  [" arrêt(s)"] = " stop(s)",
  ["Route · "] = "Route · ",
  ["à miner"] = "to mine",
  ["Astuce : avec une route de minage, l'app prend ses lieux toute seule."] = "Tip: with a mining route, the app uses its locations automatically.",
  ["Méthode : "] = "Method: ",
  ["Annuler"] = "Cancel",
  ["Capture de l'écran illisible"] = "Screen capture unreadable",
  ["Choisis d'abord la zone à lire."] = "Choose the area to read first.",
  ["Dessine un rectangle autour du nombre de signature."] = "Draw a rectangle around the signature number.",
  ["La capture de l'écran n'a pas répondu"] = "The screen capture did not respond",
  ["Le scanner utilise l'OCR de Windows : disponible seulement sous Windows."] = "The scanner uses Windows OCR: available on Windows only.",
  ["Lecture arrêtée"] = "Reading stopped",
  ["Lecture en direct démarrée"] = "Live reading started",
  ["Épave / débris (salvage)"] = "Wreck / debris (salvage)",
  ["1. Clique « Capturer l'écran et dessiner la zone » pendant que le scanner du jeu affiche une signature, puis entoure le nombre. "] = "1. Click “Capture the screen and draw the area” while the game scanner shows a signature, then draw around the number. ",
  ["1. Zone à lire"] = "1. Area to read",
  ["2. Choisis le lieu où tu mines. 3. Clique « Démarrer la lecture en direct » et retourne dans le jeu."] = "2. Choose where you are mining. 3. Click “Start live reading” and go back to the game.",
  ["2. Où tu mines"] = "2. Where you mine",
  ["3. Lecture"] = "3. Reading",
  ["4. Affichage"] = "4. Display",
  ["Astuce : ouvre le scanner dans le jeu avant de capturer, pour voir où le nombre s'affiche. Garde une marge autour du nombre."] = "Tip: open the scanner in game before capturing, to see where the number shows. Leave a margin around the number.",
  ["Au-dessus de la zone"] = "Above the area",
  ["À droite de la zone"] = "Right of the area",
  ["Aucune roche connue avec cette signature ici. Vérifie le lieu et la méthode."] = "No known rock with this signature here. Check the location and the method.",
  ["Aucune zone choisie"] = "No area chosen",
  ["Capturer l'écran et dessiner la zone"] = "Capture the screen and draw the area",
  ["Capture…"] = "Capturing…",
  ["Ce que l'app voit"] = "What the app sees",
  ["Contraste : bas"] = "Contrast: low",
  ["Contraste : haut"] = "Contrast: high",
  ["Contraste : moyen"] = "Contrast: medium",
  ["Contraste : très haut"] = "Contrast: very high",
  ["Dessine un rectangle autour du nombre de signature"] = "Draw a rectangle around the signature number",
  ["L'app lit en direct le nombre affiché par le scanner du jeu et te dit ce que c'est : « 7 080 → 2 × Beryl ». "] = "The app reads the number shown by the game scanner live and tells you what it is: “7 080 → 2 × Beryl”. ",
  ["Le jeu doit être en mode « Fenêtré sans bordure » (Borderless) : en plein écran, Windows ne laisse ni lire l'écran ni afficher l'overlay."] = "The game must be in “Borderless” window mode: in fullscreen, Windows lets neither the screen be read nor the overlay be shown.",
  ["Le résultat s'affiche aussi toujours ici, à droite."] = "The result is also always shown here, on the right.",
  ["Lecture : 1 fois / s"] = "Reading: once / s",
  ["Lecture : 2 fois / s"] = "Reading: twice / s",
  ["Lecture : toutes les 2 s"] = "Reading: every 2 s",
  ["Lecture en "] = "Read in ",
  ["Ouvre le scanner dans le jeu : l'app prend la photo 5 s après le clic."] = "Open the scanner in game: the app takes the picture 5 s after the click.",
  ["Overlay au-dessus du jeu"] = "Overlay on top of the game",
  ["Retourne dans le jeu : capture dans %d s…"] = "Go back to the game: capture in %d s…",
  ["Résultat en direct"] = "Live result",
  ["Scanner de signatures"] = "Signature scanner",
  ["Seulement les pixels de l'écran : rien n'est envoyé au jeu."] = "Only the screen pixels: nothing is sent to the game.",
  ["Sous la zone"] = "Below the area",
  ["Texte : grand"] = "Text: large",
  ["Texte : moyen"] = "Text: medium",
  ["Texte : petit"] = "Text: small",
  ["Texte : très grand"] = "Text: very large",
  ["Texte clair sur fond sombre"] = "Light text on dark background",
  ["Texte foncé sur fond clair"] = "Dark text on light background",
  ["Texte lu : "] = "Text read: ",
  ["Tous les lieux"] = "All locations",
  ["Zone : "] = "Area: ",
  ["Zone enregistrée. Clique « Démarrer la lecture en direct »."] = "Area saved. Click “Start live reading”.",
  ["■  Arrêter la lecture"] = "■  Stop reading",
  ["▶  Démarrer la lecture en direct"] = "▶  Start live reading",
  ["ou "] = "or ",
  ["Scanner"] = "Scanner",
  ["⬆ Nouvelle version "] = "⬆ New version ",
  ["Nouvelle version disponible"] = "New version available",
  ["Versecraft %s est disponible (tu as la v%s)."] = "Versecraft %s is available (you have v%s).",
  ["Ouvrir la page de téléchargement"] = "Open the download page",
  ["Ignorer cette version"] = "Skip this version",
  ["Plus tard"] = "Later",
  ["Clique « Ouvrir la page de téléchargement » ci-dessous, télécharge %s et fais « Extraire tout » dans un dossier temporaire."] = "Click “Open the download page” below, download %s and “Extract all” to a temporary folder.",
  ["Lance Versecraft.exe : %s s'affiche en haut à gauche."] = "Run Versecraft.exe: %s shows at the top left.",
  ["Installer une nouvelle version de l'app"] = "Installing a new version of the app",
  ["Ferme Versecraft."] = "Close Versecraft.",
  ["Télécharge le nouveau Versecraft-vX.XX.zip sur la page GitHub de Viperhill (Releases) et fais « Extraire tout » dans un dossier temporaire."] = "Download the new Versecraft-vX.XX.zip from Viperhill's GitHub page (Releases) and “Extract all” to a temporary folder.",
  ["Copie tous les fichiers extraits dans ton dossier actuel de l'app et choisis « Remplacer les fichiers dans la destination »."] = "Copy all the extracted files into your current app folder and choose “Replace the files in the destination”.",
  ["Lance Versecraft.exe : la nouvelle version s'affiche en haut à gauche (ex. v0.56)."] = "Run Versecraft.exe: the new version shows at the top left (e.g. v0.56).",
  ["Clique « METTRE À JOUR » une fois : une nouvelle version lit parfois de nouvelles informations dans le jeu."] = "Click “UPDATE” once: a new version sometimes reads new information from the game.",
  ["Ne supprime jamais le dossier « data » : il contient ton inventaire, ta file, tes plans, ton hangar et tes réglages (langue, dossiers). Le zip n'en contient pas, il n'est donc jamais écrasé. Par prudence, tu peux en faire une copie avant."] = "Never delete the “data” folder: it holds your inventory, queue, blueprints, hangar and settings (language, folders). The zip doesn't contain one, so it is never overwritten. To be safe, you can copy it first.",
  ["Après un patch du jeu"] = "After a game patch",
  ["Pas besoin de nouvelle version de l'app : clique « METTRE À JOUR » (ou F5). L'app relit les fichiers du jeu et se met à jour toute seule."] = "No new app version needed: click “UPDATE” (or F5). The app reads the game files again and updates itself.",
  ["Préparation"] = "Setup",
  ["Lancée → commande"] = "Started → order",
  ["Pas encore lancée. Après « Process » au jeu, clique « Lancée → commande », ou prends une capture de l'onglet des commandes (temps restant)."] = "Not started yet. After “Process” in game, click “Started → order”, or take a screenshot of the work orders tab (time left).",
  ["Q%s  brut %s → env. %s SCU"] = "Q%s  raw %s → est. %s SCU",
  ["env. "] = "est. ",
  ["Commande créée avec les quantités estimées. Une capture de l'onglet des commandes donnera les vraies valeurs."] = "Order created with estimated amounts. A screenshot of the work orders tab will give the real values.",
  ["Terminé : %d image(s) lue(s), %d écran(s) de raffinerie : voir « Mes raffinages » à droite."] = "Done: %d image(s) read, %d refinery screen(s): see “My refining” on the right.",
  ["Aucune commande de raffinage. Prends une capture de l'écran REFINEMENT CENTER (onglet des commandes) "] = "No refining order. Take a screenshot of the REFINEMENT CENTER screen (work orders tab) ",
  ["pendant que la surveillance des captures est active : la commande apparaît ici."] = "while screenshot watching is on: the order appears here.",
  ["BP :"] = "BP:", ["Stock :"] = "Stock:", ["possédé"] = "owned", ["obtenable par mission"] = "from a mission",
  ["aucune source connue"] = "no known source", ["prêt"] = "ready", ["partiel"] = "partial", ["manque"] = "missing",
  ["Noms non reconnus : clique un nom pour le chercher et cocher les bons plans (il disparaît ensuite). ✕ = ignorer."] = "Unrecognized names: click a name to search it and tick the right blueprints (it then disappears). ✕ = ignore.",
  ["Game.log introuvable dans "] = "Game.log not found in ", ["emplacement courant"] = "usual location",

  -- Aaron Halo
  ["ENTRER DANS LES BANDES DE L'AARON HALO"] = "ENTERING THE AARON HALO BANDS",
  ["le contenu vient de SCMDB, la position des bandes de CaptSheppard (3.19.1)"] = "contents from the game data, band positions from CaptSheppard (3.19.1)",
  ["Départ : "] = "Start: ", ["raffinerie → destination"] = "refinery → destination", ["destination → raffinerie"] = "destination → refinery",
  ["Sens : "] = "Direction: ", ["Depuis → vers "] = "From → to ", ["Quantum vers"] = "Quantum to", ["Bande "] = "Band ",
  ["Ex. : depuis %s, quantum vers %s et sortir à %s km restants = bande %d"] = "E.g.: from %s, quantum to %s and drop out with %s km left = band %d",
  ["Matériaux insuffisants"] = "Not enough materials",
  -- vaisseaux (configurateur)
  ["Vaisseaux"] = "Ships", ["Véhicules au sol"] = "Ground vehicles", ["Vaisseau"] = "Ship", ["Rôle"] = "Role",
  ["Rechercher un vaisseau…"] = "Search a ship…", ["Configurateur"] = "Configurator",
  ["Choisis un vaisseau à gauche pour voir son équipement,\nremplacer des composants et envoyer les plans au crafting."] =
    "Pick a ship on the left to see its loadout,\nswap components and send the blueprints to crafting.",
  ["Armes du pilote"] = "Pilot weapons", ["Tourelles (équipage)"] = "Turrets (crew)", ["Missiles"] = "Missiles",
  ["Boucliers"] = "Shields", ["Générateur"] = "Power plant", ["Refroidisseurs"] = "Coolers", ["Moteur quantique"] = "Quantum drive",
  ["Radar"] = "Radar", ["Minage et utilitaires"] = "Mining and utility", ["Contre-mesures"] = "Countermeasures",
  ["Arme"] = "Weapon", ["Laser de minage"] = "Mining laser", ["Missile"] = "Missile", ["Bouclier"] = "Shield",
  ["Refroidisseur"] = "Cooler", ["Rayon tracteur"] = "Tractor beam", ["Tête de récupération"] = "Salvage head",
  ["Module de minage"] = "Mining module",
  ["physique"] = "physical", ["énergie"] = "energy", ["distorsion"] = "distortion", ["thermique"] = "thermal",
  ["biochimique"] = "biochemical", ["étourdissant"] = "stun",
  ["Infrarouge"] = "Infrared", ["Électromagnétique"] = "Electromagnetic", ["Section transversale"] = "Cross-section",
  ["✓ Plan"] = "✓ Blueprint", ["Achat"] = "Buy", [" DPS"] = " DPS", [" par coup"] = " per shot", [" dégâts"] = " damage",
  [" PV"] = " HP", [" PV/s"] = " HP/s", [" segments"] = " segments", [" refroid."] = " cooling", ["préparation "] = "spool ",
  ["sensibilité "] = "sensitivity ", [" énergie"] = " power", ["DPS pilote"] = "Pilot DPS", ["équipage "] = "crew ",
  ["par salve "] = "per volley ", [" missile(s)"] = " missile(s)", ["Énergie"] = "Power", ["demande max "] = "max demand ",
  ["Refroidissement"] = "Cooling", ["Quantique"] = "Quantum", ["SCM / boost / NAV"] = "SCM / boost / NAV",
  ["Tangage / lacet / roulis"] = "Pitch / yaw / roll", ["boost "] = "boost ", ["Blindage"] = "Armor",
  ["physique "] = "physical ", [" · énergie "] = " · energy ", ["modifié"] = "changed",
  ["Envoyer au crafting ("] = "Send to crafting (", ["Réinitialiser"] = "Reset", ["Nom de la configuration"] = "Configuration name",
  ["Enregistrer"] = "Save", ["Configuration enregistrée : "] = "Configuration saved: ", ["Configuration chargée : "] = "Configuration loaded: ",
  ["Envoyé : "] = "Sent: ", [" plan(s). À acheter (pas de plan) : "] = " blueprint(s). To buy (no blueprint): ",
  ["Envoyé à la file de craft : "] = "Sent to the craft queue: ",
  ["Clique un composant pour le remplacer. « Plan » = fabricable (onglet Crafting), « Achat » = pas de plan dans le jeu."] =
    "Click a component to swap it. “Blueprint” = craftable (Crafting tab), “Buy” = no blueprint in the game.",
  ["Choisir un composant"] = "Choose a component", ["Emplacement : "] = "Slot: ", [" emplacements"] = " slots",
  ["Composant"] = "Component", ["Fabricant"] = "Manufacturer", ["Dégâts"] = "Damage", ["Segments"] = "Segments",
  ["Refroid."] = "Cooling", ["Sensibilité"] = "Sensitivity", ["Détails"] = "Details",
  ["Aucun composant compatible"] = "No compatible component", ["Remettre l'original"] = "Restore original",
  ["Vaisseaux (configurateur)"] = "Ships (configurator)", ["Configurer un vaisseau"] = "Configure a ship",
  ["Ouvre « VAISSEAUX » et choisis un vaisseau (ou un véhicule au sol) dans la liste."] =
    "Open “SHIPS” and pick a ship (or a ground vehicle) in the list.",
  ["L'équipement d'origine s'affiche par catégorie, avec les totaux en haut : DPS, missiles, bouclier, énergie, refroidissement, quantique, vitesses et blindage."] =
    "The stock loadout is shown by category, with the totals at the top: DPS, missiles, shield, power, cooling, quantum, speeds and armor.",
  ["Clique un composant pour le remplacer : la liste montre les composants compatibles (même type, même taille), du meilleur au moins bon."] =
    "Click a component to swap it: the list shows the compatible components (same type, same size), from best to worst.",
  ["« ✓ Plan » = tu as le plan, « Plan » = on peut le fabriquer, « Achat » = aucun plan dans le jeu."] =
    "“✓ Blueprint” = you own the blueprint, “Blueprint” = it can be crafted, “Buy” = no blueprint in the game.",
  ["Envoyer au crafting"] = "Send to crafting",
  ["« Envoyer au crafting » ajoute à la file de craft le plan de chaque composant que tu as changé ou dont tu as choisi la qualité (ceux d'origine, tu les as déjà avec le vaisseau). La qualité choisie devient la qualité minimale des matériaux dans la file et la route de minage."] =
    "“Send to crafting” adds to the craft queue the blueprint of every component you changed or set a quality for (you already have the stock ones with the ship). The chosen quality becomes the minimum material quality in the queue and the mining route.",
  ["Le bouton « Q 500 » d'un composant fabricable ouvre le choix des qualités : un curseur par matériau de la recette (ou MIN, 500, 700, 900, MAX), avec l'effet sur les stats. Les totaux du vaisseau en tiennent compte."] =
    "The “Q 500” button of a craftable component opens the quality choice: one slider per recipe material (or MIN, 500, 700, 900, MAX), with the effect on the stats. The ship totals take it into account.",
  ["Q 500"] = "Q 500", ["Q "] = "Q ", ["Qualité des matériaux"] = "Material quality",
  ["MIN = qualité minimale de la recette"] = "MIN = the recipe's minimum quality", ["VALEURS EFFECTIVES"] = "EFFECTIVE VALUES",
  ["Intégrité (PV)"] = "Integrity (HP)", ["Bouclier (PV)"] = "Shield (HP)", ["Dégâts par coup"] = "Damage per shot",
  ["Énergie produite (segments)"] = "Power output (segments)", ["Vitesse quantique (km/s)"] = "Quantum speed (km/s)",
  ["Consommation (mSCU/Gm)"] = "Consumption (mSCU/Gm)", ["Valeurs de base (Q 500)"] = "Base values (Q 500)",
  ["  ·  min Q "] = "  ·  min Q ",

  ["Acheter au lieu de fabriquer : le panier"] = "Buy instead of crafting: the cart",
  ["Le bouton « Plan » d'un composant fabricable bascule en « Acheter » (clique encore pour revenir à la fabrication). Les composants sans plan dans le jeu sont toujours à acheter."] =
    "The “Blueprint” button of a craftable component switches to “Buy” (click again to go back to crafting). Components with no blueprint in the game are always bought.",
  ["« Panier » liste ce qu'il faut acheter, groupé par boutique, avec le prix, le lieu et l'itinéraire. L'app choisit les boutiques pour faire le moins d'arrêts possible ; clique un article pour passer à une autre boutique."] =
    "“Cart” lists what to buy, grouped by shop, with the price, the location and the route. The app picks shops to make as few stops as possible; click an item to switch to another shop.",
  ["Les prix et les boutiques viennent de la communauté UEX (uexcorp.space), téléchargés à chaque « Mettre à jour » (Internet requis). Ils peuvent différer un peu du jeu."] =
    "Prices and shops come from the UEX community (uexcorp.space), downloaded on every “Update” (Internet required). They may differ a little from the game.",
  ["Acheter"] = "Buy", ["Panier"] = "Cart", ["Panier ("] = "Cart (",
  ["Clique un article pour changer de boutique (les prix les plus bas d'abord)."] = "Click an item to change shop (lowest prices first).",
  ["Les prix des boutiques ne sont pas encore téléchargés. Fais « Mettre à jour » (Internet requis) : l'app récupère les prix de la communauté UEX."] =
    "Shop prices are not downloaded yet. Run “Update” (Internet required): the app fetches the UEX community prices.",
  [" aUEC l'unité"] = " aUEC each", ["boutique "] = "shop ", ["il y a %s"] = "%s ago", [" j"] = " d",
  ["INTROUVABLE EN BOUTIQUE (UEX)"] = "NOT FOUND IN SHOPS (UEX)", ["Itinéraire : "] = "Route: ", [" boutique(s) · "] = " shop(s) · ",
  [" arrêt(s)"] = " stop(s)", [" article(s) · total"] = " item(s) · total",
  ["Prix de la communauté UEX (uexcorp.space), téléchargés "] = "Prices from the UEX community (uexcorp.space), downloaded ",
  ["Au sol"] = "Ground", ["Vaisseau"] = "Ship", ["Dégâts"] = "Damage", ["Défense"] = "Defense",
  ["Σ dégâts par salve"] = "Σ alpha damage", ["DPS en rafale"] = "Burst DPS", ["SOURCE"] = "SOURCE", ["Σ SALVE"] = "Σ ALPHA",
  ["Pilote"] = "Pilot", ["Tourelles habitées"] = "Manned turrets", ["Tourelles téléguidées"] = "Remote turrets", ["PDC"] = "PDC",
  ["dégâts des missiles"] = "missile damage", ["PV du bouclier"] = "shield HP", ["régénération PV/s"] = "regen HP/s",
  ["Résistance"] = "Resistance", ["Absorption"] = "Absorption", ["Déflexion"] = "Deflection",
  ["Réduction des dégâts"] = "Damage reduction", ["Contre-mesures"] = "Countermeasures", ["phys. "] = "phys. ",
  ["  én. "] = "  en. ", ["  dist. "] = "  dist. ", ["leurres "] = "decoys ", ["  ·  bruit "] = "  ·  noise ",
  ["Énergie et signatures"] = "Power and signatures", ["Production : "] = "Output: ",
  ["Propulseurs"] = "Thrusters", ["Support de vie"] = "Life support", ["Récupération"] = "Salvage", ["Armes"] = "Weapons",
  ["Demande des composants en marche, en segments d'énergie."] = "Demand of the running components, in power segments.",
  ["Vol et quantique"] = "Flight and quantum", ["tangage °/s"] = "pitch °/s", ["lacet °/s"] = "yaw °/s", ["roulis °/s"] = "roll °/s",
  ["SCM / boost"] = "SCM / boost", [" arrière)"] = " back)", ["Hydrogène"] = "Hydrogen", ["Carburant quantique"] = "Quantum fuel",
  ["▲ Cartes"] = "▲ Cards", ["▼ Cartes"] = "▼ Cards", ["Signature"] = "Signature", ["Balistique"] = "Ballistic", ["Laser"] = "Laser", ["Distorsion"] = "Distortion",
  ["Répéteur"] = "Repeater", ["Canon"] = "Cannon", ["Scattergun"] = "Scattergun", ["Gatling"] = "Gatling", ["Rayon"] = "Beam",
  ["Roquettes"] = "Rockets", ["Tous types"] = "All types", ["Tous guidages"] = "All guidance", ["Toutes classes"] = "All classes",
  ["Tous grades"] = "All grades", ["Guidage"] = "Guidance", ["EM"] = "EM", ["PV"] = "HP", ["Toutes familles"] = "All families", ["● Enregistrer au hangar"] = "● Save to hangar", ["Mon hangar"] = "My hangar", ["Enregistrer au hangar"] = "Save to hangar",
  ["Enregistré au hangar : "] = "Saved to hangar: ", ["DPS "] = "DPS ", ["bouclier "] = "shield ",
  ["Ton hangar est vide.\n\nChoisis un vaisseau, change ses composants et leurs qualités, puis donne un nom et clique « Enregistrer au hangar »."] =
    "Your hangar is empty.\n\nPick a ship, change its components and their qualities, then enter a name and click “Save to hangar”.",
  ["Donne un nom à ta configuration et clique « Enregistrer au hangar » : composants et qualités sont gardés."] =
    "Name your configuration and click “Save to hangar”: components and qualities are kept.",
  ["L'onglet « Mon hangar » (à gauche) liste toutes tes configurations, tous vaisseaux confondus, avec leur DPS, leur bouclier et leur vitesse quantique. Clique-en une pour la rouvrir, ✕ pour la supprimer."] =
    "The “My hangar” tab (on the left) lists all your configurations, for every ship, with their DPS, shield and quantum speed. Click one to reopen it, ✕ to delete it.",
  ["Le hangar est synchronisé entre tes ordinateurs avec le reste (bouton ☁). ↺ remet le composant d'origine."] =
    "The hangar is synced between your computers with the rest (☁ button). ↺ restores the stock component.",
  ["La file de craft calcule ensuite les matériaux et la route de minage, comme d'habitude."] =
    "The craft queue then works out the materials and the mining route, as usual.",
  ["Donne un nom et clique « Enregistrer » pour garder plusieurs configurations d'un même vaisseau. ↺ remet le composant d'origine."] =
    "Enter a name and click “Save” to keep several configurations of the same ship. ↺ restores the stock component.",
  ["Limites"] = "Limits",
  ["Les fichiers de coque des vaisseaux sont chiffrés par CIG : l'app ne lit ni la masse ni les PV des parties de la coque, donc pas d'accélérations. Le DPS affiché est le DPS en rafale (sans la chauffe des armes)."] =
    "The ships' hull files are encrypted by CIG: the app reads neither the mass nor the HP of the hull parts, so no accelerations. The DPS shown is burst DPS (without weapon heat).",
  ["1 à 8"] = "1 to 8", ["1 à 9"] = "1 to 9", ["portée "] = "range ", [" mSCU/Gm"] = " mSCU/Gm", ["configurations de vaisseaux"] = "ship configurations",
  ["— vide —"] = "— empty —", ["Support"] = "Mount", ["Lance-missiles"] = "Missile rack", ["Support d'arme"] = "Weapon mount",
  ["Arme max"] = "Max weapon", ["arme "] = "weapon ", ["Réservoir quantique"] = "Quantum fuel tank", [" SCU de carburant quantique"] = " SCU quantum fuel",
  ["Clique « Support » ou « Lance-missiles » pour changer le support d'arme (fixe ou gimbal) ou le lance-missiles ; les armes et missiles qui entrent encore sont gardés."] =
    "Click “Mount” or “Missile rack” to change the weapon mount (fixed or gimbal) or the missile rack; the weapons and missiles that still fit are kept.",

  -- gestion de l'énergie (pastilles)
  ["pastilles utilisées"] = "pips used", ["Auto"] = "Auto", ["Refroidissement "] = "Cooling ",
  ["Moteurs"] = "Engines", ["Vie"] = "Life", ["Quant."] = "Quant.", ["Récup."] = "Salvage", ["Tracteur"] = "Tractor",
  ["IEM"] = "EMP", ["QED"] = "QED", ["DPS soutenu"] = "Sustained DPS", ["réserve "] = "pool ",
  ["Recharge du boost"] = "Boost recharge", ["moteurs coupés"] = "engines off", ["max "] = "max ", ["minimum "] = "minimum ",
  ["Réserve des armes : "] = "Weapon pool: ", [" pastilles utiles ("] = " useful pips (",
  ["Au plus "] = "At most ", [" boucliers en marche sur ce vaisseau"] = " shields powered on this ship",
  ["Pas assez de pastilles libres"] = "Not enough free pips",
  ["Énergie (pastilles)"] = "Power (pips)",
  ["La carte « Énergie » montre une colonne de pastilles par composant (moteurs, boucliers, refroidisseurs, radar, support de vie, quantique) et la réserve des armes. Le total en haut = les pastilles fournies par les générateurs."] = "The “Power” card shows one column of pips per component (engines, shields, coolers, radar, life support, quantum) plus the weapon pool. The total at the top = the pips supplied by the power plants.",
  ["Clique un bloc pour monter ou descendre une colonne. Le bloc bleu chiffré au bas d'une colonne est le minimum pour allumer le composant : il se prend en entier ou pas du tout. Les boucliers partagent une seule colonne (au plus 2 alimentés). « SCM » coupe le quantique, « NAV » coupe les armes et les boucliers. « Auto » remet la répartition automatique."] = "Click a block to raise or lower a column. The numbered blue block at the bottom of a column is the minimum to switch the component on: it is taken whole or not at all. Shields share a single column (at most 2 powered). “SCM” turns the quantum drive off, “NAV” turns weapons and shields off. “Auto” restores the automatic distribution.",
  ["Les autres cartes suivent : DPS soutenu des armes à énergie, régénération du bouclier, % de refroidissement, recharge du boost, signatures EM et IR. La répartition est gardée avec la configuration au hangar."] = "The other cards follow: sustained DPS of energy weapons, shield regeneration, cooling %, boost recharge, EM and IR signatures. The distribution is saved with the configuration in the hangar.",
  ["Même gestion de l'énergie qu'en jeu, avec les valeurs du jeu."] = "Same power management as in game, with the game's values.",
  ["Regrouper les identiques"] = "Group identical items",
  ["Les composants identiques sont regroupés en une ligne (« 4 × CF-557 »). Un changement ou une qualité choisie s'applique alors à tous. « ▾ Détailler » (par catégorie) ou « ▾ Tout détailler » les montre un par un pour les modifier séparément."] = "Identical components are grouped in one row (“4 × CF-557”). A swap or a chosen quality then applies to all of them. “▾ Expand” (per category) or “▾ Expand all” shows them one by one to change them separately.",
  ["Les fichiers de coque des vaisseaux sont chiffrés par CIG : l'app ne lit ni la masse ni les PV des parties de la coque, donc pas d'accélérations. Le DPS en rafale et le DPS soutenu ne tiennent pas compte de la chauffe des armes balistiques."] = "Ship hull files are encrypted by CIG: the app reads neither the mass nor the HP of hull parts, so no accelerations. Burst and sustained DPS ignore ballistic weapon heat.",
  ["Clique un bloc pour monter ou descendre la colonne. Bloc bleu chiffré = minimum pour allumer le composant."] =
    "Click a block to raise or lower the column. Numbered blue block = minimum to switch the component on.",
  ["min. "] = "min. ", [" bouclier(s) de plus non alimenté(s)"] = " more shield(s) not powered",
  ["Une file par setup"] = "One group per setup",
  ["« Envoyer au crafting » met les plans du vaisseau dans un groupe de la file : le nom de la configuration enregistrée, sinon un nom générique (« Paladin #1 », « Paladin #2 »…). Les composants à acheter vont dans le même groupe."] = "“Send to crafting” puts the ship's blueprints in a group of the queue: the saved configuration's name, or else a generic name (“Paladin #1”, “Paladin #2”…). Components to buy go in the same group.",
  ["Renvoyer le même setup remplace son groupe (pas de quantités en double). Dans « Mon hangar », « → Craft » envoie une configuration sans l'ouvrir."] = "Sending the same setup again replaces its group (no doubled quantities). In “My hangar”, “→ Craft” sends a configuration without opening it.",
  ["Dans la file de craft, clique un groupe pour l'ouvrir. ☑ = le setup compte dans les matériaux, la route de minage et le panier ; décoche ceux que tu ne prépares pas maintenant. « Fabriqué » retire ses matériaux de l'inventaire, « Retirer » enlève le setup."] = "In the craft queue, click a group to open it. ☑ = the setup counts in the materials, the mining route and the cart; untick the ones you are not preparing now. “Crafted” removes its materials from the inventory, “Remove” deletes the setup.",
  ["Ce qui ne se fabrique pas (pas de plan, ou « Acheter » choisi) ne va pas dans la file de craft mais dans l'onglet « Panier » : les articles par setup à gauche, où les acheter à droite (boutiques, itinéraire, total), tout ensemble ou groupé par setup. « Acheté » vide un setup du panier."] = "What can't be crafted (no blueprint, or “Buy” chosen) doesn't go into the craft queue but into the “Cart” tab: items by setup on the left, where to buy them on the right (shops, route, total), all together or grouped by setup. “Bought” empties a setup from the cart.",
  ["À acheter (panier)"] = "To buy (cart)", [" à acheter"] = " to buy", ["hors route"] = "off route", ["Fabriqué"] = "Crafted",
  ["Retirer"] = "Remove", ["Divers"] = "Misc.", ["Panier des setups ("] = "Setups cart (", ["Matériaux retirés : "] = "Materials removed: ",
  ["Panier des setups de la file"] = "Cart for the queued setups", ["Groupé par setup"] = "grouped by setup", ["Tout ensemble"] = "all together",
  ["Vue : "] = "View: ", ["Rien à acheter."] = "Nothing to buy.", ["→ Craft"] = "→ Craft",
  ["Partout où on choisit une qualité (configurateur et simulateur de l'onglet Crafting) : MIN, 500, 700, 900, MAX en haut règlent tous les matériaux d'un coup ; clique une valeur « Q 500 » pour la taper au clavier (Entrée ou clic ailleurs pour valider, Échap pour annuler, molette ±25)."] = "Wherever you choose a quality (configurator and Crafting tab simulator): MIN, 500, 700, 900, MAX at the top set all materials at once; click a “Q 500” value to type it on the keyboard (Enter or click elsewhere to confirm, Esc to cancel, wheel ±25).",
  ["des gisements du lieu"] = "of the deposits here", ["Part méthode"] = "Method share",
  ["% des gisements du lieu = chance qu'un gisement trouvé ici soit de ce type (vaisseau, ROC, à pied ; les plantes et épaves comptent aussi). "] =
    "% of the deposits here = chance that a deposit found here is of this type (ship, ROC, on foot; plants and wrecks count too). ",
  ["Part = proportion des roches de ce type parmi les gisements de cette méthode. Amas = chance qu'elles soient regroupées · nombre "] =
    "Share = proportion of rocks of this type among this method's deposits. Cluster = chance they are grouped · number ",
  ["réelle"] = "real", ["Réelle = part × % des gisements du lieu (chance qu'un gisement trouvé ici soit cette roche). "] = "Real = share × % of the deposits here (chance that a deposit found here is this rock). ",
  ["Roches qui le contiennent (part · teneur)"] = "Rocks that contain it (share · content)",
  ["orange = minerai secondaire dans une autre roche · réelle = part × % méthode · clic = guide du lieu"] = "orange = secondary ore inside another rock · real = share × method % · click = location guide",
  ["orange = dans une autre roche · clic = guide du lieu"] = "orange = inside another rock · click = location guide",
  ["Départ"] = "Start", ["  ·  seule boutique"] = "  ·  only shop",
  ["Choisis la boutique d'un groupe ou d'un article dans les menus (les prix les plus bas d'abord)."] = "Pick the shop for a group or an item in the menus (lowest prices first).", ["Panier"] = "Cart", ["Articles à acheter"] = "Items to buy", ["Où acheter"] = "Where to buy",
  [" article(s)"] = " item(s)", ["hors panier"] = "not in cart", ["Acheté"] = "Bought", ["Acheté : "] = "Bought: ",
  [" au panier"] = " in cart", ["Panier : "] = "Cart: ", [" article(s) à acheter  →"] = " item(s) to buy  →",
  ["Le panier est vide.\n\nLes composants sans plan (ou mis sur « Acheter » dans le configurateur) arrivent ici quand tu envoies un vaisseau au crafting."] =
    "The cart is empty.\n\nComponents without a blueprint (or set to “Buy” in the configurator) arrive here when you send a ship to crafting.", ["amas d'astéroïdes « Cluster ABC-123 » de l'espace profond (à confirmer)"] = "deep-space asteroid clusters “Cluster ABC-123” (to be confirmed)", ["Points de Lagrange "] = "Lagrange points ", [" et "] = " and ", ["Aller à : "] = "Go to: ", ["% méthode"] = "Method %", ["Dans méth."] = "In method", ["réelle = dans méth. × % méthode · clic = guide du lieu"] = "real = in method × method % · click = location guide", ["Chance réelle"] = "Real chance",
  ["chance réelle = dans la méthode × part de la méthode au lieu · clique un lieu pour son guide"] = "real chance = within method × method share at the location · click a location for its guide",
  ["Min. én."] = "Min. pwr", ["▴ Regrouper"] = "▴ Collapse", ["▾ Détailler"] = "▾ Expand", ["▴ Tout regrouper"] = "▴ Collapse all", ["▾ Tout détailler"] = "▾ Expand all",
  ["Clique une pastille pour monter ou descendre la colonne. Bordure bleue = minimum pour fonctionner."] =
    "Click a pip to raise or lower the column. Blue border = minimum needed to run.",
}

-- Textes construits ailleurs (journal de mise à jour, threads) : motifs
E.patterns = {
  -- titres numérotés de l'aide : « 2. Trouver et fabriquer un objet »
  { "^(%d+)%. (.+)$", "%1\1%2", function(r)
      local n, t = r:match("^(%d+)\1(.*)$")
      return n .. ". " .. require("lib.i18n").tr(t)
    end },
  { "^Jeu trouvé : (.*)$", "Game found: %1" },
  { "^%(missions indisponibles : (.*)$", "(missions unavailable: %1" },
  { "^%(objets indisponibles : (.*)$", "(items unavailable: %1" },
  { "^Recherche des fichiers dans l'archive du jeu %(Data%.p4k%)…$", "Looking for the files in the game archive (Data.p4k)…" },
  { "^Archive du jeu : (%d+) fichiers parcourus$", "Game archive: %1 files scanned" },
  { "^Lecture des textes du jeu %(anglais et français%)…$", "Reading the game texts (English and French)…" },
  { "^Mod de langue anglais détecté %(titres de mission enrichis%)$", "English language mod detected (enhanced mission titles)" },
  { "^Mod de langue français détecté$", "French language mod detected" },
  { "^Lecture de la base de données du jeu %((%d+) Mo%)…$", "Reading the game database (%1 MB)…" },
  { "^Base du jeu : (%d+) enregistrements$", "Game database: %1 records" },
  { "^Extraction du minage…$", "Extracting mining…" },
  { "^Minage : (%d+) minerais, (%d+) lieux$", "Mining: %1 ores, %2 locations" },
  { "^Extraction des plans de fabrication…$", "Extracting blueprints…" },
  { "^Crafting : (%d+) plans$", "Crafting: %1 blueprints" },
  { "^Extraction des missions qui donnent des plans…$", "Extracting missions that give blueprints…" },
  { "^(%d+) missions donnent des plans %((%d+) plans couverts%)%.$", "%1 missions give blueprints (%2 blueprints covered)." },
  { "^Extraction des vaisseaux et des composants…$", "Extracting ships and components…" },
  { "^Vaisseaux : (%d+) trouvés, lecture du catalogue des composants…$", "Ships: %1 found, reading the component catalog…" },
  { "^Vaisseaux : (%d+) vaisseaux et véhicules, (%d+) composants$", "Ships: %1 ships and vehicles, %2 components" },
  { "^ERREUR %(vaisseaux%) : (.*)$", "ERROR (ships): %1" },
  { "^Prix des boutiques %(UEX%)…$", "Shop prices (UEX)…" },
  { "^Boutiques : (%d+) composants en vente dans (%d+) boutiques %(UEX%)$", "Shops: %1 components sold in %2 shops (UEX)" },
  { "^Prix des boutiques non disponibles %(UEX%) : (.*)$", "Shop prices unavailable (UEX): %1" },
  { "^Noms français : (%d+) textes$", "French names: %1 texts" },
  { "^Terminé en (%d+) s%.$", "Done in %1 s." },
  { "^Lecture de la liste des versions…$", "Reading the version list…" },
  { "^Version trouvée : (.*)$", "Version found: %1" },
  { "^Téléchargement des données de minage…$", "Downloading mining data…" },
  { "^Conversion minage…$", "Converting mining…" },
  { "^Téléchargement des plans de fabrication…$", "Downloading blueprints…" },
  { "^Téléchargement des caractéristiques des objets…$", "Downloading item details…" },
  { "^Conversion crafting…$", "Converting crafting…" },
  { "^Téléchargement des missions %(sources des plans%)…$", "Downloading missions (blueprint sources)…" },
  { "^Conversion des missions…$", "Converting missions…" },
  { "^Terminé : (%d+) minerais, (%d+) lieux, (%d+) raffineries, (%d+) plans%.$", "Done: %1 ores, %2 locations, %3 refineries, %4 blueprints." },
  { "^ERREUR %(fichiers du jeu%) : (.*)$", "ERROR (game files): %1" },
  { "^Repli : téléchargement depuis scmdb%.net…$", "Fallback: downloading from scmdb.net…" },
  { "^Données du jeu (.*)$", "Game data %1" },
  { "^Afficher : (.*)$", "Show: %1" },
}

-- fiche « Minage » du configurateur
E.exact["Résistance de la roche"] = "Rock resistance"
E.exact["Taille de la fenêtre optimale"] = "Optimal window size"
E.exact["Vitesse de charge"] = "Charge rate"
E.exact["Dégâts si la roche éclate"] = "Shatter damage"
E.exact["Vitesse de surcharge"] = "Overcharge rate"
E.exact["Regroupement des fragments"] = "Fragment clustering"
E.exact["Filtre des matériaux inertes"] = "Inert material filter"
E.exact["Tourelle avant"] = "Front turret"
E.exact["Tourelle gauche"] = "Left turret"
E.exact["Tourelle droite"] = "Right turret"
E.exact["Tête de minage"] = "Mining head"
E.exact["— aucune tête —"] = "— no head —"
E.exact["puissance combinée ("] = "combined power ("
E.exact[" têtes)"] = " heads)"
E.exact["puissance du laser"] = "laser power"
E.exact["extraction combinée"] = "combined extraction"
E.exact["puissance d'extraction"] = "extraction power"
E.exact["extraction"] = "extraction"
E.exact["puissance max avec tous les modules actifs"] = "max power with all active modules"
E.exact["Éteindre les modules actifs"] = "Turn off active modules"
E.exact["Activer tous les modules actifs"] = "Turn on all active modules"
E.exact["Portée"] = "Range"
E.exact[" m optimale · "] = " m optimal · "
E.exact[" m max"] = " m max"
E.exact["Puissance min."] = "Min. power"
E.exact["EFFETS SUR LA ROCHE"] = "EFFECTS ON THE ROCK"
E.exact["MODULES ("] = "MODULES ("
E.exact["Cette tête n'a pas d'emplacement de module."] = "This head has no module slot."
E.exact["+ Ajouter un module"] = "+ Add a module"
E.exact["● Activé"] = "● On"
E.exact["○ Éteint"] = "○ Off"
E.exact["passif"] = "passive"
E.exact["Modules actifs (durée × charges) : "] = "Active modules (duration × charges): "
E.exact["Clique la tête ou un module pour le changer. Les modules actifs ne comptent que pendant leur durée."] = "Click the head or a module to change it. Active modules only count while they run."

E.exact["Résist."] = "Resist."
E.exact["Instab."] = "Instab."
E.exact["Fenêtre"] = "Window"
E.exact["Charge"] = "Charge"
E.exact["Éclat"] = "Shatter"
E.exact["Surch."] = "Overch."
E.exact["Regroup."] = "Cluster"
E.exact["Inertes"] = "Inert"
E.exact["Portée (m)"] = "Range (m)"
E.exact["Min."] = "Min."
E.exact["Durée"] = "Duration"
E.exact["Actif"] = "Active"
E.exact["Passif"] = "Passive"
E.exact["Puissance"] = E.exact["Puissance"] or "Power"
E.exact["Extraction"] = E.exact["Extraction"] or "Extraction"
E.exact["Modules"] = E.exact["Modules"] or "Modules"

E.exact["Simulateur de roche"] = "Rock simulator"
E.exact["Minerai (facultatif)"] = "Ore (optional)"
E.exact["Résistance du scan"] = "Scan resistance"
E.exact["Instabilité du scan"] = "Scan instability"
E.exact["Aucun gadget"] = "No gadget"
E.exact["Profil de "] = "Profile of "
E.exact[" : résistance "] = ": resistance "
E.exact[" · instabilité "] = " · instability "
E.exact[" · explosion ×"] = " · explosion ×"
E.exact["élevée"] = "high"
E.exact["faible"] = "low"
E.exact["moyenne"] = "medium"
E.exact["Entre la résistance et l'instabilité affichées par ton scan en jeu (sinon : exemple à 50)."] = "Enter the resistance and instability shown by your in-game scan (otherwise: example at 50)."
E.exact["ROCHE"] = "ROCK"
E.exact["Résistance"] = E.exact["Résistance"] or "Resistance"
E.exact["Vert = plus facile à miner. Les valeurs en % sont relatives à la roche sans équipement (100 %). Estimation : à comparer avec ton scan en jeu."] = "Green = easier to mine. % values are relative to the rock without equipment (100 %). Estimate: compare with your in-game scan."

E.exact["Type de roche…"] = "Rock type…"
E.exact["Nouvelle roche"] = "New rock"
E.exact["Masse"] = E.exact["Masse"] or "Mass"
E.exact["inerte "] = "inert "
E.exact["Choisis un type de roche : l'app en tire une au hasard (taille et composition). Tu peux aussi entrer les valeurs de ton scan."] = "Pick a rock type: the app rolls a random one (size and composition). You can also enter the values from your scan."
E.exact["Vert = plus facile à miner. Roche tirée au hasard dans les fourchettes du jeu ; la masse est un exemple. Remplace par ton vrai scan pour une roche précise."] = "Green = easier to mine. Rock rolled at random within the game's ranges; the mass is an example. Replace with your real scan for a specific rock."

E.exact["Tout"] = E.exact["Tout"] or "All"
E.exact["Catégorie"] = E.exact["Catégorie"] or "Category"
E.exact["Poids"] = E.exact["Poids"] or "Weight"
E.exact["Pièce"] = E.exact["Pièce"] or "Piece"
E.exact["Type"] = E.exact["Type"] or "Type"
E.exact["Classe"] = E.exact["Classe"] or "Class"
E.exact["Taille"] = E.exact["Taille"] or "Size"
E.exact["Grade"] = E.exact["Grade"] or "Grade"

E.exact["Récupération"] = E.exact["Récupération"] or "Salvage"
E.exact["stockage interne de RMC"] = E.exact["stockage interne de RMC"] or "internal RMC storage"
E.exact["têtes de récupération"] = E.exact["têtes de récupération"] or "salvage heads"
E.exact["tête de récupération"] = E.exact["tête de récupération"] or "salvage head"
E.exact["portée du rayon"] = E.exact["portée du rayon"] or "beam range"
E.exact["Bras gauche"] = E.exact["Bras gauche"] or "Left arm"
E.exact["Bras droit"] = E.exact["Bras droit"] or "Right arm"
E.exact["Tourelle"] = E.exact["Tourelle"] or "Turret"
E.exact["Tête de récupération"] = E.exact["Tête de récupération"] or "Salvage head"
E.exact["vitesse de grattage"] = E.exact["vitesse de grattage"] or "scraping speed"
E.exact["efficacité (RMC récupéré)"] = E.exact["efficacité (RMC récupéré)"] or "efficiency (RMC recovered)"
E.exact["Zone de grattage"] = E.exact["Zone de grattage"] or "Scraping area"
E.exact["Déplacement du rayon"] = E.exact["Déplacement du rayon"] or "Beam movement"
E.exact["Module actif"] = E.exact["Module actif"] or "Active module"
E.exact["● Actif"] = E.exact["● Actif"] or "● Active"
E.exact["○ Choisir"] = E.exact["○ Choisir"] or "○ Select"
E.exact["vitesse "] = E.exact["vitesse "] or "speed "
E.exact[" · zone "] = E.exact[" · zone "] or " · area "
E.exact[" · efficacité "] = E.exact[" · efficacité "] or " · efficiency "
E.exact["module tracteur"] = E.exact["module tracteur"] or "tractor module"
E.exact["Un seul module gratte à la fois : choisis le module actif. Vitesse et zone sont relatives à la tête sans module."] = E.exact["Un seul module gratte à la fois : choisis le module actif. Vitesse et zone sont relatives à la tête sans module."] or "Only one module scrapes at a time: pick the active module. Speed and area are relative to the head without a module."
E.exact["Mesures de récupération"] = E.exact["Mesures de récupération"] or "Salvage measurements"
E.exact["Le jeu ne donne pas le RMC par épave ni le temps : mesure-les en jeu et partage-les."] = E.exact["Le jeu ne donne pas le RMC par épave ni le temps : mesure-les en jeu et partage-les."] or "The game doesn't give RMC per wreck or the time: measure them in game and share them."
E.exact["Épave"] = E.exact["Épave"] or "Wreck"
E.exact["RMC (SCU)"] = E.exact["RMC (SCU)"] or "RMC (SCU)"
E.exact["Temps"] = E.exact["Temps"] or "Time"
E.exact["Ajouter la mesure"] = E.exact["Ajouter la mesure"] or "Add measurement"
E.exact["Mesure ajoutée."] = E.exact["Mesure ajoutée."] or "Measurement added."
E.exact["Vaisseau : "] = E.exact["Vaisseau : "] or "Ship: "
E.exact["  ·  module actif : "] = E.exact["  ·  module actif : "] or "  ·  active module: "
E.exact["RMC / h"] = E.exact["RMC / h"] or "RMC / h"
E.exact["Vaisseau"] = E.exact["Vaisseau"] or "Ship"
E.exact["Module"] = E.exact["Module"] or "Module"
E.exact["Version"] = E.exact["Version"] or "Version"
E.exact["Source"] = E.exact["Source"] or "Source"
E.exact["partagée"] = E.exact["partagée"] or "shared"
E.exact["moi"] = E.exact["moi"] or "mine"
E.exact["Copier pour partager"] = E.exact["Copier pour partager"] or "Copy to share"
E.exact["Copié : colle-le sur Discord ou le forum."] = E.exact["Copié : colle-le sur Discord ou le forum."] or "Copied: paste it on Discord or the forum."
E.exact["Coller des mesures partagées"] = E.exact["Coller des mesures partagées"] or "Paste shared measurements"
E.exact[" mesure(s) ajoutée(s)"] = E.exact[" mesure(s) ajoutée(s)"] or " measurement(s) added"
E.exact[" déjà présente(s)"] = E.exact[" déjà présente(s)"] or " already there"
E.exact["Ces mesures sont déjà dans ta liste."] = E.exact["Ces mesures sont déjà dans ta liste."] or "These measurements are already in your list."
E.exact["Aucune mesure trouvée dans le presse-papiers."] = E.exact["Aucune mesure trouvée dans le presse-papiers."] or "No measurement found in the clipboard."
E.exact["Supprimer la mesure choisie"] = E.exact["Supprimer la mesure choisie"] or "Delete selected measurement"
E.exact["Mesure supprimée."] = E.exact["Mesure supprimée."] or "Measurement deleted."
E.exact["Tracteur"] = E.exact["Tracteur"] or "Tractor"
E.exact["Grattoir"] = E.exact["Grattoir"] or "Scraper"
E.exact["Vitesse"] = E.exact["Vitesse"] or "Speed"
E.exact["Zone"] = E.exact["Zone"] or "Area"
E.exact["Efficacité"] = E.exact["Efficacité"] or "Efficiency"
E.exact["Déplacement"] = E.exact["Déplacement"] or "Movement"

E.exact["Calculateur d'opération"] = E.exact["Calculateur d'opération"] or "Operation calculator"
E.exact["Épave (selon tes mesures)…"] = E.exact["Épave (selon tes mesures)…"] or "Wreck (from your measurements)…"
E.exact["Nombre d'épaves"] = E.exact["Nombre d'épaves"] or "Wrecks"
E.exact["RMC / épave"] = E.exact["RMC / épave"] or "RMC / wreck"
E.exact["Temps / épave"] = E.exact["Temps / épave"] or "Time / wreck"
E.exact["Entre épaves (min)"] = E.exact["Entre épaves (min)"] or "Between wrecks (min)"
E.exact["Station, aller (min)"] = E.exact["Station, aller (min)"] or "Station, one way (min)"
E.exact["Vente (min)"] = E.exact["Vente (min)"] or "Selling (min)"
E.exact["Capacité avant retour (SCU)"] = E.exact["Capacité avant retour (SCU)"] or "Capacity before returning (SCU)"
E.exact["Prix RMC (aUEC/SCU)"] = E.exact["Prix RMC (aUEC/SCU)"] or "RMC price (aUEC/SCU)"
E.exact["Transporteur (SCU)"] = E.exact["Transporteur (SCU)"] or "Hauler (SCU)"
E.exact["Transfert (min)"] = E.exact["Transfert (min)"] or "Transfer (min)"
E.exact["Joueurs solo"] = E.exact["Joueurs solo"] or "Solo players"
E.exact["Joueurs avec transp."] = E.exact["Joueurs avec transp."] or "Players with hauler"
E.exact["Basé sur "] = E.exact["Basé sur "] or "Based on "
E.exact[" mesure(s) avec ce vaisseau"] = E.exact[" mesure(s) avec ce vaisseau"] or " measurement(s) with this ship"
E.exact[" mesure(s), tous vaisseaux"] = E.exact[" mesure(s), tous vaisseaux"] or " measurement(s), all ships"
E.exact["Choisis une épave mesurée, ou entre le RMC et le temps par épave."] = E.exact["Choisis une épave mesurée, ou entre le RMC et le temps par épave."] or "Pick a measured wreck, or enter the RMC and time per wreck."
E.exact["  ·  meilleur prix RMC (UEX) : "] = E.exact["  ·  meilleur prix RMC (UEX) : "] or "  ·  best RMC price (UEX): "
E.exact["Il manque le RMC et le temps par épave."] = E.exact["Il manque le RMC et le temps par épave."] or "RMC and time per wreck are missing."
E.exact["SOLO"] = E.exact["SOLO"] or "SOLO"
E.exact["AVEC TRANSPORTEUR"] = E.exact["AVEC TRANSPORTEUR"] or "WITH HAULER"
E.exact["RMC total"] = E.exact["RMC total"] or "Total RMC"
E.exact["Retours à la station"] = E.exact["Retours à la station"] or "Station runs"
E.exact[" transferts)"] = E.exact[" transferts)"] or " transfers)"
E.exact["Temps total"] = E.exact["Temps total"] or "Total time"
E.exact["RMC / heure"] = E.exact["RMC / heure"] or "RMC / hour"
E.exact["Revenu brut"] = E.exact["Revenu brut"] or "Gross revenue"
E.exact["aUEC / heure"] = E.exact["aUEC / heure"] or "aUEC / hour"
E.exact["Joueurs"] = E.exact["Joueurs"] or "Players"
E.exact["aUEC / heure par joueur"] = E.exact["aUEC / heure par joueur"] or "aUEC / hour per player"
E.exact["Estimation : grattage + déplacements entre épaves + retours à la station. Les attentes, combats et interruptions ne sont pas comptés."] = E.exact["Estimation : grattage + déplacements entre épaves + retours à la station. Les attentes, combats et interruptions ne sont pas comptés."] or "Estimate: scraping + travel between wrecks + station runs. Waiting, combat and interruptions are not counted."

E.exact["  ·  entre le prix du RMC (ou fais « Mettre à jour » pour le prix UEX)"] = "  ·  enter the RMC price (or click « Update » for the UEX price)"

E.exact["Dégâts"] = E.exact["Dégâts"] or "Damage"
E.exact["Forme"] = E.exact["Forme"] or "Form"
E.exact["Balistique"] = E.exact["Balistique"] or "Ballistic"
E.exact["Énergie"] = E.exact["Énergie"] or "Energy"
E.exact["Distorsion"] = E.exact["Distorsion"] or "Distortion"
E.exact["Répéteur"] = E.exact["Répéteur"] or "Repeater"
E.exact["Canon"] = E.exact["Canon"] or "Cannon"
E.exact["Gatling"] = E.exact["Gatling"] or "Gatling"
E.exact["Scattergun"] = E.exact["Scattergun"] or "Scattergun"
E.exact["Mass driver"] = E.exact["Mass driver"] or "Mass driver"
E.exact["Laser"] = E.exact["Laser"] or "Laser"
E.exact["Neutron"] = E.exact["Neutron"] or "Neutron"
E.exact["Tachyon"] = E.exact["Tachyon"] or "Tachyon"
E.exact["Plasma"] = E.exact["Plasma"] or "Plasma"

E.exact["Énergétique"] = "Energy"

E.exact["Famille"] = E.exact["Famille"] or "Family"

E.exact["Alpha"] = E.exact["Alpha"] or "Alpha"
E.exact["Pénétration"] = E.exact["Pénétration"] or "Penetration"

E.exact["Vitesse · portée"] = "Speed · range"

E.exact["Vitesse (m/s) · portée"] = "Speed (m/s) · range"

E.exact["Blindage cible : aucun"] = "Target armor: none"
E.exact["Contre : "] = "Against: "
E.exact["Par projectile"] = "Per projectile"
E.exact["Vs blindage"] = "Vs armor"
E.exact["dévié"] = "deflected"

E.exact["Par proj."] = "Per proj."

E.exact["Choisir le vaisseau…"] = "Choose the ship…"

E.exact["ex. 75"] = "e.g. 75"
E.exact["ex. 2:30"] = "e.g. 2:30"

E.exact["Dans « CRAFTING », choisis Vaisseau, Équipement FPS ou Objets de mission. La liste des plans s'affiche avec des rangées de filtres au-dessus : par exemple Boucliers, puis Militaire, puis Grade A."] = "In “CRAFTING”, pick Ship, FPS gear or Mission items. The blueprint list shows with rows of filters above it: for example Shields, then Military, then Grade A."
E.exact["On peut sauter une rangée (Boucliers + Grade A = tous les grades A). Un 2e clic sur un filtre l'enlève, « Tout » remet la rangée à zéro. Pour les armes de vaisseau : Taille, Type (balistique, laser, distorsion) et Famille."] = "You can skip a row (Shields + Grade A = every grade A). A 2nd click on a filter removes it, “All” resets the row. For ship weapons: Size, Type (ballistic, laser, distortion) and Family."
E.exact["« Crafting » en haut ou le bouton ◀ ramènent aux catégories principales."] = "“Crafting” at the top or the ◀ button take you back to the main categories."
E.exact["Armes : alpha, pénétration et blindage"] = "Weapons: alpha, penetration and armor"
E.exact["La liste des armes montre le DPS, l'alpha (dégâts d'un tir), les dégâts par projectile, la pénétration, la vitesse et la portée (km)."] = "The weapon list shows DPS, alpha (damage per shot), damage per projectile, penetration, speed and range (km)."
E.exact["« Contre : [vaisseau] » compare chaque arme au blindage de ce vaisseau : un projectile sous le seuil du blindage est « dévié » (aucun dégât), sinon la colonne « Vs blindage » montre les dégâts qui passent."] = "“Against: [ship]” compares each weapon with that ship's armor: a projectile under the armor threshold is “deflected” (no damage), otherwise the “Vs armor” column shows the damage that goes through."
E.exact["Minage : Prospector, MOLE, Golem, Hyun"] = "Mining: Prospector, MOLE, Golem, Hyun"
E.exact["La fiche « Minage » montre chaque tête (le MOLE en a 3) : puissance du laser, extraction, portée et effets sur la roche, avec les modules. Clique la tête ou un module pour le changer ; « Activé / Éteint » pour les modules actifs."] = "The “Mining” card shows each head (the MOLE has 3): laser power, extraction, range and effects on the rock, with modules. Click the head or a module to change it; “On / Off” for active modules."
E.exact["Le « Simulateur de roche » tire une roche au hasard (taille et composition, selon les lieux du jeu) et montre l'effet de ton équipement et d'un gadget. Tu peux remplacer les valeurs par celles de ton scan en jeu."] = "The “Rock simulator” rolls a random rock (size and composition, from the game's locations) and shows the effect of your equipment and a gadget. You can replace the values with your in-game scan."
E.exact["Récupération (salvage)"] = "Salvage"
E.exact["La fiche « Récupération » montre le stockage de RMC, les têtes et leurs modules : vitesse de grattage, zone, efficacité. Un seul module gratte à la fois : choisis le module actif."] = "The “Salvage” card shows RMC storage, heads and their modules: scraping speed, area, efficiency. Only one module scrapes at a time: pick the active module."
E.exact["« Mesures de récupération » : entre l'épave, le RMC obtenu et le temps. « Copier pour partager » met tes mesures en texte pour Discord ; « Coller des mesures partagées » ajoute celles des autres joueurs."] = "“Salvage measurements”: enter the wreck, the RMC you got and the time. “Copy to share” puts your measurements as text for Discord; “Paste shared measurements” adds other players' ones."
E.exact["Le « Calculateur d'opération » utilise ces mesures et le prix du RMC (UEX) : temps, RMC et aUEC à l'heure, solo ou avec un transporteur, par joueur."] = "The “Operation calculator” uses these measurements and the RMC price (UEX): time, RMC and aUEC per hour, solo or with a hauler, per player."

E.exact["Lecture… "] = "Reading… "
E.exact["Lecture interrompue : "] = "Reading stopped: "
E.exact["Aucun fichier lu."] = "No file read."

E.exact["Retirer (laisser vide)"] = "Remove (leave empty)"
E.exact["Retirer ("] = "Remove ("
E.exact[" emplacements)"] = " slots)"

E.exact["« Retirer (laisser vide) » enlève le composant (ex. un refroidisseur) ; « Remettre l'original » remet la pièce d'origine."] = "“Remove (leave empty)” takes the component out (e.g. a cooler); “Restore original” puts the original part back."

E.exact["Peut-on la casser ?"] = "Can you crack it?"
E.exact["Puissance utile (W)"] = "Useful power (W)"
E.exact["Puissance à fournir (W)"] = "Power needed (W)"
E.exact["Rapport"] = "Ratio"
E.exact["Masse max cassable"] = "Max crackable mass"
E.exact["Entre la masse de la roche pour savoir si tu peux la casser."] = "Enter the rock mass to know if you can crack it."
E.exact["Facile à casser"] = "Easy to crack"
E.exact[" avec une seule tête"] = " with a single head"
E.exact["Ça passe, mais de justesse : monte la puissance doucement"] = "It cracks, but barely: raise the power slowly"
E.exact["Cassable avec les "] = "Crackable with all "
E.exact[" têtes en même temps ("] = " heads at once ("
E.exact["Trop dure pour cet équipement"] = "Too hard for this setup"
E.exact[" — ça passe avec : "] = " — it cracks with: "
E.exact[" — il faut plus de lasers ou un autre équipement"] = " — you need more lasers or other equipment"
E.exact[" W/kg (paramètre du jeu). Estimation à confirmer en jeu."] = " W/kg (game parameter). Estimate to confirm in game."
E.exact["Vert = plus facile à miner. Puissance à fournir = masse × "] = "Green = easier to mine. Power needed = mass × "

E.exact["Mes essais de minage"] = E.exact["Mes essais de minage"] or "My mining tests"
E.exact["Note tes roches en jeu : ça vérifie le calcul « Peut-on la casser ? » et ça se partage."] = E.exact["Note tes roches en jeu : ça vérifie le calcul « Peut-on la casser ? » et ça se partage."] or "Log your rocks in game: it checks the “Can you crack it?” estimate, and you can share it."
E.exact[" laser(s)"] = E.exact[" laser(s)"] or " laser(s)"
E.exact["Puissance"] = E.exact["Puissance"] or "Power"
E.exact["Essai ajouté."] = E.exact["Essai ajouté."] or "Test added."
E.exact["✓ Cassée"] = E.exact["✓ Cassée"] or "✓ Cracked"
E.exact["✕ Pas cassée"] = E.exact["✕ Pas cassée"] or "✕ Not cracked"
E.exact["Équipement pris de ta configuration : "] = E.exact["Équipement pris de ta configuration : "] or "Equipment from your setup: "
E.exact["gadget : "] = E.exact["gadget : "] or "gadget: "
E.exact["Équipement"] = E.exact["Équipement"] or "Equipment"
E.exact["Gadget"] = E.exact["Gadget"] or "Gadget"
E.exact["En jeu"] = E.exact["En jeu"] or "In game"
E.exact["cassée"] = E.exact["cassée"] or "cracked"
E.exact["pas cassée"] = E.exact["pas cassée"] or "not cracked"
E.exact["Calcul"] = E.exact["Calcul"] or "Estimate"
E.exact["Puiss."] = E.exact["Puiss."] or "Power"
E.exact["partagé"] = E.exact["partagé"] or "shared"
E.exact["Aucun essai pour l'instant"] = E.exact["Aucun essai pour l'instant"] or "No test yet"
E.exact["Le calcul était d'accord avec le jeu dans "] = E.exact["Le calcul était d'accord avec le jeu dans "] or "The estimate matched the game in "
E.exact[" essai(s) sur "] = E.exact[" essai(s) sur "] or " test(s) out of "
E.exact["Pas encore d'essai : le calcul « Peut-on la casser ? » n'est pas vérifié."] = E.exact["Pas encore d'essai : le calcul « Peut-on la casser ? » n'est pas vérifié."] or "No test yet: the “Can you crack it?” estimate is not verified."
E.exact["Coller des essais partagés"] = E.exact["Coller des essais partagés"] or "Paste shared tests"
E.exact[" essai(s) ajouté(s)"] = E.exact[" essai(s) ajouté(s)"] or " test(s) added"
E.exact[" déjà présent(s)"] = E.exact[" déjà présent(s)"] or " already there"
E.exact["Ces essais sont déjà dans ta liste."] = E.exact["Ces essais sont déjà dans ta liste."] or "These tests are already in your list."
E.exact["Aucun essai trouvé dans le presse-papiers."] = E.exact["Aucun essai trouvé dans le presse-papiers."] or "No test found in the clipboard."
E.exact["Supprimer l'essai choisi"] = E.exact["Supprimer l'essai choisi"] or "Delete selected test"
E.exact["Essai supprimé."] = E.exact["Essai supprimé."] or "Test deleted."

E.exact[" W/kg (paramètre du jeu). Estimation non vérifiée : dis-nous si la roche a cassé en jeu."] = " W/kg (game parameter). Unverified estimate: tell us if the rock cracked in game."

E.exact["Tu as essayé cette roche en jeu ?"] = "Tried this rock in game?"
E.exact[" essai(s) noté(s)"] = " test(s) logged"
E.exact[" · calcul juste "] = " · estimate right "
E.exact["Copier mes essais"] = "Copy my tests"
E.exact["Copié : envoie-le à Viperhill sur Discord, merci !"] = "Copied: send it to Viperhill on Discord, thanks!"
E.exact["Noté : cassée. Merci !"] = "Logged: cracked. Thanks!"
E.exact["Noté : pas cassée. Merci !"] = "Logged: not cracked. Thanks!"

E.exact["Envoyer mes essais"] = "Send my tests"
E.exact["GitHub s'ouvre (compte gratuit) : clique « Create ». Merci !"] = "GitHub opens (free account): click “Create”. Thanks!"
E.exact["Ouvre un signalement GitHub déjà rempli (compte GitHub gratuit requis)."] = "Opens a pre-filled GitHub issue (free GitHub account needed)."

E.exact["Envoyer mes essais ("] = "Send my tests ("

E.exact["Disponible seulement sous Windows."] = "Only available on Windows."
E.exact["Choisis le dossier de ton ancienne version (celui où se trouvait SCCompanion.exe ou Versecraft.exe)"] = "Choose the folder of your old version (where SCCompanion.exe or Versecraft.exe was)"
E.exact["Aucune donnée de l'app dans ce dossier (il doit contenir un dossier « data »)."] = "No app data in this folder (it must contain a “data” folder)."
E.exact["C'est déjà le dossier de cette installation."] = "That's already this installation's folder."
E.exact["Bienvenue dans Versecraft"] = "Welcome to Versecraft"
E.exact["Tu avais déjà l'app (SC Companion ou Versecraft en zip) ? Reprends ton inventaire, ta file de craft, tes plans et ton hangar."] = "Already had the app (SC Companion or Versecraft as a zip)? Bring back your inventory, craft queue, blueprints and hangar."
E.exact["Reprendre mes données…"] = "Bring back my data…"
E.exact["Non, je commence"] = "No, start fresh"
E.exact["Reprendre les données d'une ancienne version…"] = "Bring back data from an old version…"

E.exact["Puissance de minage"] = "Mining power"
E.exact["+ minerai"] = "+ ore"
E.exact["total > 100 %"] = "total > 100 %"
E.exact["Choisis un type de roche (tirage au hasard) ou ajoute les minerais de ton scan."] = "Pick a rock type (random roll) or add the ores from your scan."
E.exact["Vert = plus facile à miner. Résistance et instabilité : modèle communautaire d'Evergr3n et Mort13. Estimation non vérifiée : dis-nous si la roche a cassé en jeu."] = "Green = easier to mine. Resistance and instability: community model by Evergr3n and Mort13. Unverified estimate: tell us if the rock cracked in game."
E.exact["Le « Simulateur de roche » tire une roche au hasard (taille et composition, selon les lieux du jeu) et montre l'effet de ton équipement et d'un gadget. Tu peux aussi entrer la composition et la masse de ton scan : la résistance et l'instabilité sont recalculées (modèle communautaire d'Evergr3n et Mort13, merci !)."] = "The “Rock simulator” rolls a random rock (size and composition, based on the game's locations) and shows the effect of your equipment and a gadget. You can also enter the composition and mass from your scan: resistance and instability are recalculated (community model by Evergr3n and Mort13, thank you!)."
E.exact["Le bouton « Q 500 » à côté d'un laser règle sa qualité de fabrication : elle change sa puissance (de ×0,64 à Q 0 jusqu'à ×1,44 à Q 1000)."] = "The “Q 500” button next to a laser sets its crafting quality: it changes the laser's power (from ×0.64 at Q 0 up to ×1.44 at Q 1000)."
E.exact[" (+%d autres)"] = " (+%d more)"
E.exact["%d mission(s) d'une autre série"] = "%d mission(s) from another series"
E.exact["%d mission(s) de la série"] = "%d mission(s) from the series"
E.exact["%d missions"] = "%d missions"
E.exact["Académie des sciences"] = "Academy of Sciences"
E.exact["Aucune mission ne correspond aux filtres."] = "No mission matches the filters."
E.exact["Autres"] = "Other"
E.exact["Choisis un donneur à gauche pour voir ses rangs et ses séries, ou cherche une mission."] = "Pick a contractor on the left to see its ranks and series, or search for a mission."
E.exact["Disponibles sans condition"] = "Available without conditions"
E.exact["Donnent des objets"] = "Give items"
E.exact["Donnent des plans"] = "Give blueprints"
E.exact["Donneurs indépendants"] = "Independent contractors"
E.exact["Débloquée après"] = "Unlocked after"
E.exact["Débloquées par d'autres missions (séries)"] = "Unlocked by other missions (series)"
E.exact["En série"] = "In a series"
E.exact["Faction"] = "Faction"
E.exact["Fais « Mettre à jour » pour lire les missions du jeu."] = "Run “Update” to read the game's missions."
E.exact["Fédération des sports"] = "Sports Federation"
E.exact["Guilde des mercenaires"] = "Mercenary Guild"
E.exact["Guilde des ressources"] = "Resource Guild"
E.exact["Guilde du transport"] = "Transport Guild"
E.exact["Illégales"] = "Illegal"
E.exact["Le Conseil"] = "The Council"
E.exact["Légales"] = "Legal"
E.exact["Objets donnés"] = "Items given"
E.exact["Plus offerte après"] = "No longer offered after"
E.exact["Plus offerte à partir de"] = "No longer offered from"
E.exact["Rang requis : "] = "Required rank: "
E.exact["Rangs : "] = "Ranks: "
E.exact["Récompense fixe"] = "Fixed reward"
E.exact["Réputation gagnée"] = "Reputation gained"
E.exact["The Back Pocket"] = "The Back Pocket"
E.exact["Tous les systèmes"] = "All systems"
E.exact["Toutes les missions"] = "All missions"
E.exact["Tutoriel"] = "Tutorial"
E.exact["garanti"] = "guaranteed"
E.exact["illégale"] = "illegal"
E.exact["jusqu'à %d joueurs"] = "up to %d players"
E.exact["objectif de l'événement (%s missions) : "] = "event goal (%s missions): "
E.exact["partageable"] = "shareable"
E.exact["rang "] = "rank "
E.exact["Événements"] = "Events"
E.exact["événement"] = "event"
E.exact["→ Débloque : "] = "→ Unlocks: "
E.exact["↳ Après : "] = "↳ After: "
E.exact["★ %d plans"] = "★ %d blueprints"
E.exact["Donneurs de contrats"] = "Contractors"
E.exact["Mission, donneur, plan, objet…"] = "Mission, contractor, blueprint, item…"
E.exact["Sans donneur"] = "No contractor"
E.exact["Missions"] = "Missions"
E.exact["L'onglet « MISSIONS » liste les contrats du jeu, lus dans les fichiers du jeu, rangés par guilde et par donneur de contrat."] = "The “MISSIONS” tab lists the game's contracts, read from the game files, sorted by guild and by contractor."
E.exact["Choisis un donneur à gauche : ses rangs s'affichent en haut, puis ses missions, groupées en « sans condition », par rang requis, et en séries."] = "Pick a contractor on the left: its ranks show at the top, then its missions, grouped as “without conditions”, by required rank, and in series."
E.exact["Une série : « → Débloque » indique la mission suivante, « ↳ Après » celle qu'il faut faire avant (parfois plusieurs fois). Clique le lien pour y aller."] = "Series: “→ Unlocks” shows the next mission, “↳ After” the one to do first (sometimes several times). Click the link to jump to it."
E.exact["Clique une mission pour voir les lieux, la réputation gagnée, les objets et les plans qu'elle peut donner (✓ = plan déjà possédé)."] = "Click a mission to see its locations, the reputation gained, the items and the blueprints it can give (✓ = blueprint already owned)."
E.exact["La recherche trouve une mission par son nom, son donneur, un plan ou un objet. Les filtres gardent un système, les missions qui donnent des plans, celles en série…"] = "Search finds a mission by its name, contractor, a blueprint or an item. The filters keep one system, missions that give blueprints, missions in a series…"
E.exact["Le jeu calcule le montant en aUEC pendant la partie : il n'est affiché que pour les rares contrats à montant fixe."] = "The game calculates the aUEC payout during play: it is only shown for the few contracts with a fixed amount."
E.exact["Accessoires d'arme"] = "Weapon attachments"
E.exact["Optiques"] = "Optics"
E.exact["Bouche du canon"] = "Muzzle"
E.exact["Sous le canon"] = "Underbarrel"
E.exact["Autres accessoires"] = "Other attachments"
return E
