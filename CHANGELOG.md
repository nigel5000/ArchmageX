# ArchmageX Changelog

All notable player-facing changes to the **ArchmageX** suite for World of Warcraft Forever (`1.60.1`) are documented here.

## [2.7.15] - 2027-01-02

### Roll Manager (`0.1.15`)
- **Unified Dark Forged Obsidian Theme:** Darkened the Full Roll View, Mini Roller, Settings, Roll History, Autopass, and AutoGreed windows (including scroll wells, item cards, section panels, scrollbar tracks, status/queue pills, vote banners, switch off-tracks, and rarity/BoP/BoE pills) to match the canonical ArchmageX Forged Obsidian dark palette (`#07080A` hull, `#0C0E11` header, `#0A0B0E` section panels, `#0C0D10` cards, `#050507` wells).
- **Vibrant Roll Option Text Colors:** Replaced pastel/muted roll labels with crisp, high-saturation cockpit colors across buttons, party status badges, banners, tally bar, and chat alerts — **NEED** (`#29FF6B` electric emerald), **GREED** (`#2EDBFF` electric cyan), **PASS** (`#FF575C` vivid crimson), **Disenchant** (`#CC75FF` arcane violet), **Wait** (`#FFC224` amber-gold), and **BoP/BoE** badges (`#FF5761` / `#33E0FF`).

### Suite-Wide Dark Theme Unification (`ArchmageX Hub`, `Greed is Good 0.1.33`, `KillConfirmed 0.2.26`, `Paladin HUD 0.1.24`)
- Audited all 33 ArchmageX modules and aligned the remaining slightly lighter surfaces in the **ArchmageX Hub** (plus all 12 Hub-built module settings panels), **Greed is Good**, **KillConfirmed**, and **Paladin HUD** onto the exact same canonical Forged Obsidian surface palette (`#07080A` hull, `#0C0E11` header, `#0C0D10` cards, `#050507` wells) so every window across the suite matches seamlessly side by side.

## [2.7.14] - 2027-01-02

