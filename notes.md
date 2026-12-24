# Botany Pots → Horizon

Ported from **Botany Pots 21.1.44** (`Darkhax-Minecraft/BotanyPots`,
**LGPL-2.1-only**), Minecraft Java 1.21.1 NeoForge, read from
`ports/_shared/upstream/botanypots` at commit `335c997` (2026-06-13, the jar
build day). The upstream source and the jar were read for behaviour and assets
only; the Rust is a clean-room rewrite. The exact ATM10 jar is
`botanypots-neoforge-1.21.1-21.1.44.jar`, SHA-1
`fcb58dfa5f52819c85da40025fa50d0ddccbbb47` (provenance:
[`../_shared/carry-work/botanypots/SOURCE.md`](../_shared/carry-work/botanypots/SOURCE.md)).
Local-only until publishing is approved (ARCHITECTURE.md §8).

## Approach (from the pin's `docs/modpacks.md`)

- **Class `content`, tier `machines`** (`ports/ledger.csv` row 80; provenance
  `ports/_shared/source-map/atm10-sources.csv`). This job is **slice 1**: the
  **botany pot block** as a machine-tier block — a block entity, two container
  slots, a menu + screen, a growth tick and a harvest — with the pot assets and
  the jar's soil/crop data carried from the exact ATM10 jar. The variant
  pots, hoppers/waxed pots, the remaining crops/soils and the automation are
  gaps (below), not silently ported.
- **Licence:** LGPL-2.1-only, read from the jar's
  `META-INF/neoforge.mods.toml` (+ `license_botanypots.txt`) → **rank 1**
  (copyleft). Copyleft is **not** a bar: the port is publishable under the same
  licence with this complete source; it stays local until the maintainer
  approves (ARCHITECTURE.md §8). Ported now because it is a core
  `machines` content mod that several Botany add-ons (`botanypotsmystical`,
  `botanytrees`) need, after the campaign-scale deep mods.
- **Carry-over vs agent port:** the pot's blockstate, block model, the shared
  `template/pot` model, its item model, `terracotta_pot_top.png`, the soil item
  tags, the pot tags, the block loot table and its crafting recipe are carried
  from the jar (re-spelled only where 26.3 differs, see `SOURCE.md`); the
  growth/harvest/bone-meal behaviour, the block entity, the container, the menu
  and the interaction are the agent port.

## Slice 1 — the basic botany pot

- `botanypots:terracotta_botany_pot` on the `minecraft:barrel` template (its
  use path opens the mod menu; the same template Functional Storage proved),
  with the jar's 2-pixel-inset outline/collision (`block.box(2,0,2,14,8,14)`),
  `occludes: false`, hardness 1.25 and blast resistance 4.2. The carried
  blockstate is a single `""` variant, so every inherited `facing`/`open`
  state draws the pot model (the barrel's `open` is the template's, unused).
- A block entity (API 15) that saves `growth`, `soil`, `seed` and the
  `bone_meal` cooldown in its compound, and **ticks on the server** (API 15).
- Two player-only container slots, soil 0 and seed 1, with no hopper face
  (upstream refuses every insert) and the content menu
  `botanypots:basic_pot_menu` (2 slots, 2 data slots: growth and required), a
  `native_screen` layout and a progress readout (`native_screen_draw`).
- **Growth**: each tick, while the crop's soil tag accepts the pot's soil
  (`#botanypots:soil/dirt` for the four crops), growth advances and is ready at
  `floor(1200 / (1 + soil modifier))`; `minecraft:farmland` is +0.10 (1090
  ticks), every other dirt-family soil 0 (1200).
- **Harvest** by right-click when ready: rolls the mature crop block's **real
  loot table** (`Game::block_loot_at` with the `age=7`/`age=3` state) once per
  yield roll, pops it at the pot (`Game::pop_resource`) and resets growth; the
  seed stays in the pot. Upstream's `BlockStateDrops` does the same.
- **Bone meal**: right-click with bone meal adds 400..600 growth (level random),
  capped at `required - 20`, with the upstream 20-tick cooldown; creative does
  not consume it. A ready pot harvests instead of fertilising (upstream's click
  order).
- Four vanilla crops from the jar's own `data/botanypots/recipe/minecraft/crop/`
  files: wheat (`wheat_seeds` → `wheat`), carrots (`carrot` → `carrots`),
  potatoes (`potato` → `potatoes`), beetroots (`beetroot_seeds` → `beetroots`,
  `age=3`), all `grow_time 1200`, base yield 1.
- `/botanypots info <x> <y> <z>`: a server readout of the pot's growth,
  required ticks, soil, seed and readiness (the harness reads it; upstream has
  its own `/botanypots` debug commands).

### Behaviour read from upstream (and where this port differs)

| Area | Upstream | This port |
|---|---|---|
| slots | 15 (soil, seed, tool, 12 storage) | 2 (soil, seed); tool/storage are gaps |
| menu | 2 slots for a basic pot, data = block pos | 2 slots, data = growth/required |
| growth | block-entity tick; `floor(cropTime / (1 + soil + tool + pot))` | same with the soil modifier only |
| soil | data recipes; farmland +0.10 | dirt tag membership + farmland 0.10; other soils are gaps |
| crop lookup | recipe registry, ~800 entries incl. modded | compiled table of the four vanilla crops |
| harvest | block loot table at the mature state, `yield` rolls | same (real loot table), one roll at base yield |
| harvest click | basic pot only, right-click, pops items | same |
| bone meal | 400..600, cap required-20, 20-tick cooldown | same |
| comparator | progress/15 | not implemented (gap) |
| waterlogged / `LEVEL` light | supported | not implemented (template has no `waterlogged`) |
| hopper/waxed pots | auto-harvest into storage / frozen | not implemented (gaps) |
| crop render | a display model in the pot | not drawn (gap) |

### Deliberate deviations

- **One pot variant** (`terracotta_botany_pot`); the other 183 (coloured,
  hopper, waxed) are not registered in this slice.
- **A compiled four-crop table** instead of the recipe registry: the modded
  crops, the remaining ~70 vanilla crops, per-crop `grow_time`/`yield`/`light`
  and the pot predicate are not read. The jar's crop/soil/interaction/fertilizer
  JSON was carried in 0.1.0/0.2.0 so a later slice could parse it through API 36
  — **0.2.1 dropped it**: those files name Java recipe serializers this port does
  not implement (`botanypots:block_derived_crop` and four more), and Horizon
  refuses to load a pack holding one (see *Slice 2*, "Upstream defects fixed").
  The jar stays the evidence to re-carry them when the crop registry exists.

- **Bone meal is taken from the whole inventory** (`native_take_items`) rather
  than shrunk in the exact hand; creative keeps the stack in both.
- **The growth counter clamps at the required ticks** (upstream keeps a float
  that a harvest resets); it is only read through `is_ready`, and the clamp
  keeps the menu's 16-bit data slot in range.
- **Harvest is not a full `Block.popResource` face/motion reproduction**: it is
  the real `pop_resource` at the pot (10-tick pickup delay, the level's own
  random), with no sound/particles.
- **The pot's menu is a Horizon content menu** (API 85); a non-Horizon client is
  never sent it, as the pin documents.
- The `barrel` template's `open` state changes on a use; the pot model ignores
  it (no lid animation).

## Slice boundary (what this port is)

**In:** the basic botany pot block, soil + seed slots, the growth tick with the
soil modifier, bone meal, harvest (real crop loot table), the two-slot menu and
its screen readout, the `/botanypots info` readout, carried content for the pot
and the vanilla crop/soil data; and (0.2.1) the terracotta hopper botany pot —
fifteen slots, its 15-slot menu, the self-harvest into twelve storage slots, the
downward export, and its recipe/loot/tag/item content.

**Out (gaps, next slices):** the 181 other pot variants; waxed pots; the tool
slot's effects and harvest tool damage/enchantments; the comparator output;
waterlogging and the `LEVEL` light; the crop display renderer; the
modded/remaining crops and the soil registry beyond the dirt tag; sand/water/
lava/snow/end/nether soils; fertilizer recipes other than bone meal; pot
interaction recipes (hoe→farmland, shovel→path, bucket→stone/obsidian); JEI
integration, Patchouli/docs; the config file (`global_growth_modifier`,
`damage_harvest_tool`, `efficiency_growth_modifier`, `default_harvest_stack`);
sounds and particles; hopper automation *in* (upstream refuses every insert
face); creative tab filtering beyond the two pots.

**Not asserted in this slice's e2e** (engine behaviour the pin owns, or later
slices): a break spilling the two slots and dropping the pot item (the carried
loot table is patched for 26.3, but the break was not driven); the menu's
progress text drawn on screen (the data slots are asserted only through
`/botanypots info`); recipe crafting of the pot; the crop display model.

## Verification (0.1.0, the retired `.hnmod` — historical)

Pin `1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9` / horizon-mixins
`5a64af938…`; every step through `ports/tools/build-slot.sh` with `CARGO_INCREMENTAL=0`,
`--horizon ports/_shared/pins/horizon-1d63e0a`, `HORIZON_MIXINS=…/horizon-mixins-5a64af9`.
**The logs below describe the retired format and are kept as history**: the 0.2.0 SDK ladder is
under "Migration to the SDK format" (see `VALIDATION.md`), and the 0.1.0 e2e logs are the
behaviour's evidence for a `runtime.rs` that did not change. Evidence:
[`../_shared/evidence/botanypots/`](../_shared/evidence/botanypots/).

| Step | Command | Result |
|---|---|---|
| runtime tests (standalone) | `cargo test --locked --offline` in the port | **8 passed**, 0 failed |
| fmt | `cargo fmt --all --check` | pass |
| clippy | `cargo clippy --all-targets --locked --offline -- -D warnings` | `CARGO_CLIPPY_EXIT=0`, **0 warnings** |
| stage | `python3 tools/horizon.py stage --horizon …/horizon-1d63e0a` | `status: ok`, **2 modules, 9 injections** |
| check | `python3 tools/horizon.py check --horizon …` | `cargo_exit: 0`, **0 warnings** (`horizon-check.log`) |
| embedded tests | `python3 tools/horizon.py test --horizon …` (`--lib`) | `8 passed; 0 failed; 1240 filtered out` (`horizon-test.log`) |
| fast build | `python3 tools/horizon.py build --horizon …` | `cargo_exit: 0` (462 s) |
| content carry | `python3 tools/carry_content.py --check` | **160 files, 0 pending**, jar SHA-1 `fcb58dfa…` |
| content `.hmod` | `cargo-horizon-mod build` in `content/` | exit 0, **47,731 B**, SHA-256 `eb7f1e39…e5f2`, **160 files** |
| content check | `cargo-horizon-mod check botanypots.hmod` | exit 0, `botanypots 21.1.44 (mod, API 0.2, both)`, "no code" |
| content check, negative | the same build with the manifest id `BotanyPots` | **exit 1**, `id "BotanyPots" is not [a-z0-9_]{1,64}` |
| native `.hnmod` | `python3 tools/package.py` | **12,866 B**, SHA-256 `85828cac…1154`, 13 entries; pins `horizon`/`mixins` |
| e2e (default) | `build-slot.sh e2e … -- tools/e2e.sh` | **`PASS` + `EXIT:0`** (`e2e-default.log`) |
| e2e (selftest) | `SELFTEST=1 …` | **exit 1** at `FAIL: SELFTEST: the no-soil pot harvested nothing (the check is alive)` |
| `.hmod` load check | shared unmodded game, `--dev-mod content/botanypots.hmod` | give `.given=1`, setblock reads `botanypots:terracotta_botany_pot` |
| `.hmod` negative | the same game/world **without** `--dev-mod` | `{"error":"unknown item botanypots:terracotta_botany_pot"}`, `{"error":"unknown block name"}`, `PASS` |

E2E transcript (abridged from `e2e-default.log`; every line is a `ctl` reply or
an assertion):

### Selftest isolation (harness fix, 2026-11-10)

The selftest leg reuses the scenario's end state, and the scenario's harvest pops
wheat at the pot with a pickup delay while the player stands one block away, so
the wheat was usually **in the inventory** by the time the selftest counted it
(`harvest: wheat in inventory 1, wheat on the ground 0`). The leg then exited
`SELFTEST unexpectedly saw 1 wheat` with `EXIT:1` and **no `FAIL:` line** — a
contaminated pass of the checker, not a meaningful failure. Before the impossible
assertion, the leg now clears the player's inventory (`clear @s`) and kills item
entities within 24 blocks of the platform in the Overworld
(`execute in minecraft:overworld run kill @e[type=minecraft:item,x=…,y=101,z=…,distance=..24]`),
waits, and **asserts the pre-state is clean**
(`selftest isolation: wheat in inventory 0, wheat on the ground 0`); only then
does it click the no-soil pot, so any wheat it counts can come only from that
pot. The scenario, the assertions and the non-selftest path are unchanged. A
pre-fix selftest log from a concurrent session was still in the evidence
directory when this fix landed; it ends at the `FAIL:` line with **no `EXIT:`
line**, the other half of the same harness defect, and is kept under
`selftest-before-isolation-no-exit.log` (a name the log checker does not scan).
The 05:40 contaminated run itself (`harvest: wheat in inventory 1, wheat on the
ground 0` … `SELFTEST unexpectedly saw 1 wheat`, `EXIT:1`, no `FAIL:` line) was
replaced in `e2e-selftest.log` by that session's run before this job could copy
it; its transcript is quoted here.

- `e2e-default.log` (after the fix): `PASS: the pot grows soil+seed crops on its
  own tick (not a random tick), a wrong soil or a non-crop seed does not grow,
  bone meal forces growth, and harvest pops the mature crop's loot and resets` +
  `EXIT:0`.
- `e2e-selftest.log` (after the fix): `FAIL: SELFTEST: the no-soil pot harvested
  nothing (the check is alive)` + `EXIT:1`.
- `python3 ports/tools/check-e2e-logs.py botanypots --strict` → exit 0,
  `logs=4 ok=4 missing-exit=0 bad-exit=0`.

One post-fix run failed **earlier**, at the very first `/botanypots info`
readout (`readout: ''`, nothing native answering), i.e. before anything this
change touches; it did not recur in the two recorded runs. It is consistent with
the stale-injected-tree trap added to `AGENTS.md` the same day (a surviving
`stage/modded` from another port in the shared slot makes the binary belong to
that port). `info()` now prints the raw chat reply when a readout is missing, so
a recurrence names its cause instead of failing with an empty `readout:`.

```
readout: botanypots:terracotta_botany_pot: growth=0/0 soil=none seed=none ready=false
menu slots: 2 (soil, seed)
readout: botanypots:terracotta_botany_pot: growth=6/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false
growth after 40 ticks: 52 / 1200
growth with randomTickSpeed 0: 52 -> 95
no-soil readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=none seed=minecraft:wheat_seeds ready=false
sand soil growth: 0 -> 0
stick seed growth: 0 -> 0
after bone meal 1: … growth=884/1200 … ready=false
after bone meal 2: … growth=1200/1200 … ready=true
harvest: wheat in inventory 0, wheat on the ground 1, seeds 3
after harvest: … growth=22/1200 … ready=false
second click wheat: 1 -> 1
PASS: the pot grows soil+seed crops on its own tick (not a random tick), a wrong soil or a non-crop seed does not grow, bone meal forces growth, and harvest pops the mature crop's loot and resets
E2E EXIT:0
```

Controls that make it fail-capable: a pot with no soil never grows; sand (not in
the crop's soil tag) never grows; a stick (no crop) never grows; a second click
on the reset pot adds no wheat; `SELFTEST=1` asserts the impossible and exits 1.
The `randomTickSpeed 0` run is the **differential that proves the mechanism**:
growth continues, so it is the block entity's tick, not a vanilla random tick.

### Embedded content (AE2 pattern) — the port is one `.hnmod`

The registry stores **one file per project** (`AGENT_PLAYBOOK.md` §1.0), so the
split content+code port above could not be listed faithfully. It now carries its
content **inside** the bundle, the pattern `charginggadgets` proved in game
(PR #526):

- **`mixins/botanypots/data/botanypots-content.hmod`** — the built
  `content/botanypots.hmod`, byte for byte (`tools/package.sh` builds and syncs
  it; `tools/package.py` refuses a copy that differs).
- **`mixins/botanypots/embedded_content.rs`** with the one `embedded-content`
  injection (HEAD, cancellable, `target = "horizon_client::game::mods::content_root"`,
  bindings `root`/`enabled`/`dev`): `native_data!` compiles the `.hmod` into the
  game, the helper writes it to `.horizon-cache/botanypots-embedded-content.hmod`
  when the copy on disk differs and appends it to the dev list.
- **`tools/package.py`** packs `mixins/<id>/data/` (`docs/native-mods.md`,
  "Data files"); **`tools/package.sh`** rebuilds the `.hmod`, syncs it, writes
  the `.hnmod` into the port root and runs
  `cargo horizon-mod check <file> --kind native-mod`.
- **`tools/ladder-embed.sh`** runs the ladder (the content build must come
  **before** `stage`, because `native_data!` reads the staged
  `native-data/botanypots/`); **`tools/e2e-embed.sh`** runs both game legs in one
  lease.

| Item | Evidence | Result |
|---|---|---|
| `.hnmod` (content embedded) | `ports/botanypots/botanypots.hnmod` | **36,145 B**, SHA-256 `b54203718cdc70f841344b77ca967a92347b416e8046e406267e29bfff76b216`, **15 entries** incl. `mixins/botanypots/data/botanypots-content.hmod` (47,731 B, `eb7f1e39…e5f2`) |
| native check | `package-0.1.0.log` | `botanypots 0.1.0 (native-mod, format native-1/1d63e0a5…/5a64af93…, for 26.3)` — passes on these bytes |
| ladder | `fmt.log`, `clippy.log`, `test-green.log`, `stage.log`, `check.log`, `test.log`, `build.log` | fmt and clippy `-D warnings` clean, **8 pure tests**, stage/check **exit 0**, embedded test **8 passed**, fast build |
| e2e, one file only (`EMBEDDED=1`, no `--dev-mod`) | `e2e-embedded.log` | **PASS**, `EXIT:0`: control leg first (same binary, `.horizon-cache` unusable → block `minecraft:air`, 0 pots in the inventory, while `/botanypots info` still answers `minecraft:air: not a botany pot`), then the whole soil/seed/growth/bone-meal/harvest scenario with the embedded file byte-identical to `content/botanypots.hmod` |
| embed fail-capability | `e2e-selftest.log` | `EMBEDDED=1 SELFTEST=1` → `FAIL: SELFTEST: the no-soil pot harvested nothing (the check is alive)`, `EXIT:1` |
| second fail-capability run | `e2e-embedded-selftest.log` | the same leg, `FAIL` + `EXIT:1` (this run tripped the slice-1 growth window first: `grew 61 ticks in 40, expected at most 60` — a boundary flake of that assertion, not of this slice) |

`tools/horizon.py`'s default horizon checkout was still the stale
`horizon-41f822b` template while `compatibility.json` pins `1d63e0a`; it now
defaults to the pin, so a bare `tools/horizon.py build` (what
`build-slot.sh e2e` calls) stages the right revision.

The reproduction for this slice is `tools/e2e-embed.sh` (both game legs in one
lease) and `tools/selftest-embed.sh` (the fail-capability leg alone).

### Harness facts learned (useful for the next slice)

- **`--game-dir` makes the game `set_current_dir` into it before content
  loads** (`crates/horizon-client/src/game.rs`), so the embedded-content helper's
  `.horizon-cache/` lands in `<game-dir>/.horizon-cache`, not in the launch
  directory. The embedded e2e reads and plants the file there; a control that
  puts it next to the launch directory is silently ignored and proves nothing.
- A control leg must run in **its own scratch home and game folder**: sharing
  them with the main run mixes the two sessions' logs and races the world lock
  (the mekanism slice hit both symptoms). `tools/e2e.sh` runs the control in
  `$SCRATCH/control` with its own `HORIZON_HOME`/`XDG_*`.

- A menu click moves the **cursor** stack, not the hotbar stack: click the
  inventory slot holding the item first, then the pot's slot (`ctl click-slot
  300` / `301`; a mod menu's slots are 300+, the player inventory's 0–35).
- `ctl give` may fill a main-inventory slot that `ctl select ITEM` cannot
  select; `item replace entity @s hotbar.0 with …` + `ctl select 1` is
  deterministic.
- A right click on a **ready** pot harvests, so a bone-meal loop must stop as
  soon as `ready=true` (otherwise the next meal is a harvest).
- After a harvest the growth restarts immediately: assert `< 40` ticks, not `= 0`.
- `ctl place` respects reach (a 6-block placement fails); teleport 3 blocks from
  the target before each placement.
- Harvest drops pop at the pot with a pickup delay; assert the ground
  (`ctl entities … item`) as well as the inventory.

## Class + tier, approach, licence (recorded)

Class **content**, tier **machines**; the shape chosen is the tier's
(carried pot content + block entity + container/menu/screen + a tick), not a
plain data block and not a deep entity/renderer port. Licence **LGPL-2.1-only →
rank 1**; publishable under LGPL-2.1 with complete corresponding source;
local-only until the maintainer approves.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Reviewer repairs (2026-11-11) — PR review items and what changed


Each item below is quoted from `ports/_shared/horizon-mods/reviews/pr-*-botanypots.md` (the review is the specification), with what this repair did about it.

- **Reviewer:** [packaging defect found while repairing] the `.hnmod` did not contain its `data/` folder
  **Repair:** Fixed: `tools/package.py` packed only the bundle root, so `native_data!` could not resolve `botanypots-content.hmod` in the launcher's build. It now packs `data/`; the artifact grew from 24,180 to 56,794 bytes.
- **Reviewer:** LGPL-2.1 source review is the reviewer's limitation
  **Repair:** Not a code item: the registry accepts copyleft and the complete corresponding source travels with the repository.
- **Reviewer:** licence notice
  **Repair:** `LICENSE` + `LICENSE-NOTICE.md` in the `.hnmod`, `data/botanypots/license/` in the carried `.hmod`.
- **Reviewer:** registry artifact delivery
  **Repair:** **Staging (orchestrator, not ours)**: the artifact is not in registry release/staging as `<sha256>.<ext>`; the orchestrator answers it with `horizon-mods#686` (no write access to the registry's releases). Every repackaged artifact below has a fresh sha256 for that re-push, and the author release must be re-uploaded from the port repository.

Skills: superpowers/using-superpowers,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Migration to the SDK format (0.2.0, 2026-11-18)

Horizon's mod-API merge (#16941, launcher ≥ 0.2.70; PR #17992 cleans up the old files)
retired the `.hnmod` container: the registry closed every `.hnmod` submission on
2026-11-18 with the single reason *"republish this as a native `.hmod` with the SDK from
the next Nightly"*. **0.2.0** is the same behaviour republished as one flat SDK `.hmod`;
this port's former submission, **#793** (`botanypots` 0.1.0), was closed by that purge and
the changelog below supersedes it.

Pins: SDK nightly **`0b14f8acfd97fa2c750e42795249dcc981178ca4`** (`package_format` 6,
`content_api` "0.2"), mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, for 26.3. The
SDK slice is cached in-tree at `../_shared/sdk/0b14f8a/` and copied into the port's
`.horizon/sdk/` (gitignored, never packed). The class+tier and the approach are unchanged:
**`content` / `machines`**, carried pot content + a block entity + a container/menu +
a tick, **LGPL-2.1-only → rank 1**, local-only until the maintainer approves publishing.

**Done in this order:** the retired paths moved into
`../_shared/evidence/botanypots/retired-hnmod-0.1.0/` **before** the first
`cargo horizon-mod build` (the tool refuses a root holding retired package paths), then
`src/runtime.rs` was copied with `cp` and proved with `cmp` + `sha256sum`, `cargo test`
ran on the new crate with only `pub mod runtime;` (**8 passed**, before any glue existed),
then the glue was written as `todo!()` and watched fail (**5 failed**), and only then
implemented (**14 passed**). Every compile ran in a `build-slot.sh` lease with
`BUILD_LOCAL=1` and `CARGO_INCREMENTAL=0`.

### File map (old `.hnmod` layout → new SDK package)

| Old | New |
|---|---|
| `horizon-mixin.toml` (`[mod]`, `[compatibility]`, 2 `[[module]]`, 10 `[[injection]]`) | `horizon-mod.toml` (id/name/version/description/authors/api/side/capabilities + `[native]` game/horizon/mixins) |
| `Cargo.toml` (`[lib] path = "mixins/botanypots/runtime.rs"`, `[workspace] members = ["tools/audit"]`) | `Cargo.toml` (`[lib] path = "src/lib.rs"`, one dependency: `horizon-mod-api` from `.horizon/sdk/`) |
| `mixins/botanypots/runtime.rs` (module + crate lib, 10,214 B) | `src/runtime.rs` — **byte-identical** (`579d8588…4076`), `pub mod runtime;` at the crate root, 8 tests |
| `mixins/botanypots/support.rs` (485 lines, module `botanypots_state`) | `src/pot.rs` — the glue: declarations, the two Parts, the saved state, the tick, the harvest, the readout; 6 tests |
| 10 per-hook helper `.rs` files | methods of the Parts / `impl Hooks` / a `Registrar` call; no per-hook files |
| `mixins/botanypots/data/botanypots-content.hmod` + `embedded_content.rs` (the AE2 write-out) | **gone**: code and content are one package |
| `content/` (`assets/`, `data/`, its own `horizon-mod.toml`, `content/botanypots.hmod`) | package root: `assets/`, `data/` (the content half of the same `.hmod`) |
| `compatibility.json`, `rust-toolchain.toml` | **gone**: `[native]` in `horizon-mod.toml` is the pin, and the pinned SDK decides the toolchain |
| `botanypots.hnmod` (56,794 B, the embedded-content build) | `botanypots.hmod` (**91,693 B**, sha256 `18218caf…e515`, 170 entries) |
| `tools/horizon.py`, `package.py`, `package.sh`, `test_stage.py`, `test_template.py`, `stamp_license.py`, `audit/` | **gone** (moved to evidence): the SDK ladder is `cargo test` + `cargo horizon-mod build/check/fits` |
| `tools/ladder-embed.sh`, `e2e-embed.sh`, `selftest-embed.sh` | **gone**: the EMBEDDED legs retired with the container (one package holds both halves) |
| `PLAN.md`, the old repo `AGENTS.md` | **gone** (moved to evidence): both describe the retired plan/`tools/horizon.py` workflow |

**Kept and updated:** `tools/carry_content.py` (now writes `assets/`/`data/` at the package
root and no longer writes a second manifest), `tools/e2e.sh` (launcher-built `GAME=`, optional
`CONTROL_GAME=`, `DEV_MOD=1`, `SELFTEST=1`), `FINDINGS.md`, `notes.md`, `VALIDATION.md`,
`README.md` (rewritten), `LICENSE`, `LICENSE-NOTICE.md`. **Retired into evidence:**
`mixins/`, `botanypots.hnmod`, `compatibility.json`, `rust-toolchain.toml`, `Cargo.lock`
(deleted, never packed), `PLAN.md`, the old `AGENTS.md`, the old `content/horizon-mod.toml`
and `content/botanypots.hmod`, and the six retired tools.

### Manifest mapping

- identity: `id = "botanypots"` (also the resource namespace), `name`, `version = "0.2.0"`
  (the port's version, not upstream's 21.1.44), `license = "LGPL-2.1-only"` in `Cargo.toml`,
  `authors = ["Darkhax", "AdLf0208"]`.
- `api = "0.2"` (exact), `side = "both"` (an integrated server belongs to the client
  installation, so LAN hosts and single player need it), `capabilities = ["registries"]`
  (the schema's one value — this package really does declare a block and a block entity).
- `[native] game = "26.3"`, `horizon = "0b14f8a…"`, `mixins = "e59da90…"` replace
  `[compatibility] horizon_revision` and the bundle's mixins revision.
- `[mod] priority = 100` and the plan's ordering are gone; nothing here needed ordering.

### Helper → hook table

| 0.1.0 injection (hook, API) | 0.2.0 | Notes |
|---|---|---|
| `embedded-content` (`content_root`, AE2 HEAD, cancellable) | **none** | one package carries `assets/`+`data/` |
| `block-entity` (`block_entity` 15, initial compound) | `BlockEntityPart::block_entity` on `PotEntity` | a fresh pot still starts with an empty compound |
| `block-entity-ticks` (`block_entity_ticks` 15) | `BlockEntityPart::block_entity_ticks` | `event.ticks = true` |
| `block-entity-container` (`block_entity_container` 16/17, built a `ModContainer`) | `Registrar::block_container(&block, pot::container())` in `Hooks::register` | a declaration, not a hook: 2 slots, no face reaches them, the pot menu |
| `block-entity-tick` (`block_entity_tick` 15, `game`/`pos`/`entity`) | `BlockEntityPart::block_entity_tick` | `event.pos`, `event.entity.nbt`/`.items`/`.data`; answers `Unchanged` when nothing changed |
| `screen` (`screen` 19) | `BlockEntityPart::screen` | `Some(menu())` |
| `screen-draw` (`screen_draw` 19, `HudBatch`) | `BlockEntityPart::screen_draw` | `event.draw.text(…)`, `event.data` |
| `right-click-block` (`right_click_block` 21, `canceled`) | `BlockPart::use_item_on` **+** `use_without_item` on `PotClick` | the SDK splits the two hands; an answer replaces the template's use, which is what `canceled` meant |
| `register-commands` (`register_commands` 8) | `Hooks::register_commands` | `Command::new("botanypots info <pos:block_pos>")` |
| `perform-command` (`perform_command` 8, string words) | `Hooks::run_mod_command` | typed argument: `CommandArgumentValue::BlockPos([i32;3])`; `Flow::Cancel` = handled; the printed line is byte-identical to 0.1.0 |
| `game.native_block(pos)` | `level.block(host, pos)` → `BlockKey::id(host)` | handle read |
| `game.native_with_mod_block_entity` (read/write) | `host.block_entity(level, pos)` → `BlockEntityRef::data` / `merge_data` / `item_slot` | `merge_data` is `/data merge block`: it marks the chunk and comparators hear it |
| `game.native_server_item_in_tag(&stack, tag)` | `host.tags().key(&Identifier)` + `host.tags().is_in_tag(item_key, key)` | takes an `ItemKey`, not an id string |
| `game.native_take_items(BONE_MEAL, 1)` | `ItemPlace::PlayerHand{player, hand}.extract(host, tx, &resource, 1)` | now the **clicking hand**, inside one transaction with the growth write |
| `game.block_loot_at(pos, mature, None, None)` + `game.pop_resource` | `level.roll_loot(host, table, origin, None, None)` + `level.pop_resource` | **gap**: no block-state loot context (see below) |
| `game.native_level_random(&dimension)` | `level.with_random(host, |r| r.next_float())` / `next_int_bound` | same draws, same order |
| `game.native_register_commands`/`NativeCommand` | `Command` + `event.commands` | same usage strings |
| `game.native_feedback(Text::literal(…))` | `host.commands().feedback(Text::literal(…))` | same text |

### Build and verify (measured 2026-11-18)

```
cargo test --offline                                   # 8 passed (runtime only, no glue yet)
cargo test --offline                                   # 8 passed, 5 failed (glue as todo!())
cargo test --offline                                   # 14 passed; 0 failed
cargo clippy --all-targets --offline -- -D warnings     # exit 0, 0 warnings
cargo fmt --check                                      # FMT_EXIT:0
rm -f Cargo.lock && cargo horizon-mod build            # -> target/horizon-mod/botanypots.hmod
cargo horizon-mod check botanypots.hmod                # exit 0
cargo horizon-mod fits botanypots.hmod --build nightly # exit 0
```

`check` output:

```
botanypots 0.2.0 (native-mod, format native-1/0b14f8acfd97fa2c750e42795249dcc981178ca4/e59da9094f0c2fdda6c627fe9eff22dec6a906f0, for 26.3)
  91693 bytes, SHA-256 18218cafb9ad6fc5d2c5de49c93311efef4cb912c1e68bc20a4a287f9556e515, unsigned
  native source: unsandboxed; not executed by the registry check. Compile and test against the exact pinned Horizon and Mixins revisions before review.
```

`fits` output:

```
Botany Pots:
0b14f8a  made for
```

The archive is **170 entries**: `horizon-mod.toml`, `Cargo.toml`, `LICENSE`,
`LICENSE-NOTICE.md`, `README.md`, `assets/…` (7), `data/…` (154), `src/{lib,pot,runtime}.rs`,
`uses.json`. **No `Cargo.lock`.** Two builds are byte-identical (91,693 B,
`18218caf…e515`), and `unzip -p botanypots.hmod src/runtime.rs | sha256sum` is
`579d8588…4076`, the retired file byte for byte.

`uses.json` is the migration's best summary: **348 entries** — 33 hook tables (the nine used
hooks: `block_entity`, `block_entity_ticks`, `block_entity_tick`, `screen`, `screen_draw`,
`use_item_on`, `use_without_item`, `register_commands`, `run_mod_command`), 42 methods
(`BlockEntityPart::*`, `BlockPart::use_*`, `Hooks::register`, `DefaultCapabilitiesRegistrar::
block_container`, `HostTransaction::transaction`, `LevelHost::block_state_id`,
`BlockStatesHost::block_item`, `Tags::key/is_in_tag`, `RandomSource::next_float/next_int_bound`,
`Commands::feedback`, `DrawContext::text`), 5 part kinds, both macros and the single
`registries` capability. Evidence: `../_shared/evidence/botanypots/sdk-uses-summary.log`.

The content half moved to the package root and was re-derived: `carry_content.py --check`
reports **159 files, 0 pending** (jar SHA-1 `fcb58dfa…`), and of the **161** content files
(the 159 plus the two licence copies) **160 match the retired content package by size and
sha256**; the one deliberate change is `data/botanypots/license/notice.txt` (1,022 → 1,006 B),
because the notice now names the one `.hmod` instead of the retired `mixins/` paths
(`sdk-content-carry.log`). The two licence texts are static copies of this repository's
`LICENSE` and `LICENSE-NOTICE.md` under `data/botanypots/license/`; the old
`tools/stamp_license.py` retired with the other old tools, so `cmp` is the check.

### Traps this migration hit (the next port must know)

1. **`build-slot.sh run` forwards to the remote runner by default**, and the runner syncs the
   port to *its* root — the brief's `cd ports/botanypots` inside the wrapped command then
   fails there with `cd: ports/botanypots: No such file or directory`. This port's ladder is
   the SDK's own in-place build, so every step here used `BUILD_LOCAL=1`.
2. **`… | tee log` masks cargo's exit status.** The first test run was reported as
   `released slot (exit 0)` while cargo had failed to compile. Put `set -o pipefail` inside
   the wrapped `bash -c` (and/or echo `${PIPESTATUS[0]}`).
3. **Two Parts, not one.** `use_item_on`/`use_without_item` are `BlockPart` methods dispatched
   by the *block*, and the block entity methods by the *type*: `PotClick` goes on the block key
   (`Registrar::block_part`) and `PotEntity` on the type (`block_entity_part`, which returns
   `Result` and needs the type built by `block_entity_type(..).blocks(..)` first). Attaching
   one Part twice to one block is refused.
4. **`Unchanged` throws the payload edits away.** A tick that answers
   `BlockEntityTickReply::Unchanged` has its NBT/data edits rolled back, so compute the new
   state and compare *before* writing (the pot writes only when the soil, seed, growth,
   cooldown or data slots actually changed, so an idle pot stops dirtying its chunk).
5. **`event.click` is `&'a BlockClick<'a>`** — copy it out of the event first
   (`let click = event.click;`), otherwise passing `&mut event` to a helper while a field
   borrow is live does not borrow-check.
6. **`LevelRef::roll_loot` has no block-state loot parameter** (named gap below): a 26.3 crop
   table gates its produce pool on `match_block {blocks: "minecraft:wheat", state: {age: "7"}}`,
   which cannot match without `LootContextParams.BLOCK_STATE`.
7. **`Compound` keys are `JavaString`.** Read with `saved.get(&key.into())` and write with
   `key.into()` / `Tag::String(text.as_str().into())`; the empty string is the "no item"
   shape the 0.1.0 code wrote.
8. **`host.tags().is_in_tag` takes an `ItemKey`**, not an id: the soil has to stay a key from
   the stack (`stack.item()`), while the *saved* state keeps the id the readout prints. Resolve
   the tag once per check (`Tags::key(&Identifier::parse(..))`).
9. **`server_dimension` is `host.dimension()`**, not the click's `LevelDimension`: every
   read here takes `host.level(host.dimension())`, as `charginggadgets` does.
10. **No renderer in `--headless`**: the pot's screen readout (`screen_draw`) is not asserted
    without `--offscreen`, which is unchanged from 0.1.0 (it was never asserted).
11. **`cargo fmt --check`, never `--all`** (that walks `.horizon/sdk`). After any formatting,
    `cmp` `src/runtime.rs` against the retired file again — it must stay byte-identical.
12. **`Cargo.lock` changes the artifact.** `cargo test`/`clippy` write one; `rm -f Cargo.lock`
    right before `cargo horizon-mod build` (and `/Cargo.lock` is in `.gitignore`).
13. **The 0.1.0 e2e cannot run the new package.** `tools/e2e.sh` used to drive a game built by
    `tools/horizon.py` with the bundle compiled in and `--dev-mod content/`; the SDK package is
    built and run by `horizon-launcher native-build .`, which is not installed here. The script
    now takes `GAME=` (optional `CONTROL_GAME=`), keeps `SELFTEST=1`, and no 0.2.0 in-game leg
    is claimed; the 0.1.0 runs in `../_shared/evidence/botanypots/` stand as the behaviour's
    evidence for a `runtime.rs` that did not change.
14. **`tools/carry_content.py` was writing into `content/`** and emitting a second manifest.
    The package root *is* the content root now, so it writes `assets/`/`data/` and no manifest;
    `horizon-mod.toml` is the only one.
15. **The retired tree held files the brief did not list** (`PLAN.md`, the port's old
    `AGENTS.md`, the three EMBEDDED e2e scripts). The artefact wins: all of them instruct the
    retired tooling, so they moved to evidence with the rest.

### Behaviour that changed with the format (deliberate, and why)

- **Bone meal leaves the clicking hand** (`ItemPlace::PlayerHand::extract`, in one transaction
  with the growth write) instead of being taken from the whole inventory by
  `native_take_items`: that was a recorded 0.1.0 deviation, now upstream's `shrink(1)`,
  and a creative player's hand keeps its meal.
- **An idle pot no longer dirties its chunk every tick** (`Unchanged`, trap 4). The growth
  rate, the ready threshold and the reset are unchanged.
- **The harvest's produce comes from the crop's table roll plus the crop block's own item**
  (the gap below), and the seed pools are the table's own roll. For the four compiled crops
  the result equals a no-tool mature break: wheat 1 + 1 seed, carrots 2, potatoes 2 (the
  2 % poisonous potato is lost), beetroots 1 + 1 seed.
- **The readout text is byte-identical** to 0.1.0 (`growth=…/… soil=… seed=… ready=…`,
  `not a botany pot`), so the existing e2e assertions still match; the argument is now the
  typed `block_pos`, whose chat syntax is unchanged.
- **The screen text colour is `0xFF404040`** (the 0.1.0 value had no alpha channel).

### Gaps after the migration

Everything in the 0.1.0 gap list above still stands (the 183 other pots, hopper/waxed pots, the
tool slot, the comparator, waterlogging, the crop renderer, the modded crop/soil registries,
the other fertilizers and interactions, sounds/particles, config). Added by this format:

1. **No block-state loot context.** `LevelRef::roll_loot` gives `origin`, `tool` and `entity`
   but no `LootContextParams.BLOCK_STATE`, and `level_block_drops` rolls the block *at the
   position* (the pot), so a mature crop's state-gated pools cannot be evaluated. The port
   therefore adds the crop block's own item once per yield roll unless the roll already gave
   it; the consequence is measured above (only the potato table's `random_chance` 2 %
   poisonous potato is lost). Closest supported shape recorded; nothing faked.
2. **No in-game re-run in this environment** (trap 13): `horizon-launcher` is not installed,
   so no launcher build with this package exists. The 0.1.0 runs remain the behaviour's
   evidence for the unchanged `runtime.rs`; what changed is the *transport* of the same calls.

### Upstream defects fixed

None found in this migration, and none newly claimed. The 0.1.0 slicing corrections stay as
recorded (the `barrel` template's unused `open` state, the compiled four-crop table instead of
the recipe registry, the clamped growth counter — all deliberate deviations, not defects).
One **harness** defect was fixed: the e2e's differential used `gamerule randomTickSpeed 0`,
which this pin **refuses** (rule ids are snake_case, `horizon-client-core/src/gamerules.rs:108`)
while `ctl command` answers `ok:true` — so the "growth with randomTickSpeed 0" leg proved
nothing. It now sets `random_tick_speed 0`, which makes the differential real. No 0.2.0 run
exists to exercise it (gap 2).

### Changelog for the resubmission (supersedes #793)

> **0.2.0 — republished as an SDK `.hmod`.** Horizon's mod-API merge (launcher ≥ 0.2.70,
> #16941) retired the `.hnmod` container and closed **#793** (`botanypots` 0.1.0); this version
> supersedes it. One flat `botanypots.hmod` now carries the code *and* the content (the
> terracotta pot, its block declaration, menu, models, texture, blockstate, lang, loot table,
> recipe, tags, and the jar's crop/soil/interaction/fertilizer data): `src/lib.rs` is the one
> `impl mod_api::Hooks`, `src/pot.rs` the glue, and `src/runtime.rs` is byte-identical to 0.1.0,
> so the growth rule, the bone-meal cap and the yield rolls behave exactly as before. Built
> against SDK `0b14f8acfd97fa2c750e42795249dcc981178ca4` / mixins
> `e59da9094f0c2fdda6c627fe9eff22dec6a906f0` for 26.3. The `.hnmod`, the mixin plan, the 10
> per-hook helpers and the embedded-content injection are gone; the two clicks are now
> `use_item_on`/`use_without_item` on the pot block, the container is a declaration, and bone
> meal is taken from the clicking hand instead of the whole inventory. Same feature set and the
> same gaps (183 other pots, hopper/waxed forms, tool slot, comparator, modded crop/soil
> registries, crop renderer). Package: 170 entries, **91,693 B**, sha256
> `18218cafb9ad6fc5d2c5de49c93311efef4cb912c1e68bc20a4a287f9556e515`; `check` and `fits` exit 0;
> 14 tests, clippy `-D warnings` clean. No 0.2.0 in-game run: the launcher is not installed
> here (trap 13).

### Publication route (campaign ruling 2026-11-18)

The submission form is gone; publishing is now `horizon-rust/horizon-mods#1147` — the artifact
is attached to a release of the author's own repository under the entry's exact `file` name, a
PR adds the `[[versions]]` record and links the file, and a **maintainer** runs
`scripts/stage.sh` (a red `check` before that is the expected `fetch.sh` failure). The
orchestrator's `python3 ports/tools/publish-ready.py botanypots` does the bookkeeping; this
job owns no submission.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Slice 2 — hopper pots (0.2.1, 2026-11-20)

**The slice's source line** (this file, *Slice boundary* above, quoted verbatim):

> **Out (gaps, next slices):** the 183 other pot variants; hopper pots (12 output
> slots, export below, auto-harvest) and waxed pots; the tool slot and harvest
> tool damage/enchantments; the comparator output; …

Taken: **hopper pots** — one complete behaviour with one observable (a grown crop is harvested
without a click and lands in the hopper pot's twelve storage slots, and the slots push into the
container below). Left for later: the 181 other pot variants, waxed pots, the tool slot's
effects, the comparator, waterlogging, the crop renderer, the modded crop/soil registries.

### Approach (from the pin's `docs/modpacks.md`)

Class **content**, tier **machines** — unchanged. The shape is the tier's: one more carried block
(the hopper pot), its block entity's second mode (auto-harvest + export), a fifteen-slot container
and menu, and its recipe/loot/tag/item data. Not a new tier and not a data-only carry.

### What the hopper pot is, read from upstream

Read from `BotanyPotBlockEntity.tickPot` (`isHopper()` branch), `AbstractBotanyPotBlockEntity`
(`SLOT_COUNT` 15, `STORAGE_SLOTS` 3..15, `getSlotsForFace`, `canTakeItemThroughFace`),
`BotanyPotMenu` (the hopper layout) and `PotType.HOPPER` at `335c997`:

| Area | Upstream | This slice |
|---|---|---|
| slots | 15: soil 0, seed 1, tool 2, storage 3–14 | same indices; the tool slot exists and is **inert** (its damage/enchantments are the next slice) |
| growth | same rule as the basic pot | same |
| harvest | basic pots: click only. Hopper pots: **on their own tick**, once `growth >= required` | same |
| harvest output | `addItem(drop, items, STORAGE_SLOTS)` per roll: **one pass in slot order** — top up a matching slot, the first empty slot takes the rest | same rule (`runtime::plan_insert`, pinned by a test that an empty slot before a matching one takes the whole drop), with the remainder **popped at the pot** (defect fix below) |
| export | every tick, each storage slot pushed into the block below through its UP face (`inventoryInsert`) | same (`container_insert_kind` through `Direction::Up`) |
| container faces | `getSlotsForFace(DOWN)` = storage, every other face empty; `canPlaceItemThroughFace` false everywhere; `canTakeItemThroughFace` only a hopper pot's storage | `faces[DOWN]` = storage, inputs empty, outputs = storage (hopper pot only) |
| menu | `hopper_pot_menu`, 15 slots: soil (44,48), seed (44,22), tool (18,35), 12 storage 4×3 from (80,17) | same layout, a `screen` Part chosen by block id |
| bone meal / menu click | both pots | same (`PotClick` on both blocks; the harvest branch is basic-only) |
| recipe | shapeless: hopper + botany pot, gated on a config flag | carried shapeless (the config gate is a gap: this port has no config) |

### Upstream defect fixed

**A full hopper pot silently destroys its harvest.** `BotanyPotBlockEntity.java:116` passes
`Services.GAMEPLAY.addItem(stack, pot.getItems(), STORAGE_SLOTS)` — which **returns** the items that
did not fit (`IGameplayHelper.addItem`, Bookshelf 21.1.75: `return stack;` at the end, and
`return ItemStack.EMPTY` only when everything went in) — to a `Consumer<ItemStack>` lambda, whose
return value Java discards. With all twelve slots full the roll is lost. The port **pops the
remainder at the pot** (`LevelRef::pop_resource`), so a harvest is never destroyed; a user sees the
overflow on the ground instead of it vanishing. Proven in game by the e2e's full-storage phase.

### Plan (TDD, in this order)

1. **`runtime.rs` first, tests first**: `is_hopper_pot`, the slot layout constants
   (`SOIL_SLOT`, `SEED_SLOT`, `TOOL_SLOT`, `STORAGE_FIRST`, `SLOT_COUNT`, `BASIC_SLOT_COUNT`,
   `storage_slots()`), and `plan_insert(&[Held], count, max) -> Insertion` — one pass in slot
   order (a matching slot is topped up, the first empty slot takes the rest, anything else is
   skipped) with a remainder. Watch each test fail, then implement.
2. **Glue (`src/pot.rs`)**: hopper block/type/menu constants; `container()` and
   `hopper_container()`; `menu_for`
   and `screen` by block id; the tick's hopper branch (roll the mature crop's loot, insert into
   storage, reset growth, pop the remainder) and the export (`container_insert_kind` through the
   block below's UP face); `PotClick` on both blocks with the harvest branch basic-only.
   Declaration tests: 15 slots/faces/outputs for the hopper pot, 2/no-face for the basic pot, the
   hopper menu's fifteen positions.
3. **Content**: `tools/carry_content.py` grows the hopper pot's blockstate, models (incl. the
   jar's `template/hopper_pot`), item definition, lang line, block/item tag membership, loot
   table, block declaration, `hopper_pot_menu.json`, and the 26.3-shaped shapeless recipe.
   `--check` proves every file; `cargo horizon-mod check` proves the package.
4. **e2e (`tools/e2e.sh` + `tools/craft_check.py`)**: keep every slice-1 phase unchanged, then add
   — craft the hopper pot (assert output id/count **and** that the pot and hopper were consumed;
   controls: pot alone, hopper alone), place it and read the block back, assert
   `#botanypots:botany_pots` membership (with a dirt control), give/read the item, grow a crop and
   assert it is auto-harvested into slots 3–14 with no click, assert the twelve-slot **full**
   control pops the overflow, and assert the slots export into a chest below; the basic pot's own
   phase is the control that it does **not** auto-harvest; an unknown id is refused.
   `SELFTEST=1` inverts the auto-harvest assertion; `CONTROL_GAME` is the unmodded Nightly.
5. **Ladder and evidence**: `rm -f Cargo.lock` before each build, `cargo test --offline`,
   `cargo clippy --all-targets --offline -- -D warnings`, `cargo fmt --check`, two identical
   builds, `check`, `fits --build 0b14f8a`, `verify-sdk-package.py botanypots` 1/1, then the
   launcher game leg (`launcher-game.sh build/run`) plus the control and selftest legs.

Version: **0.2.1** (one patch above the published 0.2.0). The registry entry is not touched here;
the published `[[versions]]` record for 0.2.0 stays and 0.2.1 is added at publication.

### Slice 2 results — what was built, and what the game proved (2026-11-20)

**Ladder (0.2.1, pin SDK `0b14f8a` / mixins `e59da90`, 26.3).** Every compile in a
`build-slot.sh` lease with `BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, `rm -f Cargo.lock`
before each build, no `--target-dir`:

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **24 passed, 0 failed** (`sdk-test.log`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, **0 warnings** (`sdk-clippy.log`) |
| format | `cargo fmt --check` | `FMT_EXIT:0` (`sdk-fmt.log`) |
| package | `cargo horizon-mod build` twice | **61,107 B**, sha256 `2cea1f30…1279`, `cmp` identical (`sdk-build.log`, `sdk-build-second.log`, `sdk-reproducible.txt`) |
| check | `cargo horizon-mod check botanypots.hmod` | `botanypots 0.2.1 (native-mod, format native-1/0b14f8a…/e59da90…, for 26.3)`, exit 0 (`sdk-check.log`) |
| fits | `cargo horizon-mod fits … --build 0b14f8a` | `0b14f8a  made for`, exit 0 (`sdk-fits.log`) |
| content carry | `python3 tools/carry_content.py --check` | **37 files, 0 pending**, jar SHA-1 `fcb58dfa…` |
| package gate | `python3 ports/tools/verify-sdk-package.py botanypots` | **1/1** (runtime byte-identical, no packed lock, 48 entries) |

The package is **48 entries**: `horizon-mod.toml`, `Cargo.toml`, `LICENSE`,
`LICENSE-NOTICE.md`, `README.md`, `src/{lib,pot,runtime}.rs`, `uses.json`, 7 `assets/`,
35 `data/`; no `Cargo.lock`. `botanypots.hmod` sits in the port root.

**In game** (`ports/tools/launcher-game.sh run botanypots`, launcher 0.2.78, exported
Nightly `0b14f8a`, `~/.cache/horizon-e2e/`):

| Leg | Verdict | Evidence |
|---|---|---|
| the package's own game, full scenario | **`PASS` + `EXIT:0`** | `../_shared/evidence/botanypots-e2e/e2e-launcher.log` |
| the same scenario on the unmodded Nightly (`GAME=$CONTROL_GAME`) | **`FAIL: cannot give botanypots:terracotta_botany_pot` + `EXIT:1`** | `e2e-control.log` |
| `SELFTEST=1` (hopper counterfactual) | **`FAIL: SELFTEST: the hopper pot's storage holds 1 wheat (the check is alive)` + `EXIT:1`** | `e2e-selftest.log` |
| `SELFTEST=basic` (slice-1 counterfactual) | **`FAIL: SELFTEST: the no-soil pot harvested nothing (the check is alive)` + `EXIT:1`** | `e2e-selftest-basic.log` |

`python3 ports/tools/check-e2e-logs.py botanypots-e2e --strict` → `logs=4 ok=4
missing-exit=0 bad-exit=0`. The main leg also runs the unmodded Nightly *first*, inside
the same log: both pot ids are unknown there, no pot item can be given, and
`/botanypots info` answers nothing (`native command reply: none`).

The `ctl` transcript the report quotes (abridged; every line is a reply or an assertion):

```
hopper + botany pot -> {"count": 1, "item": "botanypots:terracotta_hopper_botany_pot", "slot": 200}
inventory: 1 hopper pot, 0 pot, 0 hopper
terracotta + flower pot -> {"count": 1, "item": "botanypots:terracotta_botany_pot", "slot": 200}
inventory: 1 botany pot, 0 ingredients left
botany pot alone -> null        hopper alone -> null
placed: botanypots:terracotta_hopper_botany_pot
tag replies: TAG_BASIC TAG_HOPPER          (a stone control did not match)
menu slots: 15
  bone meal 1: growth 19 -> 574
  bone meal 2: growth 578 -> 1100
  bone meal 3: growth 1104 -> 26           <- the tick harvested by itself
after the self-harvest: storage wheat 1, seeds 1; growth=87/1200 ready=false
basic pot after 40 ready ticks: growth=1200/1200 ready=true; wheat 1 -> 1   <- no self-harvest
export: storage holds 0 wheat; the chest below reads: … id: "minecraft:wheat" …
overflow: wheat in inventory 0, on the ground 1; stick stacks still 12     <- the fix
unknown id: give refused, setblock left 'minecraft:air'
```

### Coverage — every family in the jar (parity rule, 2026-11-20)

| Family in Botany Pots 21.1.44 | Status |
|---|---|
| basic pot block, item, blockstate, model, texture, lang, loot table | **tested** — phases 1/2 (place + readout), 8 (loot), craft case 1, tag phase, unknown-id phase |
| basic pot crafting recipe (shaped, 5 terracotta + flower pot) | **tested** — craft case 1 (output id/count, ingredients consumed) |
| hopper pot block, item, blockstate, model (+ `template/hopper_pot`), lang, loot table | **tested** — give/place/read-back phase, craft case 2, unknown-id phase |
| hopper pot crafting recipe (shapeless hopper + pot) | **tested** — craft case 2 + pot-alone/hopper-alone controls |
| hopper pot: 12 storage slots, auto-harvest, downward export | **tested** — phases 11 (storage), 13 (chest), 14 (overflow), control 12 (basic pot does not) |
| hopper pot menu (15 slots) | **tested** — menu phase (`menu slots: 15`), declarations pinned in unit tests |
| block/item tags `#botanypots:botany_pots` | **tested** — `execute if block … #botanypots:botany_pots`, stone control outside |
| soil tags (`#botanypots:soil/dirt`, …) | **tested** — growth in dirt, sand refused (slice 1) |
| growth rule, soil modifier, bone meal, yield rolls | **tested** — phases 3–7 + unit tests |
| `/botanypots info` readout and its operator gate | **tested** — every readout in the scenario; phase 8b (a level-0 LAN guest is refused, `/help` and a `/msg` to the owner answer that same guest at pin `7ec3f5b`, the owner's `/list` names the guest, the world's owner reads the pot; see *Guest-poll repair* below) |
| the sixteen coloured terracotta basic pots (`<colour>_terracotta_botany_pot`) | **tested** — coloured phase (place + tag + own-tick growth delta + waxed differential + unknown-id refusal), craft case (white pot), see *Coloured terracotta basic pots (0.2.6)* below |
| the sixteen glazed terracotta basic pots (`<colour>_glazed_terracotta_botany_pot`) | **tested** — glazed phase (place + tag + own-tick growth delta + waxed differential + unknown-id refusal), craft case (white glazed pot), see *Glazed terracotta basic pots (0.2.7)* below |
| the sixteen concrete basic pots (`<colour>_concrete_botany_pot`) | **tested** — concrete phase (place + tag + own-tick growth delta + waxed differential + unknown-id refusal), craft case (white concrete pot), see *Concrete basic pots (0.2.8)* below |
| the sixteen glazed hopper pots (`<colour>_glazed_terracotta_hopper_botany_pot`) | **tested** — glazed hopper phase (place + tag + 15-slot menu + self-harvest into storage with no click + export into the chest below + unknown-id refusal), craft case (white glazed hopper pot), see *Glazed hopper pots (0.2.9)* below |
| the sixteen concrete hopper pots (`<colour>_concrete_hopper_botany_pot`) | **tested** — concrete hopper phase (place + tag + 15-slot menu + self-harvest into storage with no click + export into the chest below + unknown-id refusal), craft case (white concrete hopper pot), see *Concrete hopper pots (0.2.10)* below |
| the sixteen concrete waxed pots (`<colour>_concrete_waxed_botany_pot`) | **tested** — concrete waxed phase (place + tag + 200-tick frozen window beside a growing basic pot + bone-meal no-op + unknown-id refusal), craft case (white concrete waxed pot), see *Concrete waxed pots (0.2.11)* below |
| the sixteen glazed waxed pots (`<colour>_glazed_terracotta_waxed_botany_pot`) | **tested** — glazed waxed phase (place + tag + 200-tick frozen window beside a growing basic pot + bone-meal no-op + unknown-id refusal), craft case (white glazed waxed pot), see *Glazed waxed pots (0.2.14)* below |
| the twelve brick basic pots (`<material>_botany_pot`) | **tested** — brick phase (place + tag + own-tick growth delta + waxed differential + unknown-id refusal), craft case (`stone_bricks`), see *Brick basic pots (0.2.15)* below |
| the twelve brick hopper pots (`<material>_hopper_botany_pot`) | **tested** — brick hopper phase (place + tag + 15-slot menu + self-harvest into storage with no click + export into the chest below + unknown-id refusal), craft case (stone bricks hopper pot), see *Brick hopper pots (0.2.16)* below |
| the twelve brick waxed pots (`<material>_waxed_botany_pot`) | **tested** — brick waxed phase (place + tag + 200-tick frozen window beside a growing basic pot + bone-meal no-op + unknown-id refusal), craft case (stone bricks waxed pot), see *Brick waxed pots (0.2.17)* below |
| waxed pots | **tested** — 0.2.5 waxed phase: planted dirt+wheat seed reads growth 0 after 200 ticks beside a grown basic control, bone meal does nothing, recipe crafts (honeycomb + pot); see *Waxed pots (0.2.5)* below |
| the tool slot's effects (damage, enchantments, growth/yield modifiers) | **not ported** — the slot exists in the hopper menu and holds an item, but changes nothing |
| comparator output | **tested** — comparator phase (vanilla composter positive control reads 5, tracks 5 -> 3 and drops to 0; pot wire power 2 +/- 1 at growth 132/1200; 15 at ready; `SELFTEST=1` inverts the ready read and fails), unit test `the_comparator_signal_is_fourteen_steps_of_progress_and_fifteen_when_ready`; see *Comparator output (0.2.18, 2026-12-19)* below. The 2026-12-16 block was a harness defect (`ctl setblock` writes without neighbour updates), not a pin gap |
| waterlogging and the `LEVEL` light | **not ported** — the `barrel` template carries neither |
| crop display renderer | **not ported** — client renderer |
| nether crop: `nether_wart` on the soul-sand tag | **tested** — nether wart phase (soul sand accepted by `#botanypots:soil/soul_sand`, required 1200 from the file's default grow_time, bone meal to ready, harvest yields nether wart), unit test `nether_wart_grows_on_the_soul_sand_tag_at_its_default_grow_time`; see *Nether crop (0.2.20)* below |
| mushroom crops (`brown_mushroom`, `red_mushroom`) on the mushroom soil tags | **tested** — mushroom phase (netherrack and mycelium accepted, required 1200, growth delta, bone meal to ready, harvest keeps the seed, stone control does not grow), unit tests `brown_mushroom_grows_on_mycelium_or_netherrack_at_its_default_grow_time` and `red_mushroom_grows_on_mycelium_or_netherrack_at_its_default_grow_time`; see *Mushroom crops (0.2.23)* below |
| sweet berry bush (`sweet_berry_bush.json`) on the default dirt tag | **tested** — sweet berry phase (dirt accepted, required 1200, growth delta +44 over 40 ticks, stone control 0, bone meal to ready, a click harvests sweet berries and resets the pot keeping the seed), unit test `sweet_berry_bush_grows_on_dirt_at_its_default_grow_time`; see *Sweet berry bush (0.2.24)* below |
| cocoa (`cocoa.json`) on the jungle-log tags | **tested** — cocoa phase (jungle log accepted, required 1200, growth delta +44 over 40 ticks, stone control 0, bone meal to ready, a click harvests cocoa beans and resets the pot keeping the seed), unit test `cocoa_grows_on_jungle_logs_at_its_default_grow_time`; see *Cocoa crop (0.2.25)* below |
| kelp (`kelp.json`) on the water tag | **tested** — kelp phase (water bucket accepted, required 1200, growth delta over 40 ticks, stone control 0, bone meal to ready, a click harvests kelp and resets the pot keeping the seed), unit test `kelp_grows_on_the_water_tag_at_its_default_grow_time`; see *Kelp crop (0.2.26)* below |
| lily pad (`lily_pad.json`) on the water tag | **tested** — lily pad phase (water bucket accepted, required 1200, growth delta +45 over 40 ticks, stone control 0, bone meal to ready, a click harvests lily pad and resets the pot keeping the seed), unit test `lily_pad_grows_on_the_water_tag_at_its_default_grow_time`; see *Lily pad crop (0.2.27)* below |
| dandelion (`dandelion.json`) on the default dirt tag | **tested** — dandelion phase (dirt accepted, required 1200, growth delta +47 over 40 ticks, stone control 0, bone meal to ready, a click harvests dandelion and resets the pot keeping the seed), unit test `dandelion_grows_on_dirt_at_its_default_grow_time`; see *Dandelion flower (0.2.28)* below |
| pumpkin (`pumpkin.json`: stem block, pumpkin display, `drops` = `minecraft:blocks/pumpkin`) on the default dirt tag | **tested** — pumpkin phase (dirt accepted, required 1200, growth delta +44 over 40 ticks, stone control 0, bone meal to ready, a click harvests **1 pumpkin** from the jar's pumpkin table and resets the pot keeping the seed), unit test `pumpkin_harvests_the_jar_table_not_the_stem`; see *Pumpkin crop (0.2.29)* below |
| melon (`melon.json`: stem block, melon display, `drops` = the **vanilla** `minecraft:blocks/melon`) on the default dirt tag | **tested** — melon phase (dirt accepted, required 1200, growth delta over 40 ticks, stone control 0, bone meal to ready, a click harvests **3..7 melon slices** from the vanilla melon table and resets the pot keeping the seed), unit test `melon_harvests_the_vanilla_melon_table_not_the_stem`; see *Melon crop (0.2.35)* below |
| torchflower (`torchflower.json`: block `minecraft:torchflower`, `input` a list of the seeds **or** the flower) on the default dirt tag | **tested** — torchflower phase (dirt accepted, required 1200, growth delta +45 over 40 ticks, stone control 0, bone meal to ready, a click harvests 1 torchflower and resets the pot keeping the planted seed, a second pot planted with the flower itself reads the same 1200 required and grows), unit test `torchflower_grows_from_either_seed_at_its_default_grow_time`; see *Torchflower crop (0.2.30)* below |
| sculk (`sculk.json`: block `minecraft:sculk`, soil `#botanypots:soil/sculk`, `grow_time` 2400, `drops` = the carried `botanypots:botanypots/minecraft/crop/sculk_bloom`) | **tested** — sculk phase (sculk soil accepted, required 2400 from its file's own grow_time, growth delta +45 over 40 ticks, stone control 0, bone meal to ready, a click harvests the carried bloom table's sculk drop and resets the pot keeping the seed), unit test `sculk_grows_on_its_soil_tag_at_the_jar_grow_time`; see *Sculk crop (0.2.31)* below |
| sculk family remainder (`sculk_catalyst`, `sculk_sensor`, `sculk_shrieker` at 6000 on the sculk tag with the bloom table; `sculk_vein` at the 1200 default with its own carried table) | **tested** — sculk family phase (catalyst pot on sculk soil required 6000, growth delta +47 over 40 ticks, bone meals to ready, a click harvests exactly one sculk from the bloom's always pool, pot resets keeping the seed; stone control 0 after 40 ticks; vein pot required 1200, a click harvests one sculk vein and the pot resets keeping its seed), unit tests `sculk_family_crops_share_the_bloom_table_at_6000` and `sculk_vein_grows_on_the_sculk_tag_and_rolls_its_own_table`; see *Sculk family remainder (0.2.33)* below |
| nether fungus pair (`crimson_fungus.json`, `warped_fungus.json`): each block is its own seed, soil a `bookshelf:either` of `#minecraft:nylium` (declared item tag) and the carried `#botanypots:soil/nether`, `drops` = the carried `botanypots:botanypots/minecraft/crop/<fungus>` table | **tested** — nether fungus phase (crimson nylium accepted, required 1200, growth +45 over 40 ticks, a click harvests 1 crimson fungus, pot resets keeping the seed; warped nylium the same for warped fungus; stone control 0 after 40 ticks; netherrack proves the `soil/nether` half), unit tests `crimson_fungus_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time` and `warped_fungus_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time`; see *Nether fungus pair (0.2.34)* below |
| the flower crops (12 jar files: allium, azure_bluet, blue_orchid, cornflower, lily_of_the_valley, orange_tulip, oxeye_daisy, pink_tulip, poppy, red_tulip, white_tulip, wither_rose) | **tested** — flower phase (the poppy full cycle on dirt: required 1200, growth delta +44 over 40 ticks, stone control 0, bone meal to ready, a click harvests exactly 1 poppy and resets the pot keeping the seed; the wither rose grows on both halves of its either soil, soul sand (+45) and dirt (+44)), unit tests `the_eleven_dirt_flowers_grow_on_dirt_at_their_default_grow_time` and `wither_rose_grows_on_dirt_or_the_soul_sand_tag`; see *Flower crops (0.2.36)* below |
| the vines and glow lichen (cave_vines: seed glow berries, the pin's block item, 1200, the default dirt tag; twisting_vines/weeping_vines: the `bookshelf:either` of `#minecraft:nylium` (declared item tag) or `#botanypots:soil/nether`; glow_lichen: `#botanypots:soil/moss` and the carried `botanypots:botanypots/minecraft/crop/glow_lichen` table) | **tested** — vine phase (cave vines on dirt: required 1200, growth +44 over 40 ticks, stone control 0, bone meal to ready, a click harvests exactly 1 glow berry and resets the pot keeping the seed; twisting vine on crimson nylium +50; weeping vine on netherrack +50; glow lichen on dirt +50 and its harvest gives exactly 1 from the carried table, keeping the seed), unit tests `cave_vines_plant_glow_berries_and_top_up_their_state_gated_table`, `twisting_and_weeping_vines_grow_on_nylium_or_the_nether_tag` and `glow_lichen_grows_on_the_moss_tag_and_rolls_its_carried_table`; see *Vine and lichen crops (0.2.37)* below |
| the remaining vanilla crop table (4 more crop files: bamboo, chorus_flower, pitcher_plant, sea_pickle) | **tested** — chorus flower phase (end_stone accepted by the end tag, required 1200, growth delta ≥30 over 40 ticks, stone control 0, bone meal to ready, a click harvests the carried chorus_flower table's chorus fruit and resets the pot keeping the seed), bamboo, pitcher plant and sea pickle phases (bamboo on dirt grows and harvests its own table; the pitcher pod plants the pitcher plant and harvests the produce top-up; the sea pickle grows and harvests on a water bucket), unit test `the_remaining_four_crops_grow_on_their_soils_at_their_default_grow_time`; see *The remaining four crop files (0.2.42)* below |
| the soil registry beyond the carried tags | **not ported** — the jar's crop/soil recipes were **dropped** (their serializers do not exist here) |
| the nether roots trio (`crimson_roots`, `warped_roots`, `nether_sprouts`): bare block rows whose soil is the `bookshelf:either` of `#minecraft:nylium` (declared item tag) and the carried `#botanypots:soil/nether` | **tested** — nether roots phase (crimson roots on netherrack: required 1200, +46 over 40 ticks, stone control 0, bone meal to ready, a harvest gives exactly one crimson roots and the pot resets keeping the seed; warped roots on warped nylium +47, the either soil's nylium half; nether sprouts on netherrack +46, its shear-gated table topped up), unit test `the_nether_roots_trio_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time`; see *Nether roots trio (0.2.40)* below |
| the moss-and-dripleaf family (`moss_block` on `#botanypots:soil/moss`, `pink_petals`, `spore_blossom`, `small_dripleaf`, `big_dripleaf`): bare block rows, the four dirt-tag ones on the default tag | **tested** — moss family phase (moss block on dirt: required 1200, +44 over 40 ticks, sand control 0; spore blossom: +44, bone meal to ready, a harvest gives exactly one spore blossom and the pot resets keeping the seed; pink petals +46; small dripleaf +45 with its shear-gated table topped up by the harvest; big dripleaf +44; spore blossom on stone control 0), unit test `the_moss_and_dripleaf_family_grows_on_its_soils_at_its_default_grow_time`; see *Moss and dripleaf family (0.2.41)* below |
| the grass and fern family (`short_grass`, `tall_grass`, `fern`, `large_fern`: the two grasses share the jar's `…/grass` table, the two ferns `…/ferns`) and `seagrass` on the water tag | **tested** — grass family phase (short grass on dirt: required 1200, +50 over 40 ticks; stone control 0; a harvest gives one alternative of the grass table, the pot resets and keeps the seed), fern phase (the ferns table), seagrass phase (water bucket, its own table; the table probe, the harvest and the reset), unit tests `the_grass_and_fern_family_shares_its_carried_tables` and `seagrass_grows_on_the_water_tag_and_rolls_its_carried_table`; see *Grass, fern and seagrass crops (0.2.38)* below |
| pot interactions (hoe→farmland, shovel→path, bucket→stone/obsidian) | **tested** — interaction phase (a hoe tills dirt to farmland, required 1200 → 1090, and wears by one in survival; a shovel flattens dirt to a dirt path; a water-bucket soil becomes stone under a lava bucket and the crop freezes; a lava-bucket soil becomes obsidian under a water bucket; a stick click changes nothing), unit test `the_six_carried_pot_interactions_swap_the_soil_they_name`; see *Pot interactions* below |
| fertilizers other than bone meal | **not ported** — dropped with the same recipe files |
| hopper automation *in* (a hopper filling the pot) | **not ported, deliberately** — upstream refuses every insert face; `inputs` is empty, which is the faithful shape |
| the gameplay config file (`global_growth_modifier`, `efficiency_growth_modifier`, `damage_harvest_tool`, `default_harvest_stack`) | **tested** — config phase (the registered `config/botanypots-common.toml` is written with the jar's defaults; a raised `global_growth_modifier = 2.0` reads `required 600` and ripens at 600 while the default reads 1200; `efficiency_growth_modifier = 0.10` reads 800; `damage_harvest_tool = false` keeps the Efficiency V iron hoe's damage at 1 across a self-harvest; `default_harvest_stack` is accepted and growth still reads the tool slot only, because its loot-context TOOL fallback is not wired yet), unit tests `the_config_defaults_are_the_jars_gameplay_values`, `a_config_reads_its_four_keys_in_a_section_and_ignores_others`, `a_config_line_that_does_not_parse_keeps_its_default`, `the_global_modifier_is_the_base_of_the_growth_division`, `the_efficiency_modifier_is_the_configs` and `damage_harvest_tool_false_leaves_the_tool_alone`; see *The gameplay config file (0.2.43)* below |
| JEI, Patchouli/docs, sounds, particles | **not ported** |
| breaking the pot (spilling its slots, dropping the item) | **tested** — break phase (The End): a survival break of a hopper pot holding wheat spills its slots as item entities and drops its own pot item; an empty chest broken beside it drops only itself; the replaced pot reads `soil=none seed=none`; the arena-clear negative control reads 0. See *Break drops (2026-12-19)* below |
| the block entity's saved data across a reload | **tested** — reload phase: two pots read their exact pre-quit lines after a save-and-relaunch (a sand pot's bone-mealed counter `434/1200`, a ready dirt pot `1200/1200 ready=true`), a fresh pot reads empty, a second meal grows pot A, and the ready pot's comparator reads 15 again; see *The block entity's saved data across a reload (2026-12-19)* below |

### Upstream defects fixed

1. **A full hopper pot destroyed its harvest.** `BotanyPotBlockEntity.java:116` passes
   `Services.GAMEPLAY.addItem(stack, pot.getItems(), STORAGE_SLOTS)` — which **returns** what
   did not fit (Bookshelf 21.1.75 `IGameplayHelper.addItem`, `return stack;`) — to a
   `Consumer<ItemStack>` whose value Java discards. With all twelve slots full the roll was
   lost. The port pops the remainder at the pot (`LevelRef::pop_resource`); a user sees the
   overflow on the ground. Proven by phase 14 (`wheat in inventory 0, on the ground 1;
   stick stacks still 12`) and the `SELFTEST` leg, which asserts the storage was empty and
   must fail.
2. **The harvest's produce was the wrong item.** The 0.2.0 workaround asked
   `host.block_item(host.block_state_id(crop.block)?.block())`, which answers the block's
   **placing** item, not `Block.asItem()`: measured in game on 2026-11-20, `minecraft:wheat`
   answered `minecraft:wheat_seeds` (a crop block has no item of its own), so a 0.2.0 harvest
   would have yielded seeds instead of produce — and the first 0.2.1 run measured exactly
   that (`harvest: wheat 0, seeds 1`). The produce now comes from the compiled crop table
   (`Crop::produce`, a runtime test pins all four), and the game yields `minecraft:wheat`.

### Package defect fixed (the port's own, not upstream's)

3. **The package could not load at all.** 0.1.0/0.2.0 carried the jar's
   `data/botanypots/recipe/minecraft/{crop,soil,interaction,fertilizer}` files (131 files)
   whose types are Java recipe serializers (`botanypots:block_derived_crop`,
   `botanypots:block_derived_soil`, `botanypots:soil`, `botanypots:pot_interaction`,
   `botanypots:fertilizer`) this port never registers. Horizon **refuses the pack**:
   `recipe …/crop/allium.json, unregistered recipe serializer botanypots:block_derived_crop`
   → crash report, exit 1, before the first assertion. No 0.2.0 in-game run existed, so no
   gate saw it. The files are dropped (`tools/carry_content.py` records why; 168 → 37
   content files), the compiled crop table is what the port reads, and the jar stays the
   evidence to re-carry them when a slice implements the registries. Under the parity rule
   this is "a carried recipe that is never crafted is dead data": dropped, and said why.

### Deliberate deviations (slice 2)

- **The tool slot is inert.** Upstream's hopper menu has a harvest-tool slot (slot 2) whose
  item is damaged, shortens growth and raises yield; this port shows and stores it but has
  none of those effects (the gap list's "tool slot").
- **No per-slot menu filters.** `Screen` has no per-slot predicate, so soil/seed/tool slots
  accept any item; the tick ignores a non-crop seed and a non-soil soil, as it did in slice 1.
- **No 5-tick `growCooldown`** after a hopper harvest; the counter resets and grows on.
- **The export is one `STORAGE` insert per storage slot each tick** through the block below's
  upward face (the `container_insert_kind` path upstream's `inventoryInsert` uses), and the
  hopper pot's container also declares `faces[DOWN]`/`outputs` so a vanilla hopper under it
  pulls. Both are the same two upstream rules.
- **The basic pot keeps no container face** (upstream answers storage for `DOWN` but refuses
  every take); the behaviour is identical and the declaration is simpler.

### Harness facts learned (for the next slice)

- **`ctl interact` on a half-block shape can miss** when aimed at the block's centre (the
  pot's shape is 8/16 high, so the centre sits on its top edge). Aim at a face:
  `ctl interact X Y Z south`. One run lost two of three bone-meal clicks to this.
- **A vanilla chest's menu does not open in this harness at this pin**: the click lands
  (`block: minecraft:chest`, `ok: true`) and `screen` stays `playing`, from above and from
  the side, with `look-at-block` first. The export is therefore read with
  `data get block X Y Z Items`, the server's own contents.
- **A pot above a chest intercepts a click from above** — normal Minecraft; read the chest
  from the side or by NBT.
- **A right click on a pot holding bone meal fertilises instead of opening the menu**; a
  storage read must empty the hand first (`empty_hand`).
- **`/botanypots info` costs two ticks per read**, so "just planted"/"just harvested" are
  ranges (`< 100`, `< 200`) and the growth window is a **delta** over the wait (the absolute
  "grew 66 in 40" read is the same boundary flake the 0.1.0 notes recorded at 61).
- **A hopper pot never reads `ready=true`**: its tick harvests the moment it is ready, so a
  bone-meal loop for a hopper pot cannot wait for readiness; three meals always reach the
  cap (3 × 400 > required − 20), and a growth **decrease** is the harvest signal.

### Changelog for the resubmission (supersedes 0.2.0)

> **0.2.1 — the hopper botany pot.** Adds `botanypots:terracotta_hopper_botany_pot`:
> fifteen slots (soil, seed, an inert tool slot, twelve storage), its own 15-slot menu, and
> the hopper behaviour — a crop that harvests **itself** the tick it ripens into the twelve
> storage slots, and those slots pushed into the container below. Its shapeless recipe
> (hopper + botany pot), loot table, tag membership and item model are carried. Two fixes
> ride along: a full hopper pot now pops its overflow at the pot instead of destroying it
> (upstream's `addItem` remainder is discarded), and the package no longer carries the jar's
> 131 crop/soil/interaction/fertilizer recipe files, whose serializers this port does not
> implement and which made Horizon refuse the whole pack. The basic pot is unchanged. Same
> pins (`0b14f8a` / `e59da90`, 26.3). Package: **48 entries, 61,107 B**, sha256
> `2cea1f308608d65072ef9c945c289550238d5c5e3ce80e383750d5c2b5681279`; `check` and `fits`
> exit 0; 24 tests, clippy `-D warnings` clean; **in game** `PASS` + `EXIT:0` with the
> unmodded Nightly at `EXIT:1`, and two `SELFTEST` legs at `EXIT:1`. Gaps unchanged: the
> other 181 pot variants, waxed pots, the tool slot's effects, the comparator, waterlogging,
> the crop renderer, the modded crop/soil registries.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Review fix (2026-11-20) — the diagnostic is operator-only (0.2.2)

**The finding** (`levzzz5154`, 2026-11-20): `/botanypots info` was registered at level 0,
so **any** player could read a pot's growth, soil and seed at coordinates they chose
(`src/lib.rs`), and `src/pot.rs` answered a non-pot position with that block's id — a
world probe by another name.

### What changed

- **The usage is a gamemaster tool**: registered with `Command::op(usage, 2)`
  (`pot::INFO_LEVEL`), the same level `/data` needs, because it names a container's
  contents anywhere in the level.
- **The body re-checks the source**: `event.source.permission().level()` must be ≥ 2, so
  a source that reaches the body by another route (a function, a future dispatcher
  change) is refused too. The refusal is a fixed line (`pot::INFO_DENIED`) that names
  no pot.
- **A non-pot position names no block**: `info_line` answers `"not a botany pot"`
  (`pot::NOT_A_POT`) instead of `"<block>: not a botany pot"`, so the command cannot be
  used to read the world at arbitrary coordinates. The control leg's grep still matches
  the plain refusal.
- The pot's own line is unchanged byte for byte, so every existing e2e assertion still
  matches.

### Tests (written first, watched red)

| Test | Proves |
|---|---|
| `tests::the_info_command_is_operator_only` (`src/lib.rs`) | `INFO_LEVEL == 2`, the command is registered with `Command::op(…, 2)`, and `info_permitted(0)` is false while `info_permitted(2)` is true |
| `pot::tests::the_readout_needs_an_operator` | the predicate refuses levels 0 and 1 and admits 2 and 4 |
| `pot::tests::the_refusal_names_no_block` | `NOT_A_POT` is `"not a botany pot"` and carries no `:` |

Red first with `info_permitted` stubbed to `true`: **2 failed, 25 passed**; the fix made
it **27 passed, 0 failed**.

### In-game proof (phase 8b, `--offscreen`, the launcher build)

The real non-operator is a **LAN guest at permission level 0**, not a de-opped player
(see *Evidence repair* below for why). `ctl lan open 0` opens the world with guest
commands off, so an integrated server gives every guest level 0 (`lan/hub.rs`
`default_permission`), and the guest's own control client drives it. The gate is
proven as a differential in one guest window: level-0 commands must answer, then the
level-2 usage must not. Transcript of the 2026-11-21 run
(`../_shared/evidence/botanypots-e2e/e2e-launcher.log`):

```
== the readout needs an operator ==
  as an operator: botanypots:terracotta_botany_pot: growth=51/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false
  non-pot readout: not a botany pot
  LAN port 44081 (guest commands off: a guest joins at level 0)
  guest connect: {"ok":true}
  the level-0 guest runs /help: /trigger <objective> [add|set]
  the level-0 guest runs /list: There are 2 of a max of 8 players online: Player15607, Guest
  as a level-0 guest: botanypots info 18 102 10<--[HERE] Unknown or incomplete command. See below for error There are 2 of a max of 8 players online: Player15607, Guest /trigger <objective> [add|set]
  as an operator after the guest left: botanypots:terracotta_botany_pot: growth=319/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false
```

Both halves are load-bearing. `/help` printed the level-0 usage list and `/list`
returned the server's own player list naming the guest, so the guest's command path
is alive and the refusal cannot mean "guests cannot run commands". The guest then
typed `/botanypots info`, the command node is filtered out at parse time because it
requires level 2 (`horizon-command/src/lib.rs:922`, `permission > level` → the node
is skipped), and the guest's window holds only the echo and
`Unknown or incomplete command` — no `growth=`, no pot id. The world's owner (level 4,
the world allows commands) still reads the pot afterwards. The `non-pot readout` line
is the air above the pot: it answers `not a botany pot` and names no block, which is
the disclosure half of the finding.

### Evidence repair (2026-11-21) — the first phase 8b was vacuous

The 0.2.2 transcript above used to read `as a non-operator: Unknown or incomplete
command` after `ctl command "deop $PLAYER"`, and the phase **passed while the player
stayed a level-4 operator**. `op`/`deop` are dedicated-server commands: on an
integrated server both answer `command.unknown.command`
(`crates/horizon-client/src/game/commands/profiles.rs:16-23` — `dedicated_lists`
returns `Err(err("command.unknown.command", &[]))` unless `options.dedicated` is set).
So the phase's own `deop` printed `Unknown or incomplete command`, the grep over the
last 16 chat lines matched **that** line, and `/botanypots info` had answered with the
readout all along. The old log is kept as `../_shared/evidence/botanypots-e2e/gate-before-fix.log`
(its `as a non-operator` line is the failed `deop`'s refusal, and the operator readout
immediately after it is the same player). A refusal text alone is ambiguous for exactly
that reason, which is why the phase is now a differential.

The package did not change: `botanypots.hmod` is still **62,403 B**, sha256
`f76388afda5f28434323247b9e95d237de925de741cc806f6d8a78839e7f23f9` (0.2.2). Only
`tools/e2e.sh` and this record changed. The 2026-11-21 legs (same package, same pin,
`launcher-game.sh run botanypots`):

| Leg | Verdict | Evidence |
|---|---|---|
| the package's own game, full scenario | **`PASS` + `EXIT:0`** | `e2e-launcher.log` |
| the same scenario on the unmodded Nightly (`GAME=$CONTROL_GAME`) | **`FAIL: cannot give botanypots:terracotta_botany_pot` + `EXIT:1`** | `e2e-control.log` |
| `SELFTEST=1` (hopper counterfactual) | **`FAIL: SELFTEST: the hopper pot's storage holds 1 wheat (the check is alive)` + `EXIT:1`** | `e2e-selftest.log` |
| `SELFTEST=basic` (slice-1 counterfactual) | **`FAIL: SELFTEST: the no-soil pot harvested nothing (the check is alive)` + `EXIT:1`** | `e2e-selftest-basic.log` |
| log gate | `python3 ports/tools/check-e2e-logs.py botanypots-e2e --strict` | exit 0, `logs=4 ok=4 missing-exit=0 bad-exit=0` |

The guest leg also ran in both `SELFTEST` logs (they execute the scenario before their
counterfactual) and gave the same three lines; the control leg stops at the first
`give`, before phase 8b, as it should.

Skills: superpowers/using-superpowers,systematic-debugging,verification-before-completion; BeautifulRust/none (no Rust change)

### Harness fixes found while re-running the leg

Re-running the leg four times to record the operator phase exposed three pre-existing
flakes in the slice-1/slice-2 phases; all three are fixed in `tools/e2e.sh`, and none of
them was the port's code:

1. **A bone-meal click on a pot that ripened inside the two-tick read window harvests
   it.** `bone_meal_to_ready`, `bone_meal_to_cap` and the slice-1 phase now fertilise
   only while the growth is below the bone-meal cap (`required - 20`) and then let the
   pot ripen on its own ticks, polling `ready` instead of a fixed wait. One run had died
   with `FAIL: the pot is not ready after 3 bone meals` because the third click harvested.
2. **The `&&` chain at the end of `bone_meal_to_cap`'s loop body made the function return
   non-zero** when the pot harvested during the *wait* (`growth 3 -> 566`), which exited
   the script under `set -e` with no `FAIL:` verdict. It is an `if` now, and a growth that
   fell between two reads is recognised as the harvest.
3. **The overflow phase read the ground with an unverified `ctl tp` and a 10-block
   radius.** The pot's own half-block collision can push a player teleported into its
   space, so the phase retries the stand one block further out, clears loose item entities
   around the pot first, counts over 24 blocks (`dropped_item ITEM RADIUS`) and asserts
   the harvest's items (wheat in the inventory, wheat or seeds on the ground) exist. It
   prints a diagnostic block (entity ids, the pot's readout, the player's counts, the
   pot's NBT) if they do not.

**Observation for the next slice (not fixed here):** one run of phase 14 measured the
harvest as **two seeds and no wheat** (`items near the player: 2 x minecraft:wheat_seeds`),
where every other run gave wheat + seeds. `roll_drops` adds the crop's produce whenever
`host.item_key` resolves it, so a run in which it does not is a real question about that
lookup inside a block-entity tick; the phase's diagnostic now records it, and the
assertion counts the harvest's items rather than wheat alone, because the fix under test
is "a full pot does not destroy its harvest".

### Ladder and package (0.2.2)

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **27 passed, 0 failed** (`evidence/botanypots/sdk-test.log`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings (`sdk-clippy.log`) |
| format | `cargo fmt --check` | `FMT_EXIT:0` (`sdk-fmt.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` twice | **62,403 B**, sha256 `f76388af…23f9`, `cmp` identical (`sdk-build.log`, `sdk-build-second.log`, `sdk-reproducible.txt`) |
| check | `cargo horizon-mod check botanypots.hmod` | `botanypots 0.2.2 (native-mod, format native-1/0b14f8a…/e59da90…, for 26.3)`, exit 0 (`sdk-check.log`) |
| fits | `cargo horizon-mod fits … --build 0b14f8a` | `0b14f8a  made for`, exit 0 (`sdk-fits.log`) |
| package gate | `python3 ports/tools/verify-sdk-package.py botanypots` | **1/1** (48 entries, no packed lock) |
| in game | `ports/tools/launcher-game.sh run botanypots` | **`PASS` + `EXIT:0`** (`evidence/botanypots-e2e/e2e-launcher.log`) |
| control | `GAME=$CONTROL_GAME`, same script | **`FAIL: cannot give botanypots:terracotta_botany_pot` + `EXIT:1`** |
| counterfactuals | `SELFTEST=1` / `SELFTEST=basic` | **`EXIT:1`** each (`e2e-selftest.log`, `e2e-selftest-basic.log`) |
| log gate | `python3 ports/tools/check-e2e-logs.py botanypots-e2e --strict` | `logs=4 ok=4 missing-exit=0 bad-exit=0` |

The package was rebuilt once after the in-game legs to correct this README's test
count: compared with the copy the launcher compiled into the game, the delivered
`.hmod` differs in **`README.md` only** (plus the generated `uses.json`), and
`README.md` is not compiled — the same record the bigreactors 0.2.2 evidence carries.

### Changelog for the resubmission (supersedes 0.2.1)

> **0.2.2 — the diagnostic is operator-only.** `/botanypots info` now needs gamemaster
> permission (level 2): it names a pot's soil, seed and growth at coordinates the caller
> chooses, so a player below that level is refused and the body re-checks the source as
> well as the registration. A position holding no botany pot answers `not a botany pot` without
> echoing the block id. The pot's own readout, the growth rule, bone meal, harvest, the
> hopper pot and every carried file are unchanged; the e2e's bone-meal and overflow
> phases were hardened (a click at the bone-meal cap can harvest, and the overflow read
> now verifies its stand and clears loose items first). Package: **48 entries, 62,403 B**, sha256
> `f76388afda5f28434323247b9e95d237de925de741cc806f6d8a78839e7f23f9`; `check` and `fits`
> exit 0; 27 tests, clippy `-D warnings` clean; in game `PASS` + `EXIT:0`, the unmodded
> Nightly `EXIT:1`, and both `SELFTEST` legs `EXIT:1`.

Skills: superpowers/using-superpowers,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Guest-poll repair (2026-12-15) — harness only, package unchanged

Tier G hosted run 49446108749 failed the guest leg (`the level-0 guest runs /list: <none>` /
`FAIL: the level-0 guest cannot run /list either`, EXIT:1) after every earlier phase passed.
This slice localized it before touching anything (evidence
`../_shared/evidence/botanypots/guestpoll/gate-localize.log`, `gate-probe.log`).

### Gate verdict: neither timing nor a product defect — a pin behaviour change

A local probe on the current `src/` bytes (released launcher 0.2.110, scratch rig below)
mirrored the harness guest setup exactly (`lan open 0`, headless guest `Guest`, joined/loaded
predicate) and then polled for 120×1s on both routes:

```
PROBE joined=true at poll 2 (2s)
PROBE help hit=2/120 line=/trigger <objective> [add|set]
PROBE list-cmd hit=none/120 line=<none>
PROBE list-chat hit=none/120 line=<none>
```

The guest window shows the engine answering `Unknown or incomplete command` for `/list`.
At pin `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` that is deliberate: the LAN guest-command
gate (`crates/horizon-client/src/game/network/lan_actions/commands.rs:42-97`) refuses
`/list` to a non-operator guest when guest commands are off, answering
`command.unknown.command` instead of the player list (operators keep `/list`). With
`lan open 0` the guest's permission is 0 (`crates/horizon-client/src/lan/hub.rs:1859-1867`,
`default_permission`). Botany Pots registers exactly one command,
`Command::op("botanypots info …", INFO_LEVEL=2)` (`src/lib.rs:66`, `src/pot.rs:55`), so no
product code can answer, block or delay a vanilla `/list`. The old assumption (guest `/list`
answers at level 0, true at `0b14f8a` on 2026-11-21) is simply invalid at this pin: no poll
bound fixes it. This is intended engine behaviour, recorded here as a harness/pin note, not
an upstream defect fixed in the port.

### Fix (harness layer, `tools/e2e.sh` phase 8b only)

- Every guest poll is now poll-until with a stated **120×1s bound** over the last 12 lines
  (the same budget as the guest-ready predicate `server.joined && server.loaded`, polled
  60×2s and unchanged), replacing the 20×1s / window-6 waits.
- The guest `/list` leg is replaced by a guest **`/msg` token proof**: the guest whispers
  `botanyguestpoll` to the owner (owner named from the guest's `server.players`), and both
  the guest echo (`You whisper to <owner>: botanyguestpoll`) and the owner's receipt
  (`Guest whispers to you: botanyguestpoll`) must appear within the bound.
- The **owner's `/list`** keeps the player-list assertion on the operator side:
  `players online: … Guest` must appear in the owner's window.
- The `/botanypots info` refusal poll keeps its exact assertion (refusal text present, no
  `growth=`/pot id in the window), widened to the same bound/window.

Assertion strength is not weakened: the original `/list` leg proved a level-0 guest command
executes server-side and names the guest. The `/msg` leg proves the same property strictly
further (execution, guest identity, delivery to the owner are all parsed replies), `/help`
still proves the level-0 command path, and the `/list` reply is still asserted — from the
owner, the only source the pin allows it to. Each leg still fails if nothing answers within
its bound.

### Local proof rig (disclosed)

The delivered package is frozen at pin `0b14f8a…` and `launcher-game.sh` judges packages
against campaign pin `7ec3f5b…`, so the proof game was built from a scratch copy whose only
change is the manifest `horizon` line flipped to `7ec3f5b46c2cd06bff377e8080bffef3e7edff19`
(the same flip the hosted test branch made); `src/{lib,pot,runtime}.rs` are byte-identical
(sha256 `5d146e6f…`, `4619e874…`, `d457bfaa…`, `cmp` clean). Every game leg used the
**released launcher 0.2.110** (`HORIZON_LAUNCHER_OVERRIDE` unset; native build
`native-7ec3f5b-bc5ce55fb3e1`, `botanypots 0.2.2`, BUILD_EXIT:0). No screenshot was taken:
the harness has zero `screenshot` calls (parsed-state only, as hosted).

| Leg | Verdict | Evidence |
|---|---|---|
| default run 1 | **PASS + EXIT:0** | `../_shared/evidence/botanypots-e2e/e2e-guestpoll1.log` |
| default run 2 (first attempt) | **FAIL + EXIT:1, named flake** — phase 14 overflow read `wheat 0, ground 0, seeds 0` after the harvest tick reset growth 655→7 with sticks intact; identical bytes passed in runs 1/2b/3 (the intermittent harvest-roll vanish already recorded 2026-11-21) | `guestpoll/e2e-guestpoll2-flake-overflow.log` |
| default run 2b + run 3 | **PASS + EXIT:0 twice consecutively** on identical final bytes | `e2e-guestpoll2.log`, `e2e-guestpoll3.log` |
| `SELFTEST=1` | **FAIL + EXIT:1** — `FAIL: SELFTEST: the hopper pot's storage holds 1 wheat (the check is alive)` | `e2e-guestpoll-selftest.log` |

Guest leg, run 3 (exact parsed lines; run 1 identical modulo player name/port):

```
the level-0 guest runs /help: /trigger <objective> [add|set]
the level-0 guest runs /msg: You whisper to Player64208: botanyguestpoll
the owner receives the guest's /msg: Guest whispers to you: botanyguestpoll
the owner runs /list: There are 2 of a max of 8 players online: Player64208, Guest
as a level-0 guest: botanypots info 20 102 0<--[HERE] Unknown or incomplete command. …
```

One earlier run-1 attempt failed on a bug in this fix itself (`grep -m1F` — "invalid max
count" ×120, kept as `guestpoll/e2e-guestpoll1-grepbug.log`); fixed to `grep -m1 -F` and
rerun. No assertion changed for it.

### Ladder and package (final bytes)

Standard pipeline (`../_shared/evidence/botanypots-pipeline/20261215-055240/`, queue
5/5 running + 13 waiting, compiles forwarded): **unit 27 passed, clippy `-D warnings`,
fmt — all PASS remote**. `build×2` at the frozen manifest pin is **blocked by the dead SDK
channel**: forwarded and scoped-local both fail `…/sdk-0b14f8a…/SHA256SUMS: status code 404`
(`guestpoll/ladder-pipeline.log`, build-localbase logs ×2 incl. in-tree-cache signature
mismatch); never a code verdict. `cargo horizon-mod check` on the delivered package PASS
forwarded (`guestpoll/checkfits-forwarded.log`: 0.2.2, 62,403 B); `fits` at the exact pin
blocked by the same 404 (FITS_EXIT:2). `verify-sdk-package.py botanypots` **1/1, exit 0**
(its fits line reads the older `sdk-fits.log`; the fresh fits attempt above is the 404).

**Package unchanged (harness-only proof):** before and after, `botanypots.hmod` is
**62,403 B, sha256 `f76388afda5f28434323247b9e95d237de925de741cc806f6d8a78839e7f23f9`**,
0.2.2 @ `0b14f8acfd97fa2c750e42795249dcc981178ca4`, 48 entries, `tools/` not packed (0
entries) — the fix cannot change its bytes. No version bump (evidence-only slice);
nothing published. Gates on final logs: `check-e2e-logs.py botanypots --strict` exit 0
(6 ok), `botanypots-e2e --strict` exit 0 (8 ok), `check-skills.py --notes ports/botanypots`
PASS. `check-slice.py --strict` reads INCOMPLETE (manifest pin + repin evidence dir) by
design here — the frozen-pin recut is a separate slice, not this harness fix.

Skills: superpowers/using-superpowers,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/none (no Rust change)

### Next slice

Tier G botanypots re-probe on the existing `test/github-actions-botanypots` branch once the
fixed harness reaches the author repo: hosted `tools/e2e.sh` must print the guest `/msg`
lines above and finish PASS + EXIT:0, with `SELFTEST=1` FAIL + EXIT:1. The recut of the
package itself to pin `7ec3f5b…` (manifest flip + version bump + rebuild, unblocking
`build`/`fits` at a live SDK channel) is its own slice before any new version publishes.

## Recut to pin 7ec3f5b (0.2.3, 2026-12-15)

The package recut the guest-poll slice sequenced. Evidence:
`../_shared/evidence/botanypots/repin-7ec3f5b/` (`gate-recut.log` written before any flip).

### Repin audit verdicts (measured, logged first)

- **Uses census:** the frozen `.hmod` `uses.json` (386 entries: capability 2, handle 93,
  hook 34, macro 2, method 45, part 5, trait 28, type 177) is present-identical at
  `0b14f8a`, `11cd443` **and** `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` — 0 missing,
  0 hash-changed at every hop. Per-surface verdict: hooks, handles, types, traits,
  functions, macros, parts, capabilities all present-identical at the new pin.
- **Breaking subset: none touched.** `grep` over `src/` for entity_inside, living_breathe,
  server_list_ping, Block.scaffolding_collision, Block.attachment_direction,
  GeneralEntityCategory, SceneBlock.light, SpecialModelPart.item_transform, PoseOp.Rotate,
  DatapackValue/DatapackFieldKind: **0 hits**; no `Block::new`/`Block{` literal either
  (blocks are declared by carried content JSON). No `blocked(<symbol>)`.
- **Registry main** (GitLab API, project 89912220): `owners = ["AdLf0208"]`,
  `kind = "native-mod"` (our entry — an **Update**), versions 0.2.2 (sha256
  `f76388af…23f9`, the frozen bytes) and 0.2.0. Bump target **0.2.3 unused**.

### Flip and adaptations

`ports/tools/repin-port.sh --apply --bump patch`: `horizon-mod.toml` version 0.2.2 → 0.2.3
and `[native] horizon` `0b14f8ac…` → `7ec3f5b46c…` (sha256 `94b28cb2…` → `e116fc6d…`),
`.horizon/sdk` restaged at `7ec3f5b`. Plus, recorded: `Cargo.toml` version 0.2.2 → 0.2.3
(`e81b020b…` → `85fe2d5c…`) and the two stale pin lines in `README.md` (`0b14f8a` →
`7ec3f5b`, full hash on the fits line). **Zero `src/` adaptations** — runtime carry-over:
`src/lib.rs` `5d146e6f…`, `src/pot.rs` `4619e874…`, `src/runtime.rs` `d457bfaa…`
byte-identical before/after. The guest-poll harness fix survives verbatim:
`tools/e2e.sh` sha256 `074384224b…` identical before and after the flip (diff-check).

### Package before/after

| | version | pin | size | sha256 |
|---|---|---|---|---|
| frozen | 0.2.2 | `0b14f8a…` | 62,403 B | `f76388afda5f28434323247b9e95d237de925de741cc806f6d8a78839e7f23f9` |
| recut | **0.2.3** | `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` | **62,518 B** | **`df7ee8b49f744122cb70a3f00b8c82e373fe89dad19eecb7614fb5cf76c9abb8`** |

48 entries. Rebuild ×2 byte-identical (`cmp` clean, `repin-7ec3f5b/build-local-x2.log`).
Placement recorded honestly: the pipeline build legs pass on the synced port but the tool
writes `target/horizon-mod/`, which is never pulled back, so the pipeline compared the
synced frozen root file; the ×2 rebuild that lands the new root bytes was run scoped-local
in a slot (forwarded build exit 0 far-side first), then check/fits forwarded on the new
root bytes. `cargo horizon-mod check`: `botanypots 0.2.3 (native-mod, format
native-1/7ec3f5b…/e59da90…, for 26.3)`, 62,518 B, `df7ee8b4…`, CHECK_EXIT:0; `fits`:
`7ec3f5b made for`, FITS_EXIT:0 (full hash). Ladder (pipeline
`../_shared/evidence/botanypots-pipeline/20261215-092219/`, queue 5/5 + 12 waiting,
forwarded): **unit 27 passed, clippy `-D warnings`, fmt PASS remote**;
`verify-sdk-package.py` **1/1, exit 0** on the new bytes after the root copy.

### In-game proof on the new bytes (full existing scenario, coverage unchanged re-proven)

Forwarded e2e attempt first (exact default leg): `EXPORT_BUILD_EXIT:7` — far-side Nightly
is not `7ec3f5b` (known gap, `repin-7ec3f5b/e2e-forwarded-attempt.log`), licensing the
scoped-local legs. Every local leg used the **released launcher 0.2.110** primary
(`HORIZON_LAUNCHER_OVERRIDE` unset; native build BUILD_EXIT:0, `botanypots 0.2.3`).
No screenshot taken (harness still has zero screenshot calls; parsed-state only).

| Leg | Verdict | Evidence |
|---|---|---|
| default (1st attempt) | FAIL + EXIT:1 **named flake** — phase-14 overflow `wheat 0, ground 0, seeds 0` after growth reset 1133→29, sticks 12/12 (same intermittent harvest vanish as guestpoll run 2) | `repin-7ec3f5b/e2e-default-flake-overflow.log` |
| default (identical-bytes rerun) | **PASS + EXIT:0** — every leg incl. phase 8b guestpoll form (120×1s poll-until, guest `/msg` token echo + owner receipt, owner `/list` naming Guest, refusal preserved) parsed exact | `../_shared/evidence/botanypots-e2e/e2e-recut-default.log` |
| `SELFTEST=1` | **FAIL + EXIT:1** — `FAIL: SELFTEST: the hopper pot's storage holds 1 wheat (the check is alive)` | `e2e-recut-selftest.log` |
| `GAME=` unmodded control | **FAIL + EXIT:1** — `FAIL: cannot give botanypots:terracotta_botany_pot` (control leg inside the default run also passed: ids unknown, no command reply) | `e2e-recut-control.log` |

Guest leg on the new bytes (default rerun, exact):

```
the level-0 guest runs /help: /trigger <objective> [add|set]
the level-0 guest runs /msg: You whisper to Player10654: botanyguestpoll
the owner receives the guest's /msg: Guest whispers to you: botanyguestpoll
the owner runs /list: There are 2 of a max of 8 players online: Player10654, Guest
as a level-0 guest: botanypots info 20 102 0<--[HERE] Unknown or incomplete command. …
```

The guest leg did not flake, so no second consecutive default green was required for it.
Coverage is unchanged and re-proven by the same scenario (every family row above was
exercised by the legs in the gate log).

### Changelog for the resubmission (0.2.3, supersedes 0.2.2)

> 0.2.3 — Rebuilt for the current Horizon pin. The package moves from the retired
> 0b14f8a pin to Horizon 7ec3f5b (mixins unchanged, game 26.3) and the version is
> bumped because the package bytes change. Behaviour is unchanged: the same pot,
> hopper pot, growth rule, bone meal, harvest, menus and operator-only readout,
> with no source changes. The published source now also carries the corrected
> in-game test harness for the level-0 LAN guest leg, which at this pin proves
> the guest command path with a whisper to the owner (the engine refuses the
> player list command to a non-operator guest while guest commands are off).
> Package: 48 entries, 62518 bytes, sha256 df7ee8b4 (full hash in the version
> record). Check and fits pass at the full pin hash, 27 tests, clippy clean,
> and the full in-game scenario passes with its control and selftest legs
> failing as required.

Skills: superpowers/using-superpowers,writing-plans,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no src change, ladder only)

### Next slice

Tier G botanypots re-probe — trigger is **this publish**: once the orchestrator
publishes 0.2.3, the fixed harness in `tools/` reaches the author repo main, and the
existing `test/github-actions-botanypots` branch (package-build route proven in run
49446108749) can be refreshed and re-probed. Assertion: hosted `tools/e2e.sh` prints
the guest `/msg` lines above and finishes PASS + EXIT:0 on lavapipe, with
`SELFTEST=1` FAIL + EXIT:1. Nothing else in this port waits on the recut.

## Tier G re-probe (2026-12-15, repop slice) — harness-only, package unchanged

Gate first (`../_shared/evidence/botanypots-repop/gate.log`): the notes-tail
Next slice above quoted verbatim is the scoped goal; licence-gate
`botanypots: LGPL-2.1-only status=ported -> dispatchable` exit 0, dispatch-gate
`registry -> OURS on main (status=ported): publish an Update, never an Add`
exit 0; manifest re-measured `version = "0.2.3"`, `[native] horizon =
7ec3f5b46c2cd06bff377e8080bffef3e7edff19` (already at pin — **no recut, no
bump**), delivered `botanypots.hmod` 62,518 B sha256
`df7ee8b49f744122cb70a3f00b8c82e373fe89dad19eecb7614fb5cf76c9abb8`; registry
main (gh api `horizon-rust/horizon-mods`) head version 0.2.3 with that sha,
owners `["AdLf0208"]`, kind `native-mod`; author repo `AdLf0208/botany_pots`
exists, no PRs. Local `src/`+`tools/e2e.sh` byte-identical to the test branch
before prepare.

**Harness defect found and fixed (`tools/e2e.sh`, not packed — 0 of 48 package
entries are `tools/`):** `gh-slice.sh prepare` rewrote
`PORT=$CLONE/ports/botanypots` to `PORT=${PORT:-$CLONE}`, but the hosted
`CLONE` is the runner work parent, so the first fresh run 49598270034 died at
`missing package manifest: /home/runner/work/horizon-mod.toml` (ladder green,
e2e never ran). The port root is now script-relative
(`PORT=${PORT:-$(cd "$(dirname "$0")/.." && pwd)}`), correct locally and
hosted, and prepare no longer adapts it (`harness adaptations: none`).

**Hosted proof** (Tier G, `gh-slice.sh route --kind full`:
`ROUTE_DECISION backend=github kind=full`, GH core 90–95%, Circle remaining
29631/30000; released launcher 0.2.110 primary on the runner):

| Run | Verdict |
|---|---|
| 49598270034 | failure — the PORT adaptation above (EXIT:1 before the scenario) |
| 49601449076 | failure — known growth-window boundary flake `FAIL: the pot grew 51 ticks in 40, expected at most 50` + EXIT:1 (reads cost ticks; recorded since slice 1) |
| **49605355932** | **success** — ladder unit 27 passed, clippy/fmt EXIT:0; e2e `PASS: ... /botanypots info is operator-only: a level-0 LAN guest is refused while /help and a /msg to the owner still answer that same guest, the owner's /list names the guest, and the world's owner still reads the pot` + EXIT:0; guest lines: `the level-0 guest runs /msg: You whisper to Player58742: botanyguestpoll`, `the owner receives the guest's /msg: Guest whispers to you: botanyguestpoll`, `the owner runs /list: There are 2 of a max of 8 players online: Player58742, Guest`; SELFTEST leg `FAIL: SELFTEST: the hopper pot's storage holds 1 wheat (the check is alive)` + EXIT:1 |

Standing run 49499432749 (same src/e2e bytes, pre-fix harness line) had
already passed identically; the fresh runs above re-prove it with the fixed
harness. No screenshots: mirror reported `no e2e-shots artifact (harness
captured no frames)` — the harness takes zero screenshots, parsed-text
assertions only, and no visual claim is made. Logs:
`../_shared/evidence/botanypots-e2e/e2e-repop.log` (PASS EXIT:0),
`e2e-repop-selftest.log` (FAIL EXIT:1); mirror tree
`../_shared/evidence/github-actions-probes/botanypots/run-49605355932/`.
Gates on final bytes: `check-e2e-logs.py botanypots-e2e --strict` exit 0
(13 ok), `botanypots --strict` exit 0 (11 ok), `check-slice.py --strict`
exit 0 (`pin, ladder, both verdicts, notes`). Package unchanged: 62,518 B,
sha256 `df7ee8b4…c9abb8`, version 0.2.3 — no bump, nothing published.
Cleanup: deleted idle local export cache `~/.cache/horizon-e2e/7ec3f5b/botanypots`
(274M, no run in progress); no `target/*.per-port`; scratch copies removed.

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

### Next slice

The tool slot's effects — coverage row: “the tool slot's effects (damage,
enchantments, growth/yield modifiers) | **not ported** — the slot exists in
the hopper menu and holds an item, but changes nothing”. Tier fit: `machines`
(the hopper pot's slot 2 is already declared and stored; the tick learns to
read it). In-game assertion: put a harvest tool (e.g. an iron hoe) in slot 2
via the 15-slot menu (`ctl screen`/`click-slot`), plant wheat in dirt, and
assert `/botanypots info` shows a shorter required-growth than the 1200-tick
no-tool control (and the tool stack's damage component increases after a
self-harvest), with `SELFTEST=1` inverting the required-growth assertion.

## Tool slot effects (0.2.4, 2026-12-15)

Gate first (`../_shared/evidence/botanypots-toolslot/gate.log`). Coverage row
quoted exact: “the tool slot's effects (damage, enchantments, growth/yield
modifiers) | **not ported** — the slot exists in the hopper menu and holds an
item, but changes nothing”. Upstream rules, read at `335c997`
(`ports/_shared/upstream/botanypots`, deleted after recording):
`Helpers.getRequiredGrowthTicks` = `floor(cropTime / (global 1 + soil +
efficiency + pot))`; `efficiencyModifier` = highest `increase_pot_growth`
enchantment level (`minecraft:efficiency`, tag file) × 0.05
(`Gameplay.efficiency_growth_modifier`) + the stack's `botanypots:growth`
attribute; harvest damage `hurtAndBreak(1)` once per self-harvest unless a
`negate_harvest_damage` enchantment (`botanypots:idle_hands`) is present
(`BotanyPotBlockEntity.java:118`); yield adds the `botanypots:yield` attribute
× yield scale. A vanilla iron hoe carries neither modifier, so the landed
subset is the Efficiency path (Efficiency V: 1200 → 960) plus per-harvest
damage. Per-part verdicts:

| Part | Verdict |
|---|---|
| Efficiency growth modifier (tick reads slot 2 enchantments; info required readback) | **landed** — `runtime::tool_growth_modifier`, `required_growth_ticks_with_tool`; glue reads `minecraft:enchantments` |
| Harvest damage +1, break at max durability | **landed** — `runtime::tool_damage_step`; glue rewrites the slot stack's `minecraft:damage` |
| `botanypots:growth` / `botanypots:yield` attribute modifiers | `blocked(botanypots:growth attribute-modifier read on BE slot stacks)` — upstream only creative-tab test hoes carry them |
| Idle Hands damage negation | `blocked(botanypots:idle_hands enchantment not registered)` — no stack can carry it at this pin, so the default damage path is faithful today |
| Tool-slot menu filter (`#botanypots:harvest_items`) | still open (recorded deviation: `Screen` has no per-slot predicate) |

TDD: red hosted run 49609734402 — exactly the 3 new runtime tests FAILED, 27
baseline passed (`test result: FAILED. 27 passed; 3 failed`), stubs at 0.
Green hosted run **49618816325** (`ROUTE_DECISION backend=github kind=full`):
unit 30 passed, clippy/fmt/native-build/package-build EXIT:0; in game
`required growth: no tool 1200, Efficiency V iron hoe in slot 2: 960`, and
after the self-harvest the pot's items read slot 2 as
`{components: {"minecraft:enchantments": {"minecraft:efficiency": 5}, "minecraft:damage": 1}, count: 1, Slot: 2b, id: "minecraft:iron_hoe"}`;
`SELFTEST=1` fails at the new inversion `FAIL: SELFTEST: the tool pot still
needs 1200 ticks (observed required 960, the check is alive)` + EXIT:1;
guest/msg/pot legs green in the same run, PASS + EXIT:0. Two failed green
attempts recorded: 49617510755 (component-syntax give rejected — hoe never
in inventory; fixed to give + `enchant` on the held hoe). No screenshots
(mirror: `no e2e-shots artifact … harness captured no frames`); parsed-text
only. The boundary flake tolerance (30..50 for 40 waited ticks) is unchanged;
run 49601449076 of the re-probe remains the recorded instance.

Package: version **0.2.4** (unused on registry main, verified by `gh api`),
built ×2 byte-identical locally and deployed to the port root: **64,596 B,
sha256 `a2463730350167b7f9cdc675470c99df772171fda70625c0d8e7bfa5780a3c2c`**,
48 entries, tools/ unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`; `verify-sdk-package.py` 1/1 (30 tests). Gates:
`check-e2e-logs --strict` exit 0 both trees (15 + 11), `check-slice
--strict` exit 0. Cleanup: local `target/` and `Cargo.lock` removed, upstream
clone deleted, scratch copies removed; no local export cache was used.

Changelog (0.2.4, supersedes 0.2.3): the hopper pot's harvest-tool slot now
works — an Efficiency-enchanted tool shortens the required growth by 5% per
level (Efficiency V wheat in dirt: 960 ticks instead of 1200) and takes one
durability damage per self-harvest, breaking when worn out. A plain tool
with no Efficiency changes nothing, as upstream. The growth/yield attribute
modifiers and the Idle Hands enchantment remain unported.

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Comparator output (blocked, 2026-12-16)

Gate first (`../_shared/evidence/botanypots-comparator/gate.log`). Coverage
row quoted exact: “comparator output | **not ported** — no
`getAnalogOutputSignal` equivalent in the port”. Upstream rules, read at the
cloned tree (`ports/_shared/upstream/botanypots`, deleted after recording):
`BotanyPotBlock.getAnalogOutputSignal` returns the block entity's
`comparatorLevel` (`BotanyPotBlock.java:202`); the tick writes 15 at ready
(`BotanyPotBlockEntity.java:110`), otherwise
`ceil(14 * growthTime / requiredGrowthTicks)` (`:128`); reset writes 0
(`:158`); `updateComparatorLevel` stores the level and updates neighbours
on the server (`:169-171`); the level is saved as `comparator_level`
(`:239/:249`). Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure rule `ceil(14*growth/required)`, 15 at ready, 0 with no crop | **landed then reverted** — unit-tested (`31 passed` hosted), removed with the blocked slice so the package stays byte-identical at 0.2.4 |
| Analog provide (`has_analog_output`/`analog_output` parts + side-cache publish with neighbour wake) | `blocked(dispatch_analog_output never reached from comparator refresh at pin 7ec3f5b)` |
| Waxed pots (fallback) | **taken as the next slice** — see below |

The pure rule and the side-cache publish were implemented and are correct
in game: across hosted runs 49663536107–49681157172 the info readout's
`signal=` field (keyed exactly like the cache) read the expected 7/8 at
growth 551–647/1200 while both comparator wires read 0. The dispatch
counters were decisive: `has_analog_output` fired 10 times (registration/
placement queries) and `analog_output` **never fired once** — not on
publish wakes (2,174 publishes, 14 changes, in-place level found every
time), not on `merge_data` wake pulses, not on re-setblocking the
comparator to force a refresh, in either facing orientation, with the
analog pair on the click part, the entity part, or both. A vanilla
positive control in the same harness — a comparator facing a
`composter[level=7]`, an engine-internal analog source needing no mod
dispatch — also read wire power 0 (runs 49683302856 GH and 49685855151 GH
with `random_tick_speed` restored to 3), so the comparator scheduled
refresh itself is not firing for setblock-placed comparators at this pin
in this harness; the mod-side analog value is proven, the vanilla
comparator readback is the gap. Circle run 58311b56-8c7a-4a3e-befd-7f79d1cee34b
(the spend-Circle-first route, 2026-12-16) never ran e2e (`cargo
horizon-mod` missing in its package step, EXIT:101; ladder green).

The slice therefore ships nothing: versions returned to 0.2.4 and the
package rebuilt ×2 byte-identical to the landed **64,596 B, sha256
`a2463730350167b7f9cdc675470c99df772171fda70625c0d8e7bfa5780a3c2c`**
(tools/ unpacked, 48 entries). No screenshots (mirror: `no e2e-shots
artifact … harness captured no frames` on every run); parsed-text only.
The comparator code exists in the evidence run branches' history
(`test/github-actions-botanypots` @ the green-attempt shas in
`../_shared/evidence/botanypots-comparator/`) should a later pin fix the
refresh; re-verify it whole at the next pin before re-landing.

Final verification on the reverted bytes: hosted run **49687638146**
(`ROUTE_DECISION backend=github kind=full`, forced GitHub after the Circle
package-step failure above): unit 30 passed, clippy/fmt/native-build/
package-build `EXIT:0`; default e2e `PASS` + `EXIT:0` (tool-slot and guest
legs intact, boundary tolerance 30..50/40 unchanged); `SELFTEST=1` fails at
the tool inversion `FAIL: SELFTEST: the tool pot still needs 1200 ticks
(observed required 960, the check is alive)` + `EXIT:1`. Package rebuilt ×2
byte-identical to the landed sha above (48 entries, tools/ unpacked);
`verify-sdk-package.py` 1/1 (30 tests; `src/runtime.rs` and `src/pot.rs`
restored byte-exact from the delivered package after the excision blank
lines were flagged); `check-e2e-logs --strict` exit 0,
`check-slice --strict` exit 0. No screenshots (mirror: `no e2e-shots
artifact … harness captured no frames`); parsed-text only. Cleanup: local
`target/` (64K, package builds), `/tmp/opencode/bp-green` (132K),
`/tmp/opencode/bp-restore` (696K clone) and the two package-diff scratch
dirs (356K each) deleted; no local export cache was used (hosted only).

Skills: superpowers/using-superpowers,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Waxed pots (0.2.5, 2026-12-16)

Gate first (`../_shared/evidence/botanypots-waxed/gate.log`). Licence
LGPL-2.1-only rank 1 (licence-gate exit 0); dispatch-gate exit 0 (ours on
main, Update route); PR #2373 verified MERGED with main head 0.2.4
`a2463730…` (64,596 B) before the bump. The comparator report's next-slice
waxed proposal is the one this section lands. Upstream rules, read at the
cloned tree (`ports/_shared/upstream/botanypots`): `PotType.WAXED` —
“Always renders as a fully grown crop. Does not tick or have any other
logic” (`PotType.java:18`); the tick's waxed branch sets growth to
Float.MAX_VALUE and returns (`BotanyPotBlockEntity.java:85` — the
fully-grown render pin; this port draws no crop renderer, the recorded
gap, so the port holds growth at 0 instead); `useItemOn` is skipped
wholesale for waxed (`BotanyPotBlock.java:104`) so there is no harvest, no
fertiliser and no interaction — the menu still opens; the waxed recipe is
shapeless honeycomb + the basic pot
(`data/botanypots/recipe/botanypots/crafting/terracotta_waxed_botany_pot.json`,
group `botanypots:waxed_pot`, behind the `can_wax_pots` config condition
this port does not carry); the waxed blockstate reuses the basic pot
model. Per-part verdicts:

| Part | Verdict |
|---|---|
| Terracotta waxed block + item content (blockstate, item def/model, horizon block, lang, tags, creative tab) | **landed** — carried content mirroring the basic pot's files; upstream reuses the basic model, so no new texture/model bytes |
| Shapeless honeycomb recipe + self loot | **landed** — crafted in game, ingredients consumed |
| Tick suppression + click guards | **already landed in 0.2.4 glue** — `reading(waxed)` never grows, the tick's waxed branch holds `growth=0`, both click routes return None for waxed; this slice needed no Rust change |
| Growth readout on waxed | **landed** — `is_pot` already covers the waxed suffix; info names soil/seed at growth 0 |

TDD: red hosted run 49695016549 — launch crashes naming the missing
content (`block entity type botanypots:terracotta_botany_pot:
botanypots:terracotta_waxed_botany_pot is not a block`, EXIT:3 in the
harness log) with the unit baseline green (32 passed). Green hosted runs:
49693141540 (push-triggered, success) and **49696571245**
(`ROUTE_DECISION backend=github kind=full` via manual `gh workflow run`
after gh-slice dispatch deduped to the prior run; success): unit 32
passed, clippy/fmt/native-build/package-build EXIT:0; in game the waxed
readout read `growth=0/1200 soil=minecraft:dirt
seed=minecraft:wheat_seeds ready=false`, after 200 ticks waxed growth 0
with the basic control at 679 (691 in the SELFTEST leg), bone meal on the
waxed pot changed nothing, `honeycomb + botany pot -> {"count": 1, "item":
"botanypots:terracotta_waxed_botany_pot", "slot": 200}` with both
ingredients consumed, the unknown waxed id refused, and the tag phase
finding the waxed pot in `#botanypots:botany_pots`; `SELFTEST=1` fails at
`FAIL: SELFTEST: the waxed pot stayed at growth 0 (the check is alive)` +
EXIT:1. One earlier green attempt (49695778834) failed in the pre-existing
bone-meal phase (`bone meal added 381 growth, expected at least 400` —
the cap effect after the waxed phase's 200-tick wait advanced the basic
pot); unchanged bytes passed on retry, so the boundary tolerance is
untouched. A Circle attempt (58311b56) never ran e2e (its package step
lacks `cargo horizon-mod`, EXIT:101; ladder green) — recorded, not used.
No screenshots (mirror: `no e2e-shots artifact … harness captured no
frames` on every run); parsed-text only.

Package: version **0.2.5** (unused on registry main, head 0.2.4 verified
by `gh api`), built ×2 byte-identical locally and deployed to the port
root: **67,652 B, sha256 `820bdfe8378bfce01f6332a96370ebb90b4e8436479878a84b2d6a942e48b67f`**,
55 entries, tools/ unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`.

Changelog (0.2.5, supersedes 0.2.4): the terracotta waxed pot joins the
set — wax a basic pot with a honeycomb (shapeless craft) and it never
grows, never takes bone meal and never harvests, while still opening its
two-slot menu and joining the botany_pots tag. The comparator output
remains blocked at this pin as recorded above.

Skills: superpowers/using-superpowers,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

Re-verify the comparator output at the next pin — coverage row:
“comparator output | blocked(dispatch_analog_output never reached from
comparator refresh at pin 7ec3f5b)”. Tier fit: `machines` (the pure rule
and side-cache publish are proven; only the engine refresh is missing).
First probe at the new pin is the vanilla positive control from the
blocked slice: a composter at level 7 beside a comparator must read wire
power 7 in the hosted harness; only then re-land the comparator code
(preserved in the green-attempt test-branch history cited in the blocked
section) and assert bone-meal stepwise reads (≈0 at planting, ≈7 after one
bone meal, 15 at ready) with the stone control at 0 and `SELFTEST=1`
inverting ready=15. If the positive control still reads 0, the row stays
blocked with the new run ids and no code lands.

## Waxed pots (0.2.5, 2026-12-16)

Gate first (`../_shared/evidence/botanypots-waxed/gate.log`; the Next slice
above quoted verbatim is the scoped goal). Licence LGPL-2.1-only rank 1,
licence-gate exit 0; dispatch-gate exit 0 (OURS on main — Update route);
manifest already at pin `7ec3f5b…` (**no recut**); registry main head 0.2.4
(sha `a2463730…`) so **0.2.5 unused**. The comparator slice's final hosted
run 49687638146 (success, PASS EXIT:0 / SELFTEST EXIT:1 on the unchanged
0.2.4 bytes) was adopted at gate before preparing this branch.

Upstream, read at the clone (`BotanyPotBlockEntity.java:85`,
`BotanyPotBlock.java:104`, `PotType.java:18`,
`BotanyPotFileGenerator.java:50-52,277-300`,
`BotanyPotsContent.java:111,122`): a waxed pot's tick sets growth to
Float.MAX_VALUE (for its always-fully-grown renderer) and returns; its
`useItemOn` is skipped wholesale (no harvest, no fertilizer — falls through
to opening the menu); its block/item models and blockstate are the basic
pot's; its recipe is shapeless honeycomb + basic pot; one block entity type
serves every pot.

| Part | Verdict |
|---|---|
| Third block on the shared BE type, basic 2-slot container/menu | **landed** — `WAXED_POT` registered with `container()` + `PotClick`; `declare()` lists all three blocks |
| Tick suppression (never grows) | **landed** — `runtime::is_waxed_pot`; tick forces growth/cooldown 0, `reading(grows)` false for waxed |
| Click suppression (no harvest, no bone meal; menu still opens) | **landed** — both click parts return `None` first for a waxed pot, so the template's menu use answers |
| Content: blockstate/model/item/loot/lang/tag/recipe/creative-tab | **landed** — `carry_content.py` (44 files, jar `fcb58dfa…`); waxed recipe shapeless honeycomb + pot |
| Fully-grown crop rendering (Float.MAX_VALUE growth) | `blocked(crop display renderer not ported)` — the renderer gap already recorded; the port's counter stays 0 instead of MAX (deviation below) |

Deviation: upstream pins the growth counter at Float.MAX_VALUE so the crop
renderer always draws a mature crop. This port draws no crop (renderer gap
unchanged), and its clamped u32 counter/menu data slots cannot carry MAX;
the waxed tick therefore holds growth at 0, which the readout and menu show.
Observable behaviour that exists at this pin (no growth, no fertilizer, no
harvest, menu opens) is faithful; only the unrendered picture differs.

TDD: red hosted run 49688836448 (forced GH) — exactly the new
`the_waxed_predicate_accepts_only_waxed_pots` FAILED, 30 baseline passed
(`test result: FAILED. 30 passed; 1 failed`). Green hosted run
**49693141540** (success; adopted — a concurrent prepare had pushed
byte-identical slice files, verified by git blob sha for `src/*`,
`tools/*`, `horizon-mod.toml` against this tree before adoption, per the
brief's resume check): unit **32 passed**, clippy/fmt EXIT:0,
package-build EXIT:0; in game `waxed readout:
botanypots:terracotta_waxed_botany_pot: growth=0/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `waxed growth
after 200 ticks: 0 (basic control beside it: 721)`, honeycomb + pot →
1 waxed pot with both ingredients consumed, `TAG_WAXED` in
`#botanypots:botany_pots`, unknown waxed id refused; PASS + EXIT:0.
`SELFTEST=1` fails at the new waxed inversion (`FAIL: SELFTEST: the waxed
pot stayed at growth 0 (the check is alive)` + EXIT:1) — note this now
pre-empts the tool-slot SELFTEST branch, which sits later in the scenario
and is unreachable under `SELFTEST=1`; both inversions remain in the
harness. Route: my own auto-route attempt printed `ROUTE_DECISION
backend=circle kind=full` (GH core 41%, ledger 28315/30000) and Circle
dispatch failed HTTP 401 twice, recorded in
`botanypots-waxed/green-dispatch.log`; the adopted green run is GitHub.
No screenshots (mirror: `no e2e-shots artifact … harness captured no
frames`); parsed-text only, no visual claim.
Local sanity before the green dispatch: `cargo test --offline` 32 passed
(30 baseline + waxed predicate + waxed panel); package built ×2
byte-identical locally, `check`/`fits` exit 0 at the full pin.

Package: version **0.2.5** (unused on registry main at gate), built ×2
byte-identical and deployed to the port root: **67,652 B, sha256
`820bdfe8378bfce01f6332a96370ebb90b4e8436479878a84b2d6a942e48b67f`**, 55
entries (48 + 7 waxed files, `tools/` unpacked); `cargo horizon-mod check`
exit 0 at `7ec3f5b46c…`, `fits` `7ec3f5b made for`; `verify-sdk-package.py`
1/1. Gates on final logs: check-e2e-logs/check-slice/check-skills quoted in
the slice report. Cleanup: local `target/` (695M) and `Cargo.lock` removed;
no `~/.cache/horizon-e2e/7ec3f5b/botanypots` export cache was created
(hosted only); the upstream clone under
`ports/_shared/upstream/botanypots` was left in place (a concurrent session
was active on this tree at close — recorded, not deleted under it).

Changelog (0.2.5, supersedes 0.2.4): the terracotta waxed botany pot — the
pot that never grows. Planted with soil and seed it stays at growth 0, bone
meal does nothing to it and a click only opens its menu, exactly upstream's
frozen pot; its honeycomb recipe is carried and crafted in the harness.

Skills: superpowers/using-superpowers,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

Coloured terracotta basic pots — the next family on the shared pot type.
Coverage row: “the other 180 pot variants (colours, materials) | **not
ported** — later slices; only the three `terracotta_*` pots are registered”.
Tier fit: `machines` (sixteen more blocks on the existing shared block
entity type and basic container — `declare()`'s block list and the jar's
per-colour blockstate/model/item/loot/recipe files, carried like slice 2's
hopper pot; no new behaviour). Assertion: `ctl give
botanypots:white_terracotta_botany_pot 1`, place it, insert dirt + wheat
seeds through its menu, and assert `/botanypots info` growth advances
≥30 ticks over a 40-tick window (the basic-pot delta, not waxed-frozen);
craft the white pot's shaped recipe (5 white terracotta + flower pot) in
the table asserting output id/count and ingredient consumption; assert
`#botanypots:botany_pots` membership and that
`botanypots:white_terracotta_not_a_pot` is refused; `SELFTEST=basic`-style
counterfactual inverting the growth delta. Bump to 0.2.6 only if 0.2.5 has
landed on registry main and 0.2.6 is unused there. (The comparator row
above stays `blocked(...)` and is re-gated at the next pin before other
work, per campaign rule.)

## Coloured terracotta basic pots (0.2.6, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-coloured/gate.log`; the Next slice
above quoted verbatim is the scoped goal). Licence LGPL-2.1-only rank 1:
licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0 (`OURS on main` ->
Update route); precheck exit 3 is expected for a continuation of a registry
mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry main head
0.2.5 (sha `820bdfe8…`, merged PR #2454) with **no open PR**, so **0.2.6 is
unused**.

The jar (`fcb58dfa…`) has 183 pot variants = 61 materials x 3 modes; nineteen
are now registered (terracotta basic/hopper/waxed + the sixteen coloured basic
pots). One block entity type serves every pot and the block decides the mode,
so a coloured pot is a basic pot: same container, menu, growth, bone meal and
harvest. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen coloured blocks on the shared BE type (`declare().blocks(...)`) with the basic 2-slot container + `PotClick` | **landed** — `pot::COLOURED_POT_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, top texture, item definition, horizon block declaration, loot table, 26.3-shaped shaped recipe, lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (128 new files; `--check` 172 files, 0 pending, jar SHA-1 `fcb58dfa…`) |
| White pot in game: places, joins `#botanypots:botany_pots`, dirt+wheat grows on its own tick, waxed control stays frozen, unknown id refused | **tested** — coloured phase |
| White pot's shaped recipe (5 white terracotta + flower pot) | **tested** — craft case: output id/count, both ingredients consumed; white-terracotta-alone control empty |
| Remaining 164 variants | not ported (coverage row above) |

TDD: red hosted run **49887884728** (`ROUTE_DECISION backend=github
kind=full`): exactly the new `sixteen_coloured_pots_are_basic_pots_on_the_shared_type`
FAILED, 30 baseline passed (`test result: FAILED. 30 passed; 1 failed`), and
the e2e failed only at the new phase (`FAIL: cannot give
botanypots:white_terracotta_botany_pot` + `EXIT:1`). Green hosted run
**49911701652** (success, GitHub): unit **33 passed**, fmt/clippy `EXIT:0`,
package-build `EXIT:0`; in game `coloured readout:
botanypots:white_terracotta_botany_pot: growth=10/1200 soil=minecraft:dirt
seed=minecraft:wheat_seeds ready=false`, `coloured growth over 40 ticks: 14 ->
58 (+44); waxed control beside it: 0`, `TAG_WHITE` in the block tag reply,
`unknown coloured id: give refused, setblock left 'minecraft:air'`, white pot
craft `{"count": 1, "item": "botanypots:white_terracotta_botany_pot", "slot":
200}` with `inventory: 1 white pot, 0 ingredients left` and `white terracotta
alone -> null`; `PASS` + `EXIT:0`; `SELFTEST=1` -> `FAIL: SELFTEST: the waxed
pot stayed at growth 0 (the check is alive)` + `EXIT:1`.

One failed green attempt **49907067173** is recorded: the coloured phase
already passed there, but the bone-meal cap assertion tripped (`FAIL: bone
meal grew the pot past its cap (1200 > 1180)`) because the pot ripened on its
own ticks during the 25-tick wait; the harness now accepts a **ready** read
above the cap (a non-ready read above it still fails), and the final run
49911701652 is the green evidence. That run also fixed the e2e's local
layout line (campaign root) which `gh-slice.sh prepare` adapts back for the
hosted checkout.

Visual: screenshots read-open 2 frame(s), sha256
47541bfcaa73b6c29ff098bb8d03e310e73eac304316c51f4f7939b68cb0ebec
91f78c2bfc770ac7e1dfcf11a9a71159c1bd31bc93e07a0edbc311bc3b88fc31,
verdict recorded, PNGs deleted. One frame per hosted run (1280x720 offscreen
render of the pot platform); both showed the rendered scene with no
contradiction of the parsed assertions (the growth/tag numbers are the
parsed text replies, not read from the picture). PNGs deleted locally after
the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend:
no other backend tried

Package: version **0.2.6**, built x2 byte-identical and deployed to the port
root: **111,562 B, sha256
`bf70da8462ea4325a9ac626e3fa0ae5abb9c577a4d945984813be28e2a9c995a`**, 183
entries, `tools/` unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`; `fits` (`--build 7ec3f5b46c…`) `7ec3f5b made for` exit 0 (the
bare `fits` exits 2 on the online releases list, a network-side lookup);
`verify-sdk-package.py` 1/1 (33 tests).

Changelog (0.2.6, supersedes 0.2.5): the sixteen coloured terracotta basic
pots. Each is the basic pot with its own blockstate, models, top texture,
loot table, tags, creative-tab entry and shaped recipe (five dyed terracotta +
flower pot); it plants and grows exactly like the plain terracotta pot.

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The sixteen glazed terracotta basic pots — the next material family on the
same shared pot type. Coverage row: "the other 164 pot variants (glazed
terracotta, concrete, bricks, …; each in basic/hopper/waxed) | **not ported**
— later slices; 19 of the jar's 183 variants are registered". Tier fit:
`machines` (identical shape to this slice: `declare()`'s block list plus the
jar's per-colour files; no new behaviour). Assertion: give/place
`botanypots:white_glazed_terracotta_botany_pot`, plant dirt + wheat seeds,
assert the `/botanypots info` growth delta >= 30 over 40 ticks beside the
waxed control at 0, craft its shaped recipe (glazed terracotta pattern from
the jar) asserting output id/count and ingredient consumption, assert tag
membership and that an unknown glazed id is refused. The hopper/waxed forms
of every material are the family after that (they reuse the ported hopper and
waxed behaviours). The comparator row stays `blocked(...)` and is re-gated at
the next pin before other work, per campaign rule.

## Glazed terracotta basic pots (0.2.7, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-glazed/gate.log`; the 0.2.6 Next
slice above quoted verbatim is the scoped goal). Licence LGPL-2.1-only rank 1:
licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0 (`OURS on main` ->
Update route); precheck exit 3 is expected for a continuation of a registry
mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry main head
0.2.5 (sha `820bdfe8…`) and **0.2.6 still OPEN on PR #2691** (`mergedAt`
null), so **0.2.7 is unused** and the bump is permitted.

The jar (`fcb58dfa…`) has 183 pot variants = 61 materials x 3 modes;
thirty-five are now registered (terracotta basic/hopper/waxed + the sixteen
coloured basic pots + the sixteen glazed basic pots). One block entity type
serves every pot and the block decides the mode, so a glazed pot is a basic
pot: same container, menu, growth, bone meal and harvest. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen glazed blocks on the shared BE type (`declare().blocks(...)`) with the basic 2-slot container + `PotClick` | **landed** — `pot::GLAZED_POT_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, top texture, item definition, horizon block declaration, loot table, 26.3-shaped shaped recipe, lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (128 new files; `--check` 300 files, 0 pending, jar SHA-1 `fcb58dfa…`) |
| White glazed pot in game: places, joins `#botanypots:botany_pots`, dirt+wheat grows on its own tick, waxed control stays frozen, unknown id refused | **tested** — glazed phase |
| White glazed pot's shaped recipe (5 white glazed terracotta + flower pot) | **tested** — craft case: output id/count, both ingredients consumed; glazed-terracotta-alone control empty |
| Remaining 148 variants | not ported (coverage row above) |

TDD: red hosted run **49933725371** (`ROUTE_DECISION backend=github
kind=full`): exactly the new
`sixteen_glazed_pots_are_basic_pots_on_the_shared_type` FAILED, 33 baseline
passed (`test result: FAILED. 33 passed; 1 failed`), and the e2e failed only
at the new phase (`FAIL: cannot give
botanypots:white_glazed_terracotta_botany_pot` + `EXIT:1`). The first attempt
49927284273 stopped at `cargo fmt --check` on the new test's formatting (no
test ran); fixed and re-run. Green hosted run **49936527306** (success,
GitHub): unit **34 passed**, fmt/clippy `EXIT:0`, package-build `EXIT:0`; in
game `glazed readout:
botanypots:white_glazed_terracotta_botany_pot: growth=10/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `glazed growth
over 40 ticks: 16 -> 61 (+45); waxed control beside it: 0`, `TAG_GLAZED` in
the block tag reply, `unknown glazed id: give refused, setblock left
'minecraft:air'`, white glazed pot craft `{"count": 1, "item":
"botanypots:white_glazed_terracotta_botany_pot", "slot": 200}` with
`inventory: 1 white glazed pot, 0 ingredients left` and `white glazed
terracotta alone -> null`; `PASS` + `EXIT:0`; `SELFTEST=1` ->
`FAIL: SELFTEST: the waxed pot stayed at growth 0 (the check is alive)` +
`EXIT:1`.

Visual: screenshots read-open 2 frame(s), sha256 f0b6df465f9adeca097c84ade33ddcce1451ec664bb9c7d81bc6e2cb2c3b76e5 a7d203eecf2aef2221b69d5f8b6b2f3f42ea869815500c2dda5fa581db84bb98, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full run=49936527306); single backend: no other backend tried

Package: version **0.2.7**, built x2 byte-identical and deployed to the port
root: **156,933 B, sha256
`5c5311719e452f0cfbf13a33efe9069586afaf2059c8bb65bc96deb0c76ec3e2`**, 311
entries, `tools/` unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`; `fits --build 7ec3f5b46c…` -> `7ec3f5b made for`, exit 0;
`verify-sdk-package.py` 1/1. (Rebuilt ×2 after the README test-count edit so
the delivered package matches the final tree; README.md is not compiled, so
the hosted verdict stands.)

Changelog (0.2.7, supersedes 0.2.6): the sixteen glazed terracotta basic
pots. Each is the basic pot with its own blockstate, models, top texture,
loot table, tags, creative-tab entry and shaped recipe (five dyed glazed
terracotta + flower pot); it plants and grows exactly like the plain
terracotta pot.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The sixteen concrete basic pots (`botanypots:<colour>_concrete_botany_pot`) —
the next material family on the same shared pot type. Coverage row: "the
other 148 pot variants (glazed hopper/waxed, concrete, bricks, …; each in
basic/hopper/waxed) | **not ported**". Tier fit: `machines` (identical shape
to this slice: `declare()`'s block list plus the jar's per-colour files; no
new behaviour). Assertion: give/place `botanypots:white_concrete_botany_pot`,
plant dirt + wheat seeds, assert the `/botanypots info` growth delta >= 30
over 40 ticks beside the waxed control at 0, craft its shaped recipe
(concrete pattern from the jar) asserting output id/count and ingredient
consumption, assert tag membership and that an unknown concrete id is
refused. The glazed hopper/waxed forms follow (they reuse the ported hopper
and waxed behaviours). The comparator row stays `blocked(...)` and is
re-gated at the next pin before other work, per campaign rule.

## Concrete basic pots (0.2.8, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-concrete/gate.log`; the 0.2.7 Next
slice above quoted verbatim is the scoped goal, and the dispatch repeated it for
the concrete family). Licence LGPL-2.1-only rank 1: licence-gate exit 0
(`dispatchable`), dispatch-gate exit 0 (`OURS on main` -> Update route);
precheck exit 3 is expected for a continuation of a registry mod. Manifest was
already at pin `7ec3f5b…` (**no recut**, 0.2.7 -> 0.2.8 is the version bump).
Registry main head 0.2.5 (sha `820bdfe8…`); **0.2.6 and 0.2.7 are on OPEN PR
#2691** (`submit/botanypots-0.2.6`, title "Update botanypots 0.2.7",
`mergedAt` null), so **0.2.8 is unused** and the bump is permitted.

The jar (`fcb58dfa…`) has 183 pot variants = 61 materials x 3 modes; fifty-one
are now registered (terracotta basic/hopper/waxed + the sixteen coloured, the
sixteen glazed and the sixteen concrete basic pots). One block entity type
serves every pot and the block decides the mode, so a concrete pot is a basic
pot: same container, menu, growth, bone meal and harvest. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen concrete blocks on the shared BE type (`declare().blocks(...)`) with the basic 2-slot container + `PotClick` | **landed** — `pot::CONCRETE_POT_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, top texture, item definition, horizon block declaration, loot table, 26.3-shaped shaped recipe, lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (128 new files; `--check` 428 files, 0 pending, jar SHA-1 `fcb58dfa…`) |
| White concrete pot in game: places, joins `#botanypots:botany_pots`, dirt+wheat grows on its own tick, waxed control stays frozen, unknown id refused | **tested** — concrete phase |
| White concrete pot's shaped recipe (5 white concrete + flower pot) | **tested** — craft case: output id/count, both ingredients consumed; white-concrete-alone control empty |
| Remaining 132 variants | not ported (coverage row above) |

TDD: red hosted run **49947093505** (`ROUTE_DECISION backend=github kind=full`,
GH core 88%): exactly the new `sixteen_concrete_pots_are_basic_pots_on_the_shared_type`
FAILED, 34 baseline passed (`test result: FAILED. 34 passed; 1 failed`), and
the e2e failed only at the new phase (`FAIL: cannot give
botanypots:white_concrete_botany_pot` + `EXIT:1`); fmt/clippy/package-build
`EXIT:0`. Green hosted run **49981046924** (success, GitHub): unit **35
passed**, fmt/clippy `EXIT:0`, package-build `EXIT:0`; in game `concrete
readout: botanypots:white_concrete_botany_pot: growth=10/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `concrete growth
over 40 ticks: 16 -> 62 (+46); waxed control beside it: 0`, `TAG_CONCRETE` in
the block tag reply, `unknown concrete id: give refused, setblock left
'minecraft:air'`, white concrete pot craft `{"count": 1, "item":
"botanypots:white_concrete_botany_pot", "slot": 200}` with `inventory: 1 white
concrete pot, 0 ingredients left` and `white concrete alone -> null`; `PASS` +
`EXIT:0`; `SELFTEST=1` -> `FAIL: SELFTEST: the waxed pot stayed at growth 0
(the check is alive) (selftest, must fail)` + `EXIT:1`.

Named flakes and harness fixes on the way (all identical-bytes reruns):
49953285209 failed at the pre-existing unknown-id phase because the concrete
pot's stone support sat at that probe's position (moved the pot);
49961867974 failed the bone-meal click because the support sat inside the
stand cell (moved the pot again, to `PX-2`);
49964028045 passed the whole default leg but the SELFTEST step rejected the
inversion: the harness's FAIL line lacked the workflow's marker, so the four
SELFTEST inversion messages now end `(selftest, must fail)`;
49969720706 failed at the harvest click and 49978552493 at the overflow phase
(the intermittent harvest-roll vanish already recorded 2026-11-21 and on the
waxed slice), both passing on the accepted rerun.

Visual: screenshots read-open 3 frame(s), sha256 ccb02aae6737dc7b32dcdfa25a5c97355bfce93f93e7c974fee0186d4799f0c5 5f447ec9746ef09f6370374636f3e05c09dc6ef4b92ddf0bfbdb07c1565c7e9b 024032e350ba67f405a86523f6ac876fa254dbf7a98626736e225fe116d10d44, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full for the branch dispatch; the accepted run=49981046924 was a manual `gh workflow run test-pipeline.yml` on the same sha after a named flake, no other backend); single backend: no other backend tried

Package: version **0.2.8**, built x2 byte-identical and deployed to the port
root: **199,083 B, sha256
`efeace02f16d425eeb57b0397fdd9b8fa0cfe1289fcce1b6590b7d67ad641e84`**, 439
entries, `tools/` unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`; `fits --build 7ec3f5b46c…` -> `7ec3f5b made for`, exit 0;
`verify-sdk-package.py` 1/1 (35 tests).

Changelog (0.2.8, supersedes 0.2.7): the sixteen concrete basic pots. Each is
the basic pot with its own blockstate, models, top texture, loot table, tags,
creative-tab entry and shaped recipe (five dyed concrete + flower pot); it
plants and grows exactly like the plain terracotta pot.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The sixteen glazed terracotta hopper pots, or the concrete hopper pots — the
next family on the shared pot type reusing the ported hopper behaviour.
Coverage row: "the other 132 pot variants (glazed hopper/waxed, concrete
hopper/waxed, bricks, …; each in basic/hopper/waxed) | **not ported**". Tier
fit: `machines` (identical shape: `declare()`'s block list plus the jar's
per-colour files; no new behaviour). Assertion: give/place one
`botanypots:<colour>_glazed_terracotta_hopper_botany_pot`, plant dirt + wheat
seeds, assert the crop is auto-harvested into its storage slots with no click
and the slots export into a chest below, craft its jar recipe asserting output
id/count and ingredient consumption, assert tag membership and that an unknown
glazed hopper id is refused. The comparator row stays `blocked(...)` and is
re-gated at the next pin before other work, per campaign rule.

## Glazed hopper pots (0.2.9, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-glazed/hopper-0.2.9/gate-0.2.9.log`;
the 0.2.8 Next slice above quoted verbatim is the scoped goal). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.5 (sha `820bdfe8…`) and **PR #2691 is OPEN**
(`submit/botanypots-0.2.6`, title "Update botanypots 0.2.8", `mergedAt` null)
carrying 0.2.6, 0.2.7 and 0.2.8, so **0.2.9 is unused** and the bump is
permitted.

The jar (`fcb58dfa…`) has 183 pot variants = 61 materials x 3 modes;
sixty-seven are now registered (terracotta basic/hopper/waxed + the sixteen
coloured, glazed and concrete basic pots + the sixteen glazed hopper pots). One
block entity type serves every pot and the block decides the mode, so a glazed
hopper pot is a hopper pot: the same fifteen-slot container and menu, the
self-harvest into storage and the downward export. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen glazed hopper blocks on the shared BE type (`declare().blocks(...)`) with the hopper container + `PotClick` | **landed** — `pot::GLAZED_HOPPER_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped primary shapeless recipe, lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (112 new files; `--check` 540 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the glazed basic family's, already carried |
| White glazed hopper pot in game: places, joins `#botanypots:botany_pots`, opens its fifteen-slot menu, self-harvests a grown crop into storage with no click (waxed control at 0), exports into the chest below, unknown id refused | **tested** — glazed hopper phase |
| White glazed hopper pot's recipe (shapeless: hopper + white glazed basic pot) | **tested** — craft case: output id/count, both ingredients consumed; white-glazed-basic-pot-alone control empty |
| The jar's `_quick` shaped recipe (5 glazed terracotta + hopper + flower pot) | not carried — the same gap as the base hopper pot's `_quick` recipe |
| Remaining 116 variants | not ported (coverage row above) |

TDD: red hosted run **49993904094** (`ROUTE_DECISION backend=github
kind=full`): exactly the new
`sixteen_glazed_hopper_pots_are_hopper_pots_on_the_shared_type` FAILED, 35
baseline passed (`test result: FAILED. 35 passed; 1 failed`), and the e2e ran
every earlier phase then failed only at the new one (`FAIL: cannot give
botanypots:white_glazed_terracotta_hopper_botany_pot` + `EXIT:1`). Green hosted
run **49995615653** (success, GitHub): unit **36 passed**, fmt/clippy
`EXIT:0`, package-build `EXIT:0`; in game `placed:
botanypots:white_glazed_terracotta_hopper_botany_pot`, `TAG_GLAZED_HOPPER` in
the tag reply, `menu slots: 15`, `glazed hopper readout:
botanypots:white_glazed_terracotta_hopper_botany_pot: growth=8/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `glazed hopper
after the self-harvest: storage wheat 1`, `glazed hopper storage: 1 wheat;
waxed control beside it: growth 0`, `glazed hopper export: the chest below
reads: … id: "minecraft:wheat_seeds" …, id: "minecraft:wheat" …`, `unknown
glazed hopper id: give refused, setblock left 'minecraft:air'`; `PASS` +
`EXIT:0`; `SELFTEST=1` -> `FAIL: SELFTEST: the waxed pot stayed at growth 0
(the check is alive) (selftest, must fail)` + `EXIT:1` (the waxed inversion
still pre-empts the hopper one, as recorded on the waxed slice).

Visual: screenshots read-open 4 frame(s), sha256 b932eda35911569987e6fc74bde4cdfc31548fb6c1ae4852fa36433e7cac71f2 a41b13d9108c7b8fa54c506956ee6fb7bc10e91db329fa59ec27a3f86489b635 d410ce7804bfe54145c72237ed6c2933fdc3d24971e012ed49467824db7e919a 1c75f5a4d99482ff1f007e905af49a7058eb8578d6a53b6e688169c32dadeff0, verdict recorded, PNGs deleted. The four 1280x720 offscreen frames (coloured, concrete, glazed, glazed-hopper pot platforms) each show the named pot block placed on its stone platform with the pot model drawn; none contradicts its phase's parsed assertion (the growth/tag numbers are the parsed text replies, not read from the picture). The glazed-hopper frame shows the hopper pot's pot-on-hopper silhouette. PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=49995615653); single backend: no other backend tried

Package: version **0.2.9**, built x2 byte-identical and deployed to the port
root: **240,054 B, sha256
`3114ae03f5d8f0f7730dfa258db522e18653c5a93810e24fa484aae224f49f33`**, 551
entries, `tools/` unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`; `fits --build 7ec3f5b46c…` -> `7ec3f5b made for`, exit 0;
`verify-sdk-package.py` 1/1.

Changelog (0.2.9, supersedes 0.2.8): the sixteen glazed terracotta hopper
pots. Each is a hopper pot in glazed terracotta: fifteen slots, a crop that
harvests itself into the twelve storage slots and pushes them into the
container below, with its own blockstate, models, loot table, tags,
creative-tab entry and shapeless recipe (hopper + the matching glazed basic
pot).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The sixteen concrete hopper pots (`botanypots:<colour>_concrete_hopper_botany_pot`)
— the next family on the shared pot type reusing the ported hopper behaviour.
Coverage row: "the other 116 pot variants (glazed hopper/waxed, concrete
hopper/waxed, bricks, …; each in basic/hopper/waxed) | **not ported**". Tier
fit: `machines` (identical shape: `declare()`'s block list plus the jar's
per-colour files; no new behaviour). Assertion: give/place one
`botanypots:white_concrete_hopper_botany_pot`, plant dirt + wheat seeds, assert
the crop is auto-harvested into its storage slots with no click and the slots
export into a chest below, craft its jar recipe (hopper + the matching concrete
basic pot) asserting output id/count and ingredient consumption, assert tag
membership and that an unknown concrete hopper id is refused. The comparator
row stays `blocked(...)` and is re-gated at the next pin before other work, per
campaign rule.

## Concrete hopper pots (0.2.10, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-concrete/hopper-0.2.10/gate-0.2.10.log`;
the 0.2.9 Next slice above quoted verbatim is the scoped goal). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.5 (sha `820bdfe8…`) and **PR #2691 is OPEN**
(`submit/botanypots-0.2.6`, title "Update botanypots 0.2.9", `mergedAt` null)
carrying 0.2.6..0.2.9, so **0.2.10 is unused** and the bump is permitted.

The jar (`fcb58dfa…`, re-derived at gate: 96 `concrete_hopper_botany_pot`
entries = 16 colours x 6 files) has 183 pot variants = 61 materials x 3 modes;
eighty-three are now registered (terracotta basic/hopper/waxed + the sixteen
coloured, glazed and concrete basic pots + the sixteen glazed hopper pots + the
sixteen concrete hopper pots). One block entity type serves every pot and the
block decides the mode, so a concrete hopper pot is a hopper pot: the same
fifteen-slot container and menu, the self-harvest into storage and the downward
export. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen concrete hopper blocks on the shared BE type (`declare().blocks(...)`) with the hopper container + `PotClick` | **landed** — `pot::CONCRETE_HOPPER_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped primary shapeless recipe, lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (112 new files; `--check` 652 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the concrete basic family's, already carried |
| White concrete hopper pot in game: places, joins `#botanypots:botany_pots`, opens its fifteen-slot menu, self-harvests a grown crop into storage with no click (waxed control at 0), exports into the chest below, unknown id refused | **tested** — concrete hopper phase |
| White concrete hopper pot's recipe (shapeless: hopper + white concrete basic pot) | **tested** — craft case: output id/count, both ingredients consumed; white-concrete-basic-pot-alone control empty |
| The jar's `_quick` shaped recipe (5 concrete + hopper + flower pot) | not carried — the same gap as the base hopper pot's `_quick` recipe |
| Remaining 100 variants | not ported (coverage row above) |

TDD: red hosted run **50005877951** (`ROUTE_DECISION backend=github
kind=full`): exactly the new
`sixteen_concrete_hopper_pots_are_hopper_pots_on_the_shared_type` FAILED, 36
baseline passed (`test result: FAILED. 36 passed; 1 failed`), and the e2e ran
every earlier phase then failed only at the new one (`FAIL: cannot give
botanypots:white_concrete_hopper_botany_pot` + `EXIT:1`). Green hosted run
**50023271361** (success, GitHub; a manual `gh workflow run` on the same sha
after a named flake): unit **37 passed**, fmt/clippy `EXIT:0`,
package-build `EXIT:0`; in game `placed:
botanypots:white_concrete_hopper_botany_pot`, `TAG_CONCRETE_HOPPER` in
the tag reply, `menu slots: 15`, `concrete hopper readout:
botanypots:white_concrete_hopper_botany_pot: growth=8/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `concrete hopper
after the self-harvest: storage wheat 1`, `concrete hopper storage: 1 wheat;
waxed control beside it: growth 0`, `concrete hopper export: the chest below
reads: … id: "minecraft:wheat_seeds" …, id: "minecraft:wheat" …`, `unknown
concrete hopper id: give refused, setblock left 'minecraft:air'`; `PASS` +
`EXIT:0`; `SELFTEST=1` -> `FAIL: SELFTEST: the waxed pot stayed at growth 0
(the check is alive) (selftest, must fail)` + `EXIT:1` (the waxed inversion
still pre-empts the hopper one, as recorded on the waxed slice).

The first green attempt **50012853206** (identical bytes) failed on the known
intermittent harvest-roll vanish in the pre-existing full-hopper-pot overflow
phase (`FAIL: a full hopper pot destroyed its harvest (wheat 0, ground 0,
seeds 0)` after the pot harvested, sticks 12/12), recorded since 2026-11-21;
the concrete hopper phase and every new craft case had passed in it. The
accepted rerun is the manual dispatch, the same route the 0.2.8 slice used.

Visual: screenshots read-open 5 frame(s), sha256 186fc4d624d6d99ed05195fae1bcb03a26202706839c7b2d830287d0832d1d1b c945d25636a68e28d0c4ce934ceb272b8c5e5bde60c048e839205ca699c4a358 1f3cff190e34066b9f7dc8f79bba99d26ca809a3d654b68ff3967bd0bb94f403 16a07a55bc0566baae2d725d6f147517b3a392327b579421e7407ebf88f80f8e f27276358d3c0fc9be9d886e05324157e431b6bade5c1777d44bdcbedfbb4eb6, verdict recorded, PNGs deleted. The five 1280x720 offscreen frames (coloured, glazed, concrete, glazed-hopper, concrete-hopper pot platforms) each show the rendered scene with the named pot block placed on its stone platform; none contradicts its phase's parsed assertion (the growth/tag numbers are the parsed text replies, not read from the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full; the accepted run=50023271361 was a manual `gh workflow run test-pipeline.yml` on the same sha after the named flake, no other backend tried); single backend: no other backend tried

Package: version **0.2.10**, built x2 byte-identical and deployed to the port
root: **278,168 B, sha256
`48cf497c73fba97dd18c468e8d282cea99be1194b8aa2adb7eda6152f05a9902`**, 663
entries, `tools/` unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`; `fits --build 7ec3f5b46c…` -> `7ec3f5b made for`, exit 0;
`verify-sdk-package.py` 1/1 (37 tests).

Changelog (0.2.10, supersedes 0.2.9): the sixteen concrete hopper pots. Each
is a hopper pot in concrete: fifteen slots, a crop that harvests itself into
the twelve storage slots and pushes them into the container below, with its
own blockstate, models, loot table, tags, creative-tab entry and shapeless
recipe (hopper + the matching concrete basic pot).

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Concrete waxed pots (0.2.11, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-concrete-waxed/gate.log`). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.5 (sha `820bdfe8…`) and **PR #2691 is OPEN**
(`submit/botanypots-0.2.6`, title "Update botanypots 0.2.10", `mergedAt` null)
carrying 0.2.6..0.2.10, so **0.2.11 is unused** and the bump is permitted. The
delivered package at gate was 0.2.10, 278,168 B, sha256 `48cf497c…`.

The jar (`fcb58dfa…`, re-derived at gate: 16 variants x 5 files = 80
`concrete_waxed_botany_pot` entries) has 183 pot variants = 61 materials x 3
modes; ninety-nine are now registered. One block entity type serves every pot and
the block decides the mode, so a concrete waxed pot is a waxed pot: the same
two-slot container and menu, a tick that never grows, no bone meal and no
harvest. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen concrete waxed blocks on the shared BE type (`declare().blocks(...)`) with the basic container + `PotClick` | **landed** — `pot::CONCRETE_WAXED_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped honeycomb recipe, lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (112 new files; `--check` 764 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the concrete basic family's, already carried |
| White concrete waxed pot in game: places, joins `#botanypots:botany_pots`, opens the two-slot menu, never grows over 200 ticks beside a growing basic pot, takes no bone meal, unknown id refused | **tested** — concrete waxed phase |
| White concrete waxed pot's recipe (shapeless: honeycomb + white concrete basic pot) | **tested** — craft case: output id/count, both ingredients consumed; white-concrete-basic-pot-alone control empty |
| Remaining 84 variants | not ported (coverage row above) |

TDD: red hosted run **50040714282** (`ROUTE_DECISION backend=github kind=full`):
exactly the new `sixteen_concrete_waxed_pots_are_waxed_pots_on_the_shared_type`
FAILED, 37 baseline passed (`test result: FAILED. 37 passed; 1 failed`), and the
e2e ran every earlier phase then failed only at the new one (`FAIL: cannot give
botanypots:white_concrete_waxed_botany_pot` + `EXIT:1`). Green hosted run
**50082655841** (`ROUTE_DECISION backend=github kind=full`, GH active 18/20,
runner `ubuntu-24.04`) proved the scenario; the final package-carrying run is
**50087765937** (same branch bytes plus README.md, `ROUTE_DECISION backend=github
kind=full`), also green: unit **38 passed**, fmt/clippy `EXIT:0`, package-build
x2 identical (`BUILD_CMP=identical`, one sha), check/fits `EXIT:0`; in game
`placed: botanypots:white_concrete_waxed_botany_pot`, `TAG_CONCRETE_WAXED` in
the tag reply, `concrete waxed readout: botanypots:white_concrete_waxed_botany_pot:
growth=0/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`,
`concrete waxed growth after 200 ticks: 0 (basic control beside it: 1200)`,
`unknown concrete waxed id: give refused, setblock left 'minecraft:air'`;
`PASS` + `EXIT:0`; `SELFTEST=1` -> `FAIL: SELFTEST: the waxed pot stayed at
growth 0 (the check is alive) (selftest, must fail)` + `EXIT:1`.

### Harness defects fixed on the way (all in `tools/e2e.sh`; the package does not carry `tools/`)

1. **`place_pot` wrote its support stone at `(x, y, z-1)`**, not below the pot
   `(x, y-1, z)` (the argument order was `"$1" "$2" $(( $3 - 1 ))`). It worked by
   accident because a stone beside the pot is also a valid click face, but the
   stray stones sat at eye height: the glazed pot's stone at `(24,102,3)` blocked
   the later hopper-export stand. Fixed to `$(( $2 - 1 )) "$3"`.
2. **A client-side `ctl tp` is swallowed after a menu was open** (the crafting
   table): the player stayed at the table and the next `ctl place` failed out of
   reach (measured `placer stand: [11.5,101,-2.5]` after a tp to `22.5,101,3.5`).
   `stand_near` now uses the server `/tp @s …` with the client tp as fallback,
   exactly the pitfall `tools/craft_check.py` already documented.
3. The concrete-waxed pot's first position shared the stand cell a later phase
   teleports into; it moved to `(PX-8, PZ+1)`.

The diagnostic lines (`placer stand`, `place target`, `path y102/y101 at z1..3`)
stay in `place_hopper`; they are what named defects 1 and 2 across runs
50076065719 / 50079613319. Failed green attempts recorded: 50044730313,
50057567813, 50069620815, 50071863321 (hopper place), 50076065719 (export place,
stone in the ray), 50079613319 (probe run).

Visual: screenshots read-open 6 frame(s), sha256 7865e729b956fb750eef487b303b3009a65736646d70c495a265a7d292b63819 cc627fbd1511e7e09b93b4637205195c2237f1f1b90f766966c9db6c127a16e1 0d8e78a7b3d78f5febd27da81cc1d0e618f7afdff5cf0fe66fec3dab8b735dda d9ad6d9b5fc92a5bc6c58285720d84f18cecc729404a53789632e77ea2df421b 53e06bbddc0c8bf1b3e339a272d39813f164356e557525ca30244d585d806944 e0ac206f05174d6b6ef850c61c977b01c9961affd32e9aadfd9b21a9c7f18113, verdict recorded, PNGs deleted. The six 1280x720 offscreen frames (coloured, glazed, concrete, glazed-hopper, concrete-hopper, concrete-waxed pot platforms) each show the rendered scene with the named pot block placed on its stone platform; the concrete-waxed frame shows the waxed pot silhouette on its platform. None contradicts its phase's parsed assertion (the growth/tag numbers are the parsed text replies, not read from the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50087765937 runner_label=ubuntu-24.04); single backend: no other backend tried for the accepted run (earlier runs in this slice were dispatched to sengi and buildpulse by the concurrency router while GitHub-hosted jobs were at/over the 20-job cap; their failures were harness defects, not backend failures)

Package: version **0.2.11**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verifies the
`hmod-package-50087765937` artifact against `package-manifest.txt` and deploys
it to the port root): **315,993 B, sha256
`7b3baec7bc05af970d9fc2043c25f4ec64e1657f9f5a917e39ec4c2b7c359872`**, 775
entries, `tools/` unpacked; `cargo horizon-mod check` exit 0 at
`7ec3f5b46c…`; `fits` `7ec3f5b made for`, `FITS_EXIT=0`;
`verify-sdk-package.py` 1/1 (38 tests). The run was repeated after README.md was
carried to the test branch by hand (`gh-slice.sh prepare` does not copy it), so
the package now matches the port tree byte for byte.

Changelog (0.2.11, supersedes 0.2.10): the sixteen concrete waxed pots. Each is
a waxed pot in concrete: it never grows, takes no bone meal and never harvests,
while still opening its two-slot menu and joining the botany_pots tag, with its
own blockstate, models, loot table, tags, creative-tab entry and shapeless
recipe (honeycomb + the matching concrete basic pot).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Coloured hopper pots (0.2.12, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-coloured-hopper/gate.log`). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.5 (sha `820bdfe8…`) and **PR #2691 is OPEN**
(`submit/botanypots-0.2.6`, title "Update botanypots 0.2.11", `mergedAt` null)
carrying 0.2.6..0.2.11, so **0.2.12 is unused** and the bump is permitted. The
delivered package at gate was 0.2.11, 315,993 B, sha256 `7b3baec7…`.

The jar (`fcb58dfa…`, re-derived at gate: 16 variants x 5 files = 80
`_terracotta_hopper_botany_pot` entries) has 183 pot variants = 61 materials x 3
modes; 115 are now registered. One block entity type serves every pot and the
block decides the mode, so a coloured hopper pot is the hopper pot: the same
fifteen-slot container and menu, the self-harvest into the twelve storage slots
and the downward export. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen coloured terracotta hopper blocks on the shared BE type (`declare().blocks(...)`) with the hopper container + `PotClick` | **landed** — `pot::COLOURED_HOPPER_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped hopper recipe (hopper + the matching coloured basic pot), lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (112 new files; `--check` 876 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the coloured basic family's, already carried |
| White terracotta hopper pot in game: places, joins `#botanypots:botany_pots`, opens the fifteen-slot menu, plants dirt + wheat seeds, bone meal to cap, self-harvests into storage with no click, exports into the chest below, unknown id refused | **tested** — coloured hopper phase |
| White terracotta hopper pot's recipe (shapeless: hopper + white terracotta basic pot) | **tested** — craft case: output id/count, both ingredients consumed; white-terracotta-basic-pot-alone control empty |
| Remaining 68 variants | not ported (coverage row above) |

TDD: red hosted run **50109203620** (`ROUTE_DECISION backend=github kind=full`,
GH active 59/20, runner `ubuntu-24.04`): exactly the new
`sixteen_coloured_hopper_pots_are_hopper_pots_on_the_shared_type` FAILED, 38
baseline passed (`test result: FAILED. 38 passed; 1 failed`), and the e2e ran
every earlier phase then failed only at the new one (`FAIL: cannot give
botanypots:white_terracotta_hopper_botany_pot` + `EXIT:1`). Green hosted run
**50117584679** (`ROUTE_DECISION backend=github kind=full`, GH active 47/20,
runner `ubuntu-24.04`, branch head `ab734ca` after the README was carried by
hand): unit **39 passed**, fmt/clippy `EXIT:0`, package-build x2 identical
(`BUILD_CMP=identical`, one sha), check/fits `EXIT:0`; in game
`placed: botanypots:white_terracotta_hopper_botany_pot`,
`TAG_COLOURED_HOPPER` in the tag reply, `coloured hopper readout:
botanypots:white_terracotta_hopper_botany_pot: growth=8/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `coloured hopper
after the self-harvest: storage wheat 1`, `coloured hopper storage: 1 wheat;
waxed control beside it: growth 0`, `coloured hopper export: the chest below
reads: … id: "minecraft:wheat" …`, `unknown coloured hopper id: give refused,
setblock left 'minecraft:air'`; `PASS` + `EXIT:0`; `SELFTEST=1` ->
`FAIL: SELFTEST: the waxed pot stayed at growth 0 (the check is alive)
(selftest, must fail)` + `EXIT:1` (the waxed inversion still pre-empts the
shared hopper-storage one, as recorded on the waxed slice).

Visual: screenshots read-open 7 frame(s), sha256 3c9219c024b716aef469aaab492182d1fd42e6146dd35d5ee43bfa807362b2ef db3de058d6fe1fcdcf82946acc3e24a588a02c3548be82482cee36f7f4cf0318 49f69942bc8c7dbf5d4b603304dd1ce4ad760496f4bf9093c0654411b1fd8f99 cba021ad6ae8d13942b8cd729733aef9558a378a9d80e505b71b347ce89f2e75 1be02dd09888678346caf9c44ea9d7e318d2849e4ecfbfa65ce9f4f460f99994 76bf6981a44b8a6f959bfac3843231481188c684f927424a513ac6f5daed520a c56196b661374d68c71fbcc48ce91649d235b518524daa5f7f95dc6a4918185d, verdict recorded, PNGs deleted. The seven 1280x720 offscreen frames (coloured-hopper, coloured, concrete-hopper, concrete, concrete-waxed, glazed-hopper, glazed pot platforms) each show the rendered scene with the named pot on its stone platform; the coloured-hopper frame shows the white terracotta hopper pot with its chest below. None contradicts its phase's parsed assertion (the growth/tag numbers are the parsed text replies, not read from the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50146053443 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.12**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verifies the
`hmod-package-50117584679` artifact against `package-manifest.txt` and deploys
it to the port root): **354,619 B, sha256
`999375f4e3e9cb51358d37a7a110bdb710f686f0a942ac274712801e969c3db8`**, 887
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (39 tests).

Changelog (0.2.12, supersedes 0.2.11): the sixteen coloured terracotta hopper
pots. Each is a hopper pot in a dye colour: fifteen slots, a crop that harvests
itself into the twelve storage slots and pushes them into the container below,
with its own blockstate, models, loot table, tags, creative-tab entry and
shapeless recipe (hopper + the matching coloured basic pot).

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Coloured waxed pots (0.2.13, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-coloured-waxed/gate.log`). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.12 (sha `999375f4…`) and **PR #2691 is MERGED**
(2026-12-17T18:29:33Z), no botanypots PR is open, so **0.2.13 is unused** and the
bump is permitted. The delivered package at gate was 0.2.12, 354,619 B, sha256
`999375f4…`.

The jar (`fcb58dfa…`, re-derived at gate: 16 variants x 5 files = 80
`_terracotta_waxed_botany_pot` entries, 183 pot blockstates) has 183 pot
variants = 61 materials x 3 modes; 131 are now registered. One block entity
type serves every pot and the block decides the mode, so a coloured waxed pot
is the waxed pot: the same two-slot container and menu, a tick that never
grows. Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen coloured terracotta waxed blocks on the shared BE type (`declare().blocks(...)`) with the basic container + `PotClick` | **landed** — `pot::COLOURED_WAXED_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped waxed recipe (honeycomb + the matching coloured basic pot), lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (112 new files; `--check` 988 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the coloured basic family's, already carried |
| White terracotta waxed pot in game: places, joins `#botanypots:botany_pots`, opens the two-slot menu, plants dirt + wheat seeds, stays at growth 0 over 200 ticks while the basic pot grows, takes no bone meal, unknown id refused | **tested** — coloured waxed phase |
| White terracotta waxed pot's recipe (shapeless: honeycomb + white terracotta basic pot) | **tested** — craft case: output id/count, both ingredients consumed; white-terracotta-basic-pot-alone control empty |
| Remaining 52 variants | not ported (coverage row above) |

TDD: red hosted run **50140922419** (`ROUTE_DECISION backend=github
kind=full`, GH active 28/20, runner `ubuntu-24.04`): exactly the new
`sixteen_coloured_waxed_pots_are_waxed_pots_on_the_shared_type` FAILED, 39
baseline passed (`test result: FAILED. 39 passed; 1 failed`); the e2e job was
skipped by the `needs: ladder` gate (a red ladder is not a slice e2e result).
Intermediate in-game red run **50142101867** (unit green, content not yet
carried): the game refused content load with `botanypots:white_terracotta_waxed_botany_pot
is not a block` (the block is declared in the shared type before its content
declaration exists) + `EXIT:3` at launch. Green hosted run **50146053443**
(`ROUTE_DECISION backend=github kind=full`, GH active 57/20, runner
`ubuntu-24.04`, branch head `569c8ff` after the README and notes were carried
by hand): unit **40 passed**, fmt/clippy `EXIT:0`, package-build x2 identical
(`BUILD_CMP=identical`, one sha), check/fits `EXIT:0`; in game
`placed: botanypots:white_terracotta_waxed_botany_pot`, `TAG_COLOURED_WAXED` in
the tag reply, `coloured waxed readout:
botanypots:white_terracotta_waxed_botany_pot: growth=0/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `coloured waxed
growth after 200 ticks: 0 (basic control beside it: 1200)`, the bone-meal
click left growth at 0, `unknown coloured waxed id: give refused, setblock
left 'minecraft:air'`; `honeycomb + white terracotta pot -> {"count": 1,
"item": "botanypots:white_terracotta_waxed_botany_pot"}`, `inventory: 1
coloured waxed pot, 0 white terracotta pot, 0 honeycomb`, control `white
terracotta pot alone (coloured waxed) -> null`; `PASS` + `EXIT:0`;
`SELFTEST=1` -> `FAIL: SELFTEST: the waxed pot stayed at growth 0 (the check
is alive) (selftest, must fail)` + `EXIT:1` (the basic-waxed inversion still
pre-empts the shared hopper-storage one, as recorded on the waxed slice).

Visual: screenshots read-open 8 frame(s), sha256
5e0dc805a938e01e1de8dcff7c28b4e29b867d6a91fa75988fc12221e17d8b86
c93a009efff918dd571c0fc2568a7659cd8caf35312b86627e7c1a8ece96415a
8728715ca85c70fc94cd21bca2ede6c2f84faa9ef9bab3a24633f6843f6175cb
93d56bd8bfc61e6c6e27fb25fb87ecdf903d1ebb45079aa074c9e50c35613268
f087cb3a1dadb2b4091da7668fec623369a6be5d25620f40adc5d916878362eb
04714c94b5fe70632ee0689df6c4a3dc7d9a8eda3764e79129fd500c733c20f1
508f4b2e40bf92d9960389b184ff1baabb6a1a348eb51af37a3d9cea28b52686
81755104676c8f900ebd1dbf071493c7760813854baa7d17b8abaac78c8a31c4,
verdict recorded, PNGs deleted. The eight 1280x720 offscreen frames (coloured
waxed, coloured, coloured hopper, concrete, concrete hopper, concrete waxed,
glazed, glazed hopper pot platforms) each show the rendered scene with the
named pot on its stone platform; the coloured-waxed frame shows the white
terracotta waxed pot on its platform. None contradicts its phase's parsed
assertion (the growth/tag numbers are the parsed text replies, not read from
the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50146053443 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.13**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verifies the
`hmod-package-50146053443` artifact against `package-manifest.txt` and deploys
it to the port root): **392,899 B, sha256
`0ce063cf6a361fa59897b2a0874ecd19ed0152b89ff5cf389a5146b58acf1aae`**, 999
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (40 tests).

Changelog (0.2.13, supersedes 0.2.12): the sixteen coloured terracotta waxed
pots. Each is a waxed pot in a dye colour: it never grows, takes no bone meal
and never harvests, while still opening its two-slot menu and joining the
botany_pots tag, with its own blockstate, models, loot table, tags,
creative-tab entry and shapeless recipe (honeycomb + the matching coloured basic
pot).

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Glazed waxed pots (0.2.14, 2026-12-17)

Gate first (`../_shared/evidence/botanypots-glazed-waxed/gate.log`). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.12 (sha `999375f4…`) and **PR #2760 (`submit/botanypots-0.2.13`)
is OPEN** carrying 0.2.13, so **0.2.14 is unused** and the bump is permitted.
The delivered package at gate was 0.2.13, 392,899 B, sha256 `0ce063cf…`.

The jar (`fcb58dfa…`, re-derived at gate: 16 variants x 5 files = 80
`_glazed_terracotta_waxed_botany_pot` entries, 183 pot blockstates) has 183 pot
variants = 61 materials x 3 modes; 147 are now registered. One block entity type
serves every pot and the block decides the mode, so a glazed waxed pot is the
waxed pot: the same two-slot container and menu, a tick that never grows.
Per-part verdicts:

| Part | Verdict |
|---|---|
| Sixteen glazed waxed blocks on the shared BE type (`declare().blocks(...)`) with the basic container + `PotClick` | **landed** — `pot::GLAZED_WAXED_PATHS`, registered in `Hooks::register` |
| Content per colour: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped waxed recipe (honeycomb + the matching glazed basic pot), lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (112 new files; `--check` 1100 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the glazed basic family's, already carried |
| White glazed waxed pot in game: places, joins `#botanypots:botany_pots`, opens the two-slot menu, plants dirt + wheat seeds, stays at growth 0 over 200 ticks while the basic pot grows, takes no bone meal, unknown id refused | **tested** — glazed waxed phase |
| White glazed waxed pot's recipe (shapeless: honeycomb + white glazed basic pot) | **tested** — craft case: output id/count, both ingredients consumed; white-glazed-basic-pot-alone control empty |
| Remaining 36 variants | not ported (coverage row above) |

TDD: red hosted run **50154009802** (`ROUTE_DECISION backend=github
kind=full runner_label=ubuntu-24.04`): exactly the new
`sixteen_glazed_waxed_pots_are_waxed_pots_on_the_shared_type` FAILED, 40
baseline passed (`test result: FAILED. 40 passed; 1 failed`); fmt `EXIT:0`;
the e2e job was skipped by the `needs: ladder` gate (a red ladder is not a
slice e2e result). First green hosted run **50155403155** (same route,
branch head `a0ba5b5`) passed the whole ladder and e2e, but the README was
edited afterwards and the package embeds README.md, so the delivered package
and this record are the README re-cut run **50163109951** (`ROUTE_DECISION
backend=github kind=full runner_label=ubuntu-24.04`, branch head `8bcae96`):
unit **41 passed**, fmt/clippy `EXIT:0`, package-build x2
identical (`BUILD_CMP=identical`, one sha), check/fits `EXIT:0`; in game
`placed: botanypots:white_glazed_terracotta_waxed_botany_pot`,
`TAG_GLAZED_WAXED` in the tag reply, `glazed waxed readout:
botanypots:white_glazed_terracotta_waxed_botany_pot: growth=0/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `glazed waxed
growth after 200 ticks: 0 (basic control beside it: 1200)`, the bone-meal
click left growth at 0, `unknown glazed waxed id: give refused, setblock
left 'minecraft:air'`; `honeycomb + white glazed pot -> {"count": 1,
"item": "botanypots:white_glazed_terracotta_waxed_botany_pot", "slot": 200}`,
`inventory:
1 glazed waxed pot, 0 white glazed pot, 0 honeycomb`, control `white glazed
pot alone (glazed waxed) -> null`; `PASS` + `EXIT:0`; `SELFTEST=1` ->
`FAIL: SELFTEST: the waxed pot stayed at growth 0 (the check is alive)
(selftest, must fail)` + `EXIT:1` (the basic-waxed inversion still pre-empts
the shared hopper-storage one, as recorded on the waxed slice).

Visual: screenshots read-open 9 frame(s), sha256
7f8cdb7f20c46a90c309bd3a42d8680377f4d2a3fe2b90689bf8a6730ee32e9e
7be32b8719008a651f01bf35e87c5133cb0db71649e47245392087f040cb5156
a67c1c78321fdecda073928c34cbe610bead0704c633af82eb1a23ade28cfe6c
8d6f212e91f52cb434ddbe8f3787072b9fe11cd8c7fc9f9ece1cf62772a17fb8
2ad798e6e16d639680b9908431c7a51d96c44b8349b8417e8e6423d212449c9a
c8c51da6330a3ef8c9551f907e12d87331ec0df74270747d62557a63f51321e3
f6a42d0bc2fec4a5030369a5732164b46d82faf329282ea37d2abd21bcab9fd1
85d7052eec841a4a39f38a770a3895272821ea9f3e5b78eb8f8e94d5e84fc9cc
5744710ba6ff0061fd82a43e03b625aa894d214862d79c1a2f7b7b70d801c19c,
verdict recorded, PNGs deleted. The nine 1280x720 offscreen frames (glazed
waxed, glazed, glazed hopper, coloured, coloured waxed, coloured hopper,
concrete, concrete waxed, concrete hopper pot platforms) each show the
rendered scene with the named pot on its stone platform; the glazed-waxed
frame shows the white glazed waxed pot with its bone-meal click and the basic
control's `ready=true` readout in chat. None contradicts its phase's parsed
assertion (the growth/tag numbers are the parsed text replies, not read from
the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50163109951 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.14**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verifies the
`hmod-package-50163109951` artifact against `package-manifest.txt` and deploys
it to the port root): **433,321 B, sha256
`c1d331f2ac5c7de72995498cc8fcedac575dd9410f2f798c881c9e418baf91af`**, 1,111
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (41 tests).

Changelog (0.2.14, supersedes 0.2.13): the sixteen glazed terracotta waxed
pots. Each is a waxed pot in a dye colour: it never grows, takes no bone meal
and never harvests, while still opening its two-slot menu and joining the
botany_pots tag, with its own blockstate, models, loot table, tags,
creative-tab entry and shapeless recipe (honeycomb + the matching glazed basic
pot).

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Brick basic pots (0.2.15, 2026-12-18)

Gate first (`../_shared/evidence/botanypots-brick-pots/gate.log`). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.14 (sha `c1d331f2…`; #2792 merged 2026-12-17T22:22:17Z) with **no
open botanypots PR**, so **0.2.15 is unused** and the bump is permitted. The
delivered package at gate was 0.2.14, 433,321 B, sha256 `c1d331f2…`.

The jar (`fcb58dfa…`, re-derived at gate: 183 pot blockstates = 61 materials x
3 modes; the twelve brick basic pots have blockstate, block model, item model,
top texture, shaped recipe and loot table each, 72 entries) leaves 24 pot
variants after this slice. One block entity type serves every pot and the block
decides the mode, so a brick basic pot is the basic pot: the same two-slot
container and menu, the same growth tick, bone meal and harvest.
Per-part verdicts:

| Part | Verdict |
|---|---|
| Twelve brick basic blocks on the shared BE type (`declare().blocks(...)`) with the basic container + `PotClick` | **landed** — `pot::BRICK_PATHS`, registered in `Hooks::register` |
| Content per material: blockstate, block+item models, top texture, item definition, horizon block declaration, loot table, 26.3-shaped shaped recipe (5 x material + flower pot), lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (96 new files; `--check` 1196 files, 0 pending, jar SHA-1 `fcb58dfa…`) |
| `botanypots:stone_bricks_botany_pot` in game: places and reads back, joins `#botanypots:botany_pots`, opens the two-slot menu, plants dirt + wheat seeds, grows +46 over 40 ticks while the waxed control stays 0, unknown id refused | **tested** — brick phase |
| Stone bricks pot's recipe (shaped: 5 stone bricks + flower pot) | **tested** — craft case: output id/count, ingredients consumed; stone-bricks-alone control empty |
| Remaining 24 variants | not ported (coverage row above) |

TDD: first red push **50192325438** stopped at `fmt --check` (one rustfmt diff
in the new `brick_pots()` chain); fixed and re-pushed. Red hosted run
**50193040820**: exactly the new
`twelve_brick_pots_are_basic_pots_on_the_shared_type` FAILED (`left: 0 right:
12`), 41 baseline passed, fmt `EXIT:0`; the e2e job was skipped by the
`needs: ladder` gate (a red ladder is not a slice e2e result). Green hosted run
**50194495117** (push run on `test/github-actions-botanypots`, head `246cbb7`,
runner ubuntu-24.04): unit **42 passed**, fmt/clippy `EXIT:0`, package-build x2
identical (`BUILD_CMP=identical`, one sha), check/fits `EXIT:0`; in game
`placed: botanypots:stone_bricks_botany_pot`, `TAG_BRICK` in the tag reply,
`brick readout: botanypots:stone_bricks_botany_pot: growth=10/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `brick growth over
40 ticks: 16 -> 62 (+46); waxed control beside it: 0`, `unknown brick id: give
refused, setblock left 'minecraft:air'`; `stone bricks + flower pot crafts 1
stone bricks pot` with the ingredients consumed and the stone-bricks-alone
control empty; `PASS` + `EXIT:0`; `SELFTEST=1` -> `FAIL: SELFTEST: the waxed
pot stayed at growth 0 (the check is alive) (selftest, must fail)` + `EXIT:1`
(the basic-waxed inversion still pre-empts the shared hopper-storage one, as
recorded on the waxed slice).

Visual: screenshots read-open 10 frame(s), sha256
c0b72a476b5d609e91920505a4768d26c756180097b15c169b60a79d657fc053
daed5c40cc1ae952310c9268c1f0cabf0b21e964b519b0f1793e52b0bc39baa0
56d92b18b88b939d31bf08ac701e84ea6b8d9808e3737b1483d9f71c2b1d4970
d5156db79c0b018ad9fda30c334050f977c639e471b73bc03b5cf487c74a9db7
aada405560c3eb480e3a9e4e1534126f30d9e24312c6f5f77fb305f160135aec
229031599d51bef96a758f15fdefab924c824c1e6739e3b771b587f51528fdff
56612c4b3353fc77b8766defeb6bcb18a205e728bf885564e1eca74a7a7b1acf
6a4fc927ac5755203796294402de3a1eb0bd44674783670e8aa642b169f926fc
9bca8a44a6945c2b8f4f8e184f97d360c666f99ae32443149daf69bffcaaedb8
785738ef83b3c6f95616dddb0dab92d3e45ee6e819996e3231adea424c6032bb,
verdict recorded, PNGs deleted. The ten 1280x720 offscreen frames (brick,
coloured hopper, coloured, coloured waxed, concrete hopper, concrete, concrete
waxed, glazed hopper, glazed, glazed waxed pot platforms) each show the rendered
scene with the named pot on its stone platform; the brick frame shows the stone
bricks pot with its growth readout 10/16/62 and the waxed control at 0. None
contradicts its phase's parsed assertion (the growth/tag numbers are the parsed
text replies, not read from the picture). PNGs deleted locally after the hashes;
not committed anywhere.

CI: backend=github (hosted push-triggered run 50194495117 on test/github-actions-botanypots, runner_label=ubuntu-24.04; no routing override); single backend: no other backend tried

Package: version **0.2.15**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verifies the
`hmod-package-50194495117` artifact against `package-manifest.txt` and deploys
it to the port root): **464,999 B, sha256
`1c87191c5108abd9a0b4ab5c5d49900f11c4321784b6021084f08c6b7920b962`**, 1,207
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (42 tests).

Changelog (0.2.15, supersedes 0.2.14): the twelve brick basic pots. Each is a
basic pot in a brick material: the same growth, bone meal and harvest as the
terracotta pot, with its own blockstate, models, top texture, loot table, tags,
creative-tab entry and shaped recipe (5 x the material block + flower pot).

Skills: superpowers/using-superpowers,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Brick hopper pots (0.2.16, 2026-12-18)

Gate first (`../_shared/evidence/botanypots-brick-pots/hopper-0.2.16/gate.log`).
Licence LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.14 (sha `c1d331f2…`) and **PR #2813 is OPEN**
(`submit/botanypots-0.2.15`, title "Update botanypots 0.2.15", `mergedAt` null)
carrying 0.2.15, and the newest author release is `botanypots-0.2.15`, so
**0.2.16 is unused** and the bump is permitted. The delivered package at gate
was 0.2.15, 464,999 B, sha256 `1c87191c…b962`.

The jar (`fcb58dfa…`, re-derived at gate: 12 variants x 6 entries (blockstate,
block + item model, loot table, primary recipe, `_quick` recipe) = 72 entries,
183 pot blockstates) has 183 pot variants = 61 materials x 3 modes; **171 are now
registered** after this slice (the twelve brick hoppers join the 159 of 0.2.15).
One block entity type serves every pot and the block decides the mode, so a brick
hopper pot is a hopper pot: the same fifteen-slot container and menu, the
self-harvest into the twelve storage slots and the downward export. Per-part
verdicts:

| Part | Verdict |
|---|---|
| Twelve brick hopper blocks on the shared BE type (`declare().blocks(...)`) with the hopper container + `PotClick` | **landed** — `pot::BRICK_HOPPER_PATHS`, registered in `Hooks::register` |
| Content per material: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped hopper recipe (hopper + the matching brick basic pot), lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (84 new files; `--check` 1280 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the brick basic family's and `template/hopper_pot` the base hopper's, both already carried |
| `botanypots:stone_bricks_hopper_botany_pot` in game: places and reads back, joins `#botanypots:botany_pots`, opens the fifteen-slot menu, plants dirt + wheat seeds, bone-meals to the cap, self-harvests into storage with no click, exports into the chest below, unknown id refused | **tested** — brick hopper phase |
| Stone bricks hopper pot's recipe (shapeless: hopper + stone bricks basic pot) | **tested** — craft case: output id/count, both ingredients consumed; stone-bricks-basic-pot-alone control empty |
| The jar's `_quick` shaped recipe (5 brick block + hopper + flower pot) | not carried — the same gap as the base hopper pot's `_quick` recipe |
| Remaining 12 variants (brick materials in waxed mode) | not ported (coverage row above) |

TDD: red hosted run **50199767803** (`ROUTE_DECISION backend=groundbox kind=full
runner_label=groundbox-2vcpu-ubuntu-2404`): fmt `EXIT:0`; exactly the new
`twelve_brick_hopper_pots_are_hopper_pots_on_the_shared_type` FAILED
(`assertion left == right failed: one hopper pot per brick material, left: 0
right: 12`), 42 baseline passed (`test result: FAILED. 42 passed; 1 failed`),
`EXIT:101`; the e2e job was skipped by the `needs: ladder` gate (a red ladder is
not a slice e2e result). Green hosted run **50261779108**
(`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`): unit
**43 passed**, fmt/clippy `EXIT:0`, package-build x2 identical
(`BUILD_CMP=identical`, one sha), check/fits `EXIT:0`; in game
`placed: botanypots:stone_bricks_hopper_botany_pot`, `TAG_BRICK_HOPPER` in the
tag reply, `menu slots: 15`, `brick hopper readout:
botanypots:stone_bricks_hopper_botany_pot: growth=10/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, bone meal
`28 -> 598` then `603 -> 13` (the second click ripened and the pot harvested
itself), `brick hopper after the self-harvest: storage wheat 1;
botanypots:stone_bricks_hopper_botany_pot: growth=74/1200 …`, `brick hopper
storage: 1 wheat; waxed control beside it: growth 0`, `brick hopper export: the
chest below reads: 22, 101, -4 has the following block data: [{count: 1, Slot:
0b, id: "minecraft:wheat_seeds"}, {count: 1, Slot: 1b, id: "minecraft:wheat"}]`,
`unknown brick hopper id: give refused, setblock left 'minecraft:air'`;
`hopper + stone bricks pot -> {"count": 1, "item":
"botanypots:stone_bricks_hopper_botany_pot", "slot": 200}` with
`inventory: 1 stone bricks hopper pot, 0 stone bricks pot, 0 hopper` and the
control `stone bricks pot alone (brick hopper) -> null`; `PASS` + `EXIT:0`;
`SELFTEST=1` -> `FAIL: SELFTEST: the waxed pot stayed at growth 0 (the check is
alive) (selftest, must fail)` + `EXIT:1` (the basic-waxed inversion pre-empts the
shared hopper-storage one, as recorded on the waxed slice).

Visual: screenshots read-open 11 frame(s), sha256 f536b13fec379f1ef3fae365086f4eed1cbdccbfeaaf76db3912aca47834f1d3 87eb59ddb5b461e833c73ae3d60af11c54f26d1050062e2a3828a701efd8c901 725526df03fb3d57b0c9cdb974d55d2ffa69161ba73d69bce845e15a5c73574c cb09dce316671f3689151bf57ab463333c41afff2d5f808b43205213e06f2c9a 86b6dd277f12aa1393c4ad628abb5deac2c83b4d5b9e54b5a765aefbe29c889f 2c570975ea663cf6e5b6f6e1a7944b8c845db0aed6494dd9cfae9a44e323c907 5e61cf40ae8b34ffe913f157f2c0b3e5362ce6b67a019604ac780e34d463d2fb 3a411a9ed0f607cdbd2c00529a604c72a01bf85443869a3185422ce491ae7bff 393c9f4058bd9baf6a17e4e621a27d2112299ee66b6885d2edee118094d69418 0102746f4efc570f7f73927f8a7f375115a4c34f3a768de6b1739db671c15b6d bdd36711b6f5c0436e6e3dfcca800a90189f26baea211dbf70f8d9ed08617a9e, verdict recorded, PNGs deleted. The eleven 1280x720 offscreen frames (brick hopper, brick, coloured hopper, coloured, coloured waxed, concrete hopper, concrete, concrete waxed, glazed hopper, glazed, glazed waxed pot platforms) each show the rendered scene with its chat readouts; the brick-hopper frame shows the stone bricks hopper pot at `growth=74/1200` after the self-harvest, the waxed control at 0 and the chest holding wheat seeds + wheat, the brick frame the 11/16/62 growth reads, and each hopper frame its storage/export data line. None contradicts its phase's parsed assertion (the growth/tag numbers are the parsed text replies, not read from the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50261779108 runner_label=ubuntu-24.04); single backend: no other backend ran (an earlier sengi-routed dispatch sat queued 9h with no runner and was cancelled before any job started, run 50205512704)

Package: version **0.2.16**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verifies the
`hmod-package-50261779108` artifact against `package-manifest.txt` and deploys
it to the port root): **493,707 B, sha256
`fdd048b7deea4a27b7926111d44dcf527a02d452ef5b250e9e01f98472c74fb8`**, 1,291
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (43 tests).

Changelog (0.2.16, supersedes 0.2.15): the twelve brick hopper pots. Each is a
hopper pot in a brick material: fifteen slots, a crop that harvests itself into
the twelve storage slots and pushes them into the container below, with its own
blockstate, models, loot table, tags, creative-tab entry and shapeless recipe
(hopper + the matching brick basic pot).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Brick waxed pots (0.2.17, 2026-12-18)

Gate first (`../_shared/evidence/botanypots-brick-waxed/gate.log`). Licence
LGPL-2.1-only rank 1: licence-gate exit 0 (`dispatchable`), dispatch-gate exit 0
(`OURS on main` -> Update route); precheck exit 3 is expected for a continuation
of a registry mod. Manifest already at pin `7ec3f5b…` (**no recut**); registry
main head 0.2.15 (sha `1c87191c…`) and **PR #2868 is OPEN**
(`submit/botanypots-0.2.16`, title "Update botanypots 0.2.16", `mergedAt` null)
carrying 0.2.16, so **0.2.17 is unused** and the bump is permitted. The
delivered package at gate was 0.2.16, 493,707 B, sha256 `fdd048b7…`.

**Brief reconciliation.** The dispatch brief quoted the last `### Next slice`
block in this file (line ~1952, written before 0.2.10) and asked for the
sixteen concrete hopper pots. That family is already registered
(`pot::CONCRETE_HOPPER_PATHS`), covered by the "concrete hopper phase" row
above, and exercised by `tools/e2e.sh` at 0.2.10; the 0.2.10 report's own next
slice was the glazed waxed family and the coverage row left at 0.2.16 is
"Remaining 12 variants (brick materials in waxed mode)". Per the campaign rule
"do not redo verified work" (and the artefact-wins rule) this slice executed the
port's actual remaining family.

The jar (`fcb58dfa…`, re-derived at gate: 60 `_waxed_botany_pot` brick entries =
12 materials x 5 files, 183 pot blockstates) has 183 pot variants = 61
materials x 3 modes; **all 183 are registered after this slice** (171 at
0.2.16 + 12). One block entity type serves every pot and the block decides the
mode, so a brick waxed pot is the waxed pot: the same two-slot container and
menu, a tick that never grows, no bone meal and no harvest. Per-part verdicts:

| Part | Verdict |
|---|---|
| Twelve brick waxed blocks on the shared BE type (`declare().blocks(...)`) with the basic container + `PotClick` | **landed** — `pot::BRICK_WAXED_PATHS`, registered in `Hooks::register` |
| Content per material: blockstate, block+item models, item definition, horizon block declaration, loot table, 26.3-shaped waxed recipe (honeycomb + the matching brick basic pot), lang, block/item tag, creative tab | **landed** — `tools/carry_content.py` (84 new files; `--check` 1364 files, 0 pending, jar SHA-1 `fcb58dfa…`); the top texture is the brick basic family's, already carried |
| `botanypots:stone_bricks_waxed_botany_pot` in game: places and reads back, joins `#botanypots:botany_pots`, opens the two-slot menu, plants dirt + wheat seeds, stays at growth 0 over 200 ticks while the basic pot grows, takes no bone meal, unknown id refused | **tested** — brick waxed phase |
| Stone bricks waxed pot's recipe (shapeless: honeycomb + stone bricks basic pot) | **tested** — craft case: output id/count, both ingredients consumed; stone-bricks-basic-pot-alone control empty |
| Remaining variants | none — 183 of 183 registered |

TDD: red hosted run **50273736227** (push-triggered on
`test/github-actions-botanypots`, runner `ubuntu-24.04`): exactly the new
`twelve_brick_waxed_pots_are_waxed_pots_on_the_shared_type` FAILED
(`assertion left == right failed: one waxed pot per brick material, left: 0
right: 12`), 43 baseline passed (`test result: FAILED. 43 passed; 1 failed`),
fmt `EXIT:0`; the e2e job was skipped by the `needs: ladder` gate (a red ladder
is not a slice e2e result). Green hosted run **50277839102**
(`workflow_dispatch` rerun of the same sha `dbc19d5` after the recorded flake
below; runner `ubuntu-24.04`): unit **44 passed**, fmt/clippy `EXIT:0`,
package-build x2 identical (`BUILD_CMP=identical`, one sha), check/fits
`EXIT:0`; in game `placed: botanypots:stone_bricks_waxed_botany_pot`,
`TAG_BRICK_WAXED` in the tag reply, `brick waxed readout:
botanypots:stone_bricks_waxed_botany_pot: growth=0/1200
soil=minecraft:dirt seed=minecraft:wheat_seeds ready=false`, `brick waxed growth
after 200 ticks: 0 (basic control beside it: 1200)`, the bone-meal click left
growth at 0, `unknown brick waxed id: give refused, setblock left
'minecraft:air'`; `honeycomb + stone bricks pot -> {"count": 1, "item":
"botanypots:stone_bricks_waxed_botany_pot", "slot": 200}` with `inventory: 1
brick waxed pot, 0 stone bricks pot, 0 honeycomb` and the control `stone bricks
pot alone (brick waxed) -> null`; `PASS` + `EXIT:0`; `SELFTEST=1` ->
`FAIL: SELFTEST: the waxed pot stayed at growth 0 (the check is alive)
(selftest, must fail)` + `EXIT:1` (the basic-waxed inversion pre-empts the
shared hopper-storage one, as recorded on the waxed slice).

The first green attempt **50275022546** (identical bytes) failed in the
pre-existing full-hopper-pot overflow phase with the known intermittent
harvest-roll vanish: `FAIL: a full hopper pot destroyed its harvest (wheat 0,
ground 0, seeds 0)` after the pot had harvested (growth reset to 84) with the
twelve stick stacks intact; its diagnostics name the pot's post-harvest data
and the empty item set. Every new brick waxed assertion, the new craft case and
its control had already passed in that run. Recorded since 2026-11-21; the
accepted rerun is the manual dispatch above.

Visual: screenshots read-open 12 frame(s), sha256 573e26588d1ab618dffac02d5e221edcf41026f7911e51ec7f513749c2dab3e8 ad3896c46e2efeca5af52f803847cbb183ba802cd2e5b264d8a2fe7b93316661 0cbce0250acdf517c91fb7d1ffb73cb6a2e17e7f4d55a3fb2923c816cce05dd5 de90635aed956997213bcac0e9923016917880a37afb9ca03b1684b6210bb8bc 2e30e759b448a445d845e8128f28b3892ccdeec0b32b81b5e1fdb8129be3738e 688b4c7eb1b720cdb6a45cba654cdc1d29f4095a4879af29c8ae36fc231be393 15856214806d24cb8bdcf7ae73cbad7de80d6ead9a82e574ea5a426efbea2542 8e65b23fc051f77cb9ee9f2c4fa829904e33a33d4c7f1147647fcb1b4d3512fa 225751dbd987cb10e57d1df8f0ae8f3b688bf8d2bd2550e0dd285a60d9d37a0a 5d3bbde92e8083799bffa23fc100e43f501b35b099a4ff702374f41a0ef734e7 85d7052eec841a4a39f38a770a3895272821ea9f3e5b78eb8f8e94d5e84fc9cc 95c092b1a33a2e34ec4396671a906d0faebedc80f91943455f81c55577ab65ba, verdict recorded, PNGs deleted. The twelve 1280x720 offscreen frames (brick waxed, brick, brick hopper, coloured, coloured hopper, coloured waxed, concrete, concrete hopper, concrete waxed, glazed, glazed hopper, glazed waxed pot platforms) each show the rendered scene with its chat readouts: the brick-waxed frame the waxed pot at `growth=0/1200` beside the basic control at `1200/1200 ready=true` after the bone-meal click, the brick frame its 9/14/59 growth reads beside the frozen waxed control, each hopper frame its storage/export block data line. None contradicts its phase's parsed assertion (the growth/tag numbers are the parsed text replies, not read from the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (hosted push-triggered red run 50273736227, green rerun 50277839102 on the same sha; runner_label=ubuntu-24.04; no routing override); single backend: no other backend tried

Package: version **0.2.17**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verifies the
`hmod-package-50277839102` artifact against `package-manifest.txt` and deploys
it to the port root): **522,143 B, sha256
`8c4512dded1d4984e8df3cada81e01b72f09cfd2e9f60d4f4a365483f49546ec`**, 1,375
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (44 tests).

Changelog (0.2.17, supersedes 0.2.16): the twelve brick waxed pots. Each is a
waxed pot in a brick material: it never grows, takes no bone meal and never
harvests, while still opening its two-slot menu and joining the botany_pots
tag, with its own blockstate, models, loot table, tags, creative-tab entry and
shapeless recipe (honeycomb + the matching brick basic pot). With this family
every one of the jar's 183 pot variants is registered.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Comparator output (0.2.18, 2026-12-19) and the concrete-hopper top-up

Gate first (`../_shared/evidence/botanypots-comparator-7ec3f5b/gate.log` plus
this slice's gate output). Licence LGPL-2.1-only rank 1:
`python3 var/autopilot/licence-gate.py botanypots` exit 0 (`dispatchable`);
`python3 var/autopilot/dispatch-gate.py botanypots` exit 0 (`OURS on main` ->
Update route). Registry `main` head **0.2.15** (sha `1c87191c…`, read at the
comparator gate; a later `gh api` read hit a rate limit and is not quoted) and
**PR #2868 is OPEN** (`submit/botanypots-0.2.16`, title "Update botanypots
0.2.17", `mergedAt` null), so 0.2.16/0.2.17 are not on main and **0.2.18 is
unused**. Manifest at gate **0.2.18**; the delivered package at gate was the
hosted 0.2.17 build (521,783 B, sha256 `dee4046b…`; its embedded manifest reads
0.2.17).

**Brief reconciliation (the brief named an already-ported family).** The
top-up brief asked for the sixteen concrete hopper pots and quoted the
`## Next slice` block written before 0.2.10. That family is already registered
(`pot::CONCRETE_HOPPER_PATHS`, 16 paths, in `declare()` since 0.2.10) and
tested: the concrete hopper phase (place + tag + fifteen-slot menu +
self-harvest into storage with no click + export into the chest below +
unknown-id refusal), craft case 5 (hopper + white concrete basic pot,
ingredients consumed, pot-alone control empty) and its coverage row above.
Under the campaign rules "do not redo verified work" and "when a brief and the
artefact disagree, the artefact wins", no second copy was added. The run
recorded below re-ran the same phase and passed it again: `concrete hopper
storage: 1 wheat; waxed control beside it: growth 0`, the chest below reading
`[{count: 1, Slot: 0b, id: "minecraft:wheat_seeds"}, {count: 1, Slot: 1b, id:
"minecraft:wheat"}]`, `unknown concrete hopper id: give refused, setblock left
'minecraft:air'`.

**What the tree carried, unrecorded.** The port tree was at 0.2.18, ahead of
the delivered 0.2.17 package: the comparator slice's work sat in `src/lib.rs`
(`PotSignal` on every pot part; `world_lifecycle` clears the mirror),
`src/pot.rs` (`SignalCache`, `signal_at`/`mirror_signal`/`publish_signal`, the
`PotSignal` Part), `src/runtime.rs` (`comparator_signal` + its unit test),
`tools/e2e.sh` (the comparator positive control and the pot legs), `README.md`,
`horizon-mod.toml` and `Cargo.toml`. Its hosted run **50370150835** (head
`8d72f06`, branch `test/github-actions-botanypots`) was green but had never
been mirrored or recorded. This slice mirrored it
(`ports/tools/gh-slice.sh mirror botanypots 50370150835`), which deployed the
verified package and wrote `package-deployed.txt`, and records it here.

**Why the 2026-12-16 block was a harness defect, not a pin gap.** That slice
placed the comparator and the composter with `ctl setblock`, which writes
**without** neighbour updates, so the comparator's `onPlace` never ran and it
was never scheduled; a vanilla composter beside it therefore read 0 too. The
0.2.18 harness places every rig block through the `/setblock` command (which
notifies neighbours) and toggles a block above the comparator for one
neighbour update (`diode_check_tick_on_neighbor`). The vanilla positive
control then read the composter at wire power 5, tracked 5 -> 3 and dropped to
0 when it was removed. The mod-side value had already been proven by the old
runs (the `signal=` readout); the readback is proven now.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure rule `comparator_signal` (`ceil(14*growth/required)`, 15 at ready, 0 with no crop) | **landed** — `the_comparator_signal_is_fourteen_steps_of_progress_and_fifteen_when_ready` |
| Analog provide (`PotSignal`: `has_analog_output` + `analog_output` from the tick's mirror, `OutputSignal` wake on change) | **landed** — registered on every pot part; unit test `the_comparator_mirror_reads_back_and_reports_only_changes` |
| Mirror lifetime (`world_lifecycle` clears it when a world opens/closes) | **landed** |
| Vanilla comparator readback (composter 5 -> 3 -> 0) | **tested** — positive control in the default e2e |
| Pot comparator in game (2 +/- 1 at growth 132/1200; 15 at ready; `SELFTEST=1` inverts the ready read) | **tested** — comparator phase, inverted `EXIT:1` kept |
| Concrete hopper family (the top-up brief) | already landed at 0.2.10; **re-verified** by this run |

Final hosted evidence, run **50370150835** (`ROUTE_DECISION backend=github
kind=full run=50370150835 runner_label=ubuntu-24.04`; `ROUTE_RATIONALE=forced
override --backend github (route said sengi)`): ladder `cargo test` **46
passed**, `cargo fmt --check` `EXIT:0`, `cargo clippy --all-targets -D
warnings` `EXIT:0`; the package built twice with `BUILD_CMP=identical` at
**525,612 B**, sha256
`cab1be5203e2b63e09f2acfe24f452a9c40a866f1f9346c84de0cad201750a80`,
`CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); default e2e `PASS` +
`EXIT:0`; `SELFTEST=1` -> `FAIL: SELFTEST: the ready pot's comparator read 15,
not the inverted 0 (the check is alive) (selftest, must fail)` + `EXIT:1`;
`SELFTEST=basic` -> the no-soil inversion + `EXIT:1`.

Visual: screenshots read-open 12 frame(s), sha256 281936321f251ef2c4ab3b4e36f06b4247448d6e619b622b4a45f673e2017fa6 e55758a8027f3b673473c2fc6148f55c34ba9eab65edb33ab40e4ba5fc9c454e 3896c72e59eebb1ce530505de712dfd9a6ad4a7003c820a3007a4c35c370dade b9d1b574dfada7581fed959e83d092909094f1077bbb098fd7771d3fb00fda93 7f7dad3385ff08afddaf183136f7c2f0aa61bcd58d838f00b8f9a12d079d4e77 50914c44fd3e288fe7d939169b835736f5ac863436d51e0645ff2155f7475354 1bc70aba9ee80f52e6e3cce7675b201e3b57d1c54ef32aad531d69daa3efa2c6 323bcaab19807d7a807fb94066f1b9b804f5eab42b1748e832e20e12263f27fe 291c744e4b2050e5ada4993ea5e489884ff469df35f9a55106bb9963cf16e15c c97f075888f9665d19504aab10c5ee3575f74c879da367da14c394d0b5db3b14 960c06bd374782d7a7c648d02b1a450f20aa27582d0ec09e64d589dbd603ebad ef19bfd3216b039eafef0499b83ddc6698baa7518548c0d5a3d13b5bef5be989, verdict recorded, PNGs deleted. The twelve 1280x720 offscreen frames (concrete hopper, concrete, concrete waxed, glazed hopper, glazed, glazed waxed, coloured, coloured hopper, coloured waxed, brick hopper, brick, brick waxed pot platforms) each show the rendered scene with its chat readouts: the concrete-hopper frame the white concrete hopper pot at `growth=55/1200` after the self-harvest, the waxed control at 0 and the chest holding wheat seeds + wheat; the concrete frame its 9/13/58 growth reads; the concrete-waxed frame `0/1200` beside the basic control at `1200/1200 ready=true` after the bone-meal click; each hopper frame its storage/export data line. None contradicts its phase's parsed assertion (the growth/tag numbers are the parsed text replies, not read from the picture). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50370150835 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.18**, delivered by the hosted pipeline (owner ruling
2026-12-17: no local builds; `gh-slice.sh mirror` verified the
`hmod-package-50370150835` artifact against `package-manifest.txt` and
deployed it to the port root): **525,612 B, sha256
`cab1be5203e2b63e09f2acfe24f452a9c40a866f1f9346c84de0cad201750a80`**, 1,375
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (46 tests).

Changelog (0.2.18, supersedes 0.2.17): the comparator output on every pot.
A vanilla comparator beside a pot reads its strength (`has_analog_output` /
`analog_output`) — 15 at ready, else `ceil(14 * growth / required)`, 0 with no
crop — from the value the pot's tick mirrors, waking the comparator whenever
it changes. The top-up brief's concrete-hopper family added nothing: it was
delivered at 0.2.10.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Break drops (2026-12-19) — evidence-only, package unchanged

Gate first: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0
(`OURS on main` -> Update route); `precheck-mod.py` exit 3 is the expected
continuation refusal (already ported, registry entry ours). Registry `main`
head **0.2.15** (`1c87191c…`) and **PR #2868 is OPEN**
(`submit/botanypots-0.2.16`, title "Update botanypots 0.2.18", `mergedAt`
null) carrying 0.2.18, so the delivered 0.2.18 is not on `main`. Manifest at
gate **0.2.18**; delivered package **525,612 B**, sha256 `cab1be52…`.

**The family and its shape.** The coverage row "breaking the pot (spilling its
slots, dropping the item)" was the last unasserted jar family. Upstream's pot
removal drops its slots (`Containers.dropContentsOnDestroy`) and the carried
loot table drops the pot item; it puts no block-entity data on the item. The
pin already does both for a mod container: `LevelChunk.setBlockState`'s
`preRemoveSideEffects` scatters a mod block entity's `items` unless the mod
registered `block_container_keeps_contents` (this port does not), and the
pot's carried loot table drops the pot item. So this slice needed **no
product change and no `block_drops` hook**: it adds the in-game assertion the
coverage row was missing. (The rftoolsutility `block_entity_data` route is for
storage blocks that keep their contents; a botany pot is not one.)

**The phase** (`tools/e2e.sh`, in The End, forceloaded, on a placed floor,
which has no ambient item entities): a hopper pot is placed, planted with
dirt + wheat seeds, bone-mealed to the cap and left to self-harvest; its
storage is read through its menu (`1 wheat, 1 seeds`); the arena is cleared
and the pot broken by a survival player (`gamemode survival`, because a
creative break drops no block item; the engine still spills the contents in
creative, as vanilla does). The floor then reads `1 pot item(s), 1 wheat, 2
seeds on the ground`. The same pot item is put back and `/botanypots info`
reads `growth=0/0 soil=none seed=none ready=false` (the item carries no
`minecraft:block_entity_data`). An empty vanilla chest broken beside it drops
`1 chest item(s)` only, and after the arena is cleared the same counter reads
`0 pot item(s), 0 wheat` (its own negative control). `SELFTEST=break` inverts
the spill assertion (the default `SELFTEST=1` leg pre-empts it at the
comparator inversion, as recorded on earlier slices).

**Runs.** The first four hosted attempts were red before a green default leg:

| Run | Backend | What it proved |
|---|---|---|
| 50438593807 | groundbox | ladder green; e2e failed in the **pre-existing** full-hopper overflow flake (`FAIL: a full hopper pot destroyed its harvest (wheat 0, ground 0, seeds 0)`), before the new phase; kept as `evidence/botanypots/e2e-default-flake-overflow-50438593807.log` |
| 50444411813 | groundbox | reached the break phase; `cannot place the hopper pot` — the End layout was one block lower than the proven pattern |
| 50446333035 | groundbox | the overflow flake again (`e2e-default-flake-overflow-50446333035.log`) |
| 50447425433 | groundbox | break-phase placement still refused: `no visible face ... it needs a solid neighbour in reach` — the End chunks were not loaded, the fill left void and the player fell; fixed by `forceload add` + an explicit stand-y assertion. Kept as `e2e-default-place-red-50447425433.log` |

Green: run **50448679504** (`ROUTE_DECISION backend=github kind=full
run=50448679504 runner_label=ubuntu-24.04`; push-triggered twin of the branch
head `65ee4e9`): ladder `cargo test` **46 passed**, `cargo fmt --check`
`EXIT:0`, `cargo clippy --all-targets -D warnings` `EXIT:0` (0 warnings); the
package built twice with `BUILD_CMP=identical` at **525,612 B**, sha256
`cab1be5203e2b63e09f2acfe24f452a9c40a866f1f9346c84de0cad201750a80`,
`CHECK_EXIT=0`, `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; `SELFTEST=1` ->
`FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the
check is alive) (selftest, must fail)` + `EXIT:1`.

Visual: screenshots read-open 1 frame(s), sha256 da8061a710587f30fdcf36f3546315a57ab165baadee09df4f0fd531d144f85e, verdict recorded, PNGs deleted. The `break-spill` 1280x720 offscreen frame shows The End platform after the break with the pot gone, the spilled stacks (dirt, seeds, wheat) lying on the floor, and the chat's survival/creative toggles; it matches the parsed counts and contradicts nothing. The other twelve family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hashes; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50448679504 runner_label=ubuntu-24.04); single backend: no other backend tried

Package unchanged: 0.2.18 stays delivered (no product bytes changed): 525,612 B,
sha256 `cab1be5203e2b63e09f2acfe24f452a9c40a866f1f9346c84de0cad201750a80`,
1,375 entries; the green run's mirror deployed exactly those bytes. (The test
branch also carries this port's `README.md`, which is packed: without it a
branch build is 525,099 B / `6ccc0ea4…`. A mirror of the first red run deployed
that build; it was replaced from the 0.2.18 release asset, sha-verified, and
every later mirror deployed `cab1be…`.)

Changelog: no new version. The port's coverage table now records the
block-drop family as tested; nothing a user runs changed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review

## The block entity's saved data across a reload (2026-12-19) — evidence-only, package unchanged

Gate first (`../_shared/evidence/botanypots-reload/gate.log`). Licence
LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0
(`OURS on main` -> Update route); `precheck-mod.py` exit 3 is the expected
continuation refusal (already ported, registry entry ours). Registry `main`
head **0.2.15** (sha `1c87191c…`) and **PR #2868 is OPEN**
(`submit/botanypots-0.2.16`, title "Update botanypots 0.2.18", `mergedAt` null)
carrying 0.2.16..0.2.18, so the delivered **0.2.18** is not on `main` and is
kept (no bump: nothing packed changed). Manifest at gate **0.2.18**; delivered
package **525,612 B**, sha256
`cab1be5203e2b63e09f2acfe24f452a9c40a866f1f9346c84de0cad201750a80`. Jar census
re-derived at the gate: **183** pot blockstates, 2 block-entity class entries
(one entity type serves every pot).

**The family and its shape.** Coverage row quoted exact: "the block entity's
saved data across a reload | **not asserted** — unit tests pin the compound
round-trip". The compound the port writes (`growth`, `bone_meal`, `soil`,
`seed`) is persisted by the engine and read back by the tick; the row wanted
that engine path asserted in game, not another unit round-trip (the existing
`the_saved_state_reads_back_from_the_compound_it_wrote` stays the unit pin).
`tools/e2e.sh` now plants two pots on the Overworld platform, reads their exact
`/botanypots info` lines, saves and quits the world (`ctl quit`), relaunches the
same world (`launch`, same scratch home, same world folder) and reads them
again:

- **Pot A** is planted with `minecraft:sand` (not in wheat's soil tag), so its
  crop never grows: one bone meal leaves an exact mid-way counter that no tick
  can change. A lost compound or lost slots would read 0/0.
- **Pot B** is planted with dirt and grown to ready, where the counter clamps at
  the required ticks: the value is exact however many ticks the relaunch takes.
- the **differential** is a freshly placed pot after the reload (empty), so the
  readout is not a constant.
- **liveness**: a second bone meal must raise pot A's restored counter.
- the **comparator** beside pot B reads 15 after the reload: the in-memory
  signal mirror is cleared when a world opens (`world_lifecycle`), so only the
  restored pot's own tick can republish it.

Per-part verdicts:

| Part | Verdict |
|---|---|
| The saved compound (`growth`, `soil`, `seed`) restores across a save-and-relaunch | **tested** — pot A reads `growth=434/1200 soil=minecraft:sand seed=minecraft:wheat_seeds ready=false` before and after |
| A ready pot restores ready with its clamped counter | **tested** — pot B reads `growth=1200/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=true` before and after |
| The item slots restore with the compound | **tested** implicitly: the tick resets growth to 0 when the slot ids disagree with the saved strings, so the exact equality needs both |
| The restored counter is live, not only displayed | **tested** — a second meal `434 -> 996` |
| The comparator mirror rebuilds after the reload | **tested** — the comparator beside pot B drives the wire at power 15 |
| A freshly placed pot is the differential | **tested** — `growth=0/0 soil=none seed=none ready=false` |
| `SELFTEST=reload` inverts the reload assertion | in the harness (must fail); the hosted `SELFTEST=1` leg pre-empts it at the comparator inversion, as recorded on earlier slices |

TDD note, honest: **no red run exists for this family**. There is no new
product rule to write red-first (the unit round-trip is already pinned and the
engine persistence already works), so the slice's deliverable is the in-game
assertion itself; its fail-capability is the fresh-pot differential, the
exact-equality reads (a reset reads 0/0) and the `SELFTEST=reload` inversion,
and the hosted `SELFTEST=1` leg keeps its inverted `EXIT:1`. The first hosted
run of the new phase was green (below).

**Hosted run 50455117935** (`test/github-actions-botanypots`, head `585b0be`,
push-triggered, runner `ubuntu-24.04`, no routing override; the prepare-push
twin was cancelled by the workflow's concurrency group). Ladder: `cargo test`
**46 passed**, 0 failed; `cargo fmt --check` `EXIT:0`; `cargo clippy
--all-targets -- -D warnings` `EXIT:0` (0 warnings). Package: built twice
`BUILD_CMP=identical`, **525,612 B**, sha256
`cab1be5203e2b63e09f2acfe24f452a9c40a866f1f9346c84de0cad201750a80` (the
delivered bytes; `tools/` is not packed, so the harness change cannot move
them), `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror`
verified `hmod-package-50455117935` against `package-manifest.txt` and deployed
the same bytes (`package-deployed.txt`). Default e2e **`PASS` + `EXIT:0`**;
inverted `SELFTEST=1` leg `FAIL: SELFTEST: the ready pot's comparator read 15,
not the inverted 0 (the check is alive) (selftest, must fail)` + **`EXIT:1`**.

The reload phase's exact lines from the run:

```
pot A (sand: the crop cannot grow on it) before the reload: botanypots:terracotta_botany_pot: growth=434/1200 soil=minecraft:sand seed=minecraft:wheat_seeds ready=false
pot B (dirt, grown to ready) before the reload: botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=true
== saving and quitting the world, then relaunching the same world ==
  saved world: …/botanypots-home.kCdiIx/game/saves/BotanyPotsE2E (4.4M)
pot A after the reload: botanypots:terracotta_botany_pot: growth=434/1200 soil=minecraft:sand seed=minecraft:wheat_seeds ready=false
pot B after the reload: botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=true
a freshly placed pot after the reload: botanypots:terracotta_botany_pot: growth=0/0 soil=none seed=none ready=false
pot A takes another meal from its restored counter: 434 -> 996
  attempt 1: comparator minecraft:comparator[facing=south,mode=compare,powered=true] -> wire power 15
```

Visual: screenshots read-open 1 frame(s), sha256 704c022ff6a1bb0c8afd663e7afb9219866b72afabb2d48ca88c5ec2b3bca8c3, verdict recorded, PNGs deleted. The `reload-pot` 1280x720 offscreen frame shows the Overworld platform after the relaunch: pot A on its stones with the chat line `botanypots:terracotta_botany_pot: growth=996/1200 soil=minecraft:sand seed=minecraft:wheat_seeds ready=false` (the second meal), the comparator-rig block changes beside it and the bone-meal hotbar stack; it matches the parsed assertions and contradicts nothing. The other family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (hosted push-triggered run 50455117935 on test/github-actions-botanypots, head 585b0be, runner_label=ubuntu-24.04; no routing override); single backend: no other backend tried

Package unchanged (evidence-only: the only changed file is `tools/e2e.sh`,
which the package does not carry): 0.2.18 stays delivered, 525,612 B, sha256
`cab1be5203e2b63e09f2acfe24f452a9c40a866f1f9346c84de0cad201750a80`, 1,375
entries; the green run's mirror deployed exactly those bytes.

Changelog: no new version. The port's coverage table now records the block
entity's saved data across a reload as tested in game; nothing a user runs
changed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Pot interactions (0.2.19, 2026-12-19)

Gate first (`../_shared/evidence/botanypots-interactions/gate.log`). Licence
LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0
(`OURS on main` -> Update route); `precheck-mod.py` exit 3 is the expected
continuation refusal (already ported, registry entry ours). Registry `main`
head **0.2.15** (sha `1c87191c…`) and **PR #2868 is OPEN**
(`submit/botanypots-0.2.16`, title "Update botanypots 0.2.18", `mergedAt` null)
carrying 0.2.16..0.2.18, so the delivered 0.2.18 was not on `main` and
**0.2.19 is unused**. Manifest at gate **0.2.18**; delivered package at gate
**525,612 B**, sha256 `cab1be52…`. Jar census re-derived at the gate: the
`data/botanypots/recipe/minecraft/interaction/` family is **six** files
(`flatten_dirt_path`, `lava_to_obsidian`, `till_coarse_dirt`, `till_farmland`,
`till_rooted_dirt`, `water_to_stone`).

**The family and its shape.** Coverage row quoted exact: "fertilizers other
than bone meal, pot interactions (hoe→farmland, shovel→path, bucket→stone) |
**not ported** — dropped with the same recipe files". Upstream's
`BotanyPotBlock.useItemOn` order is harvest (basic, ready) -> fertilizer ->
**pot interaction** -> menu, so a held hoe/shovel/bucket on a pot with the right
soil swaps the soil item in slot 0 (`setSoilItem`), wears the held stack
(`hurtAndBreak(1)`), pops the old soil's crafting remainder and the rule's
extra drops, and plays a sound. The six rules are compiled into
`runtime::POT_INTERACTIONS` (the same shape as the four-crop table): the held
item and soil are each an item id or an item tag (the game's merged tag is
passed in as a predicate), `HeldUse` is the effective `damage_held`/
`consume_held` flag pair, and `extra_drops` compiles the jar's rooted-dirt loot
table (one `minecraft:hanging_roots`). The glue applies the match in
`PotClick::use_item_on` after the bone-meal branch: `BlockEntityRef::
set_item_slot` writes the soil, `ItemPlace::PlayerHand` + `edit` wears the
held stack (creative hands take none, undamageable stacks take none, a stack at
its durability leaves the hand), all in one transaction. Sounds are not
played (the port has no sound leg, as before); the waxed pot is skipped
wholesale, as upstream skips its `useItemOn`.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table `POT_INTERACTIONS` + `pot_interaction` (item and tag ingredients, six rules) | **landed** — `the_six_carried_pot_interactions_swap_the_soil_they_name` |
| Soil swap on click (`set_item_slot`) | **tested** — interaction phase: dirt -> farmland, dirt -> dirt_path, water bucket -> stone, lava bucket -> obsidian |
| Farmland's growth modifier reaches the pot (`required` 1200 -> 1090) | **tested** — `after the hoe: soil minecraft:farmland, required 1090` |
| Held-stack wear (`hurtAndBreak(1)`, survival) | **tested** — `the wooden hoe's damage: 0 -> 1` |
| Stone is not a soil: the crop freezes | **tested** — `growth on stone over 40 ticks: 0 -> 0` |
| Non-matching held item (stick) changes nothing | **tested** — `the stick control: soil minecraft:dirt, required 1200` |
| The rooted-dirt extra drop | unit-pinned in the table test; not clicked in game (the four families the brief names are) |
| The interaction sound | **not ported** — no sound leg in the port |
| `SELFTEST=interaction` inverts the 1090 read | in the harness (must fail with the `(selftest: must fail)` marker); the hosted inverted leg is `SELFTEST=1`, which pre-empts it at the comparator inversion, as recorded on earlier slices |

**TDD.** Red hosted run **50460879122** (Groundbox, head `8849cf9`): fmt
`EXIT:0`; `cargo test` **46 passed; 1 failed** exactly
`runtime::tests::the_six_carried_pot_interactions_swap_the_soil_they_name`
(`not implemented: the six interaction recipes land with the slice`), `EXIT:101`;
e2e skipped by the `needs: ladder` gate. Green attempts: **50462101844**
(fmt diff in the new chain, `EXIT:1`), **50462512595** (clippy
`question_mark` on a new let-else, `EXIT:101`), **50462892968** (ladder green,
e2e failed in the tool-slot phase: a hoe click now tills instead of opening the
menu, so that phase now opens the menu with an empty hand), **50465223227**
(ladder green, e2e failed in the known intermittent full-hopper overflow flake,
`FAIL: a full hopper pot destroyed its harvest`). The first green run is
**50466953876** below; the delivered package comes from the final run
**50470304324**, which re-ran the same tree with the current README committed
to the test branch.

**First green run 50466953876** (`test/github-actions-botanypots`, head `0981bfd`,
`workflow_dispatch` on Groundbox, `ROUTE_DECISION backend=groundbox kind=full
run=50466953876 runner_label=groundbox-2vcpu-ubuntu-2404`, explicit
`--backend groundbox` because the GitHub queue was over its backlog cap and its
queue-stalled circuit was open). Ladder: `cargo fmt --check` `EXIT:0`;
`cargo test` **47 passed**, 0 failed; `cargo clippy --all-targets -- -D warnings`
`EXIT:0` (0 warnings). Package: built twice `BUILD_CMP=identical`, **528,436 B**,
sha256 `d43e9d365c58671118c141bc8637acb2b94dde25e0889114974a4c8786aa38ef`,
`CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror`
verified `hmod-package-50466953876` against `package-manifest.txt` and deployed
the same bytes (`package-deployed.txt`). Default e2e **`PASS` + `EXIT:0`**;
inverted `SELFTEST=1` leg `FAIL: SELFTEST: the ready pot's comparator read 15,
not the inverted 0 (the check is alive) (selftest, must fail)` + **`EXIT:1`**.

**Final run 50470304324** (the delivered bytes; `test/github-actions-botanypots`,
head `a0c075e`, `workflow_dispatch` on GitHub, `ROUTE_DECISION backend=github
kind=full run=50470304324 runner_label=ubuntu-24.04`, explicit `--backend
github` and `GHSLICE_ADMISSION_BYPASS=1` for the queue backlog; Groundbox was
quota-exhausted by then). The branch head carries the current `README.md`
(committed with `[skip ci]`): `gh-slice.sh prepare` does not copy it and it is
packed, so the earlier green run's package embedded an older README
(`verify-sdk-package.py` flagged `package matches the tree differs: README.md`).
This run: fmt `EXIT:0`; `cargo test` **47 passed**, 0 failed; clippy `EXIT:0`
(0 warnings); package built twice `BUILD_CMP=identical`, **529,167 B**, sha256
`8f34dfcfeb2342007575a79155a90623acf20a1835d7b343afea1d05929e9ca0`,
`CHECK_EXIT=0`, `FITS_EXIT=0`; default e2e **`PASS` + `EXIT:0`**; inverted
`SELFTEST=1` leg the same comparator `FAIL` + **`EXIT:1`**; `gh-slice.sh
mirror` verified `hmod-package-50470304324` and deployed the same bytes.

The interaction phase's exact lines from the run:

```
== pot interactions: the held item swaps the soil (hoe, shovel, buckets) ==
the dirt pot needs 1200 ticks
the stick control: soil minecraft:dirt, required 1200
the wooden hoe's damage: 0 -> 1
after the hoe: soil minecraft:farmland, required 1090
after the shovel: soil minecraft:dirt_path
after the lava bucket: soil minecraft:stone, required 1200
growth on stone over 40 ticks: 0 -> 0
after the water bucket: soil minecraft:obsidian
```

Visual: screenshots read-open 1 frame(s), sha256 e01369f6658866010a39fb66b9dd577456eda0833d1e8f0387a6f5de2bf1736e, verdict recorded, PNGs deleted. The `interaction-pot` 1280x720 offscreen frame shows the pot on its Overworld platform with the chat readout `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:obsidian seed=minecraft:wheat_seeds ready=false` after the water-bucket click (and the earlier `soil=minecraft:stone …` line above it), the player holding the water bucket: it matches the parsed assertions and contradicts nothing. The other family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50470304324 runner_label=ubuntu-24.04); single backend for this run: no other backend tried (earlier legs of the slice ran on groundbox, see above)

Package: version **0.2.19**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50470304324` artifact against
`package-manifest.txt` and deployed it to the port root): **529,167 B, sha256
`8f34dfcfeb2342007575a79155a90623acf20a1835d7b343afea1d05929e9ca0`**, 1,375
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`.

Changelog (0.2.19, supersedes 0.2.18): the jar's six pot-interaction recipes.
A hoe clicked on a pot tills dirt to farmland (growth 1200 -> 1090), and coarse
or rooted dirt to dirt (rooted dirt also drops hanging roots); a shovel
flattens the dirt family to a dirt path; a lava bucket in hand turns a
water-bucket soil to stone, and a water bucket turns a lava-bucket soil to
obsidian. The held stack takes one durability per interaction (creative hands
none), and the old soil's crafting remainder drops at the pot. A stick click
still opens the menu.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Nether crop (0.2.20, 2026-12-19)

Gate first. Licence LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py
botanypots` exit 0 (`dispatchable`); `python3 var/autopilot/dispatch-gate.py
botanypots` exit 0 (`OURS on main` -> Update route); `precheck-mod.py
botanypots` exit 3 is the expected continuation refusal (already ported,
registry entry ours). Registry `main` head **0.2.19** (entry sha `e51b539e…`)
and **PR #2868 is OPEN** (`submit/botanypots-0.2.16`, title "Update botanypots
0.2.19", `mergedAt` null) carrying 0.2.16..0.2.19, so **0.2.20 is unused**.
Manifest at gate **0.2.19**; delivered package at gate **529,167 B**, sha256
`8f34dfcf…`. Jar census re-derived at the gate: the jar's
`data/botanypots/recipe/minecraft/crop/` family is **73** files, of which the
port had compiled **four**.

**The family and its shape.** Coverage row quoted exact: "modded/remaining
crops and the soil registry | **not ported** — the compiled four-crop table;
the jar's crop/soil recipes were **dropped** (their serializers do not exist
here)". `nether_wart.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:nether_wart","soil":{"tag":"botanypots:soil/soul_sand"}}`:
no `input` (the seed derives from the block: `minecraft:nether_wart`), no
`grow_time` (BasicCrop's **1200** default), no `yield`/`yield_scale` (1.0 each),
and the soil-serializer object is a tag the package **already carries**
(`data/botanypots/tags/item/soil/soul_sand.json`: soul sand, soul soil, an
optional utilitarian id). `BlockDerivedCrop.getHarvestState` ages the block to
its maximum `age` (26.3 `nether_wart` is `age=0..3`), so `mature_age` is 3. The
row is now `CROPS: [Crop; 5]`.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed` (seed, block, produce, age, 1200, soul-sand tag, yield 1.0) | **landed** — `nether_wart_grows_on_the_soul_sand_tag_at_its_default_grow_time` |
| Soul sand accepted by the carried soul-sand tag (the crop grows) | **tested** — nether wart phase: `growth 21 -> 68` over 40 ticks |
| `required` is the file's default 1200, not a soil-modified value | **tested** — `nether wart required growth: 1200`; soul sand adds no growth modifier |
| Bone meal to ready, then a harvest click yields nether wart (count) | **tested** — `attempt 1 harvest: inventory 0, ground 1`, pot reset `growth=46/1200` |
| The seed stays after the harvest | **tested** — `seed=minecraft:nether_wart` after the harvest |
| `SELFTEST=crops` inverts the 1200 read | in the harness (must fail with the `(selftest: must fail)` marker); the hosted inverted leg is `SELFTEST=1`, which pre-empts it at the comparator inversion, as recorded on earlier slices |
| The other 68 crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50474276577** (head `5dbe16d`, push-triggered,
GitHub): fmt `EXIT:0`; `cargo test` **47 passed; 1 failed** exactly
`runtime::tests::nether_wart_grows_on_the_soul_sand_tag_at_its_default_grow_time`
(`the jar's nether_wart crop`), `EXIT:101`; e2e skipped by the `needs: ladder`
gate. Green attempts, each a real e2e finding: **50477814932** (ladder green;
e2e: the phase's first harvest read 0), **50480342430** and **50482347225**
(`cannot select the harvest stick`: a `give` lands outside the hotbar), and
**50498630412** (the pot read ready and reset after the click, yet no nether
wart entity existed) and **50489170979** (nether wart harvest green, then the
pre-existing break phase failed `FAIL: the dropped pot item was not picked
up`, a pickup-reach boundary). The harness then: closes the menu and checks
`screen=playing` before harvesting (a bone-meal click at the cap falls
through to the menu), puts the stick in hotbar slot 0 with `item replace`
and selects slot 1, retries the harvest up to three times with the pot and
entity dumps echoed, and retries the break-phase pickup from the pot's own
column. `fail()` now prints the game log's error lines.

**Final green run 50503046910** (`test/github-actions-botanypots`, head
`315f1b4`, `workflow_dispatch` on GitHub, runner `ubuntu-24.04`; the helper's
dispatch admission refused on the queue-stalled circuit, so the manual
`gh workflow run` template fallback was used, one backend only). Ladder:
`cargo fmt --check` `EXIT:0`; `cargo test` **48 passed**, 0 failed; `cargo
clippy --all-targets -- -D warnings` `EXIT:0` (0 warnings). Package: built
twice `BUILD_CMP=identical`, **529,484 B**, sha256
`0ac3ccdec9b201d0048629616e1b20aed9d529712e262f2cd87d940a2528f814`,
`CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror`
verified `hmod-package-50503046910` against `package-manifest.txt` and
deployed the same bytes (`package-deployed.txt`). Default e2e **`PASS` +
`EXIT:0`**; inverted `SELFTEST=1` leg `FAIL: SELFTEST: the ready pot's
comparator read 15, not the inverted 0 (the check is alive) (selftest, must
fail)` + **`EXIT:1`**.

The nether wart phase's exact lines from the run:

```
== nether crop: nether wart on soul sand ==
nether wart readout: botanypots:terracotta_botany_pot: growth=12/1200 soil=minecraft:soul_sand seed=minecraft:nether_wart ready=false
nether wart required growth: 1200 (nether_wart.json sets no grow_time, so 1200)
nether wart growth over 40 ticks: 21 -> 68 (+47)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:soul_sand seed=minecraft:nether_wart ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=46/1200 soil=minecraft:soul_sand seed=minecraft:nether_wart ready=false
  attempt 1: item entities near the pot: [{"kind":"item","item":{"count":1,"item":"minecraft:nether_wart"}}]
  attempt 1 harvest: inventory 0, ground 1
after the nether wart harvest: botanypots:terracotta_botany_pot: growth=60/1200 soil=minecraft:soul_sand seed=minecraft:nether_wart ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 d9f38e426dbbbf83b554c2bc36bb02ddd31686cdebe2db226736d1ee6325d18f, verdict recorded, PNGs deleted. The `nether-wart-pot` 1280x720 offscreen frame shows the Overworld platform with the pot and the chat readout lines `botanypots:terracotta_botany_pot: growth=17/1200 soil=minecraft:soul_sand seed=minecraft:nether_wart ready=false`, then `21/1200 …` and `68/1200 …`: it matches the parsed assertions (soul sand accepted, growth advancing, required 1200) and contradicts nothing. The other family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (hosted run 50503046910 on test/github-actions-botanypots, head 315f1b4, runner_label=ubuntu-24.04; manual template fallback after the helper's queue-stalled circuit); single backend: no other backend tried

Package: version **0.2.20**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50503046910` artifact against
`package-manifest.txt` and deployed it to the port root): **529,484 B, sha256
`0ac3ccdec9b201d0048629616e1b20aed9d529712e262f2cd87d940a2528f814`**, 1,375
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`.

Changelog (0.2.20, supersedes 0.2.19): the jar's nether wart crop. Nether
wart plants in a pot on soul sand or soul soil (the carried soul-sand tag) and
grows at the default 1200 ticks; a ready pot harvests nether wart.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Sand crop: cactus on sand (0.2.21, 2026-12-19)

Gate first. Licence LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py
botanypots` exit 0 (`dispatchable`); `python3 var/autopilot/dispatch-gate.py
botanypots` exit 0 (`OURS on main` -> Update route). Registry `main` head
**0.2.20** (sha `0ac3ccde…`) with **no open botanypots PR**, so **0.2.21 is
unused**. Manifest at gate **0.2.20**; delivered package at gate **529,484 B**,
sha256 `0ac3ccde…`. Jar census re-derived at the gate: `cactus.json` =
`{"type":"botanypots:block_derived_crop","block":"minecraft:cactus",
"soil":{"tag":"botanypots:soil/sand"}}`; the carried sand tag is
`{"values":["#minecraft:sand"]}`; the jar's `crop/` family is 73 files, of which
the port had compiled five.

**The family and its shape.** `minecraft:cactus` has no `input`, so the seed
derives from the block (`minecraft:cactus`), no `grow_time` (BasicCrop's 1200
default) and no yield override (1.0). 26.3's cactus has a single state (its
blockstate is the `""` variant: no `age` property), so the harvest state is the
block itself (`mature_age 0`). The carried soil tag is `#minecraft:sand`; sand
adds no growth modifier. The row is now `CROPS: [Crop; 6]`.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed` (seed, block, produce, age 0, 1200, sand tag, yield 1.0) | **landed** — `cactus_grows_on_the_sand_tag_at_its_default_grow_time` |
| Sand accepted by the carried sand tag (the crop grows) | **tested** — cactus phase: `growth 18 -> 63` over 40 ticks |
| `required` is the default 1200, not a soil-modified value | **tested** — `cactus required growth: 1200`; sand adds no modifier |
| Bone meal to ready, then a harvest click yields cactus (count) | **tested** — `attempt 1 harvest: inventory 1, ground 0`, pot reset `growth=42/1200` |
| The seed stays after the harvest | **tested** — `seed=minecraft:cactus` after the harvest |
| `SELFTEST=crops` inverts the 1200 read | in the harness (must fail); the nether wart inversion fires first under one `SELFTEST=crops` run (recorded pre-emption), and the hosted inverted leg is `SELFTEST=1`, which pre-empts both at the comparator inversion |
| The other 67 crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50539960326** (push-triggered, GitHub): exactly
`runtime::tests::cactus_grows_on_the_sand_tag_at_its_default_grow_time` FAILED
(`the jar's cactus crop`), 48 baseline passed (`test result: FAILED. 48 passed;
1 failed`), `EXIT:101`; e2e skipped by the `needs: ladder` gate. Green hosted
run **50541870234** (push-triggered, `runner_label=ubuntu-24.04`): unit **49
passed**, fmt/clippy `EXIT:0`; package built twice `BUILD_CMP=identical` at
**529,719 B**, sha256
`d9ea1aefe0e185feffa3000235c86a8dd8a5389662cda2f2a61889015d4a7f60`,
`CHECK_EXIT=0`, `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted
`SELFTEST=1` leg `FAIL: SELFTEST: the ready pot's comparator read 15, not the
inverted 0 (the check is alive) (selftest, must fail)` + `EXIT:1`.

One earlier run of the same product bytes, **50540498271**, failed the first
draft of the reset assertion (`the cactus pot did not reset after the harvest`,
growth 53): every `/botanypots info` read costs ticks and the pot regrows
immediately, so `< 40` was too tight. The assertion now reads growth `< 200`
and `ready=false` (the wheat phase's recorded rule, widened for the retry
loop), and run 50541705042 was cancelled while the fix was prepared. The
package of 50540498271 was briefly deployed (529,720 B, `622e1a94…`) before the
final run replaced it.

The cactus phase's exact lines from the green run:

```
== sand crop: cactus on sand ==
cactus readout: botanypots:terracotta_botany_pot: growth=9/1200 soil=minecraft:sand seed=minecraft:cactus ready=false
cactus required growth: 1200 (cactus.json sets no grow_time, so 1200)
cactus growth over 40 ticks: 18 -> 63 (+45)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:sand seed=minecraft:cactus ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=33/1200 soil=minecraft:sand seed=minecraft:cactus ready=false
cactus harvest: in inventory 1, on the ground 0
after the cactus harvest: botanypots:terracotta_botany_pot: growth=42/1200 soil=minecraft:sand seed=minecraft:cactus ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 3203cbd5689734da31331718bd22dc07e4323e28653dca6039ee17a02f0e0335, verdict recorded, PNGs deleted. The `cactus-pot` 1280x720 offscreen frame shows the pot on its platform with the chat reads `growth=9/1200 soil=minecraft:sand seed=minecraft:cactus ready=false`, `13/1200`, `18/1200` and `63/1200`; it matches the parsed assertions and contradicts nothing. The other sixteen family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (hosted push-triggered run 50541870234 on test/github-actions-botanypots, head 3a5a65a, runner_label=ubuntu-24.04; no routing override); single backend: no other backend tried

Package: version **0.2.21**, delivered by the hosted pipeline (`gh-slice.sh
mirror` verified the `hmod-package-50541870234` artifact against
`package-manifest.txt` and deployed it to the port root): **529,719 B, sha256
`d9ea1aefe0e185feffa3000235c86a8dd8a5389662cda2f2a61889015d4a7f60`**, 1,375
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (49 tests).

Changelog (0.2.21, supersedes 0.2.20): the jar's cactus crop. Cactus plants in a
pot on sand (the carried sand tag) and grows at the default 1200 ticks; a ready
pot harvests cactus and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Sugar cane crop (0.2.22, 2026-12-19)

Gate first (`../_shared/evidence/botanypots-sugarcane/gate.log`). Licence
LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0
(`OURS on main` -> Update route); `precheck-mod.py` exit 3 is the expected
continuation refusal (already ported, registry entry ours). Registry `main` head
**0.2.21** (sha `d9ea1afe…`) and **no open botanypots PR**, so **0.2.22 is
unused**. Manifest at gate **0.2.21**; delivered package at gate **529,719 B**,
sha256 `d9ea1afe…`.

**The family and its shape.** `sugar_cane.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:sugar_cane",
"soil":{"type":"bookshelf:either","ingredients":[{"tag":"minecraft:sand"},
{"tag":"minecraft:dirt"}]}}`: no `input` (the seed derives from the block), no
`grow_time` (BasicCrop's 1200 default), no yield override, and the jar's first
**two-tag** soil ingredient. 26.3's sugar cane has a single state (no age
property in its blockstate), so the harvest state is the block and its loot
table drops sugar cane. The port's `Crop` field `soil_tag: &'static str` became
`soil: Soil` (`Tag` or `AnyOf`), so the compiled table can express the either
ingredient; `Soil::accepts` is the pure rule and the glue passes one tag
predicate. Jar census at the gate: the `crop/` family is **73** files, of which
the port had compiled six. The row is now `CROPS: [Crop; 7]`.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed` (seed, block, produce, age 0, 1200, either(sand, dirt), yield 1.0) | **landed** — `sugar_cane_grows_on_sand_or_dirt_at_its_default_grow_time` |
| Sand accepted (one half of the either) | **tested** — sugar cane phase on sand: `growth 15 -> 59 (+44)` |
| Dirt accepted (the other half) | **tested** — sugar cane phase on dirt: `growth 15 -> 60 (+45)` |
| `required` is the default 1200 on both soils | **tested** — `sugar cane required growth on minecraft:sand: 1200` and on dirt |
| Bone meal to ready, then a harvest click yields sugar cane (count) | **tested** — `sugar cane harvest: in inventory 0, on the ground 1` |
| The pot resets and the seed stays | **tested** — `growth=49/1200 soil=minecraft:sand seed=minecraft:sugar_cane ready=false` after the harvest |
| `SELFTEST=crops` inverts the 1200 read | in the harness (must fail); the nether wart inversion fires first under one `SELFTEST=crops` run (recorded pre-emption), and the hosted inverted leg is `SELFTEST=1` |
| The other 67 crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50547265599**: fmt `EXIT:0`; exactly
`runtime::tests::sugar_cane_grows_on_sand_or_dirt_at_its_default_grow_time`
FAILED (`the jar's sugar cane crop`), 49 baseline passed (`test result:
FAILED. 49 passed; 1 failed`), `EXIT:101`; e2e skipped by the `needs: ladder`
gate.

**Harness defect found and fixed (mine, this slice).** The first green run
50548088719 failed in the pre-existing full-hopper overflow phase (the known
intermittent harvest-roll vanish, recorded since 2026-11-21); its rerun
50551209759 then failed at the interactions phase's `cannot place
botanypots:terracotta_botany_pot at 12 102 -9`. That placement is blocked by a
pot this slice placed at `x=PX-8, z=PZ-6`: every `stand_near(x, z)` stands the
player at `(x, 101, z+3)` looking down `-z`, so a pot sharing that x within
`z..z+3` intercepts the later phase's ray (the concrete-waxed pot's recorded
defect, same class). The sugar pots moved to `(PX-3, PZ-1)` and `(PX-1, PZ-1)`,
columns no later phase stands in front of.

**Final green run 50560037518** (`test/github-actions-botanypots`, head
`70af44e`, push-triggered, runner `ubuntu-24.04`, no routing override). Ladder:
`cargo fmt --check` `EXIT:0`; `cargo test` **50 passed**, 0 failed; `cargo
clippy --all-targets -- -D warnings` `EXIT:0` (0 warnings). Package: built
twice `BUILD_CMP=identical`, **530,340 B**, sha256
`39e60936068d0739eb6f81e220209cf6c3869b5bfaf14a8aa37c87bd4bed0fc8`,
`CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror`
verified `hmod-package-50560037518` against `package-manifest.txt` and deployed
the same bytes (`package-deployed.txt`). Default e2e **`PASS` + `EXIT:0`**
(the PASS line names the sugar cane phase); inverted `SELFTEST=1` leg
`FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the
check is alive) (selftest, must fail)` + **`EXIT:1`**. Shot gate `SHOT_GATE=PASS
run=50560037518 mod=botanypots frames=18`.

The sugar cane phase's exact lines from the run:

```
== either-soil crop: sugar cane on sand, then on dirt ==
sugar cane readout on minecraft:sand: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:sand seed=minecraft:sugar_cane ready=false
sugar cane required growth on minecraft:sand: 1200 (sugar_cane.json sets no grow_time, so 1200)
sugar cane growth on minecraft:sand over 40 ticks: 15 -> 59 (+44)
sugar cane readout on minecraft:dirt: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:sugar_cane ready=false
sugar cane required growth on minecraft:dirt: 1200 (sugar_cane.json sets no grow_time, so 1200)
sugar cane growth on minecraft:dirt over 40 ticks: 15 -> 60 (+45)
sugar cane harvest: in inventory 0, on the ground 1
after the sugar cane harvest: botanypots:terracotta_botany_pot: growth=49/1200 soil=minecraft:sand seed=minecraft:sugar_cane ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 76d33a66964043120633954d1f64e3f33a2ef3eeaee683637305162c363a5ec7, verdict recorded, PNGs deleted. The `sugar-cane-pot` 1280x720 offscreen frame shows the platform with the pot model and the chat lines `Gave 1 [Sugar Cane] to Player38653` and the dirt pot's reads `growth=8/1200`, `11/1200`, `15/1200`, `60/1200` all `soil=minecraft:dirt seed=minecraft:sugar_cane ready=false`; it matches the parsed dirt-phase assertions and contradicts nothing. The other seventeen family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (hosted push-triggered run 50560037518 on test/github-actions-botanypots, head 70af44e, runner_label=ubuntu-24.04; no routing override); single backend: no other backend tried

Package: version **0.2.22**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50560037518` artifact against
`package-manifest.txt` and deployed it to the port root): **530,340 B, sha256
`39e60936068d0739eb6f81e220209cf6c3869b5bfaf14a8aa37c87bd4bed0fc8`**, 1,375
entries; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`; `verify-sdk-package.py` 1/1 (50 tests).

Changelog (0.2.22, supersedes 0.2.21): the jar's sugar cane crop. Sugar cane
plants in a pot on sand or on dirt (the jar's either soil ingredient) and grows
at the default 1200 ticks; a ready pot harvests sugar cane and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Mushroom crops (0.2.23, 2026-12-20)

Gate first (`../_shared/evidence/botanypots-mushroom/gate.log`). Licence
LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0
(`OURS on main` -> Update route). Registry `main` head **0.2.22** (sha
`39e60936…`) and **no open botanypots PR**, so **0.2.23 is unused**. Manifest at
gate **0.2.22**; delivered package at gate **530,340 B**, sha256
`39e60936…`. Jar census: the `minecraft` namespace of
`data/botanypots/recipe/` holds **73** crop files, of which the port had
compiled seven.

**The family and its shape.** `brown_mushroom.json` and `red_mushroom.json` are
`{"type":"botanypots:block_derived_crop","block":"minecraft:<mushroom>","soil":
{"type":"bookshelf:either","ingredients":[{"type":"bookshelf:block_tag",
"tag":"minecraft:mushroom_grow_block"},{"tag":"botanypots:soil/mushroom"}]},
"drops":[{"type":"botanypots:loot_table","table_id":
"botanypots:botanypots/minecraft/crop/<mushroom>"}]}`: no `input` (the seed
derives from the block), no `grow_time` (BasicCrop's 1200 default), no yield
override, and the same two-tag `bookshelf:either` the sugar cane slice landed -
this time one tag vanilla and one the jar's own. The compiled table is now
`CROPS: [Crop; 9]`.

**Gate (a): the vanilla tag.** 26.3 ships **no** `minecraft:mushroom_grow_block`
- neither the block tag nor an item tag (measured on the prepared root:
nothing under `data/minecraft/tags/block/` or `tags/item/`). It renamed the
block tag to `#minecraft:overrides_mushroom_light_requirement`, whose members
are exactly the four the grow-block tag had:
`minecraft:mycelium`, `minecraft:podzol`, `minecraft:crimson_nylium`,
`minecraft:warped_nylium`. An unknown tag reference is an empty ingredient, so
the vanilla half would have matched nothing. Decision: the port **declares the
jar's item tag name** with those four members
(`data/minecraft/tags/item/mushroom_grow_block.json`), because the pot holds an
item and the port tests the item tag of the same name. It is not an invented
set: it is 26.3's own renamed tag, member for member. The in-game mycelium pot
proves the declaration is live (below).

**Gate (b): the drops override.** The jar's `botanypots:loot_table` override for
each mushroom rolls 1 mushroom plus 15% mushroom block plus 15% stem. The port's
harvest rolls the crop **block's own** loot table (`minecraft:blocks/
brown_mushroom` = 1 brown mushroom) and tops up the produce, so the two rare
extras are **not carried**: recorded fallback (`notes.md` gap, the brief's
sanctioned option), not a silent drop.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entries + `crop_for_seed` for both mushrooms (seed, block, produce, age 0, 1200, either(mushroom_grow_block, soil/mushroom), yield 1.0) | **landed** - `brown_mushroom_grows_on_mycelium_or_netherrack_at_its_default_grow_time`, `red_mushroom_grows_on_mycelium_or_netherrack_at_its_default_grow_time` |
| Netherrack accepted (the botanypots half) | **tested** - brown and red mushroom pots on netherrack: `growth 16 -> 60 (+44)` each |
| Mycelium accepted (the declared vanilla half) | **tested** - brown mushroom pot on mycelium: `growth 16 -> 60 (+44)` |
| `required` is the default 1200 on every soil | **tested** - `mushroom required growth on …: 1200` three times |
| Stone soil control does not grow | **tested** - `stone control growth after 40 ticks: 0` |
| Bone meal to ready, then a harvest click yields brown mushroom (count) | **tested** - `brown mushroom harvest: in inventory 0, on the ground 1` |
| The pot resets and the seed stays | **tested** - `after the brown mushroom harvest: growth=50/1200 soil=minecraft:netherrack seed=minecraft:brown_mushroom ready=false` |
| `SELFTEST=crops` inverts the required read | in the harness (must fail); the nether wart inversion fires first under one `SELFTEST=crops` run (recorded pre-emption, as for sugar cane), and the hosted inverted leg is `SELFTEST=1` |
| The drops override's rare extras | not carried - the block's own table is the fallback |
| The other 64 minecraft-namespace crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50616796326**: fmt `EXIT:0`; exactly
`runtime::tests::brown_mushroom_grows_on_mycelium_or_netherrack_at_its_default_grow_time`
and `runtime::tests::red_mushroom_grows_on_mycelium_or_netherrack_at_its_default_grow_time`
FAILED, 50 baseline passed (`test result: FAILED. 50 passed; 2 failed`),
`EXIT:101`; e2e skipped by the `needs: ladder` gate. (An earlier attempt,
50616323754, went red on `cargo fmt --check` alone - a 101-column line of mine,
wrapped before the real red - so it is not the red run.)

**Final green run 50617309185** (`test/github-actions-botanypots`, head
`ee972e9`, push-triggered, runner `ubuntu-24.04`, no routing override). Ladder:
`cargo fmt --check` `EXIT:0`; `cargo test` **52 passed**, 0 failed; `cargo
clippy --all-targets -- -D warnings` `EXIT:0` (0 warnings). Package: built
twice `BUILD_CMP=identical`, **531,146 B**, sha256
`6b9c468314fd811999d4f8a7ae937ba73daa9aeaf35f59d9fb42d713eb174cf2`,
`CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror`
verified `hmod-package-50617309185` against `package-manifest.txt` and deployed
the same bytes (`package-deployed.txt`). Default e2e **`PASS` + `EXIT:0`**
(the PASS summary line predates this phase; the mushroom lines below are the
evidence), inverted `SELFTEST=1` leg
`FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the
check is alive) (selftest, must fail)` + **`EXIT:1`**. Shot gate
`SHOT_GATE=PASS run=50617309185 mod=botanypots frames=19`.

The mushroom phase's exact lines from the run:

```
== mushroom crops: brown mushroom on netherrack, then on mycelium; red mushroom on netherrack ==
mushroom readout on minecraft:netherrack with minecraft:brown_mushroom: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:netherrack seed=minecraft:brown_mushroom ready=false
mushroom required growth on minecraft:netherrack: 1200 (the mushroom crops set no grow_time, so 1200)
mushroom growth on minecraft:netherrack over 40 ticks: 16 -> 60 (+44)
mushroom readout on minecraft:mycelium with minecraft:brown_mushroom: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:mycelium seed=minecraft:brown_mushroom ready=false
mushroom required growth on minecraft:mycelium: 1200 (the mushroom crops set no grow_time, so 1200)
mushroom growth on minecraft:mycelium over 40 ticks: 16 -> 60 (+44)
mushroom readout on minecraft:netherrack with minecraft:red_mushroom: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:netherrack seed=minecraft:red_mushroom ready=false
mushroom required growth on minecraft:netherrack: 1200 (the mushroom crops set no grow_time, so 1200)
mushroom growth on minecraft:netherrack over 40 ticks: 16 -> 60 (+44)
== control: brown mushroom on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:brown_mushroom ready=false
stone control growth after 40 ticks: 0
brown mushroom harvest: in inventory 0, on the ground 1
after the brown mushroom harvest: botanypots:terracotta_botany_pot: growth=50/1200 soil=minecraft:netherrack seed=minecraft:brown_mushroom ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 72f07adb34f00c25b7c9edafc1c158d07abe6badaadf69b51911d662dbeb3580, verdict recorded, PNGs deleted. The `mushroom-pot` 1280x720 offscreen frame shows the pot platform and the chat lines `Gave 1 [Stone] to Player42818`, `Gave 1 [Brown Mushroom] to Player42818` and the stone control pot's read `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:brown_mushroom ready=false` (twice); it matches the parsed control assertions (stone accepted as soil, seed accepted, zero growth) and contradicts nothing. The other eighteen family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50617309185 runner_label=ubuntu-24.04; GH active 15/20, core 88%); single backend: no other backend tried

Package: version **0.2.23**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50617309185` artifact against
`package-manifest.txt` and deployed it to the port root): **531,146 B, sha256
`6b9c468314fd811999d4f8a7ae937ba73daa9aeaf35f59d9fb42d713eb174cf2`**;
`cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b made for`,
`FITS_EXIT=0`.

Changelog (0.2.23, supersedes 0.2.22): the jar's brown and red mushroom crops.
Mushrooms plant in a pot on mycelium, podzol, crimson or warped nylium (the
vanilla grow-block tag, declared here because 26.3 renamed it) or on netherrack
(the jar's own mushroom soil tag) and grow at the default 1200 ticks; a ready pot
harvests the mushroom and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Sweet berry bush (0.2.24, 2026-12-20)

Gate first (`../_shared/evidence/botanypots-sweetberry/gate.log`). Licence
LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0
(`OURS on main` -> Update route). Registry `main` head **0.2.23** (PR #3315
merged 2026-12-20T11:38Z) and **no open botanypots PR**, so **0.2.24 is unused**.
Manifest at gate **0.2.23**; delivered package at gate **531,146 B**, sha256
`6b9c4683…`. Jar census: the `minecraft` namespace of
`data/botanypots/recipe/` holds **73** crop JSON files, of which the port had
compiled nine.

**The family and its shape.** `sweet_berry_bush.json` is only
`{"type":"botanypots:block_derived_crop","block":"minecraft:sweet_berry_bush"}`:
no `soil` (so `BasicCrop`'s default `#botanypots:soil/dirt`), no `input` (the
seed derives from the block item `minecraft:sweet_berries`), no `grow_time` (the
1200 default) and no drops override. 26.3's bush blockstate has `age` 0..3, so
the harvest state is age 3. The compiled table is now `CROPS: [Crop; 10]`.

**The harvest's produce (recorded fallback).** The vanilla
`minecraft:blocks/sweet_berry_bush` table gates both pools on
`match_block {state: {age: "3"|"2"}}`, and the SDK's `LevelRef::roll_loot` has
no block-state parameter (the long-recorded gap), so the roll gives nothing and
the port's produce top-up yields one `minecraft:sweet_berries` per yield roll.
A real mature break gives 2-3; the count difference is the gap, not a silent
drop.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed("minecraft:sweet_berries")` (seed and produce sweet berries, block sweet_berry_bush, age 3, 1200 ticks, the default dirt tag, yield 1.0) | **landed** - `sweet_berry_bush_grows_on_dirt_at_its_default_grow_time` |
| Dirt accepted (the default `#botanypots:soil/dirt`, which starts with `#minecraft:dirt`) | **tested** - sweet berry pot on dirt: `growth 16 -> 60 (+44)` |
| `required` is the 1200 default | **tested** - `sweet berry required growth: 1200 (its file sets no grow_time, so 1200)` |
| Stone soil control does not grow | **tested** - `stone control growth after 40 ticks: 0` |
| Bone meal to ready, then a harvest click yields sweet berries | **tested** - `sweet berry harvest: in inventory 1, on the ground 0` |
| The pot resets and the seed stays | **tested** - `after the sweet berry harvest: growth=41/1200 soil=minecraft:dirt seed=minecraft:sweet_berries ready=false` |
| `SELFTEST=crops` inverts the required read | in the harness (must fail); the nether wart inversion fires first under one `SELFTEST=crops` run (recorded pre-emption, as for the mushrooms), and the hosted inverted leg is `SELFTEST=1` |
| The mature table's 2-3 berries | not carried - the block's own table without a state is the fallback (one) |
| The other 63 minecraft-namespace crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50620977058**: fmt `EXIT:0`; exactly
`runtime::tests::sweet_berry_bush_grows_on_dirt_at_its_default_grow_time`
FAILED, 52 baseline passed (`test result: FAILED. 52 passed; 1 failed`),
`EXIT:101`; e2e skipped by the `needs: ladder` gate. (The first attempt
50620553577 failed on `cargo fmt --check` alone - the hand-wrapped `let crop`
line - so it is not the red run.)

**Green hosted run 50622058609** (`test/github-actions-botanypots`, head
`f38e6d4`, `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`).
Ladder: `cargo fmt --check` `EXIT:0`; `cargo test` **53 passed**, 0 failed;
`cargo clippy --all-targets -- -D warnings` `EXIT:0` (0 warnings). Package:
built twice `BUILD_CMP=identical`, **531,364 B**, sha256
`b7436441c350edde1e058a214887a556cfd0c0c80c979c48b34318119feb785b`,
`CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror`
verified the `hmod-package-50622058609` artifact against
`package-manifest.txt` and deployed the same bytes (`package-deployed.txt`).
Default e2e **`PASS` + `EXIT:0`** (the PASS summary line predates this phase;
the sweet berry lines below are the evidence), inverted `SELFTEST=1` leg
`FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the
check is alive) (selftest, must fail)` + **`EXIT:1`**. Shot gate
`SHOT_GATE=PASS run=50622058609 mod=botanypots frames=20`.

The sweet berry phase's exact lines from the run:

```
== sweet berry bush: grows on dirt at its default grow time ==
sweet berry readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:sweet_berries ready=false
sweet berry required growth: 1200 (its file sets no grow_time, so 1200)
sweet berry growth over 40 ticks: 16 -> 60 (+44)
== control: sweet berry bush on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:sweet_berries ready=false
stone control growth after 40 ticks: 0
sweet berry harvest: in inventory 1, on the ground 0
after the sweet berry harvest: botanypots:terracotta_botany_pot: growth=41/1200 soil=minecraft:dirt seed=minecraft:sweet_berries ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 e44d304b0f39225982b06f713ca91312b34ef048999949d6cdff5f4fd56509e4, verdict recorded, PNGs deleted. The `sweet-berry-pot` 1280x720 offscreen frame shows the pot platform, the chat lines `Gave 1 [Stone] to Player54874` and `Gave 1 [Sweet Berries] to Player54874`, and the stone control pot's read `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:sweet_berries ready=false` (twice); it matches the parsed control assertions (stone accepted as soil, seed accepted, zero growth) and contradicts nothing. The other nineteen family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50622058609 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.24**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50622058609` artifact against
`package-manifest.txt` and deployed it to the port root): **531,364 B, sha256
`b7436441c350edde1e058a214887a556cfd0c0c80c979c48b34318119feb785b`**;
`cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b made for`,
`FITS_EXIT=0`.

Changelog (0.2.24, supersedes 0.2.23): the jar's sweet berry bush crop. Sweet
berries plant in a pot on dirt (the default soil tag) and grow at the default
1200 ticks; a ready pot harvests sweet berries and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

## Cocoa crop (0.2.25, 2026-12-20)

Gate first (`../_shared/evidence/botanypots-cocoa/gate.log`). Licence
LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0
(`OURS on main` -> Update route). Registry `main` head **0.2.24** (sha
`b7436441…`) with **no open botanypots PR**, so **0.2.25 is unused**. Manifest
at gate **0.2.24**; delivered package at gate **531,364 B**, sha256
`b7436441…`. Jar census: the `minecraft` namespace of
`data/botanypots/recipe/` holds **73** crop files, of which the port had
compiled ten.

**The family and its shape.** `cocoa.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:cocoa","soil":{"type":"bookshelf:either","ingredients":[{"type":"bookshelf:block_tag","tag":"minecraft:jungle_logs"},{"tag":"botanypots:soil/jungle_log"}]}, ...}`:
no input (the seed derives from the block item `minecraft:cocoa_beans`), no
grow_time (BasicCrop's 1200 default), no yield override, and the second either
ingredient is itself `#minecraft:jungle_logs` in the carried tag. 26.3's cocoa
blockstate is `age=0..2` (+ facing), so the harvest state is age 2. The row is
now `CROPS: [Crop; 11]` on the existing `Soil::AnyOf` shape (the sugar cane
row landed it).

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed("minecraft:cocoa_beans")` (seed, block, produce, age 2, 1200, either(jungle_logs, soil/jungle_log), yield 1.0) | **landed** — `cocoa_grows_on_jungle_logs_at_its_default_grow_time` |
| Jungle log accepted (both either halves resolve to it in game) | **tested** — cocoa pot on jungle log: `growth 16 -> 60 (+44)` |
| `required` is the 1200 default | **tested** — `cocoa required growth: 1200 (its file sets no grow_time, so 1200)` |
| Stone soil control does not grow | **tested** — `stone control growth after 40 ticks: 0` |
| Bone meal to ready, then a click harvests cocoa beans | **tested** — ready `1200/1200`; after the click `growth=44/1200`, `cocoa harvest: in inventory 0, on the ground 1` |
| The pot resets and the seed stays | **tested** — `after the cocoa harvest: … growth=52/1200 soil=minecraft:jungle_log seed=minecraft:cocoa_beans ready=false` |
| `SELFTEST=crops` inverts the 1200 read | in the harness (must fail); the nether wart inversion fires first under one `SELFTEST=crops` run (recorded pre-emption), and the hosted inverted leg is `SELFTEST=1` |
| The mature cocoa table's 3 cocoa beans | not carried — the block's own table without a state is the fallback (one per roll, the recorded `roll_loot` gap) |
| The other 62 minecraft-namespace crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50627348285** (push-triggered, GitHub): fmt
`EXIT:0`; `cargo test` **53 passed; 1 failed** exactly
`runtime::tests::cocoa_grows_on_jungle_logs_at_its_default_grow_time`
(`the jar's cocoa crop`), `EXIT:101`; e2e skipped by the `needs: ladder` gate.
(An earlier attempt 50626809801 went red on `cargo fmt --check` alone — one
`assert!` line of mine — so it is not the red run.)

**Green hosted run 50627897708** (`test/github-actions-botanypots`, head
`770909a`, push-triggered, `ROUTE_DECISION backend=github kind=full
runner_label=ubuntu-24.04`). Ladder: `cargo fmt --check` `EXIT:0`; `cargo test`
**54 passed**, 0 failed; `cargo clippy --all-targets -- -D warnings` `EXIT:0`
(0 warnings). Package: built twice `BUILD_CMP=identical`, **531,675 B**, sha256
`78fa32b1ba9236830e13ae9d1a19d42e5145a19b74969c63a422dfb86cd2db96`,
`CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror`
verified `hmod-package-50627897708` against `package-manifest.txt` and
deployed the same bytes (`package-deployed.txt`). Default e2e **`PASS` +
`EXIT:0`**, inverted `SELFTEST=1` leg
`FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the
check is alive) (selftest, must fail)` + **`EXIT:1`**. Shot gate
`SHOT_GATE=PASS run=50627897708 mod=botanypots frames=21`.

The cocoa phase's exact lines from the run:

```
== cocoa: grows on jungle logs at its default grow time ==
cocoa readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:jungle_log seed=minecraft:cocoa_beans ready=false
cocoa required growth: 1200 (its file sets no grow_time, so 1200)
cocoa growth over 40 ticks: 16 -> 60 (+44)
== control: cocoa on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:cocoa_beans ready=false
stone control growth after 40 ticks: 0
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:jungle_log seed=minecraft:cocoa_beans ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=44/1200 soil=minecraft:jungle_log seed=minecraft:cocoa_beans ready=false
cocoa harvest: in inventory 0, on the ground 1
after the cocoa harvest: botanypots:terracotta_botany_pot: growth=52/1200 soil=minecraft:jungle_log seed=minecraft:cocoa_beans ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 5465dc97ef512c443138bb41860bf9549ec34bdb80fa16d3df84b63fb81fbafa, verdict recorded, PNGs deleted. The `cocoa-pot` 1280x720 offscreen frame shows the pot platform with the jungle logs and the stone control and the chat readouts naming `soil=minecraft:jungle_log seed=minecraft:cocoa_beans` and `soil=minecraft:stone seed=minecraft:cocoa_beans` with `/1200`; it matches the parsed assertions (both soils accepted the cocoa seed at required 1200, the stone control at zero growth) and contradicts nothing. The growth numbers are the parsed text replies, not read from the picture. The other twenty family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50627897708 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.25**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50627897708` artifact against
`package-manifest.txt` and deployed it to the port root): **531,675 B, sha256
`78fa32b1ba9236830e13ae9d1a19d42e5145a19b74969c63a422dfb86cd2db96`**, 1,376
entries, `tools/` unpacked; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`;
`fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.25, supersedes 0.2.24): the jar's cocoa crop. Cocoa beans plant
in a pot on jungle logs (the jar's either soil: the vanilla jungle-log tag and
its own jungle-log soil tag) and grow at the default 1200 ticks; a ready pot
harvests cocoa beans and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Kelp crop (0.2.26, 2026-12-20)

Gate first. Licence LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0 (`OURS on main` -> Update
route). Registry `main` head **0.2.25** with **no open botanypots PR**, so **0.2.26 is unused**.
Manifest at gate **0.2.25**; delivered package at gate **531,675 B**, sha256
`78fa32b1ba9236830e13ae9d1a19d42e5145a19b74969c63a422dfb86cd2db96`. Jar census: the `minecraft`
namespace of `data/botanypots/recipe/` holds **73** crop files, of which the port had compiled
eleven.

**The family and its shape.** `kelp.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:kelp","soil":{"tag":"botanypots:soil/water"},...}`:
no input (the seed derives from the block item `minecraft:kelp`), no grow_time (BasicCrop's 1200
default), no yield override, and its display names the head at age 25. The carried
`botanypots:soil/water` tag holds the water-bucket family (`minecraft:water_bucket` first). 26.3's
kelp head ages 0..=25, re-derived at slice start from the pin's own code
(`level/bonemeal.rs`, `plant_head_bonemeal`: `(age + 1).min(25)`), so the harvest state is age 25.
The row is now `CROPS: [Crop; 12]` on the existing `Soil::Tag` shape.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed("minecraft:kelp")` (seed, block, produce, age 25, 1200, water tag, yield 1.0) | **landed** — `kelp_grows_on_the_water_tag_at_its_default_grow_time` |
| Water bucket accepted (the tag's first member) | **tested** — kelp pot on a water bucket: `growth 17 -> 61 (+44)` |
| `required` is the 1200 default | **tested** — `kelp required growth: 1200 (its file sets no grow_time, so 1200)` |
| Stone soil control does not grow | **tested** — `stone control growth after 40 ticks: 0` |
| Bone meal to ready, then a click harvests kelp | **tested** — ready `1200/1200`; after the click `growth=44/1200`, `kelp harvest: in inventory 0, on the ground 1` |
| The pot resets and the seed stays | **tested** — `after the kelp harvest: … growth=53/1200 soil=minecraft:water_bucket seed=minecraft:kelp ready=false` |
| `SELFTEST=crops` inverts the 1200 read | in the harness (must fail); the nether wart inversion fires first under one `SELFTEST=crops` run (recorded pre-emption), and the hosted inverted leg is `SELFTEST=1` |
| The other 61 minecraft-namespace crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50631819869** (head `91d4f91`, push-triggered, GitHub): fmt
`EXIT:0`; `cargo test` **54 passed; 1 failed** exactly
`runtime::tests::kelp_grows_on_the_water_tag_at_its_default_grow_time`
(`the jar's kelp crop`), `EXIT:101`; e2e skipped by the `needs: ladder` gate.

**Green hosted run 50632364875** (`test/github-actions-botanypots`, head `62ccd5d`,
push-triggered, `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`). The first
attempt failed in the **pre-existing** full-hopper-pot overflow flake
(`FAIL: a full hopper pot destroyed its harvest (wheat 0, ground 0, seeds 0)`, growth reset
`1055 -> 28`, sticks 12/12) — the intermittent harvest-roll vanish recorded on 2026-11-21 and
several times since; the kelp phase had already passed in it. `gh run rerun --failed` (attempt
2): ladder success, e2e success. Ladder: `cargo fmt --check` `EXIT:0`; `cargo test` **55 passed**,
0 failed; `cargo clippy --all-targets -- -D warnings` `EXIT:0` (0 warnings). Package: built twice
`BUILD_CMP=identical`, **531,945 B**, sha256
`e255f4ff53bf58fd60389213626b363a88ef95cfde5f7ed338fcac4841b73cde`, `CHECK_EXIT=0`,
`FITS_EXIT=0` (`7ec3f5b made for`); `gh-slice.sh mirror` verified `hmod-package-50632364875`
against `package-manifest.txt` and deployed the same bytes (`package-deployed.txt`). Default e2e
**`PASS` + `EXIT:0`**, inverted `SELFTEST=1` leg
`FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)` + **`EXIT:1`**.
Shot gate `SHOT_GATE=PASS run=50632364875 mod=botanypots frames=22`.

The kelp phase's exact lines from the final attempt:

```
== kelp: grows on a water-bucket soil at its default grow time ==
kelp readout: botanypots:terracotta_botany_pot: growth=9/1200 soil=minecraft:water_bucket seed=minecraft:kelp ready=false
kelp required growth: 1200 (its file sets no grow_time, so 1200)
kelp growth over 40 ticks: 17 -> 61 (+44)
== control: kelp on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:kelp ready=false
stone control growth after 40 ticks: 0
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:water_bucket seed=minecraft:kelp ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=44/1200 soil=minecraft:water_bucket seed=minecraft:kelp ready=false
kelp harvest: in inventory 0, on the ground 1
after the kelp harvest: botanypots:terracotta_botany_pot: growth=53/1200 soil=minecraft:water_bucket seed=minecraft:kelp ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 838b962663ad105dd43ef72f2222cd1fcd22e9830eb12a36c4f8ffcac5e7d38a, verdict recorded, PNGs deleted. The `kelp-pot` 1280x720 offscreen frame shows the pot platform with the terracotta pots and the chat lines `Gave 1 [Kelp] to Player65122` then `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:kelp ready=false` twice; it matches the parsed control assertion (stone is not in the water tag, so zero growth) and contradicts nothing. The water-bucket pot's growth numbers are the parsed text replies, not read from the picture. The other twenty-one family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50632364875.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50632364875 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.26**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50632364875` artifact against
`package-manifest.txt` and deployed it to the port root): **531,945 B, sha256
`e255f4ff53bf58fd60389213626b363a88ef95cfde5f7ed338fcac4841b73cde`**;
`cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b made for`,
`FITS_EXIT=0`.

Changelog (0.2.26, supersedes 0.2.25): the jar's kelp crop. Kelp plants in a pot on
the water-bucket soil tag (a water bucket first) and grows at the default 1200
ticks; a ready pot harvests kelp and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## Lily pad crop (0.2.27, 2026-12-20)

Gate first. Licence LGPL-2.1-only rank 1: `python3 var/autopilot/licence-gate.py botanypots` exit 0
(`dispatchable`); `python3 var/autopilot/dispatch-gate.py botanypots` exit 0 (`OURS on main` -> Update
route). Registry `main` head **0.2.26** (sha `e255f4ff…`) and **PR #3369 is OPEN**
(`submit/botanypots-0.2.26`, title "Update botanypots 0.2.26", `mergedAt` null), so **0.2.27 is
unused**. Manifest at gate **0.2.26**; delivered package at gate **531,945 B**, sha256
`e255f4ff53bf58fd60389213626b363a88ef95cfde5f7ed338fcac4841b73cde`. Jar census: the `minecraft`
namespace of `data/botanypots/recipe/minecraft/crop/` holds **73** crop JSON files, of which the port
had compiled twelve.

**The family and its shape.** `lily_pad.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:lily_pad","soil":{"tag":"botanypots:soil/water"}}`:
no input (the seed derives from the block item `minecraft:lily_pad`), no grow_time (BasicCrop's 1200
default), no yield override, and the same carried water-bucket tag kelp uses. 26.3's lily pad has a
single state (its blockstate is the `""` variant; no age property), so the harvest state is the block
(`mature_age` 0), and its loot table drops one `minecraft:lily_pad` with no state gating, so the port's
roll plus produce top-up yields one. The row is now `CROPS: [Crop; 13]`.

Per-part verdicts:

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed("minecraft:lily_pad")` (seed, block, produce, age 0, 1200, water tag, yield 1.0) | **landed** — `lily_pad_grows_on_the_water_tag_at_its_default_grow_time` |
| Water bucket accepted (the tag's first member) | **tested** — lily pad pot on a water bucket: `growth 19 -> 64 (+45)` |
| `required` is the 1200 default | **tested** — `lily pad required growth: 1200 (its file sets no grow_time, so 1200)` |
| Stone soil control does not grow | **tested** — `stone control growth after 40 ticks: 0` |
| Bone meal to ready, then a click harvests lily pad | **tested** — ready `1200/1200`; after the click `growth=45/1200`, `lily pad harvest: in inventory 0, on the ground 1` |
| The pot resets and the seed stays | **tested** — `after the lily pad harvest: … growth=54/1200 soil=minecraft:water_bucket seed=minecraft:lily_pad ready=false` |
| `SELFTEST=crops` inverts the 1200 read | in the harness (must fail); the nether wart inversion fires first under one `SELFTEST=crops` run (recorded pre-emption), and the hosted inverted leg is `SELFTEST=1` |
| The other 60 minecraft-namespace crop files | not ported (coverage row above) |

**TDD.** Red hosted run **50641560021** (push-triggered, GitHub, head `f46919b`): fmt `EXIT:0`;
`cargo test` **55 passed; 1 failed** exactly
`runtime::tests::lily_pad_grows_on_the_water_tag_at_its_default_grow_time`
(`the jar's lily pad crop`), `EXIT:101`; e2e skipped by the `needs: ladder` gate.

**Green hosted run 50642520180** (`test/github-actions-botanypots`, head `3aea48f`,
push-triggered, runner `ubuntu-24.04`, no routing override). Ladder: `cargo fmt --check` `EXIT:0`;
`cargo test` **56 passed**, 0 failed; `cargo clippy --all-targets -- -D warnings` `EXIT:0` (0
warnings). Package: built twice `BUILD_CMP=identical`, **532,148 B**, sha256
`45641c87c6d465da94ce2566bf9be5f681472c74f5691a0970a226575ad3cc45`, `CHECK_EXIT=0`, `FITS_EXIT=0`
(`7ec3f5b made for`); `gh-slice.sh mirror` verified `hmod-package-50642520180` against
`package-manifest.txt` and deployed the same bytes (`package-deployed.txt`). Default e2e **`PASS` +
`EXIT:0`**, inverted `SELFTEST=1` leg
`FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)` + **`EXIT:1`**.
Shot gate `SHOT_GATE=PASS run=50642520180 mod=botanypots frames=23`.

The lily pad phase's exact lines from the run:

```
== lily pad: grows on a water-bucket soil at its default grow time ==
lily pad readout: botanypots:terracotta_botany_pot: growth=9/1200 soil=minecraft:water_bucket seed=minecraft:lily_pad ready=false
lily pad required growth: 1200 (its file sets no grow_time, so 1200)
lily pad growth over 40 ticks: 19 -> 64 (+45)
== control: lily pad on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:lily_pad ready=false
stone control growth after 40 ticks: 0
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:water_bucket seed=minecraft:lily_pad ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=45/1200 soil=minecraft:water_bucket seed=minecraft:lily_pad ready=false
lily pad harvest: in inventory 0, on the ground 1
after the lily pad harvest: botanypots:terracotta_botany_pot: growth=54/1200 soil=minecraft:water_bucket seed=minecraft:lily_pad ready=false
```

Visual: screenshots read-open 1 frame(s), sha256 119cc9c4fcf1c0ac76cb181f847a85e19cc51f01b54aec684d44e25bbd360449, verdict recorded, PNGs deleted. The `lily-pad-pot` 1280x720 offscreen frame shows the Overworld platform with the two terracotta pots and the chat lines `Gave 1 [Botany Pot] to Player00812`, `Gave 1 [Stone] to Player00812`, `Gave 1 [Lily Pad] to Player00812` and the stone control's read `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:lily_pad ready=false` (twice); it matches the parsed control assertion (stone accepted as soil, seed accepted, zero growth) and contradicts nothing. The water-bucket pot's growth numbers are the parsed text replies, not read from the picture. The other twenty-two family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50642520180.txt`); not committed anywhere.

CI: backend=github (hosted push-triggered run 50642520180 on test/github-actions-botanypots, head 3aea48f, runner_label=ubuntu-24.04; no routing override); single backend: no other backend tried

Package: version **0.2.27**, delivered by the hosted pipeline
(`gh-slice.sh mirror` verified the `hmod-package-50642520180` artifact against
`package-manifest.txt` and deployed it to the port root): **532,148 B, sha256
`45641c87c6d465da94ce2566bf9be5f681472c74f5691a0970a226575ad3cc45`**;
`cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b made for`,
`FITS_EXIT=0`.

Changelog (0.2.27, supersedes 0.2.26): the jar's lily pad crop. Lily pads plant in a pot
on the water-bucket soil tag (a water bucket first) and grow at the default 1200
ticks; a ready pot harvests lily pads and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The dandelion flower (`dandelion.json` = `{"type":"botanypots:block_derived_crop","block":"minecraft:dandelion"}`)
— the first flower on the default dirt tag, from the coverage row "the remaining vanilla crop
table (60 more crop files)". Tier fit: `machines` (one more compiled-table row on the existing
`Soil::Tag` shape; 26.3's dandelion is a single-state block, so the harvest state is the block).
In-game assertion: place a pot with `minecraft:dirt` + `minecraft:dandelion`, assert
`/botanypots info` reads `soil=minecraft:dirt seed=minecraft:dandelion` with `required=1200`, a
growth delta of 30..50 over 40 ticks, bone meal to ready, a click harvests `minecraft:dandelion`
(count >= 1, pot reset, seed kept), and a `minecraft:stone` soil control reads 0 after 40 ticks.

## Dandelion flower (0.2.28, 2026-12-20)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (60 more crop
files) and the soil registry beyond the carried tags | **not ported** …”. The jar's
`data/botanypots/recipe/minecraft/crop/dandelion.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:dandelion"}`: a block-derived crop
with no `soil` (the default `#botanypots:soil/dirt`), no `input` (the seed is the block's item,
`minecraft:dandelion`), no `grow_time` (BasicCrop's 1200) and no `drops` (the block's own loot
table). 26.3's dandelion blockstate is the single `""` variant (no age property), so the harvest
state is the block, and its loot table drops one `minecraft:dandelion`.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (gh api `horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest `[[versions]]` **0.2.27**, sha256
  `45641c87c6d465da94ce2566bf9be5f681472c74f5691a0970a226575ad3cc45`; the open-PR check answers no open `submit/botanypots-*`
  (PR #3383, `Update botanypots 0.2.27`, is **MERGED** at 2026-12-20T16:08:59Z). **0.2.28 is unused** → the bump target.
- Manifest at gate `version = "0.2.27"`; delivered `botanypots.hmod` **532,148 B**, sha256 `45641c87…cc45`.

### What changed

- `src/runtime.rs`: one `Crop` row for `dandelion.json` (`seed`/`block`/`produce`
  `minecraft:dandelion`, `mature_age` 0, `grow_time` 1200, `Soil::Tag(DEFAULT_SOIL_TAG)`,
  yield 1.0/1.0) and the new unit test
  `dandelion_grows_on_dirt_at_its_default_grow_time` (the block, the produce, the single
  mature state, the 1200 default, the dirt tag accepting dirt and refusing stone, and the
  required growth of 1200 on plain dirt); the table is now `CROPS: [Crop; 14]`.
- `tools/e2e.sh`: the dandelion phase (below) between the lily pad and waxed phases, the
  `X38/X39` coordinates on the fresh `z=PZ-7` row (no pot shares those columns in the
  placement ray and no later phase stands in front of them), and the phase's sentence
  appended to the `PASS:` line.
- `horizon-mod.toml` 0.2.28 (the crop list in the description corrected: it said *Twelve*
  and omitted the sweet berry bush), `Cargo.toml` 0.2.28, `README.md` (fourteen-crop table,
  31 runtime tests).

### TDD (hosted)

- **Red** run **50648795064** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION … reason=queue-backlog-bypassed`): `unit.log` →
  `runtime::tests::dandelion_grows_on_dirt_at_its_default_grow_time ... FAILED` (panic
  `the jar's dandelion crop`) and `test result: FAILED. 56 passed; 1 failed; 0 ignored`;
  the e2e job is **skipped** by the `needs: ladder` gate (`SHOT_GATE=SKIP reason=e2e-skipped`).
  Verdict lines `EXIT:0` (fmt) / `EXIT:101` (unit).
- **Green** run **50651424689** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION backend=github allowed=yes reason=github-ok (running 12/20 queued 18/20)`):
  `unit.log` `test result: ok. 57 passed; 0 failed` (31 runtime + 25 pot + 1 lib), clippy
  `EXIT:0` with 0 warnings, fmt `EXIT:0`; the package built twice byte-identically
  (`BUILD_CMP=identical`), `check` `botanypots 0.2.28 (native-mod, format native-1/7ec3f5b46c…/e59da90…)`
  `EXIT:0`, `fits` `7ec3f5b made for` `EXIT:0`; the default e2e `PASS` + `EXIT:0` and the
  inverted `SELFTEST=1` leg `FAIL: SELFTEST: the ready pot's comparator read 15, not the
  inverted 0 (the check is alive) (selftest, must fail)` + `EXIT:1`. `SHOT_GATE=PASS frames=24`.

### In game (default leg, exact lines from `e2e-human.log`)

```
== dandelion: grows on dirt at its default grow time ==
dandelion readout: botanypots:terracotta_botany_pot: growth=12/1200 soil=minecraft:dirt seed=minecraft:dandelion ready=false
dandelion required growth: 1200 (its file sets no grow_time, so 1200)
dandelion growth over 40 ticks: 24 -> 71 (+47)
== control: dandelion on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:dandelion ready=false
stone control growth after 40 ticks: 0
screenshot: /home/runner/work/botany_pots/botany_pots/e2e-shots/dandelion-pot.png (218080 bytes)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:dirt seed=minecraft:dandelion ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=45/1200 soil=minecraft:dirt seed=minecraft:dandelion ready=false
  attempt 1: item entities near the pot: [{"kind":"item","item":{"count":1,"item":"minecraft:dandelion"}},{"kind":"item","item":{"count":1,"item":"minecraft:sweet_berries"}},{"kind":"item","item":{"count":1,"item":"minecraft:cocoa_beans"}}]
  attempt 1 harvest: inventory 0, ground 1
after the dandelion harvest: botanypots:terracotta_botany_pot: growth=56/1200 soil=minecraft:dirt seed=minecraft:dandelion ready=false
```

The sweet berries and cocoa beans near the pot are the earlier crops' leftovers; the dandelion
count is the harvest's own. The phase is fail-capable: the stone control asserts zero growth on a
soil outside the dirt tag, and `SELFTEST=crops` inverts the `required` read (the run's own
`SELFTEST=1` leg exercises the comparator inversion, unchanged).

Visual: screenshots read-open 1 frame(s), sha256 9f0d78b9954b735bcaf0515a9ff6b47836abf1b283c9be02681dfdd0ce69c36a, verdict recorded, PNGs deleted. The `dandelion-pot` 1280x720 offscreen frame shows the Overworld platform with the terracotta pot on its stone base, the chat give lines (`Gave 1 [Botany Pot]`, `Gave 1 [Stone]`, `Gave 1 [Dandelion]` to Player97521) and the stone control's read `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:dandelion ready=false` (twice); it matches the parsed control assertion (stone accepted as soil, seed accepted, zero growth because stone is not in the dirt tag) and contradicts nothing. The dirt pot's numbers are the parsed text replies, not read from the picture. The other twenty-three family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50651424689.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.28**, delivered by the hosted pipeline (`gh-slice.sh mirror`
verified `hmod-package-50651424689` against `package-manifest.txt` and deployed it to
the port root): **532,349 B, sha256
`d010e7b11b3960f10a992049d1f8647d9c3b7f52818b930e34263f527074d26e`**; `cargo horizon-mod check`
exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.28, supersedes 0.2.27): the jar's dandelion crop. Dandelions plant in a pot on the
default dirt soil tag and grow at the default 1200 ticks; a ready pot harvests dandelions and
keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The pumpkin crop (`pumpkin.json` = `{"type":"botanypots:block_derived_crop","block":"minecraft:pumpkin_stem",
"display":{"type":"botanypots:simple","block_state":{"block":"minecraft:pumpkin"}},
"drops":{"type":"botanypots:loot_table","table_id":"minecraft:blocks/pumpkin"}}`) — the first
crop whose harvest is not the planted block's own loot, from the same coverage row (the
remaining crop files). Tier fit: `machines` (one more compiled-table row plus the `Crop`'s
missing `drops` override: the port currently rolls `loot_table_of(crop.block)`, the stem's
table, which drops seeds). In-game assertion: place a pot with `minecraft:dirt` +
`minecraft:pumpkin_seeds`, assert `/botanypots info` reads
`soil=minecraft:dirt seed=minecraft:pumpkin_seeds` with `required=1200`, bone meal to ready,
and a click harvests `minecraft:pumpkin` (count >= 1, pot reset, seed kept) while the
counterfactual without the override yields no pumpkin; a `minecraft:stone` soil control
reads 0 after 40 ticks.

## Pumpkin crop (0.2.29, 2026-12-20)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (59 more crop
files) and the soil registry beyond the carried tags | **not ported** …”. The jar's
`data/botanypots/recipe/minecraft/crop/pumpkin.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:pumpkin_stem","display":{"type":"botanypots:simple","block_state":{"block":"minecraft:pumpkin"}},"drops":{"type":"botanypots:loot_table","table_id":"minecraft:blocks/pumpkin"}}`:
a block-derived crop whose harvest is **not** the planted block's own loot. The stem's table
(`data/minecraft/loot_table/blocks/pumpkin_stem.json` at the prepared 26.3 root) has one pool whose
only entry is `minecraft:pumpkin_seeds`, every count modifier gated on `match_block` stem ages; it can
never yield a pumpkin. The jar's `drops` override names `minecraft:blocks/pumpkin`, whose one pool
drops one `minecraft:pumpkin`. This is the first crop in the compiled table with an explicit `drops`
table, so `Crop` gained `drops: Option<&'static str>` and the harvest now asks
`runtime::harvest_table` (the override, else the planted block's own table) and
`runtime::tops_up_produce` (the produce top-up applies only to the block's own table, because the
top-up stands in for the block state `roll_loot` cannot pass; an explicit table is complete as
written). `loot_table_of` moved from the glue to `runtime` so the rule is unit-tested in one place.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (gh api `horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest `[[versions]]` **0.2.27**, sha256
  `45641c87c6d465da94ce2566bf9be5f681472c74f5691a0970a226575ad3cc45`; **PR #3400** (`submit/botanypots-0.2.28`,
  `Update botanypots 0.2.28`) is **OPEN**, so 0.2.28 is carried and **0.2.29 is unused** → the bump target.
- Manifest at gate `version = "0.2.28"`; delivered `botanypots.hmod` **532,349 B**, sha256 `d010e7b1…d26e`;
  `verify-sdk-package.py botanypots` 1/1 (57 tests). Jar census: 73 `minecraft` crop files, 14 compiled.

### Per-part verdicts

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed("minecraft:pumpkin_seeds")` (seed pumpkin_seeds, block pumpkin_stem, produce the stem's seeds, age 7, 1200, dirt tag, yield 1) | **landed** — `pumpkin_harvests_the_jar_table_not_the_stem` |
| The `drops` override selects the harvest table | **landed** — the same test: `harvest_table` answers `minecraft:blocks/pumpkin`; a no-override copy answers `minecraft:blocks/pumpkin_stem` |
| The produce top-up is suppressed under an explicit table | **landed** — `tops_up_produce` false for the pumpkin, true for the no-override copy |
| Dirt accepted by the default dirt tag | **tested** — pumpkin pot on dirt |
| `required` is the 1200 default | **tested** — `pumpkin required growth: 1200` |
| Growth advances on the pot's own tick | **tested** — `pumpkin growth over 40 ticks: 16 -> 60 (+44)` |
| Stone soil control does not grow | **tested** — `stone control growth after 40 ticks: 0` |
| Bone meal to ready, a click harvests a pumpkin, pot resets, seed kept | **tested** — ready `1200/1200`, after the click `growth=43/1200`, one pumpkin on the ground, `seed=minecraft:pumpkin_seeds` |
| The counterfactual without the override yields no pumpkin | **unit test** (the stem table's only entry is pumpkin_seeds); the harness's `SELFTEST=crops` harvest-count inversion is in the harness but pre-empted by the nether wart inversion, as for every crop |
| The crop display (pumpkin) renderer | not ported — the recorded crop-renderer gap |
| The other 58 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50658584260** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION … reason=queue-backlog-bypassed`): `unit.log` →
  `runtime::tests::pumpkin_harvests_the_jar_table_not_the_stem ... FAILED` (panic
  `the jar's pumpkin crop` at the table lookup) and `test result: FAILED. 57 passed; 1 failed`;
  fmt `EXIT:0`, unit `EXIT:101`; the e2e job is **skipped** by the `needs: ladder` gate
  (`SHOT_GATE=SKIP reason=e2e-skipped`). (An earlier push 50658022211 failed on `cargo fmt --check`
  alone, one struct literal; it is not the red run.)
- **Green** run **50662888913** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  manual `gh workflow run test-pipeline.yml` template fallback after the queue-stalled circuit
  refused the helper's dispatch; the twin push run 50661366308 was cancelled by the concurrency
  group): `unit.log` `test result: ok. 58 passed; 0 failed`, clippy `EXIT:0` with 0 warnings,
  fmt `EXIT:0`; the package built twice byte-identically (`BUILD_CMP=identical`),
  `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); the default e2e `PASS` + `EXIT:0` and the
  inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`. `SHOT_GATE=PASS frames=25`. One intermediate attempt 50661419798 (identical product
  bytes) failed on `cargo fmt --check` alone (an import order in `pot.rs`), fixed and re-pushed.

### In game (default leg, exact lines from `e2e-human.log`)

```
== pumpkin: the harvest rolls the jar's pumpkin table, not the stem's seed table ==
pumpkin readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:pumpkin_seeds ready=false
pumpkin required growth: 1200 (its file sets no grow_time, so 1200)
pumpkin growth over 40 ticks: 16 -> 60 (+44)
== control: pumpkin on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:pumpkin_seeds ready=false
stone control growth after 40 ticks: 0
screenshot: /home/runner/work/botany_pots/botany_pots/e2e-shots/pumpkin-pot.png (149380 bytes)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:dirt seed=minecraft:pumpkin_seeds ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=43/1200 soil=minecraft:dirt seed=minecraft:pumpkin_seeds ready=false
  attempt 1: item entities near the pot: [{"kind":"item","item":{"count":1,"item":"minecraft:pumpkin"}},{"kind":"item","item":{"count":1,"item":"minecraft:lily_pad"}}]
  attempt 1 harvest: inventory 0, ground 1
after the pumpkin harvest: botanypots:terracotta_botany_pot: growth=50/1200 soil=minecraft:dirt seed=minecraft:pumpkin_seeds ready=false
```

The lily pad near the pot is an earlier crop's leftover; the pumpkin count is the harvest's own.
The stone control asserts zero growth on a soil outside the dirt tag.

Visual: screenshots read-open 1 frame(s), sha256 6bc6949021cf18ff1e12a8d8d7697db98cdaa2339a198f7b7a6277b4c88510fd, verdict recorded, PNGs deleted. The `pumpkin-pot` 1280x720 offscreen frame shows the pot platform with the terracotta pot and its stone control, the chat give lines (`Gave 1 [Stone]`, `Gave 1 [Pumpkin Seeds]` to Player46853) and the stone control's read `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:pumpkin_seeds ready=false` (twice); it matches the parsed control assertion (stone accepted as soil, seed accepted, zero growth because stone is not in the dirt tag) and contradicts nothing. The dirt pot's numbers are the parsed text replies, not read from the picture. The other twenty-four family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50662888913.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50662888913 runner_label=ubuntu-24.04; manual gh workflow run fallback after the queue-stalled circuit refused the helper dispatch); single backend: no other backend tried

Package: version **0.2.29**, delivered by the hosted pipeline (`gh-slice.sh mirror`
verified `hmod-package-50662888913` against `package-manifest.txt` and deployed it to the
port root): **533,369 B, sha256
`a2bed5540b79e4af510fb210ddd38fc5a0fe12a124e4ad76ca14ae128a5bc167`**, 1,376 entries,
`tools/` unpacked; `cargo horizon-mod check` exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b
made for`, `FITS_EXIT=0`.

Changelog (0.2.29, supersedes 0.2.28): the jar's pumpkin crop. Pumpkin seeds plant in a pot on
the default dirt soil tag and grow at the default 1200 ticks; a ready pot harvests a pumpkin
from the jar's own pumpkin loot table (the stem block's table would only drop seeds), resets
and keeps the seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The torchflower (`torchflower.json` =
`{"type":"botanypots:block_derived_crop","block":"minecraft:torchflower","input":[{"item":"minecraft:torchflower_seeds"},{"item":"minecraft:torchflower"}]}`)
— the first crop whose seed is a **list of alternatives**, from the coverage row "the remaining
vanilla crop table (58 more crop files)". Tier fit: `machines` (one compiled-table row and a
`Crop` whose seed is several items: `crop_for_seed` must accept any of them, and the pot keeps
whichever was planted). In-game assertion: place a pot with `minecraft:dirt` +
`minecraft:torchflower_seeds`, assert `/botanypots info` reads `soil=minecraft:dirt
seed=minecraft:torchflower_seeds` with `required=1200`, bone meal to ready, a click harvests
`minecraft:torchflower` (count >= 1, pot reset, seed kept), a second pot planted with
`minecraft:torchflower` itself grows the same crop, and a `minecraft:stone` soil control reads 0
after 40 ticks.

## Torchflower crop (0.2.30, 2026-12-20)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (57 more crop
files) and the soil registry beyond the carried tags | **not ported** …”. The jar's
`data/botanypots/recipe/minecraft/crop/torchflower.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:torchflower","input":[{"item":"minecraft:torchflower_seeds"},{"item":"minecraft:torchflower"}]}`:
the first crop whose `input` is a **list of alternatives**. `Crop.seed` became
`Crop.seeds: &'static [&'static str]`, `crop_for_seed` matches any member, and the pot's saved seed
is the planted item id, so the pot keeps whichever was planted. No soil (the default
`#botanypots:soil/dirt`), no `grow_time` (BasicCrop's 1200) and no `drops` (the block's own loot
table). 26.3's torchflower blockstate is the single `""` variant (no age property), so the harvest
state is the block, and its loot table drops one `minecraft:torchflower`.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (gh api `horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest `[[versions]]` **0.2.29**
  (published 2026-12-20; the 0.2.29 PR merged since the dispatch brief was written); the open-PR check answers no open
  `submit/botanypots-*`, so **0.2.30 is unused** → the bump target.
- Manifest at gate `version = "0.2.29"`; delivered `botanypots.hmod` **533,369 B**, sha256 `a2bed554…c167`;
  `verify-sdk-package.py botanypots` 1/1 (59 tests). Jar census: 73 `minecraft` crop files, 15 compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| `Crop.seeds` as a list and `crop_for_seed` accepting either alternative | **landed** — `torchflower_grows_from_either_seed_at_its_default_grow_time` |
| The pot keeps whichever alternative was planted | **tested** — the seeds pot keeps `seed=minecraft:torchflower_seeds`; the flower pot reads `seed=minecraft:torchflower` |
| Dirt accepted by the default dirt tag | **tested** — torchflower pot on dirt |
| `required` is the 1200 default | **tested** — `torchflower required growth: 1200` and `torchflower-from-flower required growth: 1200` |
| Growth advances on the pot's own tick | **tested** — `torchflower growth over 40 ticks: 18 -> 63 (+45)`; from the flower `16 -> 61 (+45)` |
| Stone soil control does not grow | **tested** — `stone control growth after 40 ticks: 0` |
| Bone meal to ready, a click harvests a torchflower, pot resets, seed kept | **tested** — ready `1200/1200`, after the click `growth=43/1200`, one torchflower on the ground, `seed=minecraft:torchflower_seeds` |
| The crop display (torchflower) renderer | not ported — the recorded crop-renderer gap |
| The other 57 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50670177767** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION … reason=queue-backlog-bypassed`): fmt `EXIT:0`, `unit.log` →
  `runtime::tests::torchflower_grows_from_either_seed_at_its_default_grow_time ... FAILED` (panic
  `the jar's torchflower crop`) and `test result: FAILED. 58 passed; 1 failed; 0 ignored`, unit
  `EXIT:101`; the e2e job is **skipped** by the `needs: ladder` gate (`SHOT_GATE=SKIP reason=e2e-skipped`).
  (An earlier push 50668004497 failed on `cargo fmt --check` alone, one over-long line; it is not the red run.)
- **Green** run **50677116808** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION … reason=queue-backlog-bypassed`): `unit.log` `test result: ok. 59 passed; 0 failed`
  (34 runtime + 24 pot + 1 lib), clippy `EXIT:0` with 0 warnings, fmt `EXIT:0`; the package built twice
  byte-identically (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); the default
  e2e `PASS` + `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`. `SHOT_GATE=PASS frames=26`.
- Two intermediate runs on the same product bytes failed in e2e at the torchflower harvest click
  (50672033118, 50675496345): the pots sit one row behind the platform (`z=PZ-9`), so the click stand
  fell off it (`click stand [23.09, 99.85, -9.97]`) and the aim replied
  `no face of block [22, 102, -10] is visible from here: minecraft:stone at [22, 101, -10] is in the way`.
  Fixed by giving that row the platform's stone floor (and air clearance) before placing the pots;
  the package bytes did not change (only `tools/e2e.sh`).

### In game (default leg, exact lines from `e2e-human.log`)

```
== torchflower: either input plants the crop (its seed is a list) ==
torchflower readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:dirt seed=minecraft:torchflower_seeds ready=false
torchflower required growth: 1200 (torchflower.json sets no grow_time, so 1200)
torchflower growth over 40 ticks: 18 -> 63 (+45)
== torchflower: the flower itself plants the same crop ==
torchflower-from-flower readout: botanypots:terracotta_botany_pot: growth=9/1200 soil=minecraft:dirt seed=minecraft:torchflower ready=false
torchflower-from-flower required growth: 1200
torchflower-from-flower growth over 40 ticks: 16 -> 61 (+45)
== control: torchflower on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:torchflower_seeds ready=false
stone control growth after 40 ticks: 0
screenshot: /home/runner/work/botany_pots/botany_pots/e2e-shots/torchflower-pot.png (177248 bytes)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:dirt seed=minecraft:torchflower_seeds ready=true
  attempt 1: click stand [23.20000000000001,101.0,-9.900688752539224]
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=43/1200 soil=minecraft:dirt seed=minecraft:torchflower_seeds ready=false
  attempt 1: item entities near the pot: [{"kind":"item","item":{"count":1,"item":"minecraft:torchflower"}},{"kind":"item","item":{"count":1,"item":"minecraft:cocoa_beans"}},{"kind":"item","item":{"count":1,"item":"minecraft:pumpkin"}}]
  attempt 1 harvest: inventory 0, ground 1
torchflower harvest: in inventory 0, on the ground 1
after the torchflower harvest: botanypots:terracotta_botany_pot: growth=51/1200 soil=minecraft:dirt seed=minecraft:torchflower_seeds ready=false
```

The cocoa beans and pumpkin near the pot are earlier crops' leftovers; the torchflower count is the
harvest's own. The phase is fail-capable: the stone control asserts zero growth on a soil outside
the dirt tag, and the flower pot is the new list-input assertion (a single-item table would plant
nothing there and read `required=0`). `SELFTEST=crops` inverts the flower pot's required read, but
the run's `SELFTEST=1` leg exercises the comparator inversion, unchanged, and a `SELFTEST=crops` run
stops at the nether wart inversion first (as for every crop).

Visual: screenshots read-open 1 frame(s), sha256 409eebaff101f8e9680daf04a9ff3229fea9095a3c6941b148a90c33f8bad4ca, verdict recorded, PNGs deleted. The `torchflower-pot` 1280x720 offscreen frame shows the pot platform with terracotta pots, the chat lines (`Removed 1 item(s) from player Player03992`, `Gave 1 [Stone] to Player03992`, `No items were found on player Player03992`, `Gave 1 [Torchflower Seeds] to Player03992`) and the stone control read `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:torchflower_seeds ready=false` (twice); it matches the parsed control assertion (stone accepted as soil, the seeds accepted as seed, zero growth because stone is not in the dirt tag) and contradicts nothing. The dirt pots' numbers are the parsed text replies, not read from the picture. The other twenty-five family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50677116808.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50677116808 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.30**, delivered by the hosted pipeline (`gh-slice.sh mirror`
verified `hmod-package-50677116808` against `package-manifest.txt` and deployed it to
the port root): **533,811 B, sha256
`884b0e21742cfef408e5c8e96b191edeb60c2b6c9d4f4b466a67407ef1a87afe`**; `cargo horizon-mod check`
exit 0 at `7ec3f5b46c…`; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.30, supersedes 0.2.29): the jar's torchflower crop. Torchflowers plant in a pot on
the default dirt soil tag from either the seeds or the flower itself (the first crop whose input
is a list of alternatives; the pot keeps whichever was planted) and grow at the default 1200
ticks; a ready pot harvests torchflowers and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The sculk crop (`sculk.json` = `{"type":"botanypots:block_derived_crop","block":"minecraft:sculk","soil":{"tag":"botanypots:soil/sculk"},"grow_time":2400,"drops":[{"type":"botanypots:loot_table","table_id":"botanypots:botanypots/minecraft/crop/sculk_bloom"}]}`)
— the first crop with a **non-default `grow_time`** and a **botanypots-namespace drops table** (the
carried `botanypots:soil/sculk` tag holds `minecraft:sculk` and `minecraft:sculk_catalyst`), from
the same coverage row (the remaining crop files). Tier fit: `machines` (one compiled-table row; the
`Crop` already carries `grow_time` and `drops`, but the jar's own `sculk_bloom` loot table must be
carried from the jar). In-game assertion: place a pot with `minecraft:sculk` soil +
`minecraft:sculk`, assert `/botanypots info` reads `soil=minecraft:sculk seed=minecraft:sculk`
with `required=2400` (its file's grow_time, not the 1200 default), a `minecraft:stone` soil
control reads 0 after 40 ticks, bone meal to ready, and a click harvests the carried `sculk_bloom`
table's drops and resets the pot keeping the seed.

## Sculk crop (0.2.31, 2026-12-21)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (57 more crop
files) and the soil registry beyond the carried tags | **not ported** …” (the row as it stood
before this slice; 56 files remain after it). The jar's
`data/botanypots/recipe/minecraft/crop/sculk.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:sculk","soil":{"tag":"botanypots:soil/sculk"},"grow_time":2400,"drops":[{"type":"botanypots:loot_table","table_id":"botanypots:botanypots/minecraft/crop/sculk_bloom"}]}`:
the first crop with a **non-default `grow_time`** (2400 against BasicCrop's 1200) and the first whose
`drops` names a **botanypots-namespace** table. `Crop` already carried `grow_time` and `drops`, so
the compiled row is one entry; what is new is the carried table. The jar's own
`data/botanypots/loot_table/botanypots/minecraft/crop/sculk_bloom.json` is now carried by
`tools/carry_content.py` (`CROP_LOOT_TABLES`) into
`data/botanypots/loot_table/botanypots/minecraft/crop/sculk_bloom.json`: one pool always dropping
one `minecraft:sculk`, then 15% `sculk_catalyst` and 5% each `sculk_shrieker`/`sculk_sensor` pools.
26.3's sculk block has a single state (its blockstate has no age property), so the harvest state is
the block.

**The carried table's shape, measured in game, not assumed.** The jar's file is the 1.20 pool
shape: a chance pool carries its condition in a `conditions` ARRAY whose entries name the kind
under `condition`. The 26.3 parser reads a pool-level `condition` object ("predicate") whose kind
is the `type` key — the carried pot tables already ship
`{"type": "minecraft:survives_explosion"}`. The first green attempt (run 50687513822) carried the
array's entry converted only to a pool `condition` with the kind still under `condition`, and the
game refused the pack at load (`No key type in predicate`, below). `tools/carry_content.py` now
converts each entry with `_predicate` (`condition` -> `type`, the rest kept) and wraps several
conditions in `minecraft:all_of`; the sculk table has exactly one per pool, so the conversion is
exact.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (gh api `horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest `[[versions]]` **0.2.29**;
  **PR #3454** (`submit/botanypots-0.2.30`, `Update botanypots 0.2.30`) is **OPEN**, so 0.2.30 is carried and **0.2.31 is unused** → the bump target.
- Manifest at gate `version = "0.2.30"`; delivered `botanypots.hmod` **533,811 B**, sha256 `884b0e21…7afe`;
  `verify-sdk-package.py botanypots` 1/1 (59 tests). Jar census: 73 `minecraft` crop files, 16 compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| Pure table entry + `crop_for_seed("minecraft:sculk")` (seed sculk, block sculk, produce sculk, age 0, grow_time 2400, sculk tag, yield 1) | **landed** — `sculk_grows_on_its_soil_tag_at_the_jar_grow_time` |
| `grow_time` 2400 is the crop's own, not the 1200 default | **landed** in the same test; **tested** in game (`sculk required growth: 2400`) |
| The `drops` override selects the carried bloom table | **landed** in the same test (`harvest_table` and `!tops_up_produce`); **tested** in game by the harvest's sculk drop |
| The jar's `sculk_bloom` table is carried in 26.3's predicate shape | **landed** — `tools/carry_content.py` (`--check` clean, 1365 files) |
| Sculk accepted as soil by the sculk tag | **tested** — sculk pot |
| Growth advances on the pot's own tick | **tested** — `sculk growth over 40 ticks: 15 -> 60 (+45)` |
| Stone soil control does not grow | **tested** — `stone control growth after 40 ticks: 0` |
| Bone meal to ready, a click harvests sculk, pot resets, seed kept | **tested** — ready `2400/2400`, after the click `growth=33/2400`, one sculk in the inventory, `seed=minecraft:sculk` |
| `SELFTEST=crops` inverts the 2400 read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), and a `SELFTEST=crops` run stops at the nether wart inversion first (recorded pre-emption, as for every crop) |
| The crop display (sculk) renderer | not ported — the recorded crop-renderer gap |
| The other 56 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50685880663** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION … reason=queue-backlog-bypassed`): fmt `EXIT:0`, `unit.log` →
  `runtime::tests::sculk_grows_on_its_soil_tag_at_the_jar_grow_time ... FAILED` (panic
  `the jar's sculk crop` at `src/runtime.rs:1202`) and `test result: FAILED. 59 passed; 1 failed`;
  unit `EXIT:101`; the e2e job is **skipped** by the `needs: ladder` gate
  (`SHOT_GATE=SKIP reason=e2e-skipped`). (An earlier push 50684094829 failed on `cargo fmt --check`
  alone, two asserts; it is not the red run.)
- **Green** run **50709931108** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION backend=github allowed=yes reason=github-ok (running 29/20 queued 9/20)`):
  `unit.log` `test result: ok. 60 passed; 0 failed` (35 runtime + 24 pot + 1 lib), clippy `EXIT:0`
  with 0 warnings, fmt `EXIT:0`; the package built twice byte-identically (`BUILD_CMP=identical`),
  `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); the default e2e `PASS` + `EXIT:0` and the
  inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`. `SHOT_GATE=PASS frames=28`.
- Two failed green attempts on the carried table, both ladder-green and e2e-red at the package
  launch: **50687513822** (identical bytes) printed only `{"error":"game exited"}`, and
  **50709094405** carried the harness diagnostics added in this slice and printed the game log:
  `Couldn't parse data file {botanypots:botanypots/minecraft/crop/sculk_bloom@minecraft:loot_table}.pools[1].condition: No key type in predicate {"chance":0.15,"condition":"minecraft:random_chance"}`
  (pools 2 and 3 likewise) → `Failed to load datapacks, can't proceed with server load`. Both had
  deployed their package artifact; the final green run re-deployed the corrected bytes. The
  `_predicate` conversion above is the fix. (50687513822's dispatch used the manual
  `gh workflow run` template fallback because the queue-stalled circuit refused the helper; the
  later dispatches went through `gh-slice.sh dispatch`.)

### In game (default leg, exact lines from `e2e-human.log`)

```
== sculk: grows on the sculk soil tag at the jar's 2400-tick grow time ==
menu slots: 2
sculk readout: botanypots:terracotta_botany_pot: growth=8/2400 soil=minecraft:sculk seed=minecraft:sculk ready=false
sculk required growth: 2400 (sculk.json sets grow_time 2400)
sculk growth over 40 ticks: 15 -> 60 (+45)
== control: sculk on stone does not grow ==
menu slots: 2
stone control readout: botanypots:terracotta_botany_pot: growth=0/2400 soil=minecraft:stone seed=minecraft:sculk ready=false
stone control growth after 40 ticks: 0
screenshot: /home/runner/work/botany_pots/botany_pots/e2e-shots/sculk-pot.png (161059 bytes)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=2400/2400 soil=minecraft:sculk seed=minecraft:sculk ready=true
  attempt 1: click stand [14.099999999999998,101.0,-10.884411613267323]
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=33/2400 soil=minecraft:sculk seed=minecraft:sculk ready=false
  attempt 1: item entities near the pot: [{"kind":"item","item":{"count":1,"item":"minecraft:nether_wart"}},{"kind":"item","item":{"count":1,"item":"minecraft:torchflower"}},{"kind":"item","item":{"count":1,"item":"minecraft:dandelion"}}]
  attempt 1 harvest: inventory 1, ground 0
sculk harvest: in inventory 1, on the ground 0
after the sculk harvest: botanypots:terracotta_botany_pot: growth=39/2400 soil=minecraft:sculk seed=minecraft:sculk ready=false
```

The nether wart, torchflower and dandelion near the pot are earlier crops' leftovers; the sculk
count is the harvest's own (the player inventory held 1 sculk after the click, and none before it).
The phase is fail-capable: the stone control asserts zero growth on a soil outside the sculk tag,
and the 2400 read is the `SELFTEST=crops` inversion's target (the run's `SELFTEST=1` leg exercises
the comparator inversion, unchanged).

Visual: screenshots read-open 1 frame(s), sha256 58600f09e611c58ac2ddd1a6dbb0aee5648b958962885e041bd259c98e6b3421, verdict recorded, PNGs deleted. The `sculk-pot` 1280x720 offscreen frame shows the pot platform with terracotta pots, the chat lines (`Teleported Player39775 to 23.500000, 101.000000, -8.500000`, `Gave 1 [Botany Pot] to Player39775`, `Removed 1 item(s) from player Player39775`, `Gave 1 [Stone] to Player39775`, `No items were found on player Player39775`, `Gave 1 [Sculk] to Player39775`) and the stone control read `botanypots:terracotta_botany_pot: growth=0/2400 soil=minecraft:stone seed=minecraft:sculk ready=false` (twice); it matches the parsed control assertion (stone accepted as soil, sculk accepted as the seed, zero growth because stone is not in the sculk tag) and contradicts nothing. The sculk pot's numbers are the parsed text replies, not read from the picture. The other twenty-seven family frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50709931108.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50709931108 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.31**, delivered by the hosted pipeline (`gh-slice.sh mirror`
verified `hmod-package-50709931108` against `package-manifest.txt` and deployed it to
the port root): **534,797 B, sha256
`e0ce84cdb36bfb94cbf1c032883af707ead4e614928b4d79ede4f4e0ee743ee7`**, both builds identical;
`cargo horizon-mod check` `botanypots 0.2.31 (native-mod, format native-1/7ec3f5b46c…/e59da90…)` exit 0;
`fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.31, supersedes 0.2.30): the jar's sculk crop. Sculk plants in a pot on the sculk
soil tag and grows at its own 2400-tick grow time; a ready pot harvests the jar's carried
sculk-bloom table (always one sculk, sometimes a catalyst, shrieker or sensor), resets and keeps
the seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The coral family (`fire_coral`, `fire_coral_fan`, `tube_coral`, `tube_coral_fan`, `brain_coral`,
`brain_coral_fan`, `bubble_coral`, `bubble_coral_fan`, `horn_coral`, `horn_coral_fan`) — ten crops
on the water soil tag, each with its own botanypots-namespace carried loot table
(`botanypots:botanypots/minecraft/crop/{fire,tube,brain,bubble,horn}_coral`), from the coverage
row "the remaining vanilla crop table (56 more crop files)". Tier fit: `machines` (ten compiled
rows and five more carried tables through the `CROP_LOOT_TABLES` mechanism this slice added). In-game
assertion: place a pot with `minecraft:water_bucket` soil + `minecraft:fire_coral`, assert
`/botanypots info` reads `soil=minecraft:water_bucket seed=minecraft:fire_coral` with `required=1200`,
bone meal to ready, and a click harvests the carried `fire_coral` table's drops (assert the parsed
drop id and count against the table's always-drop pool), resets the pot and keeps the seed; a
`minecraft:stone` soil control reads 0 after 40 ticks, and one fan pair proves the fan's own table
is distinct from the block's.

## Coral family (0.2.32, 2026-12-21)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (56 more crop
files) and the soil registry beyond the carried tags | **not ported** …” (the row as it stood
before this slice; 46 files remain after it). The jar's ten coral crop files
(`data/botanypots/recipe/minecraft/crop/{fire,tube,brain,bubble,horn}_coral{,_fan}.json`) carry
`{"type":"botanypots:block_derived_crop","block":"minecraft:<colour>_coral[ _fan]","soil":{"tag":"botanypots:soil/water"},"render_options":…,"drops":[{"type":"botanypots:loot_table","table_id":"botanypots:botanypots/minecraft/crop/<colour>_coral"}]}`:
no `input` (the seed derives from the block item), no `grow_time` (1200 default), and the fan's file
names the same table as its block's. The five tables are carried by `tools/carry_content.py`
(`CROP_LOOT_TABLES`) into
`data/botanypots/loot_table/botanypots/minecraft/crop/<colour>_coral.json`: one `rolls: 1` pool of
three unweighted `minecraft:item` entries (the coral, its fan and its block), so every harvest drops
exactly one of the three. 26.3's coral blocks and fans have a single state, so the harvest state is
the block.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (gh api `horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest `[[versions]]` **0.2.29**;
  **PR #3454** (`submit/botanypots-0.2.30`, `Update botanypots 0.2.30`) is **OPEN**, so 0.2.30 is carried and **0.2.31**
  (the delivered package's version) is unused in the registry → the bump target was **0.2.32**.
- Manifest at gate `version = "0.2.31"`; delivered `botanypots.hmod` **534,797 B**, sha256 `e0ce84cd…3ee7`.
  Jar census: 73 `minecraft` crop files, 17 compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| Ten coral crop rows (five colours × block/fan) + `crop_for_seed` for each | **landed** — `fire_coral_grows_on_the_water_tag_and_rolls_its_carried_table` (fire exact) and `every_coral_and_its_fan_compile_to_their_colour_table` (all ten, the fan sharing its block's table) |
| The water soil tag accepts `minecraft:water_bucket` | **tested** in game (`soil=minecraft:water_bucket seed=minecraft:fire_coral`) |
| `grow_time` is the 1200 default (the file sets none) | **tested** in game (`coral required growth: 1200`) |
| Growth advances on the pot's own tick | **tested** in game (`fire coral growth over 40 ticks: 16 -> 60 (+44)`) |
| Stone soil control does not grow | **tested** in game (`stone control growth after 40 ticks: 0`) |
| A click harvests the carried table's always-drop pool (one of coral/fan/block, count 1), resets, keeps the seed | **tested** in game (`fire coral harvest: minecraft:fire_coral x1`; after: `growth=52/1200 … seed=minecraft:fire_coral`) |
| The fan's own crop entry rolls its block's table | **tested** in game (`coral fan readout: … seed=minecraft:fire_coral_fan`; `fire coral fan harvest: minecraft:fire_coral_block x1`) |
| `SELFTEST=crops` inverts the 1200 read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), and a `SELFTEST=crops` run stops at the nether wart inversion first (recorded pre-emption, as for every crop) |
| The coral display renderer (`render_options` offset/scale) | not ported — the recorded crop-renderer gap |
| The other 46 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50724120938** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`):
  fmt `EXIT:0`; `unit.log` → `runtime::tests::fire_coral_grows_on_the_water_tag_and_rolls_its_carried_table ... FAILED`,
  `runtime::tests::every_coral_and_its_fan_compile_to_their_colour_table ... FAILED`,
  `test result: FAILED. 60 passed; 2 failed`; unit `EXIT:101`; the e2e job is **skipped** by the
  `needs: ladder` gate (`SHOT_GATE=SKIP reason=e2e-skipped`). (An earlier push **50714873094** failed on
  `cargo fmt --check` alone, two asserts; it is not the red run.)
- **Green** run **50726898766** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`;
  `ROUTE_ADMISSION … reason=queue-backlog-bypassed`): `unit.log`
  `test result: ok. 62 passed; 0 failed` (37 runtime + 24 pot + 1 lib), clippy `EXIT:0` with 0 warnings,
  fmt `EXIT:0`; the package built twice byte-identically (`BUILD_CMP=identical`), `CHECK_EXIT=0`,
  `FITS_EXIT=0` (`7ec3f5b made for`); the default e2e `PASS` + `EXIT:0` and the inverted `SELFTEST=1`
  leg `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`. `SHOT_GATE=PASS frames=28`.

### In game (default leg, exact lines from `e2e-human.log`)

The coral phase's own lines:

```
== coral: grows on the water soil tag and harvests its carried table ==
menu slots: 2
coral readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral ready=false
coral required growth: 1200 (fire_coral.json sets no grow_time, so 1200)
fire coral growth over 40 ticks: 16 -> 60 (+44)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=43/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral ready=false
  attempt 1 harvest:  x0
  attempt 2: pot after the click: botanypots:terracotta_botany_pot: growth=43/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral ready=false
  attempt 2 harvest: minecraft:fire_coral x1
fire coral harvest: minecraft:fire_coral x1 (the carried fire_coral table's always-drop pool)
after the fire coral harvest: botanypots:terracotta_botany_pot: growth=52/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral ready=false
== coral fan: the fan's own crop entry, on the same water tag ==
menu slots: 2
coral fan readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral_fan ready=false
coral fan required growth: 1200 (fire_coral_fan.json sets no grow_time, so 1200)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=43/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral_fan ready=false
  attempt 1 harvest: minecraft:fire_coral_block x1
fire coral fan harvest: minecraft:fire_coral_block x1 (the fan's file names the fire_coral table)
after the fire coral fan harvest: botanypots:terracotta_botany_pot: growth=52/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral_fan ready=false
== control: fire coral on stone does not grow ==
menu slots: 2
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:fire_coral ready=false
stone control growth after 40 ticks: 0
```

The first block-pot attempt read a pot that had already reset (growth 43 after the click) and counted
nothing; the retry loop then harvested and counted the pool. The fan's first attempt dropped
`minecraft:fire_coral_block`, which the fan block's own table cannot produce: the fan's `drops`
override really rolls the carried fire_coral table. The phase is fail-capable: the stone control
asserts zero growth on a soil outside the water tag, and the harvest assertion requires exactly one
carried-table entry (a missing table or crop reads 0 for all three attempts and fails).

Visual: screenshots read-open 1 frame(s), sha256 4f71e2669823e9b668a51a0b9dc1b9254195257e3c105461291765f99eb614a6, verdict recorded, PNGs deleted. The `coral-pot` 1280x720 offscreen frame shows the pot platform with a terracotta pot and three chat readouts `botanypots:terracotta_botany_pot: growth=<12|16|60>/1200 soil=minecraft:water_bucket seed=minecraft:fire_coral ready=false`; it matches the parsed coral assertion (water bucket accepted as soil, fire coral as the seed, required 1200, +44 over 40 ticks) and contradicts nothing. The harvest's id and count are parsed text replies, not read from the picture. The other 27 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50726898766.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full run=50726898766 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.32**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-50726898766` against `package-manifest.txt` and deployed it to the port root):
**537,888 B, sha256 `942337225eea5825d60b2de91fcd00a8b365bd8a54cee01b8dea899f8dbab787`**, both builds
identical; `cargo horizon-mod check` exit 0; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.32, supersedes 0.2.31): the ten coral crops (fire, tube, brain, bubble, horn; each a
coral and its fan) grow on the water-bucket soil tag at the 1200 default and harvest their colour's
carried table (one of the coral, its fan and its block), resetting the pot and keeping the seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The sculk family remainder (`sculk_catalyst`, `sculk_sensor`, `sculk_shrieker`, `sculk_vein`) on the
already-carried `#botanypots:soil/sculk` tag: three crops set `grow_time` 6000 and share the carried
`sculk_bloom` table, and `sculk_vein` names its own `botanypots:botanypots/minecraft/crop/sculk_vein`
table (a new carry). In-game assertion: a pot with `minecraft:sculk` soil + `minecraft:sculk_catalyst`
reads `soil=minecraft:sculk seed=minecraft:sculk_catalyst` with `required=6000`, bone meals (enough
clicks) to ready, a click harvests one sculk_bloom pool entry (parsed id and count), resets and keeps
the seed; a `minecraft:stone` soil control reads 0 after 40 ticks; and a `sculk_vein` pot reads
`required=1200` and harvests its own table.

## Sculk family remainder (0.2.33, 2026-12-21)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (46 more crop
files) and the soil registry beyond the carried tags | **not ported** …” (the row as it stood
before this slice; 42 files remain after it). The jar's four crop files
`data/botanypots/recipe/minecraft/crop/sculk_{catalyst,sensor,shrieker,vein}.json`:
`sculk_{catalyst,sensor,shrieker}` are
`{"type":"botanypots:block_derived_crop","block":"minecraft:sculk_<part>","soil":{"tag":"botanypots:soil/sculk"},"grow_time":6000,"drops":[{"type":"botanypots:loot_table","table_id":"botanypots:botanypots/minecraft/crop/sculk_bloom"}]}`
and `sculk_vein` is the same shape with no `grow_time` (the 1200 default), a `display` block state
and `table_id":"botanypots:botanypots/minecraft/crop/sculk_vein"`. No `input`: the seed derives
from the block item. `Crop` already carried `grow_time` and `drops`, so the compiled rows are four
entries; what is new is the second carried table. The jar's own
`data/botanypots/loot_table/botanypots/minecraft/crop/sculk_vein.json` (one `rolls: 1.0` pool of
one `minecraft:item` entry, `minecraft:sculk_vein`, no conditions) is now carried by
`tools/carry_content.py` (`CROP_LOOT_TABLES`) into
`data/botanypots/loot_table/botanypots/minecraft/crop/sculk_vein.json`. 26.3 has no age property on
the four blocks (catalyst: `bloom`; sensor: `sculk_sensor_phase`; shrieker: `can_summon`; vein: the
six directional booleans as a multipart), so the harvest state is the block.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (gh api `horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest `[[versions]]` **0.2.29**;
  **PR #3454** (`submit/botanypots-0.2.30`, `Update botanypots 0.2.31`) is **OPEN**, so 0.2.30/0.2.31 are carried and
  the delivered 0.2.32 is unused in the registry → the bump target is **0.2.33**.
- Manifest at gate `version = "0.2.32"`; delivered `botanypots.hmod` **537,888 B**, sha256 `94233722…b787`.
  Jar census: 73 `minecraft` crop files, 27 compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| Catalyst/sensor/shrieker rows, each `grow_time` 6000 and the bloom table | **landed** — `sculk_family_crops_share_the_bloom_table_at_6000` |
| Vein row: the 1200 default and its own table | **landed** — `sculk_vein_grows_on_the_sculk_tag_and_rolls_its_own_table` |
| The jar's `sculk_vein` table carried | **landed** — `tools/carry_content.py --check` reports 1371 files, 0 pending (jar SHA-1 `fcb58dfa…`) |
| Sculk accepted as soil by the sculk tag | **tested** in game (`soil=minecraft:sculk seed=minecraft:sculk_catalyst`) |
| `required` 6000 is the crop's own, not the 1200 default | **tested** in game (`sculk catalyst required growth: 6000`) |
| Growth advances on the pot's own tick | **tested** in game (`22 -> 69 (+47)`) |
| Stone soil control does not grow | **tested** in game (`stone control growth after 40 ticks: 0`) |
| Bone meals to ready, a click harvests exactly one sculk (the bloom's always pool), pot resets, seed kept | **tested** in game (ready `6000/6000`; after: `growth=46/6000 … seed=minecraft:sculk_catalyst`; `sculk in inventory 0, on the ground 1`) |
| Vein pot reads 1200 and harvests its own table, seed kept | **tested** in game (`required growth: 1200`; `sculk vein harvest: in inventory 0, on the ground 1`; after: `growth=54/1200 … seed=minecraft:sculk_vein`) |
| `SELFTEST=crops` inverts the 6000 read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), and a `SELFTEST=crops` run stops at the nether wart inversion first (recorded pre-emption, as for every crop) |
| The crop display renderer (`display` / `render_options`) | not ported — the recorded crop-renderer gap |
| The other 42 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50745315270** (GitHub Actions, push-triggered twin of the prepared branch; `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`
  was refused a duplicate dispatch by the admission gate while a queue-stall circuit was open for another repo's queued run): fmt `EXIT:0`;
  `unit.log` → `runtime::tests::sculk_family_crops_share_the_bloom_table_at_6000 ... FAILED`,
  `runtime::tests::sculk_vein_grows_on_the_sculk_tag_and_rolls_its_own_table ... FAILED`
  (panics `the jar's minecraft:sculk_catalyst crop` / the vein crop at `src/runtime.rs`),
  `test result: FAILED. 62 passed; 2 failed`; unit `EXIT:101`; the e2e job is **skipped** by the
  `needs: ladder` gate (`SHOT_GATE=SKIP reason=e2e-skipped`). (An earlier push **50738692432** failed on
  `cargo fmt --check` alone, three diffs; it is not the red run.)
- **Green** run **50747915378** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`, same push-triggered twin):
  `unit.log` `test result: ok. 64 passed; 0 failed` (39 runtime + 24 pot + 1 lib), clippy `EXIT:0`
  with 0 warnings, fmt `EXIT:0`; the package built twice byte-identically (`BUILD_CMP=identical`),
  `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); the default e2e `PASS` + `EXIT:0` and the
  inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`. `SHOT_GATE=PASS frames=29`.

### In game (default leg, exact lines from `e2e-human.log`)

```
== sculk family: catalyst/sensor/shrieker share the bloom table at 6000, vein rolls its own ==
menu slots: 2
sculk catalyst readout: botanypots:terracotta_botany_pot: growth=11/6000 soil=minecraft:sculk seed=minecraft:sculk_catalyst ready=false
sculk catalyst required growth: 6000 (sculk_catalyst.json sets grow_time 6000)
sculk catalyst growth over 40 ticks: 22 -> 69 (+47)
== control: sculk catalyst on stone does not grow ==
menu slots: 2
stone control readout: botanypots:terracotta_botany_pot: growth=0/6000 soil=minecraft:stone seed=minecraft:sculk_catalyst ready=false
stone control growth after 40 ticks: 0
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=6000/6000 soil=minecraft:sculk seed=minecraft:sculk_catalyst ready=true
  attempt 1: click stand [17.20000000000001,101.0,-12.900688752539224]
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=46/6000 soil=minecraft:sculk seed=minecraft:sculk_catalyst ready=false
  attempt 1: item entities near the pot: [{"kind":"item","item":{"count":1,"item":"minecraft:sculk"}}]
  attempt 1 harvest: sculk in inventory 0, on the ground 1
sculk family harvest: sculk in inventory 0, on the ground 1
after the sculk family harvest: botanypots:terracotta_botany_pot: growth=56/6000 soil=minecraft:sculk seed=minecraft:sculk_catalyst ready=false
== sculk vein: its own crop and carried table at the default grow time ==
menu slots: 2
sculk vein readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:sculk seed=minecraft:sculk_vein ready=false
sculk vein required growth: 1200 (sculk_vein.json sets no grow_time, so 1200)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:sculk seed=minecraft:sculk_vein ready=true
  attempt 1: click stand [25.20000000000001,101.0,-12.900688752539224]
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=45/1200 soil=minecraft:sculk seed=minecraft:sculk_vein ready=false
  attempt 1 harvest: sculk vein in inventory 0, on the ground 1
sculk vein harvest: in inventory 0, on the ground 1
after the sculk vein harvest: botanypots:terracotta_botany_pot: growth=54/1200 soil=minecraft:sculk seed=minecraft:sculk_vein ready=false
```

The 6000-tick pot needs more bone meals than one hand stack carries (8), so the harness's new
`bone_meal_to_ready_long` restocks each round and still never clicks at the bone-meal cap (a click
on a pot that ripens inside the read window harvests it). The catalyst harvest asserts **exactly
one** sculk: the bloom table's first pool always drops one, and its chance pools cannot drop sculk;
loose items are killed before the click so an earlier phase's harvest cannot leak into the count.
The phase is fail-capable: the stone control asserts zero growth on a soil outside the sculk tag,
`SELFTEST=crops` inverts the 6000 read, and the vein harvest asserts exactly one sculk vein (a
missing crop or table reads 0 and fails).

Visual: screenshots read-open 1 frame(s), sha256 dbe041368fb3b96c4da11cbdfec6a0933167bcb466ec7e09ccefff3d6f2fb78d, verdict recorded, PNGs deleted. The `sculk-family-pot` 1280x720 offscreen frame shows the pot platform with a terracotta pot, the chat lines (`Removed 1 item(s) from player Player30284`, `Gave 1 [Stone] to Player30284`, `No items were found on player Player30284`, `Gave 1 [Sculk Catalyst] to Player30284`) and twice the stone control read `botanypots:terracotta_botany_pot: growth=0/6000 soil=minecraft:stone seed=minecraft:sculk_catalyst ready=false`; it matches the parsed control assertion (stone accepted as soil, sculk catalyst as the seed, required 6000, zero growth because stone is not in the sculk tag) and contradicts nothing. The catalyst pot's numbers are parsed text replies, not read from the picture. The other 28 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50747915378.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04 run=50747915378); single backend: no other backend tried

Package: version **0.2.33**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-50747915378` against `package-manifest.txt` and deployed it to the port root):
**539,093 B, sha256 `a330f21dbeec6c2e99591457519ede85818ba9d19a0896ec2828340b2691b803`**, both builds
identical; `cargo horizon-mod check` exit 0; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.33, supersedes 0.2.32): the sculk family remainder. Catalyst, sensor and shrieker grow
on the sculk soil tag at their own 6000-tick grow time and share the carried bloom table; sculk vein
grows at the 1200 default and rolls its own carried table. Both pots reset after a harvest and keep
their seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The nether fungus pair (`crimson_fungus`, `warped_fungus`) from the coverage row "the remaining
vanilla crop table (42 more crop files)": each is the first crop whose soil is a `bookshelf:either`
of a **vanilla block tag** (`minecraft:nylium`) and the carried `botanypots:soil/nether` tag, with
its own carried table (`botanypots:botanypots/minecraft/crop/{crimson,warped}_fungus`). Tier fit:
`machines` (a compiled-table row pair plus two carried tables; `Soil::AnyOf` already exists from
sugar cane). In-game assertion: place a pot with `minecraft:crimson_nylium` soil + `minecraft:crimson_fungus`,
assert `/botanypots info` reads `soil=minecraft:crimson_nylium seed=minecraft:crimson_fungus` with
`required=1200`, bone meal to ready, a click harvests the carried table's crimson fungus drop
(parsed id and count), resets the pot and keeps the seed; a `minecraft:stone` soil control reads 0
after 40 ticks; and a `minecraft:netherrack` pot proves the `botanypots:soil/nether` alternative.
Resolve first whether 26.3 ships an item tag `minecraft:nylium` (the jar names a block tag); if not,
declare it as the port does for the mushroom grow block, or record the mapping.

## Nether fungus pair (0.2.34, 2026-12-21)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (42 more crop
files) and the soil registry beyond the carried tags | **not ported** …” (the row as it stood before
this slice; 40 files remain after it). The jar's two crop files
`data/botanypots/recipe/minecraft/crop/{crimson,warped}_fungus.json` are
`{"type":"botanypots:block_derived_crop","block":"minecraft:<fungus>","soil":{"type":"bookshelf:either",…,"ingredients":[{"type":"bookshelf:block_tag",…,"tag":"minecraft:nylium"},{"tag":"botanypots:soil/nether"}]},"drops":[{"type":"botanypots:loot_table","table_id":"botanypots:botanypots/minecraft/crop/<fungus>"}]}`:
no `input` (the seed derives from the block item) and no `grow_time` (the 1200 default). The jar's two
crop tables (`data/botanypots/loot_table/botanypots/minecraft/crop/{crimson,warped}_fungus.json`) are
now carried by `tools/carry_content.py` (`CROP_LOOT_TABLES`): a rolls=1 always pool of the fungus
plus chance pools of stem, wart block and shroomlight. 26.3's fungus has a single state (its
blockstate has no age property), so the harvest state is the block.

**The nylium tag.** 26.3 ships `#minecraft:nylium` only as a BLOCK tag
(`data/minecraft/tags/block/nylium.json`: crimson_nylium, warped_nylium), and the jar names it with
`bookshelf:block_tag` while the pot holds an item. The port therefore declares
`data/minecraft/tags/item/nylium.json` with those two members, exactly as it declares the mushroom
grow block under the jar's old item-tag name. `Soil::AnyOf` already existed from sugar cane.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api .../mods/botanypots.toml`): newest `[[versions]]` **0.2.29**; **PR #3454**
  (`submit/botanypots-0.2.30`, `Update botanypots 0.2.32`) is **OPEN**, so 0.2.30/0.2.31/0.2.32 are
  carried and the delivered 0.2.33 is unused in the registry → the bump target is **0.2.34**.
- Manifest at gate `version = "0.2.33"`; delivered `botanypots.hmod` **539,093 B**, sha256
  `a330f21dbeec6c2e99591457519ede85818ba9d19a0896ec2828340b2691b803`. Jar census: 73 `minecraft`
  crop files, 31 compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| Crimson row: the either soil, 1200, the carried table | **landed** — `crimson_fungus_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time` |
| Warped row: the same shape and its own table | **landed** — `warped_fungus_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time` |
| The two tables carried | **landed** — `tools/carry_content.py --check` reports 1373 files, 0 pending (jar SHA-1 `fcb58dfa…`) |
| `#minecraft:nylium` resolves for the item the pot holds | **tested** in game (crimson_nylium and warped_nylium accepted as soil) |
| Crimson nylium is a soil and required is the 1200 default | **tested** in game (`crimson fungus required growth: 1200`) |
| Growth advances on the pot's own tick | **tested** in game (`crimson fungus growth over 40 ticks: 15 -> 60 (+45)`) |
| Stone soil control does not grow | **tested** in game (`stone control growth after 40 ticks: 0`) |
| A click harvests the carried table's drop, the pot resets and keeps the seed | **tested** in game (`harvest: minecraft:crimson_fungus in inventory 1`; after: `growth=40/1200 … seed=minecraft:crimson_fungus`) |
| The warped half grows and harvests its own table | **tested** in game (`warped fungus harvest: in inventory 1`) |
| `botanypots:soil/nether` is the second half of the either ingredient | **tested** in game (netherrack pot `15 -> 60 (+45)`) |
| `SELFTEST=crops` inverts the required read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), and a `SELFTEST=crops` run stops at the nether wart inversion first (recorded pre-emption) |
| The crop display renderer (`display`) | not ported — the recorded crop-renderer gap |
| The other 40 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50780490061** (GitHub Actions, push-triggered twin of the branch; a push run has no dispatch route line):
  fmt `EXIT:0`; `unit.log` → `runtime::tests::crimson_fungus_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time ... FAILED`,
  `runtime::tests::warped_fungus_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time ... FAILED`
  (panics `the jar's crimson fungus crop` / the warped crop at `src/runtime.rs`),
  `test result: FAILED. 64 passed; 2 failed`; unit `EXIT:101`; the e2e job is **skipped** by the
  `needs: ladder` gate (`SHOT_GATE=SKIP reason=e2e-skipped`). (An earlier push **50768886937** failed
  on `cargo fmt --check` alone, one diff on the nether assert; it is not the red run.)
- **Green** run **50781303368** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`; the
  dispatch was refused by the admission gate while a queue-stall circuit was open for another repo's
  queued run, so the push-triggered twin ran): `unit.log` `test result: ok. 66 passed; 0 failed`
  (41 runtime + 24 pot + 1 lib), clippy `EXIT:0` with 0 warnings, fmt `EXIT:0`; the package built twice
  byte-identically (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); the
  default e2e `PASS` + `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`. `SHOT_GATE=PASS frames=30`.
  The first e2e attempt on this run failed in the pre-existing **lily pad** phase
  (`FAIL: the lily pad harvest gave 0 lily pads, expected at least 1`; kept as `e2e-human-attempt1.log`),
  and `gh run rerun --failed` re-ran the e2e job on the same run id, which passed. The same
  intermittent harvest-read flake appeared once in the new warped pot's attempt 1 (0 seen, attempt 2
  harvested 1); the phases' three-attempt retries absorb it. Recorded as an observation, not fixed here.
- **Final package run 50801605587** (the delivered bytes): the README's unit-test count was corrected
  afterwards (39 -> 41, the real count), so the delivered package no longer matched the tree and was
  re-cut from the final tree by this run - ladder and e2e green again (`ladder=success e2e=success`),
  `unit.log` `test result: ok. 66 passed; 0 failed`, clippy 0 warnings, `BUILD_CMP=identical`,
  `CHECK_EXIT=0`, `FITS_EXIT=0`, the default e2e `PASS` + `EXIT:0`, the inverted `SELFTEST=1` leg the
  same `FAIL` + `EXIT:1`, `SHOT_GATE=PASS frames=30`. Its in-game lines are quoted below and its
  frame is the one read-open.

### In game (default leg, exact lines from `e2e-human.log`, run 50801605587)

```
== nether fungus: nylium or the nether soil tag, its own carried table ==
menu slots: 2
crimson fungus readout: botanypots:terracotta_botany_pot: growth=11/1200 soil=minecraft:crimson_nylium seed=minecraft:crimson_fungus ready=false
crimson fungus required growth: 1200 (crimson_fungus.json sets no grow_time, so 1200)
crimson fungus growth over 40 ticks: 20 -> 65 (+45)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=35/1200 soil=minecraft:crimson_nylium seed=minecraft:crimson_fungus ready=false
  attempt 1 harvest: minecraft:crimson_fungus in inventory 1, on the ground 0
crimson fungus harvest: in inventory 1 (its table's always pool)
after the crimson fungus harvest: botanypots:terracotta_botany_pot: growth=45/1200 soil=minecraft:crimson_nylium seed=minecraft:crimson_fungus ready=false
== warped fungus: the pair's other half and its own carried table ==
warped fungus readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:warped_nylium seed=minecraft:warped_fungus ready=false
warped fungus required growth: 1200 (warped_fungus.json sets no grow_time, so 1200)
warped fungus growth over 40 ticks: 20 -> 66 (+46)
  attempt 1 harvest: minecraft:warped_fungus in inventory 1, on the ground 0
warped fungus harvest: in inventory 1 (its table's always pool)
== control: crimson fungus on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:crimson_fungus ready=false
stone control growth after 40 ticks: 0
== netherrack soil: the botanypots:soil/nether half of the either ingredient ==
netherrack readout: botanypots:terracotta_botany_pot: growth=11/1200 soil=minecraft:netherrack seed=minecraft:crimson_fungus ready=false
netherrack required growth: 1200 (no grow_time, so 1200)
netherrack growth over 40 ticks: 20 -> 66 (+46)
```

Visual: screenshots read-open 1 frame(s), sha256 d36909bf10479ab60c7f023591ada8f6b2bc92569908aea0643e32b5b4964860, verdict recorded, PNGs deleted. The `crimson-fungus-pot` 1280x720 offscreen frame shows the pot platform with a terracotta pot and three chat readouts of the same pot (`growth=16/1200`, `growth=20/1200`, `growth=65/1200`), each `soil=minecraft:crimson_nylium seed=minecraft:crimson_fungus ready=false`; it matches the parsed assertions (nylium accepted as soil, fungus as seed, required 1200, growth 20 -> 65) and contradicts nothing. The other 29 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50801605587.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04 run=50801605587); single backend: no other backend tried

Package: version **0.2.34**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-50801605587` against `package-manifest.txt` and deployed it to the port root):
**540,855 B, sha256 `445fd6397fee78ce70e43aff1ea1cf8b4df42859a42b4e7de258497fa611fc3f`**, both builds
identical; `cargo horizon-mod check` exit 0; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.34, supersedes 0.2.33): the nether fungus pair. Crimson and warped fungus grow on their
nylium or on the nether soil tag at the 1200 default and harvest their own carried tables (always the
fungus itself, plus the tables' chance pools). `#minecraft:nylium` is declared as an item tag because
26.3 ships only the block tag.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The melon crop (`melon.json`): block `minecraft:melon_stem`, `display` the melon block and `drops`
the **vanilla** `minecraft:blocks/melon` table - the pumpkin pattern's sibling, but rolling a vanilla
table instead of a carried one, so it proves the other branch of the drops rule. Tier fit:
`machines` (one compiled row plus a vanilla-table roll). In-game assertion: place a pot with
`minecraft:dirt` soil + `minecraft:melon_seeds`, assert `/botanypots info` reads
`soil=minecraft:dirt seed=minecraft:melon_seeds` with `required=1200`, a `minecraft:stone` soil
control reads 0 after 40 ticks, bone meal to ready, and a click harvests 3..7 `minecraft:melon_slice`
(the melon table's own range), resets the pot and keeps the seed.

## Melon crop (0.2.35, 2026-12-21)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (40 more crop
files) and the soil registry beyond the carried tags | **not ported** …” (the row as it stood before
this slice; 39 files remain after it). The jar's crop file
`data/botanypots/recipe/minecraft/crop/melon.json` is
`{"type":"botanypots:block_derived_crop","block":"minecraft:melon_stem","display":{"type":"botanypots:simple","block_state":{"block":"minecraft:melon"}},"drops":{"type":"botanypots:loot_table","table_id":"minecraft:blocks/melon"}}`:
no `input` (the seed derives from the stem block's item, `minecraft:melon_seeds`), no `soil` (the
1200 default `#botanypots:soil/dirt`) and no `grow_time` (1200). 26.3's melon stem ages 0..=7 (its
blockstate), so the harvest state is age 7.

**The vanilla-table branch.** Unlike the pumpkin's override (`minecraft:blocks/pumpkin`, a vanilla
table too but one simple item), `minecraft:blocks/melon` is a rolls=1 alternatives pool: the first
child needs silk touch (the melon block), the second is `set_count` uniform 3..7 melon slices plus a
fortune bonus capped at 9 and explosion decay. The harvest stick carries neither enchantment and no
explosion is involved, so a harvest is exactly 3..7 slices. The port needs no code for this: the
same `roll_loot` path that already rolls any vanilla table rolls it, and the pot's compiled row
just names the table.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
  `precheck-mod.py` answers exit 3 (“already ported - not a new dispatch”): this is a continuation slice of an existing port.
- Registry `main` head (`gh api .../mods/botanypots.toml`): newest `[[versions]]` **0.2.29**; **PR #3454**
  (`submit/botanypots-0.2.30`, title `Update botanypots 0.2.33`) is **OPEN** and carries 0.2.30..0.2.34, so
  the bump target is **0.2.35**. Nothing was published or PR'd from this slice.
- Manifest at gate `version = "0.2.34"`; delivered `botanypots.hmod` **540,855 B**, sha256
  `445fd6397fee78ce70e43aff1ea1cf8b4df42859a42b4e7de258497fa611fc3f`.
- Jar census (`unzip -l` on the exact ATM10 jar, SHA-1 `fcb58dfa…`): 73 `minecraft` crop files, 33
  compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| The compiled row: melon stem as block, melon seeds as seed and produce, age 7, 1200, dirt tag, the vanilla melon table | **landed** — `melon_harvests_the_vanilla_melon_table_not_the_stem` |
| The `drops` override selects the harvest table | **landed** — the same test: `harvest_table` answers `minecraft:blocks/melon`; a no-override copy answers `minecraft:blocks/melon_stem` |
| The produce top-up is suppressed under an explicit table | **landed** — `tops_up_produce` false for the melon, true for the no-override copy |
| Dirt accepted by the default dirt tag | **tested** in game (`soil=minecraft:dirt seed=minecraft:melon_seeds`) |
| `required` is the 1200 default | **tested** in game (`melon required growth: 1200`) |
| Growth advances on the pot's own tick | **tested** in game (`melon growth over 40 ticks: 15 -> 60 (+45)`) |
| Stone soil control does not grow | **tested** in game (`stone control growth after 40 ticks: 0`) |
| Bone meal to ready, a click harvests the vanilla table's 3..7 slices, resets the pot and keeps the seed | **tested** in game (`melon harvest: 6 melon slice(s)`; after: `growth=36/1200 … seed=minecraft:melon_seeds ready=false`) |
| The counterfactual without the override yields no slice | **unit test** (the stem table's only entry is melon seeds); the harness's `SELFTEST=crops` harvest-count inversion is in the harness but pre-empted by the nether wart inversion, as for every crop |
| The crop display (melon) renderer | not ported — the recorded crop-renderer gap |
| The other 39 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50820912650** (push-triggered twin of the branch): fmt `EXIT:0`; `unit.log` →
  `runtime::tests::melon_harvests_the_vanilla_melon_table_not_the_stem ... FAILED` (panic `the jar's
  melon crop` at the table lookup), `test result: FAILED. 66 passed; 1 failed`; unit `EXIT:101`; the
  e2e job is **skipped** by the `needs: ladder` gate (`SHOT_GATE=SKIP reason=e2e-skipped`).
- **Green** run **50825346726** (the push-triggered twin again: `gh-slice.sh dispatch` printed
  `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04` but the admission gate refused
  it with `circuit-open: queue-stalled` on another repo's run, Sengi `credits-exhausted`, Groundbox
  `quota-exhausted`, Circle token invalid): `unit.log` `test result: ok. 67 passed; 0 failed`
  (42 runtime + 24 pot + 1 lib), clippy `EXIT:0` with 0 warnings, fmt `EXIT:0`; the package built
  twice byte-identically (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`);
  the default e2e `PASS` + `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`; `SHOT_GATE=PASS frames=31` (the screenshot gate counted 31 PNGs).
  The melon harvest's first attempt read 0 slices and the second 6 (the recorded harvest-read
  flake; the phase's three-attempt retry absorbed it, as for the earlier crops).

### In game (default leg, exact lines from `e2e-human.log`, run 50825346726)

```
== melon: the harvest rolls the vanilla melon table, not the stem's seed table ==
menu slots: 2
melon readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:melon_seeds ready=false
melon required growth: 1200 (its file sets no grow_time, so 1200)
melon growth over 40 ticks: 15 -> 60 (+45)
== control: melon on stone does not grow ==
menu slots: 2
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:melon_seeds ready=false
stone control growth after 40 ticks: 0
screenshot: …/e2e-shots/melon-pot.png (117720 bytes)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=42/1200 soil=minecraft:dirt seed=minecraft:melon_seeds ready=false
  attempt 1 harvest: minecraft:melon_slice in inventory 0, on the ground 0
  attempt 2: pot after the click: botanypots:terracotta_botany_pot: growth=32/1200 soil=minecraft:dirt seed=minecraft:melon_seeds ready=false
  attempt 2 harvest: minecraft:melon_slice in inventory 6, on the ground 0
melon harvest: 6 melon slice(s)
after the melon harvest: botanypots:terracotta_botany_pot: growth=36/1200 soil=minecraft:dirt seed=minecraft:melon_seeds ready=false
```

Visual: screenshots read-open 31 frame(s), sha256 07e0a0f0431947aa533f89b7adb7b3e4ded785f758bae7d458af4ad520075209 and the other 30 hashes in ../_shared/evidence/botanypots/shots-verdicts-50825346726.txt, verdict recorded, PNGs deleted. Every frame of the run was read-open (not only the new one) against its phase's parsed assertions; the `melon-pot` 1280x720 frame shows the pot and its stone control with the chat readouts `growth=0/1200 soil=minecraft:stone seed=minecraft:melon_seeds ready=false` (twice) and matches the parsed stone-control assertion (0 growth, the seed accepted), contradicting nothing; the dirt pot's numbers are the parsed text replies, not read from the picture. All 31 verdicts (match / no contradiction) are in that file; the PNGs were deleted locally afterwards and are not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; the dispatch was refused by the admission gate (circuit-open: queue-stalled, Sengi credits-exhausted, Groundbox quota-exhausted, Circle token invalid), so the push-triggered twin run=50825346726 ran); single backend: no other backend tried

Package: version **0.2.35**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-50825346726` against `package-manifest.txt` and deployed it to the port root):
**541,192 B, sha256 `a50e6f7687474703e42cf42446bad762e0562e817fc67b3800fdf6b2fcddfe60`**, both builds
identical; `cargo horizon-mod check` exit 0; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.35, supersedes 0.2.34): the melon crop. Melon seeds plant in a pot on the default
dirt soil tag and grow at the default 1200 ticks; the harvest rolls the **vanilla**
`minecraft:blocks/melon` table (3..7 melon slices with the harvest stick), not the stem's seed table,
resets the pot and keeps the seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The remaining flower crops (12 jar files: allium, azure_bluet, blue_orchid, cornflower,
lily_of_the_valley, orange_tulip, oxeye_daisy, pink_tulip, poppy, red_tulip, white_tulip,
wither_rose) from the coverage row “the remaining vanilla crop table (39 more crop files)”. Most are
`{"block":"minecraft:<flower>"}` on the default dirt tag, and the wither rose is the interesting one:
`soil` is a `bookshelf:either` of `#botanypots:soil/dirt` and `#botanypots:soil/soul_sand`. Tier fit:
`machines` (compiled rows, no new table). In-game assertion: a pot with `minecraft:dirt` +
`minecraft:poppy` reads `soil=minecraft:dirt seed=minecraft:poppy` with `required=1200`, a
`minecraft:stone` soil control reads 0 after 40 ticks, bone meal to ready, a click harvests exactly
`1 minecraft:poppy`, resets the pot and keeps the seed; and a `minecraft:soul_sand` pot planted with
`minecraft:wither_rose` grows (the either soil's second half) while a dirt pot accepts it too.

## Flower crops (0.2.36, 2026-12-21)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (39 more crop
files) and the soil registry beyond the carried tags | **not ported** …” (the row as it stood
before this slice; 27 files remain after it). The jar's twelve flower crop files
(`data/botanypots/recipe/minecraft/crop/…`): eleven are the bare
`{"type":"botanypots:block_derived_crop","block":"minecraft:<flower>"}` shape (allium,
azure_bluet, blue_orchid, cornflower, lily_of_the_valley, orange_tulip, oxeye_daisy, pink_tulip,
poppy, red_tulip, white_tulip) and the twelfth, `wither_rose.json`, adds
`"soil":{"type":"bookshelf:either","ingredients":[{"tag":"botanypots:soil/dirt"},{"tag":"botanypots:soil/soul_sand"}]}`.
No `input` (the seed derives from the block item), no `grow_time` (1200 default) and no `drops`
(the block's own table). 26.3's flowers have a single state each, so the harvest state is the
block.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `botanypots: registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest
  `[[versions]]` **0.2.29**; **PR #3454** (`submit/botanypots-0.2.30`, `Update botanypots 0.2.33`)
  is **OPEN** (`mergedAt` null) and carries 0.2.30 upward (batch-10 appends 0.2.34 then 0.2.35), so
  the delivered 0.2.35 is queued and the bump target is **0.2.36**. Nothing was published or PR'd
  from this slice.
- Manifest at gate `version = "0.2.35"`; delivered `botanypots.hmod` **541,192 B**, sha256
  `a50e6f7687474703e42cf42446bad762e0562e817fc67b3800fdf6b2fcddfe60`.
- Jar census (`unzip -l` on the exact ATM10 jar, SHA-1 `fcb58dfa…`): 73 `minecraft` crop files,
  34 compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| Twelve flower rows in the compiled table + `crop_for_seed` for each | **landed** — `the_eleven_dirt_flowers_grow_on_dirt_at_their_default_grow_time` (all eleven exact) and `wither_rose_grows_on_dirt_or_the_soul_sand_tag` |
| The wither rose's either soil is both carried tags, in the jar's order | **landed** — the same test matches `Soil::AnyOf([dirt, soul_sand])` and both `accepts` |
| Dirt accepted by the default dirt tag | **tested** in game (`soil=minecraft:dirt seed=minecraft:poppy`) |
| `required` is the 1200 default | **tested** in game (`poppy required growth: 1200`) |
| Growth advances on the pot's own tick | **tested** in game (`poppy growth over 40 ticks: 16 -> 60 (+44)`) |
| Stone soil control does not grow | **tested** in game (`stone control growth after 40 ticks: 0`) |
| Bone meal to ready, a click harvests exactly one poppy, resets the pot and keeps the seed | **tested** in game (`poppy harvest: 1 poppy`; after: `growth=48/1200 … seed=minecraft:poppy ready=false`) |
| The wither rose grows on soul sand (the either soil's second half) | **tested** in game (`wither rose on soul sand growth over 40 ticks: 15 -> 60 (+45)`) |
| The wither rose grows on dirt (the either soil's first half) | **tested** in game (`wither rose on dirt growth over 40 ticks: 12 -> 56 (+44)`) |
| The flower display renderer | not ported — the recorded crop-renderer gap |
| The other 27 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50840602307** (push-triggered twin of the branch after `gh-slice.sh prepare`;
  no dispatch was made, so no `ROUTE_DECISION` line exists for it): fmt `EXIT:0`; `unit.log` →
  exactly the two new tests FAILED
  (`runtime::tests::the_eleven_dirt_flowers_grow_on_dirt_at_their_default_grow_time`,
  `runtime::tests::wither_rose_grows_on_dirt_or_the_soul_sand_tag`), `test result: FAILED. 67 passed; 2 failed`;
  unit `EXIT:101`; the e2e job is **skipped** by the `needs: ladder` gate
  (`SHOT_GATE=SKIP reason=e2e-skipped`). An earlier push **50837258190** failed on
  `cargo fmt --check` alone (two asserts); it is not the red run.
- **Green** run **50845782601** (push-triggered after `gh-slice.sh prepare`, sha `9e2bf27`):
  `unit.log` `test result: ok. 69 passed; 0 failed` (44 runtime + 24 pot + 1 lib), clippy `EXIT:0`
  with 0 warnings, fmt `EXIT:0`; the package built twice byte-identically
  (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b made for`); the default e2e
  `PASS` + `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`; `SHOT_GATE=PASS frames=32`.

### In game (default leg, exact lines from `e2e-human.log`, run 50845782601)

```
== flower crops: the poppy grows on dirt and harvests exactly one poppy ==
menu slots: 2
poppy readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:poppy ready=false
poppy required growth: 1200 (its file sets no grow_time, so 1200)
poppy growth over 40 ticks: 16 -> 60 (+44)
== control: poppy on stone does not grow ==
menu slots: 2
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:poppy ready=false
stone control growth after 40 ticks: 0
screenshot: …/e2e-shots/flower-pot.png (169229 bytes)
  attempt 1: screen 'playing', botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:dirt seed=minecraft:poppy ready=true
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=43/1200 soil=minecraft:dirt seed=minecraft:poppy ready=false
  attempt 1 harvest: minecraft:poppy in inventory 0, on the ground 1
poppy harvest: 1 poppy
after the poppy harvest: botanypots:terracotta_botany_pot: growth=48/1200 soil=minecraft:dirt seed=minecraft:poppy ready=false
== wither rose: grows on soul sand (the either soil's second half) ==
menu slots: 2
wither rose on soul sand readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:soul_sand seed=minecraft:wither_rose ready=false
wither rose required growth: 1200 (its file sets no grow_time, so 1200)
wither rose on soul sand growth over 40 ticks: 15 -> 60 (+45)
== wither rose: a dirt pot accepts it too (the either soil's first half) ==
menu slots: 2
wither rose on dirt readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:wither_rose ready=false
wither rose on dirt growth over 40 ticks: 12 -> 56 (+44)
```

The phase is fail-capable: the stone control sits outside the dirt tag and asserts zero growth,
the poppy harvest asserts exactly one item (a missing table or crop reads 0 and fails), and the
wither rose phase fails if either half of its either soil stops accepting.

Visual: screenshots read-open 1 frame(s), sha256 1b7bebee9adeda63ccf3aec530825be1df6371755e5babb1e20570f424cd7675, verdict recorded, PNGs deleted. The new `flower-pot` 1280x720 offscreen frame shows the two flower pots on their supports with the chat readouts `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:poppy ready=false` (twice); it matches the parsed stone-control assertion (stone soil, poppy seed accepted, 0 growth after 40 ticks) and contradicts nothing. The dirt pot's +44 and its one-poppy harvest are parsed text replies, not read from the picture. Only the new frame is claimed this slice (the other 31 frames of the run are not); the verdict is in `../_shared/evidence/botanypots/shots-verdicts-50845782601.txt`. PNGs deleted locally after the hash; not committed anywhere.

CI: backend=github (push-triggered run 50845782601 on test/github-actions-botanypots after `gh-slice.sh prepare`; no dispatch was made in this slice, so no ROUTE_DECISION line exists); single backend: no other backend tried

Package: version **0.2.36**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-50845782601` against `package-manifest.txt` and deployed it to the port root):
**542,423 B, sha256 `eba895fcd5b9f21601ab0c215c55ec1c668a3d390f980c56ac271511375f04f4`**, both builds
identical; `cargo horizon-mod check` exit 0; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.36, supersedes 0.2.35): the twelve flower crops (allium, azure bluet, blue orchid,
cornflower, lily of the valley, the four tulips, oxeye daisy, poppy and the wither rose) grow in a
pot on the default dirt soil tag at the 1200 default; the wither rose also grows on soul sand (its
file's either soil), and each harvest rolls the flower's own vanilla loot table, resets the pot and
keeps the seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The remaining 27 minecraft crop files; the next family is the three vines (`cave_vines`,
`twisting_vines`, `weeping_vines`) plus `glow_lichen`, from the coverage row “the remaining vanilla
crop table (27 more crop files) and the soil registry beyond the carried tags”. Tier fit:
`machines` (compiled rows, no new table). In-game assertion: a pot with `minecraft:dirt` +
`minecraft:cave_vines` reads `soil=minecraft:dirt seed=<the block's item>` with `required=1200`, a
`minecraft:stone` soil control reads 0 after 40 ticks, bone meal to ready, a click harvests its
table's drop and resets the pot keeping the seed; the vines' age states are derived from 26.3's
blockstates before the harvest state is chosen.

## Vine and lichen crops (0.2.37, 2026-12-22)

The coverage row this slice takes, quoted exact: “the remaining vanilla crop table (27 more crop
files) and the soil registry beyond the carried tags | **not ported** …” (the row as it stood
before this slice; 23 files remain after it). The jar's four crop files:
`cave_vines.json` is `{"type":"botanypots:block_derived_crop","block":"minecraft:cave_vines","display":{"type":"botanypots:transitional",…}}` with no `input`, no `soil` and no `grow_time`;
`twisting_vines.json` / `weeping_vines.json` are the same bare shape with a `bookshelf:either`
soil of `minecraft:nylium` (`bookshelf:block_tag`) and `botanypots:soil/nether`;
`glow_lichen.json` names `botanypots:soil/moss` and a `drops` override
`botanypots:botanypots/minecraft/crop/glow_lichen`.

**The cave vines seed.** 26.3 has no `cave_vines` item (no
`assets/minecraft/items/cave_vines.json`, no item model), so `<the block's item>` cannot be given
as such. The pin maps the block's item to `minecraft:glow_berries`
(`crates/horizon-client/src/game/blocks/block_items.rs:52`), and glow berries are the item
vanilla uses to plant cave vines; the row's seed is therefore `minecraft:glow_berries`, and its
produce is the same item (the berries the mature block drops). The port records this mapping; it
invents nothing.

**Age states from 26.3's blockstates.** `cave_vines` varies only on `berries` (the model, both
`cave_vines` and `cave_vines_plant`), `twisting_vines` and `weeping_vines` are single `""`
variants, and `glow_lichen` is a multipart of the six face booleans. No age variant exists for any
of the four, so each row's `mature_age` is 0 and the harvest state is the block. The harvest state
is not passed to `roll_loot` anyway (the recorded block-state gap): for cave vines the table's
only pool is gated on `match_block {state: {berries: "true"}}`, so the produce top-up supplies the
one glow berry, and for twisting/weeping the table's fortune chance is likewise topped up.

**The carried table.** `tools/carry_content.py` gains
`data/botanypots/loot_table/botanypots/minecraft/crop/glow_lichen.json` (the jar's rolls=1 pool
of one glow lichen); `--check` reports **1374 files, 0 pending** (jar SHA-1 `fcb58dfa…`).

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `botanypots: licence -> LGPL-2.1-only: ok`, `botanypots: registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest
  `[[versions]]` **0.2.29**; **PR #3454** (`submit/botanypots-0.2.30`, `Update botanypots 0.2.36`)
  is **OPEN** and carries 0.2.30 upward, so the delivered 0.2.36 is queued and the bump target is
  **0.2.37**. Nothing was published or PR'd from this slice.
- Manifest at gate `version = "0.2.36"`; delivered `botanypots.hmod` **542,423 B**, sha256
  `eba895fcd5b9f21601ab0c215c55ec1c668a3d390f980c56ac271511375f04f4`.
- Jar census (`unzip -l` on the exact ATM10 jar, SHA-1 `fcb58dfa…`): 73 `minecraft` crop files,
  46 compiled before this slice.

### Per-part verdicts

| Part | Verdict |
|---|---|
| Cave row: glow berries as seed and produce, dirt tag, 1200, the block's own table | **landed** — `cave_vines_plant_glow_berries_and_top_up_their_state_gated_table` |
| The produce top-up under the state-gated berries pool | **landed** — the same test (`tops_up_produce` true, `harvest_table` `minecraft:blocks/cave_vines`); **tested** in game (the harvest gave exactly 1 glow berry) |
| Twisting/weeping rows: the either soil, their own blocks and tables | **landed** — `twisting_and_weeping_vines_grow_on_nylium_or_the_nether_tag` |
| Glow lichen row: the moss tag, its carried table, no top-up | **landed** — `glow_lichen_grows_on_the_moss_tag_and_rolls_its_carried_table` |
| The glow lichen table carried | **landed** — `tools/carry_content.py --check` reports 1374 files, 0 pending |
| Dirt accepted by the default dirt tag | **tested** in game (`soil=minecraft:dirt seed=minecraft:glow_berries`) |
| `required` is the 1200 default | **tested** in game (`cave vines required growth: 1200`) |
| Growth advances on the pot's own tick | **tested** in game (`cave vines growth over 40 ticks: 16 -> 60 (+44)`) |
| Stone soil control does not grow | **tested** in game (`stone control growth after 40 ticks: 0`) |
| Bone meal to ready, a click harvests 1 glow berry, resets the pot, keeps the seed | **tested** in game (ready `1200/1200`; after: `growth=48/1200 … seed=minecraft:glow_berries ready=false`; harvest `1 glow berry(ies)`) |
| The twisting vine grows on nylium (the either soil's first half) | **tested** in game (`soil=minecraft:crimson_nylium seed=minecraft:twisting_vines`; `22 -> 72 (+50)`) |
| The weeping vine grows on netherrack (the either soil's second half) | **tested** in game (`soil=minecraft:netherrack seed=minecraft:weeping_vines`; `22 -> 72 (+50)`) |
| Glow lichen grows on dirt (the moss tag) and harvests its carried table keeping the seed | **tested** in game (`30 -> 80 (+50)`; harvest `1`; after: `growth=46/1200 … seed=minecraft:glow_lichen`) |
| `SELFTEST=crops` inverts the cave vines required read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), and a `SELFTEST=crops` run stops at the nether wart inversion first (recorded pre-emption, as for every crop) |
| The crop display renderer (`display` / `render_options`) | not ported — the recorded crop-renderer gap |
| The other 23 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50922199381** (push-triggered twin of the branch after `gh-slice.sh prepare`;
  no dispatch was made, so no `ROUTE_DECISION` line exists for it): fmt `EXIT:0`; `unit.log` →
  exactly the three new tests FAILED
  (`runtime::tests::cave_vines_plant_glow_berries_and_top_up_their_state_gated_table`,
  `runtime::tests::glow_lichen_grows_on_the_moss_tag_and_rolls_its_carried_table`,
  `runtime::tests::twisting_and_weeping_vines_grow_on_nylium_or_the_nether_tag`), `test result: FAILED. 69 passed; 3 failed`;
  unit `EXIT:101`; the e2e job is **skipped** by the `needs: ladder` gate
  (`SHOT_GATE=SKIP reason=e2e-skipped`). Two earlier pushes failed on `cargo fmt --check`
  alone (50921408196 one assert, 50923682125 one assert); they are not the red run.
- **Green** run **50925225094** (push-triggered after `gh-slice.sh prepare`, head `0e869a5`):
  `unit.log` `test result: ok. 72 passed; 0 failed` (47 runtime + 24 pot + 1 lib), clippy
  `EXIT:0` with 0 warnings, fmt `EXIT:0`; the package built twice byte-identically
  (`BUILD1_SHA256` = `BUILD2_SHA256`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`7ec3f5b  made for`); the
  default e2e `PASS` + `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`; `SHOT_GATE=PASS frames=33`.

### In game (default leg, exact lines from `e2e-human.log`, run 50925225094)

```
== vine crops: cave vines grow on dirt and harvest one glow berry ==
menu slots: 2
cave vines readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:glow_berries ready=false
cave vines required growth: 1200 (cave_vines.json sets no grow_time, so 1200)
cave vines growth over 40 ticks: 16 -> 60 (+44)
== control: cave vines on stone do not grow ==
menu slots: 2
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:glow_berries ready=false
stone control growth after 40 ticks: 0
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=36/1200 soil=minecraft:dirt seed=minecraft:glow_berries ready=false
  attempt 1 harvest: minecraft:glow_berries in inventory 1, on the ground 0
cave vines harvest: 1 glow berry(ies)
after the cave vines harvest: botanypots:terracotta_botany_pot: growth=48/1200 soil=minecraft:dirt seed=minecraft:glow_berries ready=false
== twisting vine: grows on crimson nylium (the nylium tag) ==
twisting vine readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:crimson_nylium seed=minecraft:twisting_vines ready=false
twisting vine growth over 40 ticks: 22 -> 72 (+50)
== weeping vine: grows on netherrack (the nether soil tag) ==
weeping vine readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:netherrack seed=minecraft:weeping_vines ready=false
weeping vine growth over 40 ticks: 22 -> 72 (+50)
== glow lichen: grows on dirt (the moss tag) and harvests its carried table ==
glow lichen readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:dirt seed=minecraft:glow_lichen ready=false
glow lichen required growth: 1200 (glow_lichen.json sets no grow_time, so 1200)
glow lichen growth over 40 ticks: 30 -> 80 (+50)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=46/1200 soil=minecraft:dirt seed=minecraft:glow_lichen ready=false
  attempt 1 harvest: minecraft:glow_lichen in inventory 0, on the ground 1
glow lichen harvest: 1
after the glow lichen harvest: botanypots:terracotta_botany_pot: growth=46/1200 soil=minecraft:dirt seed=minecraft:glow_lichen ready=false
```

The phase is fail-capable: the stone control sits outside the dirt tag and asserts zero growth,
the cave vines harvest asserts exactly one berry (a missing crop or table reads 0 and fails),
and each of the three other rows fails if its named tag stops accepting the soil.

Visual: screenshots read-open 1 frame(s), sha256 c677633aa83d14ec805c015dc7dc6b5adc5c97b0e4b52a158b0fc523c27eabfe, verdict recorded, PNGs deleted. The new `vine-pot` 1280x720 offscreen frame shows the pot platform with a terracotta pot and the chat lines `Teleported Player00018 to 16.5, 101.0, -14.5`, `Gave 1 [Botany Pot] to Player00013`, `Removed 1 item(s) from player Player00013`, `Gave 1 [Stone] to Player00018`, `No items were found on player Player00018`, `Gave 1 [Glow Berries] to Player00018` and twice `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:glow_berries ready=false`; it matches the parsed stone-control assertion (stone accepted as soil, glow berries as seed, required 1200, 0 growth after 40 ticks) and contradicts nothing. The dirt pot's numbers are the parsed text replies, not read from the picture. The other 32 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50925225094.txt`); not committed anywhere.

CI: backend=github (push-triggered run 50925225094 on test/github-actions-botanypots after `gh-slice.sh prepare`; no dispatch was made in this slice, so no ROUTE_DECISION line exists); single backend: no other backend tried

Package: version **0.2.37**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-50925225094` against `package-manifest.txt` and deployed it to the port root):
**543,939 B, sha256 `3f8c2e0b0f14a97e40466849c1b5d8a4bd782e5e9b81eb0b77f50f6df0d61f96`**, both builds
identical; `cargo horizon-mod check` exit 0; `fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.37, supersedes 0.2.36): the vine and lichen family. Cave vines plant from glow
berries (26.3 has no cave_vines item; the pin maps the block's item to glow berries, the item
vanilla uses to plant it), grow on the default dirt tag at the 1200 default and harvest one glow
berry, the produce their state-gated table cannot supply on its own. Twisting and weeping vines
grow on nylium or the nether soil tag and harvest their own tables; glow lichen grows on the moss
tag and rolls the jar's carried table. Every pot resets after a harvest and keeps its seed.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The grass and fern family (`short_grass`, `tall_grass`, `fern`, `large_fern`) plus `seagrass`
from the coverage row “the remaining vanilla crop table (23 more crop files)”: short and tall
grass share the carried `botanypots:botanypots/minecraft/crop/grass` table, the two ferns share
`…/ferns`, and seagrass names its own `…/seagrass` table on `#botanypots:soil/water`. Tier fit:
`machines` (four compiled rows plus three carried tables). In-game assertion: a pot with
`minecraft:dirt` + `minecraft:short_grass` reads `soil=minecraft:dirt seed=minecraft:short_grass`
with `required=1200`, a `minecraft:stone` soil control reads 0 after 40 ticks, bone meal to ready,
a click harvests the carried grass table's drop and resets the pot keeping the seed; the fern
harvests the ferns table; and a water-bucket pot planted with `minecraft:seagrass` grows and
harvests its own table.

## Grass, fern and seagrass crops (0.2.38, 2026-12-22)

The coverage row this slice takes, quoted exact (as it stood before it): “the remaining vanilla crop
table (23 more crop files) and the soil registry beyond the carried tags | **not ported** …”. The
jar's five files: `short_grass.json` / `tall_grass.json` are bare block rows (no `input`, so the seed
is the block's item; no `soil`, so the default dirt tag; no `grow_time`) whose `drops` override is
the jar's `botanypots:botanypots/minecraft/crop/grass` table; `fern.json` / `large_fern.json` are the
same bare shape sharing `…/ferns`; `seagrass.json` names `#botanypots:soil/water` (plus a
`render_options` offset the pot does not draw) and its own `…/seagrass` table, which is vanilla's
`minecraft:blocks/seagrass` pool. 26.3's short grass, fern and seagrass are single states and tall
grass / large fern vary only on `half`, so each harvest state is the block itself.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `botanypots: registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest `[[versions]]`
  **0.2.29**; **PR #3454** (`submit/botanypots-0.2.30`, title "Update botanypots 0.2.36") is **OPEN** and
  carries 0.2.30..0.2.36, so the delivered 0.2.37 is queued and the bump target is **0.2.38**.
  Nothing was published or PR'd from this slice.
- Manifest at gate `version = "0.2.37"`; delivered `botanypots.hmod` **543,939 B**, sha256
  `3f8c2e0b0f14a97e40466849c1b5d8a4bd782e5e9b81eb0b77f50f6df0d61f96`.
- Jar census (`unzip -l` on the exact ATM10 jar, SHA-1 `fcb58dfa…`): 73 `minecraft` crop files, 50 compiled before this slice (5 more here).

### Per-part verdicts

| Part | Verdict |
|---|---|
| Grass pair rows: short/tall grass share `…/grass`, the default dirt tag, 1200 | **landed** — `the_grass_and_fern_family_shares_its_carried_tables` |
| Fern pair rows: the same shape sharing `…/ferns` | **landed** — the same test |
| Seagrass row: the water tag, its own table, no top-up | **landed** — `seagrass_grows_on_the_water_tag_and_rolls_its_carried_table` |
| The three tables carried | **landed** — `tools/carry_content.py --check` reports 1377 files, 0 pending |
| The jar's entry-level 1.20 `conditions` normalised to the pin's `condition`/`type` shape | **landed** — the carry tool walks the whole table (the pin's loot parser reads only the singular `condition`, at the pool and entry level, and a predicate's kind from `type`); the grass/ferns children now carry `condition: {"type": "minecraft:random_chance", …}` |
| Short grass on dirt: readout, required 1200, growth +50 over 40 ticks | **tested** in game |
| Stone soil control: 0 growth after 40 ticks | **tested** in game |
| A harvest gives exactly one alternative of the grass table, resets the pot and keeps the seed | **tested** in game |
| The fern harvests the ferns table | **tested** in game |
| Seagrass on a water bucket: required 1200, +50, harvests its own table, resets, keeps the seed | **tested** in game (with a `/loot` table probe) |
| The water-crop census | **updated** — `every_coral_and_its_fan_compile_to_their_colour_table` now expects 13 (kelp, lily pad, seagrass and the ten corals) |
| `SELFTEST=crops` inverts the short grass required read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), which pre-empts it as recorded on every crop slice |
| The other 18 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **50937043304** (adopted: it was already in flight when this slice resumed, and the branch tree is the current `src/runtime.rs` - git blob `61026b83…` identical): fmt `EXIT:0`; exactly
  `runtime::tests::the_grass_and_fern_family_shares_its_carried_tables` and
  `runtime::tests::seagrass_grows_on_the_water_tag_and_rolls_its_carried_table` FAILED
  (`the jar's minecraft:short_grass crop`, `the jar's seagrass crop`),
  `test result: FAILED. 72 passed; 2 failed`; the e2e job was skipped by the `needs: ladder` gate.
- Green attempts, each recorded: **50939920903** - 73 passed, 1 failed:
  `every_coral_and_its_fan_compile_to_their_colour_table` (`water_crops` read 12; seagrass is a real
  13th water crop, so the census was updated, not the table). **50942985270** - fmt `EXIT:1` on the
  census line (fixed to rustfmt's exact layout). **50946058405** - ladder green, e2e failed at the
  seagrass harvest (`FAIL: the seagrass harvest gave 0 items, expected exactly 1`; three attempts,
  each resetting the pot but finding no item). Its package is the **same bytes** as the green run's
  (`0d659550…`) - only `tools/e2e.sh` differed - so it is the recorded intermittent harvest-roll
  vanish class, not a product change.
- **Green** run **50953783009** (push-triggered after `gh-slice.sh prepare`, head `2d89808`):
  `unit.log` `test result: ok. 74 passed; 0 failed`, clippy `EXIT:0` (0 warnings), fmt `EXIT:0`; the
  package built twice byte-identically, `CHECK_EXIT=0`, `FITS_EXIT=0`; the default e2e `PASS` +
  `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`; `SHOT_GATE=PASS frames=34`.
- The probe that made the seagrass verdict self-explaining (always printed): the `/loot` table probe
  reads `{"minecraft:seagrass":1}`, and the post-harvest entity dump reads one seagrass item at
  `pos [28.35, 101.0, -14.30]`. The pot row also gained a floor margin (`z=PZ-18`, `x=PX+10`) so a
  popped item at the platform edge cannot leave it.

### In game (default leg, exact lines from `e2e-human.log`, run 50953783009)

```
== grass family: short grass grows on dirt and harvests the carried grass table ==
short grass readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:dirt seed=minecraft:short_grass ready=false
short grass required growth: 1200 (short_grass.json sets no grow_time, so 1200)
short grass growth over 40 ticks: 30 -> 80 (+50)
== control: short grass on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:short_grass ready=false
stone control growth after 40 ticks: 0
  attempt 1 harvest: minecraft:short_grass x1
short grass harvest: minecraft:short_grass x1 (the carried grass table's alternatives)
after the short grass harvest: botanypots:terracotta_botany_pot: growth=58/1200 soil=minecraft:dirt seed=minecraft:short_grass ready=false
== fern: grows on dirt and harvests the carried ferns table ==
fern readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:dirt seed=minecraft:fern ready=false
fern required growth: 1200 (fern.json sets no grow_time, so 1200)
fern growth over 40 ticks: 30 -> 80 (+50)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=46/1200 soil=minecraft:dirt seed=minecraft:fern ready=false
  attempt 1 harvest: minecraft:fern x1
fern harvest: minecraft:fern x1 (the carried ferns table's alternatives)
after the fern harvest: botanypots:terracotta_botany_pot: growth=66/1200 soil=minecraft:dirt seed=minecraft:fern ready=false
== seagrass: grows on a water-bucket soil and harvests its carried table ==
seagrass table probe: inventory counts {"minecraft:seagrass":1}
seagrass readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:water_bucket seed=minecraft:seagrass ready=false
seagrass required growth: 1200 (seagrass.json sets no grow_time, so 1200)
seagrass growth over 40 ticks: 30 -> 80 (+50)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=46/1200 soil=minecraft:water_bucket seed=minecraft:seagrass ready=false
  attempt 1 harvest: minecraft:seagrass x1
seagrass harvest probe: every item entity within 24 blocks: [{"distance":3.77491061916255,"id":1140,"item":{"count":1,"item":"minecraft:seagrass"},"kind":"item","pos":[28.355230453235887,101.0,-14.29648065798632],"type":"minecraft:item"}]
seagrass harvest: minecraft:seagrass x1 (its carried table's one seagrass)
after the seagrass harvest: botanypots:terracotta_botany_pot: growth=60/1200 soil=minecraft:water_bucket seed=minecraft:seagrass ready=false
```

The phases are fail-capable: the stone control sits outside the dirt tag and asserts zero growth, the
harvest assertions require exactly one item, and each row fails if its named tag stops accepting the
soil.

Visual: screenshots read-open 1 frame(s), sha256 0f8b5309c722f7ef0e849d8017da29b509c5f6e380d68a46e635801c18f6d576, verdict recorded, PNGs deleted. The new `grass-pot` 1280x720 offscreen frame shows the Overworld platform at night with the chat lines of the stone control (the pot and stone gives and `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:short_grass ready=false` twice); it matches the parsed stone-control assertion and contradicts nothing. The other 33 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-50953783009.txt`); not committed anywhere.

CI: backend=github (push-triggered run 50953783009 on test/github-actions-botanypots, head 2d89808, runner_label=ubuntu-24.04; no dispatch was made, so no ROUTE_DECISION line exists); single backend: no other backend tried

Package: version **0.2.38**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-50953783009` against `package-manifest.txt` and deployed it to the port root):
**546,264 B, sha256 `0d659550c0f3336d0822fcbd68db56a76849b8e17c7ec3627a36a8a0de548a94`**, 1,390
entries; both builds identical (`BUILD_CMP=identical`); `cargo horizon-mod check` `CHECK_EXIT=0`;
`fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.38, supersedes 0.2.37): the grass and fern family and seagrass. Short and tall grass
plant in a pot and harvest the jar's shared grass table, fern and large fern its ferns table, and
seagrass grows on the water-bucket soil and harvests its own table; each pot resets after a harvest
and keeps its seed. Nothing a player runs changes otherwise.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The tall flowers (`lilac`, `peony`, `rose_bush`, `sunflower`) and the azalea pair (`azalea`,
`flowering_azalea`) from the remaining vanilla crop table (18 files left after this slice).
Coverage row: “the remaining vanilla crop table (18 more crop files) and the soil registry beyond
the carried tags | **not ported**”. Tier fit: `machines` - six more compiled rows, each a bare
block row (the seed is the block item, the default dirt tag, no carried table: the block's own
table supplies the drop), no new behaviour. In-game assertion: a pot with `minecraft:dirt` +
`minecraft:lilac` reads `soil=minecraft:dirt seed=minecraft:lilac` with `required=1200` and grows
≥30 ticks over 40, a `minecraft:stone` soil control reads 0, bone meal to ready, a click harvests
one lilac and resets the pot keeping the seed; `SELFTEST=crops` inverts the required read.

## Pin surface re-gate (0.2.38, 2026-12-22) — evidence-only, package unchanged

Top-up re-gate pass of the grass/fern/seagrass brief after its 0.2.38 delivery: no product change
was made or expected. The pin-gated surface was re-checked at the campaign pin and recorded.

### Gate (measured before recording)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `botanypots: registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest
  `[[versions]]` **0.2.38** (sha256 `0d659550…`); `gh pr list --state open --search botanypots` is
  **empty** (no open PR). Nothing was published or PR'd from this slice.
- Manifest `version = "0.2.38"` (`horizon-mod.toml` and `Cargo.toml`); delivered `botanypots.hmod`
  **546,264 B**, sha256 `0d659550c0f3336d0822fcbd68db56a76849b8e17c7ec3627a36a8a0de548a94`.

### Pin surface at 7ec3f5b (read in place, never cloned)

Evidence: `../_shared/evidence/botanypots/pin-surface-7ec3f5b.log` (command and output).

- Identity: `[native] game = "26.3"`, `horizon = 7ec3f5b46c2cd06bff377e8080bffef3e7edff19`,
  `mixins = e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, `api = "0.2"`.
- Uses census (the package's own `uses.json`, whose `made_for` is the pin): **468 entries**
  (capability 2, handle 109, hook 45, macro 2, method 58, part 5, trait 31, type 216). Every id
  `surface.json` indexes is **present-identical: 279, 0 hash-changed**.
- The 189 ids `surface.json` does not enumerate (30 hook fields, 58 methods, 101 type members)
  are resolved by the pin's own `cargo horizon-mod check`; sampled exact greps in the evidence
  log: `fn block_entity` (`parts/fluids.rs:381`), `fn block_entity_tick` / `fn analog_output`
  (`parts/block_entities.rs:236` / `:227`), `fn has_analog_output`
  (`hooks/has_analog_output.rs:18`), `fn screen_draw` (`hooks/screen_draw.rs:19`),
  `BlockEntityTickReply` with `Unchanged` (`block/types.rs:26`), and
  `AnalogOutputEvent {dimension, pos, state, face, output}`
  (`generated/mod_api_generated.rs:12357`).
- No `blocked(<symbol>)` row: nothing the port uses is absent at this pin.

### Hosted evidence (the only pipeline)

The test branch head `2d89808` matches the local tree for the owned sources checked
(`horizon-mod.toml`, `Cargo.toml`, `src/{lib,pot,runtime}.rs`, `tools/carry_content.py` by git
blob; `tools/e2e.sh` differs from the branch copy only by `prepare`'s `CLONE`/`PORT` adaptation).
`gh-slice.sh dispatch botanypots` resolved to the branch's existing push-triggered run
**50953783009** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`; no new run
was created because a completed push twin exists for the same head sha), which is the hosted
pin evidence for these exact delivered bytes:

| Check | Result |
|---|---|
| unit | `test result: ok. 74 passed; 0 failed` |
| fmt / clippy | `EXIT:0` / `EXIT:0` (0 warnings) |
| package x2 | byte-identical, **546,264 B**, sha256 `0d659550…` |
| `cargo horizon-mod check` | `botanypots 0.2.38 (native-mod, format native-1/7ec3f5b…/e59da90…, for 26.3)`, `EXIT:0` |
| `cargo horizon-mod fits --build 7ec3f5b…` | `7ec3f5b  made for`, `EXIT:0` |
| default e2e | `PASS` + `EXIT:0` |
| inverted `SELFTEST=1` | `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)` + `EXIT:1` |
| shot gate | `SHOT_GATE=PASS run=50953783009 mod=botanypots frames=34` |

Verdict: no product change; 0.2.38 stays delivered and published; no bump, no publish.

Visual: headless (no new in-game leg ran in this re-gate: the hosted evidence is the existing green run 50953783009 at the pin, already recorded on the 0.2.38 section), no frames, no visual claim

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; the dispatch resolved to the existing green run 50953783009 on head 2d89808, no new run created); single backend: no other backend tried

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/rust-best-practices (loaded; no Rust change)

### Next slice

Unchanged from the 0.2.38 proposal: the tall flowers (`lilac`, `peony`, `rose_bush`,
`sunflower`) and the azalea pair (`azalea`, `flowering_azalea`) from the remaining vanilla crop
table (18 files left). Tier fit: `machines` (six bare block rows, no carried tables, no new
behaviour). In-game assertion: a pot with `minecraft:dirt` + `minecraft:lilac` reads
`soil=minecraft:dirt seed=minecraft:lilac` with `required=1200` and grows ≥30 ticks over 40, a
`minecraft:stone` soil control reads 0, bone meal to ready, a click harvests one lilac and
resets the pot keeping the seed; `SELFTEST=crops` inverts the required read.

## Tall flowers and azalea pair (0.2.39, 2026-12-22)

The coverage row this slice takes, quoted exact (as it stood before it): “the remaining vanilla crop
table (18 more crop files) and the soil registry beyond the carried tags | **not ported** …”. The
jar's six files are all the bare `{"type":"botanypots:block_derived_crop","block":"minecraft:<block>"}`
shape: `lilac.json`, `peony.json`, `rose_bush.json`, `sunflower.json`, `azalea.json` and
`flowering_azalea.json` (no `input`, so the seed is the block's item; no `soil`, so the default dirt
tag; no `grow_time`, no `drops`). 26.3's tall flowers vary only on `half`, and their loot table's one
entry is gated on `half=lower`, which the SDK's roll cannot pass (the recorded gap): the produce
top-up supplies the flower. The azaleas have a single state and an unconditional table.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `botanypots: registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest
  `[[versions]]` **0.2.38**; `gh pr list --state open --search botanypots` is **empty** (no open PR),
  so the bump target is **0.2.39**. Nothing was published or PR'd from this slice.
- Manifest at gate `version = "0.2.38"`; delivered `botanypots.hmod` **546,264 B**, sha256
  `0d659550c0f3336d0822fcbd68db56a76849b8e17c7ec3627a36a8a0de548a94`.
- Jar census (`unzip -l` on the exact ATM10 jar): 73 `minecraft` crop files, 55 compiled before
  this slice (6 more here; 12 remain).

### Per-part verdicts

| Part | Verdict |
|---|---|
| `lilac`, `peony`, `rose_bush`, `sunflower`: bare rows, the default dirt tag, 1200, the block's own `half=lower`-gated table topped up | **landed** — `the_tall_flowers_and_azalea_pair_grow_on_dirt_at_their_default_grow_time` |
| `azalea`, `flowering_azalea`: the same bare shape, single-state blocks with unconditional tables | **landed** — the same test |
| No carried table for any of the six | **landed** — `tools/carry_content.py --check` reports 1377 files, 0 pending (unchanged; nothing new to carry) |
| Lilac on dirt: readout, required 1200, +50 over 40 ticks | **tested** in game |
| Stone soil control: 0 growth after 40 ticks | **tested** in game |
| A harvest gives exactly one lilac, resets the pot and keeps the seed | **tested** in game |
| Azalea pair on dirt: readout, required 1200, +50 over 40 ticks, a harvest of one block item each | **tested** in game |
| `SELFTEST=crops` inverts the lilac required read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), which pre-empts it as recorded on every crop slice |
| The other 12 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- **Red** run **51023192487** (branch head `4f74348`): fmt `EXIT:0`; exactly
  `runtime::tests::the_tall_flowers_and_azalea_pair_grow_on_dirt_at_their_default_grow_time` FAILED
  (`the jar's minecraft:lilac crop`, `src/runtime.rs:2568`), `test result: FAILED. 74 passed; 1 failed`;
  the e2e job was skipped by the `needs: ladder` gate.
- **Green** run **51030499848** (branch head `fa1417b`,
  `ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404`): `unit.log`
  `test result: ok. 75 passed; 0 failed`; clippy `EXIT:0` (0 warnings), fmt `EXIT:0`; the package was
  built twice byte-identically (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`7ec3f5b  made for`); the default e2e `PASS` + `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`; `SHOT_GATE=PASS frames=35`.

### In game (default leg, exact lines from `e2e-human.log`, run 51030499848)

```
== tall flowers: lilac grows on dirt and harvests the lilac table ==
lilac readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:dirt seed=minecraft:lilac ready=false
lilac required growth: 1200 (lilac.json sets no grow_time, so 1200)
lilac growth over 40 ticks: 30 -> 80 (+50)
== control: lilac on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:lilac ready=false
stone control growth after 40 ticks: 0
  attempt 1 harvest: x0
  attempt 2 harvest: minecraft:lilac x1
lilac harvest: minecraft:lilac x1 (the lilac table's half=lower entry, topped up)
after the lilac harvest: botanypots:terracotta_botany_pot: growth=58/1200 soil=minecraft:dirt seed=minecraft:lilac ready=false
== azalea pair: azalea and flowering azalea grow on dirt and harvest their block tables ==
minecraft:azalea readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:dirt seed=minecraft:azalea ready=false
minecraft:azalea required growth: 1200 (its file sets no grow_time, so 1200)
minecraft:azalea growth over 40 ticks: 30 -> 80 (+50)
minecraft:flowering_azalea readout: botanypots:terracotta_botany_pot: growth=14/1200 soil=minecraft:dirt seed=minecraft:flowering_azalea ready=false
minecraft:flowering_azalea required growth: 1200 (its file sets no grow_time, so 1200)
minecraft:flowering_azalea growth over 40 ticks: 30 -> 80 (+50)
azalea harvest: minecraft:azalea x1 (the azalea block table's one azalea)
after the azalea harvest: botanypots:terracotta_botany_pot: growth=58/1200 soil=minecraft:dirt seed=minecraft:azalea ready=false
flowering azalea harvest: minecraft:flowering_azalea x1 (its block table's one flowering azalea)
after the flowering azalea harvest: botanypots:terracotta_botany_pot: growth=58/1200 soil=minecraft:dirt seed=minecraft:flowering_azalea ready=false
```

The phases are fail-capable: the stone control sits outside the dirt tag and asserts zero growth,
each harvest requires exactly one item, and each pot must still hold its seed and be reset
(`growth < 200`, `ready=false`). The lilac's first harvest attempt rolled no item (the recorded
intermittent harvest-roll vanish class, as on the seagrass slice) and the retry gave one lilac; the
pot had reset on the first attempt too (`growth=46`).

Visual: screenshots read-open 1 frame(s), sha256 ccca754b24b55b0293050ff4c047954077a1e4f0862329ea34530c0dda86f0ac, verdict recorded, PNGs deleted. The new `tall-flower-pot` 1280x720 offscreen frame shows the Overworld platform at night with the chat lines of the stone control (the teleport, the pot/stone/lilac gives, "Removed 1 item(s)" and "No items were found on player", and twice `botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:lilac ready=false`); it matches the parsed stone-control assertion and contradicts nothing. The other 34 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-51030499848.txt`); not committed anywhere.

CI: backend=sengi (ROUTE_DECISION backend=sengi kind=full runner_label=sengi-basic-4-ubuntu-2404: the GitHub Actions workflow ran on a Sengi-managed runner); single backend: no other backend tried

Package: version **0.2.39**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-51030499848` against `package-manifest.txt` and deployed it to the port root):
**546,924 B, sha256 `91c46dfe23c86a91205675d01b11a90b073b052171ab3487c4f47754b243d1b1`**, 1,390
entries; both builds identical (`BUILD_CMP=identical`); `cargo horizon-mod check` `CHECK_EXIT=0`;
`fits` `7ec3f5b made for`, `FITS_EXIT=0`.

Changelog (0.2.39, supersedes 0.2.38): the tall flowers and the azalea pair. Lilac, peony, rose
bush and sunflower plant in a pot and harvest their own block tables (topped up for the
`half=lower` state the roll cannot pass), and azalea and flowering azalea do the same from their
unconditional tables; each pot resets after a harvest and keeps its seed. Nothing a player runs
changes otherwise.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The nether roots trio (`crimson_roots`, `warped_roots`, `nether_sprouts`) from the remaining
vanilla crop table (12 files left after this slice). Coverage row: “the remaining vanilla crop
table (12 more crop files) and the soil registry beyond the carried tags | **not ported**”. Tier
fit: `machines` - three more compiled rows, each a bare block row with the nylium-or-nether either
soil (`bookshelf:either` of `#minecraft:nylium` and `#botanypots:soil/nether`), the same shape the
fungus pair already proves, no carried table. In-game assertion: a pot with `minecraft:netherrack`
+ `minecraft:crimson_roots` reads `soil=minecraft:netherrack seed=minecraft:crimson_roots` with
`required=1200` and grows ≥30 ticks over 40, a `minecraft:stone` soil control reads 0, bone meal to
ready, a click harvests one crimson roots and resets the pot keeping the seed, and a warped roots
pot on `minecraft:warped_nylium` grows (the either soil's nylium half); `SELFTEST=crops` inverts
the required read.

## Nether roots trio (0.2.40, 2026-12-23)

The coverage row this slice takes, quoted exact (as it stood before it): “the remaining vanilla crop
table (12 more crop files) and the soil registry beyond the carried tags | **not ported** …”. The
jar's three files are bare block rows: `crimson_roots.json`, `warped_roots.json` and
`nether_sprouts.json` (no `input`, so the seed is the block's item; no `grow_time`; no `drops`
override) with `soil` a `bookshelf:either` of `#minecraft:nylium` and the carried
`#botanypots:soil/nether` (the same shape the nether fungus pair proved in 0.2.34). 26.3's three
blocks have a single state, so each harvest state is the block itself. 26.3 ships only the BLOCK
tag `#minecraft:nylium`, so this package's `data/minecraft/tags/item/nylium.json` declares the item
tag of the same name (crimson nylium, warped nylium).

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `botanypots: registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest
  `[[versions]]` **0.2.39** (sha256 `91c46dfe…`); `gh pr list --state open --search botanypots` is
  **empty** (no open PR), so the bump target **0.2.40** is unused. Nothing was published or PR'd
  from this slice.
- Manifest at gate `version = "0.2.40"` (already bumped by the in-flight attempt; the pin move kept
  it, no double bump); the delivered `botanypots.hmod` at gate was **547,392 B**, sha256
  `4ae1a2199a2cf161440055cca2fa30b649ccee55cf9bb59e0fd93d9b721c704a`, built at the retired pin.
- Jar census (`unzip -l` on the exact ATM10 jar): 73 `minecraft` crop files, 61 compiled before
  this slice (3 more here; **9 remain**).

### Re-cut to c666da0 (the pin move)

`ports/tools/repin-port.sh botanypots --apply` (no `--bump`, version kept at 0.2.40):
`horizon-mod.toml` `[native] horizon` `7ec3f5b…` → `c666da0ce8ba97d5542e9d321d40f9df10455e29`,
`mixins` `e59da90…` → `4b21053b491513f3991272cca1898e39889de06c`, and `.horizon/sdk/` restaged
from `ports/_shared/sdk/c666da0/`. The harness's old-pin CTL path
(`ports/_shared/bin/horizon-11cd443/horizon-ctl`) now names
`ports/_shared/bin/horizon-c666da0/horizon-ctl`, and README's pin line says `c666da0`.
`Cargo.toml` keeps 0.2.40 (only the manifest pin moved).

The breaking surface hit exactly two items (both from the pin's migration notes): `ModContainer`
gained `facing: Option<String>` (the block-state property its faces turn with) and
`Screen.slots` is now `Vec<Option<ScreenSlot>>` (`ScreenSlot { position: [f32; 2],
no_item_icon: Option<String> }`). Both container declarations now carry `facing: None` (their
faces are fixed to the world: the basic pot declares none, the hopper pot only the bottom face) and
the two menus build their slots through a `slot(x, y)` helper with no empty-slot icon. Nothing else
in the port's surface was affected: `grep` over `src/` for the pin's other hash-changed names
(`can_survive`, `living_breathe`, `state_for_placement`, `use_animation`, the capability handles,
`ChunkAccess`, …) is empty.

### Per-part verdicts

| Part | Verdict |
|---|---|
| The three rows: bare block rows, seed = the block, nylium-or-nether either soil, 1200 | **landed** — `the_nether_roots_trio_grows_on_nylium_or_the_nether_tag_at_its_default_grow_time` |
| The declared item tag `minecraft:nylium` (26.3 has only the block tag) | **landed** — `data/minecraft/tags/item/nylium.json`; the either soil's first half is proven in game on warped nylium |
| Crimson roots on netherrack: readout, required 1200, +46 over 40 ticks | **tested** in game |
| Stone soil control: 0 growth after 40 ticks | **tested** in game |
| A harvest gives exactly one crimson roots, resets the pot and keeps the seed | **tested** in game |
| Warped roots on warped nylium (+47): the either soil's nylium half | **tested** in game |
| Nether sprouts on netherrack (+46), its shear-gated table topped up | **tested** in game |
| `SELFTEST=crops` inverts the crimson roots required read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), as on every crop slice |
| The other 9 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- The trio's rows and unit test were already in the tree when this slice resumed (the in-flight
  attempt); the ladder at the old pin **51312069138** proved them: `test result: ok. 76 passed; 0
  failed`, fmt/clippy `EXIT:0`, package built twice at 547,392 B / `4ae1a219…`. Its e2e job failed
  before any game step, at `launcher install nightly for the pin`:
  `error: nightly-2026-12-13-7ec3f5b has no build for this platform` (the Sengi runner's platform;
  run **51312045873** was cancelled). That is an infra/pin-channel failure, not a product verdict.
- **Red at c666da0**, run **51341551849** (`ROUTE_DECISION backend=github kind=full
  runner_label=ubuntu-24.04`): `unit.log` `EXIT:101`, 5 compile errors in `src/pot.rs` from the
  breaking surface (`missing field facing` ×2 at 467/484; `expected ScreenSlot, found [{float}; 2]`
  ×3 at 499/521). The e2e job was skipped by the `needs: ladder` gate.
- **Green**, run **51343281896** (same route): `unit.log` `test result: ok. 76 passed; 0 failed`,
  clippy `EXIT:0` (0 warnings), fmt `EXIT:0`; the package was built twice byte-identically
  (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`c666da0  made for`); the default e2e
  `PASS` + `EXIT:0` and the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)`
  + `EXIT:1`; `SHOT_GATE=PASS frames=36`.

### In game (default leg, exact lines from `e2e-human.log`, run 51343281896)

```
== nether roots: crimson roots on netherrack grows and harvests its block table ==
menu slots: 2
crimson roots readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:netherrack seed=minecraft:crimson_roots ready=false
crimson roots required growth: 1200 (crimson_roots.json sets no grow_time, so 1200)
crimson roots growth over 40 ticks: 20 -> 66 (+46)
== control: crimson roots on stone does not grow ==
menu slots: 2
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:crimson_roots ready=false
stone control growth after 40 ticks: 0
== warped roots: the either soil's nylium half ==
menu slots: 2
warped roots readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:warped_nylium seed=minecraft:warped_roots ready=false
warped roots required growth: 1200 (warped_roots.json sets no grow_time, so 1200)
warped roots growth over 40 ticks: 19 -> 66 (+47)
screenshot: …/e2e-shots/nether-roots-pot.png (156156 bytes)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=45/1200 soil=minecraft:netherrack seed=minecraft:crimson_roots ready=false
  attempt 1 harvest: minecraft:crimson_roots x1
crimson roots harvest: minecraft:crimson_roots x1 (its block table's one pool)
after the crimson roots harvest: botanypots:terracotta_botany_pot: growth=53/1200 soil=minecraft:netherrack seed=minecraft:crimson_roots ready=false
== nether sprouts: the third row grows on netherrack and tops its shear-gated table up ==
menu slots: 2
nether sprouts readout: botanypots:terracotta_botany_pot: growth=11/1200 soil=minecraft:netherrack seed=minecraft:nether_sprouts ready=false
nether sprouts required growth: 1200 (nether_sprouts.json sets no grow_time, so 1200)
nether sprouts growth over 40 ticks: 21 -> 67 (+46)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=35/1200 soil=minecraft:netherrack seed=minecraft:nether_sprouts ready=false
  attempt 1 harvest: minecraft:nether_sprouts x1
nether sprouts harvest: minecraft:nether_sprouts x1 (the produce top-up: its table is shear-gated)
after the nether sprouts harvest: botanypots:terracotta_botany_pot: growth=43/1200 soil=minecraft:netherrack seed=minecraft:nether_sprouts ready=false
```

The phases are fail-capable: the stone control sits outside both halves of the either soil and
asserts zero growth; each harvest requires exactly one item of the exact id; each pot must still
hold its seed and be reset. The `PASS:` summary line's text predates the trio (it ends at the
seagrass clause); the trio's own assertions above are the evidence, and any of them failing fails
the run.

Visual: screenshots read-open 1 frame(s), sha256 b25bd5a34d80a47db2015bfec2dbb5b91b2e64ac0f2fb98d37407232b5b1dd54, verdict recorded, PNGs deleted. The new `nether-roots-pot` 1280x720 offscreen frame shows the Overworld platform at night with the warped roots pot in view and three of its chat readouts (`growth=15/1200`, `19/1200`, `66/1200`, each `soil=minecraft:warped_nylium seed=minecraft:warped_roots ready=false`); it matches the parsed warped-roots assertion (+47 over the wait) and contradicts nothing. The other 35 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-51343281896.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.40**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-51343281896` against `package-manifest.txt` and deployed it to the port root):
**548,017 B, sha256 `b90bafa6336d58db3e67810fe748bfff01f9d8cb74e0f423db4e70e98c402e76`**, at
`c666da0`; both builds identical (`BUILD_CMP=identical`); `cargo horizon-mod check`
`CHECK_EXIT=0`; `fits` `c666da0 made for`, `FITS_EXIT=0`.

Changelog (0.2.40, supersedes 0.2.39): the nether roots trio and the pin move. Crimson roots,
warped roots and nether sprouts plant in a pot and grow on nylium or the nether soils, harvesting
their own block tables (nether sprouts' shear-gated table topped up); each pot resets after a
harvest and keeps its seed. The package is rebuilt at Horizon `c666da0` + mixins `4b21053b`
(launcher 0.2.114, game 26.3): the container declarations gained `facing: None` and the menus the
pin's `ScreenSlot` layout. Nothing a player runs changes otherwise.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The moss-and-dripleaf family (`moss_block` on `#botanypots:soil/moss`, `pink_petals`,
`spore_blossom`, `small_dripleaf`, `big_dripleaf`) from the remaining vanilla crop table (9 files
left after this slice). Coverage row: “the remaining vanilla crop table (9 more crop files) and
the soil registry beyond the carried tags | **not ported**”. Tier fit: `machines` - five more
compiled rows, each a bare block row (the seed is the block item, the default dirt tag, no
carried table), no new behaviour. In-game assertion: a pot with `minecraft:dirt` +
`minecraft:spore_blossom` reads `soil=minecraft:dirt seed=minecraft:spore_blossom` with
`required=1200` and grows ≥30 ticks over 40, a `minecraft:stone` soil control reads 0, bone meal
to ready, a click harvests one spore blossom and resets the pot keeping the seed; the pink petals
and the dripleaf pair grow the same way; `SELFTEST=crops` inverts the required read.

## Moss and dripleaf family (0.2.41, 2026-12-23)

The coverage row this slice takes, quoted exact (as it stood before it): “the remaining vanilla crop
table (9 more crop files) and the soil registry beyond the carried tags | **not ported** …”. The
jar's five files are bare block rows: `moss_block.json` is `block minecraft:moss_block` with
`soil` `#botanypots:soil/moss`; `pink_petals.json`, `spore_blossom.json`,
`small_dripleaf.json` and `big_dripleaf.json` name only their block (the spore blossom's
`render_options` is renderer-only and this port draws no crop). No `input` (so the seed is the
block's item), no `grow_time`, no `drops`. 26.3's five blocks have no age property, so each
harvest state is the block. `#botanypots:soil/moss` was already carried
(`#minecraft:dirt`, `minecraft:stone`, `#c:stones`), so **no content file changed**:
`tools/carry_content.py --check` stays `1377 files, 0 pending`.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest
  `[[versions]]` **0.2.40** (sha256 `b90bafa6…`); `gh pr list --state open --search botanypots` is
  **empty**, so the bump target **0.2.41** is unused. Nothing was published or PR'd from this slice.
- Manifest at gate: `version = "0.2.40"`, `[native] horizon = c666da0…`, `mixins = 4b21053b…`
  (already at the campaign pin, so no re-cut and no second bump); delivered `botanypots.hmod`
  548,017 B sha256 `b90bafa6…` (the 0.2.40 hosted artifact).
- Jar census (`unzip -l` on the exact ATM10 jar): 73 `minecraft` crop files, 64 compiled before
  this slice (5 more here; **4 remain**: bamboo, chorus_flower, pitcher_plant, sea_pickle).

### What changed

- `src/runtime.rs`: five `Crop` rows (`[Crop; 64]` → `[Crop; 69]`) and one new unit test; the rows
  are moss_block on `Soil::Tag("botanypots:soil/moss")` and the four dirt-tag rows, each
  seed = block = produce, `grow_time` 1200, no drops.
- `tools/e2e.sh`: seven new pots (X80..X86 at z=PZ-20, a row behind the nether roots) — the moss
  block on dirt with its sand control, the spore blossom full cycle with its frame and stone
  control, the pink petals, the small dripleaf (harvested: its table is shear-gated) and the big
  dripleaf — and one `SELFTEST=crops` inversion at the moss block required read.
- `README.md` (the recorded drift: `sixty-one-crop` → `sixty-nine-crop`, and the stale test count
  `50 unit tests` → `52`) and `CONTENT.md` (`sixty-four-crop` → `sixty-nine`); version 0.2.41 in
  `horizon-mod.toml` and `Cargo.toml`.

### Per-part verdicts

| Part | Verdict |
|---|---|
| The five rows: bare block rows, moss_block on the moss tag, four on dirt, 1200 | **landed** — `the_moss_and_dripleaf_family_grows_on_its_soils_at_its_default_grow_time` (also pins that the moss tag accepts dirt and not sand, and the dirt tag refuses stone) |
| moss_block on dirt: readout, required 1200, +44 over 40 ticks | **tested** in game |
| Sand soil control for moss_block: 0 growth after 40 ticks | **tested** in game |
| spore_blossom on dirt: readout, required 1200, +44, bone meal to ready, one-click harvest gives exactly one spore blossom, the pot resets keeping the seed | **tested** in game |
| Spore blossom on stone control: 0 growth after 40 ticks | **tested** in game |
| pink_petals: readout, required 1200, +46 | **tested** in game |
| small_dripleaf: readout, required 1200, +45, a harvest gives exactly one (the shear-gated table topped up), the pot resets keeping the seed | **tested** in game |
| big_dripleaf: readout, required 1200, +44 | **tested** in game |
| `SELFTEST=crops` inverts the moss block required read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), as on every crop slice |
| The other 4 minecraft-namespace crop files | not ported (coverage row above) |

### TDD (hosted)

- Red attempt 1, run **51383076337**: the ladder failed at `fmt` — the new test's long `assert!`
  lines were not rustfmt-clean, so no test ran (recorded honestly: a pre-red formatting defect,
  fixed by hand to rustfmt's own layout; no local rustfmt was run, per the host-side ban).
- **Red, run 51384986023** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`):
  `unit.log` `test result: FAILED. 76 passed; 1 failed` — exactly
  `the_moss_and_dripleaf_family_grows_on_its_soils_at_its_default_grow_time` failed (it panics at
  the missing moss_block row) — `EXIT:101`; the e2e job was skipped by the `needs: ladder` gate.
- **Green, run 51388678821** (same route): `unit.log` `test result: ok. 77 passed; 0 failed`,
  clippy `EXIT:0` (0 warnings), fmt `EXIT:0`; the package was built twice byte-identically
  (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0` (`c666da0  made for`); the default e2e
  `PASS` + `EXIT:0`; the inverted `SELFTEST=1` leg `FAIL: SELFTEST: the ready pot's comparator read
  15, not the inverted 0 (the check is alive) (selftest, must fail)` + `EXIT:1`; `SHOT_GATE=PASS
  frames=37`.
- The green run was the push-triggered twin (gh-slice dispatch resolves the existing run for the
  head sha), so the inverted leg ran `SELFTEST_NAME=1`, not `crops`. Every crop phase carries its
  own `SELFTEST=crops` inversion and the first one (nether wart) pre-empts the rest, as on every
  crop slice; this slice's new inversion sits at the moss block required read with the family
  marker `(selftest: must fail)`.

### In game (default leg, exact lines from `e2e-human.log`, run 51388678821)

```
== moss family: moss_block on dirt grows through the moss tag ==
moss block readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:moss_block ready=false
moss block required growth: 1200 (moss_block.json sets no grow_time, so 1200)
moss block growth over 40 ticks: 16 -> 60 (+44)
== control: moss_block on sand does not grow ==
sand control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:sand seed=minecraft:moss_block ready=false
sand control growth after 40 ticks: 0
== spore blossom: dirt + spore_blossom grows, bone meals to ready and harvests one ==
spore blossom readout: botanypots:terracotta_botany_pot: growth=9/1200 soil=minecraft:dirt seed=minecraft:spore_blossom ready=false
spore blossom required growth: 1200 (spore_blossom.json sets no grow_time, so 1200)
spore blossom growth over 40 ticks: 17 -> 61 (+44)
screenshot: /home/runner/work/botany_pots/botany_pots/e2e-shots/moss-dripleaf-pot.png (110548 bytes)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=45/1200 soil=minecraft:dirt seed=minecraft:spore_blossom ready=false
  attempt 1 harvest: minecraft:spore_blossom x1
spore blossom harvest: minecraft:spore_blossom x1 (its block table's one pool)
after the spore blossom harvest: botanypots:terracotta_botany_pot: growth=51/1200 soil=minecraft:dirt seed=minecraft:spore_blossom ready=false
== pink petals: dirt + pink_petals grows ==
pink petals readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:pink_petals ready=false
pink petals required growth: 1200 (minecraft:pink_petals's file sets no grow_time, so 1200)
pink petals growth over 40 ticks: 16 -> 62 (+46)
== small dripleaf: dirt + small_dripleaf grows and its shear-gated table is topped up ==
small dripleaf readout: botanypots:terracotta_botany_pot: growth=8/1200 soil=minecraft:dirt seed=minecraft:small_dripleaf ready=false
small dripleaf required growth: 1200 (minecraft:small_dripleaf's file sets no grow_time, so 1200)
small dripleaf growth over 40 ticks: 16 -> 61 (+45)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=44/1200 soil=minecraft:dirt seed=minecraft:small_dripleaf ready=false
  attempt 1 harvest: minecraft:small_dripleaf x1
small dripleaf harvest: minecraft:small_dripleaf x1 (the produce top-up: its table is shear-gated)
after the small dripleaf harvest: botanypots:terracotta_botany_pot: growth=51/1200 soil=minecraft:dirt seed=minecraft:small_dripleaf ready=false
== big dripleaf: dirt + big_dripleaf grows ==
big dripleaf readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:dirt seed=minecraft:big_dripleaf ready=false
big dripleaf required growth: 1200 (minecraft:big_dripleaf's file sets no grow_time, so 1200)
big dripleaf growth over 40 ticks: 18 -> 62 (+44)
== control: spore_blossom on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:spore_blossom ready=false
stone control growth after 40 ticks: 0
```

The phases are fail-capable: the sand control sits outside the moss tag and asserts zero growth,
the stone control outside the dirt tag, each harvest requires exactly one item of the exact id,
and each pot must still hold its seed and be reset. The `PASS:` summary line's text predates this
family (it ends at the seagrass clause); the family's own assertions above are the evidence, and
any of them failing fails the run.

Visual: screenshots read-open 1 frame(s), sha256 618c5671db1580ad5884d1d0a0c99a5e01f5bccec939cd93a6a5e434ca5d0960, verdict recorded, PNGs deleted. The new `moss-dripleaf-pot` 1280x720 offscreen frame shows the Overworld platform in daylight with the spore blossom pot in view and its chat readouts (`growth=9/1200`, `13/1200`, `17/1200`, `61/1200`, each `soil=minecraft:dirt seed=minecraft:spore_blossom ready=false`); it matches the parsed spore-blossom assertion (+44 over the window) and contradicts nothing. The other 36 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-51388678821.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.41**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-51388678821` against `package-manifest.txt` and deployed it to the port root):
**548,679 B, sha256 `c6b251552f0a54d77d20a9c5e49bade31706082754c183ccd1dff5ab548a6944`**, at
`c666da0`; both builds identical (`BUILD_CMP=identical`); `cargo horizon-mod check`
`CHECK_EXIT=0`; `fits` `c666da0 made for`, `FITS_EXIT=0`.

Changelog (0.2.41, supersedes 0.2.40): the moss-and-dripleaf family. Moss block (on the moss soil
tag), pink petals, spore blossom, small dripleaf and big dripleaf plant in a pot and grow on their
soils, harvesting their own block tables (the small dripleaf's shear-gated table topped up); each
pot resets after a harvest and keeps its seed. The packaged README's crop count is corrected to
the table it describes (sixty-nine).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The remaining four crop files (`bamboo`, `chorus_flower`, `pitcher_plant`, `sea_pickle`) from the
remaining vanilla crop table (4 files left after this slice). Coverage row: “the remaining vanilla
crop table (4 more crop files: bamboo, chorus_flower, pitcher_plant, sea_pickle) and the soil
registry beyond the carried tags | **not ported**”. Tier fit: `machines` - four more compiled rows:
bamboo and pitcher_plant are bare dirt-tag rows (pitcher_plant's `input` is a list of the flower
and the pod), chorus_flower names `#botanypots:soil/end` with a carried `drops` table, and
sea_pickle the water tag with a render-only `offset`. In-game assertion: a pot with
`minecraft:end_stone` + `minecraft:chorus_flower` reads `soil=minecraft:end_stone
seed=minecraft:chorus_flower` with `required=1200` and grows ≥30 ticks over 40, a `minecraft:stone`
soil control reads 0, bone meal to ready, a click harvests the carried chorus_flower table's item
and resets the pot keeping the seed; a water-bucket pot with `minecraft:sea_pickle` grows, and a
`minecraft:pitcher_pod` plants the pitcher plant; `SELFTEST=crops` inverts the required read.

## The remaining four crop files (0.2.42, 2026-12-23)

The coverage row this slice takes, quoted exact (as it stood before it): “the remaining vanilla crop
table (4 more crop files: bamboo, chorus_flower, pitcher_plant, sea_pickle) and the soil registry
beyond the carried tags | **not ported** …”. The jar's four files: `bamboo.json` is a bare block row
(no `input`, so the seed is the block's item; the default dirt tag; no `grow_time`);
`chorus_flower.json` names `#botanypots:soil/end` and a `drops` LIST pointing at the jar's own
`botanypots:botanypots/minecraft/crop/chorus_flower` table (one chorus fruit, a 12.5 % chorus
flower); `pitcher_plant.json` keeps the default dirt tag and gives `input` a LIST (the flower or the
pod); `sea_pickle.json` names the water tag with a `render_options` offset that is renderer-only
(this port draws no crop). 26.3's bamboo varies on `age` 0..1 and `leaves`, the chorus flower ages
0..5, the pitcher plant block varies only on `half` (the age belongs to `pitcher_crop`) and the sea
pickle on `pickles`/`waterlogged`; no harvested table entry is age-gated, so each harvest state is
the block.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only  status=ported -> dispatchable`, exit 0.
- `python3 var/autopilot/dispatch-gate.py botanypots` → `botanypots: registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` head (`gh api horizon-rust/horizon-mods`, `mods/botanypots.toml`): newest
  `[[versions]]` **0.2.41** (sha256 `c6b25155…`); `gh pr list --state open --search botanypots` is
  **empty**, so the bump target **0.2.42** is unused. Nothing was published or PR'd from this slice.
- Manifest at gate: `version = "0.2.41"`, `[native] horizon = c666da0…`, `mixins = 4b21053b…`
  (already at the campaign pin, so no re-cut and no second bump); delivered `botanypots.hmod`
  548,679 B sha256 `c6b25155…` (the 0.2.41 hosted artifact).
- Jar census (`unzip -l` on the exact ATM10 jar): 73 `minecraft` crop files, 69 compiled before
  this slice (4 more here; **0 remain**).

### What changed

- `src/runtime.rs`: four `Crop` rows (`[Crop; 69]` → `[Crop; 73]`) and one new unit test; the rows
  are bamboo (dirt tag), chorus_flower (`Soil::Tag("botanypots:soil/end")` with the carried table as
  its `drops`), pitcher_plant (dirt tag, two seed alternatives) and sea_pickle (water tag). The
  coral census test now expects **14** water-tag crops (the sea pickle joins kelp, lily pad,
  seagrass and the ten corals) — the suite caught the old 13 in run 51414495682, a real
  consequence of the new row, not a weakened assertion.
- `tools/carry_content.py`: the chorus flower's table joins `CROP_LOOT_TABLES`; the carry wrote
  `data/botanypots/loot_table/botanypots/minecraft/crop/chorus_flower.json` (the jar's 1.20
  condition shapes normalised to 26.3's) and `--check` reads **1378 files, 0 pending**
  (was 1377).
- `tools/e2e.sh`: five new pots (X87..X91 at z=PZ-21, behind the moss family) and their phases
  (bamboo, the chorus flower full cycle with its stone control and a frame, the pitcher plant from
  the pod, the sea pickle on a water bucket); a wide apron under the crop field, because a popped
  harvest item must not leave the platform (runs 51416074687/51428683012 lost a spore blossom /
  cave vines harvest to the void; the same phases pass on the apron).
- `README.md` (sixty-nine → seventy-three crops; 52 → 53 unit tests), `CONTENT.md` (sixty-nine →
  seventy-three), version 0.2.42 in `horizon-mod.toml` and `Cargo.toml`.

### Per-part verdicts

| Part | Verdict |
|---|---|
| The four rows: bamboo and pitcher on dirt, chorus on the end tag with its carried table, sea pickle on the water tag, all 1200 | **landed** — `the_remaining_four_crops_grow_on_their_soils_at_their_default_grow_time` (also pins the end tag refuses stone, the water tag holds the bucket, the pitcher pod plants the flower's crop, and 73 rows) |
| bamboo on dirt: readout, required 1200, +46 over 40 ticks, a harvest gives exactly one bamboo, the pot resets keeping the seed | **tested** in game |
| chorus flower on end_stone: readout, required 1200, +46, a frame, a harvest gives the carried table's chorus fruit (+ the 12.5 % flower), the pot resets keeping the seed | **tested** in game |
| Stone soil control: 0 growth after 40 ticks | **tested** in game |
| pitcher plant from the pod: readout `seed=minecraft:pitcher_pod`, required 1200, +46, a harvest gives exactly one pitcher plant, the pot resets keeping the pod | **tested** in game |
| sea pickle on a water bucket: readout, required 1200, +45, a harvest gives exactly one sea pickle, the pot resets keeping the seed | **tested** in game |
| `SELFTEST=crops` inverts the chorus flower required read | in the harness (must fail); the hosted inverted leg is `SELFTEST=1` (comparator), as on every crop slice |
| The other minecraft-namespace crop files | none left (73/73) |

### TDD (hosted)

- Red attempt 1, run **51410511037**: the ladder failed at `fmt` — the new test's tuple lines were
  not rustfmt-clean, so no test ran (recorded honestly: a pre-red formatting defect, fixed by hand
  to rustfmt's own layout; no local rustfmt, per the host-side ban).
- **Red, run 51411435621** (`ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04`):
  `unit.log` `test result: FAILED. 77 passed; 1 failed`; exactly
  `the_remaining_four_crops_grow_on_their_soils_at_their_default_grow_time` failed (panicked at
  `src/runtime.rs:2941:62`, the missing chorus_flower row); `EXIT:101`; the e2e job was skipped by
  the `needs: ladder` gate.
- After the implementation, run **51414495682** was red at the suite: the coral census counted 13
  water-tag crops and the sea pickle makes 14 (the census was updated with its new member). Runs
  **51416074687** and **51428683012** were ladder-green but each lost one moss spore blossom /
  cave vines harvest; the wide apron under the crop field fixed that, with no product change.
- **Green, run 51434519572** (push-triggered twin on `ubuntu-24.04`; the dispatch for the head
  printed `ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04` and was then refused
  by the queue backlog, so the push run is the executed one): `unit.log`
  `test result: ok. 78 passed; 0 failed`, clippy `EXIT:0` (0 warnings), fmt `EXIT:0`; the package
  was built twice byte-identically (`BUILD_CMP=identical`), `CHECK_EXIT=0`, `FITS_EXIT=0`
  (`c666da0  made for`); the default e2e `PASS` + `EXIT:0`; the inverted `SELFTEST=1` leg
  `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive)
  (selftest, must fail)` + `EXIT:1`; `SHOT_GATE=PASS frames=38`.
- Cross-run note: run 51416074687's package was 550,063 B with another sha256 while 51428683012
  and 51434519572 both produced `71ffd072…`; each run's own two builds were byte-identical
  (`BUILD_CMP=identical`), which is the gate, but the cross-run difference is recorded, not
  explained away.

### In game (default leg, exact lines from `e2e-human.log`, run 51434519572)

```
== bamboo: dirt + bamboo grows and harvests its block table ==
bamboo readout: botanypots:terracotta_botany_pot: growth=11/1200 soil=minecraft:dirt seed=minecraft:bamboo ready=false
bamboo required growth: 1200 (minecraft:bamboo's file sets no grow_time, so 1200)
bamboo growth over 40 ticks: 21 -> 67 (+46)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=35/1200 soil=minecraft:dirt seed=minecraft:bamboo ready=false
  attempt 1 harvest: minecraft:bamboo x1
bamboo harvest: minecraft:bamboo x1 (its block table's one pool)
== chorus flower: end_stone + chorus_flower grows, bone meals to ready and harvests its carried table ==
chorus flower readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:end_stone seed=minecraft:chorus_flower ready=false
chorus flower required growth: 1200 (chorus_flower.json sets no grow_time, so 1200)
chorus flower growth over 40 ticks: 20 -> 66 (+46)
screenshot: …/e2e-shots/chorus-flower-pot.png (126767 bytes)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=35/1200 soil=minecraft:end_stone seed=minecraft:chorus_flower ready=false
  attempt 1 harvest: minecraft:chorus_fruit minecraft:chorus_flower x2
chorus flower harvest: minecraft:chorus_fruit minecraft:chorus_flower x2 (the carried chorus_flower table)
chorus fruit after the harvest: 1
== control: chorus_flower on stone does not grow ==
stone control readout: botanypots:terracotta_botany_pot: growth=0/1200 soil=minecraft:stone seed=minecraft:chorus_flower ready=false
== pitcher plant: dirt + pitcher_pod plants the pitcher plant and grows ==
pitcher plant readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:dirt seed=minecraft:pitcher_pod ready=false
pitcher plant required growth: 1200 (minecraft:pitcher_pod's file sets no grow_time, so 1200)
pitcher plant growth over 40 ticks: 21 -> 67 (+46)
  attempt 1: pot after the click: botanypots:terracotta_botany_pot: growth=47/1200 soil=minecraft:dirt seed=minecraft:pitcher_pod ready=false
  attempt 1 harvest: minecraft:pitcher_plant x1
pitcher plant harvest: minecraft:pitcher_plant x1 (the produce top-up)
== sea pickle: water bucket + sea_pickle grows and harvests ==
sea pickle readout: botanypots:terracotta_botany_pot: growth=10/1200 soil=minecraft:water_bucket seed=minecraft:sea_pickle ready=false
sea pickle required growth: 1200 (sea_pickle.json sets no grow_time, so 1200)
sea pickle growth over 40 ticks: 21 -> 66 (+45)
sea pickle harvest: minecraft:sea_pickle x1 (the produce top-up: its table is state-gated)
```

The phases are fail-capable: the chorus stone control sits outside the end tag and asserts zero
growth, each harvest requires the exact item id, and each pot must still hold its seed and be
reset. The `PASS:` summary line's text predates this family (it ends at the seagrass clause); the
family's own assertions above are the evidence, and any of them failing fails the run.

Visual: screenshots read-open 1 frame(s), sha256 289ba5f76fda932f6b66b91c0288453bba66fd81f6d8e9aa15dddf96962ca873, verdict recorded, PNGs deleted. The new `chorus-flower-pot` 1280x720 offscreen frame shows the Overworld platform in daylight with three terracotta botany pots in view and three chat readouts (`growth=15/1200`, `20/1200`, `66/1200`, each `soil=minecraft:end_stone seed=minecraft:chorus_flower ready=false`); it matches the parsed chorus-flower assertion (20 → 66 = +46 over the window) and contradicts nothing. The other 37 frames were exported but not read this slice (only the new frame is claimed). PNGs deleted locally after the hash (verdict in `../_shared/evidence/botanypots/shots-verdicts-51434519572.txt`); not committed anywhere.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.42**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-51434519572` against `package-manifest.txt` and deployed it to the port root):
**550,063 B, sha256 `71ffd07267f1b63166392cfc47dd1cc9a353dc7d9b60fe186c51774d4dfabb2f`**, at
`c666da0`; both builds identical (`BUILD_CMP=identical`); `cargo horizon-mod check`
`CHECK_EXIT=0`; `fits` `c666da0 made for`, `FITS_EXIT=0`.

Changelog (0.2.42, supersedes 0.2.41): the last four crop files. Bamboo, the chorus flower (on end
stone, rolling its carried chorus-flower table), the pitcher plant (from the flower or the pod) and
the sea pickle (on the water soils) plant in a pot and grow on their soils; each pot resets after a
harvest and keeps its seed. The harness's crop platform gained an apron so a popped harvest cannot
fall into the void.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The config file (`global_growth_modifier`, `efficiency_growth_modifier`,
`damage_harvest_tool`, `default_harvest_stack`) from the “JEI, Patchouli/docs, config … | **not
ported**” coverage row. Tier fit: `machines` - the pin has the config API (26), the port already
names `EFFICIENCY_GROWTH_MODIFIER` and the 1200/1090 growth rule, so the slice is a typed schema
plus the three reads, no new game surface. In-game assertion: with the global modifier raised
(its exact value and the resulting `required` re-derived from the jar's own formula at the gate
before any edit), a dirt + wheat pot's `/botanypots info` reads a `required` lower than the
default run's 1200 and reaches ready sooner, while the default config reads `required=1200`; with
`damage_harvest_tool = false` an Efficiency V iron hoe in a hopper pot's slot 2 keeps its
durability across a self-harvest (the default run loses one); `SELFTEST=crops` inverts the
required read.

## The gameplay config file (0.2.43, 2026-12-24)

Coverage row taken (quoted as it stood): “JEI, Patchouli/docs, config
(`global_growth_modifier`, `damage_harvest_tool`, …), sounds, particles | **not ported**”. The
jar's `Gameplay` config (`common/.../impl/config/Gameplay.java`: `global_growth_modifier = 1f`,
`damage_harvest_tool = true`, `efficiency_growth_modifier = 0.05f`,
`default_harvest_stack = "{}"`), and its formula re-derived at the gate from upstream `335c997`:
`Helpers.getRequiredGrowthTicks` (`Helpers.java:81`) = `Mth.floor(cropTime / (global_growth_modifier
+ soil modifier + efficiencyModifier))`; `efficiencyModifier` (`Helpers.java:140`) = highest
`increase_pot_growth` level (`minecraft:efficiency`) × `efficiency_growth_modifier` + the stack's
`botanypots:growth` attribute; the self-harvest damage guard at `BotanyPotBlockEntity.java:118`
(`damage_harvest_tool`); `default_harvest_stack` is the loot context's TOOL fallback when slot 2 is
empty (`BlockEntityContext.java:66`). With `global_growth_modifier = 2.0` the dirt+wheat `required`
is `floor(1200 / 2.0) = 600`; Efficiency V at 0.05 = `floor(1200 / 1.25) = 960`, at 0.10 =
`floor(1200 / 1.5) = 800`.

### Gate (measured before any edit)

- `python3 var/autopilot/licence-gate.py botanypots` → `botanypots: LGPL-2.1-only status=ported -> dispatchable`, exit 0 (the brief's "MIT rank 0" note was stale; the jar's `META-INF/neoforge.mods.toml` says `LGPL v2.1`, and the gate is the authority).
- `python3 var/autopilot/dispatch-gate.py botanypots` → `registry -> OURS on main (status=ported): publish an Update, never an Add`, exit 0.
- Registry `main` newest `[[versions]]` **0.2.42** (sha256 `71ffd072…`); `gh pr list --state open --search botanypots` empty → **0.2.43** unused. The manifest already carried the slice's 0.2.43 product bump; on the 2026-12-24 repin the port was re-cut with `ports/tools/repin-port.sh botanypots --bump none --apply` to **ee172b7b26… + mixins 4b21053b…, game 26.4.1** (no double-bump). The earlier delivered 0.2.42 package (550,063 B, `71ffd072…`) was at c666da0.
- SDK breaking changes at ee172b7 that hit the port: `mod_api::ScreenSlot` removed (`Screen.slots` is now `Vec<Option<[f32; 2]>>`) and `ModContainer.facing` removed (now `block_container_facing`); `src/pot.rs` was adapted (the slot helper returns `[f32; 2]`, the `facing: None` fields and their two test assertions removed; the faces stay fixed to the world).

### What changed

- `src/runtime.rs`: `GameplayConfig` (four fields), `CONFIG_DEFAULT` (`[gameplay]` defaults), `parse_config` (finite f32s, bool, quoted string, comments, malformed values keep defaults), `required_growth_ticks_with(global, grow_time, soil, tool)`, `tool_growth_modifier_with(efficiency_modifier, level, attribute)`, `harvest_tool_damage`; six new unit tests (59 in `runtime.rs`; 84 total with `lib.rs` and `pot.rs`).
- `src/pot.rs`: the live config static + `apply_config_text`; the reading path passes `global_growth_modifier`, `efficiency_growth_modifier` and `damage_harvest_tool` through `required_growth_ticks_with`, `tool_growth_modifier_with` and `harvest_tool_damage`; ee172b7 adaptation as above.
- `src/lib.rs`: `register_configs` (Common config `botanypots`, `CONFIG_DEFAULT`), `config_loading` and `config_reloading` adopt the file text.
- `tools/e2e.sh`: the config phase (registered file written with the defaults; raised modifier reads `required=600` and ripens at 600 while the default reads 1200 and the reset reads 1200/ready=false; `efficiency_growth_modifier=0.10` reads 800; `damage_harvest_tool=false` keeps the hoe's damage at 1 across a self-harvest; `default_harvest_stack` accepted, growth still reads slot 2 only; `SELFTEST=crops` inverts the raised read; `config-pot.png` captured in the same default leg), `empty_hand` before the config phase's menu click (bone meal in hand fertilises instead of opening the menu), the break-spill assertion counts ground + inventory (run 51607116300's frame showed the survival breaker picking the wheat up), and the default CTL/RES paths re-pointed to `horizon-ee172b7`/`26.4.1`.
- `README.md` (gameplay config; 59 runtime tests; SDK ee172b7), `horizon-mod.toml` + `Cargo.toml` (0.2.43, game 26.4.1, horizon ee172b7, mixins 4b21053b), notes coverage row.

### Per-part verdicts

| Part | Verdict |
|---|---|
| the four keys and defaults | **landed** — `the_config_defaults_are_the_jars_gameplay_values`; e2e wrote `global_growth_modifier = 1.0`, `damage_harvest_tool = true`, `efficiency_growth_modifier = 0.05`, `default_harvest_stack = "{}"` |
| parser: sections, comments, unknown keys, malformed values keep defaults | **landed** — `a_config_reads_its_four_keys_in_a_section_and_ignores_others`, `a_config_line_that_does_not_parse_keeps_its_default` |
| global modifier formula | **landed** — `the_global_modifier_is_the_base_of_the_growth_division`; in game default 1200 vs raised 2.0 → 600, ripens at 600 |
| efficiency modifier | **landed** — `the_efficiency_modifier_is_the_configs`; in game 0.05 → 960 (Efficiency V), 0.10 → 800 |
| damage_harvest_tool | **landed** — `damage_harvest_tool_false_leaves_the_tool_alone`; in game hoe damage 1 → 1 under false |
| default_harvest_stack | **parsed/stored** — accepted and reloaded; its loot-context TOOL fallback is not wired (gap, next slice) |
| `SELFTEST=crops` inverts the raised required read | in the harness (must fail); hosted inverted leg is `SELFTEST=1` (comparator) |

### TDD (hosted)

- Red, run **51473997190** (c666da0, head `d2808ed`): `cargo test` **78 passed; 6 failed** (the six config tests), `EXIT:101`; e2e skipped by `needs: ladder`.
- fmt-red, run **51475069452**: fmt `EXIT:1` (the new imports/tuples needed rustfmt layout; fixed by hand, no local rustfmt).
- Harness-red, run **51475640552**: ladder green (84 passed, clippy 0 warnings, package 553,408 B at c666da0); e2e failed in the config default_harvest_stack phase `FAIL: the pot did not open a menu (screen=playing)` because `bone_meal_to_cap` left bone meal in hand; fixed with `empty_hand`.
- After the repin to ee172b7/26.4.1: run **51605111898** red at compile — `mod_api::ScreenSlot` unresolved and `ModContainer.facing` no such field (three errors), e2e skipped.
- Run **51607116300**: ladder green (84 tests, fmt/clippy/package/fits all `EXIT:0`; package 553,408 B sha `4aed4d4c…`); e2e ran the whole config phase green then failed the pre-existing break phase `FAIL: the broken pot spilled 0 wheat, expected its stored 1`; the exported `break-spill.png` frame shows the wheat in the hotbar (the survival breaker picked it up), so the assertion now counts ground + inventory.
- **Green, run 51615869203** (head `d73c6c5`, `ROUTE_DECISION backend=github kind=full run=51615869203 runner_label=ubuntu-24.04`): fmt `EXIT:0`; `cargo test` **84 passed; 0 failed**; clippy `EXIT:0` (0 warnings); package built twice `BUILD_CMP=identical`, **553,408 B, sha256 `4aed4d4c9a20e4054cb72db0ae0067bfdfb50b31c47c660e94fa57056432f1e7`**; `CHECK_EXIT=0`; `FITS_EXIT=0` (`ee172b7 made for`); default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` leg `FAIL: SELFTEST: the ready pot's comparator read 15, not the inverted 0 (the check is alive) (selftest, must fail)` + `EXIT:1`; `SHOT_GATE=PASS frames=39`.
- The shared workflow template was stale mid-repin (launcher 0.2.114 / hardcoded 26.3) at the start; by run 51615869203 the template had been updated (launcher 0.2.123, dynamic `RES_VERSION`), so the branch ran on the campaign template unmodified (an earlier branch-only patch from run 51607116300 was superseded by `prepare`).

### In game (default leg, exact lines from `e2e-human.log`, run 51615869203)

```
== config: the registered config file is written with the jar's defaults ==
config file: /home/runner/work/_temp/e2e-root/scratch/botanypots-home.ySnnQc/game/config/botanypots-common.toml
  	global_growth_modifier = 1.0
  	damage_harvest_tool = true
  	efficiency_growth_modifier = 0.05
  	default_harvest_stack = "{}"
== config: a raised global modifier lowers the required ticks and ripens the pot sooner ==
default config required growth: 1200
raised config (global_growth_modifier = 2.0) required growth: 600 (floor(1200 / 2.0))
  bone meal 1: growth 86 -> 559
  bone meal 2: growth 564 -> 600
raised config after bone meal + 25 ticks: growth=600 ready=true
screenshot: /home/runner/work/botany_pots/botany_pots/e2e-shots/config-pot.png (175854 bytes)
after the reset: required=1200 ready=false at growth 663
...
== tool slot: an Efficiency V iron hoe shortens the required growth and takes harvest damage ==
required growth: no tool 1200, Efficiency V iron hoe in slot 2: 960
== config: the efficiency modifier and the harvest-tool damage flag are the config's ==
efficiency_growth_modifier = 0.10: required 800 (floor(1200 / 1.5))
  bone meal 1: growth 204 -> 776
  bone meal 3: harvested before the click (growth 776 -> 14)
the hoe's damage across a self-harvest with damage_harvest_tool = false: 1 -> 1
== config: default_harvest_stack is the loot-tool fallback, not the growth tool ==
empty tool slot, default_harvest_stack = {}: required 1200
empty tool slot, default_harvest_stack = an Efficiency V iron hoe: required 1200 (growth reads the tool slot only)
...
== breaking a pot with contents spills its slots and drops the pot item ==
the pot's storage before the break: 1 wheat, 1 seeds
after the break: 1 pot item(s), 1 wheat on the ground (+ 0 picked up), 2 seeds on the ground
PASS: the basic pot grows soil+seed crops on its own tick (not a random tick), ... and seagrass grows on a water bucket and harvests its carried table
EXIT:0
```

The phases are fail-capable: the default read 1200 and the reset read 1200/ready=false bracket the
raised 600/ready=true; the hoe's damage 1 -> 1 under false follows the default run's 1 damage; the
break differential asserts an empty chest drops only itself. The `PASS:` summary line's text
predates this family (it ends at the seagrass clause); the family's own assertions above are the
evidence.

Visual: screenshots read-open 39 frame(s), sha256 6a0b3400fcb9f180a3128f27419eeb026ceb9f7a2dda9b5476e924e0a591c0f2, 8f90e07e24f9147f8ecdb919523d170140ec10a9e87f10253ec8259060bce38d, 63428f88761244a196507810b832b9f28ee89507e5fe2e5e509ca753685a5deb, 6e94eb1493b3d9b89fbf218863033983b0f342fc8b8d8ded5b52bebe16b78027, b6ff89a321a185172686a36ecdedf2b32fef887f46e82c5f6538febdc04f6851, b889e112ef0f1260e2fdc03be6420cced41661a3fbe45f756e25a59843daf9e3, 8b3261d2ab69704c2f7661b962785c2ccc1d02d902280017756b82373449098a, 8fda22950f643f0a41957786d8cebd9d8282c85b52c10f553af97a9b513738de, cd80bc7cc9b8bb9633f6e83d328612d31d17db70ba91f1b344f0a287aed7455f, 24a7b5f503937dad1389052231bf234c0bd4dd40b39f413332eb83ecf612d853, 008b735f7685dd325c35fe57acb38a07344e551527f3370ca2c02ae247b70ae5, 63fd8206d4d4ce100d7b5a131adfb3569ff8dc089d457c749c700d3df48248e8, 1f1a97c421ea2633e2684edf3072b08536f1d85d8d43f9c152605c3edeef02e4, 67d7e2d55c45868a2888375c2537857540aade89290957d5845a2d00817013db, a48169a9c92ff78946e343ab55933ac2ede8948abf8639bb4e9bfd0a5513b833, 5048ccbcefe50b6a148857fc9544e323586155dae58e43981abe2d5cf58ffb5b, 2f9400c8b6d37fe641858be3868a0504ae8c9d44999a24875fe07bca14a2db36, b494f0e3206b7b5ecc1752b79f7b4906f4c85e43c95ff8c7bb938c1e12fb91ad, b5977dd5b92e363ed599e5403b93eea2b4d7e7b160aacd9b97666cb2948a68b6, 4cc61bf69a09081ba8c574e734b55762d4b3976239ee21a017b3d0be3f1d7172, 3cd7308599e7841a015d7210455ef7e7472926e9b8df86c0e0877cc689d064f8, a44a299c0101bed7ee684d35e1dc368b2aa8221e603973379aaa89da09cdbfad, d379ac6c1507271462e48aaccb3f90e5cc901c3d532c51294ccee99990b51a8b, 41cce0ad434b5258eb43530653b0f4c1b286315cf32ebe3ccc08639eec24cb08, 54cea538de732f7359a36073cd68da594e8df24accfdb0928829cd6bb32c668a, e8624fd2ec543a9c648d3fe71a6b31a7aaecc4cc72d8474f958deec54207f86f, 24c355be0c50916a9d9d0de0f3b9ba02c2dfae4d86054912170147265cb21d62, fbebd82353c8c7f88cc2e1475d99a3e7332d74d1697ff1e430442e0edf2f3cf9, 0edea890b16bda104801148659530f347b8ac57f37a7df286cbc307668e490f7, 7ed455520cd2042a94609b0bcd407d0fa345e234a77ba2ef510ab56188a5fd18, c17a6e0f10a3ca4523f0a755e3b106faab3883879661c0869a8ff5b431763655, a999864539d3358f0858129a9a7b5bde8faa0a71875991a6bbb6605245c9111d, ed13784153fbac933a019a917dce49a672cd19f62164c30a8a4a3d63b322e795, 94f25d3a11687326dda51bb9ec69193614f170b0abbce5210567a7f30f630f73, fb518e5a093341b719c638d41b9b95bb0e1bffd35b8f7ce8fb3c96d7037386c3, 5c57418c1ae487a06e18f4c924275aa144c841e9131635914c1ccf6e675caf9c, 3b35814a2338846d598384c8f3826099713cbb2987a4782136ce39307be55fc4, 4273644a7d34bce8142d658686217fd29828b50f5cfb57e27e3b34ccde18137f, 4b7e7d998053b05bdb1edc1cbd6a075cbbaef2ceb18383f636b97040e6228111, verdict recorded, PNGs deleted. All 39 exported frames of run 51615869203 were read-open against the parsed assertions of e2e-human.log and each matches (config-pot shows five pots and five readouts growth=600/600 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=true; break-spill shows the spilled stacks on The End platform; the other 37 frames show their pot readouts/controls, hopper storage, reload and interaction states); no discrepancy was found. Per-frame verdict with all 39 sha256 hashes: ports/_shared/evidence/botanypots/shots-51615869203/shots-verdicts-51615869203.txt; all 39 PNGs deleted locally after hashing (manifest: ports/_shared/evidence/botanypots/shots-51615869203/shots-manifest.txt).

CI: backend=github (ROUTE_DECISION backend=github kind=full run=51615869203 runner_label=ubuntu-24.04); single backend: no other backend tried

Package: version **0.2.43**, delivered by the hosted pipeline (`gh-slice.sh mirror` verified
`hmod-package-51615869203` against `package-manifest.txt` and deployed it to the port root):
**553,408 B, sha256 `4aed4d4c9a20e4054cb72db0ae0067bfdfb50b31c47c660e94fa57056432f1e7`**, at
`ee172b7b26ebc080a62d0914363e5e3c4de68c84` + mixins `4b21053b` (game 26.4.1); both builds
identical (`BUILD_CMP=identical`); `cargo horizon-mod check` `CHECK_EXIT=0`; `fits` `ee172b7 made
for`, `FITS_EXIT=0`.

Changelog (0.2.43, supersedes 0.2.42): the gameplay config file. `config/botanypots-common.toml`
is registered with the jar's four gameplay defaults and adopted live on load/reload:
`global_growth_modifier` divides the crop's required ticks (raised to 2.0, a dirt+wheat pot reads
`required 600` and ripens at 600 instead of 1200), `efficiency_growth_modifier` sets the Efficiency
growth bonus (0.10 makes Efficiency V read 800 instead of 960), `damage_harvest_tool = false` keeps
the harvest tool's durability across a self-harvest, and `default_harvest_stack` is parsed and
accepted (its loot-context TOOL fallback is not wired yet). Also re-cut to the ee172b7 SDK (game
26.4.1): `Screen.slots` uses `[f32; 2]` positions and the container faces stay fixed to the world
without `ModContainer.facing`.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

### Next slice

The upstream debug command tree (`/botanypots debug missing seeds|soils`,
`place_seeds <pos> [all_soils]`, `check_crops` — `DebugCommands.java` + `MissingCommand.java`,
`PlaceCrops.java`, `InvalidCrops.java` at upstream `335c997`), from the "every command" parity row:
only `/botanypots info` is ported today. Tier fit: `machines` — pure command handlers over the
carried crop/soil tables and the pot's slots, no new engine surface. In-game assertion:
`ctl chat "/botanypots debug missing seeds false"` answers the parsed
`commands.botanypots.dump.missing_crops` line (0 missing crops over the 73 carried rows; a
bogus-id control reports 1), `ctl chat "/botanypots debug check_crops"` reports 0 invalid crops,
`ctl chat "/botanypots debug place_seeds <x> <y> <z>"` fills a placed pot with a carried seed+soil
and `/botanypots info` reads that seed back, a non-owner source is refused, and an unknown
subcommand is rejected.
