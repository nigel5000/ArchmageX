# ArchmageX (v2.7.12)

A unified collection of Stat Tracking and Quality of Life features for **World of Warcraft Forever** (`Interface: 16001`) inspired by Tesla and SpaceX dashboards.

## Flight-Deck Hub (`/amx`)
- **Single AddOn List Entry:** Installs as one clean **`ArchmageX`** addon with a single checkbox in WoW's AddOn List—toggle any optional module ON or OFF inside `/amx`.
- **Tesla Dash split view** with a pinned Core bay, organized module categories, custom icons for every module, a **Show Experimental Modules** filter (default OFF), and a shared minimap launcher button.
- **Spec Theme** dynamically re-accenting the flight deck across 27 class and specialization palettes (or classic Roadster Red).

## Core Suite (Always Active)
- **LevelTracker** — 1–60 leveling telemetry, Endgame multi-track charts, live popout, zone time breakdowns, and interactive **Journey View** map playback.
- **PersonalCombatStats** — Per-character combat totals, favorites, activity feeds, and historical tracking.
- **Gatekeeper** — WoW Forever dungeon key and raid attunement tracker with live quest, keyring, bag, and bank detection.
- **Loremaster** — Classic 1–60 dungeon quest & prerequisite lead-up tracker with live 4-state progress, faction/class auto-filtering, and search.
- **SettingsSync** — Share addon preferences, game settings, and keybindings across characters.
- **ErrorCollector** — Silent Lua error and blocked-action capture with copyable diagnostic reports.

## Combat & Casting Modules
- **Casting & Bars:** `PowerCastBar` (flight-deck cast bar, mana blocks, proc icons, Clearcasting scanner), `PowerCastCount`, `MaxRankBars`, `PaladinHUD` (vertical active Seal duration + customizable stacking cooldowns).
- **Nameplates:** `KillConfirmed` (execute & incoming cast/projectile/melee overlays), `RoguePlatePoints`, `SheepTimer`.
- **Unit Frames & Intel:** `DoubleTargetFrame`, `ShieldBar`, `AngryMobs`, `SpellPowerTooltip`, `TargetCombatStats`.

## Inventory, Questing & QoL Modules
- **Bags & Inventory:** `RollManager` (portrait 9:16 party/raid loot roll HUD, combat-safe Mini Roller, Autopass rules, unlimited Roll History), `OwnedItems`, `BagAutoSort`, `BagUpgradeHighlight`, `ClassReagentBags`.
- **Vendors:** `ReagentCaddy`.
- **Questing & Tools:** `QuestFlow` (InstantQuestFlow), `GreedIsGood`, `TinkerHDR`, `Toybox`, `ForeverTalentPlanner`, `MacroIconSearch`, `MouseTooltip`, `ProfessionTooltipInfo`, `LevelUpScreenshot`.

## Installation
1. Install via the **CurseForge App** (Project ID `1856720`), or extract the single `ArchmageX` folder from the release archive directly into your WoW Forever `Interface/AddOns/` directory.
2. Launch World of Warcraft Forever (`1.60.1`) and open `/amx` in-game.

## Patch Notes
- See [CHANGELOG.md](CHANGELOG.md) for full release notes across GitHub Releases and CurseForge.

## License & Third-Party Notices
- ArchmageX is licensed under the **MIT License** — see [LICENSE](LICENSE) (also bundled in `ArchmageX/LICENSE.txt`).
- Third-party MIT notices retained in shipped modules:
  - `ArchmageX/Modules/MacroIconSearch/LICENSE-WoWSims.txt` (WoWSims icon catalog)
  - `ArchmageX/Modules/LevelTracker/THIRD-PARTY-MAP-DATA-LICENSE.txt` (OpenMap map file-ID tables)

## Credits
- **Proudly built with AI.** Developed with **Antigravity (Gemini)**, with legacy credit to **ChatGPT (Sol & Astra)** for initial development.
