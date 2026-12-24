# Botany Pots — carried content

One flat SDK package: the carried content (`assets/`, `data/`) and the code (`src/`) travel in the
same `.hmod`, so the package root is the mod root.

| Path | What |
|---|---|
| `horizon-mod.toml` | the manifest and identity: id, version, api, side, capabilities, licence, `[native]` pin |
| `Cargo.toml` | one crate; its only dependency is `horizon-mod-api` from the fetched SDK |
| `src/lib.rs` | the one `impl Hooks`: block/menu declarations and the operator-only `/botanypots info` command |
| `src/pot.rs` | the glue: block entity Part, click Part, comparator Part, containers and menus, the growth tick, harvest and readout |
| `src/runtime.rs` | the pure engine: the compiled seventy-three-crop table, growth, bone meal, yield rolls, the hopper insert rule, the comparator strength |
| `assets/botanypots/blockstates/` | 183 pot blockstates (one per registered pot) |
| `assets/botanypots/models/block/` | the 183 pot block models plus the shared `template/pot` and `template/hopper_pot` |
| `assets/botanypots/models/item/` | 183 item models |
| `assets/botanypots/textures/block/` | 61 textures: the plain terracotta pot top plus one top per colour of the terracotta, glazed terracotta and concrete families and one per brick material |
| `assets/botanypots/items/` | 183 item definitions |
| `assets/botanypots/lang/en_us.json` | the pot names |
| `data/botanypots/horizon/block/` | 183 block declarations (the barrel template, hardness, shapes) |
| `data/botanypots/horizon/menu/` | the two-slot basic menu and the fifteen-slot hopper menu |
| `data/botanypots/horizon/creative_tab/` | the Botany Pots tab |
| `data/botanypots/loot_table/blocks/` | 183 loot tables |
| `data/botanypots/recipe/botanypots/crafting/` | 183 crafting recipes (shaped for the pots, shapeless for the hopper/waxed variants) |
| `data/botanypots/tags/block/`, `tags/item/` | `#botanypots:botany_pots` and the jar's soil/harvest tags |
| `data/minecraft/tags/item/mushroom_grow_block.json` | the vanilla tag 26.3 no longer ships (it renamed the block tag to `#minecraft:overrides_mushroom_light_requirement` with the same four members: mycelium, podzol, crimson nylium, warped nylium), declared for the mushroom crops' either-soil ingredient |
| `data/minecraft/tags/item/nylium.json` | the item tag of 26.3's block tag `#minecraft:nylium` (crimson_nylium, warped_nylium), which 26.3 ships only as a block tag, declared for the nether fungus pair's either-soil ingredient |
| `data/botanypots/license/` | the LGPL-2.1 text and notice, riding inside the package |
| `README.md`, `LICENSE`, `LICENSE-NOTICE.md` | the port's readme and the upstream licence texts |

1,377 files live under `assets/` and `data/`. The carry is reproducible from the exact ATM10 jar:
`python3 tools/carry_content.py --check` prints `1373 files, 0 pending, jar SHA-1
fcb58dfa5f52819c85da40025fa50d0ddccbbb47` (the remaining four are the licence texts and the two
declared vanilla tags).
