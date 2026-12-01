# Versecraft — présentation

> **Codé et entretenu par Viperhill** · version **0.61** · Windows · English / français
> Soutenir le projet : https://buymeacoffee.com/viperhill
> *Version française. Le document de référence est en anglais : [DEVELOPMENT.md](DEVELOPMENT.md)*

---

## Ce que c'est

Versecraft t'aide à **fabriquer (crafting) dans Star Citizen**. Tout part d'une question simple : *qu'est-ce que je veux fabriquer, et qu'est-ce qu'il me manque ?* L'app te donne les matériaux nécessaires, où les miner, où acheter ce qui ne se fabrique pas, et un configurateur de vaisseau qui envoie un setup complet au crafting.

- **Toujours à jour** : les données viennent de ton jeu installé, donc l'app suit chaque patch.
- **Sûre** : le jeu n'est jamais modifié.
- **Gratuite et open source** (GPL-3.0).

## Fonctionnalités

### Crafting
- Choisis Vaisseau, Équipement FPS ou Objets de mission, puis filtre la liste (catégorie, classe, grade, taille, poids, pièce ; type et famille pour les armes de vaisseau), ou cherche par nom, en anglais ou en français.
- Pour chaque plan : matériaux, quantités, qualité minimale, ce que tu as déjà en stock.
- Simulateur de qualité : l'effet de la qualité des matériaux sur l'objet, avant de fabriquer.
- Les missions qui donnent un plan (clique une mission pour ses détails), et les plans que tu possèdes déjà.

### File de craft et panier
- Tes projets groupés par vaisseau ou par setup, avec la liste de courses des matériaux.
- Ce qui ne se fabrique pas va dans un panier qui te dit où l'acheter, avec les prix et un itinéraire.

### Minage
- **Route de minage** : le moins d'arrêts possible pour aller chercher ce qui manque.
- **Scanner de signatures en direct** : l'app lit le nombre affiché par le scanner de minage et te dit quelle roche c'est, dans l'app ou dans un overlay au-dessus du jeu. Les roches avec un minerai dont tu as besoin sont marquées ★.
- **Vaisseaux de minage** (Prospector, MOLE, Golem, Hyun) : têtes et modules avec leurs stats, qualité de fabrication des lasers, et un simulateur de roche : tire une roche au hasard ou entre ton scan (composition et masse), vois l'effet de ton équipement et des gadgets, et si tu peux la casser.
- Fiches des minerais, des lieux et des raffineries.

### Inventaire et raffinage
- À la main ou par captures d'écran du gestionnaire de fret et de la raffinerie.
- Tes commandes de raffinage, avec le temps restant.

### Vaisseaux
- Configurateur : composants, qualités de fabrication, gestion de l'énergie, dégâts, défense, vol et quantique.
- Armes : DPS, alpha, dégâts par projectile, pénétration, portée, et si elles passent le blindage d'un vaisseau cible.
- Récupération (salvage) : têtes, modules et stockage ; tes mesures de récupération, faciles à partager avec la communauté ; un calculateur d'opération (RMC et aUEC à l'heure, solo ou avec un transporteur).
- Ton hangar de setups enregistrés, envoyés au crafting en un clic.

### Missions
- Parcours les contrats du jeu par guilde et par donneur, avec l'échelle des rangs, les missions débloquées à chaque rang et les séries de missions (quelle mission débloque la suivante).
- Pour chaque mission : lieux, réputation gagnée, objets et plans qu'elle peut donner.

### Aussi
- Tes plans possédés cochés tout seuls pendant que tu joues.
- Synchronisation entre tes ordinateurs.
- Interface en anglais ou en français.
- Avis quand une nouvelle version sort.
- Guide intégré (? ou F1).

## Configuration requise

- Windows 10 ou 11, Star Citizen installé sur le même PC (conseillé).
- Pour le scanner en direct et son overlay : le jeu en mode d'affichage **Borderless**.

## Historique des versions

| Version | Nouveautés |
|---|---|
| ≤ 0.35 | Crafting, file de craft, route de minage, inventaire, lieux, raffineries, synchro des plans, configurateur de vaisseau, hangar, panier avec prix. |
| 0.36 – 0.44 | Gestion de l'énergie interactive, setups dans la file, préréglages de qualité. |
| 0.45 – 0.53 | Chances de minage plus justes, lieux de Pyro, onglet Panier séparé. |
| 0.54 – 0.55 | Icône de l'app, version publique. |
| 0.56 | Import des plans avec le jeu en français, vue « Mes raffinages », anglais par défaut, avis de nouvelle version. |
| 0.57 | Scanner de signatures en direct avec overlay au-dessus du jeu. |
| 0.61 | Navigateur de missions (rangs et séries). Minage : qualité des lasers, roche entrée depuis ton scan, « peut-on la casser ? » et envoi de tes essais en jeu. Accessoires d'arme (jeu 5.0). Beaucoup plus léger pour ton PC pendant que tu joues. Open source (GPL-3.0) avec un paquet du code source. |
| 0.60 | Nouveau nom : Versecraft (anciennement SC Companion). Retirer (déséquiper) un composant de vaisseau. La synchro des plans lit les gros journaux du jeu sans figer. |
| 0.59 | Filtres du crafting, détails des missions, fiches minage et récupération, simulateur de roche, mesures et calculateur de récupération, alpha / pénétration / blindage des armes, ouverture plus rapide. |
| 0.58 | Vérifier les mises à jour dans les Réglages, préréglages de qualité MIN / 500 / 700 / 900 / MAX, objectif de financement. |

## Crédits

- Code et entretien : **Viperhill**.
- Données de jeu : Star Citizen (Cloud Imperium Games), lues dans ton installation.
- Prix : communauté **UEX** (uexcorp.space). Bandes de l'Aaron Halo : **CaptSheppard**.
- Modèle de résistance et d'instabilité des roches : recherche communautaire d'**Evergr3n** et **Mort13**.
- Gestion de l'énergie des vaisseaux : d'après la logique publiée par **erkul.games**.
- Composants libres : voir [THIRD-PARTY-LICENSES.txt](THIRD-PARTY-LICENSES.txt).

Star Citizen est une marque de Cloud Imperium Rights LLC. Versecraft est un outil de fan non officiel, sans lien avec Cloud Imperium Games ni Roberts Space Industries. Open source sous [GPL-3.0](LICENSE) ; le nom et le logo sont réservés ([TRADEMARKS.md](TRADEMARKS.md)).