### Loremaster (`0.1.18`)
- **Paladin & Warlock Level 40 & 60 Class Mount Quests (`CLASS MOUNT QUESTS (LV 40 & 60)`):** Added a dedicated Class Mount section sorted directly beneath **`T0 UPGRADE CHAIN (TIER 0.5)`** (auto-shown for Paladins and Warlocks only, hidden for other classes), with every quest ID, optional city-trainer breadcrumb, and NPC coordinate verified against live **WoW Forever `1.60.1`**:
  - **Paladin (Lv 40 Summon Warhorse & Lv 60 Summon Charger):** Alliance (*The Tome of Nobility* `1661` + optional Ironforge breadcrumbs `4485/4486`, and the full 12-step *Lord Grayson Shadowbreaker* → *Judgment and Redemption* `7638–7647` Charger chain) and **WoW Forever Horde Paladin** (*A Paladin's Steed* `94971` + optional *Report to Danitha* `97022`, and the full 12-step *A Worthy Endeavor* → *Justice and Retribution* `97174–97185` Charger chain).
  - **Warlock (Lv 40 Summon Felsteed & Lv 60 Dreadsteed of Xoroth):** Both factions (*Summon Felsteed* `4490` with faction-filtered optional city breadcrumbs `4488/4487` & `3631/4489`, and the full 11-step *Rage of Blood* → *Dreadsteed of Xoroth* `7563–7631` chain with optional *Mor'zul Bloodbringer* `7562` faction breadcrumbs).

## [2.7.13] - 2026-12-30

### Gatekeeper (`0.1.11`) & Loremaster (`0.1.17`)
- **Fixed Scroll Getting Stuck Off-Screen & Auto-Reset to Top on Filter Changes:** Fixed the procedural `ScrollBar:SetMinMaxValues()` clamp bug where shortening a scrolled list (by changing filters, toggles, search text, or collapsing cards) silently clamped the scrollbar value to `0` without moving the list content back into view, leaving the viewport blank and unable to scroll up. Both windows now reset scroll cleanly to the top (`0`) whenever you change filter pills, category toggles, or search text, and always re-sync the list anchor whenever list height shrinks.

## [2.7.12] - 2026-12-30

### Greed is Good (`0.1.32`)
- **Fixed Net Worth Line Chart at Longer Timeframes (`1W / 1M / 3M / YTD / 1Y / All`):**
  - Replaced coarse close-only daily line points with a stitched multi-resolution, extrema-preserving line series (`candles1d` → `candles1h` → `candles15m`, bounded to `<= 140` compressed OHLC bins) that preserves intra-day High/Low peaks and places All-Time High (`athAt`) and All-Time Low (`atlAt`) at their exact timestamps so the line curve visibly reaches the dashed **ATH** line at default `1.0x` zoom without needing to zoom out.
  - Fixed start-of-day vs. end-of-day timestamp misalignment (which previously shifted daily close drops up to 24 hours left onto earlier level markers and created fake flatlines), rendering offline periods as flat shelves and extending the live curve cleanly up to the current time.
  - Fixed Lua flag-isolation bugs in `Chart.lua` so Net Worth mode toggles (`nwChartMode`, `nwFancyCandles`, `nwShowEMA`, `nwShowVolume`, `nwShowGrid`, `nwShowCrosshair`) never bleed from Session chart settings, and spaced Net Worth Line Mode X-axis date ticks evenly across time.

## [2.7.11] - 2026-12-30

### Loremaster (`0.1.16`)
- **Full Database-Wide NPC Location & Quest-Giver Audit (WoW Forever `1.60.1` Verified):** Audited every single dungeon quest, prerequisite lead-up, and Tier 0.5 step against live **WoW Forever `1.60.1`** map projections and Classic sources:
  - **T0 Upgrade Chain (Tier 0.5) Fixes:** Moved **Anthion Harmon** from `(76.2, 52.4)` to his true location directly outside the main **Stratholme** entrance in Eastern Plaguelands **`(26.1, 11.7)`** (using the Extra-Dimensional Ghost Revealer); corrected Steps 3–7 (*The Ectoplasmic Distiller*, *Hunting for Ectoplasm*, *A Portable Power Source*, *A Shifty Merchant*, *Return to Deliana / Mokvar*) to **Mux Manascrambler** in Gadgetzan (`Tanaris 52.5, 27.2`); corrected Step 11 (*Proof of Life*) to **Ysida Harmon** inside Stratholme Undead and Step 17 (*Anthion's Parting Words*) to **Anthion Harmon**; fixed Step 1 Alliance/Horde swapped samples (*Winterspring Blood* vs *Silithus Venom*), Step 8 (*Just Compensation*), Step 15 (*The Instigator's Enchantment*), Step 16 (*The Challenge*), Step 20/23 relic notes, Step 25 (*40 Blackrock Bracers + 1 Flask of Supreme Power*), and BRD/BRS *Three Kings of Flame* (`8961`) giver to **Bodley** inside Blackrock Mountain.
  - **Classic Dungeon Wrong-Zone / Wrong-NPC Fixes:** Fixed **Reginald Windsor** (`The Great Masquerade`, Stormwind City `73.6, 91.0`), **Rexxar** (`The Testament of Rexxar` & `Blood of the Black Dragon Champion`, Desolace `55.3, 68.5`), **Lord Banehollow** (`Xorothian Stardust`, Felwood `35.9, 44.4`), **Ott** (Horde `The Work of Grimand Elmore`, Hillsbrad Foothills `60.4, 26.2`), and **Harbinger Balthazad** (`Camp Mojache`, Undercity `63.9, 44.1`).
  - **WoW Forever `1.60.1` Reprojected Coordinates & Missing Coords/Names:** Updated all **28** Classic NPCs across **Stormwind City** (`17`), **Eastern Plaguelands** (`8`), and **Redridge Mountains** (`3`) from old Era coordinates to live WoW Forever `1.60.1` map projections, and added missing outdoor coordinates/NPC names for **11** Classic givers (including *Nalpak*, *Ebru*, *Hammertoe Grez*, *Cavindra*, *Franclorn Forgewright*, *Lothos Riftwaker*, *Warlord Goretooth*, and Sunken Temple's 4 Stormwind class trainers).

## [2.7.10] - 2026-12-30

### Greed is Good (`0.1.31`)
- **Subtle Hero Text Shadow (`Hero Text Shadow` & `Shadow Strength`):** Added a soft, feathered dark shadow scrim and strength-scaled text drop shadow behind the top-left hero telemetry readout (`-5g /hr` and the net/coin/loot subline) across the Live Popout, Full Ledger Session, and Net Worth charts so bright candlesticks and lines rising behind the numbers stay readable without harsh box edges. Configurable under **Settings → Hero Value Overlay** via **Hero Text Shadow** (default **ON**) and **Shadow Strength** (`10%–100%` in `5%` ticks, default **`55%`**), or via `/gig shadow [on|off|10-100]`.

## [2.7.9] - 2026-12-30

### Mouse Tooltip (`0.2.16`)
- **Use Fixed Location on Bags & Bank (`bagBankFixed`, default OFF):** Added a **Use Fixed Location on Bags & Bank** toggle (`/mtt bagbankfixed [on|off]`, default **OFF**) directly beside **Use Fixed Location on Action Bars** in `/amx` → Mouse Tooltip. Supports Blizzard separate bags, combined bags (`ContainerFrameCombinedBags`), classic & modern Bank (`BankFrame`, `BankSlotsFrame`, `BankPanel`, `ReagentBankFrame`, `AccountBankPanel`), and popular bag/bank addons — following the cursor when **OFF** or anchoring cleanly to your configured Fixed X/Y location when **ON** (while respecting scale/max-width overrides and **Use Default Tooltip Location**).

### Settings Sync (`0.1.26`)
- Added `bagBankFixed` to synced **Mouse Tooltip** preferences.

## [2.7.8] - 2026-12-30

### Mouse Tooltip (`0.2.15`)
- **Fixed Action Bar Tooltip Anchoring:** Action bar buttons (`MainActionBar`, `MultiBar*`, `PetActionBar`, `StanceBar`, `Override`/`Possess` bars, `SpellFlyout`, and supported third-party action buttons) are now positioned and scaled by Mouse Tooltip instead of falling back to Blizzard's separate default screen corner (while keeping Spellbook, forbidden frames, and non-action-bar protected frames strictly native and taint-safe).
- **Use Fixed Location on Action Bars (`actionBarFixed`, default OFF):** Added a **Use Fixed Location on Action Bars** toggle (`/mtt actionbarfixed [on|off]`, default **OFF**) directly above Fixed X/Y in `/amx` → Mouse Tooltip. When **OFF**, hovering spells/abilities on action bars follows your cursor (and moves to Fixed Location in combat if enabled); when **ON**, action bar tooltips anchor directly to your configured Fixed X/Y location.

### Settings Sync (`0.1.25`)
- Added `actionBarFixed` to synced **Mouse Tooltip** preferences.

## [2.7.7] - 2026-12-30

### Loremaster (`0.1.15`)
- **Dedicated T0 Upgrade Chain (Tier 0.5) Category:** Added a dedicated **`T0 UPGRADE CHAIN (TIER 0.5)`** section directly beneath **`WOW FOREVER DUNGEONS`** covering all **9 classes** alphabetically (29 chronological steps each across Stages 1–4, auto-filtered to your active character's class and faction, including WoW Forever `1.60.1` Horde Paladins, Alliance Shamans, and the Forever *Ash of Asharell* objective on *Three Kings of Flame*), with clickable `[Map]` locations on every step.
- **`T0 Upgrade` Visibility Toggle:** Added a default-ON **`T0 Upgrade`** toggle button directly to the right of **`All Level Ranges`** so you can show or hide the Tier 0.5 upgrade chain independently of dungeon quests.
- **Dynamic RNG Detection & Auto-Lock on Pickup:** RNG-assigned steps (Bodley's *Components of Importance* / *Left Piece* and *More Components of Importance* / *Right Piece* boss pairs) display an amber **`[RNG - Locks on Pickup]`** tag explaining the possible assignments until picked up, then automatically detect your assigned boss quest from your quest log or completion history and lock in a blue **`[Locked: <Boss>]`** tag with that boss's exact reagents and summon instructions (alongside the RNG gladiator note on *The Challenge* in BRD Arena).

## [2.7.6] - 2026-12-30

### TinkerHDR (`0.1.6`)
- **Bloom Intensity Slider (`bloomUserMult`):** Added **Bloom Intensity** (`0` to `1` in `0.1` ticks, Low FPS Impact) directly below **Fullscreen Bloom & Glow** under **Surface & Post-FX**, with an engine-safe hard `[0, 1]` clamp in the write layer so out-of-range values above `1` can never be sent to the client.

## [2.7.5] - 2026-12-30

### TinkerHDR (`0.1.5`)
- **One-Click Global Illumination Flush (`Flush GI` / `/thdr flushgi`):** Added a **Flush GI** footer button and macro-friendly `/thdr flushgi` (`/thdr flush`) command that cycles the active Global Illumination tier (`giQuality`, or `RAIDgiQuality` in raids with separate Raid Graphics) `Off → current tier` across a `0.15s` frame gap to clear DX12 temporal GI world-space glow blowouts without modifying saved profiles, originals, or your Undo stack. Includes combat deferral and automatic reload-mid-flush recovery so GI can never be left stuck Off.
- **Optional Auto-Flush GI on Alt-Tab Return (`Auto-Flush GI` / `/thdr autoflush [on|off]`):** Added an opt-in **Auto-Flush GI** toggle (default OFF; zero idle CPU when OFF) on the top utility bar that detects sustained low-FPS background frames (calibrated to `maxFPSBk`, immune to single freeze spikes and loading screens) followed by foreground recovery and automatically flushes GI out of combat.

## [2.7.4] - 2026-12-30

### TinkerHDR (`0.1.4`)
- **Fixed Scrollbar Click-and-Drag:** Upgraded TinkerHDR's right-deck scrollbar from a static indicator frame to an interactive vertical procedural `Slider` with thumb hover highlight, widened hit-rect, and synchronized mousewheel support on both the list and the scrollbar.

## [2.7.3] - 2026-12-30

### TinkerHDR (`0.1.3`)
- **Fixed Slider Click-and-Drag:** Stopped `RefreshUI` from hiding and re-showing active rows and slider hosts during `OnValueChanged`, added active thumb-drag protection (`_dragging` / `IsDraggingThumb`) and `fromSlider` lightweight status updates, and enlarged slider vertical hit-rects so every slider drags smoothly without dropping mouse capture.
- **Fixed Two-Way Pause & Compare:** `Pause & Compare` now snapshots the exact pre-pause live values of all active World, Raid, City (when active in a city), and companion CVars into `TinkerHDRDB.pauseRestore` — falling back to WoW's `GetCVarDefault` for settings locked via **Lock Current** — and restores every single CVar symmetrically when toggled back off.

## [2.7.2] - 2026-12-30

### TinkerHDR (`0.1.2`)
- **FPS Impact Color Bars & Labels:** Added color-coded left-edge FPS impact bars (**Green** = Low Impact, **Amber** = Medium Impact, **Red** = High Impact), inline impact labels (`Low Impact` / `Med Impact` / `High Impact`), hover tooltip ratings, and a compact left-rail **FPS IMPACT** legend across all 60 graphics CVars so you can immediately spot the biggest performance levers for World, City Mode, and Raid profiles.
- **Cleaner Override Highlighting & Banner Polish:** Moved the active-override Spec Theme accent pip to the right edge (with subtle accent border highlight) so it never collides with the left-edge FPS impact bar, and tightened the City profile banner subtitle so it never truncates.

## [2.7.1] - 2026-12-30

### TinkerHDR (`0.1.1`)
- **City Mode (Automatic Capital-City Profile):** Added a **City Mode** toggle (`/thdr city [on|off]`, default OFF) that automatically swaps to a separate sparse set of City graphics overrides whenever you enter a major capital city (Stormwind City, Ironforge, Darnassus, Orgrimmar, Undercity, Thunder Bluff, etc., strictly excluding instances) and restores your exact World settings on exit — including cross-character logout-in-city / login-out-of-city recovery and combat-lockdown deferral, while never touching `RAID*` CVars.
- **3-Profile Editor (`World` / `City` / `Raid`):** Added a **World | City | Raid** profile switcher bar (plus live zone indicator) so you can configure World, City, or independent `RAID*` graphics settings from anywhere; unedited City rows clearly display `Inherits World`, and editing any setting on the **Raid** tab automatically unlocks independent Raid tuning.
- **Game Defaults & Lock Current:** Added per-category and global **Game Defaults** buttons (`/thdr defaults`) that reset the active profile to WoW's native `GetCVarDefault` values (on the **City** tab, applies Blizzard defaults for cities without altering World), plus a **Lock Current** button (`/thdr lock`) to lock existing non-default `Config.wtf` values into **Keep Values** — all 100% undoable via the 30-step Undo stack.

## [2.7.0] - 2026-12-30

### New Module: TinkerHDR (`0.1.0`)
- **Advanced HDR & 3D Graphics CVar Console (`/thdr` / `/tinkerhdr`):** Added **TinkerHDR** as a bundled Tools & UI module styled in ArchmageX's SpaceX / Tesla Roadster Flight Deck aesthetic with live Spec Theme synchronization and zero Blizzard Settings panel taint.
- **7 Curated Graphics Categories (60 Verified CVars):** Organized into **HDR & Display** (`HDROutput`, `HDRBrightness`, `HDRPeakBrightness`, `HDRFactor`, `useHDRBrightness`, `useHDRPeakBrightness`, `RenderScale`, `LowLatencyMode`, `Contrast`, `Brightness`, `Gamma`), **Sky & Atmosphere** (`horizonStart`, `horizonClip`, `volumeFog`, `volumeFogLevel`, `sunShafts`, `weatherDensity`, `particulatesEnabled`), **Horizon & LOD** (`farclip` up to `50000`, terrain/WMO/entity LOD & cull controls), **Foliage & Flora** (`groundEffectDensity`, `groundEffectDist`, `groundEffectFade`), **Illumination & Shadows** (`maxLightCount`, `maxLightDist`, `giQuality` `0–4`, `SSAO`, `specular`, `shadowMode`, discrete `shadowTextureSize` `512 / 1024 / 2048`, `shadowNumCascades`, `shadowSoft`, `shadowBlendCascades`), **Fluids, FX & Physics** (`waterDetail`, `pbrLiquidDetail`, `rippleDetail`, `reflectionMode`, `refraction`, `particleDensity`, `particleMTDensity`, `graphicsSpellDensity`, `projectedTextures`, `physicsLevel`), and **Surface & Post-FX** (`textureFilteringMode`, `worldBaseMip`, `terrainMipLevel`, `OutlineEngineMode`, `ResampleSharpness`, `ffxGlow`, `ffxDeath`, `ffxNether`).
- **Precision Ranges & Untouched Default Preservation:** Uses exact discrete power-of-two pills for `shadowTextureSize` (`512`, `1024`, `2048` — never rounding `2048` to `2050`), supports WoW Forever `1.60.1`'s full `giQuality` (`0–4`) and `farclip` (`500–50000`) ranges, and preserves raw Windows HDR defaults (such as `203 nits` paper white) without snapping until edited (hold Shift on `-`/`+` for `1 nit` fine steps).
- **Safe Write Engine, Undo & A/B Pause:** Debounces slider writes (`0.35s`), verifies post-write readback (`0.15s`) to report client clamping, enforces relational haze/clutter bounds independently on normal and `RAID` twin CVars, hard-blocks unsafe CVars (`shadowrt`, `vrs*`, `bloomUserMult`, `RenderFormat`), queues combat edits until combat ends, provides a 30-step Undo stack (including after category/full resets), supports one-click **Pause & Compare** A/B toggling, and includes automatic conflict detection if another graphics addon is loaded.

## [2.6.26] - 2026-12-30

### Macro Icon Search (`0.1.6`)
- **Transmogrify & Universal Icon Picker Support:** Expanded Macro Icon Search to automatically attach to **Transmogrify** outfit & custom-set icon pickers (`Blizzard_Transmog`), **Equipment Manager** (`GearManagerPopupFrame` / `PaperDollFrame`), **Macros** (`MacroPopupFrame`), and any other Blizzard `IconSelectorPopupFrameTemplate` icon picker (such as Guild Bank or Bank tab pickers) via dynamic `IconSelectorPopupFrameTemplateMixin` hooking and container discovery.
- **Hardened Attachment & Provider Restore:** Added dropdown-optional search box anchoring (falls back cleanly above the icon grid if a picker hides or omits `IconTypeDropdown`), `iconDataProvider` fallback lookups, automatic unfiltered provider restoration on `OnHide`, and `/mis status` diagnostics.

## [2.6.25] - 2026-12-30

### Level Tracker (`1.0.61`)
- **Fixed XP Graph Compaction Flatlines During Long Dungeon Clears:** Replaced the shifting-bucket compactor in `CompactProgress` with step-chart L1 area pruning so repeated compactions on long levels never bulldoze trailing samples into a long flat line followed by a sudden vertical XP jump.
- **Live Current Level Step Restoration:** Enabled cached XP-step restoration from the lossless `levelXPAwards` log on the live **Current Level** chart and ETA forecast (in addition to **Level History**), automatically backfilling any previously compacted gaps on `/reload` without modifying saved data.

## [2.6.24] - 2026-12-28

### Paladin HUD (`0.1.23`)
- **Aligned Settings Selector Rows:** Stretched the **View Mode** and **Pod Border** button rows in `/phud` Settings so all three selector rows (**View Mode**, **Pod Border**, and **Icon Border**) share exact left/right alignment and uniform `4px` button gaps.

## [2.6.23] - 2026-12-28

### Paladin HUD (`0.1.22`)
- **Gunmetal Center Icon Border Option:** Added a **Gunmetal** (`5%` dark gunmetal gray) choice to Paladin HUD's **Icon Border** selector (**Theme** / **White** / **Gunmetal** / **Hidden**) in `/phud` and `/phud iconborder gunmetal`, subtly framing center bar icons and Ready Glow rims without pulling focus from the spell art.

## [2.6.22] - 2026-12-28

### Paladin HUD (`0.1.21`)
- **Center Icon Border Setting (`Theme` / `White` / `Hidden`):** Added an **Icon Border** selector directly below **Pod Border** in `/phud` Settings (and `/phud iconborder <theme|white|hidden>`) so you can style the center spell bar icons with a crisp 1px **Theme** border (default, live-synced to Spec Theme / ArchmageX Crimson), a clean 1px **White** border (also tinting Ready Glow white when enabled), or **Hidden** (completely borderless flush spell art with Ready Glow border rims hidden).

### Settings Sync (`0.1.24`)
- **Paladin HUD Icon Border Sync:** Newly saved profiles now include Paladin HUD's `iconBorderStyle` preference.

## [2.6.21] - 2026-12-28

### Paladin HUD (`0.1.20`)
- **Fixed Hammer of Wrath & Conditional Spell Usability Grey-Out:** Mode 3's **Focused Spell** Hero Pod and main Cooldown Bar slots now accurately grey out whenever a spell is not currently usable — including **Hammer of Wrath** when there is no valid attackable target, the target is dead, or the target is above its `20%` health threshold — both out of combat and in combat under WoW Forever `1.60.1` secret target health & player mana (`UnitHealthPercent` / `UnitPowerPercent` step curves).
- **Unusable / OOM Hero Pod Border Dimming:** While the Focused Spell is unusable or out of mana, its active Gold/Grey/Theme octagonal border dims to muted slate-grey and lights up automatically as soon as the spell becomes both funded and castable; main bar **Ready Glow** is similarly suppressed while unusable or OOM.

## [2.6.20] - 2026-12-28

### Greed is Good (`0.1.30`)
- **Looted Items Rarity Colors:** Item names in the Full Ledger's **Looted Items** list (both **This Session** and **All-Time History** tabs) now display in their WoW rarity color (Poor grey, Common white, Uncommon green, Rare blue, Epic purple, Legendary orange, Artifact gold, Heirloom cyan), resolving rarity for both newly looted and previously recorded items while softly dimming **Keep** and **Sold/Gone** rows so rarity stays recognizable at a glance.

## [2.6.19] - 2026-12-28

### Paladin HUD (`0.1.19`)
- **Fixed Combat Forbidden-Object Errors When Adjusting Settings:** Changing Paladin HUD settings (such as View Mode, Icon Spacing, Button Padding, Pod Border Color, or Text Sizes) or receiving theme/Seal updates during combat no longer throws `calling 'ClearAllPoints' on bad self (Attempt to access forbidden object)` on Blizzard's native `AuraContainer` Seal slot button. Protected/forbidden Seal slot and HUD frame updates are now cleanly guarded and automatically synchronized as soon as combat ends (`PLAYER_REGEN_ENABLED`).

### Error Collector (`0.1.11`)
- **Call Stack Capture for Blocked & Forbidden Actions:** `ADDON_ACTION_BLOCKED` and `ADDON_ACTION_FORBIDDEN` entries now capture the first-occurrence Lua call stack when available so blocked protected actions identify the exact calling file and line in exported reports.

### Toybox (`0.1.11`)
- **Combat-Safe Addon Prefix Registration:** Cached `AMXTOY` prefix registration once confirmed and deferred any late `RegisterAddonMessagePrefix` retries out of combat (`PLAYER_REGEN_ENABLED`) so combat jumps never invoke prefix registration during combat lockdown.

### Bag Auto Sort (`0.1.5`)
- **Defer Sorting While Looting:** Opening bags while a loot window is active now defers `C_Container.SortBags()` until `LOOT_CLOSED` (resuming automatically if bags are still open), avoiding slot churn while looting and preventing third-party loot-tracking addons from faulting on empty bag slots.

## [2.6.18] - 2026-12-27

### Toybox (`0.1.10`)
- **Nostalgic Jump 1 - 25% Volume:** Added a quieter **25% Volume** (`-13.5 dB`) option to the **Nostalgic Jumps** sound dropdown (80 pre-baked 44.1 kHz Ogg Vorbis files covering self + all 15 spatialized ally slots across all 5 pitch-variance steps).

## [2.6.17] - 2026-12-27

### Toybox (`0.1.9`)
- **Fixed Multiplayer Nostalgic Jumps Comms & Range Fallbacks:** Fixed multiple WoW Forever (`1.60.1`) issues that could prevent friends from hearing each other's jumps:
  - Added ungrouped **`GUILD`** and silent friendly-target **`WHISPER`** broadcasting (since Blizzard blocks `"SAY"` addon messages on `1.60.1`), plus friendly nameplate unit resolution (`C_NamePlate`).
  - Added a `C_Map` zone-coordinate spatialization fallback and secret-safe `UnitInRange` + `UnitIsVisible` fallback so party/raid members in dungeons, cities, or combat are never silently dropped when `UnitPosition` or `UnitInRange` returns restricted/secret values.
  - Hardened `RegisterAddonMessagePrefix` (retries cleanly if an early call returns `false`) and guarded secret `CHAT_MSG_ADDON` prefixes and `SendAddonMessage` return values.
  - Added `TX`/`RX` multiplayer telemetry to `/tb debug` and a `/tb ping` command to test group/guild/target jump comms on demand.

## [2.6.16] - 2026-12-27

### Greed is Good (`0.1.29`)
- **Prompt Reset on Login (`Yes - Reset / No - Keep`):** Replaced silent automatic session resets on fresh login with a compact **Welcome Back** `Yes - Reset / No - Keep` prompt matching the instance-entry prompt (preserving your previous session unless you click **Yes - Reset**, skipping already-fresh `0g` sessions, never prompting on `/reload` or zone transitions, and never double-prompting when logging in inside an instance). Controlled by **Settings → Prompt Reset on Login** (default ON).

## [2.6.15] - 2026-12-27

### Greed is Good (`0.1.28`)
- **Real-Time Animated Playback (Zero Future Ahead of Play Line):** During both **Session** and **Net Worth** playback, candlesticks (bodies, wicks, volume bars, EMA trend line), smooth **Line Mode** curves + gradient area fills, and the right-axis live pointer now animate live left-to-right at the play line — nothing is drawn ahead of the play line (future candles, future line segments, future Net Worth level-up markers, and Session forecast cones stay completely hidden until reached).
- **Skip Dead Space Toggle (`Skip Dead`):** Added a **`Skip Dead`** button directly on both Playback Bars (and **Settings → Ledger Playback → Skip Dead Space During Playback**, default OFF) to jump smoothly past idle/flat stretches between events so playback delivers event ticks with no dead delay while still pacing cleanly with your chosen speed (`1x..1200x`).

## [2.6.14] - 2026-12-27

### Toybox (`0.1.8`)
- **Play Others' Jumps Uses Your Selected Sound:** When another broadcasting ArchmageX player jumps nearby, **Nostalgic Jumps** now always plays **your own currently selected jump sound (and volume level)** spatialized at their location and direction rather than the sender's chosen sound.

## [2.6.13] - 2026-12-27

### Greed is Good (`0.1.27`)
- **Full Ledger & Net Worth Playback:** Added a clean, simple playback bar directly below both the **Session** and **Net Worth** charts in the Full Ledger window (`/gig full` / `/gig nw`) with **Play/Pause**, **Live**, clickable/draggable scrubber, timestamp readout, and the exact same speed presets as Level Tracker's Journey View (`1x / 2x / 5x / 10x / 30x / 60x / 120x / 300x / 600x / 1200x`, default `120x`, no looping or trim handles).
- **Floating Backward-Drifting Gold Event Popups:** Toggleable **Event Popups** (default ON, via the **Popups** bar pill or **Settings → Ledger Playback**) pop up from the bottom of the graph above the playback cursor and float slightly backward as they rise inside the chart window, showing each sale, repair, vendor purchase, AH payout, coin change, or loot icon with its gold-colored decimal value below (`<1s` displays as `<0.01g`, `1g 50s` displays as `1.5g`).
- **Built-in Playback Sound Effects:** Toggleable **Playback Sound Effects** (default ON, via the **SFX** bar pill or **Settings → Ledger Playback**) play WoW's built-in repair, coin/sale, vendor, and loot sounds (cleanly burst-throttled and muted while scrubbing) as events pass the playback cursor.

## [2.6.12] - 2026-12-27

### Paladin HUD (`0.1.18`)
- **Last-Used Seal Inactive Icon (Default: Seal of Righteousness):** When no Seal is active, the desaturated grey Seal bay now displays the icon of your last-used Seal (automatically captured from Seal casts—even in combat—and active Seal auras, and persisted across reloads), defaulting to **Seal of Righteousness** if none has been used or detected yet.
- **Always-Show Icon Spacing (`0–20px`, Default `4px`):** Added an indented **Icon Spacing** stepper under **Always Show Selected Spells (A–Z)** in `/phud` Settings (and `/phud spacing <0-20>`) to control the exact gap between spell buttons while Always Show is enabled (reverting to the standard `4px` gap when Always Show is off).

### Settings Sync (`0.1.23`)
- **Paladin HUD Icon Spacing Sync:** Newly saved profiles now include the Paladin HUD Always-Show `iconSpacing` preference.

## [2.6.11] - 2026-12-26

### Paladin HUD (`0.1.17`)
- **Removed Inner Square Glow Box on Mode 3 Focused Spell Pod:** Removed the rectangular Ready-to-Cast Glow overlay (`focusSlot.readyGlow`) from the octagonal Focused Spell Hero Pod so no inner square frame appears on top of the spell icon while **Subtle Ready-to-Cast Glow** is enabled (keeping Ready Glow intact on the square main cooldown bar slots).

## [2.6.10] - 2026-12-26

### Paladin HUD (`0.1.16`)
- **Fixed Octagonal Pod Corner Bleed:** Eliminated the tiny dark square tips poking outside the 4 chamfered corners of the Seal and Focused Spell pods by replacing Blizzard's square-shaped `talents-node-square-mask` dependency with pure geometric containment (`75×75` Hero / `42×42` Mode 1) where every icon, backing, cooldown swipe, and glow terminates strictly inside the opaque `2px` colored + `1px` outer black octagonal rim.

## [2.6.9] - 2026-12-26

### Paladin HUD (`0.1.15`)
- **Crisp `2px` Octagonal Pod Outlines:** Replaced the stretched bitmap talent border on the Seal and Focused Spell pods with a razor-sharp `2px` procedural mitered octagonal outline (with `1px` outer black framing) that matches the main spells bar's `2px` top stripe in both thickness and exact **Theme** color across Modes 1, 2, and 3, while expanding the visible icon interior and removing the thick inner black gutter.

## [2.6.8] - 2026-12-26

### Paladin HUD (`0.1.14`)
- **View Modes 2 & 3 (Large Seal Pod & Twin Hero Pods):** Added selectable **View Mode** (`Mode 1` Compact default, `Mode 2` Large `68×68` Seal Hero Pod flanking a sleek middle spells bar, `Mode 3` Twin `68×68` Hero Pods with Active Seal on one side and a dedicated **Focused Spell** pod on the opposite side) supporting both Horizontal and Vertical orientations (`/phud mode <1|2|3>`).
- **Focused Spell Slot (Mode 3):** Added a compact **Focus** button on every spell row in `/phud` (and `/phud focus <spell|clear>`) to assign one spell to the Mode 3 Focused Spell Hero Pod — automatically excluding it from the main cooldown block while giving it full cooldown swipe, hero-scaled timer/hotkey/Power Cast Count, OOM grey-out, and Ready Glow parity.
- **Force Horizontally Centered + `±5px` Offset:** Added **Force Horizontally Centered** (default OFF, `/phud center [on|off]`) to keep Paladin HUD centered horizontally on screen while still allowing free vertical dragging when unlocked, paired with a **Center X Offset** control (`-600px` to `+600px` in `5px` ticks, `/phud offset <px>`).
- **Selectable Pod Border Color (Gold / Grey / Theme):** Added **Pod Border** color choices (**Gold** default, **Grey**, or **Theme** synced live with Spec Theme / ArchmageX Crimson, `/phud border <gold|grey|theme>`) for active Seal and Focused Spell pods.

### Settings Sync (`0.1.22`)
- **Expanded Paladin HUD Profile Coverage:** Newly saved profiles now include Paladin HUD View Mode, Focused Spell, Force Horizontally Centered, Center X Offset, Pod Border Color, Button Padding, and text size settings.

## [2.6.7] - 2026-12-26

### Toybox (`0.1.7`)
- **Separate "Broadcast My Jumps" & "Play Others' Jumps" Controls:** Split multiplayer jump audio into two independent toggles in **Toybox → Nostalgic Jumps** — **Broadcast My Jumps** (default **ON**, `/tb broadcast [on|off]`) shares your jumps whenever Nostalgic Jumps is active, while **Play Others' Jumps** (default **OFF**, `/tb others [on|off]`) independently controls hearing spatialized jump audio from nearby broadcasting ArchmageX players.

## [2.6.6] - 2026-12-26

### Toybox (`0.1.6`)
- **Fixed Spam-Jump Mid-Air Double Sound:** Replaced the `OnUpdate` airborne watcher and `0.72s` race bypass with a pure `IsFalling()` mid-air guard + `0.08s` pre-takeoff debounce (live telemetry confirmed WoW Forever `1.60.1` reports `IsFalling() == false` on grounded jumps and `true` on every mid-air Spacebar press), eliminating mid-air double sounds completely at `0%` CPU while keeping `PlaySoundFile` fallback and `/tb debug [on|off]`.

## [2.6.5] - 2026-12-26

### Toybox (`0.1.5`)
- **Fixed Occasional Silent Jumps (Landing-Frame Bunny-Hop Race & Fallback):** Fixed a same-frame landing + jump race where touching down and pressing Spacebar on the exact same frame before `OnUpdate` cleared `airborne` could drop ~1 in 10–15 consecutive jumps (`seenAir` guard + `0.72s` landing-frame recovery), verified `PlaySoundFile`'s `willPlay` return with automatic `0%` center-file fallback if a pitch variant ever fails to play, and added `/tb debug [on|off]` jump telemetry.

## [2.6.4] - 2026-12-26

### Toybox (`0.1.4`)
- **5-Step Pitch Variance (`±2%`, Self + Ally, Default ON):** Added UE5-style subtle pitch modulation (`-2%`, `-1%`, `0%`, `+1%`, `+2%`) across self jumps and all 15 spatialized ally slots for every Nostalgic Jump 1 volume bank (`100%`, `75%`, `50%`), driven by no-immediate-repeat RNG so consecutive hops never sound identical. Enabled by default with a console-only toggle (`/tb pitch [on|off]`, no extra UI clutter).

## [2.6.3] - 2026-12-26

### Toybox (`0.1.3`)
- **Separate Mounted Jump Sound Setting (Default OFF, "Coming Soon!"):** Added an independent **Mounted Jump Sound** card in **Toybox → Nostalgic Jumps** with its own ON/OFF toggle (default **OFF**, `/tb mounted [on|off]`) and dropdown currently populated with **"Coming Soon!"** (silent placeholder that plays and broadcasts no audio). Jumping while mounted is now cleanly separated from on-foot jumps via `IsMounted()`.

## [2.6.2] - 2026-12-26

### Toybox (`0.1.2`)
- **Nostalgic Jump 1 Volume Variants (100% / 75% / 50%):** Renamed **Nostalgic Jump 1** to **Nostalgic Jump 1 - 100% Volume** and added pre-baked **Nostalgic Jump 1 - 75% Volume** (`-3.5 dB`) and **Nostalgic Jump 1 - 50% Volume** (`-7.5 dB`) entries to the **Jump Sound** dropdown (each with its own full mono + 15-variant spatialized stereo ally sound bank).

## [2.6.1] - 2026-12-26

### Toybox (`0.1.1`)
- **Instant Jump Audio (`0 ms` Trigger) & Rapid Overlapping Hops:** Removed the `0.05s` deferred verification timer so **Nostalgic Jumps** fires synchronously on frame 0 when you press Spacebar, switched the airborne landing watcher to exact-frame landing detection (still `0%` CPU while grounded), shrunk the same-frame debounce from `0.25s` to `0.05s` so rapid uphill hops and bunny-hops trigger and overlap cleanly, and added a `HasFullControl()` guard to ignore stunned/feared Spacebar presses.

## [2.6.0] - 2026-12-26

### New Module: Toybox (`0.1.0`)
- **Tesla-Inspired Novelty Deck (`/toybox`, `/tb`):** Added **Toybox** as a default module in **Tools & UI** (`32` total modules) with a custom unified-frame icon. Clicking **Toybox** in `/amx` opens its dedicated SpaceX / Roadster Toybox window ready to house playful sub-modules.
- **Nostalgic Jumps (Sub-Module, Default OFF):** Plays a crisp retro jump sound effect (`Nostalgic Jump 1`, encoded as 44.1 kHz Ogg Vorbis) whenever your character leaps, using a zero-taint `JumpOrAscendStart` post-hook with smart filtering that ignores mid-air Spacebar mashing, swimming, flying, taxis, standing up from sitting, and walking off ledges. Includes a **Jump Sound** dropdown with a live **Test** button and **SFX / Master / Dialog** channel selection.
- **Play Other Players' Jumps (Default OFF, Mutual Opt-In):** Optional sub-setting that plays pre-baked spatialized stereo jump variants (left/right stereo panning + distance attenuation outdoors, range-tiered soft audio indoors) from nearby ArchmageX players who also have **Nostalgic Jumps** and **Play Other Players' Jumps** enabled.

## [2.5.8] - 2026-12-25

### Gatekeeper (`0.1.10`)
- **Full Loremaster QoL Parity:** Brought every recent Loremaster quality-of-life upgrade to Gatekeeper:
  - **Clickable `[Map]` Waypoints & Layering:** Left-click any step giver line to open the World Map cleanly on top of Gatekeeper (`MEDIUM` strata) and set a TomTom waypoint + native map pin (inside-dungeon steps fall back to their entrance); Right-click or Shift-click to open the copyable `/way` Waypoint Popup on top (`DIALOG` strata).
  - **Hover-Only Dark-Yellow `SHARE` Button:** Hovering over any acquired attunement quest step reveals a dark-yellow `SHARE` button below the status pill to share with your party via native WoW Quest Share (hidden when unhovered or on unacquired/completed/item steps; greyed out with tooltip reason when solo, non-shareable, or in combat).
  - **5-State Step Progress, `SKIPPED` Breadcrumbs & Green `Done` Indicators:** Differentiates `ON QUEST` (0 progress), `IN PROGRESS` (partial objectives), emerald-green `DONE` (`Ready to Turn In`), `COMPLETED`, and muted `SKIPPED` (for bypassed optional breadcrumbs), with live objective lines, cozy `>= 56px` step rows, live `NEEDED`/`ATTUNED` filter counts, and consistent dash (`-`) separators across all cards, telemetry bars, and `/gk status`.
- **Conditional Minimum Pickup Level:** Displays a red `[Req Lv X]` badge and `- Req Lv X` hint on attunement steps and card subtitles whenever your character is below the required level to pick up that step, and hides it completely once you reach or exceed that level.

### Loremaster (`0.1.14`)
- **Conditional Minimum Pickup Level:** Updated quest rows and prerequisite rows to show red `[Req Lv X]` / `- Req Lv X` (including alongside `- Needs prerequisite:`) only when your character is below the minimum pickup level, and hide level-requirement tags completely once you are at or above that level.
- **Consistent Dash (`-`) Separators:** Normalized remaining middot (`·`) separators across header tags, dungeon metadata, giver status hints, active objective lines, footer text, and waypoint popups to dashes (`-`).

## [2.5.7] - 2026-12-25

### Roll Manager (`0.1.14`)
- **Lockboxes, Craftsman's Writs & Crafting Crates Categories (All Default OFF):** Added three separate **Autopass** and **AutoGreed** category toggles — **Lockboxes** (Iron/Steel/Mithril/Thorium/Eternium Lockboxes, Locked Chests, Junkboxes, Strongboxes, and tooltip-locked boxes), **Craftsman's Writs** (WoW Forever Sealed Apprentice's/Journeyman's/Expert's/Artisan's/Master's Writs and Classic Craftsman's Writs), and **Crafting Crates** (WoW Forever Waylaid Crates, Waylaid Supplies, and crafting supply crates). Each category is excluded from generic **Junk** and **Crafting Items** rules so they never interfere with one another, and AutoGreed continues to override Autopass on conflicts.

## [2.5.6] - 2026-12-25

### Greed is Good (`0.1.26`)
- **Fixed Net Worth Level-Up Marker Alignment:** Fixed an off-by-one bug where Net Worth vertical level lines (`LvXX`) in Candlestick Mode snapped forward onto the *next* candle whenever a level-up happened in the second half of a candle bucket (for example, hitting a level at `:42` of an hour snapped to the next hour's candle instead of the candle containing `:42`). Level lines now match the exact containing candle bucket `[t, t + tf)`, with midpoint fallback for unrecorded gaps and clean omission of scrolled-off markers.

## [2.5.5] - 2026-12-24

### Mouse Tooltip (`0.2.14`)
- **Use Default Tooltip Location:** Added a **Use Default Tooltip Location** toggle (default off, also via `/mtt defaultlocation [on|off]`) next to **Enable Mouse Tooltip** that disables both cursor-following and the custom fixed combat/hover-leave location override — keeping Blizzard's native tooltip placement intact while still letting you use **Override Tooltip Scale**, **Limit Max Tooltip Width**, custom linger/fade timing, and map auto-hide.

### Settings Sync (`0.1.21`)
- Added Mouse Tooltip's `defaultLocation` preference to synced suite profiles.

## [2.5.4] - 2026-12-24

### Mouse Tooltip (`0.2.13`)
- **Limit Max Tooltip Width (Mutually Exclusive with Fixed Scale Override):** Added a **Limit Max Tooltip Width** toggle (default off) and **Max Tooltip Width** slider/stepper (`160px` to `600px` in `10px` ticks, default `280px` matching a standard hover) in Mouse Tooltip settings and via `/mtt maxwidthoverride [on|off]` and `/mtt maxwidth <160-600>`. Strictly either-or with **Override Tooltip Scale** (enabling one automatically disables the other). Dynamically scales oversized `GameTooltip` and comparison tooltips (`ShoppingTooltip1`/`2`) behind the scenes so they stay at your configured width cap, while keeping smaller hovers at crisp native scale and restoring native scale cleanly on hide or disable.

### Settings Sync (`0.1.20`)
- Added Mouse Tooltip's `maxWidthOverride` and `maxWidth` preferences to synced suite profiles.

## [2.5.3] - 2026-12-24

### Mouse Tooltip (`0.2.12`)
- **Tooltip Scale Override (`2.5%` Ticks):** Added an optional **Override Tooltip Scale** toggle (default off) and a **Tooltip Scale** slider/stepper (`50%` to `200%` in exact `2.5%` ticks, default `100%`) in Mouse Tooltip settings and via `/mtt scaleoverride [on|off]` and `/mtt scale <50-200>`. Scales `GameTooltip` and comparison tooltips (`ShoppingTooltip1`/`2`) while keeping screen-edge clamping and fixed combat positioning accurate, defers protected combat edits cleanly, and restores your original native tooltip scale whenever the override or Mouse Tooltip is turned off.

### Settings Sync (`0.1.19`)
- Added Mouse Tooltip's `scaleOverride` and `scale` preferences to synced suite profiles.

## [2.5.2] - 2026-12-24

### InstantQuestFlow (`0.1.14`)
- **Dedicated Flight Deck Debug Log Window (Zero Chat Spam):** Moved debug logging out of chat into its own Error-Collector-style **InstantQuestFlow Debug** window (`QuestFlowDebugWindow`) with a scrollable, copyable log buffer (400-entry ring buffer), **Logging: On/Off** toggle, **Clear Log**, **Refresh**, and **Select Text** (`Ctrl+C`) controls. Open anytime via `/qf debug` or the **Open Debug Log** button in InstantQuestFlow settings; use `/qf debug on|off|clear` from chat.

### Greed is Good (`0.1.25`)
- **Configurable Cycle Timeframes:** Added a **Cycle Timeframes** pill row (`1m`, `5m`, `15m`, `30m`, `1h`) in **Settings → Session & Colors** so you can disable any timescales you never want to cycle through (for example, turning off `1h` skips it cleanly when clicking the Popout timeframe button). At least one timescale is always kept enabled, and disabling the currently active timescale automatically switches to the next enabled interval.

## [2.5.1] - 2026-12-24

### ArchmageX Suite Icons (`2.5.1`)
- **Refined Gatekeeper, Level Tracker, and Macro Icon Search Icons:** Updated three module icons inside the unified `PowerCastCount` beveled frame for cleaner `38×38` Hub readability — **Gatekeeper** (stout, chunky gilded ruby-crest master key), **Level Tracker** (cobalt ocean map, gold/silver compass with crimson North pointer, and glowing Journey View world-green `#57E891` aerospace swoosh & star), and **Macro Icon Search** (clean horizontal Warcraft action-bar strip with a bold golden magnifying glass enlarging the crossed-swords macro icon).

## [2.5.0] - 2026-12-24

### ArchmageX Suite Icons (`2.5.0`)
- **Complete Semantic Icon Redesign (All 31 Modules):** Redesigned all 31 bundled module icons with rich, natural semantic colors tailored to each module's purpose (keeping the signature main **ArchmageX** emblem unchanged), unified inside a single clean beveled gunmetal-steel outer frame with strict inside-border containment for crisp legibility at `38×38` Hub scale.

### ArchmageX Hub (`2.5.0`)
- **10% Larger Default Hub (`1168×657`) & Dual-Mode Corner Resizing:** Increased the default `16:9` Hub window by 10% and added a bottom-right corner resize grip matching Greed is Good's scaling behavior — **Drag** for uniform `16:9` resizing in `5%` ticks (`70%–200%`) or **Shift + Drag** for independent non-uniform Width and Height stretching at crisp native `1.0` scale. The Core bay, category rail, and footer stay cleanly anchored while the optional module deck dynamically reflows across `1–4` columns with a live `%` readout badge. Custom Hub dimensions persist across reloads, sync via Settings Sync, and reset via `/amx resetsize` or `/amx position`.

### Combo Point Plates (`0.2.0`)
- **Renamed from Rogue Plate Points & Full Feral Druid Support:** Renamed **Rogue Plate Points** to **Combo Point Plates** with full **Feral Druid** support while preserving `RoguePlatePointsDB` losslessly so all existing Rogue settings (shape, color, sizing, offsets, Energy Bar, and Settings Sync profiles) carry over automatically and work immediately on Druids.
- **Cat Form Auto-Gating & Druid Finisher Thresholds:** Automatically shows combo points and the optional Energy Bar when shifted into **Cat Form** and hides them in Caster, Bear, or Travel forms (while `/cpp test` previews even out of Cat Form). Added **Ferocious Bite** (direct hit) and **Rip** (full bleed) finisher thresholds with Classic/Forever spellbook rank lookup and independent per-class 2-finisher caps, plus the new `/cpp` slash command (`/rpp` remains a working alias).

## [2.4.64] - 2026-12-24

### ArchmageX Hub (`2.4.64`)
- **Error Collector & Settings Sync Header Utility Buttons:** Moved **Error Collector** and **Settings Sync** out of the pinned Core card bay into two matching `24×24` square procedural icon buttons directly to the left of the **Patch Notes** button in the top-right header (with live Spec Theme accents, hover tooltips, and one-click access while preserving `/amx errors`, `/amx sync`, and total module counts).
- **Single-Row 4-Card Alphabetical Core Bay:** Restored the pinned **Core** bay to a single horizontal row of 4 cards sorted alphabetically left-to-right (**Gatekeeper**, **Level Tracker**, **Loremaster**, **Personal Stats**), freeing extra vertical space for the category rail and optional module deck below.

## [2.4.63] - 2026-12-24

### InstantQuestFlow (`0.1.13`)
- **Reward-Page Safety Hardening:** Added extra guards before completing a reward page: immediately stops the retry watch when multiple reward choices are present, holds the window manual whenever Blizzard's "Choose one of these rewards" header (`QuestInfoRewardsFrame.ItemChooseText` / `QuestRewardItemChooseText`) is visible, leaves coin-cost turn-ins (`GetQuestMoneyToGet() > 0`) manual so Blizzard's confirmation popup works normally, and waits if `QuestFrameCompleteQuestButton` is disabled.
- **WoW Forever `GOSSIP_CLOSED` Session Preservation:** Preserves the active conversation session (including Right Shift manual overrides, trivial-quest flags, and repeatable turn-in guards) across WoW Forever `1.60.1`'s double `GOSSIP_CLOSED(false)` → Quest transitions instead of wiping state mid-interaction.
- **Opt-In Debug Chat Logging (`/qf debug`):** Added a **Debug Chat Logging** toggle in InstantQuestFlow settings and `/qf debug [on|off]` (default off) that logs live quest/gossip events, reward choice counts, step decisions, and quest-window `UI_ERROR_MESSAGE` / system failure messages to chat with zero overhead when off.

## [2.4.62] - 2026-12-24

### Greed is Good (`0.1.24`)
- **Full Ledger Graph-Growing Dual-Mode Resize (Uniform 16:9 & Shift+Drag Stretch):** Added a bottom-right corner resize grip to the **Full Ledger** main window (both **Session** and **Net Worth** tabs) that resizes in crisp `5%` ticks (`70%–200%`) at native `1.0` UI scale — **Drag** normally for uniform aspect-locked `16:9` growth or **Shift + Drag** for independent non-uniform Width & Height stretching. Instead of scaling up fonts and chrome, the top header, Net Worth toolbar, and bottom telemetry/history cards stay fixed crisp height while the **Session** and **Net Worth** graphs grow smoothly to fill the extra space and bottom cards & 3×2 KPI tiles reflow cleanly across the new width. Custom size and window position persist automatically and reset via **Settings → Reset Size** or `/gig resetsize`.

## [2.4.61] - 2026-12-23

### Greed is Good (`0.1.23`)
- **Moved Popout Zoom Reset Button to Bottom Footer Bar:** Docked the Popout's clickable vertical-zoom reset badge (e.g. `0.4x` / `1.6x`) cleanly inside the bottom footer bar directly to the left of the forecast/window readout (with non-overlapping left-text clamping), keeping the chart canvas 100% unobstructed while zoomed.

## [2.4.60] - 2026-12-23

### Greed is Good (`0.1.22`)
- **Match Current Candle Color (Default ON):** Added a **Match Current Candle Color** toggle under **Settings → Chart Colors** (enabled by default). In Candlestick Mode across the Popout, Full Ledger Session, and Net Worth charts, the live Now-line dot, horizontal guide line, and right-axis chevron/block now automatically match the active candle's color (**Gain**, **Loss**, or **Flat/Doji** — including any custom candle colors you set). Turning it OFF (or switching to Line Mode) colors them by overall session/period net (`+` / `-`) instead.

## [2.4.59] - 2026-12-23

### Paladin HUD (`0.1.13`)
- **Centered Active Seal Octagon in Seal Bay:** Matched the gap between the borderless Seal bay and the Cooldown Well (`SUB_GAP` `5` → `2`) to the `2px` inner margin inside the HUD's outer hull border, centering the beveled grey/gold Seal octagon symmetrically between the outer HUD frame and the cooldown well in both Horizontal and Vertical layouts across all Button Padding and HUD Scale settings.

## [2.4.58] - 2026-12-22

### Paladin HUD (`0.1.12`)
- **Shrunk Default Cast Count Text Size (`10px`) & Configurable Text-Size Settings:** Reduced Paladin HUD's default Power Cast Count font size by `2px` (`12px` → `10px`) so bottom-left cast counts no longer intersect with center cooldown numbers, and added independent **Cooldown Text Size** (`13px` default, `8–24px`), **Cast Count Text Size** (`10px` default, `6–20px`), and **Hotkey Text Size** (`10px` default, `6–20px`) steppers in `/phud` Settings (plus `/phud cdsize`, `/phud countsize`, and `/phud hotkeysize` slash commands) that live-update all slots and native cooldown countdowns.

### Power Cast Count (`0.2.12`)
- **Per-Overlay External Font Size API:** Added `opts.fontSize` and `SetExternalOverlayFontSize(overlay, size)` to the shared external overlay API so companion ArchmageX HUDs (such as Paladin HUD) can configure their own independent cast-count text sizes live.

## [2.4.57] - 2026-12-22

### Greed is Good (`0.1.21`)
- **Slimmer Inner Marker Rail & Pure Arrow/Chevron Markers:** Slimmed the inner Marker Rail down to `9px` (popout) / `10px` (Full Ledger) while keeping the outer graduated Scale Rail identical, and replaced the old dot-and-stem pointers with pure crisp right-pointing chevrons (`▶`) pointing directly at the scale ticks.
- **New `Axis Marker Style` Setting (`ARROW` / `BLOCK`):** Added an **Axis Marker Style** toggle in **Settings → Session & Colors** so you can switch the inner vertical axis live and forecast pointers between right-pointing **Chevrons (`ARROW`, default)** and solid **Cubes (`BLOCK`)** across both the Popout and Full Ledger charts.

## [2.4.56] - 2026-12-22

### Greed is Good (`0.1.20`)
- **Mousewheel Vertical Axis Zoom (Popout & Full Window):** Scroll up or down with the mousewheel while hovering over the **Greed is Good** popout or Full Ledger window (both **Session** and **Net Worth** charts) to smoothly zoom the vertical Y-axis in (`up to 16x`) or out (`down to 0.10x`), while keeping scrollable Looted Items, By Level, and Swings & Milestones lists working normally. Zoom levels persist independently per view (`popout`, `Full Session`, `Net Worth`), snap cleanly through `1.0x`, and show a compact clickable zoom badge (`e.g. 1.4x`) in the bottom-right corner of the chart (or middle-click the chart / run `/gig resetzoom`) to reset instantly to Auto (`1.0x`).

## [2.4.55] - 2026-12-22

### Paladin HUD (`0.1.11`)
- **Removed Square Subframe Border Behind Seal Talent Frame:** Removed the rectangular subframe border, top accent hairline, and inner backdrop behind the Seal bay so the beveled octagonal grey/gold talent frame sits cleanly on the HUD hull with zero square corners bleeding out behind its chamfered edges, and tightened the 4 beveled corner caps to match the HUD hull flush inside the icon inset.

## [2.4.54] - 2026-12-22

### Greed is Good (`0.1.19`)
- **Tight Minimal-Padding Candlesticks Across All Timeframes:** Removed the old `13px` width cap and `66%` slot shrink on candlestick bodies so `5m`, `15m`, `30m`, `1h`, Full Ledger, and Net Worth candles now scale cleanly with slot width and nearly touch with crisp `1.5–3px` padding (matching `1m` density), with clean left/right horizontal edge clipping and the Now line / forecast cone anchored cleanly to the right edge of the latest candle.
- **New Sub-Setting — Center Net Value (Default ON under Scale to Candles):** Added an indented **Center Net Value** toggle directly under **Scale to Candles (Forecast Overflow)** in **Settings → Session & Colors**. When enabled, the live net value stays locked to the vertical midpoint of the chart so upside and downside forecast cones get equal 50/50 vertical headroom while the Y-axis ticks and `0g` baseline scroll smoothly up and down and older off-range candles, wicks, EMA lines, and Line Mode curves clip cleanly at the chart borders.

## [2.4.53] - 2026-12-22

### Paladin HUD (`0.1.10`)
- **Fixed Seal Bay Talent Frame Sizing, Icon Fill & Cooldown Swipe:** Removed the hollow `talents-node-square-sheenmask` ring that was masking out the center of the Seal icon, outset the grey/gold talent frames (`talents-node-square-gray` / `talents-node-square-yellow`) by `3.5px` so the visible metallic octagon fills the exact `38×38` slot bounds matching adjacent cooldown buttons, expanded the Seal icon edge-to-edge under the metallic bevel with beveled 45-degree corner caps (zero black inner gap, zero corner poke-out), and set the Seal cooldown swipe to a crisp translucent `55%` alpha so the Seal artwork stays clearly visible beneath the sweep.

## [2.4.52] - 2026-12-22

### Greed is Good (`0.1.18`)
- **Scale to Candles / Forecast Overflow (Default ON):** Added a **Scale to Candles (Forecast Overflow)** toggle in **Settings → Session & Colors** (default **ON**) so the chart's Y-axis scales tightly to your visible candle/line min and max instead of getting squashed by wide forecast cones or steep `+15m`/`+1h` projections. Both the `±1σ` confidence cone and dashed forecast trajectory preserve their exact true slopes and clip cleanly off-canvas at the top/bottom plot edges, while the right-rail forecast arrow hides automatically whenever the projected endpoint is off-canvas (and exact projected gold remains visible in the footer).

## [2.4.51] - 2026-12-22

### KillConfirmed (`0.2.25`)
- **New `Mode: Thresholds` Display Mode:** Added a dedicated vertical-bar mode for health-threshold-gated enemy spells (such as Warrior **Execute**, Paladin **Hammer of Wrath**, and Hunter **Kill Shot**). Markers sit at the exact target HP% where the spell becomes castable (e.g., `20%`) and flip from **Not ready** to **Ready** color the moment target health crosses the threshold — working both out of combat and in combat via secret-safe `UnitHealthPercent` step curves.
- **Strict Threshold Spell Picker & Isolated Settings:** In **Mode: Thresholds**, the spell list strictly filters to learned enemy health-threshold spells (excluding non-HP gates like Overpower, bonus-damage clauses like Drain Soul, self-health conditions, and friendly heals), with independent per-class selections, per-spell Ready/Not ready colors, Outline/Bar thickness, Marker scale, and **Show threshold %** labels.
- **Renamed Mode Labels (`Mode:`):** Replaced the `v1:` / `v2:` / `v3:` labels across `/kc` Settings with clean **`Mode:`** tabs (**Vertical Bar**, **Overlay Blocks**, **Thresholds**) and **`Mode: ... appearance`** headings.

## [2.4.50] - 2026-12-22

### Paladin HUD (`0.1.9`)
- **Talent-Style Seal Bay Frames & Flush Seal of Fury Placeholder:** Updated the Active Seal slot to use Blizzard's beveled square talent frames — displaying the **grey** talent frame around a flush, full-bounds desaturated **Seal of Fury** icon when no Seal is active, and switching to the **gold** talent frame (layered cleanly above the duration swipe) whenever any Paladin Seal is active.
- **Adjustable Button Padding (`1px` default):** Added a **Button Padding** (`0–10px`, default `1px`) setting in `/phud` Settings (and `/phud padding <0-10>`) controlling the clear gap between the Seal/cooldown buttons and their subframe borders across both Vertical and Horizontal layouts.

## [2.4.49] - 2026-12-22

### Greed is Good (`0.1.17`)
- **Automatic Unsold Auction House Return Mail Exclusion:** Expired and cancelled Auction House return mails (`Auction expired:` / `Auction cancelled:`) are now automatically detected via read-only mailbox hooks (`TakeInboxItem` / `AutoLootMailItem`) plus `MAIL_INBOX_UPDATE` snapshot diffing, so looting your own unsold items back from the mailbox contributes `0c` and is not logged to Looted Items or GPH — while real AH sale gold payouts (`PLAYER_MONEY`) and real mob/world drops continue counting normally.

## [2.4.48] - 2026-12-22

### Greed is Good (`0.1.16`)
- **Popout Net Worth Shortcut (`NW`):** Added a compact **`NW`** button to the popout header directly to the left of Settings (`*`) that opens the Full Ledger straight to the permanent **Net Worth** tab (while `+` opens the **Session** tab).

### Paladin HUD (`0.1.8`) & Power Cast Count (`0.2.11`)
- **Blank Seal Slot Placeholder Art:** When no Paladin Seal is active, the Seal bay now shows a lighter slate recess with a subtle desaturated Paladin crest instead of a pitch-black empty square (cleanly covered whenever a Seal is active).
- **Out-of-Mana Grey-Out, Hotkeys & Power Cast Count:** Cooldown slots now desaturate/grey out and suppress Ready Glow when you lack mana (working both out of combat and in combat via secret-safe `UnitPowerPercent` step curves), display each spell's shortened action-bar hotkey in the top-right corner, and render live **Power Cast Count** numbers in the bottom-left corner via a shared `PowerCastCount` external overlay API synced to your `/pcc` settings.

## [2.4.47] - 2026-12-22

### Power Cast Count (`0.2.10`) & Power Cast Bar (`0.1.76`)
- **Fixed False `1` Cast Counts When Low on Mana:** Both **Power Cast Count** and **Power Cast Bar** now cross-check Blizzard's native `C_Spell.IsSpellUsable` (`insufficientPower`) state for single-resource primary power spells (strictly secret-guarded in combat, while leaving Rogue combo-point finishers and off-form Druid mana spells untouched), respect `info.minCost` for the first-cast affordability threshold, and scan all `C_Spell.GetSpellPowerCost` entries so active aura-modified costs (`requiredAuraID > 0` with `hasRequiredAura`) always take precedence over earlier generic entries.
- **Fixed Post-Cast & Low-Mana Refresh Lag:** Fixed a Wave 1 double-throttle bug in **Power Cast Bar**'s `TickFinish` linger refresh and subscribed `PowerCastBar` to player `UNIT_POWER_FREQUENT` / `UNIT_POWER_UPDATE` / `UNIT_MAXPOWER` / `UNIT_DISPLAYPOWER` and `SPELL_UPDATE_USABLE` (zero idle work when no cast or linger bar is active) so post-cast mana deductions update immediately on the next frame. Added `ACTIONBAR_UPDATE_USABLE`, `UNIT_SPELLCAST_STOP`, and `UNIT_SPELLCAST_SUCCEEDED` to **Power Cast Count**, tightened its out-of-combat fallback poll from `1.0s` to `0.4s`, and added `minCost` and non-secret `oom` status to `/pcc debug`.

## [2.4.46] - 2026-12-22

### Greed is Good (`0.1.15`)
- **Permanent Net Worth Tab (`/gig nw` / Full Ledger → Net Worth):** Added a dedicated, non-resettable **Net Worth** tab to the Full Ledger window (`GreedIsGoodFull`) using the exact same TradingView-style candlestick and line chart engine. Tracks your real character liquid gold continuously across sessions, logins, bank/mail/AH payouts, and level-ups — never wiped by **New Session**, login resets, or instance prompts. On existing characters, first run starts cleanly at your current gold and level.
- **Multi-Range Zoom & Click-to-Zoom Levels:** Zoom seamlessly across **`1D`**, **`1W`**, **`1M`**, **`3M`**, **`YTD`**, **`1Y`**, **`This Lvl`**, and **`All`** with adaptive multi-tier OHLCV resolution (`15m` / `1h` / `1d` sparse buckets) and dated X-axis ticks + hover OHLC readouts. Switch the bottom-left **Wealth Telemetry** panel between **Overview** (6 KPI tiles: Liquid Gold + Bag Estimate, Period Change %, All-Time High & `% off ATH`, All-Time Low, Range High/Low + Max Drawdown, and Lifetime Earned/Spent) and **By Level** (click any level row to zoom the chart directly to that level), alongside a scrollable **Swings & Milestones** feed (level-ups, new ATHs, and coalesced major gains/spends).
- **Independent Net Worth Visibility Settings & Demo Preview:** Added quick toolbar toggles (`C/L`, `ATH`, `Lvls`, `0g`) plus a dedicated **Net Worth** tab in **Greed is Good → Settings** controlling all 12 Net Worth display options independently from your Session popout (Candles/Line, Fancy Candles, EMA, Volume/Gold Flow, Grid, Crosshair, ATH Reference Line, Period Start Baseline, Level-Up Markers, `%` Change, Bag Value Estimate, and Anchor Y-Axis at `0g`). Toggle **Demo** on the Net Worth tab to preview a full 180-day Lv 40–60 progression across every zoom range without touching your live ledger.

## [2.4.45] - 2026-12-22

### Loremaster (`0.1.13`) & Gatekeeper (`0.1.9`)
- **Cross-Navigation Header Buttons:** Added a **Gatekeeper** button to the left of **Refresh** in Loremaster's header and a **Loremaster** button to the left of **Refresh** in Gatekeeper's header — clicking either closes the current window and opens the other immediately.
- **All Level Ranges Toggle (Loremaster):** Added an **All Level Ranges** toggle to the left of **Professions** (default ON). Turning it OFF hides any dungeon whose top level is below your current level (e.g., Alcaz Prison `48-53` stays visible at Lv 53 and hides at Lv 54).
- **Quest-Difficulty Colored Dungeon Level Ranges (Loremaster):** Colored each dungeon's `Lv min-max` tag using classic WoW quest difficulty colors — **red** when at or below minimum level, **yellow** in the ideal range, **green** in the upper range, and **grey** once outleveled above max.

## [2.4.44] - 2026-12-22

### ArchmageX Suite (All Modules)
- **Fixed Suite-Wide Window Layering & Opacity:** Audited every standalone window, popout, settings panel, and modal dialog across all 32 ArchmageX modules and added a shared `ArchmageX.MakeToplevel(frame)` layering helper (`SetToplevel(true)` + automatic `Raise()` on show) alongside 100% solid opaque obsidian window hulls (`alpha = 1.00`). Overlapping ArchmageX windows, Blizzard default frames, and third-party addon windows no longer interleave child FrameLevels (e.g., buttons, pills, chart overlays, or resize grips punching through another window) or faintly ghost behind each other.

## [2.4.43] - 2026-12-22

### Loremaster (`0.1.12`)
- **Fixed World Map & Waypoint Popup Layering (`[Map]` Links):** Switched `[Map]` links to use WoW Forever's native `C_Map.OpenWorldMap` (with `ShowUIPanel` / `SetMapID` / `Raise` fallbacks) and moved `LoremasterWindow` to `MEDIUM` strata so left-clicking `[Map]` opens Blizzard's World Map cleanly **on top** of Loremaster, and right-clicking `[Map]` opens the `/way` Waypoint Popup (`DIALOG` strata) strictly **on top** of Loremaster instead of behind it.
- **Scarlet Monastery Icon:** Updated Scarlet Monastery's dungeon icon to **The Scarlet Key** (`INV_Misc_Key_01` / item `7146`).
- **Cozier Quest Rows:** Increased quest row vertical padding and line spacing by ~11% (`56px` base height) for easier, more comfortable reading.

## [2.4.42] - 2026-12-22

### Loremaster (`0.1.11`)
- **Hover-Only Quest Row Share Button:** Hovering anywhere over an acquired quest row (`ON QUEST`, `IN PROGRESS`, or `DONE`) now reveals a dark-yellow/amber **`SHARE`** button directly underneath the status badge (matching the amber header badge). Clicking **`SHARE`** pushes the quest to your party via WoW's native Quest Share (`QuestLogPushQuest`) while preserving your current Quest Log selection. The button stays completely hidden when not hovered (or on unacquired/completed quests) and appears greyed out with a tooltip explanation if you are solo, in combat, or the quest cannot be shared.

## [2.4.41] - 2026-12-22

### Greed is Good (`0.1.14`)
- **Profit/Loss Colored Live Arrow & Guide Line:** Decoupled the live net pointer (`━━▶`) and horizontal guide line from Spec Theme so red/pink class themes never look like a gold loss. By default, positive/zero session net now uses the exact same emerald green as Gain Candles (`#22C55E`) and negative session net shifts to vibrant fire orange (`#FF6A00`), while Loss Candles remain red (`#E82127`).
- **Full On-the-Fly Chart Color Customization:** Upgraded **Greed is Good → Settings** into a balanced twin-column Flight Deck console with live color pickers (and 6-digit hex inputs + one-click **Reset Defaults**) for all 9 chart series and markers: **Gain Candle**, **Loss Candle**, **Flat Candle (Doji)** (automatically deriving Fancy Candle gradients, rims, glows, wicks, and volume bars), **Live Arrow & Line (+)**, **Live Arrow & Line (-)**, **Forecast Line & Arrow** (and confidence cone tint), **EMA Trend Line**, **Line Mode Curve**, and **Zero Baseline (`0g`)**.

## [2.4.40] - 2026-12-22

### Greed is Good (`0.1.13`)
- **Fixed Equipment Swap Phantom Loot & Red Candles:** Inventory scanning now tracks both bags (`0–4`) and equipped gear slots (`1–19`) together (plus `PLAYER_EQUIPMENT_CHANGED` and BoE bind-on-equip transitions), so swapping weapons, shields, trinkets, or Dual Spec / Equipment Sets produces `0c` instead of logging phantom loot drops and red loss candles.
- **Excluded Vendor Purchases from "Loot":** Buying food, water, or reagents while a merchant window (`MERCHANT_SHOW`) is open now records only the real coin spent and never adds vendor-bought consumables to `lootNet` or Looted Items (so eating/drinking them later never paints tiny red dips, while selling actual looted items to a vendor still cancels cleanly with zero double-counting).
- **Legacy `KEEP` Timestamp Safety:** Marking migrated pre-`0.1.7` items as `KEEP` now updates the active candle cleanly instead of shifting the opening `t = 0` candle negative.

## [2.4.39] - 2026-12-22

### Greed is Good (`0.1.12`)
- **Configurable Rolling Window & Popout Forecast (Minutes):** Added **Rolling Window (min)** (`5–360m`, default `60m`) and **Popout Forecast (min)** (`5–180m`, default `15m`) steppers under **Settings → Chart & TradingView Display** so you can dynamically scale both the scrolling history duration and prediction horizon (with proportional chart split and live footer readout) while Full Ledger continues to show the full session and `+1h` forecast.

## [2.4.38] - 2026-12-22

### Greed is Good (`0.1.11`)
- **Rolling 1h Popout Window & +15m Prediction (Default ON):** Added a **Rolling 1h Popout Window (+15m Forecast)** toggle (`popoutRollingHour`, default ON in Settings). On the live popout, `3/4` (`75%`) of the chart now scrolls smoothly over the previous **1 hour** and `1/4` (`25%`) projects **`+15 min`** (`+15m ~...` in the footer); turning predictions OFF expands the rolling **1 hour** across the full chart width. The **Full Ledger** window continues to show the entire session and `+1h` projection.

## [2.4.37] - 2026-12-22

### Greed is Good (`0.1.10`)
- **Slim Textless Marker Rail & High-Resolution Graduated Scale:** Shrunk the inner Marker Rail down to a sleek `16px` (`18px` full ledger) strip — removing redundant pill text and replacing it with crisp right-pointing cockpit pointers (Spec-Theme `━━▶` for Live Net, ice-blue `──▸` for `+1h` Forecast) pinned at their exact true Y heights — and upgraded the outer Fixed Scale Rail with multi-tier graduated minor ticks (`6px` major, `5px` midpoint, `3px` minor, e.g. `5g` ticks between `0g` and `20g`) across the entire vertical span so you can eyeball values at a glance.

## [2.4.36] - 2026-12-22

### Greed is Good (`0.1.9`)
- **Double Vertical Right Axis (Unobstructed Scale):** Split the right Y-axis into two dedicated columns — an **inner Live & Forecast Marker Rail** (holding the live net pill + glowing dot connected directly from the live candle and the `+1h` forecast pill + dot at the end of the dashed forecast line) and an **outer Fixed Scale Rail** (holding `0g` and every fixed-interval label like `20g, 40g, 60g` completely unobstructed so live/forecast markers never cover or hide scale numbers).
- **Subtler Zero Baseline:** Toned down the `0g` baseline from a bright `2px` bar to a refined subtle `1px` hairline with a softer bordered `0g` badge in the outer scale rail so candles near `0g` stay crisp and easy to read.

## [2.4.35] - 2026-12-22

### Greed is Good (`0.1.8`)
- **Fixed-Interval Y-Axis Ticks (Zero-Anchored):** Replaced arbitrary fractional axis steps (`-2.4g, 3.9g, 16g, 23g`) with clean TradingView-style fixed intervals (`1s, 2s, 5s, 10s, 20s, 50s, 1g, 2g, 5g, 10g, 20g, 25g, 50g, 100g, ...`) anchored strictly at `0g` with subtle `3px` axis rail tick marks.
- **Zero Axis Label / Pill Overlap & Polished Pills:** Added strict `15px` collision resolution across `livePill`, `fcPill`, and `zeroPill` and suppressed any plain axis label colliding with a visible pill so numbers never peek out behind pills; added a crisp `1px` border + left forecast bar to the `+1h` pill, an axis-seam notch to the live pill, and luminance-adaptive text contrast on the live pill (crisp dark text on bright Spec Themes, white on dark/vibrant themes).

## [2.4.34] - 2026-12-22

### Greed is Good (`0.1.7`)
- **Looted Items History & Sell / Keep Toggle (Default Sell):** Upgraded the Full Ledger (`+` button or `/gig items`) with a scrollable **LOOTED ITEMS** history panel (`Session` and `All History` tabs) with item icons, hover tooltips, and a 1-click **`SELL` / `KEEP`** button on every item. Everything defaults to **`SELL`**; clicking **`KEEP`** marks loot you plan to wear or save as ignored (`0c`), immediately stripping its held value from the current session's net gold, GPH, and chart (without a fake crash candle) and ignoring future drops/removals of that item across sessions until toggled back to **`SELL`**.
- **Pre-Session Junk Destruction Fix:** Destroying, equipping, or consuming items that were already in your bags *before* the session started now contributes `0c` instead of subtracting against your gold meter, while destroying or vendoring items looted during the current session accurately unwinds only the session-held quantity.

## [2.4.33] - 2026-12-22

### Greed is Good (`0.1.6`)
- **Hero Subtext Spacing Fix:** Increased the vertical gap between the large top-left Hero Value (`4g /hr`) and the net/coin/loot subline underneath it (scaling cleanly with **Hero Text Size**) so descenders like `g` never crowd or overlap the subtext.
- **Fancy Candles (Default ON):** Polished Candlestick Mode with jewel-tone vertical body gradients, crisp `1px` luminous outer rims, subtle top specular catchlights, soft ambient halos (with slightly brighter emphasis on the live forming candle), pixel-centered wicks on odd-width bars, and gradient volume bars — toggleable anytime via **Settings → Fancy Candles** (default ON; OFF restores classic flat bars).

## [2.4.32] - 2026-12-22

### Greed is Good (`0.1.5`)
- **Fixed Timeframe-Dependent Forecast Drift & True OHLC Re-Bucketing:** Sessions now record internally at fixed `1m` base resolution (`baseCandles`) and dynamically aggregate into `1m / 5m / 15m / 30m / 1h` candlesticks on display, while GPH and `+1h` projections are computed on a fixed canonical `5m` statistical basis — switching timeframes now cleanly zooms/groups candlesticks without ever changing your GPH or projected `+1h` value.
- **Instance Entry Reset Prompt (Default ON):** Entering a party dungeon or raid now opens a compact SpaceX-styled **Yes - Reset / No - Keep** prompt (`Prompt Reset on Instance Entry`, default ON in Settings) showing the instance name and current session summary, prompting once per instance visit and never interrupting `/reload`.

## [2.4.31] - 2026-12-22

### Greed is Good (`0.1.4`)
- **Fixed Phantom Login Profit (Count-Delta Accounting):** Switched bag valuation from total-bag subtraction to strict per-item **count-delta accounting** with a per-item cost basis plus a `2s` login bag-settle guard — untouched items finishing WoW's login item cache or updating Auctionator prices now always contribute `0c` while looting → vendoring still cancels with zero double-counting.
- **Reset Session on Login (Default ON):** Added a **Reset Session on Login** toggle (`resetOnLogin`, default ON) in Settings that automatically archives your previous run and starts a clean `0g` session on a fresh sign-on while preserving your active session across `/reload` and dungeon/zone portals.
- **Smooth Forecast Confidence Cone:** Replaced the 10-step blocky forecast cone with a smooth slanted horizontal-fade wedge polygon (`SetVertexOffset` + `SetGradient`, 24-slice fallback).

## [2.4.30] - 2026-12-22

### Greed is Good (`0.1.3`)
- **Clearer Zero Baseline & Axis Marker:** Upgraded the `0g` reference line to a crisp `2px` high-contrast silver-slate baseline bridged into a dedicated bordered `0g` pill on the right Y-axis (automatically suppressing overlapping nearby muted ticks), and anchored Line Mode gradient shading directly to the `0g` baseline (Spec-Theme above zero, subtle crimson below zero).

## [2.4.29] - 2026-12-22

### Greed is Good (`0.1.2`)
- **Level-Tracker-Style Smooth Line Mode:** Rebuilt Line Mode (`L`) to draw a smooth time-continuous Spec-Theme curve with a soft glow halo and slanted vertical gradient area fill (`SetGradient` + `SetVertexOffset`, matching Level Tracker's plot style) from high-resolution timestamped session points, hiding candlestick volume bars in Line Mode so Line and Candlestick (`C`) modes look unmistakably distinct.
- **Cleaner Popout Header:** Removed the play/pause button from the popout header for a cleaner minimalist layout (`[C/L]` `[5m]` `[+]` `[*]` `[X]`).
- **Auto-Pause on AFK & Auto-Resume:** Added instant `PLAYER_FLAGS_CHANGED` AFK tracking (default ON: **Auto-Pause on AFK (Auto-Resume)**) that automatically pauses the session clock with an amber `AFK (paused)` indicator when you go AFK and automatically resumes the moment you return.

## [2.4.28] - 2026-12-22

### Greed is Good (`0.1.1`)
- **Fixed Blank Chart & Stuck Popout:** Resolved a Lua 5.1 multi-return truncation bug in `Chart.lua` (`Solid(...)`) that threw a `SetColorTexture` error during chart creation, preventing the chart, hero value overlay, resize grip, and drag handlers from attaching. Added `OnSizeChanged` auto-redraw and full-frame drag forwarding across the header, chart canvas, and footer.
- **Count AH / Mailbox Gold by Default:** Split transfer isolation into **Ignore Bank Transfers** (default ON) and **Ignore Mail / AH / Trade Transfers** (default OFF) so collecting Auction House sale payouts from the Mailbox immediately records and plots on the chart.
- **Fixed Settings Window Layout & Lock Toggle:** Sized the Settings console dynamically with a clean footer divider and evenly spaced bottom buttons (eliminating row overlap), ordered `-` / `+` buttons left-to-right, widened the popout pause button, and added a **Lock Popout Position** toggle (`/gig lock` / `/gig unlock`).

## [2.4.27] - 2026-12-22

### New Module: Greed is Good (`0.1.0`)
- **TradingView × Level Tracker Gold-per-Hour Popout (`/gig`):** Added a sleek 16:9 minimalist Gold-per-Hour live popout (`320×180` default — half Level Tracker's area) with both **OHLC Candlesticks** and **Line + Area** chart modes (`1m / 5m / 15m / 30m / 1h` timeframes), optional EMA trend line, bottom turnover volume bars, right-edge price rail with live & `+1h` forecast pills, and an interactive hover crosshair.
- **Large Top-Left Hero Value Overlay:** Displays your live rate or net profit prominently in the top-left of the chart (e.g. `20g /hr`) with customizable text size (`16–64px`), X/Y padding (`0–60px`), decimal formatting, and coin/loot subline.
- **Dual-Mode Corner Resizing:** Drag the bottom-right corner grip normally for uniform scaling (`5%` ticks), or hold **Shift + Drag** for non-uniform snapping horizontal and vertical scaling in `5%` ticks — keeping the header, footer, and buttons pixel-stable while stretching the viewable chart canvas.
- **Accurate Two-Ledger Accounting & Outlier-Dampened Forecasting:** Tracks Liquid Coin + Bag Loot Value with zero double-counting when vendoring loot, optional **Auctionator** live pricing (`-5%` AH cut & stale-age fallback), BoP vendor/Disenchant protection, Bank/Mail/Trade transfer isolation, AFK clock pause, warm-up dampening, and an outlier-resistant EWMA forecast with a `±1σ` confidence cone. Includes a 16:9 **Full Ledger** window (Top Loot Drivers & Session History) and an instant **Demo Preview** toggle.

## [2.4.26] - 2026-12-22

### Level Tracker (`1.0.60`) — Wave 2 Lossless Event Archive Compaction
- **Packed Sealed Archive Blocks:** Sealed `LevelTrackerDB.eventHistory` blocks now store their `text` and `locations` dictionaries as compact, escaped, 100% lossless flat strings instead of tens of thousands of individual Lua tables. Open active blocks stay as tables while recording so live event appends remain O(1).
- **Automatic One-Time Compaction & Dual-Format Readers:** Existing sealed blocks are losslessly compacted once on login/reload (`CompactEventHistory`), cutting Level Tracker retained Lua heap memory and full garbage-collection pause times dramatically on mature characters while shrinking SavedVariables file size on disk. All archive readers (`JourneyKillRecovery`, archived NPC kills, and pre-`1.0.57` Class Trainer recovery) support both legacy table blocks and packed string blocks with zero-allocation keyword pre-filtering.

## [2.4.25] - 2026-12-22

### Suite-Wide Performance & Memory-Churn Optimization (Wave 1)
Lossless CPU, FPS, and garbage-allocation pass across 13 modules with zero changes to saved data formats, tracking accuracy, or features:

### Level Tracker (`1.0.59`)
- **Eliminated Archive Re-Scan Thrash:** `JourneyArchivedTraining` now caches immutable pre-`1.0.57` blocks instead of re-scanning thousands of historical blocks on every new craft, cast, or combat event during Endgame Popout refreshes.
- **Incremental Kill Recovery Cache:** `JourneyArchivedNPCKills` now scans closed archive blocks once and only parses newly appended rows in the active tail block.
- **Merged Trainer Log Cache:** `ArchivedClassTrainerMergedLog` no longer rebuilds and re-sorts its merged array every second while played time advances past already-included historical entries.

### Personal Combat Stats (`0.6.86`)
- **Event-Driven Aura & World Polling:** Cached active buff/debuff keys on `UNIT_AURA` and `PLAYER_TARGET_CHANGED` (with a 1s fallback) instead of scanning 128 aura slots 10–40 times/sec; switched `SkillScan`, `ReputationScan`, and `EquipmentScan` to event-driven dirty updates (30s fallback instead of 5s) and gated class-specific Totem, Soul Shard, Ammo, Rage, Energy, and Combo checks by player class.
- **Eliminated Per-Tick Garbage Churn:** Hoisted `ConsumableKind` lookup tables, cached bag item consumable classification and non-consumable items, switched `CatalogViewTick` to `CatalogEach`, early-returned `CatalogCraftTick` and `FlushHealth` when idle, reused scratch tables in `State`, `PollDistance`, and `RefreshRegeneration` (with revision-tracked history sync), and deduplicated same-frame `PollCatalog` event bursts.

### Target Combat Stats (`0.4.15`)
- **Zero Hidden-Window UI Work:** `RefreshUI` now exits immediately when disabled instead of rebuilding all 16 rows and text layouts at 10 Hz on a hidden frame.
- **Idle City Backoff:** Reused the `Poll` tracking table and backed off idle out-of-combat city nameplate scans to 1 Hz while preserving full 10 Hz tracking in combat, with a hostile target, or when enabled.

### Power Cast Bar (`0.1.75`)
- **Cached Stock Castbar Suppression:** Cached stock castbar regions and animation groups during zero-taint suppression and replaced unconditional per-frame `UpdateStock` walks in `TickFinish` with a fast alpha check.
- **Dirty-Checked Crafting Batch Bar:** `PaintCraftBatch` now skips redundant `SetText`, `GetStringWidth`, and slash re-anchoring on unchanged frames during `Create All` batches.

### Power Cast Count (`0.2.9`), KillConfirmed (`0.2.24`), AngryMobs (`0.1.21`), DoubleTargetFrame (`0.3.14`), Owned Items (`0.9.20`) & Idle Hooks
- **Power Cast Count (`0.2.9`):** Coalesced updates on the driver frame (no `C_Timer.After(0)` timer churn), backed off idle out-of-combat safety polls to 1 Hz, and pooled public spell result tables while continuing to pass restricted counts directly to widgets.
- **KillConfirmed (`0.2.24`):** Throttled periodic `SyncTextMirror` `OnUpdate` verification to 20 Hz, reused scratch tables, and dirty-checked public font/color/wrap/alpha properties.
- **AngryMobs (`0.1.21`):** Skipped redundant empty-state redraws and idle health-feedback ticks, backed off solo idle out-of-combat scans to 1 Hz, and throttled `UpdateGroupAuto` to 4 Hz.
- **DoubleTargetFrame (`0.3.14`):** Paused `OnUpdate` when hidden, hoisted classification labels, dirty-checked public health/power values, and skipped idle bar-feedback ticks.
- **Owned Items (`0.9.20`):** Cached `BagIndices()` and skipped `RefreshTooltip()` when no tooltip is shown.
- **Paladin HUD (`0.1.7`), Roll Manager (`0.1.13`), Rogue Plate Points (`0.1.14`), Bag Upgrade Highlight (`0.1.12`):** Detached idle `OnUpdate` scripts on non-Paladins (re-attached automatically in preview mode) and when no loot rolls are active, skipped non-Rogue runtime event registration, and skipped `Queue()` when Bag Upgrade Highlight is disabled.

## [2.4.24] - 2026-12-21

### Power Cast Bar (`0.1.74`)
- **Full Auto-Classification Audit & Fix:**
  - Fixed learned crafting recipes (such as **Fire Oil**, **Greater Mana Potion**, **Elixir of Agility**, **Mana Potion**, **Elixir of Fire Power**, **Linen Bandage**, and other learned Alchemy, First Aid, Blacksmithing, Engineering, Tailoring, Leatherworking, Cooking, Enchanting, Smelting, and Rogue Poisons recipes) being misclassified as **Auto (Normal)** because WoW Forever's `IsSpellKnownOrInSpellBook` returns `true` for learned recipes.
  - Deferred Cast Layout History reclassification past `ADDON_LOADED` to `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD`, `TRADE_SKILL_SHOW`, and opening `/pcb history` so spellbook, mount journal, and `C_TradeSkillUI` caches are fully populated before evaluating entries.
  - Restored cross-character class spells (such as Paladin heals viewed while logged onto a Mage) to **Auto (Normal)** via `C_Spell.GetSpellPowerCost`, while keeping explicit utilities (**Fishing**, **Basic Campfire**, **Hearthstone**, **Apply Bandage**, all gathering/Pick Lock ranks, **Teleports**, **Portals**, and **Mounts**) in **Auto (Centered)** and preserving all manual overrides.

## [2.4.23] - 2026-12-21

### Power Cast Bar (`0.1.73`)
- **Fixed Crafting Auto-Classification:** Tightened trade-skill detection so non-crafting class spells, quest items, mounts, gathering actions, and world interactions are no longer misclassified as **Auto (Crafting)** by WoW Forever's zero/empty `C_TradeSkillUI` recipe structs.
- **Automatic Cast Layout History Repair:** On reload, any unverified Cast Layout History entries erroneously tagged **Auto (Crafting)** in `2.4.21`–`2.4.22` are automatically repaired back to **Auto (Normal)** or **Auto (Centered)** (and cross-character class spells restore to **Auto (Normal)** when logging onto a character that knows them), while keeping genuine crafting recipes as **Auto (Crafting)** and preserving all manual overrides.

## [2.4.22] - 2026-12-21

### Power Cast Bar (`0.1.72`)
- **Proc Icon Visibility Toggles:** Added two settings in `/pcb` to control the upper proc icons row:
  - **Show proc icons** (default **on**): Master visibility toggle that hides proc icons everywhere (including preview) when turned off, overriding and dimming the secondary toggle.
  - **Hide procs on centered & crafting** (default **on**): Hides proc icons automatically during centered utility and crafting casts while keeping them visible on normal combat casts and preview.

### Settings Sync (`0.1.18`)
- Added Power Cast Bar's `showProcIcons`, `hideProcsOnCentered`, and `buffSize` preferences to synced suite profiles.

## [2.4.21] - 2026-12-21

### Power Cast Bar (`0.1.71`)
- **Dedicated Crafting Bar Mode:** Added a new **Crafting** layout mode alongside **Normal** and **Centered**, and automatically assigned all crafting and trade-skill spells to it.
  - Displays a large shared square icon on the left spanning two vertically centered equal-height bars with clean padding between them: the individual craft on top (with `remaining / total` time) and the total batch progress bar below (showing batch count like `4 / 58` and `elapsed / total` time for the full queue).
  - Both bars share your active bar texture (**Blizzard bar texture** or flat), color rules (including **Match global color on centered spells**), and leading spark / **Blizzard end glow**, with seamless multi-craft continuity across `Create All` batches.
  - Added **Crafting** mode support to **Cast Layout History** (`/pcb history`) alongside **Normal** and **Centered**, automatically upgrading previously logged crafting recipes that have no manual override.

## [2.4.20] - 2026-12-21

### Loremaster (`0.1.10`)
- **Consistent Dash Separators:** Standardized all separators on dungeon card subtitles and the top summary bar to dashes (`-`, e.g., `5/8 Completed - 3/3 Acquired - 3/3 Done`).

## [2.4.19] - 2026-12-21

### Loremaster (`0.1.9`)
- **In Progress vs. Done Differentiation:** Separated active quests with partial progress (**In Progress**) from quests with all objectives finished and ready for turn-in (**Done**).
  - Dungeon cards, the top summary bar, and `/lm status` now show `P/A In Progress` and emerald-green `D/A Done` counts (matching the **Completed** green) out of your acquired quests (e.g., `6/8 In Progress - 2/8 Done`, or `8/8 Done` when all acquired quests are ready to turn in).
  - Expanded quest and prerequisite rows ready for turn-in now display a green **`DONE`** status pill and green `Ready to Turn In` text.

## [2.4.18] - 2026-12-21

### InstantQuestFlow (`0.1.12`)
- **Default Off for Single-Option Conversations:** Changed **Advance Single-Option Conversations** (`autoGossip`) to default **off** (enable anytime in **InstantQuestFlow** settings or via `/qf gossip on`).

## [2.4.17] - 2026-12-21

### InstantQuestFlow (`0.1.11`)
- **Advance Single-Option Conversations:** Automatically progresses NPC chat-bubble conversations (such as quest and lore dialogues like the Stone Watcher of Norgannon) when only a single dialogue option is present, using your configured **Interaction Delay**.
  - Enabled by default; toggle in **InstantQuestFlow** settings (**Advance Single-Option Conversations**) or via `/qf gossip on|off`.
  - Strictly whitelists chat-bubble dialogue options so service NPCs (vendors, flight masters, trainers, innkeepers, bankers, talent reset, etc.), multi-option choices, and pages with skipped low-level quests remain manual, with anti-loop protection and full Left/Right Shift override support.

### Settings Sync (`0.1.17`)
- Added InstantQuestFlow's `autoGossip` preference to synced suite profiles.

## [2.4.16] - 2026-12-21

### Level Tracker & Journey View (`1.0.58`)
- **Reliable Class Trainer Spell Icons & Full Metadata:** Hardened Class Trainer icon resolution so trained spells, ranks, abilities, and passives display their actual spell icons instead of falling back to the default Class Trainer book icon:
  - Supports both numeric FileDataIDs and string texture paths while filtering out `134400` question-mark placeholders.
  - Retroactively resolves missing icons on already-recorded live trained spell entries at render time via `spellID`, stripped base spell name, and a cached `C_SpellBook` lookup (including passives).
  - Snapshots the trainer service catalog on `TRAINER_SHOW` / `TRAINER_UPDATE` (capturing icon, rank, coin cost, skill line, spell link ID, and trainer NPC name), backfills uncached spells automatically on `SPELL_DATA_LOAD_RESULT` / `SPELLS_CHANGED`, and archives a structured `class_trainer` record in `eventHistory`.

## [2.4.15] - 2026-12-21

### Loremaster (`0.1.8`)
- **Subheading Polish:** Renamed the Forever dungeon group subheading from `"WOW FOREVER CUSTOM DUNGEONS"` to `"WOW FOREVER DUNGEONS"`.

## [2.4.14] - 2026-12-21

### Level Tracker & Journey View (`1.0.57`)
- **New "Class Trainer" Milestone:** Added a dedicated **Class Trainer** milestone (default **Major**, visible by default, **Journey View Animated** and **Timeline Bar** enabled by default, sorted in the middle of the milestone list directly below **Spec Switch**, with **Gold** copied from Vendor Sales as its default Journey View sound effect).
- **Live Spell & Ability Training Capture:** Every spell, rank, ability, or passive trained at a class trainer is now recorded with its spell name, rank, native spell icon, and coin cost — animating each learned spell in Journey View and on Level Tracker charts while cleanly excluding profession recipes and Dual Spec switches.
- **Retroactive Historical Training Recovery:** Earlier trainer purchases already logged in your `eventHistory` archive are automatically surfaced under **Class Trainer** in Journey View and Level Tracker charts strictly read-only in memory (zero SavedVariables changes) and deduplicated against live records.

## [2.4.13] - 2026-12-21

### Level Tracker & Journey View (`1.0.56`)
- **Retroactive Historical Mount & Dismount Animations:** Journey View now automatically synthesizes earlier **Mounted** and **Dismounted** animations (plus timeline ticks, optional map pins, and sounds) directly from your already-recorded mounted movement intervals across all characters — strictly read-only in memory without modifying saved data, deduplicated against live-recorded mount events, and cleanly skipping level-up continuations, login-mounted starts, and loading-screen gaps.

## [2.4.12] - 2026-12-21

### Level Tracker & Journey View (`1.0.55`)
- **Fullscreen Maximize / Restore Toggle & Compact `X` Close Button:** Added a procedural Maximize / Restore button on the top-right header of **Journey View** right beside a clean **`X`** close button (replacing the `"Close"` text button). Maximizing scales the `16:9` window edge-to-edge with a matte obsidian backdrop, locks accidental drag/resize, and restores your exact previous windowed size and position when clicked again.
- **Renamed to Journey View:** Renamed **"Journey Replay"** to **"Journey View"** across the Level Tracker dashboard button, window header, `/amx` hub description, and documentation.

## [2.4.11] - 2026-12-21

### Loremaster (`0.1.7`)
- **Official Raid Class Colors on `[CLASS]` Tags:** Colored all single-class (e.g. `[PALADIN]`, `[MAGE]`, `[WARRIOR]`) and multi-class (e.g. T0.5 Amulet) quest tags in Loremaster using WoW's official default `RAID_CLASS_COLORS`.

## [2.4.10] - 2026-12-21

### Loremaster (`0.1.6`)
- **All 9 Live WoW Forever Custom Dungeons Added:** Audited the full `1.60.1` WoW Forever dungeon roster and added all 7 previously missing Forever dungeons (with verified quest IDs, levels, faction/class filters, drop/object starters, NPC coordinates, and full prerequisite chains) alongside the existing 2:
  - **Excavation Site: Wetlands** (`Lv 24–31`, 10 quests: 7 Alliance, 3 Horde)
  - **City of Dalaran** (`Lv 28–33`, 8 quests: 4 Alliance, 4 Horde)
  - **The Drowned City** (`Lv 35–40`, 8 quests: 2 Both, 3 Alliance, 3 Horde)
  - **Krol'dok Stronghold** (`Lv 40–45`, 10 quests: 6 Alliance, 4 Horde)
  - **Alcaz Prison** (`Lv 48–53`, 12 quests: 2 Both, 4 Alliance, 6 Horde)
  - **Blackmaw Hold** (`Lv 52–60`, 10 quests: 5 Both, 2 Alliance, 3 Horde including Horde Paladin *The Reliquary of Tyr*)
  - **The Shaper's Terrace** (`Lv 55–60`, 6 quests: 3 Alliance, 3 Horde)
  - **The Hall of Thanes** (`Lv 13–18`) & **Ruins of Lordaeron** (`Lv 15–22`): refined *Old Ironforge Incursion* (`96393`) giver/coordinates (`Earthseer Farsen · Dun Morogh (64.9, 58.5)`), *The Wrath of Rath'mael* (`92422`) alternate prereq (`356`/`99156`), and *The New Plague* (`95216`) full *A Recipe For Death* chain (`447 → 450 → 451`).
- **Forever Dungeons Enabled by Default & Counted in Progress:** Flipped the **Forever** toggle default to **ON** (including a one-time migration so existing characters see all 9 Forever dungeons immediately after `/reload`, while respecting any later manual toggle OFF), included active Forever dungeon quests in the top progress bar and status filter counts when enabled, and added `[Map]` / TomTom `/way` support for **Riverglades** (`2548`), **Mount Hyjal** (`2482`), and **Zephras Isle** (`2521`).

## [2.4.9] - 2026-12-21

### Level Tracker & Journey Replay (`1.0.54`)
- **Expanded Map Viewport (`1092×456`, +21% Map Area):** Reclaimed `76px` of vertical height and `8px` of horizontal width for the Journey Replay map inside the exact `16:9` (`1120×630`) window by condensing all three surrounding chrome bars into single streamlined rows:
  - **Single-Row Top Header (`34px`):** Moved event/XY sample coverage up beside `JOURNEY REPLAY`, shifted the zoom hint left, and aligned all 7 map/settings controls (`Follow Player`, `Fit Map`, `Heatmap`, `Hide Map`, `Map: World`, `Settings`, `Close`) onto one row (docking the heatmap legend cleanly in the map overlay top-right when enabled).
  - **Single-Line Telemetry Header (`88px` Flight-Deck Console):** Combined the active zone name, colored active-event pip + description, elapsed/total played time + level, and gesture hints (or docked dungeon floor controls) onto one clean `24px` strip above the full-height `58px` **Level Ruler** + **Events/Rooms/Logins** + **Scrubber** well.
  - **Single-Row Bottom Controls:** Merged `Set In`, `Set Out`, `Loop View`, `Clear Loop`, `Skip AFK`, and `Skip Instances` up onto the main transport row and shifted `Fit Timeline` and `Refresh` to the right alongside the compact loop status readout.

## [2.4.8] - 2026-12-21

### Gatekeeper (`0.1.8`) & Loremaster (`0.1.5`)
- **Fixed Inverted Vertical Scrollbar Drag:** Replaced WoW's native vertical `Slider` widget in **Gatekeeper** (and proactively in **Loremaster**) with a custom 1:1 relative-drag procedural vertical scrollbar. Dragging the scrollbar thumb down now smoothly scrolls down and dragging up scrolls up at all content heights, with full track-click jumping and mouse-wheel support.

### Loremaster (`0.1.5`)
- **Full Classic & WoW Forever Dungeon Quest Audit:** Audited all 19 Classic 1–60 dungeons plus WoW Forever custom dungeons against live `1.60.1` server data:
  - **Missing Classic Dungeon, Class, Profession & T0.5 Quests Added:** Added **The Test of Righteousness** (`1654`, Paladin) to Blackfathom Deeps, **An Unholy Alliance** (`6522`, Horde Small Scroll) to Razorfen Kraul (fixing its swap with `6521` in Razorfen Downs), **Power in Uldaman** (`1956`, Mage) and **Restoring the Necklace** (`2204`, Alliance) to Uldaman, **The Green Drake** (`8232`, Hunter) and **A Better Ingredient** (`9053`, Druid) to Sunken Temple (plus optional Alliance breadcrumb `3445`), **Three Kings of Flame** (`8961`, T0.5) to BRD & UBRS, **Eye of the Emberseer** (`6821`, UBRS) and **Snakestone of the Shadow Huntress** (`5306`, LBRS Blacksmithing) to Blackrock Spire, **Shards of the Felvine** (`5526`) and **The Prison's Bindings** (`7581`, Warlock) to Dire Maul East, **Imp Delivery** (`7629`, Warlock) and **The Darkreaver Menace** (`8258`, Horde Shaman) to Scholomance, and **Sweet Serenity** (`5305`) & **Corruption** (`5307`, Blacksmithing) to Stratholme.
  - **Verified WoW Forever Quests (`[Forever]`):** Added live WoW Forever dungeon quests including **Past Due** (`96800`, Alliance SM Library), **Destruction in Deadmines** (`92753`), **Elemental Aid** (`96264`, Alliance Shaman RFK), **Agamaggan's Blood** (`93604`, Shen'dralas RFD), **The Coldbringer's Eye** (`96773` / `97196`, RFD), **The Witch Doctor's Head** / **Zum'rah's Head** (`96770` / `96775`, ZF), **Rot and Regret** (`93404`) & **An'she's Radiance** (`96776`, Maraudon), **Fragment of the Firelands** (`97197`, Horde BRD), **The Darkreaver Menace** (`97169`, Alliance Shaman Scholo), **Justice and Retribution** (`97185`, Horde Paladin Scholo), and **Shen'dralas** (`uiMapID 2652`) waypoint support.
  - **Populated WoW Forever Custom Dungeons:** Replaced placeholder data on **The Hall of Thanes** (5 live quests) and **Ruins of Lordaeron** (4 Alliance + 6 Horde live quests) with verified quest IDs, givers, and prerequisites.
  - **Data & Prerequisite Cleanup:** Added exact per-class filtering and non-circular prerequisites to all **T0.5 Lord Valthalak's Amulet** quests across LBRS, Dire Maul, Scholomance, and Stratholme (fixing Stratholme wing tag to `Live`), added missing Horde T0.5 prerequisite `8930`, made Dire Maul Paladin/Shaman class books (`7501`/`7505`) cross-faction for WoW Forever, and corrected minimum level gates on `971`, `2904`, and `7066`.

## [2.4.7] - 2026-12-21

### Level Tracker & Journey Replay (`1.0.53`)
- **Exact 16:9 Widescreen Journey Replay (`1120×630`):** Resized the Journey Replay window from its boxy `820×570` layout to an exact `16:9` widescreen canvas (`1084×380` map viewport) with cleanly spaced header, transport, and loop controls.
- **Flight-Deck Telemetry & Timeline Scrubber Console:** Overhauled the Journey telemetry and scrubber bar into a framed SpaceX / Roadster Flight-Deck console card:
  - **Structured Telemetry Header:** Matte header strip with crisp zone readout, live milestone-colored active-event indicator pip, docked multi-floor dungeon controls, and a right-aligned gesture hint (`Wheel: Zoom · Shift+Wheel: Pan · Drag: Loop`).
  - **Multi-Lane Recessed Timeline Well:** Dedicated top **Level Ruler** (`18px` band with unobstructed level numbers, ruler notches, and subtle vertical grid hairlines) cleanly separated from the `22px` **Events, Rooms & Logins** lane below (taller `11px` milestone ticks, `4px` room markers, and top-aligned cyan login pips with zero overlap).
  - **Precision Scrubber & Playhead Laser:** Added a live Spec-Theme elapsed progress fill on the scrubber rail, a full-height `2px` playhead laser line extending through both the Event Lane and Level Ruler, and a bright top cap bar on active loop ranges — all live-synced with your active **Spec Theme**.
- **Curated Default Journey Sound Effects:** Pre-populated 19 curated Journey Replay event sound assignments out of the box (leaving the remaining 20 event types unassigned). Existing custom setups and explicitly cleared/unassigned sounds are preserved untouched across reloads, and a new **Defaults** button in `Journey Settings > Sound Effects…` lets you restore the curated set anytime.

## [2.4.6] - 2026-12-21

### Loremaster (`0.1.4`) & Gatekeeper (`0.1.7`)
- **Spacious 16:9 Widescreen Windows (`1200×675`, Unscaled):** Resized both **Loremaster** and **Gatekeeper** from their previous 4:3 proportions (`840×640` / `760×620`) to a matching `1200×675` 16:9 widescreen layout at native `1.0` scale — giving every dungeon card, quest row, prerequisite chain, and attunement step significantly more real horizontal and vertical room (plus a wider Loremaster search bar and recalibrated row wrapping).
- **Always-Visible `X/Y Acquired` Subtext (Loremaster):** Updated dungeon card subtext, the top telemetry bar, and `/lm status` to always display **`<acquired>/<remaining> Acquired`** (e.g. `0/6 Completed · 0/6 Acquired`, `1/7 Completed · 0/6 Acquired`, or `0/7 Completed · 6/7 Acquired - 1 In Progress`, where `remaining = total - completed`).

## [2.4.5] - 2026-12-21

### Level Tracker & Journey Replay (`1.0.52`)
- **Journey Events & Timeline Sub-Setting Window (`Journey Settings > Events & Timeline…`):** Replaced the piecemeal Journey Settings toggles with a dedicated Flight Deck drawer controlling every Journey milestone and play-bar mark in one place:
  - **Per-Event Animated & Timeline Bar Toggles (All 39 Milestones):** Independently toggle **Animated** (floating map popups during replay) and **Timeline Bar** (colored scrubber ticks — including the cyan **Login** markers) for every milestone type, listed in your Milestone Settings order with live search and bulk `Anim: All / Off` and `Bar: All / Off` buttons.
  - **Timeline Extras:** Toggle **Level Ticks** and **Room Ticks** right at the top of the same drawer.
  - **Existing Settings Preserved:** Automatically migrates your saved `Vendor Sales`, `Repairs`, `Spec Switch`, `Trades & Skills`, and `Level Ticks` preferences while keeping all **Map Pin Events** and **Sound Effects** settings intact.

## [2.4.4] - 2026-12-21

### Loremaster (`0.1.3`)
- **Cleaner Dungeon Subtext & Summary Wording:** Updated dungeon card subtext, the top telemetry bar, and `/lm status` chat output to replace `"on quest"` phrasing with **`X/Y Completed · N Acquired`** (or **`X/Y Completed · N Acquired - M In Progress`** when any acquired quests have objective progress), where **Acquired** reflects the total quests currently held in your quest log.

## [2.4.3] - 2026-12-21

### Level Tracker & Journey Replay (`1.0.51`)
- **Mounted & Dismounted Journey Moments:** Added **Mounted** and **Dismounted** as live Journey Moments (recorded on non-taxi mount/dismount transitions without spamming on login, `/reload`, or loading screens):
  - **Sorted Directly Below Flight Ended:** Ordered right below **Flight Ended** across **Milestone Settings**, **Endgame** tracks, **Journey Settings > Map Pin Events**, and **Journey Settings > Sound Effects**.
  - **Smart Defaults:** Visible on Journey Replay by default (just like kills and deaths), **Map Pin** defaults to **Off**, and **Sound Effect** defaults to **Off / Unassigned**.
- **Journey Recovery Moved to Chat Commands:** Removed the **Recover Older History** and **Clear Estimates** buttons from the **Journey Settings** panel (tightening the settings drawer layout) and moved them to `/amxlt` chat commands:
  - `/amxlt recover` — recovers older timed history ranges and refreshes Journey Replay if open.
  - `/amxlt clearestimates` (or `/amxlt clear-estimates`) — clears recovered estimates while leaving measured recordings untouched.
  - `/amxlt help` — lists available Level Tracker chat commands.

## [2.4.2] - 2026-12-21

### Loremaster (`0.1.2`)
- **`SKIPPED` Status for Bypassed Optional Breadcrumbs:** Optional/breadcrumb prerequisite quests that were not completed now display a muted **`SKIPPED`** badge instead of `NOT ACQUIRED` whenever a later step in the chain or the main dungeon quest is already acquired or completed.

## [2.4.1] - 2026-12-21

### ArchmageX Hub (`2.4.1`)
- **Organized 3×2 Core Bay Columns:** Grouped the 6 Core modules into logical columns in `/amx`:
  - **Left Column:** **Loremaster** (top) & **Gatekeeper** (bottom).
  - **Center Column:** **Level Tracker** (top) & **Personal Stats** (bottom).
  - **Right Column:** **Error Collector** (top) & **Settings Sync** (bottom).

### Loremaster (`0.1.1`)
- **Clickable Map & TomTom Waypoints (`[Map]`):** Every quest and prerequisite giver location line is now clickable:
  - **Left-Click** opens the World Map directly to that zone (out of combat) and drops a live **TomTom** waypoint + crazy arrow (and native Blizzard map pin when supported). Inside-dungeon quests fall back cleanly to their dungeon entrance coordinates.
  - **Right-Click / Shift-Click** (or clicking during combat) opens a sleek Flight Deck **Waypoint Popup** with a pre-selected, copyable `/way` TomTom command and an **Open Map & Waypoint** button.
- **Full `"Prerequisite(s)"` Wording:** Replaced abbreviated `"Prereq"` / `"Prereqs"` labels throughout Loremaster with `"Prerequisite"` / `"Prerequisites"`.

## [2.4.0] - 2026-12-21

### New Core Module: Loremaster (`0.1.0`)
- **Dungeon Quest & Prerequisite Tracker (`/loremaster` / `/lm`):** Added **Loremaster** to the ArchmageX Core Suite — modeled after Gatekeeper in the SpaceX / Tesla Roadster Flight Deck style.
  - **All 19 Classic 1–60 Dungeons + WoW Forever Toggle:** Expandable dungeon cards ordered by level range (with multi-wing dungeons like *Scarlet Monastery*, *Maraudon*, *Blackrock Spire*, *Dire Maul*, and *Stratholme* grouped under one card with wing tags), including half-inside / half-outside quests (such as Maraudon's *The Pariah's Instructions*) marked `[In/Out]` and dropped-item quests marked `[Drop]`.
  - **Indented Prerequisite Lead-Up Sub-Sub-Lists:** Every dungeon quest with prerequisite chains shows its full lead-up sequence indented directly underneath — complete with giver NPC, zone, coordinates, and live per-step status so you know where to start and what is available.
  - **Live 4-State Progress Detection:** Tracks **Not Acquired** (with available / prereq-needed / level hints), **On Quest** (in quest log with 0 progress), **In Progress** (>0 objective progress or ready to turn in), and **Completed** per character in `LoremasterDB`.
  - **Smart Character Filtering & Search:** Automatically filters to your active character's faction and class, with live search (dungeon, quest, NPC, or prereq), status filter pills (`All`, `Not Acquired`, `Active`, `Completed`), and optional toggles for **Professions**, **T0.5 / Epic**, and **WoW Forever** custom dungeons.

### ArchmageX Hub (`2.4.0`)
- **Balanced 3×2 Core Bay:** Updated `/amx` to arrange all 6 Core modules into two balanced 3-card rows with adaptive left-rail sizing so all category navigation buttons remain visible without clipping.

## [2.3.9] - 2026-12-19

### Level Tracker & Journey Replay (`1.0.50`)
- **Journey Replay Sound Effects (`Journey Settings > Sound Effects…`):** Added a dedicated Flight Deck sub-setting menu for assigning custom in-game sound effects to any of the 37 Journey event types individually — **all defaulting to off/unassigned**.
  - **Per-Event Volume Slider & One-Click Unassign:** Each assigned event includes a `0%–100%` volume slider (powered by WoW Forever `1.60.1`'s native `C_Sound.PlaySound` volume override) with live audio preview, one-click **Test** and **Unassign** buttons, **Clear All**, and a `Master` / `SFX` / `Dialog` channel selector.
  - **Searchable Client Sound Library:** Dynamically indexes every named `SOUNDKIT` constant in your live client (plus categorized `CooldownViewerSoundData` alert sounds if present) with multi-word search, click-to-preview, and a **Custom SoundKit ID** input for any numeric ID.
  - **Natural Playback Only:** Sounds fire strictly during natural Journey Replay playback (muted while scrubbing, clicking the timeline or `< Event` / `Event >` step buttons, and never during live gameplay), with built-in burst throttling for high-speed replays.

## [2.3.8] - 2026-12-19

### Paladin HUD (`0.1.6`)
- **Visibility Fade-In & Fade-Out (`0.20s` Default, `0` = Instant):** Added smooth, combat-safe fade-in and fade-out transitions whenever Paladin HUD visibility changes (Auto-Hide Out of Combat, Show Only When Seal or CD Active, Preview Mode, and fullscreen World Map), with independent **Fade-In Time** and **Fade-Out Time** steppers in `/phud` Settings (plus `/phud fadein <0-2>` and `/phud fadeout <0-2>`, synced across characters via Settings Sync). Setting either timer to `0` switches that transition to **Instant**.

## [2.3.7] - 2026-12-18

### Roll Manager (`0.1.12`)
- **Combat-Safe Shift-Click Item Linking:** Fixed an issue where Shift-clicking an item icon in the Main Window or Mini Roller during combat could taint Blizzard's chat input box and trigger `[ADDON_ACTION_BLOCKED] ArchmageX -> SendChatMessage()` when sending chat. Shift-click linking now prefers `ChatFrameUtil.InsertLink` (with `ChatEdit_InsertLink` fallback) out of combat and safely blocks link insertion with a local chat notice while in combat.

## [2.3.6] - 2026-12-17

### Paladin HUD (`0.1.5`)
- **Horizontal Mode (Default Off):** Added **Horizontal Mode (Seal on Left)** in `/phud` Settings, rotating the entire HUD horizontally with the Active Seal Bay on the left and the Cooldown Well extending to the right while obeying all other layout, push/stack, slot count, scaling, visibility, and map-hiding settings.
- **Always Show Selected Spells (A–Z, Default Off):** Added an alternate display mode for both vertical and horizontal orientations that keeps all selected spells visible in alphabetical order even when off cooldown (muting icons while on cooldown and lighting them back up when ready).
- **Subtle Ready-to-Cast Glow (Default Off):** Added an optional sub-setting under Always Show Selected Spells that adds a soft, breathing Spec-Theme-synced Flight Deck rim glow around ready-to-cast spells.

## [2.3.5] - 2026-12-17

### Roll Manager (`0.1.11`)
- **AutoGreed Rules (`/rm autogreed` / `/rm ag`):** Added an **AutoGreed...** button in Roll Manager Settings opening an identical `980×696` Flight Deck sub-settings window mirroring **Autopass** — with every rule defaulting **OFF** (per-rarity toggles, per-character BoP & BoE Armor Type, Weapon Type, and Crafting Recipe matrices, plus Crafting Items, Junk, Food, Water, and Low Level Equippable Items).
  - **Overrides Autopass on Conflict:** Whenever an item matches both an enabled AutoGreed rule and an enabled Autopass rule, **AutoGreed wins** and rolls **Greed** immediately (printing a loud `[Roll Manager AUTO-GREED]` chat alert with the clickable item link and triggering rule, skipping the Mini Roller, and logging Greed in the Full window and Roll History). Non-conflicting items or disabled AutoGreed rules continue falling through to Autopass or normal manual rolling.

## [2.3.4] - 2026-12-17

### Paladin HUD (`0.1.4`)
- **Combat-Entry Visibility Fix:** Fixed an issue where **Show Only When Seal or CD Active** could momentarily hide an already-visible HUD when entering combat until a spell was cast. Paladin HUD now tracks active Seal `auraInstanceID`s across combat lockdown (via `GetUnitAuraInstanceIDs`, `GetAuraDuration`, and `UNIT_AURA` removal updates), never lets restricted combat aura scans clear an active Seal, and hardens combat cooldown checks.

## [2.3.3] - 2026-12-17

### Paladin HUD (`0.1.3`)
- **Show Only When Seal or CD Active (Default Off, Overrides Combat Visibility):** Added a **Show Only When Seal or CD Active** toggle in `/phud` Settings (`HUD Layout & Stack Order`). When enabled, it overrides **Auto-Hide Out of Combat** so the HUD stays visible whenever at least one Paladin Seal or tracked spell cooldown is active (in or out of combat) and hides cleanly when neither is present (**Preview Mode** still keeps it visible for positioning).

## [2.3.2] - 2026-12-17

### Paladin HUD (`0.1.2`)
- **Redesigned Module Icon:** Replaced the Paladin HUD icon with a new vertical Seal & Cooldown HUD emblem matching the unified ArchmageX obsidian, gunmetal, crimson red, and arcane violet-magenta palette.

## [2.3.1] - 2026-12-17

### Paladin HUD (`0.1.1`)
- **Auto-Hide Out of Combat (Default Off):** Added an **Auto-Hide Out of Combat** toggle in `/phud` Settings (`HUD Layout & Stack Order`). When enabled, the vertical Paladin HUD hides cleanly out of combat and reappears immediately upon entering combat (while **Preview Mode** temporarily keeps it visible out of combat for positioning and testing).

## [2.3.0] - 2026-12-17

### New Module: Paladin HUD (`0.1.0`)
- **Vertical Active Seal & Stacking Cooldown HUD (`/phud`):** Added a subtle SpaceX / Tesla Roadster Flight Deck vertical bar for Paladins with live **Spec Theme** sync.
  - **Active Seal Bay (Top Subframe):** Automatically displays whichever Paladin Seal is currently active (including **Seal of Fury**, **Seal of Righteousness**, **Seal of Command**, **Seal of the Crusader**, **Seal of Justice**, **Seal of Light**, **Seal of Wisdom**, **Seal of Martyrdom**, and any Seal learned in your spellbook) with a ticking duration countdown, returning to blank when the Seal expires or is consumed by Judgement.
  - **Dynamic Cooldown Stack (Bottom Subframe):** Holds up to **5** spells by default (`3–10` configurable) for the Paladin spells you choose in the searchable **Spell Selection** console (`/phud`).
  - **Customizable Stack & Push Order:** Defaults to newest casts appearing at the top and pushing older cooldowns downward, with independent toggles for **Start at Bottom** (anchor at bottom and push upward) and **Stack Downward / Upward (Keep First in Place)** (keep older cooldowns anchored while newer casts stack outward).
  - **Positioning, Scaling & Map Safety:** Movable anywhere (click-through when locked), scalable from `50%` to `200%`, includes live **Preview Mode** with **Simulate Cast**, and automatically hides behind the fullscreen World Map and returns when the map closes.

## [2.2.19] - 2026-12-14

### ArchmageX Hub
- **Top-Right Patch Notes Button & Viewer (`/amx notes`):** Added a square **Patch Notes** icon button directly to the left of the module count badge in the top-right header of `/amx` (also accessible via `/amx notes`, `/amx patchnotes`, or `/amx changelog`).
  - Displays every ArchmageX release from **`v2.0.0`** through the latest version in a two-pane Flight Deck viewer with an **All Releases** feed on the right, a clickable version rail on the left to jump to any single release, live **Spec Theme** sync, and Escape-to-close support.

## [2.2.18] - 2026-12-14

### Level Tracker & Journey Replay (`1.0.49`)
- **Non-XP, Grey & Level-60 Mob Kills in Journey Replay:** Added **Regular Mob Kill (No XP)** so grey/trivial mobs and level-60 regular mob kills now appear in Journey Replay (with their 3D creature portraits and kill badges), **Map Pin Events**, **Milestone Settings**, and **Level 60 Endgame** tracks.
  - **Retroactive Recovery:** Automatically recovers past non-XP kills already saved in your character's `eventHistory` archive (such as grey questing mobs or level-60 dungeon trash) without modifying saved data or duplicating XP/rare/boss kills.
  - **Live Recording Going Forward:** Records solo, pet, and party-assisted non-XP regular mob kills directly via `PARTY_KILL` (excluding critters and keeping XP charts strictly XP-only).

## [2.2.17] - 2026-12-10

### Roll Manager (`0.1.10`)
- **Auto-Pass by Crafting Recipes (BoP & BoE, Per-Character):** Added a dedicated **Auto-Pass by Crafting Recipes — BoP & BoE** section to `/rm autopass` covering all 8 Classic crafting tradeskills (**Alchemy**, **Blacksmithing**, **Cooking**, **Enchanting**, **Engineering**, **First Aid**, **Leatherworking**, and **Tailoring**) with individual `[BoP]` and `[BoE]` toggles (all default OFF).
  - Click any tradeskill label (such as **Tailoring Recipes**) to toggle both BoP and BoE at once, or toggle `[BoP]` and `[BoE]` independently per character.
  - Class skill books (such as *Tome of Arcane Brilliance*) are always excluded; crafting recipes also show grey `[<Tradeskill>]` bracket tags on roll cards and report the triggering recipe rule (e.g. `(Rule: Tailoring Recipes BoP)`) in loud `[Roll Manager AUTO-PASS]` chat alerts.

## [2.2.16] - 2026-12-10

### Roll Manager (`0.1.9`)
- **Separate BoP & BoE Rows for Armor and Weapon Autopass:** Subdivided every Armor type (**Cloth**, **Leather**, **Mail**, **Plate**, **Shields**) and all 15 Classic Weapon types in `/rm autopass` into independent **BoP** and **BoE** rows across **Common**, **Uncommon**, **Rare**, **Epic**, and **Legendary** (saved per character)—so you can auto-pass unusable BoP drops while still rolling on valuable BoE items for the Auction House.
  - Click a **BoP** or **BoE** mini-badge to toggle all 5 rarities on that bind row, or click the armor/weapon type name to toggle all 10 BoP + BoE rarities at once.
  - Loud `[Roll Manager AUTO-PASS]` chat alerts now indicate whether the BoP or BoE rule fired (e.g. `(Rule: Plate BoP (Rare))`), and existing `v2.2.14` / `v2.2.13` armor and weapon settings migrate cleanly.

## [2.2.15] - 2026-12-10

### Roll Manager (`0.1.8`)
- **Loud Auto-Pass Chat Alerts with Item Link:** Whenever Autopass automatically passes on a loot roll, Roll Manager now prints a high-visibility `[Roll Manager AUTO-PASS]` message to your chat box with the clickable item hyperlink (so you can inspect exactly what was passed), its `[Armor / Weapon Type]` tag, and the rule that triggered it (e.g. `(Rule: 1H Swords (Uncommon))`).

## [2.2.14] - 2026-12-10

### Roll Manager (`0.1.7`)
- **`[Armor / Weapon Type]` Tags on Roll Cards:** Added a grey `[Type]` tag (matching the roll-tally text color, e.g. `[Leather]`, `[Cloth]`, `[Plate]`, `[Cloak]`, `[Shield]`, `[1H Sword]`, `[2H Axe]`, `[Dagger]`) right next to the item name on both the **Mini Roller** and **Full Roll View**, automatically clamping long item names so the tag and countdown timer never collide.
- **Per-Character Armor Type × Rarity & Weapon Type × Rarity Autopass Matrices:** Upgraded `/rm autopass` to a zero-scroll 2-column Flight Deck console featuring per-character **Common / Uncommon / Rare / Epic / Legendary** rarity toggles for every Armor type (**Cloth**, **Leather**, **Mail**, **Plate**, **Shields**) and all 15 Classic Weapon types (**1H/2H Axes**, **1H/2H Maces**, **1H/2H Swords**, **Daggers**, **Fist Weapons**, **Polearms**, **Staves**, **Bows**, **Crossbows**, **Guns**, **Wands**, **Thrown**).
  - Click any armor or weapon type label to toggle all 5 rarities on or off at once.
  - Existing `v2.2.13` per-character armor auto-pass selections migrate cleanly; Cloaks remain excluded from Cloth auto-pass and crafting Trade Goods are never affected.

## [2.2.13] - 2026-12-10

### Roll Manager (`0.1.6`)
- **Auto-Pass by Armor Type (Per-Character, Default OFF):** Added **Cloth**, **Leather**, **Mail**, and **Plate** toggles in `/rm autopass` under **Auto-Pass by Armor Type**.
  - Saved per character so alts of different armor classes keep their own rules.
  - Overrides rarity OFF settings, sends `PASS` immediately, keeps auto-passed armor off the Mini Roller, and logs `Pass` in Full view and Roll History.
  - Always excludes Cloaks from Cloth auto-pass and never affects Shields or crafting Trade Goods (such as Runecloth or Rugged Leather).

## [2.2.12] - 2026-12-08

### Roll Manager (`0.1.5`)
- **Skip BoP Confirmation Prompts (Default OFF):** Added a clear **Skip BoP Confirmation Prompts** toggle in `/rm settings` (under **Popup & Automation**, off by default) that automatically confirms Bind on Pickup loot rolls, disenchant rolls, and direct BoP loot pickups while dismissing Blizzard's confirmation popup without affecting unrelated dialogs or BoE equip prompts.

## [2.2.11] - 2026-12-08

### Power Cast Bar (`0.1.70`)
- **Proper Icons for Crafting, Professions, Interact Prompts & Spec Switching:** Fixed non-spell casts displaying generic placeholder icons (such as the blue-purple `136243` tradeskill icon on recipes like **Heavy Linen Bandage**, `Temp`, or `?`) on both the live cast bar and **Cast Layout History**:
  - **Trade Skills & Crafting:** Automatically resolves the crafted item or recipe icon (with Smelting, Enchanting, and profession icon fallbacks even when the crafting window is closed).
  - **Dual Spec Switching:** Displays the icon of the talent specialization you are switching into.
  - **Professions, Gathering, Mounts, Items & World Interactions:** Displays matching native WoW icons for Mining, Herbalism, Skinning, Fishing, Pick Lock, Disenchant, Opening, Reading, Digging, Breaking, Repairing, mounts, and usable items, while leaving all regular spells untouched.

## [2.2.10] - 2026-12-08

### Power Cast Bar (`0.1.69`)
- **Fixed Floating Red Interrupt Glow on Cancelled Spells:** Fixed Blizzard's stock `PlayerCastingBarFrame` red interrupt failure glow bleeding through above Power Cast Bar when a spell is cancelled or interrupted. Stock castbar suppression now recursively mutes nested regions, clears `ignoreParentAlpha` while suppressed (restoring it cleanly in Edit Mode or when disabled), hides transient stock glow/flash textures, and stops visual-only stock glow animations—keeping Edit Mode and combat action bars completely taint-free.

## [2.2.9] - 2026-12-08

### Power Cast Bar (`0.1.68`)
- **Blizzard Bar Texture Toggle:** Added an optional **Blizzard bar texture** toggle (default **OFF**) in `/pcb` Settings that applies Blizzard's default swirling cast bar fill texture (`ui-castingbar-filling-standard`), desaturated and tinted cleanly by your active Power Cast Bar color rules (Custom Color, Match specialization color, Match spell color, Match global color on centered spells, and fail/interrupt flash).
- **Blizzard End Glow Toggle:** Added an independent **Blizzard end glow** toggle (default **OFF**) in `/pcb` Settings that adds a luminous additive trailing bloom and Blizzard `UI-CastingBar-Spark` flare along the leading edge of the cast bar across timed casts, preview, completed cast linger, and restricted combat timer bars. Both toggles sync across characters via Settings Sync.

### Rogue Plate Points (`0.1.13`)
- **Blizzard Bar Texture & End Glow on Energy Bar:** Added independent **Blizzard Bar Texture** (`/rpp energytexture`) and **Blizzard End Glow** (`/rpp energyglow`) toggles (both default **OFF**) in `/amx` → **Rogue Plate Points** → **Energy Bar Settings**.
- **Color-Accurate & Rounded/Square Safe:** When **Energy Yellow** is selected, Blizzard's cast bar texture keeps its authentic golden-yellow look; when **Red** or **Gunmetal** is selected, it desaturates and tints cleanly. Both the texture and additive end glow work across **Rounded** (circle-masked stadium ends) and **Square** bar shapes, stay 100% secret-value safe in combat and instances, and sync via Settings Sync.

## [2.2.8] - 2026-12-08

### Rogue Plate Points (`0.1.12`)
- **Optional Energy Bar Underneath Combo Points:** Added a toggleable Energy Bar (default **OFF**) beneath your target nameplate combo points, accessible via `/amx` → **Rogue Plate Points** → **Energy Bar Settings** (or `/rpp energybar` / `/rpp energy on|off`).
- **Automatic Upward Offset, Gap & Vertical Position:** Enabling the Energy Bar automatically shifts your combo points upward by the bar's height plus gap. Customize **Gap to Combo Points** (`0–60`, default `4`) and **Vertical Position / Offset** (`-150` to `300`, default `0`) to move the energy bar up or down while pushing the combo points along with it obeying the gap.
- **Rounded or Squared Shape & Dynamic Width Matching:** Toggle between **Rounded** pill (default) and **Square** shapes, keep **Match Combo Points Width** (default **ON**) so both ends align flush with the outermost combo points as pip size or gap changes, or turn it off to set a **Manual Bar Width** (`20–400`). Includes customizable **Bar Height** (`2–30`, default `10`) and **Energy Yellow** (default), **Red**, or **Gunmetal** colors.
- **Combat & Plater Safe:** Uses native `StatusBar` rendering compatible with restricted combat values, shares Border Thickness and Inactive Fill with combo points, inherits Plater and Blizzard nameplate scaling/visibility, previews at 75% energy during `/rpp test`, and syncs across characters via Settings Sync.

## [2.2.7] - 2026-12-08

### Owned Items (`0.9.19`)
- **Fixed Wide-Thumb Scrollbar Dragging:** Replaced WoW's native `Slider` widget in Owned Items' horizontal and vertical scrollbars with a custom procedural relative-drag scrollbar (`Frame` track + draggable `Button` thumb). Grabbing anywhere on the horizontal or vertical scrollbar thumb now tracks 1:1 with your mouse cursor without jumping or moving in the opposite direction.

## [2.2.6] - 2026-12-08

### Owned Items (`0.9.18`)
- **Fixed Inverted Horizontal Scrollbar:** Fixed the bottom horizontal scrollbar in the Owned Items inventory window moving in the opposite direction—dragging the thumb right now scrolls right to reveal additional character columns, and dragging left scrolls left. Also added horizontal mouse-wheel scrolling over the bottom scrollbar (and Shift + mouse wheel over the item table).
- **Manage Characters & Delete Confirmation Dialog:** Added a **Characters** button in the Owned Items toolbar (and **Manage Characters** in `/amx` Settings) to view all saved character snapshots and delete snapshots for characters you have deleted in WoW, complete with a **Confirm Removal** dialog. The currently logged-in character is always protected from deletion.

## [2.2.5] - 2026-12-08

### ArchmageX Hub & Owned Items (`0.9.17`)
- **Direct Inventory Open from Hub Card:** Clicking the **Owned Items** card in `/amx` now opens the **Owned Items** inventory browser window directly (bringing it to the front if already open), while the **Settings** button on the card opens Owned Items Settings.

## [2.2.4] - 2026-12-08

### Profession Tooltip Info (`0.1.2`)
- **ArchmageX Suite Icon & Palette Match:** Regenerated the **Profession Tooltip Info** module icon (`Icon.tga`) to match the unified ArchmageX palette—matte obsidian background, flush beveled gunmetal-silver square border, dark forged carbon-steel pickaxe & crafting gear with Roadster crimson red rune seams, and a luminous arcane magenta-violet crystal herb leaf—and aligned the `/pti` chat prefix color with the suite.

## [2.2.3] - 2026-12-08

### Profession Tooltip Info (`0.1.1`)
- **Show Current Skill Level (`(10/65)`):** Added a new default-ON **Show current skill level** toggle in `/amx` → **Profession Tooltip Info** (`/pti`) so red trade skill lines display your current effective skill alongside the minimum requirement (e.g., `Mining (10/65)`, `Herbalism (65/70)` including positive gear/enchant/racial bonuses, `Locked (25/70)`).
- **Live Updates & Clean Fallbacks:** Refreshes automatically on skill-ups and equipment changes, falls back cleanly to `(required)` when toggled off or when your skill already meets the minimum (such as a wrong profession specialization), and syncs across characters via Settings Sync.

## [2.2.2] - 2026-12-08

### Power Cast Bar (`0.1.67`)
- **Match Global Color on Centered Spells:** Updated the centered-spell color toggle in `/pcb` Settings to **Match global color on centered spells** so centered utility casts (Hearthstone, mounting, gathering, crafting, opening) follow ArchmageX's global theme color—using your active Spec Theme color when Spec Theme is enabled, and default Roadster Red when Spec Theme is disabled. Works alongside both **Match spell color** and **Match specialization color**, repaints live when toggling Spec Theme in `/amx`, and carries over any saved `2.2.1` toggle cleanly.

## [2.2.1] - 2026-12-08

### Power Cast Bar (`0.1.66`)
- **Match Spec Color on Centered Spells:** Added a new **Match spec color on centered spells** toggle in `/pcb` Settings directly under **Match specialization color**. It can be turned on alongside **Match spell color** (or Custom Color) so regular spells keep their spell school colors while centered utility casts (Hearthstone, mounting, gathering, crafting, opening, etc.) use your active specialization or class color.
- **Settings Sync & Live Layout Updates:** Synced via Settings Sync, automatically dimmed without losing its saved value when full **Match specialization color** is already enabled, and repaints live if you toggle an active cast between normal and centered layout in Cast Layout History.

## [2.2.0] - 2026-12-08

### New Module: Profession Tooltip Info (`0.1.0`)
- **Minimum Skill Suffix on Red Trade Skills (`/pti`):** Whenever a tooltip displays a **red** trade skill line without a skill number, **Profession Tooltip Info** appends the minimum required skill level before it turns orange/usable (e.g., `Mining` → `Mining (65)`, `Herbalism` → `Herbalism (70)`, `Skinnable` → `Skinnable (50)`, `Locked` → `Locked (175)`). Non-red lines (orange, yellow, green, grey, white) and lines that already include a `(<number>)` suffix are left untouched.
- **Full Classic Era + WoW Forever Coverage:** Covers all Classic Era and WoW Forever Mount Hyjal **Mining** veins/deposits/lodes (`Copper Vein` 1 through `Heavy Thorium Lode` 300 and `Obsidian Chunk` 305), **Herbalism** nodes (`Peacebloom` 1 through `Black Lotus` / `Demonsage` / `Marefoil` 300), **Corpse Gathering** (`Skinnable`, `Mining`, `Herbalism`, `Engineering` via the Classic mob-level formula), **Lockpicking** (fixed-level footlockers, lockboxes, junkboxes, and fished locked chests), and **Equippable / Usable Item** profession & specialization requirements (`Gnomish`/`Goblin Engineering` 200, `Armorsmith`/`Weaponsmith` 200, Master Weapon Smiths 250, Leatherworking specializations 225, and base trade skill requirements at 1).
- **Hub Integration:** Registered in `/amx` under **Tools & UI** with a custom icon and individual category toggles for nodes, corpses, items, and lockpicking.

## [2.1.5] - 2026-12-08

### Forever Talent Planner (`0.2.14`)
- **Centered Calculator / Live Talents Toggle:** Moved the **Calculator** / **Live Talents** toggle button to the horizontal center of the top bar so it sits cleanly between the `Primary`/`Secondary` tabs and `Search` box on Live Talents and centered in the Calculator header bar.
- **Separate Level Mode Buttons:** Replaced the **Use Max Level** checkbox on the Calculator header with two separate buttons — **Use Current Level** and **Use Max Level** — matching the **Calculator** / **Live Talents** active/inactive Flight Deck button style and live Spec Theme sync.

## [2.1.4] - 2026-12-08

### Roll Manager (`0.1.4`)
- **Fixed Edit Mode & Action Bar Combat Taint:** Removed all `:Hide()` calls on Blizzard's bottom-managed `GroupLootContainer` and `GroupLootFrame1`–`GroupLootFrame4` frames, eliminating `ADDON_ACTION_BLOCKED` errors on `MainActionBar:SetPointBase()`, `MultiBarBottomLeft:ClearAllPointsBase()/SetPointBase()`, and `MultiBarBottomRight:ClearAllPointsBase()/SetPointBase()` that could cause action bars to disappear in combat. Blizzard roll frames are now suppressed with pure C-side `SetAlpha(0)` (including direct sub-parts) plus `EnableMouse(false)` and `SetMouseMotionEnabled(false)` on roll frames and buttons, restoring cleanly when toggled off.

### Power Cast Bar (`0.1.65`)
- **Fixed Edit Mode & Action Bar Combat Taint:** Removed `:Hide()`, `:Show()`, `:UpdateShownState()`, and `:StopInterruptAnims()` calls on Blizzard's bottom-managed `PlayerCastingBarFrame` and `OverlayPlayerCastingBarFrame`. Stock castbar suppression now uses pure C-side `SetAlpha(0)` across the frame, its `StatusBarTexture`, and all direct child regions/frames so native fade/flash animations remain invisible without tainting `UIParentBottomManagedFrameContainer` or Edit Mode action bar layout, and restores original alphas cleanly when disabled or in Edit Mode.

## [2.1.3] - 2026-12-07

### Roll Manager (`0.1.3`)
- **Newest-on-Top Full Roll View:** Updated the Full Roll View item list so newest rolls appear at the top and older items populate downward by default (matching Roll History, while the Mini Roller continues presenting oldest/soonest-expiring rolls first).
- **Clean Winner Banner Text:** Removed the unsupported star glyph from resolved `WON BY` item card banners so they render cleanly in WoW's default font, and updated **Clear Completed** to select the newest remaining roll when the selected item is cleared.

## [2.1.2] - 2026-12-07

### Roll Manager (`0.1.2`)
- **Fixed Party Roll Tracking & Winner Resolution:** Stripped Blizzard's `[Loot]:` / `|HlootHistory:...|h[Loot]|h:` hyperlink prefixes from `CHAT_MSG_LOOT` messages and `GlobalStrings` templates so party Need/Greed/Disenchant selections, numeric roll values, winners, and `receives loot` fallbacks are recorded live whether the Full window is open or closed.
- **WoW Forever Two-Word Character Name Support:** Reconciled two-word names (such as `Tot Nak` or `Astrid Voss`) against first-word `UnitName` party roster entries with zero duplicate rows, upgraded display labels cleanly, and finalized remaining pending members as Passed once a winner is crowned.
- **Expanded `C_LootHistory` Sync & Diagnostics:** Added `LOOT_HISTORY_UPDATE_ENCOUNTER`, `GetAllEncounterInfos` / `GetSortedDropsForEncounter`, and `Enum.EncounterLootDropRollState` mapping, plus a read-only `/rm debug` diagnostic command.
- **Fixed Status Badge Glyphs:** Replaced unsupported Unicode glyphs (`✓`, `★`, `✦`) in Party Roll Status rows with crisp `FRIZQT__.TTF`-native `W` / `N` / `G` / `D` / `X` / `?` badges.

## [2.1.1] - 2026-12-07

### Roll Manager (`0.1.1`)
- **Fixed Hide Blizzard Roll Frames:** Rebuilt Blizzard roll frame suppression to hook `GroupLootContainer`, `GroupLootFrame1`–`GroupLootFrame4` (`OnShow`, `Show`, and `SetAlpha`), and Blizzard's `GroupLootFrame_OpenNewFrame` / `GroupLootContainer_AddFrame` / `GroupLootContainer_Update` directly—keeping native Blizzard roll popups hidden and click-through both out of combat and during combat lockdown without tainting `UIParent`.
- **Default ON:** Confirmed **Hide Blizzard Roll Frames** defaults to **ON** on new installs while restoring native Blizzard frames immediately if toggled off in `/rm settings`.

## [2.1.0] - 2026-12-07

### New Module: Roll Manager (`0.1.0`)
- **Portrait 9:16 Loot Roll HUD (`/rm`):** Automatically pops up during active loot rolls in a **party or raid** (default ON) with an optional toggle for **solo** play (default OFF), stacked cleanly with normal or compact Active Rolls on top (BoP tucked right beside the item name), Ready-Check Party Roll Status below, a clean `History` / `Clear Completed` / `Settings` bar, and a bottom-right 6-dot corner drag-to-scale grip. **Hide Completed Items** and **Hide Blizzard Roll Frames** default ON.
- **Always Show Mini Roller (`/rm mini`):** **Always Show Mini Roller** (default ON) and **Full Window Out of Combat Only** (default ON) display a non-stacking single-card Mini Roller in Blizzard's default roll zone with a high-visibility queue badge (`1 OF N (+K MORE)`), clickable quality pips, optional **Use Compact Mini** (default OFF), separate **Lock Mini Roller Position** (default ON), and **Close Mini When Full Opens** (default OFF). Voting or timer expiration immediately advances to the next pending roll and auto-hides when done.
- **Mis-Click-Proof Action Buttons:** Generously padded **NEED**, **GREED**, and **Disenchant** buttons on the left with **PASS** isolated on the far right, plus automatic **PASS** on roll timer expiration. **Disenchant** defaults OFF unless the character has Enchanting trained (skill ≥ 1) while honoring explicit per-character ON/OFF overrides.
- **Dedicated Autopass Rules (`/rm autopass` or `Autopass...` in `/rm settings`):** Optional per-rarity auto-pass toggles (Poor through Legendary, all default OFF) plus category/level rules (**Crafting Items**, **Junk**, **Food**, **Water**, and **Low Level Equippable Items** with configurable level gap defaulting to `12` that overrides rarity rules). Auto-passed items skip the Mini Roller and record as **Pass** in the Full window and Roll History.
- **Session Reset, Unlimited Roll History & Flight Deck Settings (`/rm history`, `/rm settings`):** Current view resets on each new party/raid while completed real rolls archive permanently with search/filter controls and a Clear History confirmation modal; includes 3 independent **50%–150%** scales (`Full Window`, `Mini Roller`, `Settings & History`), live **Spec Theme** sync across all 6 Roll Manager windows, and built-in simulators (`/rm test`, `/rm testmini`) that never pollute real history.

### ArchmageX Hub & Suite Organization
- **Show Experimental Modules Toggle:** Added a **Show Experimental Modules** switch (default **OFF**) next to **Spec Theme** in the `/amx` hub footer; when off, experimental modules and any resulting empty categories (such as **Unit Frames & Shields**) are hidden cleanly from both the left category rail and the main deck.
- **Category, Experimental & Theme Polish:** Marked **Bag Upgrade Highlight** (`0.1.11`) as Experimental (default OFF for new installs), moved **Class Reagents** into **Bags & Inventory**, renamed **Reagents & Vendors** to **Vendors**, and synced the minimap button tooltip title color to the active **Spec Theme**.

### Level Tracker (`1.0.48`)
- Unified the Live Popout and Journey Replay corner resize grip glyph to the same 6-dot diagonal pixel staircase used by **AngryMobs** and **Roll Manager**.

## [2.0.0] - 2026-12-07

### Unified Single-Addon Packaging (`ArchmageX 2.0.0`)
- **Single AddOn List Checkbox:** Consolidated all 27 ArchmageX suite folders into one unified `Interface/AddOns/ArchmageX/` addon so the entire suite is enabled or disabled with a single **`ArchmageX`** checkbox in WoW's AddOn List.
- **Cleaner AddOn List Presentation:** Removed the `"ArchmageX Suite"` category dropdown, sub-addon breakout rows, and the `[Core]` title suffix—ArchmageX now appears cleanly as **`ArchmageX`** with its custom hooded archmage emblem.
- **Full Modular Control in `/amx`:** All 26 modules retain their isolated namespaces, custom icons, and individual ON/OFF switches inside the `/amx` hub.
- **Upgrade Note (`1.0.x` → `2.0.0`):** Because WoW stores SavedVariables by addon folder name, all suite settings and character histories now save in `WTF/.../SavedVariables/ArchmageX.lua`. If upgrading manually from `1.0.x`, remove the 26 legacy sub-addon folders from `Interface/AddOns/` before launching WoW.

## [1.0.16] - 2026-12-06

### KillConfirmed (`0.2.23`)
- Fixed a Z-order layering bug in the redesigned `/kc` Settings window where card backgrounds masked selected spell names, live damage estimate readouts, **Wait** / **Ready** labels, opacity `%` values, and left-column spell list headers (`<Class> spells`, `Filter`, and page counters).

## [1.0.15] - 2026-12-06

### KillConfirmed (`0.2.22`)
- **Combat Persistence Fix:** Fixed Paladin **Holy Strike** (and other weapon-damage spells) disappearing once combat starts when `UnitDamage()` returns restricted/secret values in combat lockdown, refreshing cleanly from live stats as soon as combat ends.
- **Incoming Melee Damage Preview:** Added a default-ON **Melee** incoming damage preview band in v2 Overlay Blocks while auto-attacking, with matching color, opacity, **Min offset**, **Max range**, and **Melee edge** subsettings—pushing overlapped Kill Blocks cleanly to the left just like casts and projectiles.
- **Live Damage Readout:** Selected spell slots in `/kc` now display their live computed damage range (e.g., `Est: 11-16 (Minimum: 11)`) so weapon + bonus spell math is immediately visible.
- **Suite-Matched Settings UI:** Redesigned the `/kc` Settings window to match the rest of the ArchmageX Flight Deck aesthetic with procedural dark carbon surfaces, Tesla toggle switches, alloy buttons, and live **Spec Theme** color sync.

## [1.0.14] - 2026-12-06

### KillConfirmed (`0.2.21`)
- Fixed weapon-damage tooltip parsing for Paladin **Holy Strike** and other hybrid strikes worded with `"plus an additional X to Y as <School> damage"` (or `"plus X to Y <School> damage"`), resolving `"Estimate unavailable"` on Paladin.
- Added `"as <School> damage"` support for direct spell tooltips and added a read-only `/kc debug [spell]` diagnostic command.

## [1.0.13] - 2026-12-06

### Larger Hub Icons & Window Header Branding
- Enlarged the `/amx` hub header bar (`62px`) and main **ArchmageX** emblem (`46×46`), shifting the title and subtitle cleanly to the right.
- Enlarged all module card icons in `/amx` to `38×38` (`52px` card height) with adjusted left-aligned text spacing so every custom icon stands out clearly.
- Added each module's matching custom icon to the header bar of `/amx`'s shared module options dialog as well as every standalone addon window and settings panel across the suite (**Level Tracker**, **Journey Replay**, **Personal Stats**, **Power Cast Bar**, **Gatekeeper**, **Error Collector**, **Owned Items**, **AngryMobs**, **Bag Upgrade Highlight**, **DoubleTargetFrame**, **Forever Talent Planner**, **KillConfirmed**, **Reagent Caddy**, and **Target Combat Stats**).

## [1.0.12] - 2026-12-06

### Custom ArchmageX Module Icon Pack (All 27 Addons)
- Added bespoke `256×256` custom icons (`Icon.tga`) for all **26** ArchmageX modules matching the main **ArchmageX** emblem's forged carbon-steel, Roadster crimson, and arcane violet visual identity.
- Wired every module's custom icon across WoW's AddOns list (`## IconTexture:`), `/amx` hub cards, and standalone minimap buttons (**Owned Items**, **Personal Stats**, and **InstantQuestFlow**).
- Updated `/amx` hub card icon framing (`Windows.lua`) to preserve the beveled metallic border on custom suite icons while keeping standard cropping for stock Blizzard icons.

## [1.0.11] - 2026-12-06

### Level Tracker (`1.0.45`) & Personal Stats (`0.6.83`)
- Removed the **Preview Endgame** button from the Level Tracker toolbar for a cleaner layout.
- Removed the **Apply Earlier Estimate** button from the Zones tab in both Level Tracker and Personal Stats.
- Automatically hide the **Estimated** table column and chart legend whenever no estimates are present, expanding the remaining columns across the full width.

## [1.0.10] - 2026-12-06

### Hub & First-Run Experience (`ArchmageX 1.0.10`)
- Added amber **EXPERIMENTAL** badges in the `/amx` hub for modules still in active tuning: **DoubleTargetFrame** (`0.3.11`), **Shield Bar** (`0.1.9`), **Target Combat Stats** (`0.4.12`), and **Class Reagents** (`0.1.5`).
- Defaulted all four experimental modules to **OFF** for new installs while preserving existing saved preferences.
- Ensured non-experimental popup windows (including **Personal Stats** `0.6.82` live tracker, **Level Tracker** live popout, and **AngryMobs**) start closed by default so first-time users aren't greeted by unexpected popups.

## [1.0.9] - 2026-12-06

### Suite Packaging & Metadata (`ArchmageX 1.0.9`)
- Added CurseForge Project ID (`1856720`) metadata to all 27 addon manifests.
- Added the ArchmageX MIT `LICENSE.txt` and synchronized internal version numbers across all 27 suite modules.
