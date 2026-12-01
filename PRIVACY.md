# Privacy / Confidentialité

**English**

Versecraft runs on your PC and keeps everything you enter (inventory, craft queue, blueprints, hangar,
settings) in the `data` folder next to the app. It has no account, no analytics and no telemetry, and it
never sends your data anywhere.

The app only connects to the internet to **download public data**, never to upload yours:
- **GitHub** (api.github.com): at start-up, checks whether a new version of Versecraft is out.
- **UEX** (api.uexcorp.space): when you click *Update*, downloads community shop prices.
- **scmdb.net**: only if Star Citizen is not installed on the PC, downloads game data instead.

Like any web request, these services see your IP address; see their own privacy policies.

Things that leave your PC only when **you** do them:
- *Send my tests* (mining) opens a pre-filled GitHub issue in your browser; nothing is sent until you submit it.
- *Cloud sync* copies your data to a folder **you** choose (for example OneDrive); Versecraft never sees that service.
- Links (support the project, GitHub) open in your browser.

The app reads the game's files and logs on your PC, read-only. It never modifies the game.

**Français**

Versecraft tourne sur ton PC et garde tout ce que tu entres (inventaire, file de craft, plans, hangar,
réglages) dans le dossier `data` à côté de l'app. Pas de compte, pas de statistiques, pas de télémétrie :
tes données ne sont jamais envoyées nulle part.

L'app se connecte à Internet seulement pour **télécharger des données publiques**, jamais pour envoyer les tiennes :
- **GitHub** (api.github.com) : au démarrage, vérifie si une nouvelle version de Versecraft est sortie.
- **UEX** (api.uexcorp.space) : quand tu cliques *Mettre à jour*, télécharge les prix des boutiques de la communauté.
- **scmdb.net** : seulement si Star Citizen n'est pas installé sur le PC, télécharge les données du jeu à la place.

Comme toute requête web, ces services voient ton adresse IP ; voir leurs propres politiques.

Ce qui quitte ton PC seulement quand **tu** le fais :
- *Envoyer mes essais* (minage) ouvre un ticket GitHub prérempli dans ton navigateur ; rien n'est envoyé tant que tu ne le soumets pas.
- La *synchro ☁* copie tes données dans un dossier que **tu** choisis (OneDrive, par exemple) ; Versecraft ne voit jamais ce service.
- Les liens (soutenir le projet, GitHub) s'ouvrent dans ton navigateur.

L'app lit les fichiers et journaux du jeu sur ton PC, en lecture seule. Elle ne modifie jamais le jeu.
