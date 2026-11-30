-- Guide d'utilisation intégré (fenêtre « Aide »)
local ui = require("lib.ui")
local L = require("lib.i18n").L
local T = ui.theme
local lg = love.graphics

local H = { open = false, sec = 1 }

-- Contenu : h = sous-titre, p = paragraphe, s = étape numérotée, t = astuce, k = raccourci
H.SECTIONS = {
  { title = "Premiers pas", body = {
    { "p", L("Versecraft t'aide à fabriquer (crafting) dans Star Citizen : quoi fabriquer, quels matériaux il faut, ")
      .. L("ce que tu as déjà, et où aller les miner.") },
    { "h", "La première fois" },
    { "s", "Clique « METTRE À JOUR » en haut à droite. L'app lit les données (minerais, plans, missions) directement dans les fichiers de Star Citizen installé sur ce PC — environ 10 secondes, sans Internet, et le jeu n'est jamais modifié. Si le jeu n'est pas sur ce PC, elle les télécharge sur scmdb.net. Garde « LIVE » sauf si tu joues sur le PTU. Refais la mise à jour après chaque mise à jour du jeu." },
    { "s", "Va dans « CRAFTING » et choisis un objet à fabriquer." },
    { "s", "Clique « Ajouter à la file » : l'objet va dans la « FILE DE CRAFT »." },
    { "s", "Ouvre « ROUTE DE MINAGE » : l'app te dit où aller miner ce qui te manque." },
    { "s", "Note tes matériaux dans « INVENTAIRE » (à la main ou par captures d'écran) : l'app sait alors ce que tu peux déjà fabriquer." },
    { "t", "Refais « METTRE À JOUR » après chaque patch du jeu." },
    { "h", "Raccourcis clavier" },
    { "k", "1 à 9", "changer d'onglet" },
    { "k", "F5", "mettre à jour les données" },
    { "k", "Retour arrière / Échap", "revenir en arrière (catégories, fenêtres)" },
    { "k", "Ctrl + R", "recharger l'app (après une nouvelle version)" },
    { "k", "Molette", "faire défiler les listes, ajuster un curseur" },
  } },
  { title = "Trouver et fabriquer un objet", body = {
    { "h", "Chercher un plan" },
    { "s", "Dans « CRAFTING », choisis Vaisseau, Équipement FPS ou Objets de mission. La liste des plans s'affiche avec des rangées de filtres au-dessus : par exemple Boucliers, puis Militaire, puis Grade A." },
    { "s", "On peut sauter une rangée (Boucliers + Grade A = tous les grades A). Un 2e clic sur un filtre l'enlève, « Tout » remet la rangée à zéro. Pour les armes de vaisseau : Taille, Type (balistique, laser, distorsion) et Famille." },
    { "s", "Ou tape un nom dans la barre de recherche (objet ou matériau)." },
    { "s", "« Crafting » en haut ou le bouton ◀ ramènent aux catégories principales." },
    { "h", "Lire la liste" },
    { "p", "Pastille « Stock » : verte = tu as tout, jaune = il te manque une partie, rouge = il te manque tout." },
    { "p", "Colonne « BP » : ✓ = tu as le plan, M = une mission peut te le donner, · = source inconnue." },
    { "h", "La fiche d'un plan" },
    { "s", "Choisis la quantité avec − et +. Le tableau montre ce qu'il faut et ce que tu as." },
    { "s", "« Ajouter à la file » pour le planifier. « Fabriqué : retirer du stock » quand tu l'as fabriqué en jeu (retire les matériaux de ton inventaire)." },
    { "s", "« J'ai ce plan » : coche-le si tu possèdes ce plan (ou utilise la synchronisation automatique, voir plus loin)." },
    { "s", "« Obtenir le plan » : liste les missions qui donnent ce plan, avec le rang demandé, la récompense et la chance de l'obtenir." },
    { "h", "Qualité des matériaux" },
    { "p", "Plus un matériau est de bonne qualité (0 à 1000), meilleur est l'objet fabriqué." },
    { "s", "Mode « Simulateur » : glisse les curseurs pour voir l'effet. Rouge = malus, gris = neutre, vert = bonus." },
    { "s", "Mode « Mon inventaire » : le même calcul avec tes vrais matériaux." },
  } },
  { title = "File de craft et route de minage", body = {
    { "h", "La file de craft" },
    { "p", "C'est ta liste de courses : tous les objets que tu veux fabriquer, et le total de ce qui te manque." },
    { "s", "Change les quantités avec − et +, ou retire un objet avec ✕." },
    { "s", "Quand tout est fabriqué en jeu : « Tout fabriqué : retirer de l'inventaire »." },
    { "h", "La route de minage" },
    { "s", "Clique « Planifier la route de minage » (ou l'onglet « ROUTE DE MINAGE »)." },
    { "s", "L'app trouve le plus petit nombre d'endroits où miner tout ce qui manque." },
    { "s", "À gauche, choisis comment tu mines (Vaisseau, ROC, À pied) et les systèmes où tu veux aller." },
    { "s", "Pour chaque arrêt : la signature à chercher au scanner. ×2, ×3… = la signature quand plusieurs roches sont collées ensemble." },
    { "s", "Clique le nom d'un arrêt pour ouvrir son guide (toutes les roches de l'endroit)." },
    { "t", "Une signature de 2 000 au scanner = de la récupération (épave), pas du minage." },
    { "h", "Aaron Halo" },
    { "p", "La ceinture est très large : l'app indique où sortir du quantum pour tomber dans une bande précise." },
    { "s", "Choisis ta raffinerie de départ et la bande voulue." },
    { "s", "Lance le quantum vers la destination indiquée et sors quand il reste la distance affichée (en km)." },
  } },
  { title = "Scanner de signatures", body = {
    { "p", "Le scanner lit en direct le nombre affiché par le scanner de minage du jeu et te dit ce que c'est (ex. « 7 080 → 2 × Beryl »). Le résultat s'affiche dans l'onglet « SCANNER » et, si tu veux, dans un petit encadré au-dessus du jeu (overlay)." },
    { "h", "Avant de commencer" },
    { "s", "Dans les options graphiques du jeu, mets le mode d'affichage sur « Borderless » (fenêtré sans bordure). En plein écran, Windows ne laisse ni lire l'écran ni afficher l'overlay." },
    { "s", "Lance le jeu, puis ouvre l'onglet « SCANNER » de l'app." },
    { "h", "Utiliser le scanner" },
    { "s", "Clique « Zone du scanner (conseillé) » : l'app trouve la fenêtre de Star Citizen (même sur un 2e écran) et lit la zone au-dessus du réticule, là où la signature s'affiche." },
    { "s", "Choisis où tu mines. Avec une route de minage en place, l'app prend ses arrêts toute seule." },
    { "s", "Clique « Démarrer la lecture en direct », retourne dans le jeu et scanne." },
    { "t", "« ★ à miner » = la roche contient un minerai de ta route (il te manque pour ta file de craft)." },
    { "t", "Plusieurs possibilités ? Les plus probables au lieu choisi sont en premier. Un multiple de 2 000 = épave ou débris (salvage)." },
    { "h", "Si la lecture se trompe" },
    { "p", "Regarde « Ce que l'app voit » : les chiffres doivent être noirs et nets sur fond blanc. Sinon, change le contraste, ou dessine ta zone avec « Dessiner la zone… » (ouvre le scanner dans le jeu : la photo est prise 5 s après le clic)." },
    { "t", "L'app lit seulement les pixels de l'écran avec la reconnaissance de texte de Windows : rien n'est envoyé au jeu et sa mémoire n'est jamais lue." },
  } },
  { title = "Inventaire et captures d'écran", body = {
    { "h", "Ajouter à la main" },
    { "s", "Tape le matériau (des suggestions apparaissent), la quantité en SCU et la qualité, puis « Ajouter »." },
    { "h", "Ajouter par captures d'écran (plus rapide)" },
    { "s", "Dans l'app, onglet « INVENTAIRE », clique « Surveiller mes captures ». Le dossier doit être celui des captures du jeu (…\\StarCitizen\\LIVE\\screenshots)." },
    { "s", "En jeu, ouvre le gestionnaire de fret (Freight Manager) et passe la souris sur une caisse : l'infobulle avec le nom, la capacité et la qualité doit être visible." },
    { "s", "Appuie sur la touche de capture d'écran du jeu." },
    { "s", "Passe à la caisse suivante et recommence : une capture par caisse." },
    { "s", "De retour dans l'app : chaque caisse lue apparaît dans la liste. Vérifie, puis ✓ (ajouter), ✕ (ignorer) ou « Ajouter les sûres »." },
    { "t", "En orange = mal lu : « Voir » ouvre la capture, clique le nom pour corriger. Une capture ajoutée part à la Corbeille (option)." },
    { "h", "Raffinerie (REFINEMENT CENTER)" },
    { "s", "Avant de lancer la commande, fais une capture de la préparation (minerais, qualité, QTY et méthode). Si la liste défile, une capture en haut et une en bas." },
    { "s", "Une fois la commande lancée, fais une capture de l'écran des commandes en cours (PROCESSING) : même chose si la liste défile." },
    { "s", "L'app crée « Mes raffinages » (onglet Inventaire) avec le temps restant. Quand c'est prêt et récupéré en jeu : « Récupéré → inventaire »." },
    { "t", "Préparation + commande en cours = rendement réel mesuré : la route de minage l'utilise pour calculer combien miner." },
    { "t", "Les captures prises avant d'activer la surveillance : bouton « Lire les anciennes »." },
    { "t", "La lecture utilise la reconnaissance de texte de Windows 10/11. Rien n'est installé et le jeu n'est jamais modifié." },
  } },
  { title = "Vaisseaux (configurateur)", body = {
    { "h", "Configurer un vaisseau" },
    { "s", "Ouvre « VAISSEAUX » et choisis un vaisseau (ou un véhicule au sol) dans la liste." },
    { "s", "L'équipement d'origine s'affiche par catégorie, avec les totaux en haut : DPS, missiles, bouclier, énergie, refroidissement, quantique, vitesses et blindage." },
    { "s", "Clique un composant pour le remplacer : la liste montre les composants compatibles (même type, même taille), du meilleur au moins bon." },
    { "s", "« Retirer (laisser vide) » enlève le composant (ex. un refroidisseur) ; « Remettre l'original » remet la pièce d'origine." },
    { "s", "« ✓ Plan » = tu as le plan, « Plan » = on peut le fabriquer, « Achat » = aucun plan dans le jeu." },
    { "s", "Clique « Support » ou « Lance-missiles » pour changer le support d'arme (fixe ou gimbal) ou le lance-missiles ; les armes et missiles qui entrent encore sont gardés." },
    { "s", "Le bouton « Q 500 » d'un composant fabricable ouvre le choix des qualités : un curseur par matériau de la recette (ou MIN, 500, 700, 900, MAX), avec l'effet sur les stats. Les totaux du vaisseau en tiennent compte." },
    { "s", "Partout où on choisit une qualité (configurateur et simulateur de l'onglet Crafting) : MIN, 500, 700, 900, MAX en haut règlent tous les matériaux d'un coup ; clique une valeur « Q 500 » pour la taper au clavier (Entrée ou clic ailleurs pour valider, Échap pour annuler, molette ±25)." },
    { "h", "Envoyer au crafting" },
    { "s", "« Envoyer au crafting » ajoute à la file de craft le plan de chaque composant que tu as changé ou dont tu as choisi la qualité (ceux d'origine, tu les as déjà avec le vaisseau). La qualité choisie devient la qualité minimale des matériaux dans la file et la route de minage." },
    { "s", "La file de craft calcule ensuite les matériaux et la route de minage, comme d'habitude." },
    { "h", "Acheter au lieu de fabriquer : le panier" },
    { "s", "Le bouton « Plan » d'un composant fabricable bascule en « Acheter » (clique encore pour revenir à la fabrication). Les composants sans plan dans le jeu sont toujours à acheter." },
    { "s", "« Panier » liste ce qu'il faut acheter, groupé par boutique, avec le prix, le lieu et l'itinéraire. L'app choisit les boutiques pour faire le moins d'arrêts possible ; clique un article pour passer à une autre boutique." },
    { "t", "Les prix et les boutiques viennent de la communauté UEX (uexcorp.space), téléchargés à chaque « Mettre à jour » (Internet requis). Ils peuvent différer un peu du jeu." },
    { "h", "Énergie (pastilles)" },
    { "s", "La carte « Énergie » montre une colonne de pastilles par composant (moteurs, boucliers, refroidisseurs, radar, support de vie, quantique) et la réserve des armes. Le total en haut = les pastilles fournies par les générateurs." },
    { "s", "Clique un bloc pour monter ou descendre une colonne. Le bloc bleu chiffré au bas d'une colonne est le minimum pour allumer le composant : il se prend en entier ou pas du tout. Les boucliers partagent une seule colonne (au plus 2 alimentés). « SCM » coupe le quantique, « NAV » coupe les armes et les boucliers. « Auto » remet la répartition automatique." },
    { "s", "Les autres cartes suivent : DPS soutenu des armes à énergie, régénération du bouclier, % de refroidissement, recharge du boost, signatures EM et IR. La répartition est gardée avec la configuration au hangar." },
    { "t", "Même gestion de l'énergie qu'en jeu, avec les valeurs du jeu." },
    { "h", "Regrouper les identiques" },
    { "s", "Les composants identiques sont regroupés en une ligne (« 4 × CF-557 »). Un changement ou une qualité choisie s'applique alors à tous. « ▾ Détailler » (par catégorie) ou « ▾ Tout détailler » les montre un par un pour les modifier séparément." },
    { "h", "Une file par setup" },
    { "s", "« Envoyer au crafting » met les plans du vaisseau dans un groupe de la file : le nom de la configuration enregistrée, sinon un nom générique (« Paladin #1 », « Paladin #2 »…). Les composants à acheter vont dans le même groupe." },
    { "s", "Renvoyer le même setup remplace son groupe (pas de quantités en double). Dans « Mon hangar », « → Craft » envoie une configuration sans l'ouvrir." },
    { "s", "Dans la file de craft, clique un groupe pour l'ouvrir. ☑ = le setup compte dans les matériaux, la route de minage et le panier ; décoche ceux que tu ne prépares pas maintenant. « Fabriqué » retire ses matériaux de l'inventaire, « Retirer » enlève le setup." },
    { "s", "Ce qui ne se fabrique pas (pas de plan, ou « Acheter » choisi) ne va pas dans la file de craft mais dans l'onglet « Panier » : les articles par setup à gauche, où les acheter à droite (boutiques, itinéraire, total), tout ensemble ou groupé par setup. « Acheté » vide un setup du panier." },
    { "h", "Armes : alpha, pénétration et blindage" },
    { "s", "La liste des armes montre le DPS, l'alpha (dégâts d'un tir), les dégâts par projectile, la pénétration, la vitesse et la portée (km)." },
    { "s", "« Contre : [vaisseau] » compare chaque arme au blindage de ce vaisseau : un projectile sous le seuil du blindage est « dévié » (aucun dégât), sinon la colonne « Vs blindage » montre les dégâts qui passent." },
    { "h", "Minage : Prospector, MOLE, Golem, Hyun" },
    { "s", "La fiche « Minage » montre chaque tête (le MOLE en a 3) : puissance du laser, extraction, portée et effets sur la roche, avec les modules. Clique la tête ou un module pour le changer ; « Activé / Éteint » pour les modules actifs." },
    { "s", "Le « Simulateur de roche » tire une roche au hasard (taille et composition, selon les lieux du jeu) et montre l'effet de ton équipement et d'un gadget. Tu peux aussi entrer la composition et la masse de ton scan : la résistance et l'instabilité sont recalculées (modèle communautaire d'Evergr3n et Mort13, merci !)." },
    { "s", "Le bouton « Q 500 » à côté d'un laser règle sa qualité de fabrication : elle change sa puissance (de ×0,64 à Q 0 jusqu'à ×1,44 à Q 1000)." },
    { "h", "Récupération (salvage)" },
    { "s", "La fiche « Récupération » montre le stockage de RMC, les têtes et leurs modules : vitesse de grattage, zone, efficacité. Un seul module gratte à la fois : choisis le module actif." },
    { "s", "« Mesures de récupération » : entre l'épave, le RMC obtenu et le temps. « Copier pour partager » met tes mesures en texte pour Discord ; « Coller des mesures partagées » ajoute celles des autres joueurs." },
    { "s", "Le « Calculateur d'opération » utilise ces mesures et le prix du RMC (UEX) : temps, RMC et aUEC à l'heure, solo ou avec un transporteur, par joueur." },
    { "h", "Mon hangar" },
    { "s", "Donne un nom à ta configuration et clique « Enregistrer au hangar » : composants et qualités sont gardés." },
    { "s", "L'onglet « Mon hangar » (à gauche) liste toutes tes configurations, tous vaisseaux confondus, avec leur DPS, leur bouclier et leur vitesse quantique. Clique-en une pour la rouvrir, ✕ pour la supprimer." },
    { "t", "Le hangar est synchronisé entre tes ordinateurs avec le reste (bouton ☁). ↺ remet le composant d'origine." },
    { "h", "Limites" },
    { "p", "Les fichiers de coque des vaisseaux sont chiffrés par CIG : l'app ne lit ni la masse ni les PV des parties de la coque, donc pas d'accélérations. Le DPS en rafale et le DPS soutenu ne tiennent pas compte de la chauffe des armes balistiques." },
  } },
  { title = "Missions", body = {
    { "p", "L'onglet « MISSIONS » liste les contrats du jeu, lus dans les fichiers du jeu, rangés par guilde et par donneur de contrat." },
    { "s", "Choisis un donneur à gauche : ses rangs s'affichent en haut, puis ses missions, groupées en « sans condition », par rang requis, et en séries." },
    { "s", "Une série : « → Débloque » indique la mission suivante, « ↳ Après » celle qu'il faut faire avant (parfois plusieurs fois). Clique le lien pour y aller." },
    { "s", "Clique une mission pour voir les lieux, la réputation gagnée, les objets et les plans qu'elle peut donner (✓ = plan déjà possédé)." },
    { "s", "La recherche trouve une mission par son nom, son donneur, un plan ou un objet. Les filtres gardent un système, les missions qui donnent des plans, celles en série…" },
    { "t", "Le jeu calcule le montant en aUEC pendant la partie : il n'est affiché que pour les rares contrats à montant fixe." },
  } },
  { title = "Synchroniser mes plans", body = {
    { "p", "Le jeu note chaque plan que tu reçois dans un fichier (Game.log). L'app peut le lire pour cocher tes plans toute seule." },
    { "s", "Dans « CRAFTING », clique « ⟳ Synchroniser mes plans »." },
    { "s", "Clique « Détecter » : l'app cherche où le jeu est installé. Choisis la ligne « LIVE »." },
    { "s", "Clique « Lire Game.log + logbackups »." },
    { "s", "Clique aussi « Ajouter les plans de départ » (les plans que tout le monde a au début)." },
    { "s", "Optionnel : « Surveiller Game.log pendant que je joue » coche les nouveaux plans en direct." },
    { "h", "Si le jeu est sur un autre ordinateur" },
    { "s", "Copie le dossier …\\StarCitizen\\LIVE\\logbackups (et le fichier Game.log) sur une clé ou un partage." },
    { "s", "Glisse ce dossier ou ces fichiers directement sur la fenêtre de l'app." },
  } },
  { title = "Problèmes fréquents", body = {
    { "h", "« Aucune donnée »" },
    { "p", "Clique « METTRE À JOUR ». Il faut Internet." },
    { "h", "La mise à jour échoue" },
    { "p", "Le détail est dans le journal qui s'affiche. Si la lecture des fichiers du jeu échoue, l'app se replie sur scmdb.net : vérifie alors ta connexion (le site est peut-être en maintenance). L'app trouve le jeu grâce au dossier choisi dans « Synchroniser mes plans » (Crafting)." },
    { "h", "Une capture n'est pas lue" },
    { "p", "L'infobulle de la caisse était-elle visible ? Le dossier est-il bien celui des captures du jeu ? Si un message rouge apparaît sous les boutons, il explique le problème." },
    { "h", "Des plans « non reconnus »" },
    { "p", "Le nom écrit par le jeu ne correspond à aucun plan connu (jeu traduit, ou plan pas encore dans la base). Coche-les à la main avec « J'ai ce plan »." },
    { "h", "Installer une nouvelle version de l'app" },
    { "p", "L'app vérifie au démarrage s'il y a une nouvelle version et ouvre une fenêtre avec les étapes. Pour vérifier toi-même : bouton ⚙ en haut, puis « Vérifier les mises à jour »." },
    { "s", "Ferme Versecraft." },
    { "s", "Télécharge le nouveau Versecraft-vX.XX.zip sur la page GitHub de Viperhill (Releases) et fais « Extraire tout » dans un dossier temporaire." },
    { "s", "Copie tous les fichiers extraits dans ton dossier actuel de l'app et choisis « Remplacer les fichiers dans la destination »." },
    { "s", "Lance Versecraft.exe : la nouvelle version s'affiche en haut à gauche (ex. v0.56)." },
    { "s", "Clique « METTRE À JOUR » une fois : une nouvelle version lit parfois de nouvelles informations dans le jeu." },
    { "t", "Ne supprime jamais le dossier « data » : il contient ton inventaire, ta file, tes plans, ton hangar et tes réglages (langue, dossiers). Le zip n'en contient pas, il n'est donc jamais écrasé. Par prudence, tu peux en faire une copie avant." },
    { "h", "Après un patch du jeu" },
    { "p", "Pas besoin de nouvelle version de l'app : clique « METTRE À JOUR » (ou F5). L'app relit les fichiers du jeu et se met à jour toute seule." },
    { "h", "Sauvegarder ou changer d'ordinateur" },
    { "p", L("Tout ce que tu as saisi est dans le dossier « data » (inventaire, file de craft, plans possédés). ")
      .. L("Pour changer d'ordinateur, copie tout le dossier de l'app.") },
    { "h", "Utiliser l'app sur deux ordinateurs" },
    { "s", "Installe « Google Drive pour ordinateur » (ou OneDrive, Dropbox) sur les deux PC, avec le même compte." },
    { "s", "Dans l'app, clique le nuage ☁ en haut à droite, puis « Détecter » (ou colle le chemin d'un dossier du Drive)." },
    { "s", "Clique « Synchroniser maintenant » sur chaque PC. Active « Automatique » pour que ça se fasse tout seul." },
    { "t", "La version modifiée le plus récemment remplace l'autre. La première fois, si les deux PC ont des données différentes, l'app te demande laquelle garder." },
    { "h", "D'où viennent les informations ?" },
    { "p", L("Minerais, plans et missions : lus dans les fichiers du jeu installé ; scmdb.net en secours. Prix des boutiques : communauté UEX (uexcorp.space). Décompression : bibliothèque libre Zstandard (licence BSD). Positions des bandes de l'Aaron Halo : CaptSheppard. Modèle de résistance et d'instabilité des roches : recherche communautaire d'Evergr3n et Mort13. Gestion de l'énergie des vaisseaux : d'après la logique publiée par erkul.games. ")
      .. L("Ce sont des données de la communauté : elles peuvent différer un peu du jeu.") },
  } },
}

