# Data provenance and limitations

## Forever trainer database source audit, 2026-12-01

**Runtime import:** Data from Efficient Games (https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The offline importer reads build-specific `trainers.json` and joins `npcs.json` for explicit faction evidence. It filters profession trainers, groups offers by NPC and service, retains the observed build list and latest service metadata, and preserves earlier positive level evidence when a later record reports zero. It normalizes the latest visit point per map from fractions to percentages and assigns profession rank transitions from an explicit spell-ID table. Positions are where a player stood when interacting. Fees vary with reputation and Bartering and do not authorize a purchase. Missing services can reflect partial or filtered observations. The license does not grant rights to Blizzard text or artwork. [Pinned input and license](https://github.com/JIVESCORP/eg-link-output-wowf/tree/8606e683609839099cd160a81d145d4d1148c3db) · [Schema](https://github.com/JIVESCORP/eg-link-output-wowf/blob/8606e683609839099cd160a81d145d4d1148c3db/DATASETS.md#trainers)

All 17 indexed Forever trainer exports through client build 71139 are included. The large 70790 trainer file was recovered via its Git blob. There are **143 profession NPCs and 2,825 distinct NPC/service pairs**. The report lists access gaps by recipe and rank, including 21 NPCs without unambiguous faction evidence in the import. Existing independently sourced locations and neutral access still apply. The report covers the imported observations and is a worklist for completing the catalogue. It excludes the separate in-game confirmations and repository reference lists. [Coverage](docs/evidence/forever-trainer-coverage.json) · [Export 71139](https://github.com/JIVESCORP/eg-link-output-wowf/blob/8606e683609839099cd160a81d145d4d1148c3db/data/wowf/1.60.1.71139/trainers.json)

The static catalogue marks 494 records with a trainer source. Of these, 324 have an imported location and explicit faction for at least one faction, including 183 for both. The remaining 170 require a cross-check against the existing source lists or the client. This count uses the raw catalogue tags. The earlier 466-recipe audit below uses the resolved source categories after corrections and has a different scope.

**First reconciliation:** Eunice Burch (4552) in Undercity (1458) offers Journeyman Cook, service `3102`, requiring Cooking 50. Build 71091 has observations at 62.67 / 45.05 and 62.37 / 44.39. The user's live screenshot on build 71139 shows the exact offer and 5 silver. The importer carries the earlier trainer observation and the guide gives the exact open offer priority over the reference in Orgrimmar. The existing rank requirement is level 10. [Eunice on 71091](https://github.com/JIVESCORP/eg-link-output-wowf/blob/8606e683609839099cd160a81d145d4d1148c3db/data/wowf/1.60.1.71091/trainers.json)

To reproduce from the repository root with the pinned Efficient Games directory accessible on disk:

```powershell
node tools/Import-ForeverTrainers.mjs <Efficient-Games-checkout> 8606e683609839099cd160a81d145d4d1148c3db 71139
```

**Coverage and cross-checks:** The ForeverDB profession API documents twelve profession indexes, ranks, recipe IDs and teacher associations. Use the `seenInForever` flag to distinguish sightings from inherited Classic rows. The API docs were reviewed and the sample JSON endpoint was not available via the research tool. Check its GPL-3.0 and per-record notices before importing. Recipe Registry gives a spell catalogue, and existing OneForAll positions and Wowhead Forever memberships support individual cross-checks. The same Efficient Games observation can appear on several sites, so agreement between those mirrors counts as one underlying source. Native observations remain the best way to close offer gaps at an open trainer. [ForeverDB API and licensing](https://foreverdb.net/developers)

## Recipe Registry Forever comparison, 2026-11-30

Compared the published MIT Recipe Registry Forever 0.2.0 archive (CurseForge
file 9827154, data build `1.60.1.71139`, SHA-256
`CD89181834375A29A3272419FF2191FEE01AE2FA84B91A72208580E8626AA97A`)
against CraftDeja's static catalogue by unique spell ID. The comparison found
2,505 shared IDs, 13 Registry-only records without a removal flag, five
CraftDeja-only IDs, 197 differing numeric learning-skill values, and 13
reagent differences on shared entries that Registry does not mark removed.
Those are review candidates. A client record alone does not prove that a
recipe is obtainable. [Release and download](https://www.curseforge.com/wow/addons/recipe-registry/files/9827154)

In a separate routing audit, the effective source categories after the existing
data merges mark 466 recipes as trainer-taught across the nine supported
crafting professions. The routing code finds a trainer with valid coordinates
for 455 of them, leaving 11. This uses effective categories and accepts valid
coordinates for either faction. The earlier roadmap measurement used a
different selection and is retained as historical. Registry names candidate
teachers for four of the 11 gaps (10630, 10632, 1249637 and 1306126). Forever
Wowhead also lists Brumn Winterhoof for both leatherworking spells and Brek
Stonehoof for both mining spells. Registry entries without NPC IDs need
identity and access checks before they can become guide waypoints. The audit
does not modify live catalogue data. Local outputs are under
`reports/recipe-registry-audit/`. [Brumn Winterhoof's Forever offers](https://www.wowhead.com/forever/npc=7869/brumn-winterhoof) ·
[Brek Stonehoof's Forever offers](https://www.wowhead.com/forever/npc=3001/brek-stonehoof)

### Verified teacher references for the four candidates

The skill column gives the learning requirement. Coordinates are zone-map percentages. These are published reference positions. In-game availability and additional specialization requirements for the leatherworking lessons remain to be checked.

| Recipes | Skill | Verified local destinations |
|---|---|---|
| Gauntlets of the Sea (10630) and Helm of Fire (10632) | Leatherworking 230 and 250 | Alliance: Sarah Tanner (7868), Searing Gorge 63.6 / 76.0. Horde: Brumn Winterhoof (7869), Arathi Highlands 28.3 / 45.1. |
| Smelt Azerothium (1249637) and Smelt Heavy Thorium (1306126) | Mining 275 and 300 | Horde: Brek Stonehoof (3001), Thunder Bluff 34.4 / 57.9, or Brom Killian (4598), Undercity 56.0 / 37.5. Alliance: Brock Stoneseeker (1681), Loch Modan 37.0 / 47.8. |

Sarah and Brumn give direct lessons. The legacy vendor rows for these two recipes now identify trainer services. Both mining spells have the same 16 Wowhead teacher memberships. CraftDeja resolves these IDs against its existing trainer locations and faction data. The mining thresholds already matched. The Molten Foundry requirement applies to crafting Heavy Thorium. [Sarah Tanner](https://azeroth.wiki/forever/map/searing-gorge/sarah-tanner) · [Brumn Winterhoof](https://foreverquestlog.com/npcs/7869/) · [WoW Forever mining trainers](https://www.wowhead.com/forever/guide/professions/mining/overview-leveling) · [Azerothium](https://www.wowhead.com/forever/spell=1249637/smelt-azerothium) · [Heavy Thorium](https://www.wowhead.com/forever/spell=1306126/smelt-heavy-thorium)

This first pass raised coverage to **459 of 466**. The seven remaining records were four weaponsmithing recipes (10003, 10007, 10011, 10015) and three Camping 101 recipes (1230117, 1230161, 1230656).

### Weaponsmithing and Camping 101 follow-up

The repeat audit finds trainer coordinates for **466 of 466** entries in the same nine-profession subset of the effective trainer categories. It counts one valid location for either faction per recipe. It does not measure trainer-list completeness, in-game availability or the other recipe categories.

The four weapons are direct lessons. CraftDeja uses the reference positions for Ironus Coldsteel (11146, Alliance, Ironforge) and Borgosh Corebender (11178, Horde, Orgrimmar). The guide checks for the player's Weaponsmith spell 9787 before recommending an unlearned recipe. Learning skill is 220 for Phantom Blade, 225 for Blight and 235 for Truesilver Champion. The Shatterer stays at 235 pending confirmation in a live trainer window. Recipe Registry 0.2.0 and the Forever trainer records list 235, while other Forever data report 210. The established color thresholds are retained for all four spells. [Weaponsmith](https://www.wowhead.com/forever/spell=9787/weaponsmith) · [Phantom Blade](https://www.wowhead.com/forever/spell=10007/phantom-blade) · [Blight](https://www.wowhead.com/forever/spell=10011/blight) · [Truesilver Champion](https://www.wowhead.com/forever/spell=10015/truesilver-champion) · [Borgosh trainer record](https://foreverquestlog.com/npcs/11178/) · [Alternative Shatterer data](https://zephras.com/forever/enUS/spell/10003/)

First Aid Kit, Lodestone and Reagent Bot require profession skill 20 and give no skill-ups at that level. Their recipe details can show a local faction-compatible Camping 101 pickup or a documented direct teacher. Once an applicable quest is in the log, its recorded turn-in takes priority, including destinations on another map. Quest 98285 uses the Strange Hermit for both steps. Quest 98287 has a turn-in location only. The data retain a verified subset of direct teachers. Quest flags and positions in these routes were validated in the emulator. [Blizzard camping overview](https://worldofwarcraft.blizzard.com/en-us/news/24301516/gather-around-the-campfire-in-world-of-warcraft-forever) · [Forever quest objectives](https://wowforeverguides.com/quests/camping) · [Strange Hermit](https://foreverquestlog.com/npcs/251684/) · [First Aid Kit](https://www.wowhead.com/forever/spell=1230117/first-aid-kit) · [Lodestone](https://www.wowhead.com/forever/spell=1230161/lodestone) · [Reagent Bot](https://www.wowhead.com/forever/spell=1230656/reagent-bot)

## Recipe and merchant references from OneForAll Forever, 2026-11-23

[Pinned upstream](https://github.com/smoergi/OneForAll_Forever/tree/d66ac9b9cdb47c0a4152e835b137bef85bdc127f/OneForAll/Data). The eight profession recipe files supply 1,353 vendor, 1,714 creature-drop and 71 quest associations. BossDrops supplies 168 additional boss/recipe associations through recipe scroll item IDs. The generated dataset also contains 1,661 spell-to-scroll mappings, vendor ID lists for 94 reagents, 580 merchant locations and 289 trainer location records. A trainer location alone cannot establish which spells the trainer teaches. Neither stock nor a live price follows from a reference location. Recipe-specific faction fields and NPC faction data are used where available; unclassified locations remain visible in details.

Regenerate `src/Data/OneForAllSources.lua` with `node tools/Import-OneForAll.mjs <path-to-upstream-checkout>`. The importer reads committed data from the pinned revision. Adaptation and source licenses are included in `Licenses/OneForAll-NOTICE.txt`, `Licenses/OneForAll-GPL-3.0.txt` and `Licenses/OneForAll-upstream-notices.txt`. These data have separate licensing from the CraftDeja implementation.

## Wowhead Forever recipe-source audit, 2026-11-23

The [comparison by profession and spell ID](docs/evidence/forever-recipe-comparison.csv) covers all 2,512 static catalogue entries. The English Forever profession lists supplied a source category for 1,975, showed an empty source for 245, and did not list 292. The latter two groups retain their previous data. Fishing is included in this inventory. Rogue Poisons uses the logged-in character's learned recipes and has no static catalogue to reconcile. The [captured category/ID groups](docs/evidence/wowhead-forever-profession-sources.txt) can be replayed with `tools/Compare-ForeverRecipeSources.ps1`. Sources: the [main profession database](https://www.wowhead.com/forever/spells/professions) and [secondary skills database](https://www.wowhead.com/forever/spells/secondary-skills). Primary profession lists were read separately to avoid the combined list's 1,000-row cap.

For 375 spells the complete “Taught by” tab was checked against the count displayed by Wowhead. Those spell/NPC memberships are in RecipeSourceCorrections.lua. NPC coordinates are resolved separately. For the other spells a category alone does not identify an NPC. Individually observed services take precedence. The remaining individual checks are open after the website returned HTTP 403. For [spell 13637](https://www.wowhead.com/forever/spell=13637/enchant-boots-lesser-agility#taught-by-npc), Wowhead lists Annora, Hgarth, Kitta Firewind, Melanie Sable and Vanessa Sellers. Its [Forever enchanting guide](https://www.wowhead.com/forever/guide/professions/enchanting/overview) locates Hgarth in Sun Rock Retreat at 49.2, 57.2.

## Newly authored implementation

Start.lua, Words.lua, Client.lua, Economy.lua, Screen.lua and Run.lua were written
for this rebuild from functional requirements. The old ForeverProfessionCapper
implementation, its UI code, libraries and settings are not packaged. This is a
requirements-driven rewrite, not a claim that no developer has seen earlier code.
The supplied art was independently generated for this project; no original addon
art or Blizzard extracted texture is packaged. WoW UI templates referenced by name
are supplied by the installed client.

## Licensed reference dataset

- LibProfessionDB / ProfessionDB by **Pimptasty**, version **1.9.1**.
- Project: https://www.curseforge.com/wow/addons/libprofessiondb
- Version: https://www.curseforge.com/wow/addons/libprofessiondb/files/9095167
- Archive: https://edge.forgecdn.net/files/9095/167/ProfessionDB-ProfessionDB-v1.9.1.zip
- MIT notice: **Licenses/ProfessionDB-MIT.txt**, reproduced unchanged.
- Forever profile, data build **1.60.1.69977**. Snapshot obtained 2026-11-10.

Data/Catalog.lua and Data/Names_en.lua / Names_de.lua are transformed extracts of
its Forever profile, including its already flagged Vanilla-derived metadata.
We do not embed its runtime, LibStub, wrapper, Ace3 or VersionCheck. Its upstream
README credits wago.tools client data, community source databases and AllTheThings;
those game facts do not imply ownership of Blizzard content. NPC names are English
proper names. Missing source data stays unknown. A source example is not a complete
NPC list or a current availability/location guarantee.

The source snapshot contains 2,511 records across ten skill lines. We additionally
merge one enchanting fact absent from it, yielding 2,512 stored records; four
fishing records are not exposed as supported crafting routes. The nine crafting
routes expose **2,508** records. Many are reference-only, not currently obtainable.
Alchemy has 195 records; 104 had any source category in this snapshot, and 101 of
these were marked borrowed/unconfirmed. We do not fabricate the missing 91 sources.
Other professions have similar gaps. The 229 independently captured enchanting
facts provide source labels/ranges for most of that profession's catalogue.

### Skill threshold transformation

This version's raw difficulty arrays are inconsistent with independently checked
Enchanting ranges. To avoid silently using their first pair as orange/yellow,
the data builder preserves the raw yellow/green/grey triplet and normalises:

1. Where the raw first field is 1, the raw third field is treated as yellow,
   with green the midpoint of yellow and grey.
2. Where the raw third field is the midpoint of the raw first and fourth,
   the raw first is treated as yellow; the existing third remains green.
3. Otherwise the raw second/third/fourth fields are retained.

These are reference estimates, not verified Forever thresholds for every recipe.
229 enchanting records use separately cross-checked thresholds instead. At runtime,
live colour disagreement triggers a warning and prevents green continuation/bulk
forecasting. For non-verified references, an alternative raw triplet may be used
only when it agrees with the current live colour. A matching colour at one skill
is still not proof of every future boundary. Observed one-point colour transitions
are saved separately and labelled observed; they do not validate unrelated bounds.

## Independent factual cross-check

https://www.wowhead.com/forever/de/skill=333/verzauberkunst

A separate factual capture contains 229 spell IDs, German names, reagent IDs and
counts, skill boundaries and acquisition category. No article, guide prose, recipe
effect description, webpage layout or Wowhead code is included. That capture was
used for enchanting ranges/source labels, with the one missing record added.
Live client material quantities have priority over static snapshots.

## Confidence and runtime boundaries

- Live recipe identity, known state, current colour, mandatory material groups,
  skill rank and cooldowns take precedence when the client provides them.
- Merely being in the catalogue does not put a recipe into recommendations.
- Reference-hidden recipes are not offered as learning hints; a recipe actually
  learned in Forever is still allowed, even if the older reference hid it.
- Metadata borrowed from Vanilla is explicitly unconfirmed for Forever.
- Missing reagent prices are excluded from ranking, never valued at zero.
- Unit vendor prices are actual observed purchase prices; sale values are unused.
- Relative skill-up probabilities remain an unconfirmed community model. They are
  not extracted game probabilities. Three-second updates refresh local caches.
- No crafting, shopping, chat messaging or game input is automated.
- Saved settings use a new namespace and do not alter prior addon settings.

## Artwork

Art/Workshop.tga is an uncompressed, power-of-two 512×512 conversion of the
independently generated dark violet enchanting-workbench artwork created for Tim
on 2026-11-10. It is included for use and redistribution with this addon without
additional attribution requirements. This statement does not grant Blizzard
trademark or game-content rights.

## Faction/source audit added in 3.0.1-beta.1

Data/FactionAccess.lua is a separate factual overlay covering every supported
catalogue record. It uses the nine Wowhead Forever skill/recipe-item listings,
related NPC/quest metadata, and supplementary facts from AllTheThings' generated
Forever (Camelot) database. See FACTION_AUDIT.md for counts and derivation.

AllTheThings: https://github.com/ATTWoWAddon/AllTheThings
MIT license notice: Licenses/AllTheThings-MIT.txt (preserved unchanged).
Supplementary source files are db/Camelot/Categories/{Zones,WorldDrops,Instances,
Character,Professions,...}. The source metadata is transformed into our own
small data format. No ATT runtime, parser, prose descriptions, artwork or UI is
packaged. Coordinates remain reference observations; they can change.

World of Warcraft item-list `side` labels can describe acquisition faction and
are not treated as proof of a hard item-use restriction. In particular a learned
tradeable recipe is not disabled just because its direct source is the other
faction. Complementary source references remain explicitly marked unconfirmed.


## AH integration — 3.1.0-beta.1

Shopping.lua is newly authored MIT application code. Auctionator is not bundled.
The Auctionator 345 distribution (Interface 16001 listed) was inspected locally
on 2026-11-11 to verify public API `API.v1.MultiSearchAdvanced` fields
`searchString`, `isExact`, `quantity`, `categoryKey`, `maxPrice` (copper), and
advanced-term serialization. Exact full-scan events are obtained dynamically
from `Auctionator.FullScan.Events`; their event-bus/payload interfaces are
internal, version-sensitive contracts. ModernAH `replicateInfo` and LegacyAH
`auctionInfo` tuples use count index 3 and buyout index 10, with the item ID
parsed from the accompanying itemLink. Unrecognised payloads stay locked.
Only numeric snapshot price facts are held transiently; scan records are not
saved. Public source/distribution: https://www.curseforge.com/wow/addons/auctionator
Local inspection source: https://github.com/curseforge-mirror/auctionator/releases/tag/v2026.11.11.13.31
No third-party runtime source was copied into CraftDeja for this integration.


Auctionator 344 compatibility correction (2026-11-11): inspected and locally
executed its Source_ModernAH/Tabs/Auctionator/Mixins/ScanButton.lua,
IncrementalScan/Events.lua and IncrementalScan/Mixins/Frame.lua. The normal Scan
button can choose a full summary/browse scan; it is not always a replicate scan.
Only the matched summary ScanStart -> ScanComplete sequence is accepted, after
DB processing. Result itemKey.itemID, totalQuantity and minPrice supply current
per-unit snapshot facts. Generic IncrementalScan.PricesProcessed never unlocks
shopping. The application additionally supports the replicate/get-all path.
Reference distribution: https://github.com/curseforge-mirror/auctionator/releases/tag/v2026.11.10.14.18
No Auctionator implementation source is included in the addon archive.


## Storage and merchant locations — 3.2.0-beta.1

Inventory.lua and Merchants.lua are newly authored MIT implementation modules.
Data/VendorLocations.lua contains transformed location facts for 164 matching
merchant NPCs (1,658 item-location rows), derived from the existing AllTheThings
Camelot capture joined to the 36-reagent ordinary Forever sold-by lists. The ATT
MIT attribution is retained in Licenses/AllTheThings-MIT.txt. No ATT runtime is
loaded. References are not a promise that NPCs are currently in those positions.
In-game observations store the player position at an actual vendor interaction.

Primary client API documentation inspected 2026-11-11:
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/BankDocumentation.lua
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/BankFrame.lua

GetItemCount calls explicitly distinguish bags, personal/reagent bank and account
bank. No addon code or guide text was copied from these documentation sources.
Native bank/waypoint API calls are feature-detected; offline characters cannot be
queried. Character inventory is local SavedVariables data, not sent to a service.

## 3.3 UI and merchant API

Skin.lua, VendorBuy.lua and MapPins.lua are newly authored. Rounded window/button
and action-icon textures were drawn programmatically for this project; logo
textures use the project's Goblin duo logo. No extracted game textures are included.
Client item icons are referenced by texture ID at runtime.
Merchant pack/unit semantics were inspected on 2026-11-11 against:
https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua
The reference source is not bundled. Runtime API feature checks remain necessary.

Beta 3 slider and resize-grip textures were drawn programmatically for CraftDeja.

## 3.4 Auctionator bridge

AuctionBridge.lua is newly authored integration code. Method contracts were
inspected from Auctionator 344 and 345 (existing local upstream references):
State.FullScanFrameRef / IncrementalScanFrameRef InitiateScan; commodity
ReceiveEvent, QuantityCheckConfirmationDialog and FinalConfirmationDialog.
The shipped addon does not include upstream implementation files. Integration
uses feature detection and secure post-hooks; unsupported variants keep their
ordinary manual workflow. No global Auctionator option is changed.

## 3.4 Beta 2 native action contracts

CraftActions.lua is newly authored. API contracts were inspected from the Forever
branch on 2026-11-11; reference files are not packaged:
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/TradeSkillUIDocumentation.lua
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsCrafting.lua

Auctionator's ShowCommodityBuy event is used like its native shopping result-row
click. Purchase finalization remains a deliberate click, with the item-specific
server purchase event used for bookkeeping. No reference implementation is copied.

## 3.4 Beta 4 purchase state

PurchaseState.lua is newly authored. It correlates the two commodity success event
forms from the previously inspected Forever API docs with explicit confirmation
intent. Native Auctionator dialogs are post-hooked; no third-party function body
is replaced or bundled. Live price sources are identified separately from the
full-scan snapshot. The diagnostic ring contains at most 40 purchase events.

## 3.5 flow logging and native batches

FlowLog.lua and the batch controller are newly authored. The previously inspected
Forever TradeSkillUIDocumentation CraftRecipe numCasts and native crafting page's
CreateAll/CreateInternal establish native batch semantics; no implementation is
copied. Optional StopRecipeRepeat/legacy cancellation is feature-detected; native
manual cancellation remains the fallback. Auctionator 344 API/v1/MultiSearch.lua
uses AuctionatorTabs_Shopping:Click before searching; the direct-load bridge now
performs the same navigation before presenting commodity offers.

### 3.5 beta 2 native craft and EditBox checks

- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleEditBoxAPIDocumentation.lua
- https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_ProfessionsTransaction.lua

The native profession Create/CreateInternal and transaction methods were executed
in a local optional contract probe against their unchanged source. They are not
bundled; application code calls the client's own methods. EditBox GetNumLines is
supported; FontString GetStringHeight is not an EditBox method. Live client
behavior still needs verification with the new diagnostics.

### 3.5 beta 4 dispatch and observed runtime trace

The user-provided 1.60.1 / 70888 runtime trace was used to reproduce a quantity
accepted by the UI with no observed cast, and repeated queue-plan reconstruction.
Only the behavioral scenario is retained in tests, not the user's complete log.
The direct dispatch argument contract is compared with the original Forever
Blizzard_ProfessionsTransaction.lua CraftRecipe method (primary link above).
Camelot/Blizzard_ProfessionsCrafting.lua and schematic layout overrides were
also inspected; their presence alone does not prove a callback or addon conflict.
Client action-block events are recorded without bypassing restrictions.

### 3.5 beta 5 confirmed client action block

A later runtime trace confirms ADDON_ACTION_BLOCKED for CraftDeja at direct
CraftRecipe dispatch. Production now only selects the recipe and sets its native
quantity input, requiring a real player click on the original Create button.
No protected craft/stop API, native script handler, or native Click is invoked.
The client's SecureTemplates action paths were inspected, including their native
access/ScriptedInput constraints; no proxy or restriction bypass is implemented.
The user's full diagnostic trace is not bundled in the release.

### 3.6 UI guidance and action-boundary planning

Next-action targets reuse the addon's existing priced decision stop, current rank
cap, faction-filtered follow-up recipe and conservative material/chance rules.
No new recipe data source is introduced. The native GetCraftableCount, CreateButton
and CreateAllButton are read only to position a visual cue; none is clicked by code.
Art/ArrowDown.tga is a new code-drawn directional UI asset matching the existing
palette. Complete user logs and account-specific inventory are not distributed.

### 3.6 beta 2 scan and live-price boundary

Auctionator 344 FullScan/Mixins/Frame.lua and IncrementalScan/Mixins/Frame.lua were
inspected for ScanStart/ScanComplete ordering and native busy flags; completion is
emitted after ProcessScan's callback. Native flags are also checked before enabling
shopping. The user's later trace was used to isolate a full-target/manual-target
mismatch separately from the suspected early scan click. COMMODITY_SEARCH_RESULTS_UPDATED
uses the live C_AuctionHouse commodity result APIs; cached DB notifications never
qualify a full scan. User diagnostic files are not bundled.

Beta 3 quantity synchronization was checked against original Auctionator 344
Commodity Main.lua OnLoad/UpdateView/GetPrices in a local contract probe;
CraftDeja's guard is independently authored and no Auctionator source is bundled.

## Beta 5 rank trainer references

Data/TrainerLocations.lua contains 49 rank/location records for 44 NPCs across
nine professions, derived from the existing MIT-licensed AllTheThings Camelot
snapshot (Licenses/AllTheThings-MIT.txt retained). NPC names were resolved against
Wowhead Forever NPC pages. Book acquisition entries remain identified by item ID.
Doctor Marsh (4609), Alchemy 75–150, was supplemented using
https://www.wowhead.com/forever/npc=4609/doctor-marsh
whose g_mapperData records uiMapId 1458 and observations around 51.6,74.6.
The Journeyman role is corroborated by its Forever page's 75-skill comment and
Classic rank spell 3101. All entries remain reference facts, not live confirmations
of every current Forever rank offering; unknown ranks never receive guessed pins.
No third-party runtime code or map artwork is bundled for this addition.

## Recipe observation feature (3.7 beta)

RecipeAudit.lua is newly authored. It records only observations exposed by the
client profession APIs, separated from the licensed shared reference catalogue.
The reference package identifier 2026.11.12.1 and package date 2026-11-12 identify
this assembled snapshot, not a complete independent verification on that date.
An external weekly review is a maintenance recommendation and not an internet
updater inside the addon. No new external recipe facts were added for this feature.

## 3.8 poison planner and approved Design A artwork

Poisons (profession ID 40) are identified by the client;
https://www.wowhead.com/forever/skill=40/poisons corroborates the ID. Learned
recipes, ingredient quantities and fixed output counts come only from current
client schematics. No external poison recipe catalogue is bundled. Five vendor
price references and faction-filtered locations are documented in VENDOR_REFERENCE.md.
The existing AllTheThings MIT license remains in Licenses/AllTheThings-MIT.txt.

Ten user-approved generated Design A backgrounds were exported from their original
PNG files to power-of-two 1024x1024 RGB TGA assets, Art/Profession_<id>.tga.
Mappings: 40 poisons, 171 alchemy, 333 enchanting, 164 blacksmithing, 165
leatherworking, 197 tailoring, 202 engineering, 185 cooking, 129 first aid and
186 mining/smelting. They are decorative generated artwork, not Blizzard assets
or copied in-game screenshots. Interactive controls are separately rendered.

## 3.9 unified interface

UnifiedUI.lua is newly authored for this project. This update changes presentation and routing only; no new recipe dataset or artwork is introduced.


## Beta.11 recipe-specific trainer supplement

Data/RecipeSourceCorrections.lua supplements the sampled routes for spell 14807 with two trainer memberships checked against the Forever recipe table. Coordinates are labelled reference data; no other recipe membership is inferred from those trainers. Sources, exact coordinates and limitations: [trainer routing notes](docs/TRAINER_ROUTING.md). No web market prices were imported.

## Beta.22 trainer membership references

435 explicit recipe-to-NPC membership lists from the existing MIT ProfessionDB 1.9.1 Forever Sources.lua are now merged with independently recorded NPC positions. Lists are capped upstream at twelve NPCs and include borrowed Classic metadata; this is not complete or live-verified Forever coverage. No profession/rank-based guess creates a recipe teacher. Franklin Lloyd's Copper Tube membership is corroborated by the Forever spell page; the additional Undercity position remains a reference. Actual trainer visits save character-local identified offer snapshots at the player's conversation position. Provenance, archive SHA256, generator, technical sources, limits and live checks: docs/TRAINER_NAVIGATION_BETA22.md. No private diagnostic log is packaged.

## Beta.23 original workshop artwork

Four separate project graphics were generated with Imagegen from the user's workshop design direction: WorkshopCard, WorkshopLogoFrame, WorkshopGoblin and WorkshopAction. The existing project-owned CraftDeja Logo was used only as the goblin identity reference and remains unchanged. High-resolution transparent PNG sources are in docs/assets/workshop; reproducible format/size conversion to RGBA32 TGA is implemented by tools/Export-WorkshopTextures.ps1. No screenshot/dashboard artwork from another product was copied. Text, numbers, status and prices are native UI elements. Artwork use and dimensions: docs/WORKSHOP_BETA23.md. UI evidence uses the local official Blizzard UI in wowlua, clearly distinguished from live-client screenshots.
## Undercity crafting station references, 2026-11-30

- Ordinary forge: 60.4 / 28.7, 62.2 / 30.2 and 75.6 / 75.8 on Undercity map 1458. The first position also has a separate object listing (113754). [Forever map](https://wowfdb.com/zones/undercity/map/) · [Forge object](https://outof.games/realms/forever/object/113754-forge/)
- Cooking: stationary object 58606 at 62.9 / 44.0, retained here as a source reference. Ordinary cooking fire requirements open a hint and leave the choice of fire to the player. [Cooking object](https://outof.games/realms/forever/object/58606-cooking/)
- Anvil: the War Quarter is a published search area. The Forever sources reviewed did not establish an exact anvil waypoint. The guide retains its native observations. [Forever station guide](https://www.mmojugg.com/news/wow-forever-forge-anvil-locations.html)
- Alchemy: the campsite laboratory is placeable. The Scholomance and Blackwing Lair laboratory entries identify dungeon locations without usable floor coordinates in the checked records. They were not added as map targets. A laboratory observation never supplies a different named alchemy table. [Campsite laboratory](https://www.wowhead.com/forever/item=273112/blueprint-alchemy-laboratory) · [Scholomance lab](https://outof.games/realms/forever/object/177387-alchemy-lab/) · [Blackwing Lair lab](https://outof.games/realms/forever/object/180632-alchemy-lab/)

## City and town station references, 2026-11-30

The local dataset routes to **64 public anvil and forge references in 14 zones**. It covers the six faction capitals and eight additional settlements. The points are restricted to the documented settlement clusters and to their faction access. They apply on the matching map, floor and instance. A nearby trainer or an unidentified object does not establish a station point. Craft readiness is checked by the game. The two cooking objects are retained in this table for reference. Ordinary cooking fire requirements now show a hint with no destination.

| City or settlement | Anvils | Forges | Cooking objects | Object map |
|---|---:|---:|---:|---|
| Stormwind | 2 | 4 | — | [City map](https://wowfdb.com/zones/stormwind-city/map/) |
| Ironforge | 2 | 3 | — | [City map](https://wowfdb.com/zones/ironforge/map/) |
| Darnassus | — | 1 | 1 | [City map](https://wowfdb.com/zones/darnassus/map/) · [Cooking object 92538](https://outof.games/realms/forever/object/92538-cooking/) |
| Orgrimmar | 5 | 3 | — | [City map](https://wowfdb.com/zones/orgrimmar/map/) |
| Thunder Bluff | 1 | — | — | [City map](https://wowfdb.com/zones/thunder-bluff/map/) |
| Undercity | — | 3 | 1 | [City map](https://wowfdb.com/zones/undercity/map/) · [Cooking object 58606](https://outof.games/realms/forever/object/58606-cooking/) |
| Goldshire | 4 | 1 | — | [Elwynn Forest](https://wowfdb.com/zones/elwynn-forest/map/) |
| Kharanos area | 10 | 2 | — | [Dun Morogh](https://wowfdb.com/zones/dun-morogh/map/) |
| Menethil Harbor | 5 | 2 | — | [Wetlands](https://wowfdb.com/zones/wetlands/map/) |
| Razor Hill | 2 | 1 | — | [Durotar](https://wowfdb.com/zones/durotar/map/) · [Forge object 1685](https://www.60.tools/objects/1685-forge) |
| Brill | 4 | 1 | — | [Tirisfal Glades](https://wowfdb.com/zones/tirisfal-glades/map/) |
| Booty Bay | 2 | 2 | — | [Stranglethorn Vale](https://wowfdb.com/zones/stranglethorn-vale/map/) |
| Gadgetzan | 1 | 1 | — | [Tanaris](https://wowfdb.com/zones/tanaris/map/) |
| Everlook | 1 | 1 | — | [Winterspring](https://wowfdb.com/zones/winterspring/map/) |

A dash indicates that the checked sources did not establish a suitable point for this dataset. Zephras Isle was reviewed without finding a matching station entry in the checked map. Separate faction areas on a shared zone and dungeon laboratories need location and access checks before adding pins. [Zephras Isle](https://wowfdb.com/zones/zephras-isle/map/)
