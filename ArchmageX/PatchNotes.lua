local _, N = ...
-- Auto-generated from tools/public-changelog.md (v2.0.0 onward) by tools/archmagex.py.
N.PATCH_NOTES = {
    {
        version = "2.7.15",
        date = "2027-01-02",
        sections = {
            {
                title = "Roll Manager (0.1.15)",
                items = {
                    { indent = 0, text = "|cffffffffUnified Dark Forged Obsidian Theme:|r Darkened the Full Roll View, Mini Roller, Settings, Roll History, Autopass, and AutoGreed windows (including scroll wells, item cards, section panels, scrollbar tracks, status/queue pills, vote banners, switch off-tracks, and rarity/BoP/BoE pills) to match the canonical ArchmageX Forged Obsidian dark palette (#07080A hull, #0C0E11 header, #0A0B0E section panels, #0C0D10 cards, #050507 wells)." },
                    { indent = 0, text = "|cffffffffVibrant Roll Option Text Colors:|r Replaced pastel/muted roll labels with crisp, high-saturation cockpit colors across buttons, party status badges, banners, tally bar, and chat alerts - |cffffffffNEED|r (#29FF6B electric emerald), |cffffffffGREED|r (#2EDBFF electric cyan), |cffffffffPASS|r (#FF575C vivid crimson), |cffffffffDisenchant|r (#CC75FF arcane violet), |cffffffffWait|r (#FFC224 amber-gold), and |cffffffffBoP/BoE|r badges (#FF5761 / #33E0FF)." },
                },
            },
            {
                title = "Suite-Wide Dark Theme Unification (ArchmageX Hub, Greed is Good 0.1.33, KillConfirmed 0.2.26, Paladin HUD 0.1.24)",
                items = {
                    { indent = 0, text = "Audited all 33 ArchmageX modules and aligned the remaining slightly lighter surfaces in the |cffffffffArchmageX Hub|r (plus all 12 Hub-built module settings panels), |cffffffffGreed is Good|r, |cffffffffKillConfirmed|r, and |cffffffffPaladin HUD|r onto the exact same canonical Forged Obsidian surface palette (#07080A hull, #0C0E11 header, #0C0D10 cards, #050507 wells) so every window across the suite matches seamlessly side by side." },
                },
            },
        },
    },
    {
        version = "2.7.14",
        date = "2027-01-02",
        sections = {
            {
                title = "Loremaster (0.1.18)",
                items = {
                    { indent = 0, text = "|cffffffffPaladin & Warlock Level 40 & 60 Class Mount Quests (CLASS MOUNT QUESTS (LV 40 & 60)):|r Added a dedicated Class Mount section sorted directly beneath |cffffffffT0 UPGRADE CHAIN (TIER 0.5)|r (auto-shown for Paladins and Warlocks only, hidden for other classes), with every quest ID, optional city-trainer breadcrumb, and NPC coordinate verified against live |cffffffffWoW Forever 1.60.1|r:" },
                    { indent = 1, text = "|cffffffffPaladin (Lv 40 Summon Warhorse & Lv 60 Summon Charger):|r Alliance (The Tome of Nobility 1661 + optional Ironforge breadcrumbs 4485/4486, and the full 12-step Lord Grayson Shadowbreaker -> Judgment and Redemption 7638-7647 Charger chain) and |cffffffffWoW Forever Horde Paladin|r (A Paladin's Steed 94971 + optional Report to Danitha 97022, and the full 12-step A Worthy Endeavor -> Justice and Retribution 97174-97185 Charger chain)." },
                    { indent = 1, text = "|cffffffffWarlock (Lv 40 Summon Felsteed & Lv 60 Dreadsteed of Xoroth):|r Both factions (Summon Felsteed 4490 with faction-filtered optional city breadcrumbs 4488/4487 & 3631/4489, and the full 11-step Rage of Blood -> Dreadsteed of Xoroth 7563-7631 chain with optional Mor'zul Bloodbringer 7562 faction breadcrumbs)." },
                },
            },
        },
    },
    {
        version = "2.7.13",
        date = "2026-12-30",
        sections = {
            {
                title = "Gatekeeper (0.1.11) & Loremaster (0.1.17)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Scroll Getting Stuck Off-Screen & Auto-Reset to Top on Filter Changes:|r Fixed the procedural ScrollBar:SetMinMaxValues() clamp bug where shortening a scrolled list (by changing filters, toggles, search text, or collapsing cards) silently clamped the scrollbar value to 0 without moving the list content back into view, leaving the viewport blank and unable to scroll up. Both windows now reset scroll cleanly to the top (0) whenever you change filter pills, category toggles, or search text, and always re-sync the list anchor whenever list height shrinks." },
                },
            },
        },
    },
    {
        version = "2.7.12",
        date = "2026-12-30",
        sections = {
            {
                title = "Greed is Good (0.1.32)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Net Worth Line Chart at Longer Timeframes (1W / 1M / 3M / YTD / 1Y / All):|r" },
                    { indent = 1, text = "Replaced coarse close-only daily line points with a stitched multi-resolution, extrema-preserving line series (candles1d -> candles1h -> candles15m, bounded to <= 140 compressed OHLC bins) that preserves intra-day High/Low peaks and places All-Time High (athAt) and All-Time Low (atlAt) at their exact timestamps so the line curve visibly reaches the dashed |cffffffffATH|r line at default 1.0x zoom without needing to zoom out." },
                    { indent = 1, text = "Fixed start-of-day vs. end-of-day timestamp misalignment (which previously shifted daily close drops up to 24 hours left onto earlier level markers and created fake flatlines), rendering offline periods as flat shelves and extending the live curve cleanly up to the current time." },
                    { indent = 1, text = "Fixed Lua flag-isolation bugs in Chart.lua so Net Worth mode toggles (nwChartMode, nwFancyCandles, nwShowEMA, nwShowVolume, nwShowGrid, nwShowCrosshair) never bleed from Session chart settings, and spaced Net Worth Line Mode X-axis date ticks evenly across time." },
                },
            },
        },
    },
    {
        version = "2.7.11",
        date = "2026-12-30",
        sections = {
            {
                title = "Loremaster (0.1.16)",
                items = {
                    { indent = 0, text = "|cffffffffFull Database-Wide NPC Location & Quest-Giver Audit (WoW Forever 1.60.1 Verified):|r Audited every single dungeon quest, prerequisite lead-up, and Tier 0.5 step against live |cffffffffWoW Forever 1.60.1|r map projections and Classic sources:" },
                    { indent = 1, text = "|cffffffffT0 Upgrade Chain (Tier 0.5) Fixes:|r Moved |cffffffffAnthion Harmon|r from (76.2, 52.4) to his true location directly outside the main |cffffffffStratholme|r entrance in Eastern Plaguelands |cffffffff(26.1, 11.7)|r (using the Extra-Dimensional Ghost Revealer); corrected Steps 3-7 (The Ectoplasmic Distiller, Hunting for Ectoplasm, A Portable Power Source, A Shifty Merchant, Return to Deliana / Mokvar) to |cffffffffMux Manascrambler|r in Gadgetzan (Tanaris 52.5, 27.2); corrected Step 11 (Proof of Life) to |cffffffffYsida Harmon|r inside Stratholme Undead and Step 17 (Anthion's Parting Words) to |cffffffffAnthion Harmon|r; fixed Step 1 Alliance/Horde swapped samples (Winterspring Blood vs Silithus Venom), Step 8 (Just Compensation), Step 15 (The Instigator's Enchantment), Step 16 (The Challenge), Step 20/23 relic notes, Step 25 (40 Blackrock Bracers + 1 Flask of Supreme Power), and BRD/BRS Three Kings of Flame (8961) giver to |cffffffffBodley|r inside Blackrock Mountain." },
                    { indent = 1, text = "|cffffffffClassic Dungeon Wrong-Zone / Wrong-NPC Fixes:|r Fixed |cffffffffReginald Windsor|r (The Great Masquerade, Stormwind City 73.6, 91.0), |cffffffffRexxar|r (The Testament of Rexxar & Blood of the Black Dragon Champion, Desolace 55.3, 68.5), |cffffffffLord Banehollow|r (Xorothian Stardust, Felwood 35.9, 44.4), |cffffffffOtt|r (Horde The Work of Grimand Elmore, Hillsbrad Foothills 60.4, 26.2), and |cffffffffHarbinger Balthazad|r (Camp Mojache, Undercity 63.9, 44.1)." },
                    { indent = 1, text = "|cffffffffWoW Forever 1.60.1 Reprojected Coordinates & Missing Coords/Names:|r Updated all |cffffffff28|r Classic NPCs across |cffffffffStormwind City|r (17), |cffffffffEastern Plaguelands|r (8), and |cffffffffRedridge Mountains|r (3) from old Era coordinates to live WoW Forever 1.60.1 map projections, and added missing outdoor coordinates/NPC names for |cffffffff11|r Classic givers (including Nalpak, Ebru, Hammertoe Grez, Cavindra, Franclorn Forgewright, Lothos Riftwaker, Warlord Goretooth, and Sunken Temple's 4 Stormwind class trainers)." },
                },
            },
        },
    },
    {
        version = "2.7.10",
        date = "2026-12-30",
        sections = {
            {
                title = "Greed is Good (0.1.31)",
                items = {
                    { indent = 0, text = "|cffffffffSubtle Hero Text Shadow (Hero Text Shadow & Shadow Strength):|r Added a soft, feathered dark shadow scrim and strength-scaled text drop shadow behind the top-left hero telemetry readout (-5g /hr and the net/coin/loot subline) across the Live Popout, Full Ledger Session, and Net Worth charts so bright candlesticks and lines rising behind the numbers stay readable without harsh box edges. Configurable under |cffffffffSettings -> Hero Value Overlay|r via |cffffffffHero Text Shadow|r (default |cffffffffON|r) and |cffffffffShadow Strength|r (10%-100% in 5% ticks, default |cffffffff55%|r), or via /gig shadow [on|off|10-100]." },
                },
            },
        },
    },
    {
        version = "2.7.9",
        date = "2026-12-30",
        sections = {
            {
                title = "Mouse Tooltip (0.2.16)",
                items = {
                    { indent = 0, text = "|cffffffffUse Fixed Location on Bags & Bank (bagBankFixed, default OFF):|r Added a |cffffffffUse Fixed Location on Bags & Bank|r toggle (/mtt bagbankfixed [on|off], default |cffffffffOFF|r) directly beside |cffffffffUse Fixed Location on Action Bars|r in /amx -> Mouse Tooltip. Supports Blizzard separate bags, combined bags (ContainerFrameCombinedBags), classic & modern Bank (BankFrame, BankSlotsFrame, BankPanel, ReagentBankFrame, AccountBankPanel), and popular bag/bank addons - following the cursor when |cffffffffOFF|r or anchoring cleanly to your configured Fixed X/Y location when |cffffffffON|r (while respecting scale/max-width overrides and |cffffffffUse Default Tooltip Location|r)." },
                },
            },
            {
                title = "Settings Sync (0.1.26)",
                items = {
                    { indent = 0, text = "Added bagBankFixed to synced |cffffffffMouse Tooltip|r preferences." },
                },
            },
        },
    },
    {
        version = "2.7.8",
        date = "2026-12-30",
        sections = {
            {
                title = "Mouse Tooltip (0.2.15)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Action Bar Tooltip Anchoring:|r Action bar buttons (MainActionBar, MultiBar*, PetActionBar, StanceBar, Override/Possess bars, SpellFlyout, and supported third-party action buttons) are now positioned and scaled by Mouse Tooltip instead of falling back to Blizzard's separate default screen corner (while keeping Spellbook, forbidden frames, and non-action-bar protected frames strictly native and taint-safe)." },
                    { indent = 0, text = "|cffffffffUse Fixed Location on Action Bars (actionBarFixed, default OFF):|r Added a |cffffffffUse Fixed Location on Action Bars|r toggle (/mtt actionbarfixed [on|off], default |cffffffffOFF|r) directly above Fixed X/Y in /amx -> Mouse Tooltip. When |cffffffffOFF|r, hovering spells/abilities on action bars follows your cursor (and moves to Fixed Location in combat if enabled); when |cffffffffON|r, action bar tooltips anchor directly to your configured Fixed X/Y location." },
                },
            },
            {
                title = "Settings Sync (0.1.25)",
                items = {
                    { indent = 0, text = "Added actionBarFixed to synced |cffffffffMouse Tooltip|r preferences." },
                },
            },
        },
    },
    {
        version = "2.7.7",
        date = "2026-12-30",
        sections = {
            {
                title = "Loremaster (0.1.15)",
                items = {
                    { indent = 0, text = "|cffffffffDedicated T0 Upgrade Chain (Tier 0.5) Category:|r Added a dedicated |cffffffffT0 UPGRADE CHAIN (TIER 0.5)|r section directly beneath |cffffffffWOW FOREVER DUNGEONS|r covering all |cffffffff9 classes|r alphabetically (29 chronological steps each across Stages 1-4, auto-filtered to your active character's class and faction, including WoW Forever 1.60.1 Horde Paladins, Alliance Shamans, and the Forever Ash of Asharell objective on Three Kings of Flame), with clickable [Map] locations on every step." },
                    { indent = 0, text = "|cffffffffT0 Upgrade Visibility Toggle:|r Added a default-ON |cffffffffT0 Upgrade|r toggle button directly to the right of |cffffffffAll Level Ranges|r so you can show or hide the Tier 0.5 upgrade chain independently of dungeon quests." },
                    { indent = 0, text = "|cffffffffDynamic RNG Detection & Auto-Lock on Pickup:|r RNG-assigned steps (Bodley's Components of Importance / Left Piece and More Components of Importance / Right Piece boss pairs) display an amber |cffffffff[RNG - Locks on Pickup]|r tag explaining the possible assignments until picked up, then automatically detect your assigned boss quest from your quest log or completion history and lock in a blue |cffffffff[Locked: <Boss>]|r tag with that boss's exact reagents and summon instructions (alongside the RNG gladiator note on The Challenge in BRD Arena)." },
                },
            },
        },
    },
    {
        version = "2.7.6",
        date = "2026-12-30",
        sections = {
            {
                title = "TinkerHDR (0.1.6)",
                items = {
                    { indent = 0, text = "|cffffffffBloom Intensity Slider (bloomUserMult):|r Added |cffffffffBloom Intensity|r (0 to 1 in 0.1 ticks, Low FPS Impact) directly below |cffffffffFullscreen Bloom & Glow|r under |cffffffffSurface & Post-FX|r, with an engine-safe hard [0, 1] clamp in the write layer so out-of-range values above 1 can never be sent to the client." },
                },
            },
        },
    },
    {
        version = "2.7.5",
        date = "2026-12-30",
        sections = {
            {
                title = "TinkerHDR (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffOne-Click Global Illumination Flush (Flush GI / /thdr flushgi):|r Added a |cffffffffFlush GI|r footer button and macro-friendly /thdr flushgi (/thdr flush) command that cycles the active Global Illumination tier (giQuality, or RAIDgiQuality in raids with separate Raid Graphics) Off -> current tier across a 0.15s frame gap to clear DX12 temporal GI world-space glow blowouts without modifying saved profiles, originals, or your Undo stack. Includes combat deferral and automatic reload-mid-flush recovery so GI can never be left stuck Off." },
                    { indent = 0, text = "|cffffffffOptional Auto-Flush GI on Alt-Tab Return (Auto-Flush GI / /thdr autoflush [on|off]):|r Added an opt-in |cffffffffAuto-Flush GI|r toggle (default OFF; zero idle CPU when OFF) on the top utility bar that detects sustained low-FPS background frames (calibrated to maxFPSBk, immune to single freeze spikes and loading screens) followed by foreground recovery and automatically flushes GI out of combat." },
                },
            },
        },
    },
    {
        version = "2.7.4",
        date = "2026-12-30",
        sections = {
            {
                title = "TinkerHDR (0.1.4)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Scrollbar Click-and-Drag:|r Upgraded TinkerHDR's right-deck scrollbar from a static indicator frame to an interactive vertical procedural Slider with thumb hover highlight, widened hit-rect, and synchronized mousewheel support on both the list and the scrollbar." },
                },
            },
        },
    },
    {
        version = "2.7.3",
        date = "2026-12-30",
        sections = {
            {
                title = "TinkerHDR (0.1.3)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Slider Click-and-Drag:|r Stopped RefreshUI from hiding and re-showing active rows and slider hosts during OnValueChanged, added active thumb-drag protection (_dragging / IsDraggingThumb) and fromSlider lightweight status updates, and enlarged slider vertical hit-rects so every slider drags smoothly without dropping mouse capture." },
                    { indent = 0, text = "|cffffffffFixed Two-Way Pause & Compare:|r Pause & Compare now snapshots the exact pre-pause live values of all active World, Raid, City (when active in a city), and companion CVars into TinkerHDRDB.pauseRestore - falling back to WoW's GetCVarDefault for settings locked via |cffffffffLock Current|r - and restores every single CVar symmetrically when toggled back off." },
                },
            },
        },
    },
    {
        version = "2.7.2",
        date = "2026-12-30",
        sections = {
            {
                title = "TinkerHDR (0.1.2)",
                items = {
                    { indent = 0, text = "|cffffffffFPS Impact Color Bars & Labels:|r Added color-coded left-edge FPS impact bars (|cffffffffGreen|r = Low Impact, |cffffffffAmber|r = Medium Impact, |cffffffffRed|r = High Impact), inline impact labels (Low Impact / Med Impact / High Impact), hover tooltip ratings, and a compact left-rail |cffffffffFPS IMPACT|r legend across all 60 graphics CVars so you can immediately spot the biggest performance levers for World, City Mode, and Raid profiles." },
                    { indent = 0, text = "|cffffffffCleaner Override Highlighting & Banner Polish:|r Moved the active-override Spec Theme accent pip to the right edge (with subtle accent border highlight) so it never collides with the left-edge FPS impact bar, and tightened the City profile banner subtitle so it never truncates." },
                },
            },
        },
    },
    {
        version = "2.7.1",
        date = "2026-12-30",
        sections = {
            {
                title = "TinkerHDR (0.1.1)",
                items = {
                    { indent = 0, text = "|cffffffffCity Mode (Automatic Capital-City Profile):|r Added a |cffffffffCity Mode|r toggle (/thdr city [on|off], default OFF) that automatically swaps to a separate sparse set of City graphics overrides whenever you enter a major capital city (Stormwind City, Ironforge, Darnassus, Orgrimmar, Undercity, Thunder Bluff, etc., strictly excluding instances) and restores your exact World settings on exit - including cross-character logout-in-city / login-out-of-city recovery and combat-lockdown deferral, while never touching RAID* CVars." },
                    { indent = 0, text = "|cffffffff3-Profile Editor (World / City / Raid):|r Added a |cffffffffWorld | City | Raid|r profile switcher bar (plus live zone indicator) so you can configure World, City, or independent RAID* graphics settings from anywhere; unedited City rows clearly display Inherits World, and editing any setting on the |cffffffffRaid|r tab automatically unlocks independent Raid tuning." },
                    { indent = 0, text = "|cffffffffGame Defaults & Lock Current:|r Added per-category and global |cffffffffGame Defaults|r buttons (/thdr defaults) that reset the active profile to WoW's native GetCVarDefault values (on the |cffffffffCity|r tab, applies Blizzard defaults for cities without altering World), plus a |cffffffffLock Current|r button (/thdr lock) to lock existing non-default Config.wtf values into |cffffffffKeep Values|r - all 100% undoable via the 30-step Undo stack." },
                },
            },
        },
    },
    {
        version = "2.7.0",
        date = "2026-12-30",
        sections = {
            {
                title = "New Module: TinkerHDR (0.1.0)",
                items = {
                    { indent = 0, text = "|cffffffffAdvanced HDR & 3D Graphics CVar Console (/thdr / /tinkerhdr):|r Added |cffffffffTinkerHDR|r as a bundled Tools & UI module styled in ArchmageX's SpaceX / Tesla Roadster Flight Deck aesthetic with live Spec Theme synchronization and zero Blizzard Settings panel taint." },
                    { indent = 0, text = "|cffffffff7 Curated Graphics Categories (60 Verified CVars):|r Organized into |cffffffffHDR & Display|r (HDROutput, HDRBrightness, HDRPeakBrightness, HDRFactor, useHDRBrightness, useHDRPeakBrightness, RenderScale, LowLatencyMode, Contrast, Brightness, Gamma), |cffffffffSky & Atmosphere|r (horizonStart, horizonClip, volumeFog, volumeFogLevel, sunShafts, weatherDensity, particulatesEnabled), |cffffffffHorizon & LOD|r (farclip up to 50000, terrain/WMO/entity LOD & cull controls), |cffffffffFoliage & Flora|r (groundEffectDensity, groundEffectDist, groundEffectFade), |cffffffffIllumination & Shadows|r (maxLightCount, maxLightDist, giQuality 0-4, SSAO, specular, shadowMode, discrete shadowTextureSize 512 / 1024 / 2048, shadowNumCascades, shadowSoft, shadowBlendCascades), |cffffffffFluids, FX & Physics|r (waterDetail, pbrLiquidDetail, rippleDetail, reflectionMode, refraction, particleDensity, particleMTDensity, graphicsSpellDensity, projectedTextures, physicsLevel), and |cffffffffSurface & Post-FX|r (textureFilteringMode, worldBaseMip, terrainMipLevel, OutlineEngineMode, ResampleSharpness, ffxGlow, ffxDeath, ffxNether)." },
                    { indent = 0, text = "|cffffffffPrecision Ranges & Untouched Default Preservation:|r Uses exact discrete power-of-two pills for shadowTextureSize (512, 1024, 2048 - never rounding 2048 to 2050), supports WoW Forever 1.60.1's full giQuality (0-4) and farclip (500-50000) ranges, and preserves raw Windows HDR defaults (such as 203 nits paper white) without snapping until edited (hold Shift on -/+ for 1 nit fine steps)." },
                    { indent = 0, text = "|cffffffffSafe Write Engine, Undo & A/B Pause:|r Debounces slider writes (0.35s), verifies post-write readback (0.15s) to report client clamping, enforces relational haze/clutter bounds independently on normal and RAID twin CVars, hard-blocks unsafe CVars (shadowrt, vrs*, bloomUserMult, RenderFormat), queues combat edits until combat ends, provides a 30-step Undo stack (including after category/full resets), supports one-click |cffffffffPause & Compare|r A/B toggling, and includes automatic conflict detection if another graphics addon is loaded." },
                },
            },
        },
    },
    {
        version = "2.6.26",
        date = "2026-12-30",
        sections = {
            {
                title = "Macro Icon Search (0.1.6)",
                items = {
                    { indent = 0, text = "|cffffffffTransmogrify & Universal Icon Picker Support:|r Expanded Macro Icon Search to automatically attach to |cffffffffTransmogrify|r outfit & custom-set icon pickers (Blizzard_Transmog), |cffffffffEquipment Manager|r (GearManagerPopupFrame / PaperDollFrame), |cffffffffMacros|r (MacroPopupFrame), and any other Blizzard IconSelectorPopupFrameTemplate icon picker (such as Guild Bank or Bank tab pickers) via dynamic IconSelectorPopupFrameTemplateMixin hooking and container discovery." },
                    { indent = 0, text = "|cffffffffHardened Attachment & Provider Restore:|r Added dropdown-optional search box anchoring (falls back cleanly above the icon grid if a picker hides or omits IconTypeDropdown), iconDataProvider fallback lookups, automatic unfiltered provider restoration on OnHide, and /mis status diagnostics." },
                },
            },
        },
    },
    {
        version = "2.6.25",
        date = "2026-12-30",
        sections = {
            {
                title = "Level Tracker (1.0.61)",
                items = {
                    { indent = 0, text = "|cffffffffFixed XP Graph Compaction Flatlines During Long Dungeon Clears:|r Replaced the shifting-bucket compactor in CompactProgress with step-chart L1 area pruning so repeated compactions on long levels never bulldoze trailing samples into a long flat line followed by a sudden vertical XP jump." },
                    { indent = 0, text = "|cffffffffLive Current Level Step Restoration:|r Enabled cached XP-step restoration from the lossless levelXPAwards log on the live |cffffffffCurrent Level|r chart and ETA forecast (in addition to |cffffffffLevel History|r), automatically backfilling any previously compacted gaps on /reload without modifying saved data." },
                },
            },
        },
    },
    {
        version = "2.6.24",
        date = "2026-12-28",
        sections = {
            {
                title = "Paladin HUD (0.1.23)",
                items = {
                    { indent = 0, text = "|cffffffffAligned Settings Selector Rows:|r Stretched the |cffffffffView Mode|r and |cffffffffPod Border|r button rows in /phud Settings so all three selector rows (|cffffffffView Mode|r, |cffffffffPod Border|r, and |cffffffffIcon Border|r) share exact left/right alignment and uniform 4px button gaps." },
                },
            },
        },
    },
    {
        version = "2.6.23",
        date = "2026-12-28",
        sections = {
            {
                title = "Paladin HUD (0.1.22)",
                items = {
                    { indent = 0, text = "|cffffffffGunmetal Center Icon Border Option:|r Added a |cffffffffGunmetal|r (5% dark gunmetal gray) choice to Paladin HUD's |cffffffffIcon Border|r selector (|cffffffffTheme|r / |cffffffffWhite|r / |cffffffffGunmetal|r / |cffffffffHidden|r) in /phud and /phud iconborder gunmetal, subtly framing center bar icons and Ready Glow rims without pulling focus from the spell art." },
                },
            },
        },
    },
    {
        version = "2.6.22",
        date = "2026-12-28",
        sections = {
            {
                title = "Paladin HUD (0.1.21)",
                items = {
                    { indent = 0, text = "|cffffffffCenter Icon Border Setting (Theme / White / Hidden):|r Added an |cffffffffIcon Border|r selector directly below |cffffffffPod Border|r in /phud Settings (and /phud iconborder <theme|white|hidden>) so you can style the center spell bar icons with a crisp 1px |cffffffffTheme|r border (default, live-synced to Spec Theme / ArchmageX Crimson), a clean 1px |cffffffffWhite|r border (also tinting Ready Glow white when enabled), or |cffffffffHidden|r (completely borderless flush spell art with Ready Glow border rims hidden)." },
                },
            },
            {
                title = "Settings Sync (0.1.24)",
                items = {
                    { indent = 0, text = "|cffffffffPaladin HUD Icon Border Sync:|r Newly saved profiles now include Paladin HUD's iconBorderStyle preference." },
                },
            },
        },
    },
    {
        version = "2.6.21",
        date = "2026-12-28",
        sections = {
            {
                title = "Paladin HUD (0.1.20)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Hammer of Wrath & Conditional Spell Usability Grey-Out:|r Mode 3's |cffffffffFocused Spell|r Hero Pod and main Cooldown Bar slots now accurately grey out whenever a spell is not currently usable - including |cffffffffHammer of Wrath|r when there is no valid attackable target, the target is dead, or the target is above its 20% health threshold - both out of combat and in combat under WoW Forever 1.60.1 secret target health & player mana (UnitHealthPercent / UnitPowerPercent step curves)." },
                    { indent = 0, text = "|cffffffffUnusable / OOM Hero Pod Border Dimming:|r While the Focused Spell is unusable or out of mana, its active Gold/Grey/Theme octagonal border dims to muted slate-grey and lights up automatically as soon as the spell becomes both funded and castable; main bar |cffffffffReady Glow|r is similarly suppressed while unusable or OOM." },
                },
            },
        },
    },
    {
        version = "2.6.20",
        date = "2026-12-28",
        sections = {
            {
                title = "Greed is Good (0.1.30)",
                items = {
                    { indent = 0, text = "|cffffffffLooted Items Rarity Colors:|r Item names in the Full Ledger's |cffffffffLooted Items|r list (both |cffffffffThis Session|r and |cffffffffAll-Time History|r tabs) now display in their WoW rarity color (Poor grey, Common white, Uncommon green, Rare blue, Epic purple, Legendary orange, Artifact gold, Heirloom cyan), resolving rarity for both newly looted and previously recorded items while softly dimming |cffffffffKeep|r and |cffffffffSold/Gone|r rows so rarity stays recognizable at a glance." },
                },
            },
        },
    },
    {
        version = "2.6.19",
        date = "2026-12-28",
        sections = {
            {
                title = "Paladin HUD (0.1.19)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Combat Forbidden-Object Errors When Adjusting Settings:|r Changing Paladin HUD settings (such as View Mode, Icon Spacing, Button Padding, Pod Border Color, or Text Sizes) or receiving theme/Seal updates during combat no longer throws calling 'ClearAllPoints' on bad self (Attempt to access forbidden object) on Blizzard's native AuraContainer Seal slot button. Protected/forbidden Seal slot and HUD frame updates are now cleanly guarded and automatically synchronized as soon as combat ends (PLAYER_REGEN_ENABLED)." },
                },
            },
            {
                title = "Error Collector (0.1.11)",
                items = {
                    { indent = 0, text = "|cffffffffCall Stack Capture for Blocked & Forbidden Actions:|r ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN entries now capture the first-occurrence Lua call stack when available so blocked protected actions identify the exact calling file and line in exported reports." },
                },
            },
            {
                title = "Toybox (0.1.11)",
                items = {
                    { indent = 0, text = "|cffffffffCombat-Safe Addon Prefix Registration:|r Cached AMXTOY prefix registration once confirmed and deferred any late RegisterAddonMessagePrefix retries out of combat (PLAYER_REGEN_ENABLED) so combat jumps never invoke prefix registration during combat lockdown." },
                },
            },
            {
                title = "Bag Auto Sort (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffDefer Sorting While Looting:|r Opening bags while a loot window is active now defers C_Container.SortBags() until LOOT_CLOSED (resuming automatically if bags are still open), avoiding slot churn while looting and preventing third-party loot-tracking addons from faulting on empty bag slots." },
                },
            },
        },
    },
    {
        version = "2.6.18",
        date = "2026-12-27",
        sections = {
            {
                title = "Toybox (0.1.10)",
                items = {
                    { indent = 0, text = "|cffffffffNostalgic Jump 1 - 25% Volume:|r Added a quieter |cffffffff25% Volume|r (-13.5 dB) option to the |cffffffffNostalgic Jumps|r sound dropdown (80 pre-baked 44.1 kHz Ogg Vorbis files covering self + all 15 spatialized ally slots across all 5 pitch-variance steps)." },
                },
            },
        },
    },
    {
        version = "2.6.17",
        date = "2026-12-27",
        sections = {
            {
                title = "Toybox (0.1.9)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Multiplayer Nostalgic Jumps Comms & Range Fallbacks:|r Fixed multiple WoW Forever (1.60.1) issues that could prevent friends from hearing each other's jumps:" },
                    { indent = 1, text = "Added ungrouped |cffffffffGUILD|r and silent friendly-target |cffffffffWHISPER|r broadcasting (since Blizzard blocks \"SAY\" addon messages on 1.60.1), plus friendly nameplate unit resolution (C_NamePlate)." },
                    { indent = 1, text = "Added a C_Map zone-coordinate spatialization fallback and secret-safe UnitInRange + UnitIsVisible fallback so party/raid members in dungeons, cities, or combat are never silently dropped when UnitPosition or UnitInRange returns restricted/secret values." },
                    { indent = 1, text = "Hardened RegisterAddonMessagePrefix (retries cleanly if an early call returns false) and guarded secret CHAT_MSG_ADDON prefixes and SendAddonMessage return values." },
                    { indent = 1, text = "Added TX/RX multiplayer telemetry to /tb debug and a /tb ping command to test group/guild/target jump comms on demand." },
                },
            },
        },
    },
    {
        version = "2.6.16",
        date = "2026-12-27",
        sections = {
            {
                title = "Greed is Good (0.1.29)",
                items = {
                    { indent = 0, text = "|cffffffffPrompt Reset on Login (Yes - Reset / No - Keep):|r Replaced silent automatic session resets on fresh login with a compact |cffffffffWelcome Back|r Yes - Reset / No - Keep prompt matching the instance-entry prompt (preserving your previous session unless you click |cffffffffYes - Reset|r, skipping already-fresh 0g sessions, never prompting on /reload or zone transitions, and never double-prompting when logging in inside an instance). Controlled by |cffffffffSettings -> Prompt Reset on Login|r (default ON)." },
                },
            },
        },
    },
    {
        version = "2.6.15",
        date = "2026-12-27",
        sections = {
            {
                title = "Greed is Good (0.1.28)",
                items = {
                    { indent = 0, text = "|cffffffffReal-Time Animated Playback (Zero Future Ahead of Play Line):|r During both |cffffffffSession|r and |cffffffffNet Worth|r playback, candlesticks (bodies, wicks, volume bars, EMA trend line), smooth |cffffffffLine Mode|r curves + gradient area fills, and the right-axis live pointer now animate live left-to-right at the play line - nothing is drawn ahead of the play line (future candles, future line segments, future Net Worth level-up markers, and Session forecast cones stay completely hidden until reached)." },
                    { indent = 0, text = "|cffffffffSkip Dead Space Toggle (Skip Dead):|r Added a |cffffffffSkip Dead|r button directly on both Playback Bars (and |cffffffffSettings -> Ledger Playback -> Skip Dead Space During Playback|r, default OFF) to jump smoothly past idle/flat stretches between events so playback delivers event ticks with no dead delay while still pacing cleanly with your chosen speed (1x..1200x)." },
                },
            },
        },
    },
    {
        version = "2.6.14",
        date = "2026-12-27",
        sections = {
            {
                title = "Toybox (0.1.8)",
                items = {
                    { indent = 0, text = "|cffffffffPlay Others' Jumps Uses Your Selected Sound:|r When another broadcasting ArchmageX player jumps nearby, |cffffffffNostalgic Jumps|r now always plays |cffffffffyour own currently selected jump sound (and volume level)|r spatialized at their location and direction rather than the sender's chosen sound." },
                },
            },
        },
    },
    {
        version = "2.6.13",
        date = "2026-12-27",
        sections = {
            {
                title = "Greed is Good (0.1.27)",
                items = {
                    { indent = 0, text = "|cffffffffFull Ledger & Net Worth Playback:|r Added a clean, simple playback bar directly below both the |cffffffffSession|r and |cffffffffNet Worth|r charts in the Full Ledger window (/gig full / /gig nw) with |cffffffffPlay/Pause|r, |cffffffffLive|r, clickable/draggable scrubber, timestamp readout, and the exact same speed presets as Level Tracker's Journey View (1x / 2x / 5x / 10x / 30x / 60x / 120x / 300x / 600x / 1200x, default 120x, no looping or trim handles)." },
                    { indent = 0, text = "|cffffffffFloating Backward-Drifting Gold Event Popups:|r Toggleable |cffffffffEvent Popups|r (default ON, via the |cffffffffPopups|r bar pill or |cffffffffSettings -> Ledger Playback|r) pop up from the bottom of the graph above the playback cursor and float slightly backward as they rise inside the chart window, showing each sale, repair, vendor purchase, AH payout, coin change, or loot icon with its gold-colored decimal value below (<1s displays as <0.01g, 1g 50s displays as 1.5g)." },
                    { indent = 0, text = "|cffffffffBuilt-in Playback Sound Effects:|r Toggleable |cffffffffPlayback Sound Effects|r (default ON, via the |cffffffffSFX|r bar pill or |cffffffffSettings -> Ledger Playback|r) play WoW's built-in repair, coin/sale, vendor, and loot sounds (cleanly burst-throttled and muted while scrubbing) as events pass the playback cursor." },
                },
            },
        },
    },
    {
        version = "2.6.12",
        date = "2026-12-27",
        sections = {
            {
                title = "Paladin HUD (0.1.18)",
                items = {
                    { indent = 0, text = "|cffffffffLast-Used Seal Inactive Icon (Default: Seal of Righteousness):|r When no Seal is active, the desaturated grey Seal bay now displays the icon of your last-used Seal (automatically captured from Seal casts - even in combat - and active Seal auras, and persisted across reloads), defaulting to |cffffffffSeal of Righteousness|r if none has been used or detected yet." },
                    { indent = 0, text = "|cffffffffAlways-Show Icon Spacing (0-20px, Default 4px):|r Added an indented |cffffffffIcon Spacing|r stepper under |cffffffffAlways Show Selected Spells (A-Z)|r in /phud Settings (and /phud spacing <0-20>) to control the exact gap between spell buttons while Always Show is enabled (reverting to the standard 4px gap when Always Show is off)." },
                },
            },
            {
                title = "Settings Sync (0.1.23)",
                items = {
                    { indent = 0, text = "|cffffffffPaladin HUD Icon Spacing Sync:|r Newly saved profiles now include the Paladin HUD Always-Show iconSpacing preference." },
                },
            },
        },
    },
    {
        version = "2.6.11",
        date = "2026-12-26",
        sections = {
            {
                title = "Paladin HUD (0.1.17)",
                items = {
                    { indent = 0, text = "|cffffffffRemoved Inner Square Glow Box on Mode 3 Focused Spell Pod:|r Removed the rectangular Ready-to-Cast Glow overlay (focusSlot.readyGlow) from the octagonal Focused Spell Hero Pod so no inner square frame appears on top of the spell icon while |cffffffffSubtle Ready-to-Cast Glow|r is enabled (keeping Ready Glow intact on the square main cooldown bar slots)." },
                },
            },
        },
    },
    {
        version = "2.6.10",
        date = "2026-12-26",
        sections = {
            {
                title = "Paladin HUD (0.1.16)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Octagonal Pod Corner Bleed:|r Eliminated the tiny dark square tips poking outside the 4 chamfered corners of the Seal and Focused Spell pods by replacing Blizzard's square-shaped talents-node-square-mask dependency with pure geometric containment (75x75 Hero / 42x42 Mode 1) where every icon, backing, cooldown swipe, and glow terminates strictly inside the opaque 2px colored + 1px outer black octagonal rim." },
                },
            },
        },
    },
    {
        version = "2.6.9",
        date = "2026-12-26",
        sections = {
            {
                title = "Paladin HUD (0.1.15)",
                items = {
                    { indent = 0, text = "|cffffffffCrisp 2px Octagonal Pod Outlines:|r Replaced the stretched bitmap talent border on the Seal and Focused Spell pods with a razor-sharp 2px procedural mitered octagonal outline (with 1px outer black framing) that matches the main spells bar's 2px top stripe in both thickness and exact |cffffffffTheme|r color across Modes 1, 2, and 3, while expanding the visible icon interior and removing the thick inner black gutter." },
                },
            },
        },
    },
    {
        version = "2.6.8",
        date = "2026-12-26",
        sections = {
            {
                title = "Paladin HUD (0.1.14)",
                items = {
                    { indent = 0, text = "|cffffffffView Modes 2 & 3 (Large Seal Pod & Twin Hero Pods):|r Added selectable |cffffffffView Mode|r (Mode 1 Compact default, Mode 2 Large 68x68 Seal Hero Pod flanking a sleek middle spells bar, Mode 3 Twin 68x68 Hero Pods with Active Seal on one side and a dedicated |cffffffffFocused Spell|r pod on the opposite side) supporting both Horizontal and Vertical orientations (/phud mode <1|2|3>)." },
                    { indent = 0, text = "|cffffffffFocused Spell Slot (Mode 3):|r Added a compact |cffffffffFocus|r button on every spell row in /phud (and /phud focus <spell|clear>) to assign one spell to the Mode 3 Focused Spell Hero Pod - automatically excluding it from the main cooldown block while giving it full cooldown swipe, hero-scaled timer/hotkey/Power Cast Count, OOM grey-out, and Ready Glow parity." },
                    { indent = 0, text = "|cffffffffForce Horizontally Centered + ±5px Offset:|r Added |cffffffffForce Horizontally Centered|r (default OFF, /phud center [on|off]) to keep Paladin HUD centered horizontally on screen while still allowing free vertical dragging when unlocked, paired with a |cffffffffCenter X Offset|r control (-600px to +600px in 5px ticks, /phud offset <px>)." },
                    { indent = 0, text = "|cffffffffSelectable Pod Border Color (Gold / Grey / Theme):|r Added |cffffffffPod Border|r color choices (|cffffffffGold|r default, |cffffffffGrey|r, or |cffffffffTheme|r synced live with Spec Theme / ArchmageX Crimson, /phud border <gold|grey|theme>) for active Seal and Focused Spell pods." },
                },
            },
            {
                title = "Settings Sync (0.1.22)",
                items = {
                    { indent = 0, text = "|cffffffffExpanded Paladin HUD Profile Coverage:|r Newly saved profiles now include Paladin HUD View Mode, Focused Spell, Force Horizontally Centered, Center X Offset, Pod Border Color, Button Padding, and text size settings." },
                },
            },
        },
    },
    {
        version = "2.6.7",
        date = "2026-12-26",
        sections = {
            {
                title = "Toybox (0.1.7)",
                items = {
                    { indent = 0, text = "|cffffffffSeparate \"Broadcast My Jumps\" & \"Play Others' Jumps\" Controls:|r Split multiplayer jump audio into two independent toggles in |cffffffffToybox -> Nostalgic Jumps|r - |cffffffffBroadcast My Jumps|r (default |cffffffffON|r, /tb broadcast [on|off]) shares your jumps whenever Nostalgic Jumps is active, while |cffffffffPlay Others' Jumps|r (default |cffffffffOFF|r, /tb others [on|off]) independently controls hearing spatialized jump audio from nearby broadcasting ArchmageX players." },
                },
            },
        },
    },
    {
        version = "2.6.6",
        date = "2026-12-26",
        sections = {
            {
                title = "Toybox (0.1.6)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Spam-Jump Mid-Air Double Sound:|r Replaced the OnUpdate airborne watcher and 0.72s race bypass with a pure IsFalling() mid-air guard + 0.08s pre-takeoff debounce (live telemetry confirmed WoW Forever 1.60.1 reports IsFalling() == false on grounded jumps and true on every mid-air Spacebar press), eliminating mid-air double sounds completely at 0% CPU while keeping PlaySoundFile fallback and /tb debug [on|off]." },
                },
            },
        },
    },
    {
        version = "2.6.5",
        date = "2026-12-26",
        sections = {
            {
                title = "Toybox (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Occasional Silent Jumps (Landing-Frame Bunny-Hop Race & Fallback):|r Fixed a same-frame landing + jump race where touching down and pressing Spacebar on the exact same frame before OnUpdate cleared airborne could drop ~1 in 10-15 consecutive jumps (seenAir guard + 0.72s landing-frame recovery), verified PlaySoundFile's willPlay return with automatic 0% center-file fallback if a pitch variant ever fails to play, and added /tb debug [on|off] jump telemetry." },
                },
            },
        },
    },
    {
        version = "2.6.4",
        date = "2026-12-26",
        sections = {
            {
                title = "Toybox (0.1.4)",
                items = {
                    { indent = 0, text = "|cffffffff5-Step Pitch Variance (±2%, Self + Ally, Default ON):|r Added UE5-style subtle pitch modulation (-2%, -1%, 0%, +1%, +2%) across self jumps and all 15 spatialized ally slots for every Nostalgic Jump 1 volume bank (100%, 75%, 50%), driven by no-immediate-repeat RNG so consecutive hops never sound identical. Enabled by default with a console-only toggle (/tb pitch [on|off], no extra UI clutter)." },
                },
            },
        },
    },
    {
        version = "2.6.3",
        date = "2026-12-26",
        sections = {
            {
                title = "Toybox (0.1.3)",
                items = {
                    { indent = 0, text = "|cffffffffSeparate Mounted Jump Sound Setting (Default OFF, \"Coming Soon!\"):|r Added an independent |cffffffffMounted Jump Sound|r card in |cffffffffToybox -> Nostalgic Jumps|r with its own ON/OFF toggle (default |cffffffffOFF|r, /tb mounted [on|off]) and dropdown currently populated with |cffffffff\"Coming Soon!\"|r (silent placeholder that plays and broadcasts no audio). Jumping while mounted is now cleanly separated from on-foot jumps via IsMounted()." },
                },
            },
        },
    },
    {
        version = "2.6.2",
        date = "2026-12-26",
        sections = {
            {
                title = "Toybox (0.1.2)",
                items = {
                    { indent = 0, text = "|cffffffffNostalgic Jump 1 Volume Variants (100% / 75% / 50%):|r Renamed |cffffffffNostalgic Jump 1|r to |cffffffffNostalgic Jump 1 - 100% Volume|r and added pre-baked |cffffffffNostalgic Jump 1 - 75% Volume|r (-3.5 dB) and |cffffffffNostalgic Jump 1 - 50% Volume|r (-7.5 dB) entries to the |cffffffffJump Sound|r dropdown (each with its own full mono + 15-variant spatialized stereo ally sound bank)." },
                },
            },
        },
    },
    {
        version = "2.6.1",
        date = "2026-12-26",
        sections = {
            {
                title = "Toybox (0.1.1)",
                items = {
                    { indent = 0, text = "|cffffffffInstant Jump Audio (0 ms Trigger) & Rapid Overlapping Hops:|r Removed the 0.05s deferred verification timer so |cffffffffNostalgic Jumps|r fires synchronously on frame 0 when you press Spacebar, switched the airborne landing watcher to exact-frame landing detection (still 0% CPU while grounded), shrunk the same-frame debounce from 0.25s to 0.05s so rapid uphill hops and bunny-hops trigger and overlap cleanly, and added a HasFullControl() guard to ignore stunned/feared Spacebar presses." },
                },
            },
        },
    },
    {
        version = "2.6.0",
        date = "2026-12-26",
        sections = {
            {
                title = "New Module: Toybox (0.1.0)",
                items = {
                    { indent = 0, text = "|cffffffffTesla-Inspired Novelty Deck (/toybox, /tb):|r Added |cffffffffToybox|r as a default module in |cffffffffTools & UI|r (32 total modules) with a custom unified-frame icon. Clicking |cffffffffToybox|r in /amx opens its dedicated SpaceX / Roadster Toybox window ready to house playful sub-modules." },
                    { indent = 0, text = "|cffffffffNostalgic Jumps (Sub-Module, Default OFF):|r Plays a crisp retro jump sound effect (Nostalgic Jump 1, encoded as 44.1 kHz Ogg Vorbis) whenever your character leaps, using a zero-taint JumpOrAscendStart post-hook with smart filtering that ignores mid-air Spacebar mashing, swimming, flying, taxis, standing up from sitting, and walking off ledges. Includes a |cffffffffJump Sound|r dropdown with a live |cffffffffTest|r button and |cffffffffSFX / Master / Dialog|r channel selection." },
                    { indent = 0, text = "|cffffffffPlay Other Players' Jumps (Default OFF, Mutual Opt-In):|r Optional sub-setting that plays pre-baked spatialized stereo jump variants (left/right stereo panning + distance attenuation outdoors, range-tiered soft audio indoors) from nearby ArchmageX players who also have |cffffffffNostalgic Jumps|r and |cffffffffPlay Other Players' Jumps|r enabled." },
                },
            },
        },
    },
    {
        version = "2.5.8",
        date = "2026-12-25",
        sections = {
            {
                title = "Gatekeeper (0.1.10)",
                items = {
                    { indent = 0, text = "|cffffffffFull Loremaster QoL Parity:|r Brought every recent Loremaster quality-of-life upgrade to Gatekeeper:" },
                    { indent = 1, text = "|cffffffffClickable [Map] Waypoints & Layering:|r Left-click any step giver line to open the World Map cleanly on top of Gatekeeper (MEDIUM strata) and set a TomTom waypoint + native map pin (inside-dungeon steps fall back to their entrance); Right-click or Shift-click to open the copyable /way Waypoint Popup on top (DIALOG strata)." },
                    { indent = 1, text = "|cffffffffHover-Only Dark-Yellow SHARE Button:|r Hovering over any acquired attunement quest step reveals a dark-yellow SHARE button below the status pill to share with your party via native WoW Quest Share (hidden when unhovered or on unacquired/completed/item steps; greyed out with tooltip reason when solo, non-shareable, or in combat)." },
                    { indent = 1, text = "|cffffffff5-State Step Progress, SKIPPED Breadcrumbs & Green Done Indicators:|r Differentiates ON QUEST (0 progress), IN PROGRESS (partial objectives), emerald-green DONE (Ready to Turn In), COMPLETED, and muted SKIPPED (for bypassed optional breadcrumbs), with live objective lines, cozy >= 56px step rows, live NEEDED/ATTUNED filter counts, and consistent dash (-) separators across all cards, telemetry bars, and /gk status." },
                    { indent = 0, text = "|cffffffffConditional Minimum Pickup Level:|r Displays a red [Req Lv X] badge and - Req Lv X hint on attunement steps and card subtitles whenever your character is below the required level to pick up that step, and hides it completely once you reach or exceed that level." },
                },
            },
            {
                title = "Loremaster (0.1.14)",
                items = {
                    { indent = 0, text = "|cffffffffConditional Minimum Pickup Level:|r Updated quest rows and prerequisite rows to show red [Req Lv X] / - Req Lv X (including alongside - Needs prerequisite:) only when your character is below the minimum pickup level, and hide level-requirement tags completely once you are at or above that level." },
                    { indent = 0, text = "|cffffffffConsistent Dash (-) Separators:|r Normalized remaining middot (·) separators across header tags, dungeon metadata, giver status hints, active objective lines, footer text, and waypoint popups to dashes (-)." },
                },
            },
        },
    },
    {
        version = "2.5.7",
        date = "2026-12-25",
        sections = {
            {
                title = "Roll Manager (0.1.14)",
                items = {
                    { indent = 0, text = "|cffffffffLockboxes, Craftsman's Writs & Crafting Crates Categories (All Default OFF):|r Added three separate |cffffffffAutopass|r and |cffffffffAutoGreed|r category toggles - |cffffffffLockboxes|r (Iron/Steel/Mithril/Thorium/Eternium Lockboxes, Locked Chests, Junkboxes, Strongboxes, and tooltip-locked boxes), |cffffffffCraftsman's Writs|r (WoW Forever Sealed Apprentice's/Journeyman's/Expert's/Artisan's/Master's Writs and Classic Craftsman's Writs), and |cffffffffCrafting Crates|r (WoW Forever Waylaid Crates, Waylaid Supplies, and crafting supply crates). Each category is excluded from generic |cffffffffJunk|r and |cffffffffCrafting Items|r rules so they never interfere with one another, and AutoGreed continues to override Autopass on conflicts." },
                },
            },
        },
    },
    {
        version = "2.5.6",
        date = "2026-12-25",
        sections = {
            {
                title = "Greed is Good (0.1.26)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Net Worth Level-Up Marker Alignment:|r Fixed an off-by-one bug where Net Worth vertical level lines (LvXX) in Candlestick Mode snapped forward onto the next candle whenever a level-up happened in the second half of a candle bucket (for example, hitting a level at :42 of an hour snapped to the next hour's candle instead of the candle containing :42). Level lines now match the exact containing candle bucket [t, t + tf), with midpoint fallback for unrecorded gaps and clean omission of scrolled-off markers." },
                },
            },
        },
    },
    {
        version = "2.5.5",
        date = "2026-12-24",
        sections = {
            {
                title = "Mouse Tooltip (0.2.14)",
                items = {
                    { indent = 0, text = "|cffffffffUse Default Tooltip Location:|r Added a |cffffffffUse Default Tooltip Location|r toggle (default off, also via /mtt defaultlocation [on|off]) next to |cffffffffEnable Mouse Tooltip|r that disables both cursor-following and the custom fixed combat/hover-leave location override - keeping Blizzard's native tooltip placement intact while still letting you use |cffffffffOverride Tooltip Scale|r, |cffffffffLimit Max Tooltip Width|r, custom linger/fade timing, and map auto-hide." },
                },
            },
            {
                title = "Settings Sync (0.1.21)",
                items = {
                    { indent = 0, text = "Added Mouse Tooltip's defaultLocation preference to synced suite profiles." },
                },
            },
        },
    },
    {
        version = "2.5.4",
        date = "2026-12-24",
        sections = {
            {
                title = "Mouse Tooltip (0.2.13)",
                items = {
                    { indent = 0, text = "|cffffffffLimit Max Tooltip Width (Mutually Exclusive with Fixed Scale Override):|r Added a |cffffffffLimit Max Tooltip Width|r toggle (default off) and |cffffffffMax Tooltip Width|r slider/stepper (160px to 600px in 10px ticks, default 280px matching a standard hover) in Mouse Tooltip settings and via /mtt maxwidthoverride [on|off] and /mtt maxwidth <160-600>. Strictly either-or with |cffffffffOverride Tooltip Scale|r (enabling one automatically disables the other). Dynamically scales oversized GameTooltip and comparison tooltips (ShoppingTooltip1/2) behind the scenes so they stay at your configured width cap, while keeping smaller hovers at crisp native scale and restoring native scale cleanly on hide or disable." },
                },
            },
            {
                title = "Settings Sync (0.1.20)",
                items = {
                    { indent = 0, text = "Added Mouse Tooltip's maxWidthOverride and maxWidth preferences to synced suite profiles." },
                },
            },
        },
    },
    {
        version = "2.5.3",
        date = "2026-12-24",
        sections = {
            {
                title = "Mouse Tooltip (0.2.12)",
                items = {
                    { indent = 0, text = "|cffffffffTooltip Scale Override (2.5% Ticks):|r Added an optional |cffffffffOverride Tooltip Scale|r toggle (default off) and a |cffffffffTooltip Scale|r slider/stepper (50% to 200% in exact 2.5% ticks, default 100%) in Mouse Tooltip settings and via /mtt scaleoverride [on|off] and /mtt scale <50-200>. Scales GameTooltip and comparison tooltips (ShoppingTooltip1/2) while keeping screen-edge clamping and fixed combat positioning accurate, defers protected combat edits cleanly, and restores your original native tooltip scale whenever the override or Mouse Tooltip is turned off." },
                },
            },
            {
                title = "Settings Sync (0.1.19)",
                items = {
                    { indent = 0, text = "Added Mouse Tooltip's scaleOverride and scale preferences to synced suite profiles." },
                },
            },
        },
    },
    {
        version = "2.5.2",
        date = "2026-12-24",
        sections = {
            {
                title = "InstantQuestFlow (0.1.14)",
                items = {
                    { indent = 0, text = "|cffffffffDedicated Flight Deck Debug Log Window (Zero Chat Spam):|r Moved debug logging out of chat into its own Error-Collector-style |cffffffffInstantQuestFlow Debug|r window (QuestFlowDebugWindow) with a scrollable, copyable log buffer (400-entry ring buffer), |cffffffffLogging: On/Off|r toggle, |cffffffffClear Log|r, |cffffffffRefresh|r, and |cffffffffSelect Text|r (Ctrl+C) controls. Open anytime via /qf debug or the |cffffffffOpen Debug Log|r button in InstantQuestFlow settings; use /qf debug on|off|clear from chat." },
                },
            },
            {
                title = "Greed is Good (0.1.25)",
                items = {
                    { indent = 0, text = "|cffffffffConfigurable Cycle Timeframes:|r Added a |cffffffffCycle Timeframes|r pill row (1m, 5m, 15m, 30m, 1h) in |cffffffffSettings -> Session & Colors|r so you can disable any timescales you never want to cycle through (for example, turning off 1h skips it cleanly when clicking the Popout timeframe button). At least one timescale is always kept enabled, and disabling the currently active timescale automatically switches to the next enabled interval." },
                },
            },
        },
    },
    {
        version = "2.5.1",
        date = "2026-12-24",
        sections = {
            {
                title = "ArchmageX Suite Icons (2.5.1)",
                items = {
                    { indent = 0, text = "|cffffffffRefined Gatekeeper, Level Tracker, and Macro Icon Search Icons:|r Updated three module icons inside the unified PowerCastCount beveled frame for cleaner 38x38 Hub readability - |cffffffffGatekeeper|r (stout, chunky gilded ruby-crest master key), |cffffffffLevel Tracker|r (cobalt ocean map, gold/silver compass with crimson North pointer, and glowing Journey View world-green #57E891 aerospace swoosh & star), and |cffffffffMacro Icon Search|r (clean horizontal Warcraft action-bar strip with a bold golden magnifying glass enlarging the crossed-swords macro icon)." },
                },
            },
        },
    },
    {
        version = "2.5.0",
        date = "2026-12-24",
        sections = {
            {
                title = "ArchmageX Suite Icons (2.5.0)",
                items = {
                    { indent = 0, text = "|cffffffffComplete Semantic Icon Redesign (All 31 Modules):|r Redesigned all 31 bundled module icons with rich, natural semantic colors tailored to each module's purpose (keeping the signature main |cffffffffArchmageX|r emblem unchanged), unified inside a single clean beveled gunmetal-steel outer frame with strict inside-border containment for crisp legibility at 38x38 Hub scale." },
                },
            },
            {
                title = "ArchmageX Hub (2.5.0)",
                items = {
                    { indent = 0, text = "|cffffffff10% Larger Default Hub (1168x657) & Dual-Mode Corner Resizing:|r Increased the default 16:9 Hub window by 10% and added a bottom-right corner resize grip matching Greed is Good's scaling behavior - |cffffffffDrag|r for uniform 16:9 resizing in 5% ticks (70%-200%) or |cffffffffShift + Drag|r for independent non-uniform Width and Height stretching at crisp native 1.0 scale. The Core bay, category rail, and footer stay cleanly anchored while the optional module deck dynamically reflows across 1-4 columns with a live % readout badge. Custom Hub dimensions persist across reloads, sync via Settings Sync, and reset via /amx resetsize or /amx position." },
                },
            },
            {
                title = "Combo Point Plates (0.2.0)",
                items = {
                    { indent = 0, text = "|cffffffffRenamed from Rogue Plate Points & Full Feral Druid Support:|r Renamed |cffffffffRogue Plate Points|r to |cffffffffCombo Point Plates|r with full |cffffffffFeral Druid|r support while preserving RoguePlatePointsDB losslessly so all existing Rogue settings (shape, color, sizing, offsets, Energy Bar, and Settings Sync profiles) carry over automatically and work immediately on Druids." },
                    { indent = 0, text = "|cffffffffCat Form Auto-Gating & Druid Finisher Thresholds:|r Automatically shows combo points and the optional Energy Bar when shifted into |cffffffffCat Form|r and hides them in Caster, Bear, or Travel forms (while /cpp test previews even out of Cat Form). Added |cffffffffFerocious Bite|r (direct hit) and |cffffffffRip|r (full bleed) finisher thresholds with Classic/Forever spellbook rank lookup and independent per-class 2-finisher caps, plus the new /cpp slash command (/rpp remains a working alias)." },
                },
            },
        },
    },
    {
        version = "2.4.64",
        date = "2026-12-24",
        sections = {
            {
                title = "ArchmageX Hub (2.4.64)",
                items = {
                    { indent = 0, text = "|cffffffffError Collector & Settings Sync Header Utility Buttons:|r Moved |cffffffffError Collector|r and |cffffffffSettings Sync|r out of the pinned Core card bay into two matching 24x24 square procedural icon buttons directly to the left of the |cffffffffPatch Notes|r button in the top-right header (with live Spec Theme accents, hover tooltips, and one-click access while preserving /amx errors, /amx sync, and total module counts)." },
                    { indent = 0, text = "|cffffffffSingle-Row 4-Card Alphabetical Core Bay:|r Restored the pinned |cffffffffCore|r bay to a single horizontal row of 4 cards sorted alphabetically left-to-right (|cffffffffGatekeeper|r, |cffffffffLevel Tracker|r, |cffffffffLoremaster|r, |cffffffffPersonal Stats|r), freeing extra vertical space for the category rail and optional module deck below." },
                },
            },
        },
    },
    {
        version = "2.4.63",
        date = "2026-12-24",
        sections = {
            {
                title = "InstantQuestFlow (0.1.13)",
                items = {
                    { indent = 0, text = "|cffffffffReward-Page Safety Hardening:|r Added extra guards before completing a reward page: immediately stops the retry watch when multiple reward choices are present, holds the window manual whenever Blizzard's \"Choose one of these rewards\" header (QuestInfoRewardsFrame.ItemChooseText / QuestRewardItemChooseText) is visible, leaves coin-cost turn-ins (GetQuestMoneyToGet() > 0) manual so Blizzard's confirmation popup works normally, and waits if QuestFrameCompleteQuestButton is disabled." },
                    { indent = 0, text = "|cffffffffWoW Forever GOSSIP_CLOSED Session Preservation:|r Preserves the active conversation session (including Right Shift manual overrides, trivial-quest flags, and repeatable turn-in guards) across WoW Forever 1.60.1's double GOSSIP_CLOSED(false) -> Quest transitions instead of wiping state mid-interaction." },
                    { indent = 0, text = "|cffffffffOpt-In Debug Chat Logging (/qf debug):|r Added a |cffffffffDebug Chat Logging|r toggle in InstantQuestFlow settings and /qf debug [on|off] (default off) that logs live quest/gossip events, reward choice counts, step decisions, and quest-window UI_ERROR_MESSAGE / system failure messages to chat with zero overhead when off." },
                },
            },
        },
    },
    {
        version = "2.4.62",
        date = "2026-12-24",
        sections = {
            {
                title = "Greed is Good (0.1.24)",
                items = {
                    { indent = 0, text = "|cffffffffFull Ledger Graph-Growing Dual-Mode Resize (Uniform 16:9 & Shift+Drag Stretch):|r Added a bottom-right corner resize grip to the |cffffffffFull Ledger|r main window (both |cffffffffSession|r and |cffffffffNet Worth|r tabs) that resizes in crisp 5% ticks (70%-200%) at native 1.0 UI scale - |cffffffffDrag|r normally for uniform aspect-locked 16:9 growth or |cffffffffShift + Drag|r for independent non-uniform Width & Height stretching. Instead of scaling up fonts and chrome, the top header, Net Worth toolbar, and bottom telemetry/history cards stay fixed crisp height while the |cffffffffSession|r and |cffffffffNet Worth|r graphs grow smoothly to fill the extra space and bottom cards & 3x2 KPI tiles reflow cleanly across the new width. Custom size and window position persist automatically and reset via |cffffffffSettings -> Reset Size|r or /gig resetsize." },
                },
            },
        },
    },
    {
        version = "2.4.61",
        date = "2026-12-23",
        sections = {
            {
                title = "Greed is Good (0.1.23)",
                items = {
                    { indent = 0, text = "|cffffffffMoved Popout Zoom Reset Button to Bottom Footer Bar:|r Docked the Popout's clickable vertical-zoom reset badge (e.g. 0.4x / 1.6x) cleanly inside the bottom footer bar directly to the left of the forecast/window readout (with non-overlapping left-text clamping), keeping the chart canvas 100% unobstructed while zoomed." },
                },
            },
        },
    },
    {
        version = "2.4.60",
        date = "2026-12-23",
        sections = {
            {
                title = "Greed is Good (0.1.22)",
                items = {
                    { indent = 0, text = "|cffffffffMatch Current Candle Color (Default ON):|r Added a |cffffffffMatch Current Candle Color|r toggle under |cffffffffSettings -> Chart Colors|r (enabled by default). In Candlestick Mode across the Popout, Full Ledger Session, and Net Worth charts, the live Now-line dot, horizontal guide line, and right-axis chevron/block now automatically match the active candle's color (|cffffffffGain|r, |cffffffffLoss|r, or |cffffffffFlat/Doji|r - including any custom candle colors you set). Turning it OFF (or switching to Line Mode) colors them by overall session/period net (+ / -) instead." },
                },
            },
        },
    },
    {
        version = "2.4.59",
        date = "2026-12-23",
        sections = {
            {
                title = "Paladin HUD (0.1.13)",
                items = {
                    { indent = 0, text = "|cffffffffCentered Active Seal Octagon in Seal Bay:|r Matched the gap between the borderless Seal bay and the Cooldown Well (SUB_GAP 5 -> 2) to the 2px inner margin inside the HUD's outer hull border, centering the beveled grey/gold Seal octagon symmetrically between the outer HUD frame and the cooldown well in both Horizontal and Vertical layouts across all Button Padding and HUD Scale settings." },
                },
            },
        },
    },
    {
        version = "2.4.58",
        date = "2026-12-22",
        sections = {
            {
                title = "Paladin HUD (0.1.12)",
                items = {
                    { indent = 0, text = "|cffffffffShrunk Default Cast Count Text Size (10px) & Configurable Text-Size Settings:|r Reduced Paladin HUD's default Power Cast Count font size by 2px (12px -> 10px) so bottom-left cast counts no longer intersect with center cooldown numbers, and added independent |cffffffffCooldown Text Size|r (13px default, 8-24px), |cffffffffCast Count Text Size|r (10px default, 6-20px), and |cffffffffHotkey Text Size|r (10px default, 6-20px) steppers in /phud Settings (plus /phud cdsize, /phud countsize, and /phud hotkeysize slash commands) that live-update all slots and native cooldown countdowns." },
                },
            },
            {
                title = "Power Cast Count (0.2.12)",
                items = {
                    { indent = 0, text = "|cffffffffPer-Overlay External Font Size API:|r Added opts.fontSize and SetExternalOverlayFontSize(overlay, size) to the shared external overlay API so companion ArchmageX HUDs (such as Paladin HUD) can configure their own independent cast-count text sizes live." },
                },
            },
        },
    },
    {
        version = "2.4.57",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.21)",
                items = {
                    { indent = 0, text = "|cffffffffSlimmer Inner Marker Rail & Pure Arrow/Chevron Markers:|r Slimmed the inner Marker Rail down to 9px (popout) / 10px (Full Ledger) while keeping the outer graduated Scale Rail identical, and replaced the old dot-and-stem pointers with pure crisp right-pointing chevrons (▶) pointing directly at the scale ticks." },
                    { indent = 0, text = "|cffffffffNew Axis Marker Style Setting (ARROW / BLOCK):|r Added an |cffffffffAxis Marker Style|r toggle in |cffffffffSettings -> Session & Colors|r so you can switch the inner vertical axis live and forecast pointers between right-pointing |cffffffffChevrons (ARROW, default)|r and solid |cffffffffCubes (BLOCK)|r across both the Popout and Full Ledger charts." },
                },
            },
        },
    },
    {
        version = "2.4.56",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.20)",
                items = {
                    { indent = 0, text = "|cffffffffMousewheel Vertical Axis Zoom (Popout & Full Window):|r Scroll up or down with the mousewheel while hovering over the |cffffffffGreed is Good|r popout or Full Ledger window (both |cffffffffSession|r and |cffffffffNet Worth|r charts) to smoothly zoom the vertical Y-axis in (up to 16x) or out (down to 0.10x), while keeping scrollable Looted Items, By Level, and Swings & Milestones lists working normally. Zoom levels persist independently per view (popout, Full Session, Net Worth), snap cleanly through 1.0x, and show a compact clickable zoom badge (e.g. 1.4x) in the bottom-right corner of the chart (or middle-click the chart / run /gig resetzoom) to reset instantly to Auto (1.0x)." },
                },
            },
        },
    },
    {
        version = "2.4.55",
        date = "2026-12-22",
        sections = {
            {
                title = "Paladin HUD (0.1.11)",
                items = {
                    { indent = 0, text = "|cffffffffRemoved Square Subframe Border Behind Seal Talent Frame:|r Removed the rectangular subframe border, top accent hairline, and inner backdrop behind the Seal bay so the beveled octagonal grey/gold talent frame sits cleanly on the HUD hull with zero square corners bleeding out behind its chamfered edges, and tightened the 4 beveled corner caps to match the HUD hull flush inside the icon inset." },
                },
            },
        },
    },
    {
        version = "2.4.54",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.19)",
                items = {
                    { indent = 0, text = "|cffffffffTight Minimal-Padding Candlesticks Across All Timeframes:|r Removed the old 13px width cap and 66% slot shrink on candlestick bodies so 5m, 15m, 30m, 1h, Full Ledger, and Net Worth candles now scale cleanly with slot width and nearly touch with crisp 1.5-3px padding (matching 1m density), with clean left/right horizontal edge clipping and the Now line / forecast cone anchored cleanly to the right edge of the latest candle." },
                    { indent = 0, text = "|cffffffffNew Sub-Setting - Center Net Value (Default ON under Scale to Candles):|r Added an indented |cffffffffCenter Net Value|r toggle directly under |cffffffffScale to Candles (Forecast Overflow)|r in |cffffffffSettings -> Session & Colors|r. When enabled, the live net value stays locked to the vertical midpoint of the chart so upside and downside forecast cones get equal 50/50 vertical headroom while the Y-axis ticks and 0g baseline scroll smoothly up and down and older off-range candles, wicks, EMA lines, and Line Mode curves clip cleanly at the chart borders." },
                },
            },
        },
    },
    {
        version = "2.4.53",
        date = "2026-12-22",
        sections = {
            {
                title = "Paladin HUD (0.1.10)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Seal Bay Talent Frame Sizing, Icon Fill & Cooldown Swipe:|r Removed the hollow talents-node-square-sheenmask ring that was masking out the center of the Seal icon, outset the grey/gold talent frames (talents-node-square-gray / talents-node-square-yellow) by 3.5px so the visible metallic octagon fills the exact 38x38 slot bounds matching adjacent cooldown buttons, expanded the Seal icon edge-to-edge under the metallic bevel with beveled 45-degree corner caps (zero black inner gap, zero corner poke-out), and set the Seal cooldown swipe to a crisp translucent 55% alpha so the Seal artwork stays clearly visible beneath the sweep." },
                },
            },
        },
    },
    {
        version = "2.4.52",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.18)",
                items = {
                    { indent = 0, text = "|cffffffffScale to Candles / Forecast Overflow (Default ON):|r Added a |cffffffffScale to Candles (Forecast Overflow)|r toggle in |cffffffffSettings -> Session & Colors|r (default |cffffffffON|r) so the chart's Y-axis scales tightly to your visible candle/line min and max instead of getting squashed by wide forecast cones or steep +15m/+1h projections. Both the ±1σ confidence cone and dashed forecast trajectory preserve their exact true slopes and clip cleanly off-canvas at the top/bottom plot edges, while the right-rail forecast arrow hides automatically whenever the projected endpoint is off-canvas (and exact projected gold remains visible in the footer)." },
                },
            },
        },
    },
    {
        version = "2.4.51",
        date = "2026-12-22",
        sections = {
            {
                title = "KillConfirmed (0.2.25)",
                items = {
                    { indent = 0, text = "|cffffffffNew Mode: Thresholds Display Mode:|r Added a dedicated vertical-bar mode for health-threshold-gated enemy spells (such as Warrior |cffffffffExecute|r, Paladin |cffffffffHammer of Wrath|r, and Hunter |cffffffffKill Shot|r). Markers sit at the exact target HP% where the spell becomes castable (e.g., 20%) and flip from |cffffffffNot ready|r to |cffffffffReady|r color the moment target health crosses the threshold - working both out of combat and in combat via secret-safe UnitHealthPercent step curves." },
                    { indent = 0, text = "|cffffffffStrict Threshold Spell Picker & Isolated Settings:|r In |cffffffffMode: Thresholds|r, the spell list strictly filters to learned enemy health-threshold spells (excluding non-HP gates like Overpower, bonus-damage clauses like Drain Soul, self-health conditions, and friendly heals), with independent per-class selections, per-spell Ready/Not ready colors, Outline/Bar thickness, Marker scale, and |cffffffffShow threshold %|r labels." },
                    { indent = 0, text = "|cffffffffRenamed Mode Labels (Mode:):|r Replaced the v1: / v2: / v3: labels across /kc Settings with clean |cffffffffMode:|r tabs (|cffffffffVertical Bar|r, |cffffffffOverlay Blocks|r, |cffffffffThresholds|r) and |cffffffffMode: ... appearance|r headings." },
                },
            },
        },
    },
    {
        version = "2.4.50",
        date = "2026-12-22",
        sections = {
            {
                title = "Paladin HUD (0.1.9)",
                items = {
                    { indent = 0, text = "|cffffffffTalent-Style Seal Bay Frames & Flush Seal of Fury Placeholder:|r Updated the Active Seal slot to use Blizzard's beveled square talent frames - displaying the |cffffffffgrey|r talent frame around a flush, full-bounds desaturated |cffffffffSeal of Fury|r icon when no Seal is active, and switching to the |cffffffffgold|r talent frame (layered cleanly above the duration swipe) whenever any Paladin Seal is active." },
                    { indent = 0, text = "|cffffffffAdjustable Button Padding (1px default):|r Added a |cffffffffButton Padding|r (0-10px, default 1px) setting in /phud Settings (and /phud padding <0-10>) controlling the clear gap between the Seal/cooldown buttons and their subframe borders across both Vertical and Horizontal layouts." },
                },
            },
        },
    },
    {
        version = "2.4.49",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.17)",
                items = {
                    { indent = 0, text = "|cffffffffAutomatic Unsold Auction House Return Mail Exclusion:|r Expired and cancelled Auction House return mails (Auction expired: / Auction cancelled:) are now automatically detected via read-only mailbox hooks (TakeInboxItem / AutoLootMailItem) plus MAIL_INBOX_UPDATE snapshot diffing, so looting your own unsold items back from the mailbox contributes 0c and is not logged to Looted Items or GPH - while real AH sale gold payouts (PLAYER_MONEY) and real mob/world drops continue counting normally." },
                },
            },
        },
    },
    {
        version = "2.4.48",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.16)",
                items = {
                    { indent = 0, text = "|cffffffffPopout Net Worth Shortcut (NW):|r Added a compact |cffffffffNW|r button to the popout header directly to the left of Settings (*) that opens the Full Ledger straight to the permanent |cffffffffNet Worth|r tab (while + opens the |cffffffffSession|r tab)." },
                },
            },
            {
                title = "Paladin HUD (0.1.8) & Power Cast Count (0.2.11)",
                items = {
                    { indent = 0, text = "|cffffffffBlank Seal Slot Placeholder Art:|r When no Paladin Seal is active, the Seal bay now shows a lighter slate recess with a subtle desaturated Paladin crest instead of a pitch-black empty square (cleanly covered whenever a Seal is active)." },
                    { indent = 0, text = "|cffffffffOut-of-Mana Grey-Out, Hotkeys & Power Cast Count:|r Cooldown slots now desaturate/grey out and suppress Ready Glow when you lack mana (working both out of combat and in combat via secret-safe UnitPowerPercent step curves), display each spell's shortened action-bar hotkey in the top-right corner, and render live |cffffffffPower Cast Count|r numbers in the bottom-left corner via a shared PowerCastCount external overlay API synced to your /pcc settings." },
                },
            },
        },
    },
    {
        version = "2.4.47",
        date = "2026-12-22",
        sections = {
            {
                title = "Power Cast Count (0.2.10) & Power Cast Bar (0.1.76)",
                items = {
                    { indent = 0, text = "|cffffffffFixed False 1 Cast Counts When Low on Mana:|r Both |cffffffffPower Cast Count|r and |cffffffffPower Cast Bar|r now cross-check Blizzard's native C_Spell.IsSpellUsable (insufficientPower) state for single-resource primary power spells (strictly secret-guarded in combat, while leaving Rogue combo-point finishers and off-form Druid mana spells untouched), respect info.minCost for the first-cast affordability threshold, and scan all C_Spell.GetSpellPowerCost entries so active aura-modified costs (requiredAuraID > 0 with hasRequiredAura) always take precedence over earlier generic entries." },
                    { indent = 0, text = "|cffffffffFixed Post-Cast & Low-Mana Refresh Lag:|r Fixed a Wave 1 double-throttle bug in |cffffffffPower Cast Bar|r's TickFinish linger refresh and subscribed PowerCastBar to player UNIT_POWER_FREQUENT / UNIT_POWER_UPDATE / UNIT_MAXPOWER / UNIT_DISPLAYPOWER and SPELL_UPDATE_USABLE (zero idle work when no cast or linger bar is active) so post-cast mana deductions update immediately on the next frame. Added ACTIONBAR_UPDATE_USABLE, UNIT_SPELLCAST_STOP, and UNIT_SPELLCAST_SUCCEEDED to |cffffffffPower Cast Count|r, tightened its out-of-combat fallback poll from 1.0s to 0.4s, and added minCost and non-secret oom status to /pcc debug." },
                },
            },
        },
    },
    {
        version = "2.4.46",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.15)",
                items = {
                    { indent = 0, text = "|cffffffffPermanent Net Worth Tab (/gig nw / Full Ledger -> Net Worth):|r Added a dedicated, non-resettable |cffffffffNet Worth|r tab to the Full Ledger window (GreedIsGoodFull) using the exact same TradingView-style candlestick and line chart engine. Tracks your real character liquid gold continuously across sessions, logins, bank/mail/AH payouts, and level-ups - never wiped by |cffffffffNew Session|r, login resets, or instance prompts. On existing characters, first run starts cleanly at your current gold and level." },
                    { indent = 0, text = "|cffffffffMulti-Range Zoom & Click-to-Zoom Levels:|r Zoom seamlessly across |cffffffff1D|r, |cffffffff1W|r, |cffffffff1M|r, |cffffffff3M|r, |cffffffffYTD|r, |cffffffff1Y|r, |cffffffffThis Lvl|r, and |cffffffffAll|r with adaptive multi-tier OHLCV resolution (15m / 1h / 1d sparse buckets) and dated X-axis ticks + hover OHLC readouts. Switch the bottom-left |cffffffffWealth Telemetry|r panel between |cffffffffOverview|r (6 KPI tiles: Liquid Gold + Bag Estimate, Period Change %, All-Time High & % off ATH, All-Time Low, Range High/Low + Max Drawdown, and Lifetime Earned/Spent) and |cffffffffBy Level|r (click any level row to zoom the chart directly to that level), alongside a scrollable |cffffffffSwings & Milestones|r feed (level-ups, new ATHs, and coalesced major gains/spends)." },
                    { indent = 0, text = "|cffffffffIndependent Net Worth Visibility Settings & Demo Preview:|r Added quick toolbar toggles (C/L, ATH, Lvls, 0g) plus a dedicated |cffffffffNet Worth|r tab in |cffffffffGreed is Good -> Settings|r controlling all 12 Net Worth display options independently from your Session popout (Candles/Line, Fancy Candles, EMA, Volume/Gold Flow, Grid, Crosshair, ATH Reference Line, Period Start Baseline, Level-Up Markers, % Change, Bag Value Estimate, and Anchor Y-Axis at 0g). Toggle |cffffffffDemo|r on the Net Worth tab to preview a full 180-day Lv 40-60 progression across every zoom range without touching your live ledger." },
                },
            },
        },
    },
    {
        version = "2.4.45",
        date = "2026-12-22",
        sections = {
            {
                title = "Loremaster (0.1.13) & Gatekeeper (0.1.9)",
                items = {
                    { indent = 0, text = "|cffffffffCross-Navigation Header Buttons:|r Added a |cffffffffGatekeeper|r button to the left of |cffffffffRefresh|r in Loremaster's header and a |cffffffffLoremaster|r button to the left of |cffffffffRefresh|r in Gatekeeper's header - clicking either closes the current window and opens the other immediately." },
                    { indent = 0, text = "|cffffffffAll Level Ranges Toggle (Loremaster):|r Added an |cffffffffAll Level Ranges|r toggle to the left of |cffffffffProfessions|r (default ON). Turning it OFF hides any dungeon whose top level is below your current level (e.g., Alcaz Prison 48-53 stays visible at Lv 53 and hides at Lv 54)." },
                    { indent = 0, text = "|cffffffffQuest-Difficulty Colored Dungeon Level Ranges (Loremaster):|r Colored each dungeon's Lv min-max tag using classic WoW quest difficulty colors - |cffffffffred|r when at or below minimum level, |cffffffffyellow|r in the ideal range, |cffffffffgreen|r in the upper range, and |cffffffffgrey|r once outleveled above max." },
                },
            },
        },
    },
    {
        version = "2.4.44",
        date = "2026-12-22",
        sections = {
            {
                title = "ArchmageX Suite (All Modules)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Suite-Wide Window Layering & Opacity:|r Audited every standalone window, popout, settings panel, and modal dialog across all 32 ArchmageX modules and added a shared ArchmageX.MakeToplevel(frame) layering helper (SetToplevel(true) + automatic Raise() on show) alongside 100% solid opaque obsidian window hulls (alpha = 1.00). Overlapping ArchmageX windows, Blizzard default frames, and third-party addon windows no longer interleave child FrameLevels (e.g., buttons, pills, chart overlays, or resize grips punching through another window) or faintly ghost behind each other." },
                },
            },
        },
    },
    {
        version = "2.4.43",
        date = "2026-12-22",
        sections = {
            {
                title = "Loremaster (0.1.12)",
                items = {
                    { indent = 0, text = "|cffffffffFixed World Map & Waypoint Popup Layering ([Map] Links):|r Switched [Map] links to use WoW Forever's native C_Map.OpenWorldMap (with ShowUIPanel / SetMapID / Raise fallbacks) and moved LoremasterWindow to MEDIUM strata so left-clicking [Map] opens Blizzard's World Map cleanly |cffffffffon top|r of Loremaster, and right-clicking [Map] opens the /way Waypoint Popup (DIALOG strata) strictly |cffffffffon top|r of Loremaster instead of behind it." },
                    { indent = 0, text = "|cffffffffScarlet Monastery Icon:|r Updated Scarlet Monastery's dungeon icon to |cffffffffThe Scarlet Key|r (INV_Misc_Key_01 / item 7146)." },
                    { indent = 0, text = "|cffffffffCozier Quest Rows:|r Increased quest row vertical padding and line spacing by ~11% (56px base height) for easier, more comfortable reading." },
                },
            },
        },
    },
    {
        version = "2.4.42",
        date = "2026-12-22",
        sections = {
            {
                title = "Loremaster (0.1.11)",
                items = {
                    { indent = 0, text = "|cffffffffHover-Only Quest Row Share Button:|r Hovering anywhere over an acquired quest row (ON QUEST, IN PROGRESS, or DONE) now reveals a dark-yellow/amber |cffffffffSHARE|r button directly underneath the status badge (matching the amber header badge). Clicking |cffffffffSHARE|r pushes the quest to your party via WoW's native Quest Share (QuestLogPushQuest) while preserving your current Quest Log selection. The button stays completely hidden when not hovered (or on unacquired/completed quests) and appears greyed out with a tooltip explanation if you are solo, in combat, or the quest cannot be shared." },
                },
            },
        },
    },
    {
        version = "2.4.41",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.14)",
                items = {
                    { indent = 0, text = "|cffffffffProfit/Loss Colored Live Arrow & Guide Line:|r Decoupled the live net pointer (━━▶) and horizontal guide line from Spec Theme so red/pink class themes never look like a gold loss. By default, positive/zero session net now uses the exact same emerald green as Gain Candles (#22C55E) and negative session net shifts to vibrant fire orange (#FF6A00), while Loss Candles remain red (#E82127)." },
                    { indent = 0, text = "|cffffffffFull On-the-Fly Chart Color Customization:|r Upgraded |cffffffffGreed is Good -> Settings|r into a balanced twin-column Flight Deck console with live color pickers (and 6-digit hex inputs + one-click |cffffffffReset Defaults|r) for all 9 chart series and markers: |cffffffffGain Candle|r, |cffffffffLoss Candle|r, |cffffffffFlat Candle (Doji)|r (automatically deriving Fancy Candle gradients, rims, glows, wicks, and volume bars), |cffffffffLive Arrow & Line (+)|r, |cffffffffLive Arrow & Line (-)|r, |cffffffffForecast Line & Arrow|r (and confidence cone tint), |cffffffffEMA Trend Line|r, |cffffffffLine Mode Curve|r, and |cffffffffZero Baseline (0g)|r." },
                },
            },
        },
    },
    {
        version = "2.4.40",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.13)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Equipment Swap Phantom Loot & Red Candles:|r Inventory scanning now tracks both bags (0-4) and equipped gear slots (1-19) together (plus PLAYER_EQUIPMENT_CHANGED and BoE bind-on-equip transitions), so swapping weapons, shields, trinkets, or Dual Spec / Equipment Sets produces 0c instead of logging phantom loot drops and red loss candles." },
                    { indent = 0, text = "|cffffffffExcluded Vendor Purchases from \"Loot\":|r Buying food, water, or reagents while a merchant window (MERCHANT_SHOW) is open now records only the real coin spent and never adds vendor-bought consumables to lootNet or Looted Items (so eating/drinking them later never paints tiny red dips, while selling actual looted items to a vendor still cancels cleanly with zero double-counting)." },
                    { indent = 0, text = "|cffffffffLegacy KEEP Timestamp Safety:|r Marking migrated pre-0.1.7 items as KEEP now updates the active candle cleanly instead of shifting the opening t = 0 candle negative." },
                },
            },
        },
    },
    {
        version = "2.4.39",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.12)",
                items = {
                    { indent = 0, text = "|cffffffffConfigurable Rolling Window & Popout Forecast (Minutes):|r Added |cffffffffRolling Window (min)|r (5-360m, default 60m) and |cffffffffPopout Forecast (min)|r (5-180m, default 15m) steppers under |cffffffffSettings -> Chart & TradingView Display|r so you can dynamically scale both the scrolling history duration and prediction horizon (with proportional chart split and live footer readout) while Full Ledger continues to show the full session and +1h forecast." },
                },
            },
        },
    },
    {
        version = "2.4.38",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.11)",
                items = {
                    { indent = 0, text = "|cffffffffRolling 1h Popout Window & +15m Prediction (Default ON):|r Added a |cffffffffRolling 1h Popout Window (+15m Forecast)|r toggle (popoutRollingHour, default ON in Settings). On the live popout, 3/4 (75%) of the chart now scrolls smoothly over the previous |cffffffff1 hour|r and 1/4 (25%) projects |cffffffff+15 min|r (+15m ~... in the footer); turning predictions OFF expands the rolling |cffffffff1 hour|r across the full chart width. The |cffffffffFull Ledger|r window continues to show the entire session and +1h projection." },
                },
            },
        },
    },
    {
        version = "2.4.37",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.10)",
                items = {
                    { indent = 0, text = "|cffffffffSlim Textless Marker Rail & High-Resolution Graduated Scale:|r Shrunk the inner Marker Rail down to a sleek 16px (18px full ledger) strip - removing redundant pill text and replacing it with crisp right-pointing cockpit pointers (Spec-Theme ━━▶ for Live Net, ice-blue ──▸ for +1h Forecast) pinned at their exact true Y heights - and upgraded the outer Fixed Scale Rail with multi-tier graduated minor ticks (6px major, 5px midpoint, 3px minor, e.g. 5g ticks between 0g and 20g) across the entire vertical span so you can eyeball values at a glance." },
                },
            },
        },
    },
    {
        version = "2.4.36",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.9)",
                items = {
                    { indent = 0, text = "|cffffffffDouble Vertical Right Axis (Unobstructed Scale):|r Split the right Y-axis into two dedicated columns - an |cffffffffinner Live & Forecast Marker Rail|r (holding the live net pill + glowing dot connected directly from the live candle and the +1h forecast pill + dot at the end of the dashed forecast line) and an |cffffffffouter Fixed Scale Rail|r (holding 0g and every fixed-interval label like 20g, 40g, 60g completely unobstructed so live/forecast markers never cover or hide scale numbers)." },
                    { indent = 0, text = "|cffffffffSubtler Zero Baseline:|r Toned down the 0g baseline from a bright 2px bar to a refined subtle 1px hairline with a softer bordered 0g badge in the outer scale rail so candles near 0g stay crisp and easy to read." },
                },
            },
        },
    },
    {
        version = "2.4.35",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.8)",
                items = {
                    { indent = 0, text = "|cffffffffFixed-Interval Y-Axis Ticks (Zero-Anchored):|r Replaced arbitrary fractional axis steps (-2.4g, 3.9g, 16g, 23g) with clean TradingView-style fixed intervals (1s, 2s, 5s, 10s, 20s, 50s, 1g, 2g, 5g, 10g, 20g, 25g, 50g, 100g, ...) anchored strictly at 0g with subtle 3px axis rail tick marks." },
                    { indent = 0, text = "|cffffffffZero Axis Label / Pill Overlap & Polished Pills:|r Added strict 15px collision resolution across livePill, fcPill, and zeroPill and suppressed any plain axis label colliding with a visible pill so numbers never peek out behind pills; added a crisp 1px border + left forecast bar to the +1h pill, an axis-seam notch to the live pill, and luminance-adaptive text contrast on the live pill (crisp dark text on bright Spec Themes, white on dark/vibrant themes)." },
                },
            },
        },
    },
    {
        version = "2.4.34",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.7)",
                items = {
                    { indent = 0, text = "|cffffffffLooted Items History & Sell / Keep Toggle (Default Sell):|r Upgraded the Full Ledger (+ button or /gig items) with a scrollable |cffffffffLOOTED ITEMS|r history panel (Session and All History tabs) with item icons, hover tooltips, and a 1-click |cffffffffSELL / KEEP|r button on every item. Everything defaults to |cffffffffSELL|r; clicking |cffffffffKEEP|r marks loot you plan to wear or save as ignored (0c), immediately stripping its held value from the current session's net gold, GPH, and chart (without a fake crash candle) and ignoring future drops/removals of that item across sessions until toggled back to |cffffffffSELL|r." },
                    { indent = 0, text = "|cffffffffPre-Session Junk Destruction Fix:|r Destroying, equipping, or consuming items that were already in your bags before the session started now contributes 0c instead of subtracting against your gold meter, while destroying or vendoring items looted during the current session accurately unwinds only the session-held quantity." },
                },
            },
        },
    },
    {
        version = "2.4.33",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.6)",
                items = {
                    { indent = 0, text = "|cffffffffHero Subtext Spacing Fix:|r Increased the vertical gap between the large top-left Hero Value (4g /hr) and the net/coin/loot subline underneath it (scaling cleanly with |cffffffffHero Text Size|r) so descenders like g never crowd or overlap the subtext." },
                    { indent = 0, text = "|cffffffffFancy Candles (Default ON):|r Polished Candlestick Mode with jewel-tone vertical body gradients, crisp 1px luminous outer rims, subtle top specular catchlights, soft ambient halos (with slightly brighter emphasis on the live forming candle), pixel-centered wicks on odd-width bars, and gradient volume bars - toggleable anytime via |cffffffffSettings -> Fancy Candles|r (default ON; OFF restores classic flat bars)." },
                },
            },
        },
    },
    {
        version = "2.4.32",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Timeframe-Dependent Forecast Drift & True OHLC Re-Bucketing:|r Sessions now record internally at fixed 1m base resolution (baseCandles) and dynamically aggregate into 1m / 5m / 15m / 30m / 1h candlesticks on display, while GPH and +1h projections are computed on a fixed canonical 5m statistical basis - switching timeframes now cleanly zooms/groups candlesticks without ever changing your GPH or projected +1h value." },
                    { indent = 0, text = "|cffffffffInstance Entry Reset Prompt (Default ON):|r Entering a party dungeon or raid now opens a compact SpaceX-styled |cffffffffYes - Reset / No - Keep|r prompt (Prompt Reset on Instance Entry, default ON in Settings) showing the instance name and current session summary, prompting once per instance visit and never interrupting /reload." },
                },
            },
        },
    },
    {
        version = "2.4.31",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.4)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Phantom Login Profit (Count-Delta Accounting):|r Switched bag valuation from total-bag subtraction to strict per-item |cffffffffcount-delta accounting|r with a per-item cost basis plus a 2s login bag-settle guard - untouched items finishing WoW's login item cache or updating Auctionator prices now always contribute 0c while looting -> vendoring still cancels with zero double-counting." },
                    { indent = 0, text = "|cffffffffReset Session on Login (Default ON):|r Added a |cffffffffReset Session on Login|r toggle (resetOnLogin, default ON) in Settings that automatically archives your previous run and starts a clean 0g session on a fresh sign-on while preserving your active session across /reload and dungeon/zone portals." },
                    { indent = 0, text = "|cffffffffSmooth Forecast Confidence Cone:|r Replaced the 10-step blocky forecast cone with a smooth slanted horizontal-fade wedge polygon (SetVertexOffset + SetGradient, 24-slice fallback)." },
                },
            },
        },
    },
    {
        version = "2.4.30",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.3)",
                items = {
                    { indent = 0, text = "|cffffffffClearer Zero Baseline & Axis Marker:|r Upgraded the 0g reference line to a crisp 2px high-contrast silver-slate baseline bridged into a dedicated bordered 0g pill on the right Y-axis (automatically suppressing overlapping nearby muted ticks), and anchored Line Mode gradient shading directly to the 0g baseline (Spec-Theme above zero, subtle crimson below zero)." },
                },
            },
        },
    },
    {
        version = "2.4.29",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.2)",
                items = {
                    { indent = 0, text = "|cffffffffLevel-Tracker-Style Smooth Line Mode:|r Rebuilt Line Mode (L) to draw a smooth time-continuous Spec-Theme curve with a soft glow halo and slanted vertical gradient area fill (SetGradient + SetVertexOffset, matching Level Tracker's plot style) from high-resolution timestamped session points, hiding candlestick volume bars in Line Mode so Line and Candlestick (C) modes look unmistakably distinct." },
                    { indent = 0, text = "|cffffffffCleaner Popout Header:|r Removed the play/pause button from the popout header for a cleaner minimalist layout ([C/L] [5m] [+] [*] [X])." },
                    { indent = 0, text = "|cffffffffAuto-Pause on AFK & Auto-Resume:|r Added instant PLAYER_FLAGS_CHANGED AFK tracking (default ON: |cffffffffAuto-Pause on AFK (Auto-Resume)|r) that automatically pauses the session clock with an amber AFK (paused) indicator when you go AFK and automatically resumes the moment you return." },
                },
            },
        },
    },
    {
        version = "2.4.28",
        date = "2026-12-22",
        sections = {
            {
                title = "Greed is Good (0.1.1)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Blank Chart & Stuck Popout:|r Resolved a Lua 5.1 multi-return truncation bug in Chart.lua (Solid(...)) that threw a SetColorTexture error during chart creation, preventing the chart, hero value overlay, resize grip, and drag handlers from attaching. Added OnSizeChanged auto-redraw and full-frame drag forwarding across the header, chart canvas, and footer." },
                    { indent = 0, text = "|cffffffffCount AH / Mailbox Gold by Default:|r Split transfer isolation into |cffffffffIgnore Bank Transfers|r (default ON) and |cffffffffIgnore Mail / AH / Trade Transfers|r (default OFF) so collecting Auction House sale payouts from the Mailbox immediately records and plots on the chart." },
                    { indent = 0, text = "|cffffffffFixed Settings Window Layout & Lock Toggle:|r Sized the Settings console dynamically with a clean footer divider and evenly spaced bottom buttons (eliminating row overlap), ordered - / + buttons left-to-right, widened the popout pause button, and added a |cffffffffLock Popout Position|r toggle (/gig lock / /gig unlock)." },
                },
            },
        },
    },
    {
        version = "2.4.27",
        date = "2026-12-22",
        sections = {
            {
                title = "New Module: Greed is Good (0.1.0)",
                items = {
                    { indent = 0, text = "|cffffffffTradingView x Level Tracker Gold-per-Hour Popout (/gig):|r Added a sleek 16:9 minimalist Gold-per-Hour live popout (320x180 default - half Level Tracker's area) with both |cffffffffOHLC Candlesticks|r and |cffffffffLine + Area|r chart modes (1m / 5m / 15m / 30m / 1h timeframes), optional EMA trend line, bottom turnover volume bars, right-edge price rail with live & +1h forecast pills, and an interactive hover crosshair." },
                    { indent = 0, text = "|cffffffffLarge Top-Left Hero Value Overlay:|r Displays your live rate or net profit prominently in the top-left of the chart (e.g. 20g /hr) with customizable text size (16-64px), X/Y padding (0-60px), decimal formatting, and coin/loot subline." },
                    { indent = 0, text = "|cffffffffDual-Mode Corner Resizing:|r Drag the bottom-right corner grip normally for uniform scaling (5% ticks), or hold |cffffffffShift + Drag|r for non-uniform snapping horizontal and vertical scaling in 5% ticks - keeping the header, footer, and buttons pixel-stable while stretching the viewable chart canvas." },
                    { indent = 0, text = "|cffffffffAccurate Two-Ledger Accounting & Outlier-Dampened Forecasting:|r Tracks Liquid Coin + Bag Loot Value with zero double-counting when vendoring loot, optional |cffffffffAuctionator|r live pricing (-5% AH cut & stale-age fallback), BoP vendor/Disenchant protection, Bank/Mail/Trade transfer isolation, AFK clock pause, warm-up dampening, and an outlier-resistant EWMA forecast with a ±1σ confidence cone. Includes a 16:9 |cffffffffFull Ledger|r window (Top Loot Drivers & Session History) and an instant |cffffffffDemo Preview|r toggle." },
                },
            },
        },
    },
    {
        version = "2.4.26",
        date = "2026-12-22",
        sections = {
            {
                title = "Level Tracker (1.0.60) - Wave 2 Lossless Event Archive Compaction",
                items = {
                    { indent = 0, text = "|cffffffffPacked Sealed Archive Blocks:|r Sealed LevelTrackerDB.eventHistory blocks now store their text and locations dictionaries as compact, escaped, 100% lossless flat strings instead of tens of thousands of individual Lua tables. Open active blocks stay as tables while recording so live event appends remain O(1)." },
                    { indent = 0, text = "|cffffffffAutomatic One-Time Compaction & Dual-Format Readers:|r Existing sealed blocks are losslessly compacted once on login/reload (CompactEventHistory), cutting Level Tracker retained Lua heap memory and full garbage-collection pause times dramatically on mature characters while shrinking SavedVariables file size on disk. All archive readers (JourneyKillRecovery, archived NPC kills, and pre-1.0.57 Class Trainer recovery) support both legacy table blocks and packed string blocks with zero-allocation keyword pre-filtering." },
                },
            },
        },
    },
    {
        version = "2.4.25",
        date = "2026-12-22",
        sections = {
            {
                title = "Suite-Wide Performance & Memory-Churn Optimization (Wave 1)",
                items = {
                },
            },
            {
                title = "Level Tracker (1.0.59)",
                items = {
                    { indent = 0, text = "|cffffffffEliminated Archive Re-Scan Thrash:|r JourneyArchivedTraining now caches immutable pre-1.0.57 blocks instead of re-scanning thousands of historical blocks on every new craft, cast, or combat event during Endgame Popout refreshes." },
                    { indent = 0, text = "|cffffffffIncremental Kill Recovery Cache:|r JourneyArchivedNPCKills now scans closed archive blocks once and only parses newly appended rows in the active tail block." },
                    { indent = 0, text = "|cffffffffMerged Trainer Log Cache:|r ArchivedClassTrainerMergedLog no longer rebuilds and re-sorts its merged array every second while played time advances past already-included historical entries." },
                },
            },
            {
                title = "Personal Combat Stats (0.6.86)",
                items = {
                    { indent = 0, text = "|cffffffffEvent-Driven Aura & World Polling:|r Cached active buff/debuff keys on UNIT_AURA and PLAYER_TARGET_CHANGED (with a 1s fallback) instead of scanning 128 aura slots 10-40 times/sec; switched SkillScan, ReputationScan, and EquipmentScan to event-driven dirty updates (30s fallback instead of 5s) and gated class-specific Totem, Soul Shard, Ammo, Rage, Energy, and Combo checks by player class." },
                    { indent = 0, text = "|cffffffffEliminated Per-Tick Garbage Churn:|r Hoisted ConsumableKind lookup tables, cached bag item consumable classification and non-consumable items, switched CatalogViewTick to CatalogEach, early-returned CatalogCraftTick and FlushHealth when idle, reused scratch tables in State, PollDistance, and RefreshRegeneration (with revision-tracked history sync), and deduplicated same-frame PollCatalog event bursts." },
                },
            },
            {
                title = "Target Combat Stats (0.4.15)",
                items = {
                    { indent = 0, text = "|cffffffffZero Hidden-Window UI Work:|r RefreshUI now exits immediately when disabled instead of rebuilding all 16 rows and text layouts at 10 Hz on a hidden frame." },
                    { indent = 0, text = "|cffffffffIdle City Backoff:|r Reused the Poll tracking table and backed off idle out-of-combat city nameplate scans to 1 Hz while preserving full 10 Hz tracking in combat, with a hostile target, or when enabled." },
                },
            },
            {
                title = "Power Cast Bar (0.1.75)",
                items = {
                    { indent = 0, text = "|cffffffffCached Stock Castbar Suppression:|r Cached stock castbar regions and animation groups during zero-taint suppression and replaced unconditional per-frame UpdateStock walks in TickFinish with a fast alpha check." },
                    { indent = 0, text = "|cffffffffDirty-Checked Crafting Batch Bar:|r PaintCraftBatch now skips redundant SetText, GetStringWidth, and slash re-anchoring on unchanged frames during Create All batches." },
                },
            },
            {
                title = "Power Cast Count (0.2.9), KillConfirmed (0.2.24), AngryMobs (0.1.21), DoubleTargetFrame (0.3.14), Owned Items (0.9.20) & Idle Hooks",
                items = {
                    { indent = 0, text = "|cffffffffPower Cast Count (0.2.9):|r Coalesced updates on the driver frame (no C_Timer.After(0) timer churn), backed off idle out-of-combat safety polls to 1 Hz, and pooled public spell result tables while continuing to pass restricted counts directly to widgets." },
                    { indent = 0, text = "|cffffffffKillConfirmed (0.2.24):|r Throttled periodic SyncTextMirror OnUpdate verification to 20 Hz, reused scratch tables, and dirty-checked public font/color/wrap/alpha properties." },
                    { indent = 0, text = "|cffffffffAngryMobs (0.1.21):|r Skipped redundant empty-state redraws and idle health-feedback ticks, backed off solo idle out-of-combat scans to 1 Hz, and throttled UpdateGroupAuto to 4 Hz." },
                    { indent = 0, text = "|cffffffffDoubleTargetFrame (0.3.14):|r Paused OnUpdate when hidden, hoisted classification labels, dirty-checked public health/power values, and skipped idle bar-feedback ticks." },
                    { indent = 0, text = "|cffffffffOwned Items (0.9.20):|r Cached BagIndices() and skipped RefreshTooltip() when no tooltip is shown." },
                    { indent = 0, text = "|cffffffffPaladin HUD (0.1.7), Roll Manager (0.1.13), Rogue Plate Points (0.1.14), Bag Upgrade Highlight (0.1.12):|r Detached idle OnUpdate scripts on non-Paladins (re-attached automatically in preview mode) and when no loot rolls are active, skipped non-Rogue runtime event registration, and skipped Queue() when Bag Upgrade Highlight is disabled." },
                },
            },
        },
    },
    {
        version = "2.4.24",
        date = "2026-12-21",
        sections = {
            {
                title = "Power Cast Bar (0.1.74)",
                items = {
                    { indent = 0, text = "|cffffffffFull Auto-Classification Audit & Fix:|r" },
                    { indent = 1, text = "Fixed learned crafting recipes (such as |cffffffffFire Oil|r, |cffffffffGreater Mana Potion|r, |cffffffffElixir of Agility|r, |cffffffffMana Potion|r, |cffffffffElixir of Fire Power|r, |cffffffffLinen Bandage|r, and other learned Alchemy, First Aid, Blacksmithing, Engineering, Tailoring, Leatherworking, Cooking, Enchanting, Smelting, and Rogue Poisons recipes) being misclassified as |cffffffffAuto (Normal)|r because WoW Forever's IsSpellKnownOrInSpellBook returns true for learned recipes." },
                    { indent = 1, text = "Deferred Cast Layout History reclassification past ADDON_LOADED to PLAYER_LOGIN, PLAYER_ENTERING_WORLD, TRADE_SKILL_SHOW, and opening /pcb history so spellbook, mount journal, and C_TradeSkillUI caches are fully populated before evaluating entries." },
                    { indent = 1, text = "Restored cross-character class spells (such as Paladin heals viewed while logged onto a Mage) to |cffffffffAuto (Normal)|r via C_Spell.GetSpellPowerCost, while keeping explicit utilities (|cffffffffFishing|r, |cffffffffBasic Campfire|r, |cffffffffHearthstone|r, |cffffffffApply Bandage|r, all gathering/Pick Lock ranks, |cffffffffTeleports|r, |cffffffffPortals|r, and |cffffffffMounts|r) in |cffffffffAuto (Centered)|r and preserving all manual overrides." },
                },
            },
        },
    },
    {
        version = "2.4.23",
        date = "2026-12-21",
        sections = {
            {
                title = "Power Cast Bar (0.1.73)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Crafting Auto-Classification:|r Tightened trade-skill detection so non-crafting class spells, quest items, mounts, gathering actions, and world interactions are no longer misclassified as |cffffffffAuto (Crafting)|r by WoW Forever's zero/empty C_TradeSkillUI recipe structs." },
                    { indent = 0, text = "|cffffffffAutomatic Cast Layout History Repair:|r On reload, any unverified Cast Layout History entries erroneously tagged |cffffffffAuto (Crafting)|r in 2.4.21-2.4.22 are automatically repaired back to |cffffffffAuto (Normal)|r or |cffffffffAuto (Centered)|r (and cross-character class spells restore to |cffffffffAuto (Normal)|r when logging onto a character that knows them), while keeping genuine crafting recipes as |cffffffffAuto (Crafting)|r and preserving all manual overrides." },
                },
            },
        },
    },
    {
        version = "2.4.22",
        date = "2026-12-21",
        sections = {
            {
                title = "Power Cast Bar (0.1.72)",
                items = {
                    { indent = 0, text = "|cffffffffProc Icon Visibility Toggles:|r Added two settings in /pcb to control the upper proc icons row:" },
                    { indent = 1, text = "|cffffffffShow proc icons|r (default |cffffffffon|r): Master visibility toggle that hides proc icons everywhere (including preview) when turned off, overriding and dimming the secondary toggle." },
                    { indent = 1, text = "|cffffffffHide procs on centered & crafting|r (default |cffffffffon|r): Hides proc icons automatically during centered utility and crafting casts while keeping them visible on normal combat casts and preview." },
                },
            },
            {
                title = "Settings Sync (0.1.18)",
                items = {
                    { indent = 0, text = "Added Power Cast Bar's showProcIcons, hideProcsOnCentered, and buffSize preferences to synced suite profiles." },
                },
            },
        },
    },
    {
        version = "2.4.21",
        date = "2026-12-21",
        sections = {
            {
                title = "Power Cast Bar (0.1.71)",
                items = {
                    { indent = 0, text = "|cffffffffDedicated Crafting Bar Mode:|r Added a new |cffffffffCrafting|r layout mode alongside |cffffffffNormal|r and |cffffffffCentered|r, and automatically assigned all crafting and trade-skill spells to it." },
                    { indent = 1, text = "Displays a large shared square icon on the left spanning two vertically centered equal-height bars with clean padding between them: the individual craft on top (with remaining / total time) and the total batch progress bar below (showing batch count like 4 / 58 and elapsed / total time for the full queue)." },
                    { indent = 1, text = "Both bars share your active bar texture (|cffffffffBlizzard bar texture|r or flat), color rules (including |cffffffffMatch global color on centered spells|r), and leading spark / |cffffffffBlizzard end glow|r, with seamless multi-craft continuity across Create All batches." },
                    { indent = 1, text = "Added |cffffffffCrafting|r mode support to |cffffffffCast Layout History|r (/pcb history) alongside |cffffffffNormal|r and |cffffffffCentered|r, automatically upgrading previously logged crafting recipes that have no manual override." },
                },
            },
        },
    },
    {
        version = "2.4.20",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.10)",
                items = {
                    { indent = 0, text = "|cffffffffConsistent Dash Separators:|r Standardized all separators on dungeon card subtitles and the top summary bar to dashes (-, e.g., 5/8 Completed - 3/3 Acquired - 3/3 Done)." },
                },
            },
        },
    },
    {
        version = "2.4.19",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.9)",
                items = {
                    { indent = 0, text = "|cffffffffIn Progress vs. Done Differentiation:|r Separated active quests with partial progress (|cffffffffIn Progress|r) from quests with all objectives finished and ready for turn-in (|cffffffffDone|r)." },
                    { indent = 1, text = "Dungeon cards, the top summary bar, and /lm status now show P/A In Progress and emerald-green D/A Done counts (matching the |cffffffffCompleted|r green) out of your acquired quests (e.g., 6/8 In Progress - 2/8 Done, or 8/8 Done when all acquired quests are ready to turn in)." },
                    { indent = 1, text = "Expanded quest and prerequisite rows ready for turn-in now display a green |cffffffffDONE|r status pill and green Ready to Turn In text." },
                },
            },
        },
    },
    {
        version = "2.4.18",
        date = "2026-12-21",
        sections = {
            {
                title = "InstantQuestFlow (0.1.12)",
                items = {
                    { indent = 0, text = "|cffffffffDefault Off for Single-Option Conversations:|r Changed |cffffffffAdvance Single-Option Conversations|r (autoGossip) to default |cffffffffoff|r (enable anytime in |cffffffffInstantQuestFlow|r settings or via /qf gossip on)." },
                },
            },
        },
    },
    {
        version = "2.4.17",
        date = "2026-12-21",
        sections = {
            {
                title = "InstantQuestFlow (0.1.11)",
                items = {
                    { indent = 0, text = "|cffffffffAdvance Single-Option Conversations:|r Automatically progresses NPC chat-bubble conversations (such as quest and lore dialogues like the Stone Watcher of Norgannon) when only a single dialogue option is present, using your configured |cffffffffInteraction Delay|r." },
                    { indent = 1, text = "Enabled by default; toggle in |cffffffffInstantQuestFlow|r settings (|cffffffffAdvance Single-Option Conversations|r) or via /qf gossip on|off." },
                    { indent = 1, text = "Strictly whitelists chat-bubble dialogue options so service NPCs (vendors, flight masters, trainers, innkeepers, bankers, talent reset, etc.), multi-option choices, and pages with skipped low-level quests remain manual, with anti-loop protection and full Left/Right Shift override support." },
                },
            },
            {
                title = "Settings Sync (0.1.17)",
                items = {
                    { indent = 0, text = "Added InstantQuestFlow's autoGossip preference to synced suite profiles." },
                },
            },
        },
    },
    {
        version = "2.4.16",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey View (1.0.58)",
                items = {
                    { indent = 0, text = "|cffffffffReliable Class Trainer Spell Icons & Full Metadata:|r Hardened Class Trainer icon resolution so trained spells, ranks, abilities, and passives display their actual spell icons instead of falling back to the default Class Trainer book icon:" },
                    { indent = 1, text = "Supports both numeric FileDataIDs and string texture paths while filtering out 134400 question-mark placeholders." },
                    { indent = 1, text = "Retroactively resolves missing icons on already-recorded live trained spell entries at render time via spellID, stripped base spell name, and a cached C_SpellBook lookup (including passives)." },
                    { indent = 1, text = "Snapshots the trainer service catalog on TRAINER_SHOW / TRAINER_UPDATE (capturing icon, rank, coin cost, skill line, spell link ID, and trainer NPC name), backfills uncached spells automatically on SPELL_DATA_LOAD_RESULT / SPELLS_CHANGED, and archives a structured class_trainer record in eventHistory." },
                },
            },
        },
    },
    {
        version = "2.4.15",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.8)",
                items = {
                    { indent = 0, text = "|cffffffffSubheading Polish:|r Renamed the Forever dungeon group subheading from \"WOW FOREVER CUSTOM DUNGEONS\" to \"WOW FOREVER DUNGEONS\"." },
                },
            },
        },
    },
    {
        version = "2.4.14",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey View (1.0.57)",
                items = {
                    { indent = 0, text = "|cffffffffNew \"Class Trainer\" Milestone:|r Added a dedicated |cffffffffClass Trainer|r milestone (default |cffffffffMajor|r, visible by default, |cffffffffJourney View Animated|r and |cffffffffTimeline Bar|r enabled by default, sorted in the middle of the milestone list directly below |cffffffffSpec Switch|r, with |cffffffffGold|r copied from Vendor Sales as its default Journey View sound effect)." },
                    { indent = 0, text = "|cffffffffLive Spell & Ability Training Capture:|r Every spell, rank, ability, or passive trained at a class trainer is now recorded with its spell name, rank, native spell icon, and coin cost - animating each learned spell in Journey View and on Level Tracker charts while cleanly excluding profession recipes and Dual Spec switches." },
                    { indent = 0, text = "|cffffffffRetroactive Historical Training Recovery:|r Earlier trainer purchases already logged in your eventHistory archive are automatically surfaced under |cffffffffClass Trainer|r in Journey View and Level Tracker charts strictly read-only in memory (zero SavedVariables changes) and deduplicated against live records." },
                },
            },
        },
    },
    {
        version = "2.4.13",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey View (1.0.56)",
                items = {
                    { indent = 0, text = "|cffffffffRetroactive Historical Mount & Dismount Animations:|r Journey View now automatically synthesizes earlier |cffffffffMounted|r and |cffffffffDismounted|r animations (plus timeline ticks, optional map pins, and sounds) directly from your already-recorded mounted movement intervals across all characters - strictly read-only in memory without modifying saved data, deduplicated against live-recorded mount events, and cleanly skipping level-up continuations, login-mounted starts, and loading-screen gaps." },
                },
            },
        },
    },
    {
        version = "2.4.12",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey View (1.0.55)",
                items = {
                    { indent = 0, text = "|cffffffffFullscreen Maximize / Restore Toggle & Compact X Close Button:|r Added a procedural Maximize / Restore button on the top-right header of |cffffffffJourney View|r right beside a clean |cffffffffX|r close button (replacing the \"Close\" text button). Maximizing scales the 16:9 window edge-to-edge with a matte obsidian backdrop, locks accidental drag/resize, and restores your exact previous windowed size and position when clicked again." },
                    { indent = 0, text = "|cffffffffRenamed to Journey View:|r Renamed |cffffffff\"Journey Replay\"|r to |cffffffff\"Journey View\"|r across the Level Tracker dashboard button, window header, /amx hub description, and documentation." },
                },
            },
        },
    },
    {
        version = "2.4.11",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.7)",
                items = {
                    { indent = 0, text = "|cffffffffOfficial Raid Class Colors on [CLASS] Tags:|r Colored all single-class (e.g. [PALADIN], [MAGE], [WARRIOR]) and multi-class (e.g. T0.5 Amulet) quest tags in Loremaster using WoW's official default RAID_CLASS_COLORS." },
                },
            },
        },
    },
    {
        version = "2.4.10",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.6)",
                items = {
                    { indent = 0, text = "|cffffffffAll 9 Live WoW Forever Custom Dungeons Added:|r Audited the full 1.60.1 WoW Forever dungeon roster and added all 7 previously missing Forever dungeons (with verified quest IDs, levels, faction/class filters, drop/object starters, NPC coordinates, and full prerequisite chains) alongside the existing 2:" },
                    { indent = 1, text = "|cffffffffExcavation Site: Wetlands|r (Lv 24-31, 10 quests: 7 Alliance, 3 Horde)" },
                    { indent = 1, text = "|cffffffffCity of Dalaran|r (Lv 28-33, 8 quests: 4 Alliance, 4 Horde)" },
                    { indent = 1, text = "|cffffffffThe Drowned City|r (Lv 35-40, 8 quests: 2 Both, 3 Alliance, 3 Horde)" },
                    { indent = 1, text = "|cffffffffKrol'dok Stronghold|r (Lv 40-45, 10 quests: 6 Alliance, 4 Horde)" },
                    { indent = 1, text = "|cffffffffAlcaz Prison|r (Lv 48-53, 12 quests: 2 Both, 4 Alliance, 6 Horde)" },
                    { indent = 1, text = "|cffffffffBlackmaw Hold|r (Lv 52-60, 10 quests: 5 Both, 2 Alliance, 3 Horde including Horde Paladin The Reliquary of Tyr)" },
                    { indent = 1, text = "|cffffffffThe Shaper's Terrace|r (Lv 55-60, 6 quests: 3 Alliance, 3 Horde)" },
                    { indent = 1, text = "|cffffffffThe Hall of Thanes|r (Lv 13-18) & |cffffffffRuins of Lordaeron|r (Lv 15-22): refined Old Ironforge Incursion (96393) giver/coordinates (Earthseer Farsen · Dun Morogh (64.9, 58.5)), The Wrath of Rath'mael (92422) alternate prereq (356/99156), and The New Plague (95216) full A Recipe For Death chain (447 -> 450 -> 451)." },
                    { indent = 0, text = "|cffffffffForever Dungeons Enabled by Default & Counted in Progress:|r Flipped the |cffffffffForever|r toggle default to |cffffffffON|r (including a one-time migration so existing characters see all 9 Forever dungeons immediately after /reload, while respecting any later manual toggle OFF), included active Forever dungeon quests in the top progress bar and status filter counts when enabled, and added [Map] / TomTom /way support for |cffffffffRiverglades|r (2548), |cffffffffMount Hyjal|r (2482), and |cffffffffZephras Isle|r (2521)." },
                },
            },
        },
    },
    {
        version = "2.4.9",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey Replay (1.0.54)",
                items = {
                    { indent = 0, text = "|cffffffffExpanded Map Viewport (1092x456, +21% Map Area):|r Reclaimed 76px of vertical height and 8px of horizontal width for the Journey Replay map inside the exact 16:9 (1120x630) window by condensing all three surrounding chrome bars into single streamlined rows:" },
                    { indent = 1, text = "|cffffffffSingle-Row Top Header (34px):|r Moved event/XY sample coverage up beside JOURNEY REPLAY, shifted the zoom hint left, and aligned all 7 map/settings controls (Follow Player, Fit Map, Heatmap, Hide Map, Map: World, Settings, Close) onto one row (docking the heatmap legend cleanly in the map overlay top-right when enabled)." },
                    { indent = 1, text = "|cffffffffSingle-Line Telemetry Header (88px Flight-Deck Console):|r Combined the active zone name, colored active-event pip + description, elapsed/total played time + level, and gesture hints (or docked dungeon floor controls) onto one clean 24px strip above the full-height 58px |cffffffffLevel Ruler|r + |cffffffffEvents/Rooms/Logins|r + |cffffffffScrubber|r well." },
                    { indent = 1, text = "|cffffffffSingle-Row Bottom Controls:|r Merged Set In, Set Out, Loop View, Clear Loop, Skip AFK, and Skip Instances up onto the main transport row and shifted Fit Timeline and Refresh to the right alongside the compact loop status readout." },
                },
            },
        },
    },
    {
        version = "2.4.8",
        date = "2026-12-21",
        sections = {
            {
                title = "Gatekeeper (0.1.8) & Loremaster (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Inverted Vertical Scrollbar Drag:|r Replaced WoW's native vertical Slider widget in |cffffffffGatekeeper|r (and proactively in |cffffffffLoremaster|r) with a custom 1:1 relative-drag procedural vertical scrollbar. Dragging the scrollbar thumb down now smoothly scrolls down and dragging up scrolls up at all content heights, with full track-click jumping and mouse-wheel support." },
                },
            },
            {
                title = "Loremaster (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffFull Classic & WoW Forever Dungeon Quest Audit:|r Audited all 19 Classic 1-60 dungeons plus WoW Forever custom dungeons against live 1.60.1 server data:" },
                    { indent = 1, text = "|cffffffffMissing Classic Dungeon, Class, Profession & T0.5 Quests Added:|r Added |cffffffffThe Test of Righteousness|r (1654, Paladin) to Blackfathom Deeps, |cffffffffAn Unholy Alliance|r (6522, Horde Small Scroll) to Razorfen Kraul (fixing its swap with 6521 in Razorfen Downs), |cffffffffPower in Uldaman|r (1956, Mage) and |cffffffffRestoring the Necklace|r (2204, Alliance) to Uldaman, |cffffffffThe Green Drake|r (8232, Hunter) and |cffffffffA Better Ingredient|r (9053, Druid) to Sunken Temple (plus optional Alliance breadcrumb 3445), |cffffffffThree Kings of Flame|r (8961, T0.5) to BRD & UBRS, |cffffffffEye of the Emberseer|r (6821, UBRS) and |cffffffffSnakestone of the Shadow Huntress|r (5306, LBRS Blacksmithing) to Blackrock Spire, |cffffffffShards of the Felvine|r (5526) and |cffffffffThe Prison's Bindings|r (7581, Warlock) to Dire Maul East, |cffffffffImp Delivery|r (7629, Warlock) and |cffffffffThe Darkreaver Menace|r (8258, Horde Shaman) to Scholomance, and |cffffffffSweet Serenity|r (5305) & |cffffffffCorruption|r (5307, Blacksmithing) to Stratholme." },
                    { indent = 1, text = "|cffffffffVerified WoW Forever Quests ([Forever]):|r Added live WoW Forever dungeon quests including |cffffffffPast Due|r (96800, Alliance SM Library), |cffffffffDestruction in Deadmines|r (92753), |cffffffffElemental Aid|r (96264, Alliance Shaman RFK), |cffffffffAgamaggan's Blood|r (93604, Shen'dralas RFD), |cffffffffThe Coldbringer's Eye|r (96773 / 97196, RFD), |cffffffffThe Witch Doctor's Head|r / |cffffffffZum'rah's Head|r (96770 / 96775, ZF), |cffffffffRot and Regret|r (93404) & |cffffffffAn'she's Radiance|r (96776, Maraudon), |cffffffffFragment of the Firelands|r (97197, Horde BRD), |cffffffffThe Darkreaver Menace|r (97169, Alliance Shaman Scholo), |cffffffffJustice and Retribution|r (97185, Horde Paladin Scholo), and |cffffffffShen'dralas|r (uiMapID 2652) waypoint support." },
                    { indent = 1, text = "|cffffffffPopulated WoW Forever Custom Dungeons:|r Replaced placeholder data on |cffffffffThe Hall of Thanes|r (5 live quests) and |cffffffffRuins of Lordaeron|r (4 Alliance + 6 Horde live quests) with verified quest IDs, givers, and prerequisites." },
                    { indent = 1, text = "|cffffffffData & Prerequisite Cleanup:|r Added exact per-class filtering and non-circular prerequisites to all |cffffffffT0.5 Lord Valthalak's Amulet|r quests across LBRS, Dire Maul, Scholomance, and Stratholme (fixing Stratholme wing tag to Live), added missing Horde T0.5 prerequisite 8930, made Dire Maul Paladin/Shaman class books (7501/7505) cross-faction for WoW Forever, and corrected minimum level gates on 971, 2904, and 7066." },
                },
            },
        },
    },
    {
        version = "2.4.7",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey Replay (1.0.53)",
                items = {
                    { indent = 0, text = "|cffffffffExact 16:9 Widescreen Journey Replay (1120x630):|r Resized the Journey Replay window from its boxy 820x570 layout to an exact 16:9 widescreen canvas (1084x380 map viewport) with cleanly spaced header, transport, and loop controls." },
                    { indent = 0, text = "|cffffffffFlight-Deck Telemetry & Timeline Scrubber Console:|r Overhauled the Journey telemetry and scrubber bar into a framed SpaceX / Roadster Flight-Deck console card:" },
                    { indent = 1, text = "|cffffffffStructured Telemetry Header:|r Matte header strip with crisp zone readout, live milestone-colored active-event indicator pip, docked multi-floor dungeon controls, and a right-aligned gesture hint (Wheel: Zoom · Shift+Wheel: Pan · Drag: Loop)." },
                    { indent = 1, text = "|cffffffffMulti-Lane Recessed Timeline Well:|r Dedicated top |cffffffffLevel Ruler|r (18px band with unobstructed level numbers, ruler notches, and subtle vertical grid hairlines) cleanly separated from the 22px |cffffffffEvents, Rooms & Logins|r lane below (taller 11px milestone ticks, 4px room markers, and top-aligned cyan login pips with zero overlap)." },
                    { indent = 1, text = "|cffffffffPrecision Scrubber & Playhead Laser:|r Added a live Spec-Theme elapsed progress fill on the scrubber rail, a full-height 2px playhead laser line extending through both the Event Lane and Level Ruler, and a bright top cap bar on active loop ranges - all live-synced with your active |cffffffffSpec Theme|r." },
                    { indent = 0, text = "|cffffffffCurated Default Journey Sound Effects:|r Pre-populated 19 curated Journey Replay event sound assignments out of the box (leaving the remaining 20 event types unassigned). Existing custom setups and explicitly cleared/unassigned sounds are preserved untouched across reloads, and a new |cffffffffDefaults|r button in Journey Settings > Sound Effects... lets you restore the curated set anytime." },
                },
            },
        },
    },
    {
        version = "2.4.6",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.4) & Gatekeeper (0.1.7)",
                items = {
                    { indent = 0, text = "|cffffffffSpacious 16:9 Widescreen Windows (1200x675, Unscaled):|r Resized both |cffffffffLoremaster|r and |cffffffffGatekeeper|r from their previous 4:3 proportions (840x640 / 760x620) to a matching 1200x675 16:9 widescreen layout at native 1.0 scale - giving every dungeon card, quest row, prerequisite chain, and attunement step significantly more real horizontal and vertical room (plus a wider Loremaster search bar and recalibrated row wrapping)." },
                    { indent = 0, text = "|cffffffffAlways-Visible X/Y Acquired Subtext (Loremaster):|r Updated dungeon card subtext, the top telemetry bar, and /lm status to always display |cffffffff<acquired>/<remaining> Acquired|r (e.g. 0/6 Completed · 0/6 Acquired, 1/7 Completed · 0/6 Acquired, or 0/7 Completed · 6/7 Acquired - 1 In Progress, where remaining = total - completed)." },
                },
            },
        },
    },
    {
        version = "2.4.5",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey Replay (1.0.52)",
                items = {
                    { indent = 0, text = "|cffffffffJourney Events & Timeline Sub-Setting Window (Journey Settings > Events & Timeline...):|r Replaced the piecemeal Journey Settings toggles with a dedicated Flight Deck drawer controlling every Journey milestone and play-bar mark in one place:" },
                    { indent = 1, text = "|cffffffffPer-Event Animated & Timeline Bar Toggles (All 39 Milestones):|r Independently toggle |cffffffffAnimated|r (floating map popups during replay) and |cffffffffTimeline Bar|r (colored scrubber ticks - including the cyan |cffffffffLogin|r markers) for every milestone type, listed in your Milestone Settings order with live search and bulk Anim: All / Off and Bar: All / Off buttons." },
                    { indent = 1, text = "|cffffffffTimeline Extras:|r Toggle |cffffffffLevel Ticks|r and |cffffffffRoom Ticks|r right at the top of the same drawer." },
                    { indent = 1, text = "|cffffffffExisting Settings Preserved:|r Automatically migrates your saved Vendor Sales, Repairs, Spec Switch, Trades & Skills, and Level Ticks preferences while keeping all |cffffffffMap Pin Events|r and |cffffffffSound Effects|r settings intact." },
                },
            },
        },
    },
    {
        version = "2.4.4",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.3)",
                items = {
                    { indent = 0, text = "|cffffffffCleaner Dungeon Subtext & Summary Wording:|r Updated dungeon card subtext, the top telemetry bar, and /lm status chat output to replace \"on quest\" phrasing with |cffffffffX/Y Completed · N Acquired|r (or |cffffffffX/Y Completed · N Acquired - M In Progress|r when any acquired quests have objective progress), where |cffffffffAcquired|r reflects the total quests currently held in your quest log." },
                },
            },
        },
    },
    {
        version = "2.4.3",
        date = "2026-12-21",
        sections = {
            {
                title = "Level Tracker & Journey Replay (1.0.51)",
                items = {
                    { indent = 0, text = "|cffffffffMounted & Dismounted Journey Moments:|r Added |cffffffffMounted|r and |cffffffffDismounted|r as live Journey Moments (recorded on non-taxi mount/dismount transitions without spamming on login, /reload, or loading screens):" },
                    { indent = 1, text = "|cffffffffSorted Directly Below Flight Ended:|r Ordered right below |cffffffffFlight Ended|r across |cffffffffMilestone Settings|r, |cffffffffEndgame|r tracks, |cffffffffJourney Settings > Map Pin Events|r, and |cffffffffJourney Settings > Sound Effects|r." },
                    { indent = 1, text = "|cffffffffSmart Defaults:|r Visible on Journey Replay by default (just like kills and deaths), |cffffffffMap Pin|r defaults to |cffffffffOff|r, and |cffffffffSound Effect|r defaults to |cffffffffOff / Unassigned|r." },
                    { indent = 0, text = "|cffffffffJourney Recovery Moved to Chat Commands:|r Removed the |cffffffffRecover Older History|r and |cffffffffClear Estimates|r buttons from the |cffffffffJourney Settings|r panel (tightening the settings drawer layout) and moved them to /amxlt chat commands:" },
                    { indent = 1, text = "/amxlt recover - recovers older timed history ranges and refreshes Journey Replay if open." },
                    { indent = 1, text = "/amxlt clearestimates (or /amxlt clear-estimates) - clears recovered estimates while leaving measured recordings untouched." },
                    { indent = 1, text = "/amxlt help - lists available Level Tracker chat commands." },
                },
            },
        },
    },
    {
        version = "2.4.2",
        date = "2026-12-21",
        sections = {
            {
                title = "Loremaster (0.1.2)",
                items = {
                    { indent = 0, text = "|cffffffffSKIPPED Status for Bypassed Optional Breadcrumbs:|r Optional/breadcrumb prerequisite quests that were not completed now display a muted |cffffffffSKIPPED|r badge instead of NOT ACQUIRED whenever a later step in the chain or the main dungeon quest is already acquired or completed." },
                },
            },
        },
    },
    {
        version = "2.4.1",
        date = "2026-12-21",
        sections = {
            {
                title = "ArchmageX Hub (2.4.1)",
                items = {
                    { indent = 0, text = "|cffffffffOrganized 3x2 Core Bay Columns:|r Grouped the 6 Core modules into logical columns in /amx:" },
                    { indent = 1, text = "|cffffffffLeft Column:|r |cffffffffLoremaster|r (top) & |cffffffffGatekeeper|r (bottom)." },
                    { indent = 1, text = "|cffffffffCenter Column:|r |cffffffffLevel Tracker|r (top) & |cffffffffPersonal Stats|r (bottom)." },
                    { indent = 1, text = "|cffffffffRight Column:|r |cffffffffError Collector|r (top) & |cffffffffSettings Sync|r (bottom)." },
                },
            },
            {
                title = "Loremaster (0.1.1)",
                items = {
                    { indent = 0, text = "|cffffffffClickable Map & TomTom Waypoints ([Map]):|r Every quest and prerequisite giver location line is now clickable:" },
                    { indent = 1, text = "|cffffffffLeft-Click|r opens the World Map directly to that zone (out of combat) and drops a live |cffffffffTomTom|r waypoint + crazy arrow (and native Blizzard map pin when supported). Inside-dungeon quests fall back cleanly to their dungeon entrance coordinates." },
                    { indent = 1, text = "|cffffffffRight-Click / Shift-Click|r (or clicking during combat) opens a sleek Flight Deck |cffffffffWaypoint Popup|r with a pre-selected, copyable /way TomTom command and an |cffffffffOpen Map & Waypoint|r button." },
                    { indent = 0, text = "|cffffffffFull \"Prerequisite(s)\" Wording:|r Replaced abbreviated \"Prereq\" / \"Prereqs\" labels throughout Loremaster with \"Prerequisite\" / \"Prerequisites\"." },
                },
            },
        },
    },
    {
        version = "2.4.0",
        date = "2026-12-21",
        sections = {
            {
                title = "New Core Module: Loremaster (0.1.0)",
                items = {
                    { indent = 0, text = "|cffffffffDungeon Quest & Prerequisite Tracker (/loremaster / /lm):|r Added |cffffffffLoremaster|r to the ArchmageX Core Suite - modeled after Gatekeeper in the SpaceX / Tesla Roadster Flight Deck style." },
                    { indent = 1, text = "|cffffffffAll 19 Classic 1-60 Dungeons + WoW Forever Toggle:|r Expandable dungeon cards ordered by level range (with multi-wing dungeons like Scarlet Monastery, Maraudon, Blackrock Spire, Dire Maul, and Stratholme grouped under one card with wing tags), including half-inside / half-outside quests (such as Maraudon's The Pariah's Instructions) marked [In/Out] and dropped-item quests marked [Drop]." },
                    { indent = 1, text = "|cffffffffIndented Prerequisite Lead-Up Sub-Sub-Lists:|r Every dungeon quest with prerequisite chains shows its full lead-up sequence indented directly underneath - complete with giver NPC, zone, coordinates, and live per-step status so you know where to start and what is available." },
                    { indent = 1, text = "|cffffffffLive 4-State Progress Detection:|r Tracks |cffffffffNot Acquired|r (with available / prereq-needed / level hints), |cffffffffOn Quest|r (in quest log with 0 progress), |cffffffffIn Progress|r (>0 objective progress or ready to turn in), and |cffffffffCompleted|r per character in LoremasterDB." },
                    { indent = 1, text = "|cffffffffSmart Character Filtering & Search:|r Automatically filters to your active character's faction and class, with live search (dungeon, quest, NPC, or prereq), status filter pills (All, Not Acquired, Active, Completed), and optional toggles for |cffffffffProfessions|r, |cffffffffT0.5 / Epic|r, and |cffffffffWoW Forever|r custom dungeons." },
                },
            },
            {
                title = "ArchmageX Hub (2.4.0)",
                items = {
                    { indent = 0, text = "|cffffffffBalanced 3x2 Core Bay:|r Updated /amx to arrange all 6 Core modules into two balanced 3-card rows with adaptive left-rail sizing so all category navigation buttons remain visible without clipping." },
                },
            },
        },
    },
    {
        version = "2.3.9",
        date = "2026-12-19",
        sections = {
            {
                title = "Level Tracker & Journey Replay (1.0.50)",
                items = {
                    { indent = 0, text = "|cffffffffJourney Replay Sound Effects (Journey Settings > Sound Effects...):|r Added a dedicated Flight Deck sub-setting menu for assigning custom in-game sound effects to any of the 37 Journey event types individually - |cffffffffall defaulting to off/unassigned|r." },
                    { indent = 1, text = "|cffffffffPer-Event Volume Slider & One-Click Unassign:|r Each assigned event includes a 0%-100% volume slider (powered by WoW Forever 1.60.1's native C_Sound.PlaySound volume override) with live audio preview, one-click |cffffffffTest|r and |cffffffffUnassign|r buttons, |cffffffffClear All|r, and a Master / SFX / Dialog channel selector." },
                    { indent = 1, text = "|cffffffffSearchable Client Sound Library:|r Dynamically indexes every named SOUNDKIT constant in your live client (plus categorized CooldownViewerSoundData alert sounds if present) with multi-word search, click-to-preview, and a |cffffffffCustom SoundKit ID|r input for any numeric ID." },
                    { indent = 1, text = "|cffffffffNatural Playback Only:|r Sounds fire strictly during natural Journey Replay playback (muted while scrubbing, clicking the timeline or < Event / Event > step buttons, and never during live gameplay), with built-in burst throttling for high-speed replays." },
                },
            },
        },
    },
    {
        version = "2.3.8",
        date = "2026-12-19",
        sections = {
            {
                title = "Paladin HUD (0.1.6)",
                items = {
                    { indent = 0, text = "|cffffffffVisibility Fade-In & Fade-Out (0.20s Default, 0 = Instant):|r Added smooth, combat-safe fade-in and fade-out transitions whenever Paladin HUD visibility changes (Auto-Hide Out of Combat, Show Only When Seal or CD Active, Preview Mode, and fullscreen World Map), with independent |cffffffffFade-In Time|r and |cffffffffFade-Out Time|r steppers in /phud Settings (plus /phud fadein <0-2> and /phud fadeout <0-2>, synced across characters via Settings Sync). Setting either timer to 0 switches that transition to |cffffffffInstant|r." },
                },
            },
        },
    },
    {
        version = "2.3.7",
        date = "2026-12-18",
        sections = {
            {
                title = "Roll Manager (0.1.12)",
                items = {
                    { indent = 0, text = "|cffffffffCombat-Safe Shift-Click Item Linking:|r Fixed an issue where Shift-clicking an item icon in the Main Window or Mini Roller during combat could taint Blizzard's chat input box and trigger [ADDON_ACTION_BLOCKED] ArchmageX -> SendChatMessage() when sending chat. Shift-click linking now prefers ChatFrameUtil.InsertLink (with ChatEdit_InsertLink fallback) out of combat and safely blocks link insertion with a local chat notice while in combat." },
                },
            },
        },
    },
    {
        version = "2.3.6",
        date = "2026-12-17",
        sections = {
            {
                title = "Paladin HUD (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffHorizontal Mode (Default Off):|r Added |cffffffffHorizontal Mode (Seal on Left)|r in /phud Settings, rotating the entire HUD horizontally with the Active Seal Bay on the left and the Cooldown Well extending to the right while obeying all other layout, push/stack, slot count, scaling, visibility, and map-hiding settings." },
                    { indent = 0, text = "|cffffffffAlways Show Selected Spells (A-Z, Default Off):|r Added an alternate display mode for both vertical and horizontal orientations that keeps all selected spells visible in alphabetical order even when off cooldown (muting icons while on cooldown and lighting them back up when ready)." },
                    { indent = 0, text = "|cffffffffSubtle Ready-to-Cast Glow (Default Off):|r Added an optional sub-setting under Always Show Selected Spells that adds a soft, breathing Spec-Theme-synced Flight Deck rim glow around ready-to-cast spells." },
                },
            },
        },
    },
    {
        version = "2.3.5",
        date = "2026-12-17",
        sections = {
            {
                title = "Roll Manager (0.1.11)",
                items = {
                    { indent = 0, text = "|cffffffffAutoGreed Rules (/rm autogreed / /rm ag):|r Added an |cffffffffAutoGreed...|r button in Roll Manager Settings opening an identical 980x696 Flight Deck sub-settings window mirroring |cffffffffAutopass|r - with every rule defaulting |cffffffffOFF|r (per-rarity toggles, per-character BoP & BoE Armor Type, Weapon Type, and Crafting Recipe matrices, plus Crafting Items, Junk, Food, Water, and Low Level Equippable Items)." },
                    { indent = 1, text = "|cffffffffOverrides Autopass on Conflict:|r Whenever an item matches both an enabled AutoGreed rule and an enabled Autopass rule, |cffffffffAutoGreed wins|r and rolls |cffffffffGreed|r immediately (printing a loud [Roll Manager AUTO-GREED] chat alert with the clickable item link and triggering rule, skipping the Mini Roller, and logging Greed in the Full window and Roll History). Non-conflicting items or disabled AutoGreed rules continue falling through to Autopass or normal manual rolling." },
                },
            },
        },
    },
    {
        version = "2.3.4",
        date = "2026-12-17",
        sections = {
            {
                title = "Paladin HUD (0.1.4)",
                items = {
                    { indent = 0, text = "|cffffffffCombat-Entry Visibility Fix:|r Fixed an issue where |cffffffffShow Only When Seal or CD Active|r could momentarily hide an already-visible HUD when entering combat until a spell was cast. Paladin HUD now tracks active Seal auraInstanceIDs across combat lockdown (via GetUnitAuraInstanceIDs, GetAuraDuration, and UNIT_AURA removal updates), never lets restricted combat aura scans clear an active Seal, and hardens combat cooldown checks." },
                },
            },
        },
    },
    {
        version = "2.3.3",
        date = "2026-12-17",
        sections = {
            {
                title = "Paladin HUD (0.1.3)",
                items = {
                    { indent = 0, text = "|cffffffffShow Only When Seal or CD Active (Default Off, Overrides Combat Visibility):|r Added a |cffffffffShow Only When Seal or CD Active|r toggle in /phud Settings (HUD Layout & Stack Order). When enabled, it overrides |cffffffffAuto-Hide Out of Combat|r so the HUD stays visible whenever at least one Paladin Seal or tracked spell cooldown is active (in or out of combat) and hides cleanly when neither is present (|cffffffffPreview Mode|r still keeps it visible for positioning)." },
                },
            },
        },
    },
    {
        version = "2.3.2",
        date = "2026-12-17",
        sections = {
            {
                title = "Paladin HUD (0.1.2)",
                items = {
                    { indent = 0, text = "|cffffffffRedesigned Module Icon:|r Replaced the Paladin HUD icon with a new vertical Seal & Cooldown HUD emblem matching the unified ArchmageX obsidian, gunmetal, crimson red, and arcane violet-magenta palette." },
                },
            },
        },
    },
    {
        version = "2.3.1",
        date = "2026-12-17",
        sections = {
            {
                title = "Paladin HUD (0.1.1)",
                items = {
                    { indent = 0, text = "|cffffffffAuto-Hide Out of Combat (Default Off):|r Added an |cffffffffAuto-Hide Out of Combat|r toggle in /phud Settings (HUD Layout & Stack Order). When enabled, the vertical Paladin HUD hides cleanly out of combat and reappears immediately upon entering combat (while |cffffffffPreview Mode|r temporarily keeps it visible out of combat for positioning and testing)." },
                },
            },
        },
    },
    {
        version = "2.3.0",
        date = "2026-12-17",
        sections = {
            {
                title = "New Module: Paladin HUD (0.1.0)",
                items = {
                    { indent = 0, text = "|cffffffffVertical Active Seal & Stacking Cooldown HUD (/phud):|r Added a subtle SpaceX / Tesla Roadster Flight Deck vertical bar for Paladins with live |cffffffffSpec Theme|r sync." },
                    { indent = 1, text = "|cffffffffActive Seal Bay (Top Subframe):|r Automatically displays whichever Paladin Seal is currently active (including |cffffffffSeal of Fury|r, |cffffffffSeal of Righteousness|r, |cffffffffSeal of Command|r, |cffffffffSeal of the Crusader|r, |cffffffffSeal of Justice|r, |cffffffffSeal of Light|r, |cffffffffSeal of Wisdom|r, |cffffffffSeal of Martyrdom|r, and any Seal learned in your spellbook) with a ticking duration countdown, returning to blank when the Seal expires or is consumed by Judgement." },
                    { indent = 1, text = "|cffffffffDynamic Cooldown Stack (Bottom Subframe):|r Holds up to |cffffffff5|r spells by default (3-10 configurable) for the Paladin spells you choose in the searchable |cffffffffSpell Selection|r console (/phud)." },
                    { indent = 1, text = "|cffffffffCustomizable Stack & Push Order:|r Defaults to newest casts appearing at the top and pushing older cooldowns downward, with independent toggles for |cffffffffStart at Bottom|r (anchor at bottom and push upward) and |cffffffffStack Downward / Upward (Keep First in Place)|r (keep older cooldowns anchored while newer casts stack outward)." },
                    { indent = 1, text = "|cffffffffPositioning, Scaling & Map Safety:|r Movable anywhere (click-through when locked), scalable from 50% to 200%, includes live |cffffffffPreview Mode|r with |cffffffffSimulate Cast|r, and automatically hides behind the fullscreen World Map and returns when the map closes." },
                },
            },
        },
    },
    {
        version = "2.2.19",
        date = "2026-12-14",
        sections = {
            {
                title = "ArchmageX Hub",
                items = {
                    { indent = 0, text = "|cffffffffTop-Right Patch Notes Button & Viewer (/amx notes):|r Added a square |cffffffffPatch Notes|r icon button directly to the left of the module count badge in the top-right header of /amx (also accessible via /amx notes, /amx patchnotes, or /amx changelog)." },
                    { indent = 1, text = "Displays every ArchmageX release from |cffffffffv2.0.0|r through the latest version in a two-pane Flight Deck viewer with an |cffffffffAll Releases|r feed on the right, a clickable version rail on the left to jump to any single release, live |cffffffffSpec Theme|r sync, and Escape-to-close support." },
                },
            },
        },
    },
    {
        version = "2.2.18",
        date = "2026-12-14",
        sections = {
            {
                title = "Level Tracker & Journey Replay (1.0.49)",
                items = {
                    { indent = 0, text = "|cffffffffNon-XP, Grey & Level-60 Mob Kills in Journey Replay:|r Added |cffffffffRegular Mob Kill (No XP)|r so grey/trivial mobs and level-60 regular mob kills now appear in Journey Replay (with their 3D creature portraits and kill badges), |cffffffffMap Pin Events|r, |cffffffffMilestone Settings|r, and |cffffffffLevel 60 Endgame|r tracks." },
                    { indent = 1, text = "|cffffffffRetroactive Recovery:|r Automatically recovers past non-XP kills already saved in your character's eventHistory archive (such as grey questing mobs or level-60 dungeon trash) without modifying saved data or duplicating XP/rare/boss kills." },
                    { indent = 1, text = "|cffffffffLive Recording Going Forward:|r Records solo, pet, and party-assisted non-XP regular mob kills directly via PARTY_KILL (excluding critters and keeping XP charts strictly XP-only)." },
                },
            },
        },
    },
    {
        version = "2.2.17",
        date = "2026-12-10",
        sections = {
            {
                title = "Roll Manager (0.1.10)",
                items = {
                    { indent = 0, text = "|cffffffffAuto-Pass by Crafting Recipes (BoP & BoE, Per-Character):|r Added a dedicated |cffffffffAuto-Pass by Crafting Recipes - BoP & BoE|r section to /rm autopass covering all 8 Classic crafting tradeskills (|cffffffffAlchemy|r, |cffffffffBlacksmithing|r, |cffffffffCooking|r, |cffffffffEnchanting|r, |cffffffffEngineering|r, |cffffffffFirst Aid|r, |cffffffffLeatherworking|r, and |cffffffffTailoring|r) with individual [BoP] and [BoE] toggles (all default OFF)." },
                    { indent = 1, text = "Click any tradeskill label (such as |cffffffffTailoring Recipes|r) to toggle both BoP and BoE at once, or toggle [BoP] and [BoE] independently per character." },
                    { indent = 1, text = "Class skill books (such as Tome of Arcane Brilliance) are always excluded; crafting recipes also show grey [<Tradeskill>] bracket tags on roll cards and report the triggering recipe rule (e.g. (Rule: Tailoring Recipes BoP)) in loud [Roll Manager AUTO-PASS] chat alerts." },
                },
            },
        },
    },
    {
        version = "2.2.16",
        date = "2026-12-10",
        sections = {
            {
                title = "Roll Manager (0.1.9)",
                items = {
                    { indent = 0, text = "|cffffffffSeparate BoP & BoE Rows for Armor and Weapon Autopass:|r Subdivided every Armor type (|cffffffffCloth|r, |cffffffffLeather|r, |cffffffffMail|r, |cffffffffPlate|r, |cffffffffShields|r) and all 15 Classic Weapon types in /rm autopass into independent |cffffffffBoP|r and |cffffffffBoE|r rows across |cffffffffCommon|r, |cffffffffUncommon|r, |cffffffffRare|r, |cffffffffEpic|r, and |cffffffffLegendary|r (saved per character) - so you can auto-pass unusable BoP drops while still rolling on valuable BoE items for the Auction House." },
                    { indent = 1, text = "Click a |cffffffffBoP|r or |cffffffffBoE|r mini-badge to toggle all 5 rarities on that bind row, or click the armor/weapon type name to toggle all 10 BoP + BoE rarities at once." },
                    { indent = 1, text = "Loud [Roll Manager AUTO-PASS] chat alerts now indicate whether the BoP or BoE rule fired (e.g. (Rule: Plate BoP (Rare))), and existing v2.2.14 / v2.2.13 armor and weapon settings migrate cleanly." },
                },
            },
        },
    },
    {
        version = "2.2.15",
        date = "2026-12-10",
        sections = {
            {
                title = "Roll Manager (0.1.8)",
                items = {
                    { indent = 0, text = "|cffffffffLoud Auto-Pass Chat Alerts with Item Link:|r Whenever Autopass automatically passes on a loot roll, Roll Manager now prints a high-visibility [Roll Manager AUTO-PASS] message to your chat box with the clickable item hyperlink (so you can inspect exactly what was passed), its [Armor / Weapon Type] tag, and the rule that triggered it (e.g. (Rule: 1H Swords (Uncommon)))." },
                },
            },
        },
    },
    {
        version = "2.2.14",
        date = "2026-12-10",
        sections = {
            {
                title = "Roll Manager (0.1.7)",
                items = {
                    { indent = 0, text = "|cffffffff[Armor / Weapon Type] Tags on Roll Cards:|r Added a grey [Type] tag (matching the roll-tally text color, e.g. [Leather], [Cloth], [Plate], [Cloak], [Shield], [1H Sword], [2H Axe], [Dagger]) right next to the item name on both the |cffffffffMini Roller|r and |cffffffffFull Roll View|r, automatically clamping long item names so the tag and countdown timer never collide." },
                    { indent = 0, text = "|cffffffffPer-Character Armor Type x Rarity & Weapon Type x Rarity Autopass Matrices:|r Upgraded /rm autopass to a zero-scroll 2-column Flight Deck console featuring per-character |cffffffffCommon / Uncommon / Rare / Epic / Legendary|r rarity toggles for every Armor type (|cffffffffCloth|r, |cffffffffLeather|r, |cffffffffMail|r, |cffffffffPlate|r, |cffffffffShields|r) and all 15 Classic Weapon types (|cffffffff1H/2H Axes|r, |cffffffff1H/2H Maces|r, |cffffffff1H/2H Swords|r, |cffffffffDaggers|r, |cffffffffFist Weapons|r, |cffffffffPolearms|r, |cffffffffStaves|r, |cffffffffBows|r, |cffffffffCrossbows|r, |cffffffffGuns|r, |cffffffffWands|r, |cffffffffThrown|r)." },
                    { indent = 1, text = "Click any armor or weapon type label to toggle all 5 rarities on or off at once." },
                    { indent = 1, text = "Existing v2.2.13 per-character armor auto-pass selections migrate cleanly; Cloaks remain excluded from Cloth auto-pass and crafting Trade Goods are never affected." },
                },
            },
        },
    },
    {
        version = "2.2.13",
        date = "2026-12-10",
        sections = {
            {
                title = "Roll Manager (0.1.6)",
                items = {
                    { indent = 0, text = "|cffffffffAuto-Pass by Armor Type (Per-Character, Default OFF):|r Added |cffffffffCloth|r, |cffffffffLeather|r, |cffffffffMail|r, and |cffffffffPlate|r toggles in /rm autopass under |cffffffffAuto-Pass by Armor Type|r." },
                    { indent = 1, text = "Saved per character so alts of different armor classes keep their own rules." },
                    { indent = 1, text = "Overrides rarity OFF settings, sends PASS immediately, keeps auto-passed armor off the Mini Roller, and logs Pass in Full view and Roll History." },
                    { indent = 1, text = "Always excludes Cloaks from Cloth auto-pass and never affects Shields or crafting Trade Goods (such as Runecloth or Rugged Leather)." },
                },
            },
        },
    },
    {
        version = "2.2.12",
        date = "2026-12-08",
        sections = {
            {
                title = "Roll Manager (0.1.5)",
                items = {
                    { indent = 0, text = "|cffffffffSkip BoP Confirmation Prompts (Default OFF):|r Added a clear |cffffffffSkip BoP Confirmation Prompts|r toggle in /rm settings (under |cffffffffPopup & Automation|r, off by default) that automatically confirms Bind on Pickup loot rolls, disenchant rolls, and direct BoP loot pickups while dismissing Blizzard's confirmation popup without affecting unrelated dialogs or BoE equip prompts." },
                },
            },
        },
    },
    {
        version = "2.2.11",
        date = "2026-12-08",
        sections = {
            {
                title = "Power Cast Bar (0.1.70)",
                items = {
                    { indent = 0, text = "|cffffffffProper Icons for Crafting, Professions, Interact Prompts & Spec Switching:|r Fixed non-spell casts displaying generic placeholder icons (such as the blue-purple 136243 tradeskill icon on recipes like |cffffffffHeavy Linen Bandage|r, Temp, or ?) on both the live cast bar and |cffffffffCast Layout History|r:" },
                    { indent = 1, text = "|cffffffffTrade Skills & Crafting:|r Automatically resolves the crafted item or recipe icon (with Smelting, Enchanting, and profession icon fallbacks even when the crafting window is closed)." },
                    { indent = 1, text = "|cffffffffDual Spec Switching:|r Displays the icon of the talent specialization you are switching into." },
                    { indent = 1, text = "|cffffffffProfessions, Gathering, Mounts, Items & World Interactions:|r Displays matching native WoW icons for Mining, Herbalism, Skinning, Fishing, Pick Lock, Disenchant, Opening, Reading, Digging, Breaking, Repairing, mounts, and usable items, while leaving all regular spells untouched." },
                },
            },
        },
    },
    {
        version = "2.2.10",
        date = "2026-12-08",
        sections = {
            {
                title = "Power Cast Bar (0.1.69)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Floating Red Interrupt Glow on Cancelled Spells:|r Fixed Blizzard's stock PlayerCastingBarFrame red interrupt failure glow bleeding through above Power Cast Bar when a spell is cancelled or interrupted. Stock castbar suppression now recursively mutes nested regions, clears ignoreParentAlpha while suppressed (restoring it cleanly in Edit Mode or when disabled), hides transient stock glow/flash textures, and stops visual-only stock glow animations - keeping Edit Mode and combat action bars completely taint-free." },
                },
            },
        },
    },
    {
        version = "2.2.9",
        date = "2026-12-08",
        sections = {
            {
                title = "Power Cast Bar (0.1.68)",
                items = {
                    { indent = 0, text = "|cffffffffBlizzard Bar Texture Toggle:|r Added an optional |cffffffffBlizzard bar texture|r toggle (default |cffffffffOFF|r) in /pcb Settings that applies Blizzard's default swirling cast bar fill texture (ui-castingbar-filling-standard), desaturated and tinted cleanly by your active Power Cast Bar color rules (Custom Color, Match specialization color, Match spell color, Match global color on centered spells, and fail/interrupt flash)." },
                    { indent = 0, text = "|cffffffffBlizzard End Glow Toggle:|r Added an independent |cffffffffBlizzard end glow|r toggle (default |cffffffffOFF|r) in /pcb Settings that adds a luminous additive trailing bloom and Blizzard UI-CastingBar-Spark flare along the leading edge of the cast bar across timed casts, preview, completed cast linger, and restricted combat timer bars. Both toggles sync across characters via Settings Sync." },
                },
            },
            {
                title = "Rogue Plate Points (0.1.13)",
                items = {
                    { indent = 0, text = "|cffffffffBlizzard Bar Texture & End Glow on Energy Bar:|r Added independent |cffffffffBlizzard Bar Texture|r (/rpp energytexture) and |cffffffffBlizzard End Glow|r (/rpp energyglow) toggles (both default |cffffffffOFF|r) in /amx -> |cffffffffRogue Plate Points|r -> |cffffffffEnergy Bar Settings|r." },
                    { indent = 0, text = "|cffffffffColor-Accurate & Rounded/Square Safe:|r When |cffffffffEnergy Yellow|r is selected, Blizzard's cast bar texture keeps its authentic golden-yellow look; when |cffffffffRed|r or |cffffffffGunmetal|r is selected, it desaturates and tints cleanly. Both the texture and additive end glow work across |cffffffffRounded|r (circle-masked stadium ends) and |cffffffffSquare|r bar shapes, stay 100% secret-value safe in combat and instances, and sync via Settings Sync." },
                },
            },
        },
    },
    {
        version = "2.2.8",
        date = "2026-12-08",
        sections = {
            {
                title = "Rogue Plate Points (0.1.12)",
                items = {
                    { indent = 0, text = "|cffffffffOptional Energy Bar Underneath Combo Points:|r Added a toggleable Energy Bar (default |cffffffffOFF|r) beneath your target nameplate combo points, accessible via /amx -> |cffffffffRogue Plate Points|r -> |cffffffffEnergy Bar Settings|r (or /rpp energybar / /rpp energy on|off)." },
                    { indent = 0, text = "|cffffffffAutomatic Upward Offset, Gap & Vertical Position:|r Enabling the Energy Bar automatically shifts your combo points upward by the bar's height plus gap. Customize |cffffffffGap to Combo Points|r (0-60, default 4) and |cffffffffVertical Position / Offset|r (-150 to 300, default 0) to move the energy bar up or down while pushing the combo points along with it obeying the gap." },
                    { indent = 0, text = "|cffffffffRounded or Squared Shape & Dynamic Width Matching:|r Toggle between |cffffffffRounded|r pill (default) and |cffffffffSquare|r shapes, keep |cffffffffMatch Combo Points Width|r (default |cffffffffON|r) so both ends align flush with the outermost combo points as pip size or gap changes, or turn it off to set a |cffffffffManual Bar Width|r (20-400). Includes customizable |cffffffffBar Height|r (2-30, default 10) and |cffffffffEnergy Yellow|r (default), |cffffffffRed|r, or |cffffffffGunmetal|r colors." },
                    { indent = 0, text = "|cffffffffCombat & Plater Safe:|r Uses native StatusBar rendering compatible with restricted combat values, shares Border Thickness and Inactive Fill with combo points, inherits Plater and Blizzard nameplate scaling/visibility, previews at 75% energy during /rpp test, and syncs across characters via Settings Sync." },
                },
            },
        },
    },
    {
        version = "2.2.7",
        date = "2026-12-08",
        sections = {
            {
                title = "Owned Items (0.9.19)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Wide-Thumb Scrollbar Dragging:|r Replaced WoW's native Slider widget in Owned Items' horizontal and vertical scrollbars with a custom procedural relative-drag scrollbar (Frame track + draggable Button thumb). Grabbing anywhere on the horizontal or vertical scrollbar thumb now tracks 1:1 with your mouse cursor without jumping or moving in the opposite direction." },
                },
            },
        },
    },
    {
        version = "2.2.6",
        date = "2026-12-08",
        sections = {
            {
                title = "Owned Items (0.9.18)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Inverted Horizontal Scrollbar:|r Fixed the bottom horizontal scrollbar in the Owned Items inventory window moving in the opposite direction - dragging the thumb right now scrolls right to reveal additional character columns, and dragging left scrolls left. Also added horizontal mouse-wheel scrolling over the bottom scrollbar (and Shift + mouse wheel over the item table)." },
                    { indent = 0, text = "|cffffffffManage Characters & Delete Confirmation Dialog:|r Added a |cffffffffCharacters|r button in the Owned Items toolbar (and |cffffffffManage Characters|r in /amx Settings) to view all saved character snapshots and delete snapshots for characters you have deleted in WoW, complete with a |cffffffffConfirm Removal|r dialog. The currently logged-in character is always protected from deletion." },
                },
            },
        },
    },
    {
        version = "2.2.5",
        date = "2026-12-08",
        sections = {
            {
                title = "ArchmageX Hub & Owned Items (0.9.17)",
                items = {
                    { indent = 0, text = "|cffffffffDirect Inventory Open from Hub Card:|r Clicking the |cffffffffOwned Items|r card in /amx now opens the |cffffffffOwned Items|r inventory browser window directly (bringing it to the front if already open), while the |cffffffffSettings|r button on the card opens Owned Items Settings." },
                },
            },
        },
    },
    {
        version = "2.2.4",
        date = "2026-12-08",
        sections = {
            {
                title = "Profession Tooltip Info (0.1.2)",
                items = {
                    { indent = 0, text = "|cffffffffArchmageX Suite Icon & Palette Match:|r Regenerated the |cffffffffProfession Tooltip Info|r module icon (Icon.tga) to match the unified ArchmageX palette - matte obsidian background, flush beveled gunmetal-silver square border, dark forged carbon-steel pickaxe & crafting gear with Roadster crimson red rune seams, and a luminous arcane magenta-violet crystal herb leaf - and aligned the /pti chat prefix color with the suite." },
                },
            },
        },
    },
    {
        version = "2.2.3",
        date = "2026-12-08",
        sections = {
            {
                title = "Profession Tooltip Info (0.1.1)",
                items = {
                    { indent = 0, text = "|cffffffffShow Current Skill Level ((10/65)):|r Added a new default-ON |cffffffffShow current skill level|r toggle in /amx -> |cffffffffProfession Tooltip Info|r (/pti) so red trade skill lines display your current effective skill alongside the minimum requirement (e.g., Mining (10/65), Herbalism (65/70) including positive gear/enchant/racial bonuses, Locked (25/70))." },
                    { indent = 0, text = "|cffffffffLive Updates & Clean Fallbacks:|r Refreshes automatically on skill-ups and equipment changes, falls back cleanly to (required) when toggled off or when your skill already meets the minimum (such as a wrong profession specialization), and syncs across characters via Settings Sync." },
                },
            },
        },
    },
    {
        version = "2.2.2",
        date = "2026-12-08",
        sections = {
            {
                title = "Power Cast Bar (0.1.67)",
                items = {
                    { indent = 0, text = "|cffffffffMatch Global Color on Centered Spells:|r Updated the centered-spell color toggle in /pcb Settings to |cffffffffMatch global color on centered spells|r so centered utility casts (Hearthstone, mounting, gathering, crafting, opening) follow ArchmageX's global theme color - using your active Spec Theme color when Spec Theme is enabled, and default Roadster Red when Spec Theme is disabled. Works alongside both |cffffffffMatch spell color|r and |cffffffffMatch specialization color|r, repaints live when toggling Spec Theme in /amx, and carries over any saved 2.2.1 toggle cleanly." },
                },
            },
        },
    },
    {
        version = "2.2.1",
        date = "2026-12-08",
        sections = {
            {
                title = "Power Cast Bar (0.1.66)",
                items = {
                    { indent = 0, text = "|cffffffffMatch Spec Color on Centered Spells:|r Added a new |cffffffffMatch spec color on centered spells|r toggle in /pcb Settings directly under |cffffffffMatch specialization color|r. It can be turned on alongside |cffffffffMatch spell color|r (or Custom Color) so regular spells keep their spell school colors while centered utility casts (Hearthstone, mounting, gathering, crafting, opening, etc.) use your active specialization or class color." },
                    { indent = 0, text = "|cffffffffSettings Sync & Live Layout Updates:|r Synced via Settings Sync, automatically dimmed without losing its saved value when full |cffffffffMatch specialization color|r is already enabled, and repaints live if you toggle an active cast between normal and centered layout in Cast Layout History." },
                },
            },
        },
    },
    {
        version = "2.2.0",
        date = "2026-12-08",
        sections = {
            {
                title = "New Module: Profession Tooltip Info (0.1.0)",
                items = {
                    { indent = 0, text = "|cffffffffMinimum Skill Suffix on Red Trade Skills (/pti):|r Whenever a tooltip displays a |cffffffffred|r trade skill line without a skill number, |cffffffffProfession Tooltip Info|r appends the minimum required skill level before it turns orange/usable (e.g., Mining -> Mining (65), Herbalism -> Herbalism (70), Skinnable -> Skinnable (50), Locked -> Locked (175)). Non-red lines (orange, yellow, green, grey, white) and lines that already include a (<number>) suffix are left untouched." },
                    { indent = 0, text = "|cffffffffFull Classic Era + WoW Forever Coverage:|r Covers all Classic Era and WoW Forever Mount Hyjal |cffffffffMining|r veins/deposits/lodes (Copper Vein 1 through Heavy Thorium Lode 300 and Obsidian Chunk 305), |cffffffffHerbalism|r nodes (Peacebloom 1 through Black Lotus / Demonsage / Marefoil 300), |cffffffffCorpse Gathering|r (Skinnable, Mining, Herbalism, Engineering via the Classic mob-level formula), |cffffffffLockpicking|r (fixed-level footlockers, lockboxes, junkboxes, and fished locked chests), and |cffffffffEquippable / Usable Item|r profession & specialization requirements (Gnomish/Goblin Engineering 200, Armorsmith/Weaponsmith 200, Master Weapon Smiths 250, Leatherworking specializations 225, and base trade skill requirements at 1)." },
                    { indent = 0, text = "|cffffffffHub Integration:|r Registered in /amx under |cffffffffTools & UI|r with a custom icon and individual category toggles for nodes, corpses, items, and lockpicking." },
                },
            },
        },
    },
    {
        version = "2.1.5",
        date = "2026-12-08",
        sections = {
            {
                title = "Forever Talent Planner (0.2.14)",
                items = {
                    { indent = 0, text = "|cffffffffCentered Calculator / Live Talents Toggle:|r Moved the |cffffffffCalculator|r / |cffffffffLive Talents|r toggle button to the horizontal center of the top bar so it sits cleanly between the Primary/Secondary tabs and Search box on Live Talents and centered in the Calculator header bar." },
                    { indent = 0, text = "|cffffffffSeparate Level Mode Buttons:|r Replaced the |cffffffffUse Max Level|r checkbox on the Calculator header with two separate buttons - |cffffffffUse Current Level|r and |cffffffffUse Max Level|r - matching the |cffffffffCalculator|r / |cffffffffLive Talents|r active/inactive Flight Deck button style and live Spec Theme sync." },
                },
            },
        },
    },
    {
        version = "2.1.4",
        date = "2026-12-08",
        sections = {
            {
                title = "Roll Manager (0.1.4)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Edit Mode & Action Bar Combat Taint:|r Removed all :Hide() calls on Blizzard's bottom-managed GroupLootContainer and GroupLootFrame1-GroupLootFrame4 frames, eliminating ADDON_ACTION_BLOCKED errors on MainActionBar:SetPointBase(), MultiBarBottomLeft:ClearAllPointsBase()/SetPointBase(), and MultiBarBottomRight:ClearAllPointsBase()/SetPointBase() that could cause action bars to disappear in combat. Blizzard roll frames are now suppressed with pure C-side SetAlpha(0) (including direct sub-parts) plus EnableMouse(false) and SetMouseMotionEnabled(false) on roll frames and buttons, restoring cleanly when toggled off." },
                },
            },
            {
                title = "Power Cast Bar (0.1.65)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Edit Mode & Action Bar Combat Taint:|r Removed :Hide(), :Show(), :UpdateShownState(), and :StopInterruptAnims() calls on Blizzard's bottom-managed PlayerCastingBarFrame and OverlayPlayerCastingBarFrame. Stock castbar suppression now uses pure C-side SetAlpha(0) across the frame, its StatusBarTexture, and all direct child regions/frames so native fade/flash animations remain invisible without tainting UIParentBottomManagedFrameContainer or Edit Mode action bar layout, and restores original alphas cleanly when disabled or in Edit Mode." },
                },
            },
        },
    },
    {
        version = "2.1.3",
        date = "2026-12-07",
        sections = {
            {
                title = "Roll Manager (0.1.3)",
                items = {
                    { indent = 0, text = "|cffffffffNewest-on-Top Full Roll View:|r Updated the Full Roll View item list so newest rolls appear at the top and older items populate downward by default (matching Roll History, while the Mini Roller continues presenting oldest/soonest-expiring rolls first)." },
                    { indent = 0, text = "|cffffffffClean Winner Banner Text:|r Removed the unsupported star glyph from resolved WON BY item card banners so they render cleanly in WoW's default font, and updated |cffffffffClear Completed|r to select the newest remaining roll when the selected item is cleared." },
                },
            },
        },
    },
    {
        version = "2.1.2",
        date = "2026-12-07",
        sections = {
            {
                title = "Roll Manager (0.1.2)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Party Roll Tracking & Winner Resolution:|r Stripped Blizzard's [Loot]: / |HlootHistory:...|h[Loot]|h: hyperlink prefixes from CHAT_MSG_LOOT messages and GlobalStrings templates so party Need/Greed/Disenchant selections, numeric roll values, winners, and receives loot fallbacks are recorded live whether the Full window is open or closed." },
                    { indent = 0, text = "|cffffffffWoW Forever Two-Word Character Name Support:|r Reconciled two-word names (such as Tot Nak or Astrid Voss) against first-word UnitName party roster entries with zero duplicate rows, upgraded display labels cleanly, and finalized remaining pending members as Passed once a winner is crowned." },
                    { indent = 0, text = "|cffffffffExpanded C_LootHistory Sync & Diagnostics:|r Added LOOT_HISTORY_UPDATE_ENCOUNTER, GetAllEncounterInfos / GetSortedDropsForEncounter, and Enum.EncounterLootDropRollState mapping, plus a read-only /rm debug diagnostic command." },
                    { indent = 0, text = "|cffffffffFixed Status Badge Glyphs:|r Replaced unsupported Unicode glyphs (✓, ★, ✦) in Party Roll Status rows with crisp FRIZQT__.TTF-native W / N / G / D / X / ? badges." },
                },
            },
        },
    },
    {
        version = "2.1.1",
        date = "2026-12-07",
        sections = {
            {
                title = "Roll Manager (0.1.1)",
                items = {
                    { indent = 0, text = "|cffffffffFixed Hide Blizzard Roll Frames:|r Rebuilt Blizzard roll frame suppression to hook GroupLootContainer, GroupLootFrame1-GroupLootFrame4 (OnShow, Show, and SetAlpha), and Blizzard's GroupLootFrame_OpenNewFrame / GroupLootContainer_AddFrame / GroupLootContainer_Update directly - keeping native Blizzard roll popups hidden and click-through both out of combat and during combat lockdown without tainting UIParent." },
                    { indent = 0, text = "|cffffffffDefault ON:|r Confirmed |cffffffffHide Blizzard Roll Frames|r defaults to |cffffffffON|r on new installs while restoring native Blizzard frames immediately if toggled off in /rm settings." },
                },
            },
        },
    },
    {
        version = "2.1.0",
        date = "2026-12-07",
        sections = {
            {
                title = "New Module: Roll Manager (0.1.0)",
                items = {
                    { indent = 0, text = "|cffffffffPortrait 9:16 Loot Roll HUD (/rm):|r Automatically pops up during active loot rolls in a |cffffffffparty or raid|r (default ON) with an optional toggle for |cffffffffsolo|r play (default OFF), stacked cleanly with normal or compact Active Rolls on top (BoP tucked right beside the item name), Ready-Check Party Roll Status below, a clean History / Clear Completed / Settings bar, and a bottom-right 6-dot corner drag-to-scale grip. |cffffffffHide Completed Items|r and |cffffffffHide Blizzard Roll Frames|r default ON." },
                    { indent = 0, text = "|cffffffffAlways Show Mini Roller (/rm mini):|r |cffffffffAlways Show Mini Roller|r (default ON) and |cffffffffFull Window Out of Combat Only|r (default ON) display a non-stacking single-card Mini Roller in Blizzard's default roll zone with a high-visibility queue badge (1 OF N (+K MORE)), clickable quality pips, optional |cffffffffUse Compact Mini|r (default OFF), separate |cffffffffLock Mini Roller Position|r (default ON), and |cffffffffClose Mini When Full Opens|r (default OFF). Voting or timer expiration immediately advances to the next pending roll and auto-hides when done." },
                    { indent = 0, text = "|cffffffffMis-Click-Proof Action Buttons:|r Generously padded |cffffffffNEED|r, |cffffffffGREED|r, and |cffffffffDisenchant|r buttons on the left with |cffffffffPASS|r isolated on the far right, plus automatic |cffffffffPASS|r on roll timer expiration. |cffffffffDisenchant|r defaults OFF unless the character has Enchanting trained (skill >= 1) while honoring explicit per-character ON/OFF overrides." },
                    { indent = 0, text = "|cffffffffDedicated Autopass Rules (/rm autopass or Autopass... in /rm settings):|r Optional per-rarity auto-pass toggles (Poor through Legendary, all default OFF) plus category/level rules (|cffffffffCrafting Items|r, |cffffffffJunk|r, |cffffffffFood|r, |cffffffffWater|r, and |cffffffffLow Level Equippable Items|r with configurable level gap defaulting to 12 that overrides rarity rules). Auto-passed items skip the Mini Roller and record as |cffffffffPass|r in the Full window and Roll History." },
                    { indent = 0, text = "|cffffffffSession Reset, Unlimited Roll History & Flight Deck Settings (/rm history, /rm settings):|r Current view resets on each new party/raid while completed real rolls archive permanently with search/filter controls and a Clear History confirmation modal; includes 3 independent |cffffffff50%-150%|r scales (Full Window, Mini Roller, Settings & History), live |cffffffffSpec Theme|r sync across all 6 Roll Manager windows, and built-in simulators (/rm test, /rm testmini) that never pollute real history." },
                },
            },
            {
                title = "ArchmageX Hub & Suite Organization",
                items = {
                    { indent = 0, text = "|cffffffffShow Experimental Modules Toggle:|r Added a |cffffffffShow Experimental Modules|r switch (default |cffffffffOFF|r) next to |cffffffffSpec Theme|r in the /amx hub footer; when off, experimental modules and any resulting empty categories (such as |cffffffffUnit Frames & Shields|r) are hidden cleanly from both the left category rail and the main deck." },
                    { indent = 0, text = "|cffffffffCategory, Experimental & Theme Polish:|r Marked |cffffffffBag Upgrade Highlight|r (0.1.11) as Experimental (default OFF for new installs), moved |cffffffffClass Reagents|r into |cffffffffBags & Inventory|r, renamed |cffffffffReagents & Vendors|r to |cffffffffVendors|r, and synced the minimap button tooltip title color to the active |cffffffffSpec Theme|r." },
                },
            },
            {
                title = "Level Tracker (1.0.48)",
                items = {
                    { indent = 0, text = "Unified the Live Popout and Journey Replay corner resize grip glyph to the same 6-dot diagonal pixel staircase used by |cffffffffAngryMobs|r and |cffffffffRoll Manager|r." },
                },
            },
        },
    },
    {
        version = "2.0.0",
        date = "2026-12-07",
        sections = {
            {
                title = "Unified Single-Addon Packaging (ArchmageX 2.0.0)",
                items = {
                    { indent = 0, text = "|cffffffffSingle AddOn List Checkbox:|r Consolidated all 27 ArchmageX suite folders into one unified Interface/AddOns/ArchmageX/ addon so the entire suite is enabled or disabled with a single |cffffffffArchmageX|r checkbox in WoW's AddOn List." },
                    { indent = 0, text = "|cffffffffCleaner AddOn List Presentation:|r Removed the \"ArchmageX Suite\" category dropdown, sub-addon breakout rows, and the [Core] title suffix - ArchmageX now appears cleanly as |cffffffffArchmageX|r with its custom hooded archmage emblem." },
                    { indent = 0, text = "|cffffffffFull Modular Control in /amx:|r All 26 modules retain their isolated namespaces, custom icons, and individual ON/OFF switches inside the /amx hub." },
                    { indent = 0, text = "|cffffffffUpgrade Note (1.0.x -> 2.0.0):|r Because WoW stores SavedVariables by addon folder name, all suite settings and character histories now save in WTF/.../SavedVariables/ArchmageX.lua. If upgrading manually from 1.0.x, remove the 26 legacy sub-addon folders from Interface/AddOns/ before launching WoW." },
                },
            },
        },
    },
}
