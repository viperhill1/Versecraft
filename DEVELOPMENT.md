# Versecraft — overview

> **Coded and maintained by Viperhill** · version **0.61** · Windows · English / français
> Support the project: https://buymeacoffee.com/viperhill
> *[Version française](DEVELOPPEMENT.md)*

---

## What it is

Versecraft helps you **craft in Star Citizen**. Everything starts from a simple question: *what do I want to craft, and what am I missing?* The app answers with the materials you need, where to mine them, where to buy what can't be crafted, and a ship configurator that sends a complete setup to crafting.

- **Always up to date**: the data comes from your installed game, so the app follows every patch.
- **Safe**: the game is never modified.
- **Free and open source** (GPL-3.0).

## Features

### Crafting
- Pick Ship, FPS gear or Mission items, then narrow the list with filters (category, class, grade, size, weight, piece; type and family for ship weapons), or search by name, in English or French.
- For each blueprint: materials, quantities, minimum quality, what you already have in stock.
- Quality simulator: see the effect of material quality on the item before crafting.
- Which missions give a blueprint (click a mission for its details), and which blueprints you already own.

### Craft queue and cart
- Your projects grouped by ship or setup, with the shopping list of materials.
- Items that can't be crafted go to a cart that tells you where to buy them, with prices and a route.

### Mining
- **Mining route**: the fewest stops to get what you are missing.
- **Live signature scanner**: the app reads the number shown by the mining scanner and tells you which rock it is, in the app or in an overlay on top of the game. Rocks with an ore you need are marked ★.
- **Mining ships** (Prospector, MOLE, Golem, Hyun): heads and modules with their stats, laser crafting quality, and a rock simulator: roll a random rock or enter your scan (composition and mass), see the effect of your setup and gadgets, and whether you can crack it.
- Guides for ores, locations and refineries.

### Inventory and refining
- By hand or from screenshots of the freight manager and the refinery.
- Your refining orders, with the time left.

### Ships
- Configurator: components, crafting qualities, power management, damage, defence, flight and quantum stats.
- Weapons: DPS, alpha, damage per projectile, penetration, range, and whether they get through a target ship's armor.
- Salvage: heads, modules and storage; your own salvage measurements, easy to share with the community; an operation calculator (RMC and aUEC per hour, solo or with a hauler).
- Your hangar of saved setups, sent to crafting in one click.

### Missions
- Browse the game's contracts by guild and contractor, with the rank ladder, the missions unlocked at each rank and mission series (which mission unlocks the next).
- For each mission: locations, reputation gained, items and blueprints it can give.

### Also
- Your owned blueprints ticked automatically while you play.
- Sync between your computers.
- English or French interface.
- Notice when a new version is out.
- Built-in guide (? or F1).

## Requirements

- Windows 10 or 11, Star Citizen installed on the same PC (recommended).
- For the live scanner and its overlay: the game in **Borderless** display mode.

## Version history

| Version | What's new |
|---|---|
| ≤ 0.35 | Crafting, craft queue, mining route, inventory, locations, refineries, blueprint sync, ship configurator, hangar, cart with prices. |
| 0.36 – 0.44 | Interactive power management, setups in the queue, quality presets. |
| 0.45 – 0.53 | Better mining odds, Pyro locations, separate cart tab. |
| 0.54 – 0.55 | App icon, public release. |
| 0.56 | Blueprint import with the game in French, "My refining" view, English by default, new version notice. |
| 0.57 | Live signature scanner with an overlay on top of the game. |
| 0.61 | Missions browser (ranks and series). Mining: laser crafting quality, rock entered from your scan, “can I crack it?” and in-game test reports. Weapon attachments (game 5.0). Much lighter on your PC while you play. Open source (GPL-3.0) with a source pack. |
| 0.60 | New name: Versecraft (formerly SC Companion). Remove (unequip) a ship component. Blueprint sync reads large game logs without freezing. |
| 0.59 | Crafting filters, mission details, mining and salvage cards, rock simulator, salvage measurements and calculator, weapon alpha / penetration / armor, faster start-up. |
| 0.58 | Check for updates from Settings, quality presets MIN / 500 / 700 / 900 / MAX, funding goal. |

## Credits

- Code and maintenance: **Viperhill**.
- Game data: Star Citizen (Cloud Imperium Games), read from your installation.
- Prices: **UEX** community (uexcorp.space). Aaron Halo bands: **CaptSheppard**.
- Rock resistance and instability model: community research by **Evergr3n** and **Mort13**.
- Ship power management: based on the logic published by **erkul.games**.
- Open-source components: see [THIRD-PARTY-LICENSES.txt](THIRD-PARTY-LICENSES.txt).

Star Citizen is a trademark of Cloud Imperium Rights LLC. Versecraft is an unofficial fan tool, not affiliated with Cloud Imperium Games or Roberts Space Industries. Open source under [GPL-3.0](LICENSE); the name and logo are reserved ([TRADEMARKS.md](TRADEMARKS.md)).
