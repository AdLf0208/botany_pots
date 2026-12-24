#!/usr/bin/env python3
"""Carry the botany-pot slice of Botany Pots 21.1.44 into the package root (assets/, data/).

All the pots this port ships — the basic `terracotta_botany_pot`, the
`terracotta_hopper_botany_pot`, the `terracotta_waxed_botany_pot` and the
sixteen coloured terracotta basic pots (`<colour>_terracotta_botany_pot`),
sixteen glazed terracotta basic pots
(`<colour>_glazed_terracotta_botany_pot`), sixteen concrete basic pots
(`<colour>_concrete_botany_pot`), sixteen glazed terracotta hopper pots
(`<colour>_glazed_terracotta_hopper_botany_pot`) and sixteen concrete hopper
pots (`<colour>_concrete_hopper_botany_pot`), sixteen concrete waxed pots
(`<colour>_concrete_waxed_botany_pot`), sixteen coloured terracotta hopper
pots (`<colour>_terracotta_hopper_botany_pot`), sixteen coloured terracotta
waxed pots (`<colour>_terracotta_waxed_botany_pot`) and sixteen glazed
terracotta waxed pots (`<colour>_glazed_terracotta_waxed_botany_pot`) and the
twelve brick basic pots (`<material>_botany_pot` for the brick materials), the
twelve brick hopper pots (`<material>_hopper_botany_pot`) and the twelve brick
waxed pots (`<material>_waxed_botany_pot`) are
carried from the jar, with the shared `template/pot` and the hopper pot's own
`template/hopper_pot` model.
The jar is the ATM10 one, resolved by SHA-1 from the pack's Crash Assistant
export (see ../../_shared/carry-work/botanypots/SOURCE.md). Asset bytes are
copied verbatim; the few data files 26.3 spells differently, or that name the
blocks this port registers, are written from the jar's own values.

Run: python3 tools/carry_content.py [--jar PATH] [--check]
  --check  compare the files on disk with what the carry would write, exit 1
           on a difference (no writes).
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_JAR = (
    ROOT.parent / "_shared/carry-work/botanypots"
    / "botanypots-neoforge-1.21.1-21.1.44.jar"
)
JAR_SHA1 = "fcb58dfa5f52819c85da40025fa50d0ddccbbb47"
MOD = "botanypots"
POT = "terracotta_botany_pot"
HOPPER = "terracotta_hopper_botany_pot"
WAXED = "terracotta_waxed_botany_pot"

# The sixteen terracotta colours, in the jar's dye order. Each names a basic
# pot (`<colour>_terracotta_botany_pot`) that shares the basic pot's behaviour:
# same block entity type, two-slot container, menu, growth, bone meal, harvest.
COLOURS = [
    "white",
    "orange",
    "magenta",
    "light_blue",
    "yellow",
    "lime",
    "pink",
    "gray",
    "light_gray",
    "cyan",
    "purple",
    "blue",
    "brown",
    "green",
    "red",
    "black",
]
COLOURED = [f"{colour}_terracotta_botany_pot" for colour in COLOURS]
# The glazed terracotta family: same basic pot shape, its own blockstates,
# models, top textures and shaped recipes (five glazed terracotta + flower pot).
GLAZED = [f"{colour}_glazed_terracotta_botany_pot" for colour in COLOURS]
# The concrete family: the same basic pot shape again (five concrete + flower
# pot), with its own blockstates, models and top textures.
CONCRETE = [f"{colour}_concrete_botany_pot" for colour in COLOURS]
# The glazed hopper family: the hopper pot's behaviour on the glazed material
# (fifteen slots, self-harvest into storage, downward export), with its own
# blockstates, models and shapeless recipe (hopper + glazed basic pot). Its top
# texture is the glazed basic pot's, already carried above.
GLAZED_HOPPER = [f"{colour}_glazed_terracotta_hopper_botany_pot" for colour in COLOURS]
# The concrete hopper family: the same hopper behaviour on the concrete material,
# with its own blockstates, models and shapeless recipe (hopper + concrete basic
# pot). Its top texture is the concrete basic pot's, already carried above.
CONCRETE_HOPPER = [f"{colour}_concrete_hopper_botany_pot" for colour in COLOURS]
# The concrete waxed family: the waxed pot's behaviour (never grows, no bone
# meal, no harvest, menu opens) on the concrete material, with its own
# blockstates and models and the shapeless honeycomb recipe. Its top texture is
# the concrete basic pot's, already carried above.
CONCRETE_WAXED = [f"{colour}_concrete_waxed_botany_pot" for colour in COLOURS]
# The coloured terracotta hopper family: the hopper pot's behaviour on the
# coloured terracotta material (fifteen slots, self-harvest into storage,
# downward export), with its own blockstates, models and shapeless recipe
# (hopper + coloured basic pot). Its top texture is the coloured basic pot's,
# already carried above.
COLOURED_HOPPER = [f"{colour}_terracotta_hopper_botany_pot" for colour in COLOURS]
# The coloured terracotta waxed family: the waxed pot's behaviour (never grows,
# no bone meal, no harvest, menu opens) on the coloured terracotta material,
# with its own blockstates and models and the shapeless honeycomb recipe. Its
# top texture is the coloured basic pot's, already carried above.
COLOURED_WAXED = [f"{colour}_terracotta_waxed_botany_pot" for colour in COLOURS]
# The glazed terracotta waxed family: the same waxed behaviour on the glazed
# material, with its own blockstates and models and the shapeless honeycomb
# recipe (honeycomb + the matching glazed basic pot). Its top texture is the
# glazed basic pot's, already carried above.
GLAZED_WAXED = [f"{colour}_glazed_terracotta_waxed_botany_pot" for colour in COLOURS]
# The brick basic family: the basic pot's behaviour on twelve brick materials,
# each with its own blockstate, models, top texture and shaped recipe (five of
# the material block + flower pot).
BRICK_MATERIALS = [
    "bricks",
    "deepslate_bricks",
    "end_stone_bricks",
    "mossy_stone_bricks",
    "mud_bricks",
    "nether_bricks",
    "polished_blackstone_bricks",
    "prismarine_bricks",
    "quartz_bricks",
    "red_nether_bricks",
    "stone_bricks",
    "tuff_bricks",
]
BRICKS = [f"{material}_botany_pot" for material in BRICK_MATERIALS]
# The brick hopper family: the hopper pot's behaviour on the twelve brick
# materials, each with its own blockstate, models and shapeless recipe
# (hopper + the matching brick basic pot). Its top texture is the brick basic
# pot's, already carried above.
BRICK_HOPPER = [f"{material}_hopper_botany_pot" for material in BRICK_MATERIALS]
# The brick waxed family: the waxed pot's behaviour (never grows, no bone meal,
# no harvest, menu opens) on the twelve brick materials, each with its own
# blockstate, models and shapeless honeycomb recipe (honeycomb + the matching
# brick basic pot). Its top texture is the brick basic pot's, already carried.
BRICK_WAXED = [f"{material}_waxed_botany_pot" for material in BRICK_MATERIALS]

# Bytes copied unchanged from the jar, by directory.
#
# The jar's `data/botanypots/recipe/minecraft/{crop,soil,interaction,fertilizer}`
# files are deliberately **not** carried: their types (`botanypots:block_derived_crop`,
# `botanypots:block_derived_soil`, `botanypots:soil`, `botanypots:pot_interaction`,
# `botanypots:fertilizer`) are Java recipe serializers this port does not implement, and
# Horizon refuses to load a pack holding one — the 0.2.1 e2e crashed at content load with
# `unregistered recipe serializer botanypots:block_derived_crop`. They are dead data here
# until a slice implements the crop/soil registries; the compiled four-crop table in
# `src/runtime.rs` is what this port reads. The jar stays as the evidence to re-carry them.
VERBATIM_DIRS = [
    "data/botanypots/tags/item/soil",
]
VERBATIM_FILES = [
    f"assets/{MOD}/blockstates/{POT}.json",
    f"assets/{MOD}/blockstates/{HOPPER}.json",
    f"assets/{MOD}/blockstates/{WAXED}.json",
    f"assets/{MOD}/models/block/{POT}.json",
    f"assets/{MOD}/models/block/{HOPPER}.json",
    f"assets/{MOD}/models/block/{WAXED}.json",
    f"assets/{MOD}/models/block/template/pot.json",
    f"assets/{MOD}/models/block/template/hopper_pot.json",
    f"assets/{MOD}/models/item/{POT}.json",
    f"assets/{MOD}/models/item/{HOPPER}.json",
    f"assets/{MOD}/models/item/{WAXED}.json",
    f"assets/{MOD}/textures/block/terracotta_pot_top.png",
    f"data/{MOD}/tags/item/harvest_items.json",
    f"data/{MOD}/tags/item/crop_generator_ignores.json",
]

BLOCK_DECL = {
    "template": "minecraft:barrel",
    "properties": {
        "hardness": 1.25,
        "explosion_resistance": 4.2,
        "requires_tool": False,
        "sounds": "minecraft:terracotta",
        "occludes": False,
    },
    # Block.box(2, 0, 2, 14, 8, 14): the pot is 12 wide and 8 tall. The hopper
    # pot's model hangs its hopper below, but the collision box is the pot's.
    "shapes": {"default": [[0.125, 0.0, 0.125, 0.875, 0.5, 0.875]]},
    "collision_shapes": {"default": [[0.125, 0.0, 0.125, 0.875, 0.5, 0.875]]},
}

# `BotanyPotMenu`: the basic pot shows soil and seed, the hopper pot fifteen slots
# (soil, seed, tool, 4x3 storage) with the same two data slots.
MENU_DECL = {"slots": 2, "data_slots": 2}
HOPPER_MENU_DECL = {"slots": 15, "data_slots": 2}

CREATIVE_TAB = {
    "title": f"itemGroup.{MOD}.tab",
    "icon": f"{MOD}:{POT}",
    "items": [f"{MOD}:{POT}", f"{MOD}:{HOPPER}", f"{MOD}:{WAXED}"]
    + [
        f"{MOD}:{block}"
        for block in COLOURED + GLAZED + CONCRETE + GLAZED_HOPPER + CONCRETE_HOPPER + COLOURED_HOPPER + CONCRETE_WAXED + COLOURED_WAXED + GLAZED_WAXED + BRICKS + BRICK_HOPPER + BRICK_WAXED
    ],
}

LANG = {
    f"block.{MOD}.{POT}": "Botany Pot",
    f"block.{MOD}.{HOPPER}": "Hopper Botany Pot",
    f"block.{MOD}.{WAXED}": "Waxed Botany Pot",
    f"container.{MOD}.botany_pot": "Botany Pot",
    f"itemGroup.{MOD}.tab": "Botany Pots",
}

POT_TAG = {
    "values": [f"{MOD}:{POT}", f"{MOD}:{HOPPER}", f"{MOD}:{WAXED}"]
    + [
        f"{MOD}:{block}"
        for block in COLOURED + GLAZED + CONCRETE + GLAZED_HOPPER + CONCRETE_HOPPER + COLOURED_HOPPER + CONCRETE_WAXED + COLOURED_WAXED + GLAZED_WAXED + BRICKS + BRICK_HOPPER + BRICK_WAXED
    ]
}

# The jar's loot table is in the 1.20 shape (`pool.conditions` array); the
# 26.3 parser reads a pool-level `condition` object (functionalstorage,
# 2026-11-06: the 1.20 shape's pool is skipped).
def loot_table(block: str) -> dict:
    return {
        "type": "minecraft:block",
        "pools": [
            {
                "rolls": 1.0,
                "entries": [{"name": f"{MOD}:{block}", "type": "minecraft:item"}],
                "condition": {"type": "minecraft:survives_explosion"},
            }
        ],
    }


# The jar's own crop loot tables the compiled crop table rolls. The sculk
# crops' `drops` name `botanypots:botanypots/minecraft/crop/sculk_bloom` (the
# bloom family) and `…/sculk_vein`, the coral crops' `drops` name their
# colour's table, the grass/fern crops share …/grass and …/ferns (seagrass
# names its own …/seagrass), and the chorus flower's drops name
# …/chorus_flower, so the tables travel in this package (the jar's
# files, not a guess).
#
# The jar's file is the 1.20 shape: a chance pool or entry carries its
# `conditions` ARRAY, while the 26.3 parser reads a `condition` object (at the
# pool and the entry level alike, loot.rs) and a predicate's kind from `type`
# (the same shape difference the pot loot tables above already fix). Every
# node here has exactly one condition, so the conversion is exact; a table
# with no conditions (every coral, seagrass) is carried as written.
CROP_LOOT_TABLES = [
    "data/botanypots/loot_table/botanypots/minecraft/crop/sculk_bloom.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/sculk_vein.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/fire_coral.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/tube_coral.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/brain_coral.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/bubble_coral.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/horn_coral.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/crimson_fungus.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/warped_fungus.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/glow_lichen.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/grass.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/ferns.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/seagrass.json",
    "data/botanypots/loot_table/botanypots/minecraft/crop/chorus_flower.json",
]


def _predicate(condition: dict) -> dict:
    """One 1.20 condition in 26.3's predicate shape.

    The 1.20 shape names the condition under `condition`; the 26.3 parser
    reads a predicate's type from `type` (measured in run 50709094405:
    `No key type in predicate {"chance":0.15,"condition":"minecraft:random_chance"}`,
    and the carried pot tables already ship `{"type": "minecraft:survives_explosion"}`).
    """
    kind = condition.get("condition")
    if kind is None:
        return condition
    return {"type": kind, **{k: v for k, v in condition.items() if k != "condition"}}


def _normalise_conditions(node: object, name: str) -> None:
    """Rewrite every 1.20 `conditions` array in `node` to 26.3's `condition`.

    The pin's loot parser reads `condition` (one predicate) at the pool and
    the entry level and never a `conditions` list (`horizon-world/src/loot.rs`,
    `LootPool` and `LootPoolEntryContainer::expand`). It walks the whole table,
    because the grass/ferns tables put their `random_chance` conditions on the
    `alternatives` children, not on a pool.
    """
    if isinstance(node, list):
        for item in node:
            _normalise_conditions(item, name)
    elif isinstance(node, dict):
        conditions = node.get("conditions")
        if isinstance(conditions, list) and conditions:
            del node["conditions"]
            if "condition" in node:
                raise SystemExit(f"{name}: a loot node carries both condition and conditions")
            terms = [_predicate(condition) for condition in conditions]
            node["condition"] = (
                terms[0] if len(terms) == 1 else {"type": "minecraft:all_of", "terms": terms}
            )
        for value in node.values():
            _normalise_conditions(value, name)


def crop_loot_table(jar: zipfile.ZipFile, name: str) -> dict:
    """One jar crop loot table in 26.3's condition shape (see CROP_LOOT_TABLES)."""
    table = json.loads(jar.read(name))
    _normalise_conditions(table, name)
    return table