function H.show(sec)
  H.open = true
  if sec then H.sec = sec end
  ui.state.focus = nil
  ui.scroll_reset("help_body")
end

function H.draw(W, Hh, app)
  local w, h = math.min(1000, W - 60), math.min(680, Hh - 90)
  local x, y = math.floor((W - w) / 2), math.floor((Hh - h) / 2) + 10
  ui.rect(0, 0, W, Hh, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, "Guide d'utilisation")
  -- sommaire
  local lw = 250
  for i, s in ipairs(H.SECTIONS) do
    if ui.button(i .. ". " .. s.title, x + 14, cy + (i - 1) * 40, lw, 34,
        { active = H.sec == i, align = "left", font = H.sec == i and "bold" or "normal" }) then
      H.sec = i; ui.scroll_reset("help_body")
    end
  end
  -- soutenir le projet (don)
  local dy = y + h - 46 - 44
  if ui.button("", x + 14, dy, lw, 34, { color = T.accent }) and app.donate then app.donate() end
  local dl = ui.tr("M'offrir un café")
  local tw = ui.fonts.bold:getWidth(dl) + 36
  local tx = x + 14 + math.floor((lw - tw) / 2)
  ui.coffee(tx, dy + 4, 26, T.accent)
  ui.text(dl, tx + 36, dy + 7, T.accent, "bold")
  local msg = ui.tr("Versecraft est gratuit. Si l'app te sert, tu peux m'offrir un café : ça aide à la garder à jour à chaque patch.")
  local _, lines = ui.fonts.small:getWrap(msg, lw - 4)
  local my = dy - #lines * ui.fonts.small:getHeight() - 8
  ui.wrap(msg, x + 16, my, lw - 4, T.dim, "small")
  -- objectif de financement en cours
  local goal = ui.tr("Objectif 1 : signer l'app (10 $ US / mois) pour enlever l'avertissement de Windows au téléchargement.")
  local _, gl = ui.fonts.small:getWrap(goal, lw - 4)
  local gy = my - #gl * ui.fonts.small:getHeight() - 8
  ui.wrap(goal, x + 16, gy, lw - 4, T.ok, "small")
  ui.text("Codé et entretenu par Viperhill", x + 16, gy - 24, T.accent, "bold")
  if ui.button("Fermer", x + 14, y + h - 46, lw, 32) then H.open = false end

  -- contenu
  local bx, bw = x + lw + 34, w - lw - 52
  local sec = H.SECTIONS[H.sec]
  ui.scroll_begin("help_body", bx, cy, bw + 10, h - (cy - y) - 14)
  local yy = cy
  ui.text(sec.title, bx, yy, T.text, "big", bw); yy = yy + 38
  local n = 0
  for _, e in ipairs(sec.body) do
    local kind = e[1]
    if kind == "h" then
      n = 0
      yy = yy + 8
      ui.rect(bx, yy + 3, 4, 14, T.accent)
      ui.text(ui.upper(e[2]), bx + 12, yy, T.accent, "bold", bw - 12); yy = yy + 26
    elseif kind == "p" then
      yy = yy + ui.wrap(e[2], bx, yy, bw, T.text) + 10
    elseif kind == "s" then
      n = n + 1
      ui.color(T.accent); lg.circle("fill", bx + 11, yy + 10, 11)
      ui.text(n, bx, yy + 1, T.bg, "bold", 22, "center")
      yy = yy + math.max(24, ui.wrap(e[2], bx + 32, yy, bw - 32, T.text)) + 10
    elseif kind == "t" then
      local th = ui.wrap(e[2], bx + 32, yy + 6, bw - 44, T.text)
      ui.rect(bx, yy, bw, th + 12, { T.accent2[1], T.accent2[2], T.accent2[3], 0.10 }, 3)
      ui.text("i", bx + 10, yy + 4, T.accent2, "bold", 12, "center")
      ui.wrap(e[2], bx + 32, yy + 6, bw - 44, T.text)
      yy = yy + th + 22
    elseif kind == "k" then
      ui.rect(bx, yy, 190, 24, T.panel2, 3)
      ui.text(e[2], bx, yy + 3, T.accent, "bold", 190, "center")
      ui.text(e[3], bx + 204, yy + 3, T.text, nil, bw - 204)
      yy = yy + 30
    end
  end
  ui.scroll_end(yy - cy + 20)
end

return H