# `bookshelf:load_conditions` gates the jar's recipes on a config option this
# port has no config for; the 26.3 recipe spells ingredient keys and the
# result the newer way.
RECIPE = {
    "type": "minecraft:crafting_shaped",
    "category": "misc",
    "group": f"{MOD}:basic_pot",
    "pattern": ["M M", "MPM", " M "],
    "key": {"M": "minecraft:terracotta", "P": "minecraft:flower_pot"},
    "result": {"id": f"{MOD}:{POT}", "count": 1},
}

# The jar's hopper recipe is shapeless (hopper + botany pot), gated on
# `can_craft_hopper_pots`; the 26.3 shape takes ingredient ids directly.
HOPPER_RECIPE = {
    "type": "minecraft:crafting_shapeless",
    "category": "misc",
    "group": f"{MOD}:hopper_pot",
    "ingredients": ["minecraft:hopper", f"{MOD}:{POT}"],
    "result": {"id": f"{MOD}:{HOPPER}", "count": 1},
}

# The jar's waxed recipe is shapeless (honeycomb + botany pot), gated on
# `can_wax_pots`; the 26.3 shape takes ingredient ids directly.
WAXED_RECIPE = {
    "type": "minecraft:crafting_shapeless",
    "category": "misc",
    "group": f"{MOD}:waxed_pot",
    "ingredients": ["minecraft:honeycomb", f"{MOD}:{POT}"],
    "result": {"id": f"{MOD}:{WAXED}", "count": 1},
}


def pretty(value) -> bytes:
    return (json.dumps(value, indent=2, sort_keys=False) + "\n").encode()


def item_def(block: str) -> dict:
    return {"model": {"type": "minecraft:model", "model": f"{MOD}:item/{block}"}}


def shaped_basic_recipe(jar: zipfile.ZipFile, block: str) -> dict:
    """The jar's shaped recipe for one basic pot, in 26.3's spelling.

    The jar gates it on a `bookshelf:load_conditions` config option this port
    has no config for (dropped, as the basic pot's), and spells ingredients the
    1.21.1 way. The pattern, the five-material cell, the flower pot and the
    result are read from the jar, never guessed: a jar that disagrees stops.
    """
    source = json.loads(jar.read(f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"))
    pattern = source["pattern"]
    key = source["key"]
    material = key["M"]["item"]
    flower_pot = key["P"]["item"]
    result = source["result"]["id"]
    if pattern != ["M M", "MPM", " M "]:
        raise SystemExit(f"{block}: unexpected recipe pattern {pattern}")
    if flower_pot != "minecraft:flower_pot" or result != f"{MOD}:{block}":
        raise SystemExit(f"{block}: unexpected key/result ({flower_pot}, {result})")
    return {
        "type": "minecraft:crafting_shaped",
        "category": "misc",
        "group": f"{MOD}:basic_pot",
        "pattern": pattern,
        "key": {"M": material, "P": flower_pot},
        "result": {"id": result, "count": 1},
    }


def hopper_recipe(jar: zipfile.ZipFile, block: str) -> dict:
    """The jar's shapeless hopper recipe for one glazed, concrete or coloured hopper pot, in 26.3's spelling.

    The jar gates it on a `bookshelf:load_conditions` config option this port has
    no config for (dropped, as the hopper pot's), spells ingredients the 1.21.1
    way and uses `item` entries. The ingredients and the result are read from
    the jar, never guessed: a jar that disagrees stops. The jar's `_quick`
    shaped variant (5 glazed terracotta + hopper + flower pot) is not carried,
    exactly as the base hopper pot's `_quick` recipe is not.
    """
    source = json.loads(jar.read(f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"))
    if source["type"] != "minecraft:crafting_shapeless":
        raise SystemExit(f"{block}: unexpected recipe type {source['type']}")
    ingredients = [entry["item"] for entry in source["ingredients"]]
    result = source["result"]["id"]
    if result != f"{MOD}:{block}" or len(ingredients) != 2:
        raise SystemExit(f"{block}: unexpected ingredients/result ({ingredients}, {result})")
    return {
        "type": "minecraft:crafting_shapeless",
        "category": "misc",
        "group": f"{MOD}:hopper_pot",
        "ingredients": ingredients,
        "result": {"id": result, "count": 1},
    }


def waxed_recipe(jar: zipfile.ZipFile, block: str) -> dict:
    """The jar's shapeless waxed recipe for one waxed pot, in 26.3's spelling.

    The jar gates it on a `bookshelf:load_conditions` config option this port has
    no config for (dropped, as the waxed pot's), spells ingredients the 1.21.1
    way and uses `item` entries. The ingredients and the result are read from
    the jar, never guessed: a jar that disagrees stops.
    """
    source = json.loads(jar.read(f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"))
    if source["type"] != "minecraft:crafting_shapeless":
        raise SystemExit(f"{block}: unexpected recipe type {source['type']}")
    ingredients = [entry["item"] for entry in source["ingredients"]]
    result = source["result"]["id"]
    if result != f"{MOD}:{block}" or len(ingredients) != 2:
        raise SystemExit(f"{block}: unexpected ingredients/result ({ingredients}, {result})")
    return {
        "type": "minecraft:crafting_shapeless",
        "category": "misc",
        "group": f"{MOD}:waxed_pot",
        "ingredients": ingredients,
        "result": {"id": result, "count": 1},
    }


def carried_files(jar: zipfile.ZipFile) -> dict[str, bytes]:
    """Every file the carry writes: path -> bytes."""
    names = set(jar.namelist())
    out: dict[str, bytes] = {}
    for path in VERBATIM_FILES:
        out[path] = jar.read(path)
    for directory in VERBATIM_DIRS:
        prefix = directory + "/"
        found = sorted(name for name in names if name.startswith(prefix) and name.endswith(".json"))
        if not found:
            raise SystemExit(f"the jar has no files under {directory}")
        for name in found:
            out[name] = jar.read(name)
    for name in CROP_LOOT_TABLES:
        out[name] = pretty(crop_loot_table(jar, name))
    for block in (POT, HOPPER, WAXED):
        out[f"data/{MOD}/horizon/block/{block}.json"] = pretty(BLOCK_DECL)
        out[f"assets/{MOD}/items/{block}.json"] = pretty(item_def(block))
        out[f"data/{MOD}/loot_table/blocks/{block}.json"] = pretty(loot_table(block))
    # The sixteen coloured, the sixteen glazed and the sixteen concrete basic
    # pots: the jar's blockstate, block and item models and top texture,
    # verbatim; the block declaration, item definition, loot table, 26.3-shaped
    # recipe, lang line, tags and tab entry generated beside the three pots above.
    jar_lang = json.loads(jar.read(f"assets/{MOD}/lang/en_us.json"))
    lang = dict(LANG)
    for pots, suffix in (
        (COLOURED, "_terracotta_botany_pot"),
        (GLAZED, "_glazed_terracotta_botany_pot"),
        (CONCRETE, "_concrete_botany_pot"),
        (BRICKS, "_botany_pot"),
    ):
        top = suffix.removesuffix("_botany_pot") + "_pot_top.png"
        for block in pots:
            colour = block.removesuffix(suffix)
            for path in (
                f"assets/{MOD}/blockstates/{block}.json",
                f"assets/{MOD}/models/block/{block}.json",
                f"assets/{MOD}/models/item/{block}.json",
                f"assets/{MOD}/textures/block/{colour}{top}",
            ):
                out[path] = jar.read(path)
            out[f"data/{MOD}/horizon/block/{block}.json"] = pretty(BLOCK_DECL)
            out[f"assets/{MOD}/items/{block}.json"] = pretty(item_def(block))
            out[f"data/{MOD}/loot_table/blocks/{block}.json"] = pretty(loot_table(block))
            out[f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"] = pretty(
                shaped_basic_recipe(jar, block)
            )
            name = jar_lang.get(f"block.{MOD}.{block}")
            if name is None:
                raise SystemExit(f"the jar has no lang name for {block}")
            lang[f"block.{MOD}.{block}"] = name
    # The sixteen glazed, the sixteen concrete and the sixteen coloured
    # terracotta hopper pots: the jar's blockstate, block and item models (the
    # shared hopper template and each family's basic top texture are already
    # carried), the block declaration, item definition, loot table, 26.3-shaped
    # shapeless recipe, lang line, tags and tab entry.
    for block in GLAZED_HOPPER + CONCRETE_HOPPER + COLOURED_HOPPER + BRICK_HOPPER:
        for path in (
            f"assets/{MOD}/blockstates/{block}.json",
            f"assets/{MOD}/models/block/{block}.json",
            f"assets/{MOD}/models/item/{block}.json",
        ):
            out[path] = jar.read(path)
        out[f"data/{MOD}/horizon/block/{block}.json"] = pretty(BLOCK_DECL)
        out[f"assets/{MOD}/items/{block}.json"] = pretty(item_def(block))
        out[f"data/{MOD}/loot_table/blocks/{block}.json"] = pretty(loot_table(block))
        out[f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"] = pretty(
            hopper_recipe(jar, block)
        )
        name = jar_lang.get(f"block.{MOD}.{block}")
        if name is None:
            raise SystemExit(f"the jar has no lang name for {block}")
        lang[f"block.{MOD}.{block}"] = name
    # The sixteen concrete waxed pots: the jar's blockstate, block and item
    # models (the concrete top texture is already carried with the basic
    # family), the block declaration, item definition, loot table, 26.3-shaped
    # honeycomb recipe, lang line, tags and tab entry.
    for block in CONCRETE_WAXED:
        for path in (
            f"assets/{MOD}/blockstates/{block}.json",
            f"assets/{MOD}/models/block/{block}.json",
            f"assets/{MOD}/models/item/{block}.json",
        ):
            out[path] = jar.read(path)
        out[f"data/{MOD}/horizon/block/{block}.json"] = pretty(BLOCK_DECL)
        out[f"assets/{MOD}/items/{block}.json"] = pretty(item_def(block))
        out[f"data/{MOD}/loot_table/blocks/{block}.json"] = pretty(loot_table(block))
        out[f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"] = pretty(
            waxed_recipe(jar, block)
        )
        name = jar_lang.get(f"block.{MOD}.{block}")
        if name is None:
            raise SystemExit(f"the jar has no lang name for {block}")
        lang[f"block.{MOD}.{block}"] = name
    # The sixteen coloured terracotta waxed pots: the jar's blockstate, block
    # and item models (the coloured top texture is already carried with the
    # basic family), the block declaration, item definition, loot table,
    # 26.3-shaped honeycomb recipe, lang line, tags and tab entry.
    for block in COLOURED_WAXED:
        for path in (
            f"assets/{MOD}/blockstates/{block}.json",
            f"assets/{MOD}/models/block/{block}.json",
            f"assets/{MOD}/models/item/{block}.json",
        ):
            out[path] = jar.read(path)
        out[f"data/{MOD}/horizon/block/{block}.json"] = pretty(BLOCK_DECL)
        out[f"assets/{MOD}/items/{block}.json"] = pretty(item_def(block))
        out[f"data/{MOD}/loot_table/blocks/{block}.json"] = pretty(loot_table(block))
        out[f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"] = pretty(
            waxed_recipe(jar, block)
        )
        name = jar_lang.get(f"block.{MOD}.{block}")
        if name is None:
            raise SystemExit(f"the jar has no lang name for {block}")
        lang[f"block.{MOD}.{block}"] = name
    # The sixteen glazed terracotta waxed pots and the twelve brick waxed pots:
    # the jar's blockstate, block and item models (the glazed and brick top
    # textures are already carried with their basic families), the block
    # declaration, item definition, loot table, 26.3-shaped honeycomb recipe,
    # lang line, tags and tab entry.
    for block in GLAZED_WAXED + BRICK_WAXED:
        for path in (
            f"assets/{MOD}/blockstates/{block}.json",
            f"assets/{MOD}/models/block/{block}.json",
            f"assets/{MOD}/models/item/{block}.json",
        ):
            out[path] = jar.read(path)
        out[f"data/{MOD}/horizon/block/{block}.json"] = pretty(BLOCK_DECL)
        out[f"assets/{MOD}/items/{block}.json"] = pretty(item_def(block))
        out[f"data/{MOD}/loot_table/blocks/{block}.json"] = pretty(loot_table(block))
        out[f"data/{MOD}/recipe/{MOD}/crafting/{block}.json"] = pretty(
            waxed_recipe(jar, block)
        )
        name = jar_lang.get(f"block.{MOD}.{block}")
        if name is None:
            raise SystemExit(f"the jar has no lang name for {block}")
        lang[f"block.{MOD}.{block}"] = name
    out[f"data/{MOD}/horizon/menu/basic_pot_menu.json"] = pretty(MENU_DECL)
    out[f"data/{MOD}/horizon/menu/hopper_pot_menu.json"] = pretty(HOPPER_MENU_DECL)
    out[f"data/{MOD}/horizon/creative_tab/botany_pots.json"] = pretty(CREATIVE_TAB)
    out[f"assets/{MOD}/lang/en_us.json"] = pretty(lang)
    out[f"data/{MOD}/tags/block/botany_pots.json"] = pretty(POT_TAG)
    out[f"data/{MOD}/tags/item/botany_pots.json"] = pretty(POT_TAG)
    out[f"data/{MOD}/recipe/{MOD}/crafting/{POT}.json"] = pretty(RECIPE)
    out[f"data/{MOD}/recipe/{MOD}/crafting/{HOPPER}.json"] = pretty(HOPPER_RECIPE)
    out[f"data/{MOD}/recipe/{MOD}/crafting/{WAXED}.json"] = pretty(WAXED_RECIPE)
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jar", type=Path, default=DEFAULT_JAR)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    jar_path = args.jar.resolve()
    if not jar_path.exists():
        raise SystemExit(f"missing jar: {jar_path}")
    digest = hashlib.sha1(jar_path.read_bytes()).hexdigest()
    if digest != JAR_SHA1:
        raise SystemExit(f"jar SHA-1 is {digest}, expected {JAR_SHA1}")
    with zipfile.ZipFile(jar_path) as jar:
        files = carried_files(jar)
    pending = 0
    for name, data in sorted(files.items()):
        target = ROOT / name
        current = target.read_bytes() if target.exists() else None
        if current == data:
            continue
        if args.check:
            print(f"stale: {name}", file=sys.stderr)
            pending += 1
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
    if args.check:
        if pending:
            return 1
        print(f"carry check: {len(files)} files, 0 pending, jar SHA-1 {JAR_SHA1}")
        return 0
    print(f"carry: wrote {len(files)} files from jar SHA-1 {JAR_SHA1}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
