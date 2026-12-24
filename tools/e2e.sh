#!/usr/bin/env bash
# In-game check for Botany Pots: the basic pot (slice 1) and the hopper pot (slice 2).
#
# One offscreen creative launch, then in the Overworld on a platform:
#   1. the pot places and its block entity reads `growth=0/0 soil=none seed=none`;
#   2. dirt and wheat seeds go into the two menu slots (open the menu, click
#      each slot), and the pot reads `growth=0/1200 soil=minecraft:dirt
#      seed=minecraft:wheat_seeds`;
#   3. the growth tick runs: the counter advances over 40 ticks;
#   4. `gamerule random_tick_speed 0` does not stop it (a block-entity tick, not
#      a random tick), so the same pot keeps growing;
#   5. controls: a pot with no soil, one with sand (not in the crop's soil tag)
#      and one with a non-crop seed (a stick) stay at growth 0;
#   6. bone meals take the pot to the bone-meal cap (required - 20), then twenty
#      more ticks make it ready;
#   7. an empty-hand click harvests: the mature wheat crop's loot is popped and
#      the growth resets;
#   8. an empty-hand click on the reset pot harvests nothing;
#   8b. `/botanypots info` is operator-only: a LAN guest at permission level 0 is
#      refused while level-0 commands (`/help`, a `/msg` to the owner) still
#      answer that same guest, the owner's `/list` names the guest, and the
#      world's owner still reads the pot (the review finding).
#      `op`/`deop` are NOT used: they are dedicated-server commands and an
#      integrated server refuses both (commands/profiles.rs:16-23).
#   8c. the comparator gate: a VANILLA positive control first — a composter at
#      levels 5 and 3, on the comparator's input side, drives the wire at 5,
#      then 3, and 0 once removed (the pin's `diode_input_signal` reads
#      `pos + facing` and `diode_update_neighbors_in_front` drives the side
#      opposite it; `ctl setblock` writes without updates, so every block of
#      the rig goes through `/setblock`) — then the pot's own strength tracks
#      its growth (`ceil(14 * growth / required)`) and reads 15 once ready.
#      `SELFTEST=1` inverts the ready read there (it sits before the waxed
#      phase, so it now pre-empts that inversion).
#
# Slice 2 — the hopper pot (`botanypots:terracotta_hopper_botany_pot`), per the
# parity rule:
#   9. its recipe crafts in a real crafting table (hopper + botany pot -> one
#      hopper pot) and consumes both ingredients; pot-alone and hopper-alone
#      controls craft nothing (`tools/craft_check.py`);
#  10. the item is give-able, the block places and reads back, it is in
#      `#botanypots:botany_pots` (a dirt control is not), and its menu has the
#      fifteen slots;
#  11. a grown crop is harvested with **no click** and lands in the twelve
#      storage slots, and the growth resets;
#  12. control: a basic pot at ready stays ready for 40 ticks and yields nothing
#      (the same state, the same wait, no auto-harvest);
#  13. a hopper pot above a chest pushes its storage into the chest;
#  14. control: with all twelve slots full the harvest is popped at the pot, not
#      destroyed (upstream's `addItem` remainder is discarded — the defect this
#      port fixes);
#  15. an unknown `botanypots:` id is refused by `give` and by `setblock`.
#
# Waxed pot (`botanypots:terracotta_waxed_botany_pot`): planted with dirt +
# wheat seed it never grows over 200 ticks (the basic pot beside it grows),
# and a bone-meal click does nothing; its recipe (honeycomb + basic pot)
# crafts in the table via tools/craft_check.py, and it joins the pot tag.
#
# Coloured pot (`botanypots:white_terracotta_botany_pot`, one of the sixteen):
# it places, joins the pot tag, takes dirt + wheat seed through its two-slot
# menu and grows over a 40-tick window while the waxed control beside it stays
# frozen; its shaped recipe (5 white terracotta + flower pot) crafts in the
# table via tools/craft_check.py, and an unknown coloured id is refused. A
# frame of the planted pot is captured when SHOT_DIR is set (hosted), exported
# with the run and read-open after the mirror.
#
# Glazed pot (`botanypots:white_glazed_terracotta_botany_pot`, one of the
# sixteen): the same shape on the same shared pot type — places, joins the pot
# tag, takes dirt + wheat seed through its two-slot menu and grows over a
# 40-tick window beside the frozen waxed control; its shaped recipe (5 white
# glazed terracotta + flower pot) crafts in the table via tools/craft_check.py,
# an unknown glazed id is refused, and a frame is captured when SHOT_DIR is set.
#
# Concrete pot (`botanypots:white_concrete_botany_pot`, one of the sixteen): the
# same shape again on the shared pot type — places, joins the pot tag, takes
# dirt + wheat seed through its two-slot menu and grows over a 40-tick window
# beside the frozen waxed control; its shaped recipe (5 white concrete + flower
# pot) crafts in the table via tools/craft_check.py, an unknown concrete id is
# refused, and a frame is captured when SHOT_DIR is set.
#
# Glazed hopper pot (`botanypots:white_glazed_terracotta_hopper_botany_pot`, one
# of the sixteen): the already-ported hopper behaviour on the glazed family on
# the same shared pot type — places, joins the pot tag, opens its fifteen-slot
# menu, self-harvests a grown crop into its twelve storage slots with no click,
# and the storage exports into the chest placed below; its recipe (hopper +
# white glazed basic pot) crafts in the table via tools/craft_check.py, an
# unknown glazed hopper id is refused, and a frame is captured when SHOT_DIR is
# set.
#
# Concrete hopper pot (`botanypots:white_concrete_hopper_botany_pot`, one of the
# sixteen): the same hopper behaviour on the concrete family on the same shared
# pot type — places, joins the pot tag, opens its fifteen-slot menu,
# self-harvests a grown crop into its twelve storage slots with no click, and the
# storage exports into the chest placed below; its recipe (hopper + white
# concrete basic pot) crafts in the table via tools/craft_check.py, an unknown
# concrete hopper id is refused, and a frame is captured when SHOT_DIR is set.
#
# Concrete waxed pot (`botanypots:white_concrete_waxed_botany_pot`, one of the
# sixteen): the waxed behaviour on the concrete family on the same shared pot
# type — places, joins the pot tag, opens its two-slot menu, never grows over a
# 200-tick window while the basic pot beside it grows, and takes no bone meal;
# its recipe (honeycomb + white concrete basic pot) crafts in the table via
# tools/craft_check.py, an unknown concrete waxed id is refused, and a frame is
# captured when SHOT_DIR is set.
#
# Coloured hopper pot (`botanypots:white_terracotta_hopper_botany_pot`, one of
# the sixteen): the already-ported hopper behaviour on the coloured terracotta
# family on the same shared pot type — places, joins the pot tag, opens its
# fifteen-slot menu, self-harvests a grown crop into its twelve storage slots
# with no click, and the storage exports into the chest placed below; its recipe
# (hopper + white terracotta basic pot) crafts in the table via
# tools/craft_check.py, an unknown coloured hopper id is refused, and a frame is
# captured when SHOT_DIR is set.
#
# Coloured waxed pot (`botanypots:white_terracotta_waxed_botany_pot`, one of the
# sixteen): the waxed behaviour on the coloured terracotta family on the same
# shared pot type — places, joins the pot tag, opens its two-slot menu, never
# grows over a 200-tick window while the basic pot beside it grows, and takes no
# bone meal; its recipe (honeycomb + white terracotta basic pot) crafts in the
# table via tools/craft_check.py, an unknown coloured waxed id is refused, and a
# frame is captured when SHOT_DIR is set.
#
# Glazed waxed pot (`botanypots:white_glazed_terracotta_waxed_botany_pot`, one of
# the sixteen): the waxed behaviour on the glazed terracotta family on the same
# shared pot type — places, joins the pot tag, opens its two-slot menu, never
# grows over a 200-tick window while the basic pot beside it grows, and takes no
# bone meal; its recipe (honeycomb + white glazed basic pot) crafts in the table
# via tools/craft_check.py, an unknown glazed waxed id is refused, and a frame is
# captured when SHOT_DIR is set.
#
# Brick pot (`botanypots:stone_bricks_botany_pot`, one of the twelve): a basic
# pot on the same shared type for the brick material family — places, joins the
# pot tag, takes dirt + wheat seed through its two-slot menu and grows over a
# 40-tick window while the waxed control beside it stays frozen; its shaped
# recipe (5 stone bricks + flower pot) crafts in the table via
# tools/craft_check.py, an unknown brick id is refused, and a frame is captured
# when SHOT_DIR is set.
#
# Brick hopper pot (`botanypots:stone_bricks_hopper_botany_pot`, one of the
# twelve): the hopper behaviour on the brick material family on the same shared
# pot type — places, joins the pot tag, opens its fifteen-slot menu,
# self-harvests a grown crop into its twelve storage slots with no click, and the
# storage exports into the chest placed below; its recipe (hopper +
# stone_bricks basic pot) crafts in the table via tools/craft_check.py, an
# unknown brick hopper id is refused, and a frame is captured when SHOT_DIR is
# set.
#
# Brick waxed pot (`botanypots:stone_bricks_waxed_botany_pot`, one of the
# twelve): the waxed behaviour on the brick material family on the same shared
# pot type — places, joins the pot tag, opens its two-slot menu, never grows
# over a 200-tick window while the basic pot beside it grows, and takes no bone
# meal; its recipe (honeycomb + stone bricks basic pot) crafts in the table via
# tools/craft_check.py, an unknown brick waxed id is refused, and a frame is
# captured when SHOT_DIR is set.
#
# The block-drop path (in The End, which has no ambient item entities): a
# hopper pot that harvested wheat into storage is broken by a survival player.
# Upstream's pot removal drops its slots (`Containers.dropContentsOnDestroy`)
# and its loot table drops the pot item; the port declares a mod container and
# does not keep its contents, so the same happens here: the wheat (and the soil,
# the seed) spill as item entities and the pot item drops carrying no
# block_entity_data (a replaced pot reads empty). An empty vanilla chest broken
# beside it drops only itself.
# SELFTEST=break inverts the spill assertion (must fail).
#
# The block entity's saved data across a reload: two pots are planted in the
# Overworld platform (a sand pot whose crop cannot grow, so its bone-mealed
# counter is exact; a dirt pot grown to ready, whose counter clamps at 1200),
# their exact `/botanypots info` lines are read, the world is saved and quit,
# the same world is relaunched, and both pots must read their exact pre-quit
# lines again. A freshly placed pot reads empty afterwards (the differential),
# a second bone meal proves pot A's restored counter is live, and a comparator
# beside the ready pot reads 15 again (the in-memory signal mirror rebuilds on
# the restored pot's first tick). `SELFTEST=reload` inverts the reload
# assertion (must fail).
#
# Pot interactions: the jar's six `data/botanypots/recipe/minecraft/
# interaction/` recipes, compiled into the port's table. A hoe turns dirt into
# farmland (the readout's required drops 1200 -> 1090, farmland's +0.10), and
# coarse or rooted dirt into dirt (rooted dirt's extra drop is hanging roots);
# a shovel flattens the dirt family into a dirt path; a lava bucket in hand
# turns a water-bucket soil into stone (not a soil, so the crop freezes), and a
# water bucket turns a lava-bucket soil into obsidian. A stick click is the
# control. The hoe click is made by a survival player so its one durability of
# wear is observable. `SELFTEST=interaction` inverts the 1090 read (must fail).
#
# The nether crop: nether wart planted on soul sand. Its own data file names
# #botanypots:soil/soul_sand (carried) and sets no grow_time, so the readout's
# required is the 1200 default; the crop grows on the tag's soil, bone meal
# takes it to ready, and a click harvests nether wart. `SELFTEST=crops` inverts
# the required read (must fail).
#
# The sand crop: cactus planted on sand. Its own data file names
# #botanypots:soil/sand (carried) and sets no grow_time, so required is the
# 1200 default; it grows on sand, bone meal takes it to ready, and a click
# harvests cactus and resets the pot. `SELFTEST=crops` inverts this required
# read too (the nether wart inversion above fires first, the recorded
# pre-emption).
#
# The either-soil crop: sugar cane planted on sand, then on dirt. Its own data
# file names a bookshelf:either of #minecraft:sand and #minecraft:dirt, so the
# crop's compiled soil is a two-tag ingredient; it sets no grow_time (1200
# default) and 26.3's sugar cane has a single state (no age), so the harvest
# state is the block. It grows on both soils, bone meal takes it to ready, a
# click harvests sugar cane and resets the pot keeping the seed.
# `SELFTEST=crops` inverts this required read too (pre-empted as above). A frame
# is captured when SHOT_DIR is set.
#
# The mushroom crops: brown mushroom on netherrack (`#botanypots:soil/mushroom`)
# and on mycelium (the vanilla half), red mushroom on netherrack. The jar's
# files name a bookshelf:either of #minecraft:mushroom_grow_block and
# #botanypots:soil/mushroom; 26.3 no longer ships the vanilla tag (it renamed
# the block tag to #minecraft:overrides_mushroom_light_requirement with the
# same four members), so the port declares the jar's item tag name with them.
# Both crops set no grow_time (1200 default); a stone soil grows neither
# (control). Bone meal takes the brown pot to ready, a click harvests brown
# mushroom and resets the pot keeping the seed. `SELFTEST=crops` inverts this
# required read too (pre-empted as above). A frame is captured when SHOT_DIR is
# set.
#
# The sweet berry bush: sweet_berry_bush.json is
# {"type":"botanypots:block_derived_crop","block":"minecraft:sweet_berry_bush"} -
# no soil (the default #botanypots:soil/dirt), no input (the seed derives from
# the block item minecraft:sweet_berries) and no grow_time (1200 default). It
# grows on dirt, stone is the control, bone meal takes it to ready, a click
# harvests sweet berries and resets the pot keeping the seed. `SELFTEST=crops`
# inverts the required read (pre-empted by the nether wart inversion above). A
# frame is captured when SHOT_DIR is set.
#
# The cocoa crop: cocoa.json names block minecraft:cocoa and a bookshelf:either
# of #minecraft:jungle_logs and #botanypots:soil/jungle_log (itself
# #minecraft:jungle_logs), so no input (the seed derives from the block item
# minecraft:cocoa_beans) and no grow_time (1200 default); 26.3's cocoa ages
# 0..2, so the harvest state is age 2. It grows on jungle logs, stone is the
# control, bone meal takes it to ready, a click harvests cocoa beans and resets
# the pot keeping the seed. `SELFTEST=crops` inverts the required read
# (pre-empted by the nether wart inversion above). A frame is captured when
# SHOT_DIR is set.
#
# The kelp crop: kelp.json names block minecraft:kelp and #botanypots:soil/water
# (the carried tag holds the water-bucket family, minecraft:water_bucket first),
# so no input (the seed derives from the block item minecraft:kelp) and no
# grow_time (1200 default); 26.3's kelp head ages 0..25, so the harvest state is
# age 25. It grows on a water bucket, stone is the control, bone meal takes it to
# ready, a click harvests kelp and resets the pot keeping the seed.
# `SELFTEST=crops` inverts the required read (pre-empted by the nether wart
# inversion above). A frame is captured when SHOT_DIR is set.
#
# The vine and lichen crops: cave_vines.json names block minecraft:cave_vines on
# the default dirt tag with no grow_time; the pin maps that block's item to
# minecraft:glow_berries (block_items.rs:52), so glow berries are its seed, and
# its table's only pool is gated on berries=true, which the harvest cannot see:
# the port tops the produce up to one glow berry. twisting_vines.json and
# weeping_vines.json name their own block, the bookshelf:either of
# #minecraft:nylium (declared as an item tag) and #botanypots:soil/nether, and
# their own tables. glow_lichen.json names #botanypots:soil/moss and the jar's
# own carried table. 26.3's blockstates carry no age variant (cave_vines varies
# on berries, twisting/weeping are single, glow_lichen is a face multipart), so
# each harvest state is the block. The cave pot runs the full cycle on dirt; a
# stone control stays at 0; the twisting pot proves the nylium tag, the weeping
# pot the nether tag and the glow lichen pot the moss tag and its carried table.
# `SELFTEST=crops` inverts the cave vines required read (pre-empted by the
# nether wart inversion above). A frame is captured when SHOT_DIR is set.
#
# The grass and fern crops: short_grass.json and tall_grass.json are bare block
# rows whose drops override is the jar's botanypots:botanypots/minecraft/crop/grass
# table (an alternatives pool: 15% tall grass, else 30% wheat seeds, else short
# grass); fern.json and large_fern.json share …/ferns the same way.
# seagrass.json names #botanypots:soil/water and its own …/seagrass table. 26.3
# has no age variant on any of the five (short grass, fern and seagrass are
# single states; tall grass and large fern vary only on `half`), so each harvest
# state is the block. The short grass pot runs the full cycle on dirt with a
# stone control; the fern pot proves the shared ferns table and the seagrass pot
# the water tag. `SELFTEST=crops` inverts the short grass required read
# (pre-empted by the nether wart inversion above). A frame is captured when
# SHOT_DIR is set.
#
# The tall flowers and the azalea pair: lilac, peony, rose_bush and sunflower are
# bare block rows (the seed is the block item, the default dirt tag, no carried
# table) and so are azalea and flowering_azalea. 26.3's tall flowers vary only on
# `half`, and their table's entry is gated on `half=lower`, which the SDK's roll
# cannot pass: the pot tops the roll up with the produce. The azaleas have a
# single state and an unconditional table. The lilac pot runs the full cycle on
# dirt with a stone control; the two azalea pots prove their blocks grow and
# harvest. `SELFTEST=crops` inverts the lilac required read (pre-empted by the
# nether wart inversion above). A frame is captured when SHOT_DIR is set.
#
# The nether roots trio: crimson_roots.json, warped_roots.json and
# nether_sprouts.json are bare block rows (the seed is the block item, no
# carried table) whose soil is the `bookshelf:either` of #minecraft:nylium and
# the carried #botanypots:soil/nether. 26.3 has a single state for all three, so
# each harvest state is the block. The crimson roots pot runs the full cycle on
# netherrack (the nether tag's half) with a stone control, the warped roots pot
# grows on warped nylium (the either soil's nylium half), and the nether sprouts
# pot proves the third row grows and tops its shear-gated table up with the
# produce. `SELFTEST=crops` inverts the crimson roots required read (pre-empted
# by the nether wart inversion above). A frame is captured when SHOT_DIR is set.
#
# The remaining four crop files: bamboo.json is a bare block row on the dirt
# tag; chorus_flower.json names #botanypots:soil/end (end_stone) and a drops
# override naming the jar's carried …/chorus_flower table (one chorus fruit, a
# 12.5% chorus flower); pitcher_plant.json is a dirt-tag row whose input is a
# list (the flower or the pod); sea_pickle.json names the water tag with a
# render-only offset. 26.3 varies bamboo on age and leaves, the chorus flower on
# age 0..5, the pitcher plant on half and the sea pickle on pickles/waterlogged;
# no table entry is age-gated, so each harvest state is the block. The chorus
# flower pot runs the full cycle on end_stone with a stone control and harvests
# its carried table, the pitcher pot is planted from the pod and harvests the
# produce top-up, the sea pickle grows and harvests on a water bucket, and the
# bamboo grows and harvests its own table. `SELFTEST=crops` inverts the chorus
# flower required read (pre-empted by the nether wart inversion above). A frame
# is captured when SHOT_DIR is set.
#
# SELFTEST=1 runs the scenario and asserts the hopper pot's storage was EMPTY,
# which must fail (exit 1): that is the counterfactual for phase 11.
# SELFTEST=basic asserts the no-soil pot DID harvest, the slice-1 counterfactual.
# Every SELFTEST inversion's FAIL line carries the marker `(selftest, must fail)`
# so the hosted workflow can tell the intended inversion from an unrelated red
# (the template accepts an inverted leg only when that marker is present).
#
# SDK layout (0.2.x): GAME must be a **launcher-built** horizon-client carrying
# this package (`horizon-launcher native-build <port> … --trust-native-code`),
# because the mod's code is compiled into the game. The package also carries the
# content, so no `--dev-mod` is needed; DEV_MOD=1 adds the delivered
# `botanypots.hmod` as one anyway (for a build that only carries the code).
#
# CONTROL_GAME=<an unmodded launcher build> runs one extra leg first: the pot ids
# must be unknown there and the `/botanypots` command absent, which is what makes
# the scenario's positives non-vacuous.
#
# Every mod command is typed with `ctl chat "/cmd"`: `ctl command` runs the
# console path and bypasses the mod command path.
set -euo pipefail
trap 'echo "FAILED at line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=${CAMPAIGN_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}
# The port root is this script's parent directory in both layouts (campaign
# ports/botanypots locally, the author-repo root hosted); honour a PORT env
# override. (gh-slice's old PORT adaptation assumed the hosted CLONE is the
# port root, which dropped the repo directory and broke the manifest check.)
PORT=${PORT:-$(cd "$(dirname "$0")/.." && pwd)}
# The control binary is shared at the campaign pin it was published for; it must
# speak the same protocol as GAME, so point CTL at a horizon-ctl built from the
# game's own build when one is published for it. The game is the launcher build
# carrying this package.
CTL=${CTL:-$CLONE/ports/_shared/bin/horizon-ee172b7/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.4.1}}
SOCK=${SOCK:-/tmp/opencode/botanypots-e2e.sock}
GSOCK=${GSOCK:-/tmp/opencode/botanypots-e2e-guest.sock}
SELFTEST=${SELFTEST:-0}
# DEV_MOD=1 also hands the delivered package to the game with `--dev-mod`.
DEV_MOD=${DEV_MOD:-0}
WORLD=BotanyPotsE2E
CONTROL_WORLD=BotanyPotsControl

POT=botanypots:terracotta_botany_pot
HOPPER=botanypots:terracotta_hopper_botany_pot
WAXED=botanypots:terracotta_waxed_botany_pot
WHITE=botanypots:white_terracotta_botany_pot
WHITE_GLAZED=botanypots:white_glazed_terracotta_botany_pot
WHITE_CONCRETE=botanypots:white_concrete_botany_pot
WHITE_GLAZED_HOPPER=botanypots:white_glazed_terracotta_hopper_botany_pot
WHITE_CONCRETE_HOPPER=botanypots:white_concrete_hopper_botany_pot
WHITE_CONCRETE_WAXED=botanypots:white_concrete_waxed_botany_pot
WHITE_COLOURED_HOPPER=botanypots:white_terracotta_hopper_botany_pot
WHITE_COLOURED_WAXED=botanypots:white_terracotta_waxed_botany_pot
WHITE_GLAZED_WAXED=botanypots:white_glazed_terracotta_waxed_botany_pot
STONE_BRICKS_POT=botanypots:stone_bricks_botany_pot
STONE_BRICKS_HOPPER=botanypots:stone_bricks_hopper_botany_pot
STONE_BRICKS_WAXED=botanypots:stone_bricks_waxed_botany_pot

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/horizon-mod.toml" ] || { echo "missing package manifest: $PORT/horizon-mod.toml" >&2; exit 1; }
[ -f "$PORT/botanypots.hmod" ] || { echo "missing package: $PORT/botanypots.hmod" >&2; exit 1; }

SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}"/botanypots-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")"
rm -f "$SOCK"
cd "$SCRATCH"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
# The LAN guest's own control client (its own socket, its own game home). A
# guest's command is a network command run by the server at the guest's own
# permission level, which is 0 when the world was opened with guest commands
# off (`lan open 0`; lan/hub.rs `default_permission`).
gctl() { "$CTL" --socket "$GSOCK" "$@"; }
fail() {
    echo "FAIL: $*" >&2
    # The launcher's game log is the only place a hook panic or a refused
    # engine write shows: keep its error lines with the failure.
    if [ -f "${SOCK}.log" ]; then
        echo "--- game log errors (${SOCK}.log) ---" >&2
        grep -iE "panic|error|exception|refus" "${SOCK}.log" | tail -20 >&2 || true
    fi
    exit 1
}
say() { echo "== $* =="; }
count_item() { ctl inventory | jq -r --arg i "$1" '.counts[$i] // 0'; }
dropped_item() {
    ctl entities "${2:-10}" item \
        | jq -r --arg i "$1" '[.entities[] | select(.kind == "item" and .item.item == $i) | .item.count] | add // 0'
}
# The comparator strength `BotanyPotBlockEntity.updateComparatorLevel` gives:
# 15 at ready, else ceil(14 * growth / required), 0 with no crop.
expected_signal() { # growth required [ready]
    if [ "${3:-false}" = true ]; then
        echo 15
    elif [ "$2" -le 0 ]; then
        echo 0
    else
        echo $(( (14 * $1 + $2 - 1) / $2 ))
    fi
}
# A redstone wire's own `power` property (the readout a comparator is proved
# by), from the reply's `.state` (`.block` is only the block's name). A property
# at its default may not be printed, so a wire with no `power=` is power 0; -1
# when the block there is not a wire.
wire_power() { # x y z
    local state power
    state=$(ctl block "$1" "$2" "$3" | jq -r '.state // ""')
    case "$state" in
        "minecraft:redstone_wire"|"minecraft:redstone_wire["*) ;;
        *) echo "  not a redstone wire at $1 $2 $3: '$state'" >&2; echo -1; return 0 ;;
    esac
    power=$(printf '%s' "$state" | sed -n 's/.*power=\([0-9][0-9]*\).*/\1/p')
    printf '%s' "${power:-0}"
}
info() {
    ctl chat "/botanypots info $1 $2 $3" >/dev/null
    ctl wait 2 >/dev/null
    local reply line
    reply=$(ctl messages 4)
    line=$(printf '%s' "$reply" | jq -r '.chat[]' 2>/dev/null | grep -m1 -E "^botanypots:[a-z0-9_]+: " || true)
    if [ -z "$line" ]; then
        # A silent readout used to fail with only `readout: ''` (2026-11-10), which
        # says nothing about *why*; keep the reply so the next run can tell an
        # unregistered command from a late chat line or a missing block entity.
        echo "  no readout for /botanypots info $1 $2 $3; last chat: $reply" >&2
    fi
    printf '%s\n' "$line"
}
growth_of() { info "$1" "$2" "$3" | sed -n 's/.*growth=\([0-9][0-9]*\)\/.*/\1/p'; }
required_of() { info "$1" "$2" "$3" | sed -n 's/.*growth=[0-9][0-9]*\/\([0-9][0-9]*\).*/\1/p'; }
soil_of() { info "$1" "$2" "$3" | sed -n 's/.*soil=\([^ ]*\).*/\1/p'; }
seed_of() { info "$1" "$2" "$3" | sed -n 's/.*seed=\([^ ]*\).*/\1/p'; }
ready_of() { info "$1" "$2" "$3" | sed -n 's/.*ready=\([a-z]*\).*/\1/p'; }
stand_near() { # x z
    # A server /tp, not the client-side `ctl tp`: after a menu was open (the
    # crafting table in craft_check) the client position write is swallowed or
    # rubber-banded, which left the player at the table and made the next
    # placement fail out of reach (measured run 50069620815: the stand read
    # back [11.5,101,-2.5] after tp to 22.5,101,3.5). craft_check.py already
    # documents the same trap and uses the server path; the client tp stays as
    # a fallback for a game without commands.
    ctl command "tp @s $1.5 101 $(($2 + 3)).5" >/dev/null \
        || ctl tp "$1.5" 101 "$(($2 + 3)).5" >/dev/null
    ctl look 180 0 >/dev/null
    ctl wait 4 >/dev/null
}
place_pot() { # x y z [item]
    local item=${4:-$POT}
    stand_near "$1" "$3"
    ctl setblock "$1" $(( $2 - 1 )) "$3" minecraft:stone >/dev/null
    ctl give "$item" 1 >/dev/null || fail "cannot give $item"
    ctl wait 2 >/dev/null
    ctl select "$item" >/dev/null || fail "cannot select $item"
    ctl wait 2 >/dev/null
    ctl place "$1" "$2" "$3" --item "$item" >/dev/null || fail "cannot place $item at $1 $2 $3"
    ctl wait 3 >/dev/null
    [ "$(ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"')" = "$item" ] \
        || fail "the placed block at $1 $2 $3 is not the pot"
}
place_hopper() { # x y z [item]  (the block below is set by the caller)
    local item=${4:-$HOPPER}
    stand_near "$1" "$3"
    echo "  placer stand: $(ctl state | jq -c '.player.position' 2>/dev/null || echo '?')"
    echo "  place target: $(ctl block "$1" "$2" "$3" | jq -r '.block // "?"') below: $(ctl block "$1" $(( $2 - 1 )) "$3" | jq -r '.block // "?"')"
    local path="" dz
    for dz in 1 2 3; do
        path="$path $dz:$(ctl block "$1" "$2" "$dz" | jq -r '.block // "?"')/$(ctl block "$1" $(( $2 - 1 )) "$dz" | jq -r '.block // "?"')"
    done
    echo "  path y$2/y$(( $2 - 1 )) at z1..3:$path"
    ctl command "clear @s" >/dev/null
    ctl give "$item" 1 >/dev/null || fail "cannot give $item"
    ctl wait 2 >/dev/null
    ctl select "$item" >/dev/null || fail "cannot select $item"
    ctl wait 2 >/dev/null
    local placed
    placed=$(ctl place "$1" "$2" "$3" --item "$item" 2>&1) || fail "cannot place $item at $1 $2 $3: $placed"
    ctl wait 3 >/dev/null
    [ "$(ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"')" = "$item" ] \
        || fail "the placed block at $1 $2 $3 is not the hopper pot"
}
put_in_slot() { # pot-slot item
    # A menu click moves the cursor stack, not the hotbar stack: pick the item
    # up from its inventory slot first, then click the pot's slot.
    local src
    src=$(ctl screen | jq -r --arg i "$2" \
        '[.slots[] | select(.slot < 36 and .item == $i) | .slot] | map(.) | .[0] // ""' 2>/dev/null || true)
    if [ -z "$src" ]; then
        echo "screen with no $2:" >&2
        ctl screen >&2
        fail "$2 is not in the inventory"
    fi
    ctl click-slot "$src" >/dev/null || fail "cannot pick up $2 from slot $src"
    ctl wait 2 >/dev/null
    ctl click-slot "$1" >/dev/null || fail "cannot place $2 into pot slot $1"
    ctl wait 2 >/dev/null
}

open_menu() { # x y z [expected container slots]
    local want=${4:-2}
    ctl interact "$1" "$2" "$3" >/dev/null || fail "the click did not open the pot menu"
    ctl wait-for screen container --timeout 10 >/dev/null \
        || fail "the pot did not open a menu (screen=$(ctl state | jq -r '.screen // ""'))"
    local slots
    slots=$(ctl screen | jq '[.slots[] | select(.slot >= 300)] | length' 2>/dev/null || echo 0)
    [ "$slots" = "$want" ] || fail "the pot menu shows $slots slots, expected $want"
}

insert_slots() { # x y z soil seed [expected container slots]
    local want=${6:-2}
    ctl command "clear @s" >/dev/null
    ctl give "$4" 1 >/dev/null || fail "cannot give $4"
    ctl wait 2 >/dev/null
    open_menu "$1" "$2" "$3" "$want"
    echo "menu slots: $want"
    put_in_slot 300 "$4"
    ctl close >/dev/null 2>&1 || true
    ctl wait 3 >/dev/null
    ctl command "clear @s" >/dev/null
    ctl give "$5" 1 >/dev/null || fail "cannot give $5"
    ctl wait 2 >/dev/null
    open_menu "$1" "$2" "$3" "$want"
    put_in_slot 301 "$5"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}

# The hopper pot's storage slots are 303..314 (300 is soil, 301 seed, 302 tool).
storage_count() { # item -> the item's total in the twelve storage slots
    ctl screen \
        | jq -r --arg i "$1" \
            '[.slots[] | select(.slot >= 303 and .slot <= 314 and .item == $i) | .count] | add // 0'
}
storage_slots_used() { # item -> how many storage slots hold it
    ctl screen \
        | jq -r --arg i "$1" \
            '[.slots[] | select(.slot >= 303 and .slot <= 314 and .item == $i)] | length'
}
# An empty hand: a right click on a pot holding bone meal fertilises instead of
# opening the menu, so a storage read must clear the selected hotbar slot first.
empty_hand() {
    ctl command "item replace entity @s hotbar.0 with minecraft:air" >/dev/null 2>&1 || true
    ctl select 1 >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
}
# The mod's config file, in the game folder the launch opened (`config/` beside
# `options.txt`).
CONFIG_FILE_PATH=$SCRATCH/game/config/botanypots-common.toml
# Replace the config atomically (a temp file and a rename, so the game's once-a-
# second mtime poll never reads half a write), then let the poll fire
# (`config_reloading`): 60 ticks is three of its seconds.
set_config() { # global_growth_modifier efficiency_growth_modifier damage_harvest_tool default_harvest_stack
    printf '[gameplay]\nglobal_growth_modifier = %s\nefficiency_growth_modifier = %s\ndamage_harvest_tool = %s\ndefault_harvest_stack = %s\n' \
        "$1" "$2" "$3" "$4" > "$CONFIG_FILE_PATH.tmp" || fail "cannot write the config"
    mv "$CONFIG_FILE_PATH.tmp" "$CONFIG_FILE_PATH" || fail "cannot replace the config"
    ctl wait 60 >/dev/null
}
# A pot's own storage readout, with its menu opened and closed around it.
pot_storage_count() { # x y z item
    empty_hand
    open_menu "$1" "$2" "$3" 15
    local n
    n=$(storage_count "$4")
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    printf '%s' "$n"
}
# What a container below holds, read from the server's own block data: the
# harness cannot open a vanilla chest menu at this pin (the click lands and
# `screen` stays `playing`), so the export is read back as NBT, which is the
# server's authoritative contents.
chest_items() { # x y z -> the /data get reply
    ctl command "data get block $1 $2 $3 Items" >/dev/null
    ctl wait 4 >/dev/null
    ctl messages 6 | jq -r '.chat[]' | grep -m1 "block data" || true
}
# The damage value of the harvest tool in a pot's slot 2, read from the pot's
# own item data (the menu is not needed).
pot_tool_damage() { # x y z
    chest_items "$1" "$2" "$3" | python3 -c '
import re, sys
text = sys.stdin.read()
seg = text.split("Slot:2", 1)[-1] if "Slot:2" in text else text
m = re.search(r"damage\"?\s*:\s*(\d+)", seg)
print(m.group(1) if m else "")
'
}
# Bone meal a pot to its cap without ever clicking a ready pot: a click on a
# ready basic pot harvests, and a click on a ready hopper pot opens the menu.
bone_meal_to_ready() { # x y z [tries]
    local tries=${4:-3} i growth required
    stand_near "$1" "$3"
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
        || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
    ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
    ctl wait 2 >/dev/null
    [ "$(ctl state | jq -r '.held.item // ""')" = "minecraft:bone_meal" ] \
        || fail "the held item is not bone meal"
    for i in $(seq "$tries"); do
        if [ "$(ready_of "$1" "$2" "$3")" = true ]; then
            return 0
        fi
        # Only fertilise below the bone-meal cap: a pot at the cap cannot grow, and a
        # click on one that ripened inside the two-tick read window harvests it
        # instead (the trap the notes record). At the cap it ripens on its own.
        growth=$(growth_of "$1" "$2" "$3")
        required=$(required_of "$1" "$2" "$3")
        if [ -n "$growth" ] && [ -n "$required" ] && [ "$growth" -lt $((required - 20)) ]; then
            ctl interact "$1" "$2" "$3" >/dev/null || fail "the bone meal click failed"
            ctl close >/dev/null 2>&1 || true
        fi
        ctl wait 25 >/dev/null
    done
    for i in $(seq 12); do
        if [ "$(ready_of "$1" "$2" "$3")" = true ]; then
            return 0
        fi
        ctl wait 5 >/dev/null
    done
    [ "$(ready_of "$1" "$2" "$3")" = true ] || fail "the pot is not ready after $tries bone meals"
}

# The 6000-tick sculk-family crops need more than the eight meals
# bone_meal_to_ready carries in the hand: restock each round, and fertilise
# only below the bone-meal cap so a pot that ripens inside the read window is
# never harvested by a meal.
bone_meal_to_ready_long() { # x y z
    local i j growth required
    stand_near "$1" "$3"
    for i in $(seq 4); do
        ctl command "clear @s" >/dev/null
        ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
            || fail "cannot give bone meal"
        ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
        ctl wait 2 >/dev/null
        for j in $(seq 8); do
            if [ "$(ready_of "$1" "$2" "$3")" = true ]; then
                return 0
            fi
            growth=$(growth_of "$1" "$2" "$3")
            required=$(required_of "$1" "$2" "$3")
            if [ -n "$growth" ] && [ -n "$required" ] && [ "$growth" -lt $((required - 20)) ]; then
                ctl interact "$1" "$2" "$3" >/dev/null || fail "the bone meal click failed"
                ctl close >/dev/null 2>&1 || true
            fi
            ctl wait 25 >/dev/null
        done
    done
    for i in $(seq 12); do
        if [ "$(ready_of "$1" "$2" "$3")" = true ]; then
            return 0
        fi
        ctl wait 5 >/dev/null
    done
    [ "$(ready_of "$1" "$2" "$3")" = true ] \
        || fail "the 6000-tick pot is not ready after 32 bone meals"
}

# The same for a hopper pot, which never *stays* ready: its tick harvests the
# moment it reaches the required ticks, so readiness is not observable. Three
# meals always reach the cap (3 x 400 > required - 20), and twenty more ticks
# make it ready, so the caller only has to wait and read the storage.
bone_meal_to_cap() { # x y z [clicks]
    local clicks=${4:-3} i
    stand_near "$1" "$3"
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
        || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
    ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
    ctl wait 2 >/dev/null
    [ "$(ctl state | jq -r '.held.item // ""')" = "minecraft:bone_meal" ] \
        || fail "the held item is not bone meal"
    local i before after last="" required
    for i in $(seq "$clicks"); do
        before=$(growth_of "$1" "$2" "$3")
        required=$(required_of "$1" "$2" "$3")
        # The hopper pot harvests the tick it ripens, so a growth that fell since the
        # last read *is* the harvest — there is nothing left to fertilise. (The pot
        # can ripen during the wait after a meal, before the next click: a run on
        # 2026-11-20 measured `growth 3 -> 566` and the old `&&` chain then exited
        # the script under `set -e` instead of stopping the loop.)
        if [ -n "$last" ] && [ -n "$before" ] && [ "$before" -lt "$last" ]; then
            echo "  bone meal $i: harvested before the click (growth $last -> $before)"
            return 0
        fi
        # A pot at the bone-meal cap cannot grow; clicking it only risks a harvest if
        # it ripened inside the read window, so wait for its own tick instead.
        if [ -n "$before" ] && [ -n "$required" ] && [ "$before" -ge $((required - 20)) ]; then
            ctl wait 25 >/dev/null
            continue
        fi
        # Aim at the south face: the pot's shape is only half a block high, and a
        # click aimed at the block's centre sits on that shape's top edge (a click
        # there sometimes misses entirely).
        ctl interact "$1" "$2" "$3" south >/dev/null || fail "the bone meal click failed"
        # A click on a pot already at the cap falls through to the menu.
        ctl close >/dev/null 2>&1 || true
        ctl wait 25 >/dev/null
        after=$(growth_of "$1" "$2" "$3")
        echo "  bone meal $i: growth $before -> $after"
        # A harvest resets the growth to below where it was: the pot is done.
        if [ -n "$after" ] && [ -n "$before" ] && [ "$after" -lt "$before" ]; then
            return 0
        fi
        last=$after
    done
}

# Fill a hopper pot's twelve storage slots with a full stack of sticks each, so
# the next harvest cannot fit (the overflow control). Left-click swaps the held
# stack into an empty slot, so each slot takes one pick-up and one click.
fill_storage_with_sticks() { # x y z
    ctl command "clear @s" >/dev/null
    local i slot src
    for i in $(seq 12); do
        ctl command "give @s minecraft:stick 64" >/dev/null
    done
    ctl wait 5 >/dev/null
    open_menu "$1" "$2" "$3" 15
    for slot in $(seq 303 314); do
        src=$(ctl screen | jq -r \
            '[.slots[] | select(.slot < 36 and .item == "minecraft:stick") | .slot] | .[0] // ""')
        [ -n "$src" ] || fail "no stick stack left for storage slot $slot"
        ctl click-slot "$src" >/dev/null || fail "cannot pick up the sticks"
        ctl wait 1 >/dev/null
        ctl click-slot "$slot" >/dev/null || fail "cannot fill storage slot $slot"
        ctl wait 1 >/dev/null
    done
    ctl close >/dev/null 2>&1 || true
    ctl wait 3 >/dev/null
}

cleanup() {
    local status=$?
    gctl quit >/dev/null 2>&1 || true
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    rm -rf "$SCRATCH" || true
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch [WORLD] [DIRECTORY] [GAME]
    local world=${1:-$WORLD} dir=${2:-$SCRATCH} game=${3:-$GAME}
    rm -f "$SOCK"
    cd "$dir"
    local args=(--game "$game" --world "$world" --seed 20261105 --creative --offscreen --wait
                --game-dir "$dir/game" --resources "$RES")
    if [ "$DEV_MOD" = 1 ]; then
        say "launch (offscreen renderer, creative, --dev-mod botanypots.hmod)"
        args+=(--dev-mod "$PORT/botanypots.hmod")
    else
        say "launch (offscreen renderer, creative, the launcher build carries the package)"
    fi
    if ! "$CTL" --socket "$SOCK" launch "${args[@]}"; then
        # The game's own log is the only evidence of why it died; print it so
        # the mirrored run log carries the panic instead of just "game exited".
        echo "launch failed; the game's logs:" >&2
        for f in "$SOCK".log "$dir"/*.log "$dir"/game/logs/*.log "$dir"/game/crash-reports/*.txt; do
            if [ -f "$f" ]; then
                echo "--- $f" >&2
                tail -n 80 "$f" >&2
            fi
        done
        fail "the game did not launch"
    fi
    ctl wait-ready 180
    if grep -q "content mods not loaded" "${SOCK}.log" 2>/dev/null; then
        grep "content mods not loaded" "${SOCK}.log" >&2
        fail "the content mod did not load"
    fi
}

# CONTROL_GAME: an unmodded launcher build in its own scratch home and folder. The
# pot ids must be unknown there and no `/botanypots` command may answer; if either
# resolves, the main run proves nothing about this package.
control_game_leg() {
    say "control: an unmodded launcher build (no package)"
    local dir=$SCRATCH/control
    mkdir -p "$dir/game"
    (
        export HORIZON_HOME=$dir/game HORIZON_LAUNCHER_HOME=$dir/launcher \
               XDG_DATA_HOME=$dir/data XDG_CONFIG_HOME=$dir/config
        DEV_MOD=0 launch "$CONTROL_WORLD" "$dir" "$CONTROL_GAME"
        local x z
        x=$(ctl state | jq -r '.player.position[0]' | cut -d. -f1)
        z=$(ctl state | jq -r '.player.position[2]' | cut -d. -f1)
        ctl command "fill $((x-4)) 100 $((z-4)) $((x+4)) 100 $((z+4)) minecraft:stone" >/dev/null
        ctl command "fill $((x-4)) 101 $((z-4)) $((x+4)) 110 $((z+4)) minecraft:air" >/dev/null
        ctl tp "$x.5" 101 "$((z+3)).5" >/dev/null
        ctl wait 10
        ctl command "give @s botanypots:terracotta_botany_pot 1" >/dev/null || true
        ctl setblock "$((x-2))" 102 "$((z+1))" botanypots:terracotta_botany_pot >/dev/null || true
        ctl setblock "$((x-4))" 102 "$((z+1))" botanypots:terracotta_hopper_botany_pot >/dev/null || true
        ctl wait 6
        local name held hopper reply
        name=$(ctl block "$((x-2))" 102 "$((z+1))" | jq -r '.block // ""')
        hopper=$(ctl block "$((x-4))" 102 "$((z+1))" | jq -r '.block // ""')
        held=$(count_item botanypots:terracotta_botany_pot)
        echo "  placed blocks: $name and $hopper; pots in inventory: $held"
        [ "$name" = "minecraft:air" ] || fail "the control game holds $name, so the pot id was known"
        [ "$hopper" = "minecraft:air" ] || fail "the control game holds $hopper, so the hopper pot id was known"
        [ "$held" = 0 ] || fail "the control game holds $held pot items, so the pot id was known"
        ctl chat "/botanypots info $((x-2)) 102 $((z+1))" >/dev/null
        ctl wait 4
        # The typed line echoes back in chat; only the mod's own reply matches
        # `<block>: …` or `not a botany pot`, so match those shapes only.
        reply=$(ctl messages 6 | jq -r '.chat[]' \
            | grep -E "^botanypots:[a-z0-9_]+: |not a botany pot" || true)
        echo "  native command reply: ${reply:-none}"
        [ -z "$reply" ] || fail "the control game answered a /botanypots command: $reply"
        echo "  without the package: no pot block, no hopper pot block, no pot item, no pot command"
        ctl quit >/dev/null 2>&1 || true
    )
    sleep 3
    rm -rf "$dir"
}

if [ -n "$CONTROL_GAME" ]; then control_game_leg; fi
launch

say "an Overworld platform at y=100, away from the terrain"
PX=$(ctl state | jq -r '.player.position[0]' | cut -d. -f1)
PZ=$(ctl state | jq -r '.player.position[2]' | cut -d. -f1)
ctl command "fill $((PX-8)) 100 $((PZ-8)) $((PX+8)) 100 $((PZ+8)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-8)) $((PX+8)) 110 $((PZ+8)) minecraft:air" >/dev/null
# A wide apron under every crop row (the rows run to z=PZ-21): a harvest pops
# its items at the pot, and an item with a sideways velocity must not be able
# to leave the platform and fall into the void (runs 51416074687 and
# 51428683012 lost spore blossom / cave vines harvests that way).
ctl command "fill $((PX-16)) 100 $((PZ-24)) $((PX+16)) 100 $((PZ-6)) minecraft:stone" >/dev/null
ctl tp "$PX.5" 101 "$(($PZ+3)).5" >/dev/null
ctl wait 10
ctl command "gamerule spawn_mobs false" >/dev/null
ctl command "gamerule spawn_monsters false" >/dev/null
ctl command "kill @e[type=!minecraft:player]" >/dev/null
ctl wait 10
Y=102
X1=$PX; Z1=$((PZ + 1))
X2=$((PX - 2)); Z2=$((PZ + 1))
X3=$((PX - 4)); Z3=$((PZ + 1))
X4=$((PX - 6)); Z4=$((PZ + 1))
X5=$((PX + 2)); Z5=$((PZ + 1))
X6=$((PX + 4)); Z6=$((PZ + 1))
X7=$((PX - 8)); Z7=$((PZ + 4))
X8=$((PX + 6)); Z8=$((PZ + 4))
X9=$((PX + 8)); Z9=$((PZ + 4))
X10=$((PX + 6)); Z10=$((PZ + 1))
X11=$((PX + 4)); Z11=$((PZ + 5))
X12=$((PX - 2)); Z12=$((PZ + 5))
X13=$((PX - 4)); Z13=$((PZ + 4))
X14=$((PX - 6)); Z14=$((PZ + 4))
X15=$((PX - 8)); Z15=$((PZ + 1))
X16=$((PX + 8)); Z16=$((PZ - 2))
X17=$((PX + 2)); Z17=$((PZ - 5))
X18=$((PX + 4)); Z18=$((PZ - 5))
X19=$((PX + 6)); Z19=$((PZ - 5))
X20=$((PX + 2)); Z20=$((PZ - 3))
X21=$((PX - 2)); Z21=$((PZ - 3))
X22=$((PX - 8)); Z22=$((PZ - 2))
X23=$((PX - 4)); Z23=$((PZ - 5))
X24=$((PX - 3)); Z24=$((PZ - 1))
X25=$((PX - 1)); Z25=$((PZ - 1))
# X26..X29 are the mushroom pots: x columns no other phase uses (so no later
# placement ray can cross them), in one z row.
X26=$((PX - 7)); Z26=$((PZ + 2))
X27=$((PX - 5)); Z27=$((PZ + 2))
X28=$((PX + 1)); Z28=$((PZ + 2))
X29=$((PX + 5)); Z29=$((PZ + 2))
# X30/X31 are the sweet berry pots, in the mushroom row: x columns no other
# phase stands in front of (see the sugar cane note above).
X30=$((PX - 3)); Z30=$((PZ + 2))
X31=$((PX + 7)); Z31=$((PZ + 2))
# X32/X33 are the cocoa pots, also in the mushroom row: PX+3 is a column no
# other phase stands in front of, and PX-1 shares only the sugar cane pot's
# column, whose pot sits at z=PZ-1 behind the cocoa pot on the stand's -z ray.
X32=$((PX + 3)); Z32=$((PZ + 2))
X33=$((PX - 1)); Z33=$((PZ + 2))
# X34/X35 are the kelp pots, on the fresh z=PZ+3 row: no existing pot shares
# their x column in z=PZ+3..PZ+6 (the placement ray), and no later phase
# stands at those columns, so the ray stays clear both ways.
X34=$((PX - 7)); Z34=$((PZ + 3))
X35=$((PX + 5)); Z35=$((PZ + 3))
# X36/X37 are the lily pad pots, on the fresh z=PZ-6 row: no pot exists there
# and no later phase stands in front of it (every stand_near(x, z) puts the
# player at (x, 101, z+3) looking down -z; the later stands sit at z >= PZ-1,
# whose rays cover z=PZ-1..PZ-5 at most).
X36=$((PX - 1)); Z36=$((PZ - 6))
X37=$((PX + 1)); Z37=$((PZ - 6))
# X38/X39 are the dandelion pots, one row behind the lily pad pots on z=PZ-7:
# their x columns (PX-3, PX+7) carry no pot in the placement ray (z=PZ-4..PZ-7)
# and no later phase stands in front of them.
X38=$((PX - 3)); Z38=$((PZ - 7))
X39=$((PX + 7)); Z39=$((PZ - 7))
# X40/X41 are the pumpkin pots, one row behind the dandelion pots on z=PZ-8:
# their x columns (PX-5, PX+5) carry no pot in the placement ray (z=PZ-5..PZ-8)
# and no later phase stands in front of them.
X40=$((PX - 5)); Z40=$((PZ - 8))
X41=$((PX + 5)); Z41=$((PZ - 8))
# X42/X43/X44 are the torchflower pots (the seeds pot, the flower pot and the
# stone control), one row behind the pumpkin pots on z=PZ-9: their x columns
# (PX+2, PX-2, PX+6) carry no pot in the placement ray (z=PZ-6..PZ-9) and no
# later phase stands in front of them.
X42=$((PX + 2)); Z42=$((PZ - 9))
X43=$((PX - 2)); Z43=$((PZ - 9))
X44=$((PX + 6)); Z44=$((PZ - 9))
# X45/X46 are the sculk pots (the crop pot and the stone control), one row
# behind the torchflower pots on z=PZ-10: their x columns (PX-7, PX+3) carry
# no pot in the placement ray (z=PZ-7..PZ-10) and no later phase stands in
# front of them.
X45=$((PX - 7)); Z45=$((PZ - 10))
X46=$((PX + 3)); Z46=$((PZ - 10))
# X47..X49 are the coral pots (the fire coral block, the fire coral fan and the
# stone control), one row behind the sculk pots on z=PZ-11: their x columns
# (PX-1, PX+1, PX+7) carry no pot in the placement ray (z=PZ-8..PZ-11) and no
# later phase stands in front of them (every later stand sits at z >= PZ-5).
X47=$((PX - 1)); Z47=$((PZ - 11))
X48=$((PX + 1)); Z48=$((PZ - 11))
X49=$((PX + 7)); Z49=$((PZ - 11))
# X50..X52 are the sculk-family pots (the catalyst crop, the stone control and
# the vein crop), two rows behind the coral pots on z=PZ-12: their x columns
# (PX-4, PX, PX+4) carry no pot in the placement ray (z=PZ-9..PZ-12) and no
# later phase stands in front of them.
X50=$((PX - 4)); Z50=$((PZ - 12))
X51=$PX; Z51=$((PZ - 12))
X52=$((PX + 4)); Z52=$((PZ - 12))
# X53..X56 are the nether fungus pots (the crimson crop, the warped crop, the
# stone control and the netherrack pot), two rows behind the sculk-family pots
# on z=PZ-13: their x columns (PX-6, PX+2, PX-2, PX+6) carry no pot in the
# placement ray (z=PZ-10..PZ-13) and no later phase stands in front of them.
X53=$((PX - 6)); Z53=$((PZ - 13))
X54=$((PX + 2)); Z54=$((PZ - 13))
X55=$((PX - 2)); Z55=$((PZ - 13))
X56=$((PX + 6)); Z56=$((PZ - 13))
# X57/X58 are the melon pots (the crop, the stone control), one row behind the
# nether fungus pots on z=PZ-14: their x columns (PX-5, PX+5) carry no pot in the
# placement ray (z=PZ-11..PZ-14) and no later phase stands in front of them.
X57=$((PX - 5)); Z57=$((PZ - 14))
X58=$((PX + 5)); Z58=$((PZ - 14))
# X59..X62 are the flower pots (the poppy, its stone control, the wither rose on
# soul sand and on dirt), one row behind the melon pots on z=PZ-15: their x
# columns (PX-3, PX-1, PX+1, PX+3) carry no pot in the placement ray
# (z=PZ-12..PZ-15) and no later phase stands in front of them.
X59=$((PX - 3)); Z59=$((PZ - 15))
X60=$((PX - 1)); Z60=$((PZ - 15))
X61=$((PX + 1)); Z61=$((PZ - 15))
X62=$((PX + 3)); Z62=$((PZ - 15))
# X63..X67 are the vine and lichen pots (the cave vines crop, its stone control,
# the twisting vine on nylium, the weeping vine on netherrack and the glow
# lichen on dirt), one row behind the flower pots on z=PZ-16: their x columns
# (PX-7, PX-4, PX, PX+4, PX+7) carry no pot in the placement ray
# (z=PZ-13..PZ-16) and no later phase stands in front of them.
X63=$((PX - 7)); Z63=$((PZ - 16))
X64=$((PX - 4)); Z64=$((PZ - 16))
X65=$PX; Z65=$((PZ - 16))
X66=$((PX + 4)); Z66=$((PZ - 16))
X67=$((PX + 7)); Z67=$((PZ - 16))
# X68..X71 are the grass, fern and seagrass pots (short grass on dirt, its stone
# control, fern on dirt and seagrass on a water bucket), one row behind the vine
# pots on z=PZ-17: their x columns (PX-8, PX-2, PX+2, PX+8) carry no pot in the
# placement ray (z=PZ-14..PZ-17: the melon row is at PZ-14, the flowers at
# PZ-15 and the vines at PZ-16) and no later phase stands in front of them.
X68=$((PX - 8)); Z68=$((PZ - 17))
X69=$((PX - 2)); Z69=$((PZ - 17))
X70=$((PX + 2)); Z70=$((PZ - 17))
X71=$((PX + 8)); Z71=$((PZ - 17))
# X72..X75 are the tall-flower and azalea pots (lilac, its stone control, azalea
# and flowering azalea), one row behind the grass pots on z=PZ-18: their x
# columns (PX-6, PX-5, PX+5, PX+6) carry no pot in the placement ray
# (z=PZ-15..PZ-18: the flowers sit at PZ-15, the vines at PZ-16, the grass at
# PZ-17) and no later phase stands in front of them.
X72=$((PX - 6)); Z72=$((PZ - 18))
X73=$((PX - 5)); Z73=$((PZ - 18))
X74=$((PX + 5)); Z74=$((PZ - 18))
X75=$((PX + 6)); Z75=$((PZ - 18))
# X76..X79 are the nether roots pots (crimson roots on netherrack, its stone
# control, warped roots on warped nylium and nether sprouts on netherrack), one
# row behind the tall flowers on z=PZ-19: their x columns (PX-4, PX-3, PX+1,
# PX+4) carry no pot on the placement ray's two rows (z=PZ-17 grass pots at
# PX-8/PX-2/PX+2/PX+8, z=PZ-18 tall flowers at PX-6/PX-5/PX+5/PX+6) and no
# later phase exists after them.
X76=$((PX - 4)); Z76=$((PZ - 19))
X77=$((PX - 3)); Z77=$((PZ - 19))
X78=$((PX + 1)); Z78=$((PZ - 19))
X79=$((PX + 4)); Z79=$((PZ - 19))
# X80..X86 are the moss-and-dripleaf pots (moss_block on dirt, its sand control,
# spore_blossom, pink_petals, small_dripleaf, big_dripleaf and spore_blossom's
# stone control), one row behind the nether roots on z=PZ-20: their x columns
# (PX-7, PX-1, PX, PX+3, PX+7, PX+9, PX+10) carry no pot on the placement ray's
# three rows (z=PZ-17 grass pots, z=PZ-18 tall flowers, z=PZ-19 nether roots),
# and no later Overworld phase stands in front of them (the break phase runs in
# The End).
X80=$((PX - 7)); Z80=$((PZ - 20))
X81=$((PX - 1)); Z81=$((PZ - 20))
X82=$PX; Z82=$((PZ - 20))
X83=$((PX + 3)); Z83=$((PZ - 20))
X84=$((PX + 7)); Z84=$((PZ - 20))
X85=$((PX + 9)); Z85=$((PZ - 20))
X86=$((PX + 10)); Z86=$((PZ - 20))
# X87..X91 are the last four crop pots (bamboo, chorus flower on end stone, its
# stone control, the pitcher plant from its pod and the sea pickle on a water
# bucket), one row behind the moss family on z=PZ-21: their x columns (PX-9,
# PX-8, PX+2, PX+11, PX+12) carry no pot on the placement ray's rows (z=PZ-18
# tall flowers, z=PZ-19 nether roots, z=PZ-20 moss family) and no later
# Overworld phase stands in front of them (the break phase runs in The End).
X87=$((PX - 9)); Z87=$((PZ - 21))
X88=$((PX - 8)); Z88=$((PZ - 21))
X89=$((PX + 2)); Z89=$((PZ - 21))
X90=$((PX + 11)); Z90=$((PZ - 21))
X91=$((PX + 12)); Z91=$((PZ - 21))
# X24/X25 are the sugar cane pots. They sit in x columns no later phase stands in
# front of: every stand_near(x, z) puts the player at (x, 101, z+3) looking down
# -z, so a pot sharing that x within z..z+3 blocks the later phase's placement
# ray (measured: a pot at x=PX-8, z=PZ-6 broke the interaction phase's place at
# 12 102 -9 in run 50551209759).
ctl look 180 0
ctl wait 4

# The comparator gate: a VANILLA positive control first, so a failure names the
# engine's comparator path and not the port. The pin's rules (read at
# crates/horizon-world/src/level/redstone.rs): a comparator reads the block at
# `pos + facing` (`diode_input_signal`) and drives the side opposite it
# (`diode_update_neighbors_in_front`), and a `composter` answers `level` as its
# analogue signal (`vanilla_analog_output`, `Class::Composter`). `ctl setblock`
# writes WITHOUT neighbour updates (`render_control.rs` module doc), so every
# block of this rig goes through the `/setblock` command, whose Level.setBlock
# notifies the neighbours and runs onPlace.
say "comparator positive control: a vanilla composter at level 7 drives a comparator"
CX=$((PX - 6)); CZ=$((PZ - 6)); CY=102
ctl fill $((CX - 1)) $((CY - 1)) "$CZ" $((CX + 1)) $((CY - 1)) "$CZ" minecraft:stone >/dev/null
ctl command "setblock $((CX - 1)) $CY $CZ minecraft:redstone_wire" >/dev/null
# Readback sanity first, with no comparator involved: a redstone block over the
# wire must read 15 through the same parser.
ctl command "setblock $((CX - 1)) $((CY + 1)) $CZ minecraft:redstone_block" >/dev/null
ctl wait 5 >/dev/null
source_power=$(wire_power $((CX - 1)) $CY "$CZ")
echo "  the wire under a redstone block: power $source_power"
[ "$source_power" = 15 ] || fail "the wire readback is broken: a redstone block above it reads power $source_power, expected 15"
ctl command "setblock $((CX - 1)) $((CY + 1)) $CZ minecraft:air" >/dev/null
ctl command "setblock $CX $CY $CZ minecraft:comparator[facing=east]" >/dev/null
# level 7 is a scheduled-tick state: a composter at 7 turns to 8 after 20 ticks
# (its `on_place` schedules it), so a stable level below 7 is the control.
ctl command "setblock $((CX + 1)) $CY $CZ minecraft:composter[level=5]" >/dev/null
# The comparator has no tick of its own after a setblock (Level.setBlock runs no
# onPlace for it); a neighbour change is what schedules it
# (`diode_check_tick_on_neighbor`). Toggle a block above it for one.
positive=0
for attempt in 1 2 3; do
    ctl command "setblock $CX $((CY + 1)) $CZ minecraft:redstone_block" >/dev/null
    ctl command "setblock $CX $((CY + 1)) $CZ minecraft:air" >/dev/null
    ctl wait 20 >/dev/null
    positive=$(wire_power $((CX - 1)) $CY "$CZ")
    echo "  attempt $attempt: comparator $(ctl block $CX $CY $CZ | jq -r '.state // ""') -> wire power $positive"
    [ "$positive" = 5 ] && break
done
echo "  composter at $((CX + 1)),$CY,$CZ: $(ctl block $((CX + 1)) $CY $CZ | jq -r '.state // ""')"
[ "$positive" = 5 ] \
    || fail "the vanilla composter positive control reads power $positive, expected 5: the engine's comparator path did not fire, so a pot reading proves nothing"
# It tracks a level change too (a setblock notifies the comparator as the
# composter's analogue output changes).
ctl command "setblock $((CX + 1)) $CY $CZ minecraft:composter[level=3]" >/dev/null
ctl wait 10 >/dev/null
tracked=$(wire_power $((CX - 1)) $CY "$CZ")
echo "  after the composter goes 5 -> 3: wire power $tracked"
[ "$tracked" = 3 ] \
    || fail "the comparator wire reads $tracked after the composter went to level 3, expected 3: the readback does not track"
ctl command "setblock $((CX + 1)) $CY $CZ minecraft:air" >/dev/null
ctl wait 10 >/dev/null
after=$(wire_power $((CX - 1)) $CY "$CZ")
echo "  the same wire after the composter is removed: power $after"
[ "$after" = 0 ] \
    || fail "the comparator wire did not drop to 0 after the composter was removed (power $after): the readback does not track"
echo "  positive control PASS: the comparator read the composter (5, then 3) and dropped to 0 without it"

say "the pot places and starts empty"
place_pot "$X1" "$Y" "$Z1"
line=$(info "$X1" "$Y" "$Z1")
echo "readout: $line"
echo "$line" | grep -q "soil=none seed=none" || fail "the empty pot reads '$line'"
[ "$(growth_of "$X1" "$Y" "$Z1")" = 0 ] || fail "an empty pot has growth"

say "soil and seed go into the menu's two slots"
insert_slots "$X1" "$Y" "$Z1" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X1" "$Y" "$Z1")
echo "readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" || fail "the slots did not take: $line"
[ "$(required_of "$X1" "$Y" "$Z1")" = 1200 ] || fail "wheat in dirt needs 1200 ticks, read $(required_of "$X1" "$Y" "$Z1")"
# Every `/botanypots info` read costs two ticks, so "just planted" and "just
# harvested" are read a few ticks late: assert the counter restarted, not 0.
[ "$(growth_of "$X1" "$Y" "$Z1")" -lt 100 ] || fail "a freshly planted pot already grew"

say "the growth tick advances in dirt"
# Measure the window itself: every `/botanypots info` read waits two ticks, so an
# absolute "growth after 40 ticks" bound counted the reads too (a 66-in-40 read
# on 2026-11-20, the same boundary flake the 0.1.0 notes recorded at 61).
before=$(growth_of "$X1" "$Y" "$Z1")
ctl wait 40
after=$(growth_of "$X1" "$Y" "$Z1")
delta=$((after - before))
echo "growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the pot grew $delta ticks in 40, expected at least 30"
[ "$delta" -le 50 ] || fail "the pot grew $delta ticks in 40, expected at most 50"

say "random_tick_speed 0 does not stop a block-entity tick"
ctl command "gamerule random_tick_speed 0" >/dev/null
before=$after
ctl wait 40
after=$(growth_of "$X1" "$Y" "$Z1")
echo "growth with random_tick_speed 0: $before -> $after"
[ "$after" -gt "$before" ] || fail "random_tick_speed 0 stopped the growth: $before -> $after"

say "comparator: the pot's signal tracks its growth and reads 15 when ready"
# The comparator at (X1, Z1-1) faces south, so it reads the pot at X1 and drives
# the wire at (X1, Z1-2) (`diode_input_signal` reads `pos + facing`; the same rig
# bibliocraft and actuallyadditions prove their comparator legs with).
ctl setblock "$X1" $((Y - 1)) "$((Z1 - 1))" minecraft:stone >/dev/null
ctl setblock "$X1" $((Y - 1)) "$((Z1 - 2))" minecraft:stone >/dev/null
ctl command "setblock $X1 $Y $((Z1 - 1)) minecraft:comparator[facing=south]" >/dev/null
ctl command "setblock $X1 $Y $((Z1 - 2)) minecraft:redstone_wire" >/dev/null
ctl wait 10 >/dev/null
g=$(growth_of "$X1" "$Y" "$Z1"); r=$(required_of "$X1" "$Y" "$Z1")
expected=$(expected_signal "$g" "$r" false)
power=$(wire_power "$X1" "$Y" "$((Z1 - 2))")
echo "  pot growth $g/$r -> comparator wire power $power (expected $expected +/- 1)"
# The readout and the wire read are a few ticks apart while the pot grows, so
# one of the fourteen steps of drift is allowed.
delta=$(( power > expected ? power - expected : expected - power ))
[ "$delta" -le 1 ] \
    || fail "the pot's comparator reads $power at growth $g/$r, expected $expected (+/-1)"
bone_meal_to_ready "$X1" "$Y" "$Z1"
[ "$(ready_of "$X1" "$Y" "$Z1")" = true ] || fail "the pot is not ready after bone meal"
ctl wait 10 >/dev/null
power=$(wire_power "$X1" "$Y" "$((Z1 - 2))")
echo "  ready pot comparator wire power: $power"
if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the ready pot's comparator to read 0 (must fail)"
    [ "$power" -eq 0 ] \
        || fail "SELFTEST: the ready pot's comparator read $power, not the inverted 0 (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a comparator reading 0 at ready"
    exit 1
fi
[ "$power" = 15 ] || fail "a ready pot's comparator reads $power, expected 15"

say "control: a pot with no soil does not grow"
place_pot "$X2" "$Y" "$Z2"
# A crop seed in the seed slot, and the soil slot left empty.
ctl command "clear @s" >/dev/null
ctl give minecraft:wheat_seeds 1 >/dev/null || fail "cannot give wheat seeds to the no-soil pot"
ctl wait 2 >/dev/null
open_menu "$X2" "$Y" "$Z2"
put_in_slot 301 minecraft:wheat_seeds
ctl close >/dev/null 2>&1 || true
ctl wait 30
line=$(info "$X2" "$Y" "$Z2")
echo "no-soil readout: $line"
[ "$(soil_of "$X2" "$Y" "$Z2")" = "none" ] || fail "the no-soil pot has soil"
[ "$(growth_of "$X2" "$Y" "$Z2")" = 0 ] || fail "a pot with no soil grew"

say "control: sand is not in the wheat crop's soil tag"
place_pot "$X3" "$Y" "$Z3"
insert_slots "$X3" "$Y" "$Z3" minecraft:sand minecraft:wheat_seeds
before=$(growth_of "$X3" "$Y" "$Z3")
ctl wait 30
after=$(growth_of "$X3" "$Y" "$Z3")
echo "sand soil growth: $before -> $after"
[ "$after" = 0 ] || fail "wheat grew on sand ($before -> $after); the soil tag gate is broken"

say "control: a stick is not a crop seed"
place_pot "$X4" "$Y" "$Z4"
insert_slots "$X4" "$Y" "$Z4" minecraft:dirt minecraft:stick
before=$(growth_of "$X4" "$Y" "$Z4")
ctl wait 30
after=$(growth_of "$X4" "$Y" "$Z4")
echo "stick seed growth: $before -> $after"
[ "$after" = 0 ] || fail "a stick grew ($before -> $after); the crop gate is broken"

say "config: the registered config file is written with the jar's defaults"
# The mod registers upstream's Gameplay config as a Common config
# (`register_configs`); the game writes `config/botanypots-common.toml` when it
# is missing and reads it back through `config_loading`.
for _ in $(seq 20); do [ -f "$CONFIG_FILE_PATH" ] && break; sleep 1; done
[ -f "$CONFIG_FILE_PATH" ] || fail "the game wrote no config at $CONFIG_FILE_PATH"
echo "config file: $CONFIG_FILE_PATH"
grep -E 'global_growth_modifier|efficiency_growth_modifier|damage_harvest_tool|default_harvest_stack' "$CONFIG_FILE_PATH" \
    | sed 's/^/  /'
grep -q 'global_growth_modifier = 1.0' "$CONFIG_FILE_PATH" || fail "the default global modifier is not 1.0"
grep -q 'efficiency_growth_modifier = 0.05' "$CONFIG_FILE_PATH" || fail "the default efficiency modifier is not 0.05"
grep -q 'damage_harvest_tool = true' "$CONFIG_FILE_PATH" || fail "the default damage flag is not true"

say "config: a raised global modifier lowers the required ticks and ripens the pot sooner"
# X2 held a seed with no soil; give it dirt so it is an ordinary growing wheat pot.
ctl command "clear @s" >/dev/null
ctl give minecraft:dirt 1 >/dev/null || fail "cannot give dirt to the config pot"
ctl wait 2 >/dev/null
open_menu "$X2" "$Y" "$Z2"
put_in_slot 300 minecraft:dirt
ctl close >/dev/null 2>&1 || true
ctl wait 4 >/dev/null
default_required=$(required_of "$X2" "$Y" "$Z2")
echo "default config required growth: $default_required"
[ "$default_required" = 1200 ] || fail "the default config reads required $default_required, expected 1200"
# global_growth_modifier 2.0 is the base of Helpers.getRequiredGrowthTicks'
# division: floor(1200 / (2.0 + 0 soil + 0 tool)) = 600.
set_config 2.0 0.05 true "'{}'"
raised_required=$(required_of "$X2" "$Y" "$Z2")
echo "raised config (global_growth_modifier = 2.0) required growth: $raised_required (floor(1200 / 2.0))"
if [ "$SELFTEST" = crops ]; then
    [ "$raised_required" = 1200 ] \
        || fail "SELFTEST: the raised global modifier reads required $raised_required, not the inverted 1200 (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw required 1200 under the raised modifier"
    exit 1
fi
[ "$raised_required" = 600 ] || fail "the raised config reads required $raised_required, expected 600"
[ "$raised_required" -lt "$default_required" ] \
    || fail "the raised config did not lower the required growth ($default_required -> $raised_required)"
# Reaches ready sooner: bone meal caps at required - 20 (580), then twenty-five
# ticks ripen it at 600, where the default 1200 would still be growing.
bone_meal_to_cap "$X2" "$Y" "$Z2"
ctl wait 25 >/dev/null
raised_growth=$(growth_of "$X2" "$Y" "$Z2")
raised_ready=$(ready_of "$X2" "$Y" "$Z2")
echo "raised config after bone meal + 25 ticks: growth=$raised_growth ready=$raised_ready"
[ "$raised_ready" = true ] || fail "the pot is not ready at $raised_growth under the raised config"
[ "$raised_growth" = 600 ] || fail "the pot ripened at $raised_growth, expected 600"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/config-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/config-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/config-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/config-pot.png ($(stat -c %s "$SHOT_DIR/config-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
# Back to the defaults: the same 600 growth is no longer ready.
set_config 1.0 0.05 true "'{}'"
reset_required=$(required_of "$X2" "$Y" "$Z2")
reset_ready=$(ready_of "$X2" "$Y" "$Z2")
echo "after the reset: required=$reset_required ready=$reset_ready at growth $(growth_of "$X2" "$Y" "$Z2")"
[ "$reset_required" = 1200 ] || fail "the reset config reads required $reset_required, expected 1200"
[ "$reset_ready" = false ] || fail "growth 600 still reads ready at the default 1200, so the raised read proves nothing"


# The nether crop: nether wart's own data file names #botanypots:soil/soul_sand
# (carried) and no grow_time, so the default 1200 stands. `SELFTEST=crops`
# inverts the required read (must fail).
say "nether crop: nether wart on soul sand"
ctl setblock "$X22" $((Y - 1)) "$Z22" minecraft:stone >/dev/null
place_pot "$X22" "$Y" "$Z22"
insert_slots "$X22" "$Y" "$Z22" minecraft:soul_sand minecraft:nether_wart
line=$(info "$X22" "$Y" "$Z22")
echo "nether wart readout: $line"
echo "$line" | grep -q "soil=minecraft:soul_sand seed=minecraft:nether_wart" \
    || fail "the nether wart pot's slots did not take: $line"
required=$(required_of "$X22" "$Y" "$Z22")
echo "nether wart required growth: $required (nether_wart.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect nether wart to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: nether wart on soul sand reads required $required, the value the inversion expected to differ from (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "nether wart on soul sand needs $required ticks, expected 1200 (its file sets no grow_time)"
# The soil tag gate, positively: soul sand is in the carried soul-sand tag, so
# the crop grows; a pot whose soil tag did not accept it would stay at 0.
before=$(growth_of "$X22" "$Y" "$Z22")
ctl wait 40
after=$(growth_of "$X22" "$Y" "$Z22")
delta=$((after - before))
echo "nether wart growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the nether wart grew $delta ticks in 40, expected at least 30: is soul sand in its soil tag?"
[ "$delta" -le 50 ] || fail "the nether wart grew $delta ticks in 40, expected at most 50"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/nether-wart-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/nether-wart-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/nether-wart-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/nether-wart-pot.png ($(stat -c %s "$SHOT_DIR/nether-wart-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
wart=0; wart_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X22" "$Y" "$Z22"
    # A bone-meal click at the cap falls through to the menu; close it and
    # verify the screen is gone before the harvest click.
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X22" "$Y" "$Z22")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    # Click with a stick in hand: use_item_on always runs for a held item, and
    # a ready basic pot harvests before the held item is looked at.
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    # A server tp: the client-side one can be swallowed after a menu was open.
    ctl command "tp @s $X22.5 101 $(($Z22 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X22" "$Y" "$Z22" >/dev/null || fail "the nether wart harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X22" "$Y" "$Z22")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    echo "  attempt $attempt: inventory: $(ctl inventory | jq -c '{counts, held, offhand}' 2>/dev/null | head -c 500)"
    wart=$(count_item minecraft:nether_wart)
    wart_dropped=$(dropped_item minecraft:nether_wart)
    echo "  attempt $attempt harvest: inventory $wart, ground $wart_dropped"
    if [ $((wart + wart_dropped)) -ge 1 ]; then break; fi
done
echo "nether wart harvest: in inventory $wart, on the ground $wart_dropped"
line=$(info "$X22" "$Y" "$Z22")
echo "after the nether wart harvest: $line"
[ $((wart + wart_dropped)) -ge 1 ] || fail "the nether wart harvest gave 0 nether wart, expected at least 1"
[ "$(seed_of "$X22" "$Y" "$Z22")" = "minecraft:nether_wart" ] || fail "the harvest lost the nether wart seed: $line"

# The sand crop: cactus.json names #botanypots:soil/sand (carried) and sets no
# grow_time, so the default 1200 stands. `SELFTEST=crops` inverts the required
# read here too; a `SELFTEST=crops` run stops at the nether wart inversion above
# first (the recorded pre-emption), so both inversions live in the harness.
say "sand crop: cactus on sand"
ctl setblock "$X23" $((Y - 1)) "$Z23" minecraft:stone >/dev/null
place_pot "$X23" "$Y" "$Z23"
insert_slots "$X23" "$Y" "$Z23" minecraft:sand minecraft:cactus
line=$(info "$X23" "$Y" "$Z23")
echo "cactus readout: $line"
echo "$line" | grep -q "soil=minecraft:sand seed=minecraft:cactus" \
    || fail "the cactus pot's slots did not take: $line"
required=$(required_of "$X23" "$Y" "$Z23")
echo "cactus required growth: $required (cactus.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect cactus to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: cactus on sand reads required $required, the value the inversion expected to differ from (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "cactus on sand needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X23" "$Y" "$Z23")
ctl wait 40
after=$(growth_of "$X23" "$Y" "$Z23")
delta=$((after - before))
echo "cactus growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the cactus grew $delta ticks in 40, expected at least 30: is sand in its soil tag?"
[ "$delta" -le 50 ] || fail "the cactus grew $delta ticks in 40, expected at most 50"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/cactus-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/cactus-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/cactus-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/cactus-pot.png ($(stat -c %s "$SHOT_DIR/cactus-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
cactus=0; cactus_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X23" "$Y" "$Z23"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X23" "$Y" "$Z23")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X23.5 101 $(($Z23 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X23" "$Y" "$Z23" >/dev/null || fail "the cactus harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X23" "$Y" "$Z23")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    cactus=$(count_item minecraft:cactus)
    cactus_dropped=$(dropped_item minecraft:cactus)
    echo "  attempt $attempt harvest: inventory $cactus, ground $cactus_dropped"
    if [ $((cactus + cactus_dropped)) -ge 1 ]; then break; fi
done
echo "cactus harvest: in inventory $cactus, on the ground $cactus_dropped"
line=$(info "$X23" "$Y" "$Z23")
echo "after the cactus harvest: $line"
[ $((cactus + cactus_dropped)) -ge 1 ] || fail "the cactus harvest gave 0 cactus, expected at least 1"
[ "$(seed_of "$X23" "$Y" "$Z23")" = "minecraft:cactus" ] || fail "the harvest lost the cactus seed: $line"
# The reads above cost ticks and the pot grows again immediately, so a reset is
# "far below required and not ready", not an exact 0 (the same rule the wheat
# phase records: assert < 40 there, here a wider bound after a retry loop).
cactus_growth=$(growth_of "$X23" "$Y" "$Z23")
[ -n "$cactus_growth" ] && [ "$cactus_growth" -lt 200 ] \
    || fail "the cactus pot did not reset after the harvest: $line"
[ "$(ready_of "$X23" "$Y" "$Z23")" = false ] || fail "the cactus pot is still ready after the harvest: $line"

# The either-soil crop: sugar_cane.json names a bookshelf:either of
# #minecraft:sand and #minecraft:dirt (the port's two-tag soil ingredient), sets
# no grow_time (1200 default) and 26.3's sugar cane has a single state (no age).
# The same phase runs on each soil, so both halves of the either ingredient are
# proved; a single-tag soil would fail one of them.
sugar_cane_soil_phase() { # x z soil
    local x=$1 z=$2 soil=$3 line required before after delta
    ctl setblock "$x" $((Y - 1)) "$z" minecraft:stone >/dev/null
    place_pot "$x" "$Y" "$z"
    insert_slots "$x" "$Y" "$z" "$soil" minecraft:sugar_cane
    line=$(info "$x" "$Y" "$z")
    echo "sugar cane readout on $soil: $line"
    echo "$line" | grep -q "soil=$soil seed=minecraft:sugar_cane" \
        || fail "the sugar cane pot's slots did not take ($soil): $line"
    required=$(required_of "$x" "$Y" "$z")
    echo "sugar cane required growth on $soil: $required (sugar_cane.json sets no grow_time, so 1200)"
    if [ "$SELFTEST" = crops ]; then
        say "selftest: expect sugar cane to need something other than 1200 (must fail)"
        [ "$required" != 1200 ] \
            || fail "SELFTEST: sugar cane on $soil reads required $required, the value the inversion expected to differ from (the check is alive) (selftest: must fail)"
        echo "SELFTEST unexpectedly saw a required other than 1200"
        exit 1
    fi
    [ "$required" = 1200 ] || fail "sugar cane on $soil needs $required ticks, expected 1200 (its file sets no grow_time)"
    before=$(growth_of "$x" "$Y" "$z")
    ctl wait 40
    after=$(growth_of "$x" "$Y" "$z")
    delta=$((after - before))
    echo "sugar cane growth on $soil over 40 ticks: $before -> $after (+$delta)"
    [ "$delta" -ge 30 ] || fail "the sugar cane grew $delta ticks in 40 on $soil, expected at least 30: is $soil in its soil ingredient?"
    [ "$delta" -le 50 ] || fail "the sugar cane grew $delta ticks in 40 on $soil, expected at most 50"
}
say "either-soil crop: sugar cane on sand, then on dirt"
sugar_cane_soil_phase "$X24" "$Z24" minecraft:sand
sugar_cane_soil_phase "$X25" "$Z25" minecraft:dirt
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/sugar-cane-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/sugar-cane-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/sugar-cane-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/sugar-cane-pot.png ($(stat -c %s "$SHOT_DIR/sugar-cane-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
sugar=0; sugar_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X24" "$Y" "$Z24"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X24" "$Y" "$Z24")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X24.5 101 $(($Z24 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X24" "$Y" "$Z24" >/dev/null || fail "the sugar cane harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X24" "$Y" "$Z24")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    sugar=$(count_item minecraft:sugar_cane)
    sugar_dropped=$(dropped_item minecraft:sugar_cane)
    echo "  attempt $attempt harvest: inventory $sugar, ground $sugar_dropped"
    if [ $((sugar + sugar_dropped)) -ge 1 ]; then break; fi
done
echo "sugar cane harvest: in inventory $sugar, on the ground $sugar_dropped"
line=$(info "$X24" "$Y" "$Z24")
echo "after the sugar cane harvest: $line"
[ $((sugar + sugar_dropped)) -ge 1 ] || fail "the sugar cane harvest gave 0 sugar cane, expected at least 1"
[ "$(seed_of "$X24" "$Y" "$Z24")" = "minecraft:sugar_cane" ] || fail "the harvest lost the sugar cane seed: $line"
sugar_growth=$(growth_of "$X24" "$Y" "$Z24")
[ -n "$sugar_growth" ] && [ "$sugar_growth" -lt 200 ] \
    || fail "the sugar cane pot did not reset after the harvest: $line"
[ "$(ready_of "$X24" "$Y" "$Z24")" = false ] || fail "the sugar cane pot is still ready after the harvest: $line"

# The mushroom crops: brown_mushroom.json and red_mushroom.json name a
# bookshelf:either of #minecraft:mushroom_grow_block and
# #botanypots:soil/mushroom (netherrack), no input (the seed derives from the
# block) and no grow_time (1200 default). 26.3 renamed the vanilla block tag to
# #minecraft:overrides_mushroom_light_requirement (the same four members), so
# the port declares the jar's item tag name with them: mycelium proves that
# half, netherrack the botanypots half. The jar's drops override (a
# botanypots:loot_table) is not carried: the block's own loot table is the
# fallback (recorded gap).
mushroom_soil_phase() { # x z soil seed
    local x=$1 z=$2 soil=$3 seed=$4 line required before after delta
    ctl setblock "$x" $((Y - 1)) "$z" minecraft:stone >/dev/null
    place_pot "$x" "$Y" "$z"
    insert_slots "$x" "$Y" "$z" "$soil" "$seed"
    line=$(info "$x" "$Y" "$z")
    echo "mushroom readout on $soil with $seed: $line"
    echo "$line" | grep -q "soil=$soil seed=$seed" \
        || fail "the mushroom pot's slots did not take ($soil, $seed): $line"
    required=$(required_of "$x" "$Y" "$z")
    echo "mushroom required growth on $soil: $required (the mushroom crops set no grow_time, so 1200)"
    if [ "$SELFTEST" = crops ]; then
        say "selftest: expect a mushroom to need something other than 1200 (must fail)"
        [ "$required" != 1200 ] \
            || fail "SELFTEST: a mushroom on $soil reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
        echo "SELFTEST unexpectedly saw a required other than 1200"
        exit 1
    fi
    [ "$required" = 1200 ] || fail "a mushroom on $soil needs $required ticks, expected 1200 (its file sets no grow_time)"
    before=$(growth_of "$x" "$Y" "$z")
    ctl wait 40
    after=$(growth_of "$x" "$Y" "$z")
    delta=$((after - before))
    echo "mushroom growth on $soil over 40 ticks: $before -> $after (+$delta)"
    [ "$delta" -ge 30 ] || fail "the mushroom grew $delta ticks in 40 on $soil, expected at least 30: is $soil in its soil ingredient?"
    [ "$delta" -le 50 ] || fail "the mushroom grew $delta ticks in 40 on $soil, expected at most 50"
}
say "mushroom crops: brown mushroom on netherrack, then on mycelium; red mushroom on netherrack"
mushroom_soil_phase "$X26" "$Z26" minecraft:netherrack minecraft:brown_mushroom
mushroom_soil_phase "$X27" "$Z27" minecraft:mycelium minecraft:brown_mushroom
mushroom_soil_phase "$X29" "$Z29" minecraft:netherrack minecraft:red_mushroom
# The control: the same crop on a soil no ingredient names stays at zero.
say "control: brown mushroom on stone does not grow"
ctl setblock "$X28" $((Y - 1)) "$Z28" minecraft:stone >/dev/null
place_pot "$X28" "$Y" "$Z28"
insert_slots "$X28" "$Y" "$Z28" minecraft:stone minecraft:brown_mushroom
line=$(info "$X28" "$Y" "$Z28")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:brown_mushroom" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X28" "$Y" "$Z28")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the brown mushroom grew on stone ($stone_growth), but stone is in neither soil tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/mushroom-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/mushroom-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/mushroom-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/mushroom-pot.png ($(stat -c %s "$SHOT_DIR/mushroom-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
brown=0; brown_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X26" "$Y" "$Z26"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X26" "$Y" "$Z26")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X26.5 101 $(($Z26 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X26" "$Y" "$Z26" >/dev/null || fail "the brown mushroom harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X26" "$Y" "$Z26")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    brown=$(count_item minecraft:brown_mushroom)
    brown_dropped=$(dropped_item minecraft:brown_mushroom)
    echo "  attempt $attempt harvest: inventory $brown, ground $brown_dropped"
    if [ $((brown + brown_dropped)) -ge 1 ]; then break; fi
done
echo "brown mushroom harvest: in inventory $brown, on the ground $brown_dropped"
line=$(info "$X26" "$Y" "$Z26")
echo "after the brown mushroom harvest: $line"
[ $((brown + brown_dropped)) -ge 1 ] || fail "the brown mushroom harvest gave 0 brown mushrooms, expected at least 1"
[ "$(seed_of "$X26" "$Y" "$Z26")" = "minecraft:brown_mushroom" ] || fail "the harvest lost the brown mushroom seed: $line"
mushroom_growth=$(growth_of "$X26" "$Y" "$Z26")
[ -n "$mushroom_growth" ] && [ "$mushroom_growth" -lt 200 ] \
    || fail "the mushroom pot did not reset after the harvest: $line"
[ "$(ready_of "$X26" "$Y" "$Z26")" = false ] || fail "the mushroom pot is still ready after the harvest: $line"

# The sweet berry bush: sweet_berry_bush.json names only the block, so the soil
# is the default dirt tag, the seed derives from the block item
# (minecraft:sweet_berries) and the grow_time is the 1200 default.
say "sweet berry bush: grows on dirt at its default grow time"
ctl setblock "$X30" $((Y - 1)) "$Z30" minecraft:stone >/dev/null
place_pot "$X30" "$Y" "$Z30"
insert_slots "$X30" "$Y" "$Z30" minecraft:dirt minecraft:sweet_berries
line=$(info "$X30" "$Y" "$Z30")
echo "sweet berry readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:sweet_berries" \
    || fail "the sweet berry pot's slots did not take: $line"
required=$(required_of "$X30" "$Y" "$Z30")
echo "sweet berry required growth: $required (its file sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect the sweet berry bush to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: the sweet berry bush reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the sweet berry bush needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X30" "$Y" "$Z30")
ctl wait 40
after=$(growth_of "$X30" "$Y" "$Z30")
delta=$((after - before))
echo "sweet berry growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the sweet berry bush grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the sweet berry bush grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil the default dirt tag does not hold.
say "control: sweet berry bush on stone does not grow"
ctl setblock "$X31" $((Y - 1)) "$Z31" minecraft:stone >/dev/null
place_pot "$X31" "$Y" "$Z31"
insert_slots "$X31" "$Y" "$Z31" minecraft:stone minecraft:sweet_berries
line=$(info "$X31" "$Y" "$Z31")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:sweet_berries" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X31" "$Y" "$Z31")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the sweet berry bush grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/sweet-berry-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/sweet-berry-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/sweet-berry-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/sweet-berry-pot.png ($(stat -c %s "$SHOT_DIR/sweet-berry-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
berry=0; berry_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X30" "$Y" "$Z30"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X30" "$Y" "$Z30")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X30.5 101 $(($Z30 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X30" "$Y" "$Z30" >/dev/null || fail "the sweet berry harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X30" "$Y" "$Z30")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    berry=$(count_item minecraft:sweet_berries)
    berry_dropped=$(dropped_item minecraft:sweet_berries)
    echo "  attempt $attempt harvest: inventory $berry, ground $berry_dropped"
    if [ $((berry + berry_dropped)) -ge 1 ]; then break; fi
done
echo "sweet berry harvest: in inventory $berry, on the ground $berry_dropped"
line=$(info "$X30" "$Y" "$Z30")
echo "after the sweet berry harvest: $line"
[ $((berry + berry_dropped)) -ge 1 ] || fail "the sweet berry harvest gave 0 sweet berries, expected at least 1"
[ "$(seed_of "$X30" "$Y" "$Z30")" = "minecraft:sweet_berries" ] || fail "the harvest lost the sweet berry seed: $line"
berry_growth=$(growth_of "$X30" "$Y" "$Z30")
[ -n "$berry_growth" ] && [ "$berry_growth" -lt 200 ] \
    || fail "the sweet berry pot did not reset after the harvest: $line"
[ "$(ready_of "$X30" "$Y" "$Z30")" = false ] || fail "the sweet berry pot is still ready after the harvest: $line"

# The cocoa crop: cocoa.json names the cocoa block and an either soil of
# #minecraft:jungle_logs and #botanypots:soil/jungle_log (itself
# #minecraft:jungle_logs in the carried data), so the seed derives from the
# block item minecraft:cocoa_beans and the grow_time is the 1200 default;
# 26.3's cocoa ages 0..2, so the harvest state is age 2.
say "cocoa: grows on jungle logs at its default grow time"
ctl setblock "$X32" $((Y - 1)) "$Z32" minecraft:stone >/dev/null
place_pot "$X32" "$Y" "$Z32"
insert_slots "$X32" "$Y" "$Z32" minecraft:jungle_log minecraft:cocoa_beans
line=$(info "$X32" "$Y" "$Z32")
echo "cocoa readout: $line"
echo "$line" | grep -q "soil=minecraft:jungle_log seed=minecraft:cocoa_beans" \
    || fail "the cocoa pot's slots did not take: $line"
required=$(required_of "$X32" "$Y" "$Z32")
echo "cocoa required growth: $required (its file sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect the cocoa crop to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: cocoa on jungle logs reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the cocoa crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X32" "$Y" "$Z32")
ctl wait 40
after=$(growth_of "$X32" "$Y" "$Z32")
delta=$((after - before))
echo "cocoa growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the cocoa crop grew $delta ticks in 40, expected at least 30: is jungle_log in its soil tag?"
[ "$delta" -le 50 ] || fail "the cocoa crop grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil no ingredient names.
say "control: cocoa on stone does not grow"
ctl setblock "$X33" $((Y - 1)) "$Z33" minecraft:stone >/dev/null
place_pot "$X33" "$Y" "$Z33"
insert_slots "$X33" "$Y" "$Z33" minecraft:stone minecraft:cocoa_beans
line=$(info "$X33" "$Y" "$Z33")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:cocoa_beans" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X33" "$Y" "$Z33")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the cocoa crop grew on stone ($stone_growth), but stone is in neither soil tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/cocoa-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/cocoa-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/cocoa-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/cocoa-pot.png ($(stat -c %s "$SHOT_DIR/cocoa-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
cocoa=0; cocoa_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X32" "$Y" "$Z32"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X32" "$Y" "$Z32")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X32.5 101 $(($Z32 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X32" "$Y" "$Z32" >/dev/null || fail "the cocoa harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X32" "$Y" "$Z32")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    cocoa=$(count_item minecraft:cocoa_beans)
    cocoa_dropped=$(dropped_item minecraft:cocoa_beans)
    echo "  attempt $attempt harvest: inventory $cocoa, ground $cocoa_dropped"
    if [ $((cocoa + cocoa_dropped)) -ge 1 ]; then break; fi
done
echo "cocoa harvest: in inventory $cocoa, on the ground $cocoa_dropped"
line=$(info "$X32" "$Y" "$Z32")
echo "after the cocoa harvest: $line"
[ $((cocoa + cocoa_dropped)) -ge 1 ] || fail "the cocoa harvest gave 0 cocoa beans, expected at least 1"
[ "$(seed_of "$X32" "$Y" "$Z32")" = "minecraft:cocoa_beans" ] || fail "the harvest lost the cocoa seed: $line"
cocoa_growth=$(growth_of "$X32" "$Y" "$Z32")
[ -n "$cocoa_growth" ] && [ "$cocoa_growth" -lt 200 ] \
    || fail "the cocoa pot did not reset after the harvest: $line"
[ "$(ready_of "$X32" "$Y" "$Z32")" = false ] || fail "the cocoa pot is still ready after the harvest: $line"

# The kelp crop: kelp.json names block minecraft:kelp and #botanypots:soil/water
# (the carried tag holds the water-bucket family, minecraft:water_bucket first),
# so no input (the seed derives from the block item minecraft:kelp) and no
# grow_time (1200 default); 26.3's kelp head ages 0..25 (the pin's
# plant_head_bonemeal: (age + 1).min(25)), so the harvest state is age 25.
say "kelp: grows on a water-bucket soil at its default grow time"
ctl setblock "$X34" $((Y - 1)) "$Z34" minecraft:stone >/dev/null
place_pot "$X34" "$Y" "$Z34"
insert_slots "$X34" "$Y" "$Z34" minecraft:water_bucket minecraft:kelp
line=$(info "$X34" "$Y" "$Z34")
echo "kelp readout: $line"
echo "$line" | grep -q "soil=minecraft:water_bucket seed=minecraft:kelp" \
    || fail "the kelp pot's slots did not take: $line"
required=$(required_of "$X34" "$Y" "$Z34")
echo "kelp required growth: $required (its file sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect the kelp crop to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: kelp on a water bucket reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the kelp crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X34" "$Y" "$Z34")
ctl wait 40
after=$(growth_of "$X34" "$Y" "$Z34")
delta=$((after - before))
echo "kelp growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the kelp crop grew $delta ticks in 40, expected at least 30: is water_bucket in its soil tag?"
[ "$delta" -le 50 ] || fail "the kelp crop grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil the water tag does not hold.
say "control: kelp on stone does not grow"
ctl setblock "$X35" $((Y - 1)) "$Z35" minecraft:stone >/dev/null
place_pot "$X35" "$Y" "$Z35"
insert_slots "$X35" "$Y" "$Z35" minecraft:stone minecraft:kelp
line=$(info "$X35" "$Y" "$Z35")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:kelp" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X35" "$Y" "$Z35")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the kelp crop grew on stone ($stone_growth), but stone is not in the water tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/kelp-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/kelp-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/kelp-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/kelp-pot.png ($(stat -c %s "$SHOT_DIR/kelp-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
kelp=0; kelp_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X34" "$Y" "$Z34"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X34" "$Y" "$Z34")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X34.5 101 $(($Z34 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X34" "$Y" "$Z34" >/dev/null || fail "the kelp harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X34" "$Y" "$Z34")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    kelp=$(count_item minecraft:kelp)
    kelp_dropped=$(dropped_item minecraft:kelp)
    echo "  attempt $attempt harvest: inventory $kelp, ground $kelp_dropped"
    if [ $((kelp + kelp_dropped)) -ge 1 ]; then break; fi
done
echo "kelp harvest: in inventory $kelp, on the ground $kelp_dropped"
line=$(info "$X34" "$Y" "$Z34")
echo "after the kelp harvest: $line"
[ $((kelp + kelp_dropped)) -ge 1 ] || fail "the kelp harvest gave 0 kelp, expected at least 1"
[ "$(seed_of "$X34" "$Y" "$Z34")" = "minecraft:kelp" ] || fail "the harvest lost the kelp seed: $line"
kelp_growth=$(growth_of "$X34" "$Y" "$Z34")
[ -n "$kelp_growth" ] && [ "$kelp_growth" -lt 200 ] \
    || fail "the kelp pot did not reset after the harvest: $line"
[ "$(ready_of "$X34" "$Y" "$Z34")" = false ] || fail "the kelp pot is still ready after the harvest: $line"

# The lily pad crop: lily_pad.json names block minecraft:lily_pad and
# #botanypots:soil/water (the carried tag holds the water-bucket family,
# minecraft:water_bucket first), so no input (the seed derives from the block
# item minecraft:lily_pad) and no grow_time (1200 default); 26.3's lily pad has
# a single state (its blockstate is the "" variant, no age property), so the
# harvest state is the block.
say "lily pad: grows on a water-bucket soil at its default grow time"
ctl setblock "$X36" $((Y - 1)) "$Z36" minecraft:stone >/dev/null
place_pot "$X36" "$Y" "$Z36"
insert_slots "$X36" "$Y" "$Z36" minecraft:water_bucket minecraft:lily_pad
line=$(info "$X36" "$Y" "$Z36")
echo "lily pad readout: $line"
echo "$line" | grep -q "soil=minecraft:water_bucket seed=minecraft:lily_pad" \
    || fail "the lily pad pot's slots did not take: $line"
required=$(required_of "$X36" "$Y" "$Z36")
echo "lily pad required growth: $required (its file sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect the lily pad crop to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: lily pad on a water bucket reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the lily pad crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X36" "$Y" "$Z36")
ctl wait 40
after=$(growth_of "$X36" "$Y" "$Z36")
delta=$((after - before))
echo "lily pad growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the lily pad crop grew $delta ticks in 40, expected at least 30: is water_bucket in its soil tag?"
[ "$delta" -le 50 ] || fail "the lily pad crop grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil the water tag does not hold.
say "control: lily pad on stone does not grow"
ctl setblock "$X37" $((Y - 1)) "$Z37" minecraft:stone >/dev/null
place_pot "$X37" "$Y" "$Z37"
insert_slots "$X37" "$Y" "$Z37" minecraft:stone minecraft:lily_pad
line=$(info "$X37" "$Y" "$Z37")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:lily_pad" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X37" "$Y" "$Z37")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the lily pad crop grew on stone ($stone_growth), but stone is not in the water tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/lily-pad-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/lily-pad-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/lily-pad-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/lily-pad-pot.png ($(stat -c %s "$SHOT_DIR/lily-pad-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
lily=0; lily_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X36" "$Y" "$Z36"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X36" "$Y" "$Z36")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X36.5 101 $(($Z36 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X36" "$Y" "$Z36" >/dev/null || fail "the lily pad harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X36" "$Y" "$Z36")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    lily=$(count_item minecraft:lily_pad)
    lily_dropped=$(dropped_item minecraft:lily_pad)
    echo "  attempt $attempt harvest: inventory $lily, ground $lily_dropped"
    if [ $((lily + lily_dropped)) -ge 1 ]; then break; fi
done
echo "lily pad harvest: in inventory $lily, on the ground $lily_dropped"
line=$(info "$X36" "$Y" "$Z36")
echo "after the lily pad harvest: $line"
[ $((lily + lily_dropped)) -ge 1 ] || fail "the lily pad harvest gave 0 lily pads, expected at least 1"
[ "$(seed_of "$X36" "$Y" "$Z36")" = "minecraft:lily_pad" ] || fail "the harvest lost the lily pad seed: $line"
lily_growth=$(growth_of "$X36" "$Y" "$Z36")
[ -n "$lily_growth" ] && [ "$lily_growth" -lt 200 ] \
    || fail "the lily pad pot did not reset after the harvest: $line"
[ "$(ready_of "$X36" "$Y" "$Z36")" = false ] || fail "the lily pad pot is still ready after the harvest: $line"

# The dandelion crop: dandelion.json names block minecraft:dandelion and no
# soil (the default #botanypots:soil/dirt tag), so no input (the seed derives
# from the block item minecraft:dandelion) and no grow_time (1200 default);
# 26.3's dandelion has a single state (its blockstate is the "" variant, no
# age property), so the harvest state is the block.
say "dandelion: grows on dirt at its default grow time"
ctl setblock "$X38" $((Y - 1)) "$Z38" minecraft:stone >/dev/null
place_pot "$X38" "$Y" "$Z38"
insert_slots "$X38" "$Y" "$Z38" minecraft:dirt minecraft:dandelion
line=$(info "$X38" "$Y" "$Z38")
echo "dandelion readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:dandelion" \
    || fail "the dandelion pot's slots did not take: $line"
required=$(required_of "$X38" "$Y" "$Z38")
echo "dandelion required growth: $required (its file sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect the dandelion crop to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: dandelion on dirt reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the dandelion crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X38" "$Y" "$Z38")
ctl wait 40
after=$(growth_of "$X38" "$Y" "$Z38")
delta=$((after - before))
echo "dandelion growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the dandelion crop grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the dandelion crop grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil the dirt tag does not hold.
say "control: dandelion on stone does not grow"
ctl setblock "$X39" $((Y - 1)) "$Z39" minecraft:stone >/dev/null
place_pot "$X39" "$Y" "$Z39"
insert_slots "$X39" "$Y" "$Z39" minecraft:stone minecraft:dandelion
line=$(info "$X39" "$Y" "$Z39")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:dandelion" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X39" "$Y" "$Z39")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the dandelion crop grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/dandelion-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/dandelion-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/dandelion-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/dandelion-pot.png ($(stat -c %s "$SHOT_DIR/dandelion-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
dand=0; dand_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X38" "$Y" "$Z38"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X38" "$Y" "$Z38")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X38.5 101 $(($Z38 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X38" "$Y" "$Z38" >/dev/null || fail "the dandelion harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X38" "$Y" "$Z38")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    dand=$(count_item minecraft:dandelion)
    dand_dropped=$(dropped_item minecraft:dandelion)
    echo "  attempt $attempt harvest: inventory $dand, ground $dand_dropped"
    if [ $((dand + dand_dropped)) -ge 1 ]; then break; fi
done
echo "dandelion harvest: in inventory $dand, on the ground $dand_dropped"
line=$(info "$X38" "$Y" "$Z38")
echo "after the dandelion harvest: $line"
[ $((dand + dand_dropped)) -ge 1 ] || fail "the dandelion harvest gave 0 dandelions, expected at least 1"
[ "$(seed_of "$X38" "$Y" "$Z38")" = "minecraft:dandelion" ] || fail "the harvest lost the dandelion seed: $line"
dand_growth=$(growth_of "$X38" "$Y" "$Z38")
[ -n "$dand_growth" ] && [ "$dand_growth" -lt 200 ] \
    || fail "the dandelion pot did not reset after the harvest: $line"
[ "$(ready_of "$X38" "$Y" "$Z38")" = false ] || fail "the dandelion pot is still ready after the harvest: $line"

# The pumpkin crop: pumpkin.json names block minecraft:pumpkin_stem, display
# the pumpkin, drops the jar's explicit loot_table minecraft:blocks/pumpkin,
# no soil (the default #botanypots:soil/dirt) and no grow_time (1200 default).
# 26.3's pumpkin stem ages 0..=7; the stem's own table drops only pumpkin
# seeds, so the harvest's pumpkin can only come from the override.
say "pumpkin: the harvest rolls the jar's pumpkin table, not the stem's seed table"
ctl setblock "$X40" $((Y - 1)) "$Z40" minecraft:stone >/dev/null
place_pot "$X40" "$Y" "$Z40"
insert_slots "$X40" "$Y" "$Z40" minecraft:dirt minecraft:pumpkin_seeds
line=$(info "$X40" "$Y" "$Z40")
echo "pumpkin readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:pumpkin_seeds" \
    || fail "the pumpkin pot's slots did not take: $line"
required=$(required_of "$X40" "$Y" "$Z40")
echo "pumpkin required growth: $required (its file sets no grow_time, so 1200)"
[ "$required" = 1200 ] || fail "the pumpkin crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X40" "$Y" "$Z40")
ctl wait 40
after=$(growth_of "$X40" "$Y" "$Z40")
delta=$((after - before))
echo "pumpkin growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the pumpkin crop grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the pumpkin crop grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil the dirt tag does not hold.
say "control: pumpkin on stone does not grow"
ctl setblock "$X41" $((Y - 1)) "$Z41" minecraft:stone >/dev/null
place_pot "$X41" "$Y" "$Z41"
insert_slots "$X41" "$Y" "$Z41" minecraft:stone minecraft:pumpkin_seeds
line=$(info "$X41" "$Y" "$Z41")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:pumpkin_seeds" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X41" "$Y" "$Z41")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the pumpkin crop grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/pumpkin-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/pumpkin-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/pumpkin-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/pumpkin-pot.png ($(stat -c %s "$SHOT_DIR/pumpkin-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
pump=0; pump_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X40" "$Y" "$Z40"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X40" "$Y" "$Z40")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X40.5 101 $(($Z40 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X40" "$Y" "$Z40" >/dev/null || fail "the pumpkin harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X40" "$Y" "$Z40")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    pump=$(count_item minecraft:pumpkin)
    pump_dropped=$(dropped_item minecraft:pumpkin)
    echo "  attempt $attempt harvest: inventory $pump, ground $pump_dropped"
    if [ $((pump + pump_dropped)) -ge 1 ]; then break; fi
done
echo "pumpkin harvest: in inventory $pump, on the ground $pump_dropped"
line=$(info "$X40" "$Y" "$Z40")
echo "after the pumpkin harvest: $line"
if [ "$SELFTEST" = crops ]; then
    # The counterfactual: without the drops override the harvest rolls the
    # stem's table, whose only entry is minecraft:pumpkin_seeds, so no pumpkin
    # can drop.
    [ $((pump + pump_dropped)) -eq 0 ] \
        || fail "SELFTEST: the pumpkin pot harvested $((pump + pump_dropped)) pumpkin(s), the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw no pumpkin"
    exit 1
fi
[ $((pump + pump_dropped)) -ge 1 ] || fail "the pumpkin harvest gave 0 pumpkins, expected at least 1"
[ "$(seed_of "$X40" "$Y" "$Z40")" = "minecraft:pumpkin_seeds" ] || fail "the harvest lost the pumpkin seed: $line"
pump_growth=$(growth_of "$X40" "$Y" "$Z40")
[ -n "$pump_growth" ] && [ "$pump_growth" -lt 200 ] \
    || fail "the pumpkin pot did not reset after the harvest: $line"
[ "$(ready_of "$X40" "$Y" "$Z40")" = false ] || fail "the pumpkin pot is still ready after the harvest: $line"

# The torchflower: torchflower.json names block minecraft:torchflower and an
# input LIST of two alternatives (the seeds or the flower itself), no soil
# (the default #botanypots:soil/dirt) and no grow_time (1200 default). It is
# the first crop whose seed is several items: either one plants the crop and
# the pot keeps whichever was planted. 26.3's torchflower has a single state.
say "torchflower: either input plants the crop (its seed is a list)"
# The pots sit one row behind the platform (z=PZ-9): give that row the same
# stone floor and clearance as the platform, or the click stand falls off it.
ctl command "fill $((PX-8)) 100 $((PZ-9)) $((PX+8)) 100 $((PZ-9)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-9)) $((PX+8)) 110 $((PZ-9)) minecraft:air" >/dev/null
ctl setblock "$X42" $((Y - 1)) "$Z42" minecraft:stone >/dev/null
place_pot "$X42" "$Y" "$Z42"
insert_slots "$X42" "$Y" "$Z42" minecraft:dirt minecraft:torchflower_seeds
line=$(info "$X42" "$Y" "$Z42")
echo "torchflower readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:torchflower_seeds" \
    || fail "the torchflower pot's slots did not take: $line"
required=$(required_of "$X42" "$Y" "$Z42")
echo "torchflower required growth: $required (torchflower.json sets no grow_time, so 1200)"
[ "$required" = 1200 ] || fail "the torchflower crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X42" "$Y" "$Z42")
ctl wait 40
after=$(growth_of "$X42" "$Y" "$Z42")
delta=$((after - before))
echo "torchflower growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the torchflower grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the torchflower grew $delta ticks in 40, expected at most 50"
# The second input alternative: the flower itself plants the same crop.
say "torchflower: the flower itself plants the same crop"
ctl setblock "$X43" $((Y - 1)) "$Z43" minecraft:stone >/dev/null
place_pot "$X43" "$Y" "$Z43"
insert_slots "$X43" "$Y" "$Z43" minecraft:dirt minecraft:torchflower
line=$(info "$X43" "$Y" "$Z43")
echo "torchflower-from-flower readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:torchflower" \
    || fail "the torchflower pot planted with the flower did not take: $line"
flower_required=$(required_of "$X43" "$Y" "$Z43")
echo "torchflower-from-flower required growth: $flower_required"
if [ "$SELFTEST" = crops ]; then
    # The counterfactual: were the crop's input one item only, the flower would
    # plant no crop and the pot would read required 0.
    say "selftest: expect the flower to plant no crop (must fail)"
    [ "$flower_required" != 1200 ] \
        || fail "SELFTEST: the pot planted from the flower reads required $flower_required, the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw no torchflower crop from the flower"
    exit 1
fi
[ "$flower_required" = 1200 ] || fail "the crop planted from the flower needs $flower_required ticks, expected 1200: the flower is not one of its input alternatives"
before=$(growth_of "$X43" "$Y" "$Z43")
ctl wait 40
after=$(growth_of "$X43" "$Y" "$Z43")
delta=$((after - before))
echo "torchflower-from-flower growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the crop planted from the flower grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
# The control: the same crop on a soil the dirt tag does not hold.
say "control: torchflower on stone does not grow"
ctl setblock "$X44" $((Y - 1)) "$Z44" minecraft:stone >/dev/null
place_pot "$X44" "$Y" "$Z44"
insert_slots "$X44" "$Y" "$Z44" minecraft:stone minecraft:torchflower_seeds
line=$(info "$X44" "$Y" "$Z44")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:torchflower_seeds" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X44" "$Y" "$Z44")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the torchflower grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/torchflower-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/torchflower-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/torchflower-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/torchflower-pot.png ($(stat -c %s "$SHOT_DIR/torchflower-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
tf=0; tf_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X42" "$Y" "$Z42"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X42" "$Y" "$Z42")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X42.5 101 $(($Z42 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    echo "  attempt $attempt: click stand $(ctl state | jq -c '.player.position' 2>/dev/null)"
    if ! reply=$(ctl interact "$X42" "$Y" "$Z42" 2>&1); then
        echo "  attempt $attempt: the click replied: $reply"
        fail "the torchflower harvest click failed"
    fi
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X42" "$Y" "$Z42")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    tf=$(count_item minecraft:torchflower)
    tf_dropped=$(dropped_item minecraft:torchflower)
    echo "  attempt $attempt harvest: inventory $tf, ground $tf_dropped"
    if [ $((tf + tf_dropped)) -ge 1 ]; then break; fi
done
echo "torchflower harvest: in inventory $tf, on the ground $tf_dropped"
line=$(info "$X42" "$Y" "$Z42")
echo "after the torchflower harvest: $line"
if [ "$SELFTEST" = crops ]; then
    [ $((tf + tf_dropped)) -eq 0 ] \
        || fail "SELFTEST: the torchflower pot harvested $((tf + tf_dropped)) torchflower(s), the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw no torchflower"
    exit 1
fi
[ $((tf + tf_dropped)) -ge 1 ] || fail "the torchflower harvest gave 0 torchflowers, expected at least 1"
[ "$(seed_of "$X42" "$Y" "$Z42")" = "minecraft:torchflower_seeds" ] || fail "the harvest lost the torchflower seed: $line"
tf_growth=$(growth_of "$X42" "$Y" "$Z42")
[ -n "$tf_growth" ] && [ "$tf_growth" -lt 200 ] \
    || fail "the torchflower pot did not reset after the harvest: $line"
[ "$(ready_of "$X42" "$Y" "$Z42")" = false ] || fail "the torchflower pot is still ready after the harvest: $line"

say "sculk: grows on the sculk soil tag at the jar's 2400-tick grow time"
# sculk.json names block minecraft:sculk, soil #botanypots:soil/sculk (the
# carried tag holds sculk and sculk_catalyst), grow_time 2400 (not the 1200
# default) and a drops list naming the jar's own
# botanypots:botanypots/minecraft/crop/sculk_bloom table. It is the first crop
# whose grow_time is not the default and whose harvest table is a
# botanypots-namespace table carried with the package.
# The pot row (z=PZ-10) sits two rows behind the platform: give it the same
# stone floor and clearance as the platform, or the click stand falls off it.
ctl command "fill $((PX-8)) 100 $((PZ-10)) $((PX+8)) 100 $((PZ-10)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-10)) $((PX+8)) 110 $((PZ-10)) minecraft:air" >/dev/null
ctl setblock "$X45" $((Y - 1)) "$Z45" minecraft:stone >/dev/null
place_pot "$X45" "$Y" "$Z45"
insert_slots "$X45" "$Y" "$Z45" minecraft:sculk minecraft:sculk
line=$(info "$X45" "$Y" "$Z45")
echo "sculk readout: $line"
echo "$line" | grep -q "soil=minecraft:sculk seed=minecraft:sculk" \
    || fail "the sculk pot's slots did not take: $line"
required=$(required_of "$X45" "$Y" "$Z45")
echo "sculk required growth: $required (sculk.json sets grow_time 2400)"
if [ "$SELFTEST" = crops ]; then
    # The counterfactual: were grow_time ignored, the pot would read 1200.
    say "selftest: expect the sculk crop to need the default 1200 (must fail)"
    [ "$required" != 2400 ] \
        || fail "SELFTEST: the sculk pot reads required $required, the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw no 2400 grow_time"
    exit 1
fi
[ "$required" = 2400 ] || fail "the sculk crop needs $required ticks, expected 2400 (its file's grow_time)"
before=$(growth_of "$X45" "$Y" "$Z45")
ctl wait 40
after=$(growth_of "$X45" "$Y" "$Z45")
delta=$((after - before))
echo "sculk growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the sculk grew $delta ticks in 40, expected at least 30: is sculk in its soil tag?"
[ "$delta" -le 50 ] || fail "the sculk grew $delta ticks in 40, expected at most 50"
# The control: stone is not in #botanypots:soil/sculk.
say "control: sculk on stone does not grow"
ctl setblock "$X46" $((Y - 1)) "$Z46" minecraft:stone >/dev/null
place_pot "$X46" "$Y" "$Z46"
insert_slots "$X46" "$Y" "$Z46" minecraft:stone minecraft:sculk
line=$(info "$X46" "$Y" "$Z46")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:sculk" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X46" "$Y" "$Z46")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the sculk grew on stone ($stone_growth), but stone is not in the sculk soil tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/sculk-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/sculk-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/sculk-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/sculk-pot.png ($(stat -c %s "$SHOT_DIR/sculk-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
# The harvest rolls the carried bloom table, not the sculk block's own table
# (26.3's minecraft:blocks/sculk drops sculk only under silk touch; the stick
# cannot). The bloom table's first pool always drops one sculk, so a sculk on
# the ground after the click is the carried table's own drop.
sk=0; sk_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X45" "$Y" "$Z45" 6
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X45" "$Y" "$Z45")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X45.5 101 $(($Z45 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    echo "  attempt $attempt: click stand $(ctl state | jq -c '.player.position' 2>/dev/null)"
    if ! reply=$(ctl interact "$X45" "$Y" "$Z45" 2>&1); then
        echo "  attempt $attempt: the click replied: $reply"
        fail "the sculk harvest click failed"
    fi
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X45" "$Y" "$Z45")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    sk=$(count_item minecraft:sculk)
    sk_dropped=$(dropped_item minecraft:sculk)
    echo "  attempt $attempt harvest: inventory $sk, ground $sk_dropped"
    if [ $((sk + sk_dropped)) -ge 1 ]; then break; fi
done
echo "sculk harvest: in inventory $sk, on the ground $sk_dropped"
line=$(info "$X45" "$Y" "$Z45")
echo "after the sculk harvest: $line"
if [ "$SELFTEST" = crops ]; then
    [ $((sk + sk_dropped)) -eq 0 ] \
        || fail "SELFTEST: the sculk pot harvested $((sk + sk_dropped)) sculk, the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw no sculk"
    exit 1
fi
[ $((sk + sk_dropped)) -ge 1 ] || fail "the sculk harvest gave 0 sculk, expected at least 1"
[ "$(seed_of "$X45" "$Y" "$Z45")" = "minecraft:sculk" ] || fail "the harvest lost the sculk seed: $line"
sk_growth=$(growth_of "$X45" "$Y" "$Z45")
[ -n "$sk_growth" ] && [ "$sk_growth" -lt 200 ] \
    || fail "the sculk pot did not reset after the harvest: $line"
[ "$(ready_of "$X45" "$Y" "$Z45")" = false ] || fail "the sculk pot is still ready after the harvest: $line"

say "sculk family: catalyst/sensor/shrieker share the bloom table at 6000, vein rolls its own"
# sculk_{catalyst,sensor,shrieker}.json name their own block, the sculk soil
# tag, grow_time 6000 (not the 1200 default) and the carried sculk_bloom
# table; sculk_vein.json sets no grow_time (1200) and names its own carried
# table. The pot row (z=PZ-12) sits two rows behind the coral pots: give it
# the same stone floor and clearance as the platform (and the row the harvest
# stand uses), or the click stand falls off it.
ctl command "fill $((PX-8)) 100 $((PZ-12)) $((PX+8)) 100 $((PZ-12)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-12)) $((PX+8)) 110 $((PZ-12)) minecraft:air" >/dev/null
ctl command "fill $((PX-8)) 100 $((PZ-11)) $((PX+8)) 100 $((PZ-11)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-11)) $((PX+8)) 110 $((PZ-11)) minecraft:air" >/dev/null
ctl setblock "$X50" $((Y - 1)) "$Z50" minecraft:stone >/dev/null
place_pot "$X50" "$Y" "$Z50"
insert_slots "$X50" "$Y" "$Z50" minecraft:sculk minecraft:sculk_catalyst
line=$(info "$X50" "$Y" "$Z50")
echo "sculk catalyst readout: $line"
echo "$line" | grep -q "soil=minecraft:sculk seed=minecraft:sculk_catalyst" \
    || fail "the sculk catalyst pot's slots did not take: $line"
required=$(required_of "$X50" "$Y" "$Z50")
echo "sculk catalyst required growth: $required (sculk_catalyst.json sets grow_time 6000)"
if [ "$SELFTEST" = crops ]; then
    # The counterfactual: were grow_time ignored, the pot would read 1200.
    say "selftest: expect the sculk catalyst to need the default 1200 (must fail)"
    [ "$required" != 6000 ] \
        || fail "SELFTEST: the sculk catalyst pot reads required $required, the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw no 6000 grow_time"
    exit 1
fi
[ "$required" = 6000 ] || fail "the sculk catalyst crop needs $required ticks, expected 6000 (its file's grow_time)"
before=$(growth_of "$X50" "$Y" "$Z50")
ctl wait 40
after=$(growth_of "$X50" "$Y" "$Z50")
delta=$((after - before))
echo "sculk catalyst growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the sculk catalyst grew $delta ticks in 40, expected at least 30: is sculk in its soil tag?"
[ "$delta" -le 50 ] || fail "the sculk catalyst grew $delta ticks in 40, expected at most 50"
# The control: stone is not in #botanypots:soil/sculk.
say "control: sculk catalyst on stone does not grow"
ctl setblock "$X51" $((Y - 1)) "$Z51" minecraft:stone >/dev/null
place_pot "$X51" "$Y" "$Z51"
insert_slots "$X51" "$Y" "$Z51" minecraft:stone minecraft:sculk_catalyst
line=$(info "$X51" "$Y" "$Z51")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:sculk_catalyst" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X51" "$Y" "$Z51")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the sculk catalyst grew on stone ($stone_growth), but stone is not in the sculk soil tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/sculk-family-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/sculk-family-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/sculk-family-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/sculk-family-pot.png ($(stat -c %s "$SHOT_DIR/sculk-family-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
# The harvest: the bloom table's first pool always drops one sculk (the
# chance pools may add catalyst, shrieker or sensor), so exactly one sculk is
# the always pool's own entry. Loose items are cleared first so an earlier
# phase's harvest cannot leak into the count.
sk=0; sk_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready_long "$X50" "$Y" "$Z50"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X50" "$Y" "$Z50")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen after a close '$screen'"
    fi
    ctl command "clear @s" >/dev/null
    ctl command "kill @e[type=minecraft:item,distance=..24]" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X50.5 101 $(($Z50 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    echo "  attempt $attempt: click stand $(ctl state | jq -c '.player.position' 2>/dev/null)"
    if ! reply=$(ctl interact "$X50" "$Y" "$Z50" 2>&1); then
        echo "  attempt $attempt: the click replied: $reply"
        fail "the sculk family harvest click failed"
    fi
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X50" "$Y" "$Z50")"
    echo "  attempt $attempt: item entities near the pot: $(ctl entities 10 item | jq -c '[.entities[] | {kind, item}]' 2>/dev/null | head -c 500)"
    sk=$(count_item minecraft:sculk)
    sk_dropped=$(dropped_item minecraft:sculk)
    echo "  attempt $attempt harvest: sculk in inventory $sk, on the ground $sk_dropped"
    if [ $((sk + sk_dropped)) -ge 1 ]; then break; fi
done
echo "sculk family harvest: sculk in inventory $sk, on the ground $sk_dropped"
line=$(info "$X50" "$Y" "$Z50")
echo "after the sculk family harvest: $line"
if [ "$SELFTEST" = crops ]; then
    [ $((sk + sk_dropped)) -eq 0 ] \
        || fail "SELFTEST: the sculk family pot harvested $((sk + sk_dropped)) sculk, the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw no sculk"
    exit 1
fi
[ $((sk + sk_dropped)) -eq 1 ] \
    || fail "the sculk family harvest gave $((sk + sk_dropped)) sculk, expected exactly 1 (the bloom table's always pool)"
[ "$(seed_of "$X50" "$Y" "$Z50")" = "minecraft:sculk_catalyst" ] || fail "the harvest lost the sculk catalyst seed: $line"
sk_growth=$(growth_of "$X50" "$Y" "$Z50")
[ -n "$sk_growth" ] && [ "$sk_growth" -lt 200 ] \
    || fail "the sculk family pot did not reset after the harvest: $line"
[ "$(ready_of "$X50" "$Y" "$Z50")" = false ] || fail "the sculk family pot is still ready after the harvest: $line"

say "sculk vein: its own crop and carried table at the default grow time"
ctl setblock "$X52" $((Y - 1)) "$Z52" minecraft:stone >/dev/null
place_pot "$X52" "$Y" "$Z52"
insert_slots "$X52" "$Y" "$Z52" minecraft:sculk minecraft:sculk_vein
line=$(info "$X52" "$Y" "$Z52")
echo "sculk vein readout: $line"
echo "$line" | grep -q "soil=minecraft:sculk seed=minecraft:sculk_vein" \
    || fail "the sculk vein pot's slots did not take: $line"
required=$(required_of "$X52" "$Y" "$Z52")
echo "sculk vein required growth: $required (sculk_vein.json sets no grow_time, so 1200)"
[ "$required" = 1200 ] || fail "the sculk vein crop needs $required ticks, expected 1200 (its file sets no grow_time)"
sv=0; sv_dropped=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X52" "$Y" "$Z52"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X52" "$Y" "$Z52")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
    fi
    ctl command "clear @s" >/dev/null
    ctl command "kill @e[type=minecraft:item,distance=..24]" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X52.5 101 $(($Z52 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    echo "  attempt $attempt: click stand $(ctl state | jq -c '.player.position' 2>/dev/null)"
    if ! reply=$(ctl interact "$X52" "$Y" "$Z52" 2>&1); then
        echo "  attempt $attempt: the click replied: $reply"
        fail "the sculk vein harvest click failed"
    fi
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X52" "$Y" "$Z52")"
    sv=$(count_item minecraft:sculk_vein)
    sv_dropped=$(dropped_item minecraft:sculk_vein)
    echo "  attempt $attempt harvest: sculk vein in inventory $sv, on the ground $sv_dropped"
    if [ $((sv + sv_dropped)) -ge 1 ]; then break; fi
done
echo "sculk vein harvest: in inventory $sv, on the ground $sv_dropped"
line=$(info "$X52" "$Y" "$Z52")
echo "after the sculk vein harvest: $line"
[ $((sv + sv_dropped)) -eq 1 ] \
    || fail "the sculk vein harvest gave $((sv + sv_dropped)) sculk vein, expected exactly 1 (its carried table's one pool)"
[ "$(seed_of "$X52" "$Y" "$Z52")" = "minecraft:sculk_vein" ] || fail "the harvest lost the sculk vein seed: $line"
sv_growth=$(growth_of "$X52" "$Y" "$Z52")
[ -n "$sv_growth" ] && [ "$sv_growth" -lt 200 ] \
    || fail "the sculk vein pot did not reset after the harvest: $line"
[ "$(ready_of "$X52" "$Y" "$Z52")" = false ] || fail "the sculk vein pot is still ready after the harvest: $line"

say "nether fungus: nylium or the nether soil tag, its own carried table"
# crimson_fungus.json and warped_fungus.json name their own block, a
# bookshelf:either of #minecraft:nylium and the carried #botanypots:soil/nether
# tag, and their own carried tables. No input (the seed derives from the block
# item) and no grow_time (1200 default). 26.3 ships only the BLOCK tag
# #minecraft:nylium (crimson_nylium, warped_nylium), so this package declares the
# item tag of the same name with those two members (as it does for the mushroom
# grow block).
# The pot row (z=PZ-13) sits two rows behind the sculk-family pots: give it the
# same stone floor and clearance as the platform, or the click stand falls off it.
ctl command "fill $((PX-8)) 100 $((PZ-13)) $((PX+8)) 100 $((PZ-13)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-13)) $((PX+8)) 110 $((PZ-13)) minecraft:air" >/dev/null
# One fungus pot's harvest: bone meal to ready, click, and count the crop's
# always-pool drop. Each carried table has one rolls=1 pool that always drops
# the fungus itself, so exactly one is the assertion.
FUNGUS_COUNT=0
fungus_harvest() { # x z item
    local x=$1 z=$2 item=$3 attempt n g
    FUNGUS_COUNT=0
    for attempt in 1 2 3; do
        bone_meal_to_ready "$x" "$Y" "$z"
        ctl close >/dev/null 2>&1 || true
        ctl wait 2 >/dev/null
        screen=$(ctl state | jq -r '.screen // ""')
        echo "  attempt $attempt: screen '$screen', $(info "$x" "$Y" "$z")"
        if [ "$screen" != playing ]; then
            ctl close >/dev/null 2>&1 || true
            ctl wait 3 >/dev/null
        fi
        ctl command "clear @s" >/dev/null
        ctl command "kill @e[type=minecraft:item,distance=..24]" >/dev/null
        ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
            || fail "cannot give the harvest stick"
        ctl select 1 >/dev/null || fail "cannot select the harvest stick"
        ctl wait 2 >/dev/null
        ctl command "tp @s $x.5 101 $(($z + 1)).5" >/dev/null
        ctl wait 4 >/dev/null
        echo "  attempt $attempt: click stand $(ctl state | jq -c '.player.position' 2>/dev/null)"
        if ! reply=$(ctl interact "$x" "$Y" "$z" 2>&1); then
            echo "  attempt $attempt: the click replied: $reply"
            fail "the $item harvest click failed"
        fi
        ctl wait 20
        echo "  attempt $attempt: pot after the click: $(info "$x" "$Y" "$z")"
        n=$(count_item "$item")
        g=$(dropped_item "$item")
        echo "  attempt $attempt harvest: $item in inventory $n, on the ground $g"
        FUNGUS_COUNT=$((n + g))
        if [ "$FUNGUS_COUNT" -ge 1 ]; then break; fi
    done
}
ctl setblock "$X53" $((Y - 1)) "$Z53" minecraft:stone >/dev/null
place_pot "$X53" "$Y" "$Z53"
insert_slots "$X53" "$Y" "$Z53" minecraft:crimson_nylium minecraft:crimson_fungus
line=$(info "$X53" "$Y" "$Z53")
echo "crimson fungus readout: $line"
echo "$line" | grep -q "soil=minecraft:crimson_nylium seed=minecraft:crimson_fungus" \
    || fail "the crimson fungus pot's slots did not take: $line"
required=$(required_of "$X53" "$Y" "$Z53")
echo "crimson fungus required growth: $required (crimson_fungus.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect crimson fungus to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: crimson fungus reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the crimson fungus crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X53" "$Y" "$Z53")
ctl wait 40
after=$(growth_of "$X53" "$Y" "$Z53")
delta=$((after - before))
echo "crimson fungus growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the crimson fungus grew $delta ticks in 40, expected at least 30: is crimson nylium in its soil tags?"
[ "$delta" -le 50 ] || fail "the crimson fungus grew $delta ticks in 40, expected at most 50"
# A frame inside this same default leg (hosted exports it as
# e2e-shots-<runid>; read-open after the mirror, then deleted locally).
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/crimson-fungus-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/crimson-fungus-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/crimson-fungus-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/crimson-fungus-pot.png ($(stat -c %s "$SHOT_DIR/crimson-fungus-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
fungus_harvest "$X53" "$Z53" minecraft:crimson_fungus
echo "crimson fungus harvest: in inventory $FUNGUS_COUNT (its table's always pool)"
line=$(info "$X53" "$Y" "$Z53")
echo "after the crimson fungus harvest: $line"
if [ "$SELFTEST" = crops ]; then
    [ "$FUNGUS_COUNT" -eq 0 ] \
        || fail "SELFTEST: the crimson fungus pot harvested $FUNGUS_COUNT, the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw crimson fungus"
    exit 1
fi
[ "$FUNGUS_COUNT" -eq 1 ] \
    || fail "the crimson fungus harvest gave $FUNGUS_COUNT, expected exactly 1 (its table's always pool)"
[ "$(seed_of "$X53" "$Y" "$Z53")" = "minecraft:crimson_fungus" ] || fail "the harvest lost the crimson fungus seed: $line"
cf_growth=$(growth_of "$X53" "$Y" "$Z53")
[ -n "$cf_growth" ] && [ "$cf_growth" -lt 200 ] \
    || fail "the crimson fungus pot did not reset after the harvest: $line"
[ "$(ready_of "$X53" "$Y" "$Z53")" = false ] || fail "the crimson fungus pot is still ready after the harvest: $line"

say "warped fungus: the pair's other half and its own carried table"
ctl setblock "$X54" $((Y - 1)) "$Z54" minecraft:stone >/dev/null
place_pot "$X54" "$Y" "$Z54"
insert_slots "$X54" "$Y" "$Z54" minecraft:warped_nylium minecraft:warped_fungus
line=$(info "$X54" "$Y" "$Z54")
echo "warped fungus readout: $line"
echo "$line" | grep -q "soil=minecraft:warped_nylium seed=minecraft:warped_fungus" \
    || fail "the warped fungus pot's slots did not take: $line"
w_required=$(required_of "$X54" "$Y" "$Z54")
echo "warped fungus required growth: $w_required (warped_fungus.json sets no grow_time, so 1200)"
[ "$w_required" = 1200 ] || fail "the warped fungus crop needs $w_required ticks, expected 1200"
w_before=$(growth_of "$X54" "$Y" "$Z54")
ctl wait 40
w_after=$(growth_of "$X54" "$Y" "$Z54")
w_delta=$((w_after - w_before))
echo "warped fungus growth over 40 ticks: $w_before -> $w_after (+$w_delta)"
[ "$w_delta" -ge 30 ] || fail "the warped fungus grew $w_delta ticks in 40, expected at least 30: is warped nylium in its soil tags?"
[ "$w_delta" -le 50 ] || fail "the warped fungus grew $w_delta ticks in 40, expected at most 50"
fungus_harvest "$X54" "$Z54" minecraft:warped_fungus
echo "warped fungus harvest: in inventory $FUNGUS_COUNT (its table's always pool)"
line=$(info "$X54" "$Y" "$Z54")
echo "after the warped fungus harvest: $line"
[ "$FUNGUS_COUNT" -eq 1 ] \
    || fail "the warped fungus harvest gave $FUNGUS_COUNT, expected exactly 1 (its table's always pool)"
[ "$(seed_of "$X54" "$Y" "$Z54")" = "minecraft:warped_fungus" ] || fail "the harvest lost the warped fungus seed: $line"

say "control: crimson fungus on stone does not grow"
ctl setblock "$X55" $((Y - 1)) "$Z55" minecraft:stone >/dev/null
place_pot "$X55" "$Y" "$Z55"
insert_slots "$X55" "$Y" "$Z55" minecraft:stone minecraft:crimson_fungus
line=$(info "$X55" "$Y" "$Z55")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:crimson_fungus" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X55" "$Y" "$Z55")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the crimson fungus grew on stone ($stone_growth), but stone is in neither soil tag"

say "netherrack soil: the botanypots:soil/nether half of the either ingredient"
ctl setblock "$X56" $((Y - 1)) "$Z56" minecraft:stone >/dev/null
place_pot "$X56" "$Y" "$Z56"
insert_slots "$X56" "$Y" "$Z56" minecraft:netherrack minecraft:crimson_fungus
line=$(info "$X56" "$Y" "$Z56")
echo "netherrack readout: $line"
echo "$line" | grep -q "soil=minecraft:netherrack seed=minecraft:crimson_fungus" \
    || fail "the netherrack pot's slots did not take: $line"
nr_required=$(required_of "$X56" "$Y" "$Z56")
echo "netherrack required growth: $nr_required (no grow_time, so 1200)"
[ "$nr_required" = 1200 ] || fail "the netherrack pot needs $nr_required ticks, expected 1200"
nr_before=$(growth_of "$X56" "$Y" "$Z56")
ctl wait 40
nr_after=$(growth_of "$X56" "$Y" "$Z56")
nr_delta=$((nr_after - nr_before))
echo "netherrack growth over 40 ticks: $nr_before -> $nr_after (+$nr_delta)"
[ "$nr_delta" -ge 30 ] || fail "the crimson fungus grew $nr_delta ticks in 40 on netherrack, expected at least 30: is netherrack in #botanypots:soil/nether?"
[ "$nr_delta" -le 50 ] || fail "the netherrack growth is $nr_delta, expected at most 50"

# The melon crop: melon.json names block minecraft:melon_stem, displays the
# melon and drops the VANILLA loot_table minecraft:blocks/melon (not the stem's
# own table), no soil (the default #botanypots:soil/dirt) and no grow_time
# (1200 default). 26.3's melon stem ages 0..=7; its own table drops only melon
# seeds, and the vanilla melon table is a rolls=1 alternatives pool: silk touch
# gives the melon block, else 3..7 melon slices (fortune raises the count, capped
# at 9) - the harvest stick carries no enchantment, so the assertion is exactly
# the table's own 3..7 range.
say "melon: the harvest rolls the vanilla melon table, not the stem's seed table"
# The pot row (z=PZ-14) sits one row behind the nether fungus pots: give it the
# same stone floor and clearance as the platform, or the click stand falls off it.
ctl command "fill $((PX-8)) 100 $((PZ-14)) $((PX+8)) 100 $((PZ-14)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-14)) $((PX+8)) 110 $((PZ-14)) minecraft:air" >/dev/null
ctl setblock "$X57" $((Y - 1)) "$Z57" minecraft:stone >/dev/null
place_pot "$X57" "$Y" "$Z57"
insert_slots "$X57" "$Y" "$Z57" minecraft:dirt minecraft:melon_seeds
line=$(info "$X57" "$Y" "$Z57")
echo "melon readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:melon_seeds" \
    || fail "the melon pot's slots did not take: $line"
required=$(required_of "$X57" "$Y" "$Z57")
echo "melon required growth: $required (its file sets no grow_time, so 1200)"
[ "$required" = 1200 ] || fail "the melon crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X57" "$Y" "$Z57")
ctl wait 40
after=$(growth_of "$X57" "$Y" "$Z57")
delta=$((after - before))
echo "melon growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the melon crop grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the melon crop grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil the dirt tag does not hold.
say "control: melon on stone does not grow"
ctl setblock "$X58" $((Y - 1)) "$Z58" minecraft:stone >/dev/null
place_pot "$X58" "$Y" "$Z58"
insert_slots "$X58" "$Y" "$Z58" minecraft:stone minecraft:melon_seeds
line=$(info "$X58" "$Y" "$Z58")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:melon_seeds" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X58" "$Y" "$Z58")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the melon crop grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/melon-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/melon-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/melon-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/melon-pot.png ($(stat -c %s "$SHOT_DIR/melon-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
MELON_COUNT=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X57" "$Y" "$Z57"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X57" "$Y" "$Z57")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
    fi
    ctl command "clear @s" >/dev/null
    ctl command "kill @e[type=minecraft:item,distance=..24]" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X57.5 101 $(($Z57 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X57" "$Y" "$Z57" >/dev/null || fail "the melon harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X57" "$Y" "$Z57")"
    n=$(count_item minecraft:melon_slice)
    g=$(dropped_item minecraft:melon_slice)
    echo "  attempt $attempt harvest: minecraft:melon_slice in inventory $n, on the ground $g"
    MELON_COUNT=$((n + g))
    if [ "$MELON_COUNT" -gt 0 ]; then break; fi
done
echo "melon harvest: $MELON_COUNT melon slice(s)"
line=$(info "$X57" "$Y" "$Z57")
echo "after the melon harvest: $line"
if [ "$SELFTEST" = crops ]; then
    # The counterfactual: without the drops override the harvest rolls the
    # stem's table, whose only entry is minecraft:melon_seeds, so no melon
    # slice can drop.
    [ "$MELON_COUNT" -eq 0 ] \
        || fail "SELFTEST: the melon pot harvested $MELON_COUNT melon slice(s), the value the inversion expected to be absent (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw melon slices"
    exit 1
fi
[ "$MELON_COUNT" -ge 3 ] && [ "$MELON_COUNT" -le 7 ] \
    || fail "the melon harvest gave $MELON_COUNT melon slice(s), expected the vanilla melon table's 3..7"
[ "$(seed_of "$X57" "$Y" "$Z57")" = "minecraft:melon_seeds" ] || fail "the harvest lost the melon seed: $line"
m_growth=$(growth_of "$X57" "$Y" "$Z57")
[ -n "$m_growth" ] && [ "$m_growth" -lt 200 ] \
    || fail "the melon pot did not reset after the harvest: $line"
[ "$(ready_of "$X57" "$Y" "$Z57")" = false ] || fail "the melon pot is still ready after the harvest: $line"

# The flower crops: twelve jar files, eleven of them the bare
# {"block":"minecraft:<flower>"} shape (the default #botanypots:soil/dirt tag,
# the seed derived from the block item, no grow_time), and the wither rose,
# whose soil is a bookshelf:either of #botanypots:soil/dirt and
# #botanypots:soil/soul_sand. 26.3's flowers have a single state, so the harvest
# state is the block. The poppy runs the full cycle; the wither rose proves both
# halves of its either soil (soul sand and dirt).
say "flower crops: the poppy grows on dirt and harvests exactly one poppy"
# The pot row (z=PZ-15) sits one row behind the melon pots: give it the same
# stone floor and clearance as the platform, or the click stand falls off it.
ctl command "fill $((PX-8)) 100 $((PZ-15)) $((PX+8)) 100 $((PZ-15)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-15)) $((PX+8)) 110 $((PZ-15)) minecraft:air" >/dev/null
ctl setblock "$X59" $((Y - 1)) "$Z59" minecraft:stone >/dev/null
place_pot "$X59" "$Y" "$Z59"
insert_slots "$X59" "$Y" "$Z59" minecraft:dirt minecraft:poppy
line=$(info "$X59" "$Y" "$Z59")
echo "poppy readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:poppy" \
    || fail "the poppy pot's slots did not take: $line"
required=$(required_of "$X59" "$Y" "$Z59")
echo "poppy required growth: $required (its file sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect the poppy to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: poppy on dirt reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the poppy crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X59" "$Y" "$Z59")
ctl wait 40
after=$(growth_of "$X59" "$Y" "$Z59")
delta=$((after - before))
echo "poppy growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the poppy crop grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the poppy crop grew $delta ticks in 40, expected at most 50"
# The control: the same crop on a soil the dirt tag does not hold.
say "control: poppy on stone does not grow"
ctl setblock "$X60" $((Y - 1)) "$Z60" minecraft:stone >/dev/null
place_pot "$X60" "$Y" "$Z60"
insert_slots "$X60" "$Y" "$Z60" minecraft:stone minecraft:poppy
line=$(info "$X60" "$Y" "$Z60")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:poppy" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X60" "$Y" "$Z60")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the poppy crop grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/flower-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/flower-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/flower-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/flower-pot.png ($(stat -c %s "$SHOT_DIR/flower-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
POPPY=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X59" "$Y" "$Z59"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X59" "$Y" "$Z59")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
    fi
    ctl command "clear @s" >/dev/null
    ctl command "kill @e[type=minecraft:item,distance=..24]" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X59.5 101 $(($Z59 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X59" "$Y" "$Z59" >/dev/null || fail "the poppy harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X59" "$Y" "$Z59")"
    n=$(count_item minecraft:poppy)
    g=$(dropped_item minecraft:poppy)
    echo "  attempt $attempt harvest: minecraft:poppy in inventory $n, on the ground $g"
    POPPY=$((n + g))
    if [ "$POPPY" -gt 0 ]; then break; fi
done
echo "poppy harvest: $POPPY poppy"
line=$(info "$X59" "$Y" "$Z59")
echo "after the poppy harvest: $line"
[ "$POPPY" = 1 ] || fail "the poppy harvest gave $POPPY poppies, expected exactly the vanilla poppy table's 1"
[ "$(seed_of "$X59" "$Y" "$Z59")" = "minecraft:poppy" ] || fail "the harvest lost the poppy seed: $line"
p_growth=$(growth_of "$X59" "$Y" "$Z59")
[ -n "$p_growth" ] && [ "$p_growth" -lt 200 ] \
    || fail "the poppy pot did not reset after the harvest: $line"
[ "$(ready_of "$X59" "$Y" "$Z59")" = false ] || fail "the poppy pot is still ready after the harvest: $line"

# The wither rose's either soil: the second half is the carried soul-sand tag,
# the first is the default dirt tag.
say "wither rose: grows on soul sand (the either soil's second half)"
ctl setblock "$X61" $((Y - 1)) "$Z61" minecraft:stone >/dev/null
place_pot "$X61" "$Y" "$Z61"
insert_slots "$X61" "$Y" "$Z61" minecraft:soul_sand minecraft:wither_rose
line=$(info "$X61" "$Y" "$Z61")
echo "wither rose on soul sand readout: $line"
echo "$line" | grep -q "soil=minecraft:soul_sand seed=minecraft:wither_rose" \
    || fail "the soul-sand wither rose pot's slots did not take: $line"
wr_required=$(required_of "$X61" "$Y" "$Z61")
echo "wither rose required growth: $wr_required (its file sets no grow_time, so 1200)"
[ "$wr_required" = 1200 ] || fail "the wither rose needs $wr_required ticks, expected 1200"
wr_before=$(growth_of "$X61" "$Y" "$Z61")
ctl wait 40
wr_after=$(growth_of "$X61" "$Y" "$Z61")
wr_delta=$((wr_after - wr_before))
echo "wither rose on soul sand growth over 40 ticks: $wr_before -> $wr_after (+$wr_delta)"
[ "$wr_delta" -ge 30 ] || fail "the wither rose grew $wr_delta ticks in 40 on soul sand, expected at least 30: is soul_sand in its either soil?"
[ "$wr_delta" -le 50 ] || fail "the wither rose growth is $wr_delta, expected at most 50"

say "wither rose: a dirt pot accepts it too (the either soil's first half)"
ctl setblock "$X62" $((Y - 1)) "$Z62" minecraft:stone >/dev/null
place_pot "$X62" "$Y" "$Z62"
insert_slots "$X62" "$Y" "$Z62" minecraft:dirt minecraft:wither_rose
line=$(info "$X62" "$Y" "$Z62")
echo "wither rose on dirt readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wither_rose" \
    || fail "the dirt wither rose pot's slots did not take: $line"
wr_dirt_before=$(growth_of "$X62" "$Y" "$Z62")
ctl wait 40
wr_dirt_after=$(growth_of "$X62" "$Y" "$Z62")
wr_dirt_delta=$((wr_dirt_after - wr_dirt_before))
echo "wither rose on dirt growth over 40 ticks: $wr_dirt_before -> $wr_dirt_after (+$wr_dirt_delta)"
[ "$wr_dirt_delta" -ge 30 ] || fail "the wither rose grew $wr_dirt_delta ticks in 40 on dirt, expected at least 30: is dirt in its either soil?"
[ "$wr_dirt_delta" -le 50 ] || fail "the wither rose dirt growth is $wr_dirt_delta, expected at most 50"

# The vine and lichen crops: cave vines (seed glow berries, the pin's block
# item), the twisting and weeping vines (nylium or the nether tag) and glow
# lichen (the moss tag, its carried table).
say "vine crops: cave vines grow on dirt and harvest one glow berry"
ctl command "fill $((PX-8)) 100 $((PZ-16)) $((PX+8)) 100 $((PZ-16)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-16)) $((PX+8)) 110 $((PZ-16)) minecraft:air" >/dev/null
ctl setblock "$X63" $((Y - 1)) "$Z63" minecraft:stone >/dev/null
place_pot "$X63" "$Y" "$Z63"
insert_slots "$X63" "$Y" "$Z63" minecraft:dirt minecraft:glow_berries
line=$(info "$X63" "$Y" "$Z63")
echo "cave vines readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:glow_berries" \
    || fail "the cave vines pot's slots did not take: $line"
required=$(required_of "$X63" "$Y" "$Z63")
echo "cave vines required growth: $required (cave_vines.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect cave vines to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: cave vines on dirt reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the cave vines crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X63" "$Y" "$Z63")
ctl wait 40
after=$(growth_of "$X63" "$Y" "$Z63")
delta=$((after - before))
echo "cave vines growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the cave vines crop grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the cave vines crop grew $delta ticks in 40, expected at most 50"
# The control: the same seed on a soil the dirt tag does not hold.
say "control: cave vines on stone do not grow"
ctl setblock "$X64" $((Y - 1)) "$Z64" minecraft:stone >/dev/null
place_pot "$X64" "$Y" "$Z64"
insert_slots "$X64" "$Y" "$Z64" minecraft:stone minecraft:glow_berries
line=$(info "$X64" "$Y" "$Z64")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:glow_berries" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X64" "$Y" "$Z64")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the cave vines crop grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/vine-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/vine-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/vine-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/vine-pot.png ($(stat -c %s "$SHOT_DIR/vine-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
CAVE=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X63" "$Y" "$Z63"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X63" "$Y" "$Z63")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
    fi
    ctl command "clear @s" >/dev/null
    ctl command "kill @e[type=minecraft:item,distance=..24]" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X63.5 101 $(($Z63 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X63" "$Y" "$Z63" >/dev/null || fail "the cave vines harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X63" "$Y" "$Z63")"
    n=$(count_item minecraft:glow_berries)
    g=$(dropped_item minecraft:glow_berries)
    echo "  attempt $attempt harvest: minecraft:glow_berries in inventory $n, on the ground $g"
    CAVE=$((n + g))
    if [ "$CAVE" -gt 0 ]; then break; fi
done
echo "cave vines harvest: $CAVE glow berry(ies)"
line=$(info "$X63" "$Y" "$Z63")
echo "after the cave vines harvest: $line"
[ "$CAVE" = 1 ] || fail "the cave vines harvest gave $CAVE glow berries, expected exactly the one the topped-up table gives"
[ "$(seed_of "$X63" "$Y" "$Z63")" = "minecraft:glow_berries" ] || fail "the harvest lost the cave vines seed: $line"
v_growth=$(growth_of "$X63" "$Y" "$Z63")
[ -n "$v_growth" ] && [ "$v_growth" -lt 200 ] \
    || fail "the cave vines pot did not reset after the harvest: $line"
[ "$(ready_of "$X63" "$Y" "$Z63")" = false ] || fail "the cave vines pot is still ready after the harvest: $line"

# The twisting vine: the either soil's first half is #minecraft:nylium, declared
# as an item tag because 26.3 ships only the block tag.
say "twisting vine: grows on crimson nylium (the nylium tag)"
ctl setblock "$X65" $((Y - 1)) "$Z65" minecraft:stone >/dev/null
place_pot "$X65" "$Y" "$Z65"
insert_slots "$X65" "$Y" "$Z65" minecraft:crimson_nylium minecraft:twisting_vines
line=$(info "$X65" "$Y" "$Z65")
echo "twisting vine readout: $line"
echo "$line" | grep -q "soil=minecraft:crimson_nylium seed=minecraft:twisting_vines" \
    || fail "the twisting vine pot's slots did not take: $line"
tw_before=$(growth_of "$X65" "$Y" "$Z65")
ctl wait 40
tw_after=$(growth_of "$X65" "$Y" "$Z65")
tw_delta=$((tw_after - tw_before))
echo "twisting vine growth over 40 ticks: $tw_before -> $tw_after (+$tw_delta)"
[ "$tw_delta" -ge 30 ] || fail "the twisting vine grew $tw_delta ticks in 40, expected at least 30: is crimson nylium in #minecraft:nylium?"
[ "$tw_delta" -le 50 ] || fail "the twisting vine growth is $tw_delta, expected at most 50"

# The weeping vine: the either soil's second half, #botanypots:soil/nether.
say "weeping vine: grows on netherrack (the nether soil tag)"
ctl setblock "$X66" $((Y - 1)) "$Z66" minecraft:stone >/dev/null
place_pot "$X66" "$Y" "$Z66"
insert_slots "$X66" "$Y" "$Z66" minecraft:netherrack minecraft:weeping_vines
line=$(info "$X66" "$Y" "$Z66")
echo "weeping vine readout: $line"
echo "$line" | grep -q "soil=minecraft:netherrack seed=minecraft:weeping_vines" \
    || fail "the weeping vine pot's slots did not take: $line"
ww_before=$(growth_of "$X66" "$Y" "$Z66")
ctl wait 40
ww_after=$(growth_of "$X66" "$Y" "$Z66")
ww_delta=$((ww_after - ww_before))
echo "weeping vine growth over 40 ticks: $ww_before -> $ww_after (+$ww_delta)"
[ "$ww_delta" -ge 30 ] || fail "the weeping vine grew $ww_delta ticks in 40, expected at least 30: is netherrack in the nether tag?"
[ "$ww_delta" -le 50 ] || fail "the weeping vine growth is $ww_delta, expected at most 50"

# The glow lichen: #botanypots:soil/moss (dirt, stone and the stone tag) and the
# jar's own carried table, so its harvest is exactly one glow lichen.
say "glow lichen: grows on dirt (the moss tag) and harvests its carried table"
ctl setblock "$X67" $((Y - 1)) "$Z67" minecraft:stone >/dev/null
place_pot "$X67" "$Y" "$Z67"
insert_slots "$X67" "$Y" "$Z67" minecraft:dirt minecraft:glow_lichen
line=$(info "$X67" "$Y" "$Z67")
echo "glow lichen readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:glow_lichen" \
    || fail "the glow lichen pot's slots did not take: $line"
gl_required=$(required_of "$X67" "$Y" "$Z67")
echo "glow lichen required growth: $gl_required (glow_lichen.json sets no grow_time, so 1200)"
[ "$gl_required" = 1200 ] || fail "the glow lichen needs $gl_required ticks, expected 1200"
gl_before=$(growth_of "$X67" "$Y" "$Z67")
ctl wait 40
gl_after=$(growth_of "$X67" "$Y" "$Z67")
gl_delta=$((gl_after - gl_before))
echo "glow lichen growth over 40 ticks: $gl_before -> $gl_after (+$gl_delta)"
[ "$gl_delta" -ge 30 ] || fail "the glow lichen grew $gl_delta ticks in 40, expected at least 30: is dirt in the moss tag?"
[ "$gl_delta" -le 50 ] || fail "the glow lichen growth is $gl_delta, expected at most 50"
GL=0
for attempt in 1 2 3; do
    bone_meal_to_ready "$X67" "$Y" "$Z67"
    ctl close >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    screen=$(ctl state | jq -r '.screen // ""')
    echo "  attempt $attempt: screen '$screen', $(info "$X67" "$Y" "$Z67")"
    if [ "$screen" != playing ]; then
        ctl close >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
    fi
    ctl command "clear @s" >/dev/null
    ctl command "kill @e[type=minecraft:item,distance=..24]" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
        || fail "cannot give the harvest stick"
    ctl select 1 >/dev/null || fail "cannot select the harvest stick"
    ctl wait 2 >/dev/null
    ctl command "tp @s $X67.5 101 $(($Z67 + 1)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$X67" "$Y" "$Z67" >/dev/null || fail "the glow lichen harvest click failed"
    ctl wait 20
    echo "  attempt $attempt: pot after the click: $(info "$X67" "$Y" "$Z67")"
    n=$(count_item minecraft:glow_lichen)
    g=$(dropped_item minecraft:glow_lichen)
    echo "  attempt $attempt harvest: minecraft:glow_lichen in inventory $n, on the ground $g"
    GL=$((n + g))
    if [ "$GL" -gt 0 ]; then break; fi
done
echo "glow lichen harvest: $GL"
line=$(info "$X67" "$Y" "$Z67")
echo "after the glow lichen harvest: $line"
[ "$GL" = 1 ] || fail "the glow lichen harvest gave $GL, expected exactly the carried table's 1"
[ "$(seed_of "$X67" "$Y" "$Z67")" = "minecraft:glow_lichen" ] || fail "the harvest lost the glow lichen seed: $line"
gl_growth=$(growth_of "$X67" "$Y" "$Z67")
[ -n "$gl_growth" ] && [ "$gl_growth" -lt 200 ] \
    || fail "the glow lichen pot did not reset after the harvest: $line"
[ "$(ready_of "$X67" "$Y" "$Z67")" = false ] || fail "the glow lichen pot is still ready after the harvest: $line"

# The grass and fern crops: short_grass and tall_grass share the jar's grass
# table, fern and large_fern the ferns table, and seagrass names the water tag
# and its own table. Each harvest is one alternative of its table, so the
# assertion counts every item the table can give.
family_harvest() { # x z seed item...
    local x=$1 z=$2 seed=$3 attempt id n g total found
    shift 3
    FAMILY_DROP=""; FAMILY_COUNT=0
    for attempt in 1 2 3; do
        bone_meal_to_ready "$x" "$Y" "$z"
        ctl close >/dev/null 2>&1 || true
        ctl wait 2 >/dev/null
        ctl command "clear @s" >/dev/null
        ctl command "kill @e[type=minecraft:item]" >/dev/null
        ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
            || fail "cannot give the harvest stick"
        ctl select 1 >/dev/null || fail "cannot select the harvest stick"
        ctl wait 2 >/dev/null
        ctl command "tp @s $x.5 101 $(($z + 1)).5" >/dev/null
        ctl wait 4 >/dev/null
        ctl interact "$x" "$Y" "$z" >/dev/null || fail "the $seed harvest click failed"
        ctl wait 20
        echo "  attempt $attempt: pot after the click: $(info "$x" "$Y" "$z")"
        total=0; found=""
        for id in "$@"; do
            n=$(count_item "$id"); g=$(dropped_item "$id")
            if [ $((n + g)) -gt 0 ]; then
                found="$found $id"; total=$((total + n + g))
            fi
        done
        echo "  attempt $attempt harvest:$found x$total"
        FAMILY_DROP=$found; FAMILY_COUNT=$total
        if [ "$total" -ge 1 ]; then break; fi
    done
}

say "grass family: short grass grows on dirt and harvests the carried grass table"
# The pot row sits at the platform's x edge (PX+8 for the seagrass pot) and one
# row behind the vine pots, so give it a floor margin on both axes: an item
# popped at a pot on the edge must not be able to leave the platform.
ctl command "fill $((PX-8)) 100 $((PZ-18)) $((PX+10)) 100 $((PZ-17)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-18)) $((PX+10)) 110 $((PZ-17)) minecraft:air" >/dev/null
ctl setblock "$X68" $((Y - 1)) "$Z68" minecraft:stone >/dev/null
place_pot "$X68" "$Y" "$Z68"
insert_slots "$X68" "$Y" "$Z68" minecraft:dirt minecraft:short_grass
line=$(info "$X68" "$Y" "$Z68")
echo "short grass readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:short_grass" \
    || fail "the short grass pot's slots did not take: $line"
required=$(required_of "$X68" "$Y" "$Z68")
echo "short grass required growth: $required (short_grass.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect short grass to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: short grass on dirt reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the short grass crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X68" "$Y" "$Z68")
ctl wait 40
after=$(growth_of "$X68" "$Y" "$Z68")
delta=$((after - before))
echo "short grass growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the short grass crop grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the short grass crop grew $delta ticks in 40, expected at most 50"
# The control: the same seed on a soil the dirt tag does not hold.
say "control: short grass on stone does not grow"
ctl setblock "$X69" $((Y - 1)) "$Z69" minecraft:stone >/dev/null
place_pot "$X69" "$Y" "$Z69"
insert_slots "$X69" "$Y" "$Z69" minecraft:stone minecraft:short_grass
line=$(info "$X69" "$Y" "$Z69")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:short_grass" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X69" "$Y" "$Z69")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the short grass crop grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/grass-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/grass-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/grass-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/grass-pot.png ($(stat -c %s "$SHOT_DIR/grass-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
family_harvest "$X68" "$Z68" minecraft:short_grass minecraft:short_grass minecraft:tall_grass minecraft:wheat_seeds
echo "short grass harvest:$FAMILY_DROP x$FAMILY_COUNT (the carried grass table's alternatives)"
[ "$FAMILY_COUNT" = 1 ] || fail "the short grass harvest gave $FAMILY_COUNT items, expected exactly 1 (the table's rolls=1 pool)"
line=$(info "$X68" "$Y" "$Z68")
echo "after the short grass harvest: $line"
[ "$(seed_of "$X68" "$Y" "$Z68")" = "minecraft:short_grass" ] || fail "the harvest lost the short grass seed: $line"
g_growth=$(growth_of "$X68" "$Y" "$Z68")
[ -n "$g_growth" ] && [ "$g_growth" -lt 200 ] \
    || fail "the short grass pot did not reset after the harvest: $line"
[ "$(ready_of "$X68" "$Y" "$Z68")" = false ] || fail "the short grass pot is still ready after the harvest: $line"

say "fern: grows on dirt and harvests the carried ferns table"
ctl setblock "$X70" $((Y - 1)) "$Z70" minecraft:stone >/dev/null
place_pot "$X70" "$Y" "$Z70"
insert_slots "$X70" "$Y" "$Z70" minecraft:dirt minecraft:fern
line=$(info "$X70" "$Y" "$Z70")
echo "fern readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:fern" \
    || fail "the fern pot's slots did not take: $line"
fern_required=$(required_of "$X70" "$Y" "$Z70")
echo "fern required growth: $fern_required (fern.json sets no grow_time, so 1200)"
[ "$fern_required" = 1200 ] || fail "the fern crop needs $fern_required ticks, expected 1200"
f_before=$(growth_of "$X70" "$Y" "$Z70")
ctl wait 40
f_after=$(growth_of "$X70" "$Y" "$Z70")
f_delta=$((f_after - f_before))
echo "fern growth over 40 ticks: $f_before -> $f_after (+$f_delta)"
[ "$f_delta" -ge 30 ] || fail "the fern grew $f_delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$f_delta" -le 50 ] || fail "the fern grew $f_delta ticks in 40, expected at most 50"
family_harvest "$X70" "$Z70" minecraft:fern minecraft:fern minecraft:large_fern minecraft:wheat_seeds
echo "fern harvest:$FAMILY_DROP x$FAMILY_COUNT (the carried ferns table's alternatives)"
[ "$FAMILY_COUNT" = 1 ] || fail "the fern harvest gave $FAMILY_COUNT items, expected exactly 1 (the table's rolls=1 pool)"
line=$(info "$X70" "$Y" "$Z70")
echo "after the fern harvest: $line"
[ "$(seed_of "$X70" "$Y" "$Z70")" = "minecraft:fern" ] || fail "the harvest lost the fern seed: $line"
f_growth=$(growth_of "$X70" "$Y" "$Z70")
[ -n "$f_growth" ] && [ "$f_growth" -lt 200 ] \
    || fail "the fern pot did not reset after the harvest: $line"
[ "$(ready_of "$X70" "$Y" "$Z70")" = false ] || fail "the fern pot is still ready after the harvest: $line"

say "seagrass: grows on a water-bucket soil and harvests its carried table"
# Probe: the same /loot the harvest rolls, so a table that does not resolve
# names itself here instead of showing up as an empty harvest.
ctl command "clear @s" >/dev/null
ctl command "loot give @s loot botanypots:botanypots/minecraft/crop/seagrass" || true
ctl wait 2
echo "seagrass table probe: inventory counts $(ctl inventory | jq -c '.counts')"
ctl command "clear @s" >/dev/null
ctl setblock "$X71" $((Y - 1)) "$Z71" minecraft:stone >/dev/null
place_pot "$X71" "$Y" "$Z71"
insert_slots "$X71" "$Y" "$Z71" minecraft:water_bucket minecraft:seagrass
line=$(info "$X71" "$Y" "$Z71")
echo "seagrass readout: $line"
echo "$line" | grep -q "soil=minecraft:water_bucket seed=minecraft:seagrass" \
    || fail "the seagrass pot's slots did not take: $line"
sg_required=$(required_of "$X71" "$Y" "$Z71")
echo "seagrass required growth: $sg_required (seagrass.json sets no grow_time, so 1200)"
[ "$sg_required" = 1200 ] || fail "the seagrass crop needs $sg_required ticks, expected 1200"
sg_before=$(growth_of "$X71" "$Y" "$Z71")
ctl wait 40
sg_after=$(growth_of "$X71" "$Y" "$Z71")
sg_delta=$((sg_after - sg_before))
echo "seagrass growth over 40 ticks: $sg_before -> $sg_after (+$sg_delta)"
[ "$sg_delta" -ge 30 ] || fail "the seagrass grew $sg_delta ticks in 40, expected at least 30: is water_bucket in the water tag?"
[ "$sg_delta" -le 50 ] || fail "the seagrass grew $sg_delta ticks in 40, expected at most 50"
family_harvest "$X71" "$Z71" minecraft:seagrass minecraft:seagrass
echo "seagrass harvest probe: every item entity within 24 blocks: $(ctl entities 24 item | jq -c '.entities')"
echo "seagrass harvest:$FAMILY_DROP x$FAMILY_COUNT (its carried table's one seagrass)"
[ "$FAMILY_COUNT" = 1 ] || fail "the seagrass harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X71" "$Y" "$Z71")
echo "after the seagrass harvest: $line"
[ "$(seed_of "$X71" "$Y" "$Z71")" = "minecraft:seagrass" ] || fail "the harvest lost the seagrass seed: $line"
sg_growth=$(growth_of "$X71" "$Y" "$Z71")
[ -n "$sg_growth" ] && [ "$sg_growth" -lt 200 ] \
    || fail "the seagrass pot did not reset after the harvest: $line"
[ "$(ready_of "$X71" "$Y" "$Z71")" = false ] || fail "the seagrass pot is still ready after the harvest: $line"

# The tall flowers and the azalea pair: bare block rows (the seed is the block
# item, the default dirt tag, no carried table), so each harvest rolls the
# block's own table. The tall flowers' entry is gated on half=lower, which the
# SDK's roll cannot pass: the pot tops it up with the produce.
say "tall flowers: lilac grows on dirt and harvests the lilac table"
ctl command "fill $((PX-8)) 100 $((PZ-18)) $((PX+10)) 100 $((PZ-18)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-18)) $((PX+10)) 110 $((PZ-18)) minecraft:air" >/dev/null
ctl setblock "$X72" $((Y - 1)) "$Z72" minecraft:stone >/dev/null
place_pot "$X72" "$Y" "$Z72"
insert_slots "$X72" "$Y" "$Z72" minecraft:dirt minecraft:lilac
line=$(info "$X72" "$Y" "$Z72")
echo "lilac readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:lilac" \
    || fail "the lilac pot's slots did not take: $line"
required=$(required_of "$X72" "$Y" "$Z72")
echo "lilac required growth: $required (lilac.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect lilac to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: lilac on dirt reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the lilac crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X72" "$Y" "$Z72")
ctl wait 40
after=$(growth_of "$X72" "$Y" "$Z72")
delta=$((after - before))
echo "lilac growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the lilac crop grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the lilac crop grew $delta ticks in 40, expected at most 50"
say "control: lilac on stone does not grow"
ctl setblock "$X73" $((Y - 1)) "$Z73" minecraft:stone >/dev/null
place_pot "$X73" "$Y" "$Z73"
insert_slots "$X73" "$Y" "$Z73" minecraft:stone minecraft:lilac
line=$(info "$X73" "$Y" "$Z73")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:lilac" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X73" "$Y" "$Z73")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the lilac crop grew on stone ($stone_growth), but stone is not in the dirt tag"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/tall-flower-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/tall-flower-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/tall-flower-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/tall-flower-pot.png ($(stat -c %s "$SHOT_DIR/tall-flower-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
family_harvest "$X72" "$Z72" minecraft:lilac minecraft:lilac
echo "lilac harvest:$FAMILY_DROP x$FAMILY_COUNT (the lilac table's half=lower entry, topped up)"
[ "$FAMILY_COUNT" = 1 ] || fail "the lilac harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X72" "$Y" "$Z72")
echo "after the lilac harvest: $line"
[ "$(seed_of "$X72" "$Y" "$Z72")" = "minecraft:lilac" ] || fail "the harvest lost the lilac seed: $line"
l_growth=$(growth_of "$X72" "$Y" "$Z72")
[ -n "$l_growth" ] && [ "$l_growth" -lt 200 ] \
    || fail "the lilac pot did not reset after the harvest: $line"
[ "$(ready_of "$X72" "$Y" "$Z72")" = false ] || fail "the lilac pot is still ready after the harvest: $line"

say "azalea pair: azalea and flowering azalea grow on dirt and harvest their block tables"
for spec in "$X74:$Z74:minecraft:azalea" "$X75:$Z75:minecraft:flowering_azalea"; do
    ax=${spec%%:*}; rest=${spec#*:}; potz=${rest%%:*}; aseed=${rest#*:}
    ctl setblock "$ax" $((Y - 1)) "$potz" minecraft:stone >/dev/null
    place_pot "$ax" "$Y" "$potz"
    insert_slots "$ax" "$Y" "$potz" minecraft:dirt "$aseed"
    line=$(info "$ax" "$Y" "$potz")
    echo "$aseed readout: $line"
    echo "$line" | grep -q "soil=minecraft:dirt seed=$aseed" \
        || fail "the $aseed pot's slots did not take: $line"
    a_required=$(required_of "$ax" "$Y" "$potz")
    echo "$aseed required growth: $a_required (its file sets no grow_time, so 1200)"
    [ "$a_required" = 1200 ] || fail "the $aseed crop needs $a_required ticks, expected 1200"
    a_before=$(growth_of "$ax" "$Y" "$potz")
    ctl wait 40
    a_after=$(growth_of "$ax" "$Y" "$potz")
    a_delta=$((a_after - a_before))
    echo "$aseed growth over 40 ticks: $a_before -> $a_after (+$a_delta)"
    [ "$a_delta" -ge 30 ] || fail "the $aseed crop grew $a_delta ticks in 40, expected at least 30: is dirt in its soil tag?"
    [ "$a_delta" -le 50 ] || fail "the $aseed crop grew $a_delta ticks in 40, expected at most 50"
done
family_harvest "$X74" "$Z74" minecraft:azalea minecraft:azalea
echo "azalea harvest:$FAMILY_DROP x$FAMILY_COUNT (the azalea block table's one azalea)"
[ "$FAMILY_COUNT" = 1 ] || fail "the azalea harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X74" "$Y" "$Z74")
echo "after the azalea harvest: $line"
[ "$(seed_of "$X74" "$Y" "$Z74")" = "minecraft:azalea" ] || fail "the harvest lost the azalea seed: $line"
az_growth=$(growth_of "$X74" "$Y" "$Z74")
[ -n "$az_growth" ] && [ "$az_growth" -lt 200 ] \
    || fail "the azalea pot did not reset after the harvest: $line"
family_harvest "$X75" "$Z75" minecraft:flowering_azalea minecraft:flowering_azalea
echo "flowering azalea harvest:$FAMILY_DROP x$FAMILY_COUNT (its block table's one flowering azalea)"
[ "$FAMILY_COUNT" = 1 ] || fail "the flowering azalea harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X75" "$Y" "$Z75")
echo "after the flowering azalea harvest: $line"
[ "$(seed_of "$X75" "$Y" "$Z75")" = "minecraft:flowering_azalea" ] || fail "the harvest lost the flowering azalea seed: $line"


# The coral family: ten crop files (five colours, each a block and a fan) on
# #botanypots:soil/water, each naming its colour's carried table. The block pot
# proves the water tag and the carried table's rolls=1 pool; the fan pot proves
# the fan's own crop entry (its file names the same table as its block's).
say "coral: grows on the water soil tag and harvests its carried table"
# The pot row (z=PZ-11) sits one row behind the sculk pots: give it the same
# stone floor and clearance as the platform, or the click stand falls off it.
ctl command "fill $((PX-8)) 100 $((PZ-11)) $((PX+8)) 100 $((PZ-11)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-11)) $((PX+8)) 110 $((PZ-11)) minecraft:air" >/dev/null
ctl setblock "$X47" $((Y - 1)) "$Z47" minecraft:stone >/dev/null
place_pot "$X47" "$Y" "$Z47"
insert_slots "$X47" "$Y" "$Z47" minecraft:water_bucket minecraft:fire_coral
line=$(info "$X47" "$Y" "$Z47")
echo "coral readout: $line"
echo "$line" | grep -q "soil=minecraft:water_bucket seed=minecraft:fire_coral" \
    || fail "the fire coral pot's slots did not take: $line"
required=$(required_of "$X47" "$Y" "$Z47")
echo "coral required growth: $required (fire_coral.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect fire coral to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: fire coral on a water bucket reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the fire coral crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X47" "$Y" "$Z47")
ctl wait 40
after=$(growth_of "$X47" "$Y" "$Z47")
delta=$((after - before))
echo "fire coral growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the fire coral grew $delta ticks in 40, expected at least 30: is water_bucket in its soil tag?"
[ "$delta" -le 50 ] || fail "the fire coral grew $delta ticks in 40, expected at most 50"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/coral-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/coral-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/coral-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/coral-pot.png ($(stat -c %s "$SHOT_DIR/coral-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
# The carried table is one rolls=1 pool of three unweighted entries (the coral,
# its fan and its block), so a harvest yields exactly one of them. Items are
# cleared first so a previous pot's drop cannot leak into the count.
coral_harvest() { # x z seed
    local x=$1 z=$2 seed=$3 attempt id n g total found
    CORAL_DROP=""; CORAL_COUNT=0
    for attempt in 1 2 3; do
        bone_meal_to_ready "$x" "$Y" "$z"
        ctl close >/dev/null 2>&1 || true
        ctl wait 2 >/dev/null
        ctl command "clear @s" >/dev/null
        ctl command "kill @e[type=minecraft:item]" >/dev/null
        ctl command "item replace entity @s hotbar.0 with minecraft:stick" >/dev/null \
            || fail "cannot give the harvest stick"
        ctl select 1 >/dev/null || fail "cannot select the harvest stick"
        ctl wait 2 >/dev/null
        ctl command "tp @s $x.5 101 $(($z + 1)).5" >/dev/null
        ctl wait 4 >/dev/null
        ctl interact "$x" "$Y" "$z" >/dev/null || fail "the $seed harvest click failed"
        ctl wait 20
        echo "  attempt $attempt: pot after the click: $(info "$x" "$Y" "$z")"
        total=0; found=""
        for id in minecraft:fire_coral minecraft:fire_coral_fan minecraft:fire_coral_block; do
            n=$(count_item "$id"); g=$(dropped_item "$id")
            if [ $((n + g)) -gt 0 ]; then
                found="$id"; total=$((total + n + g))
            fi
        done
        echo "  attempt $attempt harvest: $found x$total"
        CORAL_DROP=$found; CORAL_COUNT=$total
        if [ "$total" -ge 1 ]; then break; fi
    done
}
coral_harvest "$X47" "$Z47" minecraft:fire_coral
echo "fire coral harvest: $CORAL_DROP x$CORAL_COUNT (the carried fire_coral table's always-drop pool)"
[ -n "$CORAL_DROP" ] || fail "the fire coral harvest gave none of the three carried-table entries"
[ "$CORAL_COUNT" = 1 ] || fail "the fire coral harvest gave $CORAL_COUNT items, expected exactly 1 (the table's rolls=1 pool)"
line=$(info "$X47" "$Y" "$Z47")
echo "after the fire coral harvest: $line"
[ "$(seed_of "$X47" "$Y" "$Z47")" = "minecraft:fire_coral" ] || fail "the harvest lost the fire coral seed: $line"
coral_growth=$(growth_of "$X47" "$Y" "$Z47")
[ -n "$coral_growth" ] && [ "$coral_growth" -lt 200 ] \
    || fail "the fire coral pot did not reset after the harvest: $line"
[ "$(ready_of "$X47" "$Y" "$Z47")" = false ] || fail "the fire coral pot is still ready after the harvest: $line"

say "coral fan: the fan's own crop entry, on the same water tag"
ctl setblock "$X48" $((Y - 1)) "$Z48" minecraft:stone >/dev/null
place_pot "$X48" "$Y" "$Z48"
insert_slots "$X48" "$Y" "$Z48" minecraft:water_bucket minecraft:fire_coral_fan
line=$(info "$X48" "$Y" "$Z48")
echo "coral fan readout: $line"
echo "$line" | grep -q "soil=minecraft:water_bucket seed=minecraft:fire_coral_fan" \
    || fail "the fire coral fan pot's slots did not take: $line"
fan_required=$(required_of "$X48" "$Y" "$Z48")
echo "coral fan required growth: $fan_required (fire_coral_fan.json sets no grow_time, so 1200)"
[ "$fan_required" = 1200 ] || fail "the fire coral fan needs $fan_required ticks, expected 1200"
coral_harvest "$X48" "$Z48" minecraft:fire_coral_fan
echo "fire coral fan harvest: $CORAL_DROP x$CORAL_COUNT (the fan's file names the fire_coral table)"
[ -n "$CORAL_DROP" ] || fail "the fire coral fan harvest gave none of the three carried-table entries"
[ "$CORAL_COUNT" = 1 ] || fail "the fire coral fan harvest gave $CORAL_COUNT items, expected exactly 1"
line=$(info "$X48" "$Y" "$Z48")
echo "after the fire coral fan harvest: $line"
[ "$(seed_of "$X48" "$Y" "$Z48")" = "minecraft:fire_coral_fan" ] || fail "the harvest lost the fire coral fan seed: $line"

say "control: fire coral on stone does not grow"
ctl setblock "$X49" $((Y - 1)) "$Z49" minecraft:stone >/dev/null
place_pot "$X49" "$Y" "$Z49"
insert_slots "$X49" "$Y" "$Z49" minecraft:stone minecraft:fire_coral
line=$(info "$X49" "$Y" "$Z49")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:fire_coral" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X49" "$Y" "$Z49")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the fire coral grew on stone ($stone_growth), but stone is not in the water soil tag"

say "waxed pot: a planted crop never grows and bone meal does nothing"
place_pot "$X9" "$Y" "$Z9" "$WAXED"
insert_slots "$X9" "$Y" "$Z9" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X9" "$Y" "$Z9")
echo "waxed readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the waxed pot's slots did not take: $line"
ctl wait 200
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
basic_growth=$(growth_of "$X1" "$Y" "$Z1")
echo "waxed growth after 200 ticks: $waxed_growth (basic control beside it: $basic_growth)"
[ -n "$basic_growth" ] && [ "$basic_growth" -gt 0 ] \
    || fail "the basic-pot control did not grow beside the waxed pot ($basic_growth), so the frozen waxed read proves nothing"
if [ "$SELFTEST" = 1 ]; then
    [ "$waxed_growth" != 0 ] \
        || fail "SELFTEST: the waxed pot stayed at growth 0 (the check is alive) (selftest, must fail)"
else
    [ "$waxed_growth" = 0 ] || fail "a waxed pot grew to $waxed_growth; its tick must do nothing"
fi
stand_near "$X9" "$Z9"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
    || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
ctl wait 2 >/dev/null
ctl interact "$X9" "$Y" "$Z9" >/dev/null || fail "the waxed pot click failed"
ctl close >/dev/null 2>&1 || true
ctl wait 25
[ "$(growth_of "$X9" "$Y" "$Z9")" = 0 ] \
    || fail "bone meal fertilised a waxed pot (growth $(growth_of "$X9" "$Y" "$Z9"))"

say "coloured pot: white terracotta places, joins the tag and grows on its own tick"
ctl setblock "$X10" $((Y - 1)) "$Z10" minecraft:stone >/dev/null
place_pot "$X10" "$Y" "$Z10" "$WHITE"
echo "placed: $(ctl block "$X10" "$Y" "$Z10" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X10 $Y $Z10 #botanypots:botany_pots run say TAG_WHITE" >/dev/null
ctl wait 6 >/dev/null
white_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "white pot tag replies: $(printf '%s' "$white_tags" | tr '\n' ' ')"
printf '%s' "$white_tags" | grep -q "TAG_WHITE" \
    || fail "the white pot is not in #botanypots:botany_pots"
insert_slots "$X10" "$Y" "$Z10" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X10" "$Y" "$Z10")
echo "coloured readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the coloured pot's slots did not take: $line"
before=$(growth_of "$X10" "$Y" "$Z10")
ctl wait 40
after=$(growth_of "$X10" "$Y" "$Z10")
delta=$((after - before))
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "coloured growth over 40 ticks: $before -> $after (+$delta); waxed control beside it: $waxed_growth"
# The differential: the waxed pot in the same world and window stays frozen,
# so a coloured pot that behaved waxed would read a delta of 0 and fail here.
[ "$delta" -ge 30 ] || fail "the coloured pot grew $delta ticks in 40, expected at least 30"
[ "$delta" -le 50 ] || fail "the coloured pot grew $delta ticks in 40, expected at most 50"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the coloured pot"
# A frame of the planted coloured pot, inside this same default leg. Hosted
# runs export it as e2e-shots-<runid>; read-open after the mirror, then the
# PNGs are deleted locally. A harness with no SHOT_DIR (a local run) skips it.
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/coloured-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/coloured-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/coloured-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/coloured-pot.png ($(stat -c %s "$SHOT_DIR/coloured-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_terracotta_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown coloured botanypots id succeeded"
fi
ctl setblock "$X10" "$Y" $((Z10 + 2)) botanypots:white_terracotta_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X10" "$Y" $((Z10 + 2)) | jq -r '.block // ""')
echo "unknown coloured id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown coloured block id became $unknown"

say "glazed pot: white glazed terracotta places, joins the tag and grows on its own tick"
ctl setblock "$X11" $((Y - 1)) "$Z11" minecraft:stone >/dev/null
place_pot "$X11" "$Y" "$Z11" "$WHITE_GLAZED"
echo "placed: $(ctl block "$X11" "$Y" "$Z11" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X11 $Y $Z11 #botanypots:botany_pots run say TAG_GLAZED" >/dev/null
ctl wait 6 >/dev/null
glazed_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "glazed pot tag replies: $(printf '%s' "$glazed_tags" | tr '\n' ' ')"
printf '%s' "$glazed_tags" | grep -q "TAG_GLAZED" \
    || fail "the glazed pot is not in #botanypots:botany_pots"
insert_slots "$X11" "$Y" "$Z11" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X11" "$Y" "$Z11")
echo "glazed readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the glazed pot's slots did not take: $line"
before=$(growth_of "$X11" "$Y" "$Z11")
ctl wait 40
after=$(growth_of "$X11" "$Y" "$Z11")
delta=$((after - before))
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "glazed growth over 40 ticks: $before -> $after (+$delta); waxed control beside it: $waxed_growth"
# The differential: the waxed pot in the same world and window stays frozen,
# so a glazed pot that behaved waxed would read a delta of 0 and fail here.
[ "$delta" -ge 30 ] || fail "the glazed pot grew $delta ticks in 40, expected at least 30"
[ "$delta" -le 50 ] || fail "the glazed pot grew $delta ticks in 40, expected at most 50"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the glazed pot"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/glazed-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/glazed-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/glazed-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/glazed-pot.png ($(stat -c %s "$SHOT_DIR/glazed-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_glazed_terracotta_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown glazed botanypots id succeeded"
fi
ctl setblock "$X11" "$Y" $((Z11 + 2)) botanypots:white_glazed_terracotta_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X11" "$Y" $((Z11 + 2)) | jq -r '.block // ""')
echo "unknown glazed id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown glazed block id became $unknown"

say "concrete pot: white concrete places, joins the tag and grows on its own tick"
ctl setblock "$X12" $((Y - 1)) "$Z12" minecraft:stone >/dev/null
place_pot "$X12" "$Y" "$Z12" "$WHITE_CONCRETE"
echo "placed: $(ctl block "$X12" "$Y" "$Z12" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X12 $Y $Z12 #botanypots:botany_pots run say TAG_CONCRETE" >/dev/null
ctl wait 6 >/dev/null
concrete_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "concrete pot tag replies: $(printf '%s' "$concrete_tags" | tr '\n' ' ')"
printf '%s' "$concrete_tags" | grep -q "TAG_CONCRETE" \
    || fail "the concrete pot is not in #botanypots:botany_pots"
insert_slots "$X12" "$Y" "$Z12" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X12" "$Y" "$Z12")
echo "concrete readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the concrete pot's slots did not take: $line"
before=$(growth_of "$X12" "$Y" "$Z12")
ctl wait 40
after=$(growth_of "$X12" "$Y" "$Z12")
delta=$((after - before))
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "concrete growth over 40 ticks: $before -> $after (+$delta); waxed control beside it: $waxed_growth"
# The differential: the waxed pot in the same world and window stays frozen,
# so a concrete pot that behaved waxed would read a delta of 0 and fail here.
[ "$delta" -ge 30 ] || fail "the concrete pot grew $delta ticks in 40, expected at least 30"
[ "$delta" -le 50 ] || fail "the concrete pot grew $delta ticks in 40, expected at most 50"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the concrete pot"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/concrete-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/concrete-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/concrete-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/concrete-pot.png ($(stat -c %s "$SHOT_DIR/concrete-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_concrete_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown concrete botanypots id succeeded"
fi
ctl setblock "$X12" "$Y" $((Z12 + 2)) botanypots:white_concrete_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X12" "$Y" $((Z12 + 2)) | jq -r '.block // ""')
echo "unknown concrete id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown concrete block id became $unknown"

say "glazed hopper pot: white glazed hopper places, joins the tag, opens fifteen slots and harvests itself into storage"
ctl setblock "$X13" $((Y - 1)) "$Z13" minecraft:stone >/dev/null
place_hopper "$X13" "$Y" "$Z13" "$WHITE_GLAZED_HOPPER"
echo "placed: $(ctl block "$X13" "$Y" "$Z13" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X13 $Y $Z13 #botanypots:botany_pots run say TAG_GLAZED_HOPPER" >/dev/null
ctl wait 6 >/dev/null
glazed_hopper_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "glazed hopper pot tag replies: $(printf '%s' "$glazed_hopper_tags" | tr '\n' ' ')"
printf '%s' "$glazed_hopper_tags" | grep -q "TAG_GLAZED_HOPPER" \
    || fail "the glazed hopper pot is not in #botanypots:botany_pots"
open_menu "$X13" "$Y" "$Z13" 15
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
insert_slots "$X13" "$Y" "$Z13" minecraft:dirt minecraft:wheat_seeds 15
line=$(info "$X13" "$Y" "$Z13")
echo "glazed hopper readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the glazed hopper pot's slots did not take: $line"
bone_meal_to_cap "$X13" "$Y" "$Z13"
ctl wait 40 >/dev/null
glazed_stored=$(pot_storage_count "$X13" "$Y" "$Z13" minecraft:wheat)
line=$(info "$X13" "$Y" "$Z13")
echo "glazed hopper after the self-harvest: storage wheat $glazed_stored; $line"
# The hopper behaviour on the glazed family: no click, the ripened crop lands
# in the twelve storage slots. The waxed pot planted earlier is the differential
# (it never grows, so a glazed hopper that behaved waxed would store nothing).
[ "$glazed_stored" -ge 1 ] || fail "the glazed hopper pot harvested nothing into its storage without a click: $line"
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "glazed hopper storage: $glazed_stored wheat; waxed control beside it: growth $waxed_growth"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the glazed hopper pot"
ctl setblock "$X13" $((Y - 1)) "$Z13" minecraft:chest >/dev/null || fail "cannot place the chest below the glazed hopper"
ctl wait 20 >/dev/null
glazed_export=$(chest_items "$X13" $((Y - 1)) "$Z13")
echo "glazed hopper export: the chest below reads: ${glazed_export:-nothing}"
printf '%s' "$glazed_export" | grep -Eq 'id: ?"minecraft:wheat"' \
    || fail "the chest below the glazed hopper pot holds no wheat: '${glazed_export:-none}'"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/glazed-hopper-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/glazed-hopper-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/glazed-hopper-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/glazed-hopper-pot.png ($(stat -c %s "$SHOT_DIR/glazed-hopper-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_glazed_terracotta_hopper_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown glazed hopper botanypots id succeeded"
fi
ctl setblock "$X13" "$Y" $((Z13 + 2)) botanypots:white_glazed_terracotta_hopper_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X13" "$Y" $((Z13 + 2)) | jq -r '.block // ""')
echo "unknown glazed hopper id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown glazed hopper block id became $unknown"

say "concrete hopper pot: white concrete hopper places, joins the tag, opens fifteen slots and harvests itself into storage"
ctl setblock "$X14" $((Y - 1)) "$Z14" minecraft:stone >/dev/null
place_hopper "$X14" "$Y" "$Z14" "$WHITE_CONCRETE_HOPPER"
echo "placed: $(ctl block "$X14" "$Y" "$Z14" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X14 $Y $Z14 #botanypots:botany_pots run say TAG_CONCRETE_HOPPER" >/dev/null
ctl wait 6 >/dev/null
concrete_hopper_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "concrete hopper pot tag replies: $(printf '%s' "$concrete_hopper_tags" | tr '\n' ' ')"
printf '%s' "$concrete_hopper_tags" | grep -q "TAG_CONCRETE_HOPPER" \
    || fail "the concrete hopper pot is not in #botanypots:botany_pots"
open_menu "$X14" "$Y" "$Z14" 15
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
insert_slots "$X14" "$Y" "$Z14" minecraft:dirt minecraft:wheat_seeds 15
line=$(info "$X14" "$Y" "$Z14")
echo "concrete hopper readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the concrete hopper pot's slots did not take: $line"
bone_meal_to_cap "$X14" "$Y" "$Z14"
ctl wait 40 >/dev/null
concrete_stored=$(pot_storage_count "$X14" "$Y" "$Z14" minecraft:wheat)
line=$(info "$X14" "$Y" "$Z14")
echo "concrete hopper after the self-harvest: storage wheat $concrete_stored; $line"
# The hopper behaviour on the concrete family: no click, the ripened crop lands
# in the twelve storage slots. The waxed pot planted earlier is the differential
# (it never grows, so a concrete hopper that behaved waxed would store nothing).
[ "$concrete_stored" -ge 1 ] || fail "the concrete hopper pot harvested nothing into its storage without a click: $line"
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "concrete hopper storage: $concrete_stored wheat; waxed control beside it: growth $waxed_growth"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the concrete hopper pot"
ctl setblock "$X14" $((Y - 1)) "$Z14" minecraft:chest >/dev/null || fail "cannot place the chest below the concrete hopper"
ctl wait 20 >/dev/null
concrete_export=$(chest_items "$X14" $((Y - 1)) "$Z14")
echo "concrete hopper export: the chest below reads: ${concrete_export:-nothing}"
printf '%s' "$concrete_export" | grep -Eq 'id: ?"minecraft:wheat"' \
    || fail "the chest below the concrete hopper pot holds no wheat: '${concrete_export:-none}'"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/concrete-hopper-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/concrete-hopper-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/concrete-hopper-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/concrete-hopper-pot.png ($(stat -c %s "$SHOT_DIR/concrete-hopper-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_concrete_hopper_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown concrete hopper botanypots id succeeded"
fi
ctl setblock "$X14" "$Y" $((Z14 + 2)) botanypots:white_concrete_hopper_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X14" "$Y" $((Z14 + 2)) | jq -r '.block // ""')
echo "unknown concrete hopper id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown concrete hopper block id became $unknown"

say "concrete waxed pot: white concrete waxed places, joins the tag, never grows and takes no bone meal"
ctl setblock "$X15" $((Y - 1)) "$Z15" minecraft:stone >/dev/null
place_pot "$X15" "$Y" "$Z15" "$WHITE_CONCRETE_WAXED"
echo "placed: $(ctl block "$X15" "$Y" "$Z15" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X15 $Y $Z15 #botanypots:botany_pots run say TAG_CONCRETE_WAXED" >/dev/null
ctl wait 6 >/dev/null
concrete_waxed_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "concrete waxed pot tag replies: $(printf '%s' "$concrete_waxed_tags" | tr '\n' ' ')"
printf '%s' "$concrete_waxed_tags" | grep -q "TAG_CONCRETE_WAXED" \
    || fail "the concrete waxed pot is not in #botanypots:botany_pots"
insert_slots "$X15" "$Y" "$Z15" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X15" "$Y" "$Z15")
echo "concrete waxed readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the concrete waxed pot's slots did not take: $line"
ctl wait 200
concrete_waxed_growth=$(growth_of "$X15" "$Y" "$Z15")
basic_growth=$(growth_of "$X1" "$Y" "$Z1")
echo "concrete waxed growth after 200 ticks: $concrete_waxed_growth (basic control beside it: $basic_growth)"
[ -n "$basic_growth" ] && [ "$basic_growth" -gt 0 ] \
    || fail "the basic-pot control did not grow beside the concrete waxed pot ($basic_growth), so the frozen waxed read proves nothing"
[ "$concrete_waxed_growth" = 0 ] || fail "a concrete waxed pot grew to $concrete_waxed_growth; its tick must do nothing"
stand_near "$X15" "$Z15"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
    || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
ctl wait 2 >/dev/null
ctl interact "$X15" "$Y" "$Z15" >/dev/null || fail "the concrete waxed pot click failed"
ctl close >/dev/null 2>&1 || true
ctl wait 25
[ "$(growth_of "$X15" "$Y" "$Z15")" = 0 ] \
    || fail "bone meal fertilised a concrete waxed pot (growth $(growth_of "$X15" "$Y" "$Z15"))"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/concrete-waxed-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/concrete-waxed-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/concrete-waxed-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/concrete-waxed-pot.png ($(stat -c %s "$SHOT_DIR/concrete-waxed-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_concrete_not_waxed_botany_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown concrete waxed botanypots id succeeded"
fi
ctl setblock "$X15" "$Y" $((Z15 + 2)) botanypots:white_concrete_not_waxed_botany_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X15" "$Y" $((Z15 + 2)) | jq -r '.block // ""')
echo "unknown concrete waxed id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown concrete waxed block id became $unknown"

say "coloured hopper pot: white terracotta hopper places, joins the tag, opens fifteen slots and harvests itself into storage"
ctl setblock "$X16" $((Y - 1)) "$Z16" minecraft:stone >/dev/null
place_hopper "$X16" "$Y" "$Z16" "$WHITE_COLOURED_HOPPER"
echo "placed: $(ctl block "$X16" "$Y" "$Z16" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X16 $Y $Z16 #botanypots:botany_pots run say TAG_COLOURED_HOPPER" >/dev/null
ctl wait 6 >/dev/null
coloured_hopper_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "coloured hopper pot tag replies: $(printf '%s' "$coloured_hopper_tags" | tr '\n' ' ')"
printf '%s' "$coloured_hopper_tags" | grep -q "TAG_COLOURED_HOPPER" \
    || fail "the coloured hopper pot is not in #botanypots:botany_pots"
open_menu "$X16" "$Y" "$Z16" 15
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
insert_slots "$X16" "$Y" "$Z16" minecraft:dirt minecraft:wheat_seeds 15
line=$(info "$X16" "$Y" "$Z16")
echo "coloured hopper readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the coloured hopper pot's slots did not take: $line"
bone_meal_to_cap "$X16" "$Y" "$Z16"
ctl wait 40 >/dev/null
coloured_stored=$(pot_storage_count "$X16" "$Y" "$Z16" minecraft:wheat)
line=$(info "$X16" "$Y" "$Z16")
echo "coloured hopper after the self-harvest: storage wheat $coloured_stored; $line"
# The hopper behaviour on the coloured terracotta family: no click, the ripened
# crop lands in the twelve storage slots. The waxed pot planted earlier is the
# differential (it never grows, so a coloured hopper that behaved waxed would
# store nothing).
[ "$coloured_stored" -ge 1 ] || fail "the coloured hopper pot harvested nothing into its storage without a click: $line"
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "coloured hopper storage: $coloured_stored wheat; waxed control beside it: growth $waxed_growth"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the coloured hopper pot"
ctl setblock "$X16" $((Y - 1)) "$Z16" minecraft:chest >/dev/null || fail "cannot place the chest below the coloured hopper"
ctl wait 20 >/dev/null
coloured_export=$(chest_items "$X16" $((Y - 1)) "$Z16")
echo "coloured hopper export: the chest below reads: ${coloured_export:-nothing}"
printf '%s' "$coloured_export" | grep -Eq 'id: ?"minecraft:wheat"' \
    || fail "the chest below the coloured hopper pot holds no wheat: '${coloured_export:-none}'"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/coloured-hopper-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/coloured-hopper-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/coloured-hopper-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/coloured-hopper-pot.png ($(stat -c %s "$SHOT_DIR/coloured-hopper-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_terracotta_hopper_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown coloured hopper botanypots id succeeded"
fi
ctl setblock "$X16" "$Y" $((Z16 + 2)) botanypots:white_terracotta_hopper_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X16" "$Y" $((Z16 + 2)) | jq -r '.block // ""')
echo "unknown coloured hopper id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown coloured hopper block id became $unknown"

say "coloured waxed pot: white terracotta waxed places, joins the tag, never grows and takes no bone meal"
ctl setblock "$X17" $((Y - 1)) "$Z17" minecraft:stone >/dev/null
place_pot "$X17" "$Y" "$Z17" "$WHITE_COLOURED_WAXED"
echo "placed: $(ctl block "$X17" "$Y" "$Z17" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X17 $Y $Z17 #botanypots:botany_pots run say TAG_COLOURED_WAXED" >/dev/null
ctl wait 6 >/dev/null
coloured_waxed_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "coloured waxed pot tag replies: $(printf '%s' "$coloured_waxed_tags" | tr '\n' ' ')"
printf '%s' "$coloured_waxed_tags" | grep -q "TAG_COLOURED_WAXED" \
    || fail "the coloured waxed pot is not in #botanypots:botany_pots"
insert_slots "$X17" "$Y" "$Z17" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X17" "$Y" "$Z17")
echo "coloured waxed readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the coloured waxed pot's slots did not take: $line"
ctl wait 200
coloured_waxed_growth=$(growth_of "$X17" "$Y" "$Z17")
basic_growth=$(growth_of "$X1" "$Y" "$Z1")
echo "coloured waxed growth after 200 ticks: $coloured_waxed_growth (basic control beside it: $basic_growth)"
[ -n "$basic_growth" ] && [ "$basic_growth" -gt 0 ] \
    || fail "the basic-pot control did not grow beside the coloured waxed pot ($basic_growth), so the frozen waxed read proves nothing"
[ "$coloured_waxed_growth" = 0 ] || fail "a coloured waxed pot grew to $coloured_waxed_growth; its tick must do nothing"
stand_near "$X17" "$Z17"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
    || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
ctl wait 2 >/dev/null
ctl interact "$X17" "$Y" "$Z17" >/dev/null || fail "the coloured waxed pot click failed"
ctl close >/dev/null 2>&1 || true
ctl wait 25
[ "$(growth_of "$X17" "$Y" "$Z17")" = 0 ] \
    || fail "bone meal fertilised a coloured waxed pot (growth $(growth_of "$X17" "$Y" "$Z17"))"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/coloured-waxed-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/coloured-waxed-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/coloured-waxed-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/coloured-waxed-pot.png ($(stat -c %s "$SHOT_DIR/coloured-waxed-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_terracotta_not_waxed_botany_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown coloured waxed botanypots id succeeded"
fi
ctl setblock "$X17" "$Y" $((Z17 + 2)) botanypots:white_terracotta_not_waxed_botany_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X17" "$Y" $((Z17 + 2)) | jq -r '.block // ""')
echo "unknown coloured waxed id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown coloured waxed block id became $unknown"

say "glazed waxed pot: white glazed waxed places, joins the tag, never grows and takes no bone meal"
ctl setblock "$X18" $((Y - 1)) "$Z18" minecraft:stone >/dev/null
place_pot "$X18" "$Y" "$Z18" "$WHITE_GLAZED_WAXED"
echo "placed: $(ctl block "$X18" "$Y" "$Z18" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X18 $Y $Z18 #botanypots:botany_pots run say TAG_GLAZED_WAXED" >/dev/null
ctl wait 6 >/dev/null
glazed_waxed_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "glazed waxed pot tag replies: $(printf '%s' "$glazed_waxed_tags" | tr '\n' ' ')"
printf '%s' "$glazed_waxed_tags" | grep -q "TAG_GLAZED_WAXED" \
    || fail "the glazed waxed pot is not in #botanypots:botany_pots"
insert_slots "$X18" "$Y" "$Z18" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X18" "$Y" "$Z18")
echo "glazed waxed readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the glazed waxed pot's slots did not take: $line"
ctl wait 200
glazed_waxed_growth=$(growth_of "$X18" "$Y" "$Z18")
basic_growth=$(growth_of "$X1" "$Y" "$Z1")
echo "glazed waxed growth after 200 ticks: $glazed_waxed_growth (basic control beside it: $basic_growth)"
[ -n "$basic_growth" ] && [ "$basic_growth" -gt 0 ] \
    || fail "the basic-pot control did not grow beside the glazed waxed pot ($basic_growth), so the frozen waxed read proves nothing"
[ "$glazed_waxed_growth" = 0 ] || fail "a glazed waxed pot grew to $glazed_waxed_growth; its tick must do nothing"
stand_near "$X18" "$Z18"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
    || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
ctl wait 2 >/dev/null
ctl interact "$X18" "$Y" "$Z18" >/dev/null || fail "the glazed waxed pot click failed"
ctl close >/dev/null 2>&1 || true
ctl wait 25
[ "$(growth_of "$X18" "$Y" "$Z18")" = 0 ] \
    || fail "bone meal fertilised a glazed waxed pot (growth $(growth_of "$X18" "$Y" "$Z18"))"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/glazed-waxed-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/glazed-waxed-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/glazed-waxed-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/glazed-waxed-pot.png ($(stat -c %s "$SHOT_DIR/glazed-waxed-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:white_glazed_not_waxed_botany_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown glazed waxed botanypots id succeeded"
fi
ctl setblock "$X18" "$Y" $((Z18 + 2)) botanypots:white_glazed_not_waxed_botany_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X18" "$Y" $((Z18 + 2)) | jq -r '.block // ""')
echo "unknown glazed waxed id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown glazed waxed block id became $unknown"

say "brick pot: stone bricks places, joins the tag and grows on its own tick"
ctl setblock "$X19" $((Y - 1)) "$Z19" minecraft:stone >/dev/null
place_pot "$X19" "$Y" "$Z19" "$STONE_BRICKS_POT"
echo "placed: $(ctl block "$X19" "$Y" "$Z19" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X19 $Y $Z19 #botanypots:botany_pots run say TAG_BRICK" >/dev/null
ctl wait 6 >/dev/null
brick_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "brick pot tag replies: $(printf '%s' "$brick_tags" | tr '\n' ' ')"
printf '%s' "$brick_tags" | grep -q "TAG_BRICK" \
    || fail "the brick pot is not in #botanypots:botany_pots"
insert_slots "$X19" "$Y" "$Z19" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X19" "$Y" "$Z19")
echo "brick readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the brick pot's slots did not take: $line"
before=$(growth_of "$X19" "$Y" "$Z19")
ctl wait 40
after=$(growth_of "$X19" "$Y" "$Z19")
delta=$((after - before))
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "brick growth over 40 ticks: $before -> $after (+$delta); waxed control beside it: $waxed_growth"
# The differential: the waxed pot in the same world and window stays frozen,
# so a brick pot that behaved waxed would read a delta of 0 and fail here.
[ "$delta" -ge 30 ] || fail "the brick pot grew $delta ticks in 40, expected at least 30"
[ "$delta" -le 50 ] || fail "the brick pot grew $delta ticks in 40, expected at most 50"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the brick pot"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/brick-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/brick-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/brick-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/brick-pot.png ($(stat -c %s "$SHOT_DIR/brick-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:stone_bricks_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown brick botanypots id succeeded"
fi
ctl setblock "$X19" "$Y" $((Z19 + 2)) botanypots:stone_bricks_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X19" "$Y" $((Z19 + 2)) | jq -r '.block // ""')
echo "unknown brick id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown brick block id became $unknown"

say "brick hopper pot: stone bricks hopper places, joins the tag, opens fifteen slots and harvests itself into storage"
ctl setblock "$X20" $((Y - 1)) "$Z20" minecraft:stone >/dev/null
place_hopper "$X20" "$Y" "$Z20" "$STONE_BRICKS_HOPPER"
echo "placed: $(ctl block "$X20" "$Y" "$Z20" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X20 $Y $Z20 #botanypots:botany_pots run say TAG_BRICK_HOPPER" >/dev/null
ctl wait 6 >/dev/null
brick_hopper_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "brick hopper pot tag replies: $(printf '%s' "$brick_hopper_tags" | tr '\n' ' ')"
printf '%s' "$brick_hopper_tags" | grep -q "TAG_BRICK_HOPPER" \
    || fail "the brick hopper pot is not in #botanypots:botany_pots"
open_menu "$X20" "$Y" "$Z20" 15
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
insert_slots "$X20" "$Y" "$Z20" minecraft:dirt minecraft:wheat_seeds 15
line=$(info "$X20" "$Y" "$Z20")
echo "brick hopper readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the brick hopper pot's slots did not take: $line"
bone_meal_to_cap "$X20" "$Y" "$Z20"
ctl wait 40 >/dev/null
brick_hopper_stored=$(pot_storage_count "$X20" "$Y" "$Z20" minecraft:wheat)
line=$(info "$X20" "$Y" "$Z20")
echo "brick hopper after the self-harvest: storage wheat $brick_hopper_stored; $line"
# The hopper behaviour on the brick material: no click, the ripened crop lands
# in the twelve storage slots. The waxed pot planted earlier is the differential
# (it never grows, so a brick hopper that behaved waxed would store nothing).
[ "$brick_hopper_stored" -ge 1 ] || fail "the brick hopper pot harvested nothing into its storage without a click: $line"
waxed_growth=$(growth_of "$X9" "$Y" "$Z9")
echo "brick hopper storage: $brick_hopper_stored wheat; waxed control beside it: growth $waxed_growth"
[ "$waxed_growth" = 0 ] || fail "the waxed control grew to $waxed_growth beside the brick hopper pot"
ctl setblock "$X20" $((Y - 1)) "$Z20" minecraft:chest >/dev/null || fail "cannot place the chest below the brick hopper"
ctl wait 20 >/dev/null
brick_hopper_export=$(chest_items "$X20" $((Y - 1)) "$Z20")
echo "brick hopper export: the chest below reads: ${brick_hopper_export:-nothing}"
printf '%s' "$brick_hopper_export" | grep -Eq 'id: ?"minecraft:wheat"' \
    || fail "the chest below the brick hopper pot holds no wheat: '${brick_hopper_export:-none}'"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/brick-hopper-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/brick-hopper-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/brick-hopper-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/brick-hopper-pot.png ($(stat -c %s "$SHOT_DIR/brick-hopper-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:stone_bricks_hopper_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown brick hopper botanypots id succeeded"
fi
ctl setblock "$X20" "$Y" $((Z20 + 2)) botanypots:stone_bricks_hopper_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X20" "$Y" $((Z20 + 2)) | jq -r '.block // ""')
echo "unknown brick hopper id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown brick hopper block id became $unknown"

say "brick waxed pot: stone bricks waxed places, joins the tag, never grows and takes no bone meal"
ctl setblock "$X21" $((Y - 1)) "$Z21" minecraft:stone >/dev/null
place_pot "$X21" "$Y" "$Z21" "$STONE_BRICKS_WAXED"
echo "placed: $(ctl block "$X21" "$Y" "$Z21" | jq -r '.block')"
ctl command "execute in minecraft:overworld if block $X21 $Y $Z21 #botanypots:botany_pots run say TAG_BRICK_WAXED" >/dev/null
ctl wait 6 >/dev/null
brick_waxed_tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "brick waxed pot tag replies: $(printf '%s' "$brick_waxed_tags" | tr '\n' ' ')"
printf '%s' "$brick_waxed_tags" | grep -q "TAG_BRICK_WAXED" \
    || fail "the brick waxed pot is not in #botanypots:botany_pots"
insert_slots "$X21" "$Y" "$Z21" minecraft:dirt minecraft:wheat_seeds
line=$(info "$X21" "$Y" "$Z21")
echo "brick waxed readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" \
    || fail "the brick waxed pot's slots did not take: $line"
ctl wait 200
brick_waxed_growth=$(growth_of "$X21" "$Y" "$Z21")
basic_growth=$(growth_of "$X1" "$Y" "$Z1")
echo "brick waxed growth after 200 ticks: $brick_waxed_growth (basic control beside it: $basic_growth)"
[ -n "$basic_growth" ] && [ "$basic_growth" -gt 0 ] \
    || fail "the basic-pot control did not grow beside the brick waxed pot ($basic_growth), so the frozen waxed read proves nothing"
[ "$brick_waxed_growth" = 0 ] || fail "a brick waxed pot grew to $brick_waxed_growth; its tick must do nothing"
stand_near "$X21" "$Z21"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
    || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
ctl wait 2 >/dev/null
ctl interact "$X21" "$Y" "$Z21" >/dev/null || fail "the brick waxed pot click failed"
ctl close >/dev/null 2>&1 || true
ctl wait 25
[ "$(growth_of "$X21" "$Y" "$Z21")" = 0 ] \
    || fail "bone meal fertilised a brick waxed pot (growth $(growth_of "$X21" "$Y" "$Z21"))"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/brick-waxed-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/brick-waxed-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/brick-waxed-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/brick-waxed-pot.png ($(stat -c %s "$SHOT_DIR/brick-waxed-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if ctl give botanypots:stone_bricks_not_waxed_botany_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown brick waxed botanypots id succeeded"
fi
ctl setblock "$X21" "$Y" $((Z21 + 2)) botanypots:stone_bricks_not_waxed_botany_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X21" "$Y" $((Z21 + 2)) | jq -r '.block // ""')
echo "unknown brick waxed id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown brick waxed block id became $unknown"

say "bone meal forces growth to the cap"
stand_near "$X1" "$Z1"
ctl command "clear @s" >/dev/null
# The hotbar slot is named, then selected: `give` alone may fill a main
# inventory slot, which `select ITEM` cannot select.
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
    || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
ctl wait 2 >/dev/null
held=$(ctl state | jq -r '.held.item // ""')
[ "$held" = "minecraft:bone_meal" ] || fail "the held item is '$held', expected bone meal"
before=$(growth_of "$X1" "$Y" "$Z1")
first_required=$(required_of "$X1" "$Y" "$Z1")
first_cap=$((first_required - 20))
# A meal adds 400..600 but never past the cap (required - 20), so a pot already
# high on growth gains less than 400 and the old flat assertion flaked
# (`bone meal added 333`, 2026-12-16): assert the capped minimum instead, and
# only click below the cap (a click at the cap on a pot that ripened inside the
# read window harvests it).
if [ "$before" -lt "$first_cap" ]; then
    ctl interact "$X1" "$Y" "$Z1" >/dev/null || fail "bone meal click failed"
    ctl wait 25
    first=$(growth_of "$X1" "$Y" "$Z1")
    echo "after bone meal 1: $(info "$X1" "$Y" "$Z1")"
    want=$((before + 400)); [ "$want" -le "$first_cap" ] || want=$first_cap
    [ "$first" -ge "$want" ] \
        || fail "bone meal added $((first - before)) growth, expected at least $((want - before)) (pot $before -> $first, cap $first_cap)"
    # The pot may ripen on its own ticks during the wait: a ready 1200 above the
    # cap is the ripening the cap exists to allow, not an over-fertilised pot.
    # A non-ready read above the cap would be the bug.
    if [ "$first" -gt "$first_cap" ]; then
        [ "$(ready_of "$X1" "$Y" "$Z1")" = true ] \
            || fail "bone meal grew the pot past its cap ($first > $first_cap) and it is not ready"
        echo "bone meal reached ready during the wait ($first): the cap did its job"
    fi
fi
# A second meal reaches the required - 20 cap; a right click on a pot that ripened
# inside the two-tick read window harvests instead of fertilising, so only fertilise
# below the cap and let the pot ripen on its own ticks.
second_growth=$(growth_of "$X1" "$Y" "$Z1")
second_required=$(required_of "$X1" "$Y" "$Z1")
if [ -n "$second_growth" ] && [ -n "$second_required" ] \
    && [ "$second_growth" -lt $((second_required - 20)) ]; then
    ctl interact "$X1" "$Y" "$Z1" >/dev/null || fail "bone meal click failed"
    ctl wait 25
    echo "after bone meal 2: $(info "$X1" "$Y" "$Z1")"
fi
for _ in $(seq 12); do
    if [ "$(ready_of "$X1" "$Y" "$Z1")" = true ]; then
        break
    fi
    ctl wait 5 >/dev/null
done
line=$(info "$X1" "$Y" "$Z1")
echo "fertilised: $line"
[ "$(ready_of "$X1" "$Y" "$Z1")" = true ] || fail "the pot is not ready after bone meal: $line"

say "harvest pops the mature wheat loot and resets growth"
ctl command "clear @s" >/dev/null
ctl wait 2 >/dev/null
# Stand beside the pot so a landing drop is in pickup range, and read the
# ground too: the assertion is the loot the mature crop's table rolls.
ctl tp "$X1.5" 101 "$(($Z1 + 1)).5" >/dev/null
ctl wait 4 >/dev/null
ctl interact "$X1" "$Y" "$Z1" >/dev/null || fail "the harvest click failed"
ctl wait 20
wheat=$(count_item minecraft:wheat)
dropped=$(dropped_item minecraft:wheat)
seeds=$(count_item minecraft:wheat_seeds)
echo "harvest: wheat in inventory $wheat, wheat on the ground $dropped, seeds $seeds"
[ $((wheat + dropped)) -ge 1 ] || fail "the harvest gave 0 wheat, expected at least 1"
line=$(info "$X1" "$Y" "$Z1")
echo "after harvest: $line"
[ "$(growth_of "$X1" "$Y" "$Z1")" -lt 200 ] || fail "the harvest did not reset growth: $line"
[ "$(seed_of "$X1" "$Y" "$Z1")" = "minecraft:wheat_seeds" ] || fail "the harvest lost the seed: $line"

say "an empty click on the reset pot harvests nothing"
before=$(( $(count_item minecraft:wheat) + $(dropped_item minecraft:wheat) ))
ctl interact "$X1" "$Y" "$Z1" >/dev/null || fail "the reset-pot click failed"
ctl wait 8
after=$(( $(count_item minecraft:wheat) + $(dropped_item minecraft:wheat) ))
echo "second click wheat: $before -> $after"
[ "$after" -le "$before" ] || fail "a young pot harvested wheat: $before -> $after"

say "the readout needs an operator"
# `/botanypots info` names a pot's soil, seed and growth at coordinates the caller
# chooses, so a non-operator must not read it (the review finding). The launched
# player is the world's owner, so it reads the pot; the real non-operator is a LAN
# guest at permission level 0.
#
# `op`/`deop` cannot produce that guest: both are dedicated-server commands, and
# an integrated server refuses them with `command.unknown.command`
# (`commands/profiles.rs:16-23`, `dedicated_lists`). The first version of this
# phase ran `deop`, grepped the window for `Unknown or incomplete command`, and
# matched the *failed `deop`'s own* refusal while the player stayed level 4 — a
# passing assertion that proved nothing. The refusal text alone is ambiguous for
# the same reason, so this phase is a differential: the same guest runs level-0
# commands that must answer, and only then the level-2 usage that must not.
line=$(info "$X1" "$Y" "$Z1")
echo "  as an operator: $line"
echo "$line" | grep -q "^botanypots:terracotta_botany_pot: growth=" \
    || fail "an operator could not read the pot: $line"
# A position holding no pot names no block: the readout must not double as a
# world probe (the air above the pot is the nearest non-pot position).
ctl chat "/botanypots info $X1 $((Y + 1)) $Z1" >/dev/null
ctl wait 4 >/dev/null
NOT_POT=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 -E '^(not a botany pot|[a-z0-9_]+:[a-z0-9_/]+: not a botany pot)$' || true)
echo "  non-pot readout: ${NOT_POT:-none}"
[ "$NOT_POT" = "not a botany pot" ] \
    || fail "a non-pot position answered '$NOT_POT'; it must name no block"

# The guest. `lan open 0` opens the world with guest commands OFF, and an
# integrated server then gives every guest level 0 (`lan/hub.rs`
# `default_permission`: 2 only when guest commands are allowed).
LAN_PORT=$(ctl lan open 0 | jq -r '.port')
[ "$LAN_PORT" != "null" ] || fail "the host did not open its world to LAN"
echo "  LAN port $LAN_PORT (guest commands off: a guest joins at level 0)"
rm -f "$GSOCK"
HORIZON_HOME=$SCRATCH/guest "$CTL" --socket "$GSOCK" launch \
    --game "$GAME" --headless --resources "$RES" --no-pause >/dev/null
sleep 3
CONNECT=$(gctl connect "127.0.0.1:$LAN_PORT" Guest 2>&1 || true)
echo "  guest connect: $CONNECT"
JOINED=false
for _ in $(seq 1 60); do
    if [ "$(gctl status 2>/dev/null | jq -r '.server.joined // false')" = true ] \
        && [ "$(gctl status 2>/dev/null | jq -r '.server.loaded // false')" = true ]; then
        JOINED=true
        break
    fi
    sleep 2
done
[ "$JOINED" = true ] || fail "the guest never joined the LAN world"
# Half one of the differential: the guest's command path is alive at level 0.
# `/help` prints the usages a level-0 player may run. `/list` used to be the
# second proof, but at pin 7ec3f5b the engine deliberately refuses it to a
# non-operator guest when guest commands are off (`lan open 0`): the LAN
# guest-command gate answers `command.unknown.command` instead of the player
# list (`game/network/lan_actions/commands.rs`, the `list` shortcut). A local
# 120x1s probe never got a `players online` reply from the guest while `/help`
# answered at poll 2, so that leg is a pin-behaviour change, not timing, and
# no poll bound can fix it. The replacement is stronger than `/list` was: the
# guest whispers a token to the owner — a level-0 server command naming both
# players — and both the guest's echo and the owner's receipt must carry it.
# The owner's own `/list` keeps the player-list assertion on the operator
# side, where the pin allows it. Every poll below is poll-until with a 120x1s
# bound (the guest-ready budget, matching the joined/loaded predicate above)
# over the last 12 lines, so a slow lavapipe tick cannot flake a command that
# does answer; each still fails if nothing answers within the bound.
gctl command "/help" >/dev/null
HELP_REPLY=""
for _ in $(seq 1 120); do
    HELP_REPLY=$(gctl messages 12 | jq -r '.chat[]' 2>/dev/null | grep -m1 '^/' || true)
    [ -n "$HELP_REPLY" ] && break
    sleep 1
done
echo "  the level-0 guest runs /help: ${HELP_REPLY:-<none>}"
[ -n "$HELP_REPLY" ] \
    || fail "the level-0 guest cannot run /help, so a refusal below would prove nothing"
OWNER_NAME=$(gctl status 2>/dev/null | jq -r '[.server.players[] | select(. != "Guest")] | first // ""')
[ -n "$OWNER_NAME" ] \
    || fail "cannot name the owner from the guest's player list, so the /msg proof would prove nothing"
MSG_TOKEN=botanyguestpoll
gctl command "/msg $OWNER_NAME $MSG_TOKEN" >/dev/null
MSG_REPLY=""
for _ in $(seq 1 120); do
    MSG_REPLY=$(gctl messages 12 | jq -r '.chat[]' 2>/dev/null | grep -m1 -F "You whisper to $OWNER_NAME: $MSG_TOKEN" || true)
    [ -n "$MSG_REPLY" ] && break
    sleep 1
done
echo "  the level-0 guest runs /msg: ${MSG_REPLY:-<none>}"
[ -n "$MSG_REPLY" ] || fail "the level-0 guest cannot run /msg either"
OWNER_MSG=""
for _ in $(seq 1 120); do
    OWNER_MSG=$(ctl messages 12 | jq -r '.chat[]' 2>/dev/null | grep -m1 -F "Guest whispers to you: $MSG_TOKEN" || true)
    [ -n "$OWNER_MSG" ] && break
    sleep 1
done
echo "  the owner receives the guest's /msg: ${OWNER_MSG:-<none>}"
[ -n "$OWNER_MSG" ] || fail "the owner's window never received the guest's /msg"
ctl chat "/list" >/dev/null
LIST_REPLY=""
for _ in $(seq 1 120); do
    LIST_REPLY=$(ctl messages 12 | jq -r '.chat[]' 2>/dev/null | grep -m1 'players online: .*Guest' || true)
    [ -n "$LIST_REPLY" ] && break
    sleep 1
done
echo "  the owner runs /list: ${LIST_REPLY:-<none>}"
[ -n "$LIST_REPLY" ] || fail "the owner cannot run /list (the guest is not listed either)"
# Half two: the same guest asks for the level-2 usage and is refused, with no
# readout in its window. If the command were still level 0 this assertion fails;
# if guest commands were off, the level-0 proofs above fail first.
gctl command "/botanypots info $X1 $Y $Z1" >/dev/null
GUEST_WINDOW=""
for _ in $(seq 1 120); do
    GUEST_WINDOW=$(gctl messages 12 | jq -r '.chat[]' 2>/dev/null || true)
    grep -qiE 'unknown or incomplete command|permission|incorrect argument' <<<"$GUEST_WINDOW" && break
    sleep 1
done
echo "  as a level-0 guest: $(tr '\n' ' ' <<<"$GUEST_WINDOW")"
grep -qiE 'unknown or incomplete command|permission|incorrect argument' <<<"$GUEST_WINDOW" \
    || fail "a level-0 guest was not refused: $GUEST_WINDOW"
if grep -qE 'growth=|terracotta_botany_pot:' <<<"$GUEST_WINDOW"; then
    fail "a level-0 guest received the readout: $GUEST_WINDOW"
fi
gctl quit >/dev/null 2>&1 || true
sleep 1
# Close the LAN publication again: the rest of the run is the owner's alone.
ctl lan close >/dev/null 2>&1 || true
# The owner still reads the pot: the refusal was the guest's level, not the world.
line=$(info "$X1" "$Y" "$Z1")
echo "  as an operator after the guest left: $line"
echo "$line" | grep -q "^botanypots:terracotta_botany_pot: growth=" \
    || fail "the operator lost the readout after the guest leg: $line"

# ---------------------------------------------------------------------------
# Slice 2 — the hopper pot
# ---------------------------------------------------------------------------

say "the hopper pot's recipe crafts in a real table and consumes its ingredients"
CTX=$((PX - 8)); CTZ=$((PZ - 2))
ctl command "fill $((CTX-2)) 101 $((CTZ-2)) $((CTX+2)) 101 $((CTZ+2)) minecraft:air" >/dev/null
ctl command "fill $((CTX-2)) 100 $((CTZ-2)) $((CTX+2)) 100 $((CTZ+2)) minecraft:stone" >/dev/null
ctl setblock "$CTX" "$Y" "$CTZ" minecraft:crafting_table >/dev/null || fail "cannot place the crafting table"
ctl wait 3 >/dev/null
python3 "$PORT/tools/craft_check.py" "$SOCK" "$CTL" "$CTX" "$Y" "$CTZ" \
    || fail "the hopper pot's recipe check failed"

say "the hopper pot is give-able and places"
ctl command "clear @s" >/dev/null
ctl give "$HOPPER" 1 >/dev/null || fail "cannot give $HOPPER"
ctl wait 3 >/dev/null
[ "$(count_item "$HOPPER")" -ge 1 ] || fail "the given hopper pot is not in the inventory"
ctl setblock "$X5" $((Y - 1)) "$Z5" minecraft:stone >/dev/null
place_hopper "$X5" "$Y" "$Z5"
echo "placed: $(ctl block "$X5" "$Y" "$Z5" | jq -r '.block')"

say "both pots are in #botanypots:botany_pots, and stone is not"
ctl command "execute in minecraft:overworld if block $X9 $Y $Z9 #botanypots:botany_pots run say TAG_WAXED" >/dev/null
ctl command "execute in minecraft:overworld if block $X5 $Y $Z5 #botanypots:botany_pots run say TAG_HOPPER" >/dev/null
ctl command "execute in minecraft:overworld if block $X1 $Y $Z1 #botanypots:botany_pots run say TAG_BASIC" >/dev/null
ctl command "execute in minecraft:overworld if block $X8 $Y $Z8 #botanypots:botany_pots run say TAG_STONE" >/dev/null
ctl wait 6 >/dev/null
tags=$(ctl messages 8 | jq -r '.chat[]' 2>/dev/null || true)
echo "tag replies: $(printf '%s' "$tags" | tr '\n' ' ')"
printf '%s' "$tags" | grep -q "TAG_HOPPER" || fail "the hopper pot is not in #botanypots:botany_pots"
printf '%s' "$tags" | grep -q "TAG_WAXED" || fail "the waxed pot is not in #botanypots:botany_pots"
printf '%s' "$tags" | grep -q "TAG_BASIC" || fail "the basic pot is not in #botanypots:botany_pots"
if printf '%s' "$tags" | grep -q "TAG_STONE"; then
    fail "the stone control matched #botanypots:botany_pots, so the tag check is not discriminating"
fi

say "the hopper pot opens its fifteen-slot menu"
open_menu "$X5" "$Y" "$Z5" 15
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null

say "a grown crop is harvested with no click into the twelve storage slots"
insert_slots "$X5" "$Y" "$Z5" minecraft:dirt minecraft:wheat_seeds 15
line=$(info "$X5" "$Y" "$Z5")
echo "readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:wheat_seeds" || fail "the hopper pot's slots did not take: $line"
control_required=$(required_of "$X5" "$Y" "$Z5")
[ "$control_required" = 1200 ] || fail "the no-tool hopper pot needs 1200 ticks, read $control_required"

say "tool slot: an Efficiency V iron hoe shortens the required growth and takes harvest damage"
# Vanilla hoes carry no growth modifier of their own: upstream's effect is
# Efficiency (the `increase_pot_growth` tag) at 0.05 per level, so V reads
# floor(1200 / 1.25) = 960 ticks against the 1200 control above.
ctl command "clear @s" >/dev/null
ctl give minecraft:iron_hoe 1 >/dev/null || fail "cannot give the iron hoe"
ctl wait 2 >/dev/null
[ "$(count_item minecraft:iron_hoe)" -ge 1 ] || fail "the given iron hoe is not in the inventory"
ctl command "item replace entity @s hotbar.0 with minecraft:iron_hoe" >/dev/null
ctl select 1 >/dev/null || fail "cannot select the hoe hotbar slot"
ctl wait 2 >/dev/null
ctl command "enchant @s minecraft:efficiency 5" >/dev/null
ctl wait 2 >/dev/null
# A hoe click on a dirt pot is a pot interaction now (it tills), so open the
# menu with an empty hand: select an empty hotbar slot; the hoe stays in the
# inventory for put_in_slot.
ctl select 2 >/dev/null || fail "cannot select an empty hotbar slot"
ctl wait 2 >/dev/null
open_menu "$X5" "$Y" "$Z5" 15
put_in_slot 302 minecraft:iron_hoe
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
tool_required=$(required_of "$X5" "$Y" "$Z5")
echo "required growth: no tool $control_required, Efficiency V iron hoe in slot 2: $tool_required"
if [ "$SELFTEST" = 1 ]; then
    [ "$tool_required" = 1200 ] || fail "SELFTEST: the tool pot still needs 1200 ticks (observed required $tool_required, the check is alive) (selftest, must fail)"
else
    [ "$tool_required" = 960 ] || fail "the Efficiency V hoe reads required $tool_required, expected 960 (control $control_required)"
    [ "$tool_required" -lt "$control_required" ] || fail "the hoe did not shorten the required growth ($control_required -> $tool_required)"
fi
# Two meals reach the cap (required - 20) from any starting point below it; the
# third is a no-op at the cap. Then twenty ticks make it ready and the tick
# harvests by itself.
bone_meal_to_cap "$X5" "$Y" "$Z5"
ctl wait 40 >/dev/null
stored=$(pot_storage_count "$X5" "$Y" "$Z5" minecraft:wheat)
seeds_stored=$(pot_storage_count "$X5" "$Y" "$Z5" minecraft:wheat_seeds)
line=$(info "$X5" "$Y" "$Z5")
echo "after the self-harvest: storage wheat $stored, seeds $seeds_stored; $line"
[ "$stored" -ge 1 ] || fail "the hopper pot harvested nothing into its storage without a click: $line"
items_reply=$(chest_items "$X5" "$Y" "$Z5")
echo "pot items after the tool harvest: ${items_reply:-none}"
tool_damage=$(printf '%s' "$items_reply" | python3 -c '
import re, sys
text = sys.stdin.read()
seg = text.split("Slot:2", 1)[-1] if "Slot:2" in text else text
m = re.search(r"damage\"?\s*:\s*(\d+)", seg)
print(m.group(1) if m else "")
')
if [ "$SELFTEST" != 1 ]; then
    [ "$tool_damage" = 1 ] || fail "the hoe took no harvest damage (read '${tool_damage:-none}', expected 1)"
fi
# The menu reads and the `ctl wait`s between the harvest and this read let the
# pot regrow, so the proof of a reset is that it is no longer clamped at the
# required ticks (a pot that never harvested would still read ready=true).
[ "$(ready_of "$X5" "$Y" "$Z5")" = false ] || fail "the self-harvest did not reset the growth: $line"
[ "$(seed_of "$X5" "$Y" "$Z5")" = "minecraft:wheat_seeds" ] || fail "the self-harvest lost the seed: $line"

if [ "$SELFTEST" = 1 ]; then
    # The counterfactual for the assertion above: if the storage were empty, the
    # self-harvest assertion would have been vacuous. It must fail here.
    say "selftest: expect the hopper pot to have harvested nothing (must fail)"
    [ "$stored" -eq 0 ] || fail "SELFTEST: the hopper pot's storage holds $stored wheat (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw an empty storage"
    exit 1
fi

say "config: the efficiency modifier and the harvest-tool damage flag are the config's"
# The Efficiency V iron hoe is in X5's tool slot and has taken one harvest damage.
set_config 1.0 0.10 false "'{}'"
# Helpers.getRequiredGrowthTicks: floor(1200 / (1.0 + 5 * 0.10)) = 800, against
# the 960 the default 0.05 gave above.
tool_required=$(required_of "$X5" "$Y" "$Z5")
echo "efficiency_growth_modifier = 0.10: required $tool_required (floor(1200 / 1.5))"
[ "$tool_required" = 800 ] || fail "the Efficiency V hoe under 0.10 reads required $tool_required, expected 800"
before_damage=$(pot_tool_damage "$X5" "$Y" "$Z5")
bone_meal_to_cap "$X5" "$Y" "$Z5"
ctl wait 40 >/dev/null
after_damage=$(pot_tool_damage "$X5" "$Y" "$Z5")
echo "the hoe's damage across a self-harvest with damage_harvest_tool = false: $before_damage -> $after_damage"
[ "$before_damage" = 1 ] || fail "the hoe's damage before is '$before_damage', expected the 1 of the earlier harvest"
[ "$after_damage" = "$before_damage" ] \
    || fail "the hoe took damage while damage_harvest_tool = false ($before_damage -> $after_damage)"

say "config: default_harvest_stack is the loot-tool fallback, not the growth tool"
# bone_meal_to_cap leaves bone meal selected in hotbar slot 0; a click with a
# held item fertilises instead of opening the pot menu, so empty the hand.
empty_hand
open_menu "$X5" "$Y" "$Z5" 15
ctl click-slot 302 >/dev/null || fail "cannot pick the hoe out of slot 2"
free_slot=$(ctl screen | jq -r '[.slots[] | select(.slot < 36 and .item == null) | .slot] | .[0] // ""')
[ -n "$free_slot" ] || fail "no empty inventory slot for the hoe"
ctl click-slot "$free_slot" >/dev/null || fail "cannot park the hoe"
ctl close >/dev/null 2>&1 || true
ctl wait 3 >/dev/null
set_config 1.0 0.05 true "'{}'"
no_default=$(required_of "$X5" "$Y" "$Z5")
echo "empty tool slot, default_harvest_stack = {}: required $no_default"
[ "$no_default" = 1200 ] || fail "an empty tool slot with no default reads $no_default, expected 1200"
# Upstream Helpers.efficiencyModifier reads the pot's tool slot only
# (`AbstractBotanyPotBlockEntity.getHarvestItem` returns slot 2); the default
# harvest stack is the loot context's TOOL fallback when the slot is empty, not
# a growth modifier. The config reload must still accept its JSON string.
set_config 1.0 0.05 true "'{\"id\":\"minecraft:iron_hoe\",\"components\":{\"minecraft:enchantments\":{\"minecraft:efficiency\":5}}}'"
with_default=$(required_of "$X5" "$Y" "$Z5")
echo "empty tool slot, default_harvest_stack = an Efficiency V iron hoe: required $with_default (growth reads the tool slot only)"
[ "$with_default" = 1200 ] || fail "the default harvest stack changed the growth required to $with_default; upstream growth reads the tool slot only"
set_config 1.0 0.05 true "'{}'"

say "control: a basic pot at ready does not harvest itself"
bone_meal_to_ready "$X1" "$Y" "$Z1"
ctl command "clear @s" >/dev/null
before=$(( $(count_item minecraft:wheat) + $(dropped_item minecraft:wheat) ))
ctl wait 40
after=$(( $(count_item minecraft:wheat) + $(dropped_item minecraft:wheat) ))
line=$(info "$X1" "$Y" "$Z1")
echo "basic pot after 40 ready ticks: $line; wheat $before -> $after"
[ "$(ready_of "$X1" "$Y" "$Z1")" = true ] || fail "the basic pot left ready without a click: $line"
[ "$after" -le "$before" ] || fail "the basic pot harvested itself ($before -> $after), so phase 11 proves nothing"

say "the hopper pot exports its storage into the container below"
# Place the pot on stone, then swap the stone for a chest: `ctl place` will not
# put the pot onto a container's top face, and the pot does not fall.
ctl setblock "$X6" $((Y - 1)) "$Z6" minecraft:stone >/dev/null
place_hopper "$X6" "$Y" "$Z6"
ctl setblock "$X6" $((Y - 1)) "$Z6" minecraft:chest >/dev/null || fail "cannot place the chest below"
ctl wait 3 >/dev/null
[ "$(ctl block "$X6" $((Y - 1)) "$Z6" | jq -r '.block')" = "minecraft:chest" ] \
    || fail "the block below the hopper pot is not a chest"
insert_slots "$X6" "$Y" "$Z6" minecraft:dirt minecraft:wheat_seeds 15
bone_meal_to_cap "$X6" "$Y" "$Z6"
ctl wait 40 >/dev/null
left=$(pot_storage_count "$X6" "$Y" "$Z6" minecraft:wheat)
exported=$(chest_items "$X6" $((Y - 1)) "$Z6")
echo "export: storage holds $left wheat; the chest below reads: ${exported:-nothing}"
printf '%s' "$exported" | grep -Eq 'id: ?"minecraft:wheat"' \
    || fail "the chest below the hopper pot holds no wheat (storage $left, data '${exported:-none}')"
[ "$left" -eq 0 ] || fail "the hopper pot kept $left wheat in storage while a chest was below"

say "control: a full storage pops the harvest at the pot instead of destroying it"
ctl setblock "$X7" $((Y - 1)) "$Z7" minecraft:stone >/dev/null
place_hopper "$X7" "$Y" "$Z7"
fill_storage_with_sticks "$X7" "$Y" "$Z7"
open_menu "$X7" "$Y" "$Z7" 15
filled=$(ctl screen | jq -r '[.slots[] | select(.slot >= 303 and .slot <= 314 and .item == "minecraft:stick")] | length')
ctl close >/dev/null 2>&1 || true
ctl wait 2 >/dev/null
echo "storage slots filled with sticks: $filled / 12"
[ "$filled" = 12 ] || fail "the storage holds $filled stick stacks, expected 12"
insert_slots "$X7" "$Y" "$Z7" minecraft:dirt minecraft:wheat_seeds 15
# Clear loose items around this pot first: anything counted after the harvest is
# then the harvest's own (the selftest isolation technique the notes record).
ctl command "execute in minecraft:overworld run kill @e[type=minecraft:item,x=$X7,y=$Y,z=$Z7,distance=..24]" >/dev/null
ctl wait 4 >/dev/null
bone_meal_to_cap "$X7" "$Y" "$Z7"
ctl tp "$X7.5" 101 "$(($Z7 + 1)).5" >/dev/null
ctl wait 6 >/dev/null
# The overflow is read from beside the pot. The pot's own half-block collision can
# push a player teleported into its space, so an off stand is retried a little
# further out (still inside the read radius) and logged, not failed: the counts
# below use a 24-block radius.
STAND_X=$(ctl state | jq -r '.player.position[0] | floor')
STAND_Z=$(ctl state | jq -r '.player.position[2] | floor')
if [ "$STAND_X" != "$X7" ] || [ "$STAND_Z" != "$((Z7 + 1))" ]; then
    ctl tp "$X7.5" 101 "$(($Z7 + 3)).5" >/dev/null
    ctl wait 6 >/dev/null
    STAND_X=$(ctl state | jq -r '.player.position[0] | floor')
    STAND_Z=$(ctl state | jq -r '.player.position[2] | floor')
fi
echo "  overflow reader at $STAND_X,$STAND_Z (the pot is at $X7,$Z7)"
ctl wait 40 >/dev/null
wheat=$(count_item minecraft:wheat)
dropped=$(dropped_item minecraft:wheat 24)
seeds_dropped=$(dropped_item minecraft:wheat_seeds 24)
harvested=$((wheat + dropped + seeds_dropped))
if [ "$harvested" -lt 1 ]; then
    # A failing run must name its cause: what the level holds, what the pot's own
    # storage holds, and what the server says the pot is.
    echo "  diagnostics: items near the player: $(ctl entities 24 item | jq -c '{n: (.entities | length), items: [.entities[].item.item]}')"
    echo "  diagnostics: the pot reads '$(info "$X7" "$Y" "$Z7")', block '$(ctl block "$X7" "$Y" "$Z7" | jq -r '.block // ""')'"
    echo "  diagnostics: the player holds $(ctl inventory | jq -c '.counts')"
    ctl command "data get block $X7 $Y $Z7" >/dev/null
    ctl wait 4 >/dev/null
    echo "  diagnostics: pot data: $(ctl messages 4 | jq -r '.chat[]' | grep -m1 'block data' || echo none)"
fi
# The hand still holds bone meal from the meals above: a click would fertilise.
empty_hand
open_menu "$X7" "$Y" "$Z7" 15
still=$(ctl screen | jq -r '[.slots[] | select(.slot >= 303 and .slot <= 314 and .item == "minecraft:stick")] | length')
ctl close >/dev/null 2>&1 || true
echo "overflow: wheat in inventory $wheat, wheat on the ground $dropped, seeds on the ground $seeds_dropped; stick stacks still $still"
[ "$harvested" -ge 1 ] \
    || fail "a full hopper pot destroyed its harvest (wheat $wheat, ground $dropped, seeds $seeds_dropped)"
[ "$still" = 12 ] || fail "the full-storage control lost stick stacks ($still / 12)"

say "an unknown botanypots id is refused"
if ctl give botanypots:terracotta_not_a_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown botanypots id succeeded"
fi
ctl setblock "$X8" "$Y" "$Z8" botanypots:terracotta_not_a_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X8" "$Y" "$Z8" | jq -r '.block // ""')
echo "unknown id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown block id became $unknown"
if ctl give botanypots:terracotta_not_waxed_botany_pot 1 >/dev/null 2>&1; then
    fail "give of an unknown waxed botanypots id succeeded"
fi
ctl setblock "$X8" "$Y" "$Z8" botanypots:terracotta_not_waxed_botany_pot >/dev/null 2>&1 || true
unknown=$(ctl block "$X8" "$Y" "$Z8" | jq -r '.block // ""')
echo "unknown waxed id: give refused, setblock left '$unknown'"
[ "$unknown" = "minecraft:air" ] || fail "an unknown waxed block id became $unknown"

# ---------------------------------------------------------------------------
# The block entity's saved data across a reload
# ---------------------------------------------------------------------------
say "the pot's saved data survives a world reload"
RAX=$PX; RAZ=$((PZ - 4))
RBX=$((PX + 3)); RBZ=$((PZ - 4))
RCX=$((PX + 6)); RCZ=$((PZ - 4))
plant_pot() { # x y z soil seed
    local x=$1 y=$2 z=$3 soil=$4 seed=$5
    ctl command "clear @s" >/dev/null
    ctl give "$soil" 1 >/dev/null || fail "cannot give $soil"
    ctl give "$seed" 1 >/dev/null || fail "cannot give $seed"
    ctl wait 3 >/dev/null
    ctl interact "$x" "$y" "$z" south >/dev/null || fail "the menu click failed at $x $y $z"
    ctl wait-for screen container --timeout 10 >/dev/null \
        || fail "the pot at $x $y $z opened no menu"
    put_in_slot 300 "$soil"
    put_in_slot 301 "$seed"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}
bone_meal_click() { # x y z
    stand_near "$1" "$3"
    ctl command "clear @s" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
        || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
    ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
    ctl wait 2 >/dev/null
    [ "$(ctl state | jq -r '.held.item // ""')" = "minecraft:bone_meal" ] \
        || fail "the held item is not bone meal"
    ctl interact "$1" "$2" "$3" south >/dev/null || fail "the bone meal click failed"
    ctl close >/dev/null 2>&1 || true
    ctl wait 5 >/dev/null
}
# A: sand is not in wheat's soil tag, so the crop never grows and the counter the
# bone meal wrote is exactly the value the reload must restore.
place_pot "$RAX" "$Y" "$RAZ"
plant_pot "$RAX" "$Y" "$RAZ" minecraft:sand minecraft:wheat_seeds
bone_meal_click "$RAX" "$Y" "$RAZ"
a_before=$(info "$RAX" "$Y" "$RAZ")
a_growth=$(printf '%s' "$a_before" | sed -n 's/.*growth=\([0-9][0-9]*\)\/.*/\1/p')
echo "pot A (sand: the crop cannot grow on it) before the reload: $a_before"
{ [ -n "$a_growth" ] && [ "$a_growth" -gt 0 ]; } \
    || fail "the bone meal did not raise the sand pot's growth: '$a_before'"
# B: dirt, bone-mealed to ready. A ready pot's counter clamps at the required
# ticks, so the value stays exact across however many ticks the relaunch takes.
place_pot "$RBX" "$Y" "$RBZ"
plant_pot "$RBX" "$Y" "$RBZ" minecraft:dirt minecraft:wheat_seeds
for _ in $(seq 8); do
    [ "$(ready_of "$RBX" "$Y" "$RBZ")" = true ] && break
    g=$(growth_of "$RBX" "$Y" "$RBZ"); r=$(required_of "$RBX" "$Y" "$RBZ")
    { [ -n "$g" ] && [ -n "$r" ]; } || fail "no readout for the reload pot B"
    # Click only while a ripened pot cannot harvest inside the read window.
    if [ "$g" -lt $((r - 20)) ]; then
        bone_meal_click "$RBX" "$Y" "$RBZ"
    else
        ctl wait 25 >/dev/null
    fi
done
ctl wait 25 >/dev/null
b_before=$(info "$RBX" "$Y" "$RBZ")
echo "pot B (dirt, grown to ready) before the reload: $b_before"
[ "$b_before" = "botanypots:terracotta_botany_pot: growth=1200/1200 soil=minecraft:dirt seed=minecraft:wheat_seeds ready=true" ] \
    || fail "pot B is not ready with dirt and wheat before the reload: $b_before"
say "saving and quitting the world, then relaunching the same world"
ctl quit >/dev/null 2>&1 || true
for _ in $(seq 30); do ctl state >/dev/null 2>&1 || break; sleep 1; done
if ctl state >/dev/null 2>&1; then fail "the game did not quit before the relaunch"; fi
sleep 5
saved_dir=$(find "$SCRATCH" -maxdepth 4 -type d -name "$WORLD" 2>/dev/null | head -n 1 || true)
[ -n "$saved_dir" ] || fail "the world was not saved before the relaunch"
echo "  saved world: $saved_dir ($(du -sh "$saved_dir" | cut -f1))"
launch
ctl command "execute in minecraft:overworld run tp @s $RAX.5 101 $(($RAZ + 3)).5" >/dev/null
ctl wait 10 >/dev/null
a_after=$(info "$RAX" "$Y" "$RAZ")
b_after=$(info "$RBX" "$Y" "$RBZ")
echo "pot A after the reload: $a_after"
echo "pot B after the reload: $b_after"
[ "$a_after" = "$a_before" ] \
    || fail "the reload changed pot A's saved data: '$a_before' -> '$a_after'"
[ "$b_after" = "$b_before" ] \
    || fail "the reload changed pot B's saved data: '$b_before' -> '$b_after'"
place_pot "$RCX" "$Y" "$RCZ"
fresh=$(info "$RCX" "$Y" "$RCZ")
echo "a freshly placed pot after the reload: $fresh"
[ "$fresh" = "botanypots:terracotta_botany_pot: growth=0/0 soil=none seed=none ready=false" ] \
    || fail "a fresh pot does not read empty after the reload: $fresh"
bone_meal_click "$RAX" "$Y" "$RAZ"
a_grown=$(growth_of "$RAX" "$Y" "$RAZ")
echo "pot A takes another meal from its restored counter: $a_growth -> ${a_grown:-none}"
{ [ -n "$a_grown" ] && [ "$a_grown" -gt "$a_growth" ]; } \
    || fail "pot A did not grow from its restored counter ($a_growth -> ${a_grown:-none})"
# The comparator mirror is in memory and cleared when a world opens: the
# restored pot's own tick must publish it again for a comparator to read 15.
ctl setblock "$RBX" $((Y - 1)) $((RBZ - 1)) minecraft:stone >/dev/null
ctl setblock "$RBX" $((Y - 1)) $((RBZ - 2)) minecraft:stone >/dev/null
ctl command "setblock $RBX $Y $((RBZ - 1)) minecraft:comparator[facing=south]" >/dev/null
ctl command "setblock $RBX $Y $((RBZ - 2)) minecraft:redstone_wire" >/dev/null
power=0
for attempt in 1 2 3; do
    # A setblock runs no onPlace for the comparator: a neighbour change schedules it.
    ctl command "setblock $RBX $((Y + 1)) $((RBZ - 1)) minecraft:redstone_block" >/dev/null
    ctl command "setblock $RBX $((Y + 1)) $((RBZ - 1)) minecraft:air" >/dev/null
    ctl wait 20 >/dev/null
    power=$(wire_power "$RBX" "$Y" "$((RBZ - 2))")
    echo "  attempt $attempt: comparator $(ctl block "$RBX" "$Y" "$((RBZ - 1))" | jq -r '.state // ""') -> wire power $power"
    [ "$power" = 15 ] && break
done
[ "$power" = 15 ] \
    || fail "the ready pot's comparator reads $power after the reload, expected 15: the signal mirror did not rebuild"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/reload-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/reload-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/reload-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/reload-pot.png ($(stat -c %s "$SHOT_DIR/reload-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
if [ "$SELFTEST" = reload ]; then
    say "selftest: expect the reloaded pot to read empty (must fail)"
    [ "$a_after" = "botanypots:terracotta_botany_pot: growth=0/0 soil=none seed=none ready=false" ] \
        || fail "SELFTEST: the reloaded pot kept its saved state (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw an empty reloaded pot"
    exit 1
fi

# ---------------------------------------------------------------------------
# Pot interactions: the held item swaps the soil in slot 0
# ---------------------------------------------------------------------------
say "pot interactions: the held item swaps the soil (hoe, shovel, buckets)"
IAX=$((PX - 8)); IAZ=$((PZ - 8))
IBX=$((PX - 6)); IBZ=$((PZ - 8))
# Put `item` in the pot's soil slot through its menu.
put_soil() { # x y z item
    empty_hand
    ctl command "clear @s" >/dev/null
    ctl give "$4" 1 >/dev/null || fail "cannot give $4"
    ctl wait 2 >/dev/null
    open_menu "$1" "$2" "$3"
    put_in_slot 300 "$4"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}
# Right-click the pot with `item` in hand.
click_pot() { # x y z item
    stand_near "$1" "$3"
    ctl command "clear @s" >/dev/null
    ctl give "$4" 1 >/dev/null || fail "cannot give $4"
    ctl wait 2 >/dev/null
    ctl select "$4" >/dev/null || fail "cannot select $4"
    ctl wait 2 >/dev/null
    ctl interact "$1" "$2" "$3" south >/dev/null || fail "the $4 click failed"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}
place_pot "$IAX" "$Y" "$IAZ"
insert_slots "$IAX" "$Y" "$IAZ" minecraft:dirt minecraft:wheat_seeds
before_required=$(required_of "$IAX" "$Y" "$IAZ")
echo "the dirt pot needs $before_required ticks"
[ "$before_required" = 1200 ] || fail "a dirt pot needs 1200 ticks, read $before_required"

say "control: clicking the pot with a stick changes nothing"
place_pot "$IBX" "$Y" "$IBZ"
insert_slots "$IBX" "$Y" "$IBZ" minecraft:dirt minecraft:wheat_seeds
click_pot "$IBX" "$Y" "$IBZ" minecraft:stick
control_soil=$(soil_of "$IBX" "$Y" "$IBZ")
control_required=$(required_of "$IBX" "$Y" "$IBZ")
echo "the stick control: soil $control_soil, required $control_required"
[ "$control_soil" = minecraft:dirt ] || fail "a stick changed the soil to $control_soil"
[ "$control_required" = 1200 ] || fail "the stick control needs $control_required ticks, expected 1200"

say "the hoe tills dirt to farmland (1200 -> 1090) and takes one durability"
# A survival player's hoe wears; a creative one's does not (hurtAndBreak).
ctl command "gamemode survival @s" >/dev/null
ctl wait 3 >/dev/null
stand_near "$IAX" "$IAZ"
ctl command "clear @s" >/dev/null
ctl give minecraft:wooden_hoe 1 >/dev/null || fail "cannot give the wooden hoe"
ctl wait 2 >/dev/null
ctl select minecraft:wooden_hoe >/dev/null || fail "cannot select the wooden hoe"
ctl wait 2 >/dev/null
hoe_before=$(ctl inventory | jq -r '.held.damage // 0')
ctl interact "$IAX" "$Y" "$IAZ" south >/dev/null || fail "the hoe click failed"
ctl wait 5 >/dev/null
hoe_after=$(ctl inventory | jq -r '.held.damage // 0')
ctl command "gamemode creative @s" >/dev/null
ctl wait 2 >/dev/null
echo "the wooden hoe's damage: $hoe_before -> $hoe_after"
{ [ "$hoe_before" = 0 ] && [ "$hoe_after" = 1 ]; } \
    || fail "the hoe did not take one interaction damage ($hoe_before -> $hoe_after)"
hoe_soil=$(soil_of "$IAX" "$Y" "$IAZ")
hoe_required=$(required_of "$IAX" "$Y" "$IAZ")
echo "after the hoe: soil $hoe_soil, required $hoe_required"
[ "$hoe_soil" = minecraft:farmland ] || fail "the hoe did not till the soil to farmland ($hoe_soil)"
if [ "$SELFTEST" = interaction ]; then
    say "selftest: expect the hoed pot to still need 1200 ticks (must fail)"
    [ "$hoe_required" = 1200 ] \
        || fail "SELFTEST: the hoed pot needs $hoe_required ticks, not the inverted 1200 (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw 1200 after the hoe"
    exit 1
fi
[ "$hoe_required" = 1090 ] || fail "the hoed pot needs $hoe_required ticks, expected 1090 (farmland's +0.10)"

say "the shovel flattens dirt to a dirt path"
put_soil "$IAX" "$Y" "$IAZ" minecraft:dirt
click_pot "$IAX" "$Y" "$IAZ" minecraft:iron_shovel
path_soil=$(soil_of "$IAX" "$Y" "$IAZ")
echo "after the shovel: soil $path_soil"
[ "$path_soil" = minecraft:dirt_path ] || fail "the shovel left $path_soil, expected dirt_path"

say "a water-bucket soil and a lava bucket make stone, which freezes the crop"
put_soil "$IAX" "$Y" "$IAZ" minecraft:water_bucket
click_pot "$IAX" "$Y" "$IAZ" minecraft:lava_bucket
stone_soil=$(soil_of "$IAX" "$Y" "$IAZ")
stone_required=$(required_of "$IAX" "$Y" "$IAZ")
echo "after the lava bucket: soil $stone_soil, required $stone_required"
[ "$stone_soil" = minecraft:stone ] || fail "the bucket interaction left $stone_soil, expected stone"
[ "$stone_required" = 1200 ] || fail "the stone pot needs $stone_required ticks, expected 1200"
frozen_before=$(growth_of "$IAX" "$Y" "$IAZ")
ctl wait 40 >/dev/null
frozen_after=$(growth_of "$IAX" "$Y" "$IAZ")
echo "growth on stone over 40 ticks: $frozen_before -> $frozen_after"
[ "$frozen_after" = 0 ] \
    || fail "the crop grew on stone (growth $frozen_after after 40 ticks): stone is not a soil"

say "a lava-bucket soil and a water bucket make obsidian"
put_soil "$IAX" "$Y" "$IAZ" minecraft:lava_bucket
click_pot "$IAX" "$Y" "$IAZ" minecraft:water_bucket
obsidian_soil=$(soil_of "$IAX" "$Y" "$IAZ")
echo "after the water bucket: soil $obsidian_soil"
[ "$obsidian_soil" = minecraft:obsidian ] || fail "the bucket interaction left $obsidian_soil, expected obsidian"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/interaction-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/interaction-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/interaction-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/interaction-pot.png ($(stat -c %s "$SHOT_DIR/interaction-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi

# The nether roots trio: bare block rows (the seed is the block item, no
# carried table) whose soil is the bookshelf:either of #minecraft:nylium and the
# carried #botanypots:soil/nether. Each harvest rolls its own block's table; for
# nether_sprouts that table is gated on tool/can_shear, which the harvest stick
# is not, so the produce top-up is what makes its harvest give one sprouts.
say "nether roots: crimson roots on netherrack grows and harvests its block table"
ctl command "fill $((PX-8)) 100 $((PZ-19)) $((PX+10)) 100 $((PZ-19)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-19)) $((PX+10)) 110 $((PZ-19)) minecraft:air" >/dev/null
ctl setblock "$X76" $((Y - 1)) "$Z76" minecraft:stone >/dev/null
place_pot "$X76" "$Y" "$Z76"
insert_slots "$X76" "$Y" "$Z76" minecraft:netherrack minecraft:crimson_roots
line=$(info "$X76" "$Y" "$Z76")
echo "crimson roots readout: $line"
echo "$line" | grep -q "soil=minecraft:netherrack seed=minecraft:crimson_roots" \
    || fail "the crimson roots pot's slots did not take: $line"
required=$(required_of "$X76" "$Y" "$Z76")
echo "crimson roots required growth: $required (crimson_roots.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect crimson roots to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: crimson roots on netherrack reads required $required, the value the inversion expected to differ from (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the crimson roots crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X76" "$Y" "$Z76")
ctl wait 40
after=$(growth_of "$X76" "$Y" "$Z76")
delta=$((after - before))
echo "crimson roots growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the crimson roots grew $delta ticks in 40, expected at least 30: is netherrack in the nether tag?"
[ "$delta" -le 50 ] || fail "the crimson roots grew $delta ticks in 40, expected at most 50"
say "control: crimson roots on stone does not grow"
ctl setblock "$X77" $((Y - 1)) "$Z77" minecraft:stone >/dev/null
place_pot "$X77" "$Y" "$Z77"
insert_slots "$X77" "$Y" "$Z77" minecraft:stone minecraft:crimson_roots
line=$(info "$X77" "$Y" "$Z77")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:crimson_roots" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X77" "$Y" "$Z77")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the crimson roots grew on stone ($stone_growth), but stone is in neither soil tag"
say "warped roots: the either soil's nylium half"
ctl setblock "$X78" $((Y - 1)) "$Z78" minecraft:stone >/dev/null
place_pot "$X78" "$Y" "$Z78"
insert_slots "$X78" "$Y" "$Z78" minecraft:warped_nylium minecraft:warped_roots
line=$(info "$X78" "$Y" "$Z78")
echo "warped roots readout: $line"
echo "$line" | grep -q "soil=minecraft:warped_nylium seed=minecraft:warped_roots" \
    || fail "the warped roots pot's slots did not take: $line"
wr_required=$(required_of "$X78" "$Y" "$Z78")
echo "warped roots required growth: $wr_required (warped_roots.json sets no grow_time, so 1200)"
[ "$wr_required" = 1200 ] || fail "the warped roots crop needs $wr_required ticks, expected 1200"
wr_before=$(growth_of "$X78" "$Y" "$Z78")
ctl wait 40
wr_after=$(growth_of "$X78" "$Y" "$Z78")
wr_delta=$((wr_after - wr_before))
echo "warped roots growth over 40 ticks: $wr_before -> $wr_after (+$wr_delta)"
[ "$wr_delta" -ge 30 ] || fail "the warped roots grew $wr_delta ticks in 40, expected at least 30: is warped_nylium in the nylium tag?"
[ "$wr_delta" -le 50 ] || fail "the warped roots grew $wr_delta ticks in 40, expected at most 50"
# A frame inside this same default leg (hosted exports it as
# e2e-shots-<runid>; read-open after the mirror, then deleted locally).
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/nether-roots-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/nether-roots-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/nether-roots-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/nether-roots-pot.png ($(stat -c %s "$SHOT_DIR/nether-roots-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
family_harvest "$X76" "$Z76" minecraft:crimson_roots minecraft:crimson_roots
echo "crimson roots harvest:$FAMILY_DROP x$FAMILY_COUNT (its block table's one pool)"
[ "$FAMILY_COUNT" = 1 ] || fail "the crimson roots harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X76" "$Y" "$Z76")
echo "after the crimson roots harvest: $line"
[ "$(seed_of "$X76" "$Y" "$Z76")" = "minecraft:crimson_roots" ] || fail "the harvest lost the crimson roots seed: $line"
cr_growth=$(growth_of "$X76" "$Y" "$Z76")
[ -n "$cr_growth" ] && [ "$cr_growth" -lt 200 ] \
    || fail "the crimson roots pot did not reset after the harvest: $line"
[ "$(ready_of "$X76" "$Y" "$Z76")" = false ] || fail "the crimson roots pot is still ready after the harvest: $line"
say "nether sprouts: the third row grows on netherrack and tops its shear-gated table up"
ctl setblock "$X79" $((Y - 1)) "$Z79" minecraft:stone >/dev/null
place_pot "$X79" "$Y" "$Z79"
insert_slots "$X79" "$Y" "$Z79" minecraft:netherrack minecraft:nether_sprouts
line=$(info "$X79" "$Y" "$Z79")
echo "nether sprouts readout: $line"
echo "$line" | grep -q "soil=minecraft:netherrack seed=minecraft:nether_sprouts" \
    || fail "the nether sprouts pot's slots did not take: $line"
ns_required=$(required_of "$X79" "$Y" "$Z79")
echo "nether sprouts required growth: $ns_required (nether_sprouts.json sets no grow_time, so 1200)"
[ "$ns_required" = 1200 ] || fail "the nether sprouts crop needs $ns_required ticks, expected 1200"
ns_before=$(growth_of "$X79" "$Y" "$Z79")
ctl wait 40
ns_after=$(growth_of "$X79" "$Y" "$Z79")
ns_delta=$((ns_after - ns_before))
echo "nether sprouts growth over 40 ticks: $ns_before -> $ns_after (+$ns_delta)"
[ "$ns_delta" -ge 30 ] || fail "the nether sprouts grew $ns_delta ticks in 40, expected at least 30: is netherrack in the nether tag?"
[ "$ns_delta" -le 50 ] || fail "the nether sprouts grew $ns_delta ticks in 40, expected at most 50"
family_harvest "$X79" "$Z79" minecraft:nether_sprouts minecraft:nether_sprouts
echo "nether sprouts harvest:$FAMILY_DROP x$FAMILY_COUNT (the produce top-up: its table is shear-gated)"
[ "$FAMILY_COUNT" = 1 ] || fail "the nether sprouts harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X79" "$Y" "$Z79")
echo "after the nether sprouts harvest: $line"
[ "$(seed_of "$X79" "$Y" "$Z79")" = "minecraft:nether_sprouts" ] || fail "the harvest lost the nether sprouts seed: $line"

# The moss-and-dripleaf family: moss_block.json names #botanypots:soil/moss
# (the carried tag holds #minecraft:dirt, minecraft:stone and #c:stones), while
# pink_petals.json, spore_blossom.json, small_dripleaf.json and big_dripleaf.json
# are bare block rows on the default dirt tag (the seed is the block item, no
# carried table). Each harvest rolls its own block's table; small_dripleaf's is
# gated on tool/can_shear, which the harvest stick is not, so the produce top-up
# is what makes its harvest give one.
say "moss family: moss_block on dirt grows through the moss tag"
# A harvest pops its items at the pot, and a popped item with a sideways
# velocity must not be able to leave the platform (the grass phase's lesson,
# re-learned here in run 51416074687: the one-row floor lost a spore blossom).
# Floor two rows on each side of the pot row; the air clear stays above the pot
# rows only (the nether roots row at PZ-19 keeps its pots).
ctl command "fill $((PX-10)) 100 $((PZ-22)) $((PX+12)) 100 $((PZ-19)) minecraft:stone" >/dev/null
ctl command "fill $((PX-10)) 101 $((PZ-21)) $((PX+12)) 110 $((PZ-20)) minecraft:air" >/dev/null
ctl setblock "$X80" $((Y - 1)) "$Z80" minecraft:stone >/dev/null
place_pot "$X80" "$Y" "$Z80"
insert_slots "$X80" "$Y" "$Z80" minecraft:dirt minecraft:moss_block
line=$(info "$X80" "$Y" "$Z80")
echo "moss block readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:moss_block" \
    || fail "the moss block pot's slots did not take: $line"
required=$(required_of "$X80" "$Y" "$Z80")
echo "moss block required growth: $required (moss_block.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect moss_block to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: moss_block on dirt reads required $required, the value the inversion expected to differ from (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the moss block crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X80" "$Y" "$Z80")
ctl wait 40
after=$(growth_of "$X80" "$Y" "$Z80")
delta=$((after - before))
echo "moss block growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the moss block grew $delta ticks in 40, expected at least 30: is dirt in the moss tag?"
[ "$delta" -le 50 ] || fail "the moss block grew $delta ticks in 40, expected at most 50"
say "control: moss_block on sand does not grow"
ctl setblock "$X81" $((Y - 1)) "$Z81" minecraft:stone >/dev/null
place_pot "$X81" "$Y" "$Z81"
insert_slots "$X81" "$Y" "$Z81" minecraft:sand minecraft:moss_block
line=$(info "$X81" "$Y" "$Z81")
echo "sand control readout: $line"
echo "$line" | grep -q "soil=minecraft:sand seed=minecraft:moss_block" \
    || fail "the sand control's slots did not take: $line"
ctl wait 40
sand_growth=$(growth_of "$X81" "$Y" "$Z81")
echo "sand control growth after 40 ticks: $sand_growth"
[ "$sand_growth" = 0 ] \
    || fail "the moss block grew on sand ($sand_growth), but sand is not in the moss tag"

# The same shape for one bare dirt-tag row: place, plant, read the required
# growth, then assert one growth window. The readout costs ticks, so the window
# is a delta with the recorded 30..50 tolerance for 40 waited ticks.
grow_row() { # x z seed label
    local x=$1 z=$2 seed=$3 label=$4 line required before after delta
    ctl setblock "$x" $((Y - 1)) "$z" minecraft:stone >/dev/null
    place_pot "$x" "$Y" "$z"
    insert_slots "$x" "$Y" "$z" minecraft:dirt "$seed"
    line=$(info "$x" "$Y" "$z")
    echo "$label readout: $line"
    echo "$line" | grep -q "soil=minecraft:dirt seed=$seed" \
        || fail "the $label pot's slots did not take: $line"
    required=$(required_of "$x" "$Y" "$z")
    echo "$label required growth: $required ($seed's file sets no grow_time, so 1200)"
    [ "$required" = 1200 ] || fail "the $label crop needs $required ticks, expected 1200 (its file sets no grow_time)"
    before=$(growth_of "$x" "$Y" "$z")
    ctl wait 40
    after=$(growth_of "$x" "$Y" "$z")
    delta=$((after - before))
    echo "$label growth over 40 ticks: $before -> $after (+$delta)"
    [ "$delta" -ge 30 ] || fail "the $label grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
    [ "$delta" -le 50 ] || fail "the $label grew $delta ticks in 40, expected at most 50"
}

say "spore blossom: dirt + spore_blossom grows, bone meals to ready and harvests one"
ctl setblock "$X82" $((Y - 1)) "$Z82" minecraft:stone >/dev/null
place_pot "$X82" "$Y" "$Z82"
insert_slots "$X82" "$Y" "$Z82" minecraft:dirt minecraft:spore_blossom
line=$(info "$X82" "$Y" "$Z82")
echo "spore blossom readout: $line"
echo "$line" | grep -q "soil=minecraft:dirt seed=minecraft:spore_blossom" \
    || fail "the spore blossom pot's slots did not take: $line"
required=$(required_of "$X82" "$Y" "$Z82")
echo "spore blossom required growth: $required (spore_blossom.json sets no grow_time, so 1200)"
[ "$required" = 1200 ] || fail "the spore blossom crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X82" "$Y" "$Z82")
ctl wait 40
after=$(growth_of "$X82" "$Y" "$Z82")
delta=$((after - before))
echo "spore blossom growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the spore blossom grew $delta ticks in 40, expected at least 30: is dirt in its soil tag?"
[ "$delta" -le 50 ] || fail "the spore blossom grew $delta ticks in 40, expected at most 50"
# A frame inside this same default leg (hosted exports it as e2e-shots-<runid>;
# read-open after the mirror, then deleted locally).
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/moss-dripleaf-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/moss-dripleaf-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/moss-dripleaf-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/moss-dripleaf-pot.png ($(stat -c %s "$SHOT_DIR/moss-dripleaf-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
family_harvest "$X82" "$Z82" minecraft:spore_blossom minecraft:spore_blossom
echo "spore blossom harvest:$FAMILY_DROP x$FAMILY_COUNT (its block table's one pool)"
[ "$FAMILY_COUNT" = 1 ] || fail "the spore blossom harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X82" "$Y" "$Z82")
echo "after the spore blossom harvest: $line"
[ "$(seed_of "$X82" "$Y" "$Z82")" = "minecraft:spore_blossom" ] || fail "the harvest lost the spore blossom seed: $line"
sb_growth=$(growth_of "$X82" "$Y" "$Z82")
[ -n "$sb_growth" ] && [ "$sb_growth" -lt 200 ] \
    || fail "the spore blossom pot did not reset after the harvest: $line"
[ "$(ready_of "$X82" "$Y" "$Z82")" = false ] || fail "the spore blossom pot is still ready after the harvest: $line"

say "pink petals: dirt + pink_petals grows"
grow_row "$X83" "$Z83" minecraft:pink_petals "pink petals"
say "small dripleaf: dirt + small_dripleaf grows and its shear-gated table is topped up"
grow_row "$X84" "$Z84" minecraft:small_dripleaf "small dripleaf"
family_harvest "$X84" "$Z84" minecraft:small_dripleaf minecraft:small_dripleaf
echo "small dripleaf harvest:$FAMILY_DROP x$FAMILY_COUNT (the produce top-up: its table is shear-gated)"
[ "$FAMILY_COUNT" = 1 ] || fail "the small dripleaf harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X84" "$Y" "$Z84")
echo "after the small dripleaf harvest: $line"
[ "$(seed_of "$X84" "$Y" "$Z84")" = "minecraft:small_dripleaf" ] || fail "the harvest lost the small dripleaf seed: $line"
say "big dripleaf: dirt + big_dripleaf grows"
grow_row "$X85" "$Z85" minecraft:big_dripleaf "big dripleaf"
say "control: spore_blossom on stone does not grow"
ctl setblock "$X86" $((Y - 1)) "$Z86" minecraft:stone >/dev/null
place_pot "$X86" "$Y" "$Z86"
insert_slots "$X86" "$Y" "$Z86" minecraft:stone minecraft:spore_blossom
line=$(info "$X86" "$Y" "$Z86")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:spore_blossom" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X86" "$Y" "$Z86")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the spore blossom grew on stone ($stone_growth), but stone is not in the dirt tag"

# The remaining four crop files: bamboo, chorus_flower, pitcher_plant, sea_pickle.
say "bamboo: dirt + bamboo grows and harvests its block table"
grow_row "$X87" "$Z87" minecraft:bamboo "bamboo"
family_harvest "$X87" "$Z87" minecraft:bamboo minecraft:bamboo
echo "bamboo harvest:$FAMILY_DROP x$FAMILY_COUNT (its block table's one pool)"
[ "$FAMILY_COUNT" = 1 ] || fail "the bamboo harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X87" "$Y" "$Z87")
echo "after the bamboo harvest: $line"
[ "$(seed_of "$X87" "$Y" "$Z87")" = minecraft:bamboo ] \
    || fail "the harvest lost the bamboo seed: $line"

say "chorus flower: end_stone + chorus_flower grows, bone meals to ready and harvests its carried table"
ctl setblock "$X88" $((Y - 1)) "$Z88" minecraft:end_stone >/dev/null
place_pot "$X88" "$Y" "$Z88"
insert_slots "$X88" "$Y" "$Z88" minecraft:end_stone minecraft:chorus_flower
line=$(info "$X88" "$Y" "$Z88")
echo "chorus flower readout: $line"
echo "$line" | grep -q "soil=minecraft:end_stone seed=minecraft:chorus_flower" \
    || fail "the chorus flower pot's slots did not take: $line"
required=$(required_of "$X88" "$Y" "$Z88")
echo "chorus flower required growth: $required (chorus_flower.json sets no grow_time, so 1200)"
if [ "$SELFTEST" = crops ]; then
    say "selftest: expect chorus_flower to need something other than 1200 (must fail)"
    [ "$required" != 1200 ] \
        || fail "SELFTEST: chorus_flower on end_stone reads required $required, the value the inversion expected to differ from (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw a required other than 1200"
    exit 1
fi
[ "$required" = 1200 ] || fail "the chorus flower crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X88" "$Y" "$Z88")
ctl wait 40
after=$(growth_of "$X88" "$Y" "$Z88")
delta=$((after - before))
echo "chorus flower growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the chorus flower grew $delta ticks in 40, expected at least 30: is end_stone in the end tag?"
[ "$delta" -le 50 ] || fail "the chorus flower grew $delta ticks in 40, expected at most 50"
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/chorus-flower-pot.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/chorus-flower-pot.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/chorus-flower-pot.png" ]; then
            echo "screenshot: $SHOT_DIR/chorus-flower-pot.png ($(stat -c %s "$SHOT_DIR/chorus-flower-pot.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
family_harvest "$X88" "$Z88" minecraft:chorus_flower minecraft:chorus_fruit minecraft:chorus_flower
echo "chorus flower harvest:$FAMILY_DROP x$FAMILY_COUNT (the carried chorus_flower table)"
[ "$FAMILY_COUNT" -ge 1 ] \
    || fail "the chorus flower harvest gave nothing, expected at least one item from its carried table"
chorus_fruit=$(( $(count_item minecraft:chorus_fruit) + $(dropped_item minecraft:chorus_fruit) ))
echo "chorus fruit after the harvest: $chorus_fruit"
[ "$chorus_fruit" -ge 1 ] \
    || fail "the chorus flower harvest gave no chorus fruit (its carried table's guaranteed pool)"
line=$(info "$X88" "$Y" "$Z88")
echo "after the chorus flower harvest: $line"
[ "$(seed_of "$X88" "$Y" "$Z88")" = minecraft:chorus_flower ] \
    || fail "the harvest lost the chorus flower seed: $line"
cf_growth=$(growth_of "$X88" "$Y" "$Z88")
[ -n "$cf_growth" ] && [ "$cf_growth" -lt 200 ] \
    || fail "the chorus flower pot did not reset after the harvest: $line"
[ "$(ready_of "$X88" "$Y" "$Z88")" = false ] \
    || fail "the chorus flower pot is still ready after the harvest: $line"
say "control: chorus_flower on stone does not grow"
ctl setblock "$X89" $((Y - 1)) "$Z89" minecraft:stone >/dev/null
place_pot "$X89" "$Y" "$Z89"
insert_slots "$X89" "$Y" "$Z89" minecraft:stone minecraft:chorus_flower
line=$(info "$X89" "$Y" "$Z89")
echo "stone control readout: $line"
echo "$line" | grep -q "soil=minecraft:stone seed=minecraft:chorus_flower" \
    || fail "the stone control's slots did not take: $line"
ctl wait 40
stone_growth=$(growth_of "$X89" "$Y" "$Z89")
echo "stone control growth after 40 ticks: $stone_growth"
[ "$stone_growth" = 0 ] \
    || fail "the chorus flower grew on stone ($stone_growth), but stone is not in the end tag"

say "pitcher plant: dirt + pitcher_pod plants the pitcher plant and grows"
grow_row "$X90" "$Z90" minecraft:pitcher_pod "pitcher plant"
family_harvest "$X90" "$Z90" minecraft:pitcher_pod minecraft:pitcher_plant
echo "pitcher plant harvest:$FAMILY_DROP x$FAMILY_COUNT (the produce top-up)"
[ "$FAMILY_COUNT" = 1 ] || fail "the pitcher plant harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X90" "$Y" "$Z90")
echo "after the pitcher plant harvest: $line"
[ "$(seed_of "$X90" "$Y" "$Z90")" = minecraft:pitcher_pod ] \
    || fail "the harvest lost the pitcher pod seed: $line"

say "sea pickle: water bucket + sea_pickle grows and harvests"
ctl setblock "$X91" $((Y - 1)) "$Z91" minecraft:stone >/dev/null
place_pot "$X91" "$Y" "$Z91"
insert_slots "$X91" "$Y" "$Z91" minecraft:water_bucket minecraft:sea_pickle
line=$(info "$X91" "$Y" "$Z91")
echo "sea pickle readout: $line"
echo "$line" | grep -q "soil=minecraft:water_bucket seed=minecraft:sea_pickle" \
    || fail "the sea pickle pot's slots did not take: $line"
required=$(required_of "$X91" "$Y" "$Z91")
echo "sea pickle required growth: $required (sea_pickle.json sets no grow_time, so 1200)"
[ "$required" = 1200 ] || fail "the sea pickle crop needs $required ticks, expected 1200 (its file sets no grow_time)"
before=$(growth_of "$X91" "$Y" "$Z91")
ctl wait 40
after=$(growth_of "$X91" "$Y" "$Z91")
delta=$((after - before))
echo "sea pickle growth over 40 ticks: $before -> $after (+$delta)"
[ "$delta" -ge 30 ] || fail "the sea pickle grew $delta ticks in 40, expected at least 30: is the water bucket in the water tag?"
[ "$delta" -le 50 ] || fail "the sea pickle grew $delta ticks in 40, expected at most 50"
family_harvest "$X91" "$Z91" minecraft:sea_pickle minecraft:sea_pickle
echo "sea pickle harvest:$FAMILY_DROP x$FAMILY_COUNT (the produce top-up: its table is state-gated)"
[ "$FAMILY_COUNT" = 1 ] || fail "the sea pickle harvest gave $FAMILY_COUNT items, expected exactly 1"
line=$(info "$X91" "$Y" "$Z91")
echo "after the sea pickle harvest: $line"
[ "$(seed_of "$X91" "$Y" "$Z91")" = minecraft:sea_pickle ] \
    || fail "the harvest lost the sea pickle seed: $line"

# ---------------------------------------------------------------------------
# The block-drop path: a pot with contents, broken
# ---------------------------------------------------------------------------
say "breaking a pot with contents spills its slots and drops the pot item"
BX=200; BY=102; BZ=200
# The End has no ambient item entities, so every item counted after the break
# is the break's own. The proven Overworld layout is rebuilt there (platform at
# y=100, pot at 102, player at 101) so the same reaches work. The chunks are
# forceloaded first: a /fill into unloaded chunks would leave void, and the
# teleport would drop the player.
ctl command "execute in minecraft:the_end run forceload add $((BX - 8)) $((BZ - 8)) $((BX + 8)) $((BZ + 8))" >/dev/null
ctl command "execute in minecraft:the_end run fill $((BX - 8)) 100 $((BZ - 8)) $((BX + 8)) 100 $((BZ + 8)) minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $((BX - 8)) 101 $((BZ - 8)) $((BX + 8)) 110 $((BZ + 8)) minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s $BX.5 101 $(($BZ + 3)).5" >/dev/null
ctl wait 20 >/dev/null
[ "$(ctl state | jq -r '.dimension')" = "minecraft:the_end" ] \
    || fail "the break phase did not reach The End"
stand_y=$(ctl state | jq -r '.player.position[1]')
echo "  break-phase stand: $(ctl state | jq -c '.player.position')"
[ "${stand_y%.*}" = 101 ] || fail "the break-phase platform did not catch the player (y=$stand_y)"
# No loose items around, and the pot's support block (as place_pot sets it).
ctl command "kill @e[type=minecraft:item,distance=..64]" >/dev/null
ctl setblock "$BX" 101 "$BZ" minecraft:stone >/dev/null
ctl look 180 0 >/dev/null
ctl wait 5 >/dev/null
ctl command "clear @s" >/dev/null
ctl give "$HOPPER" 1 >/dev/null || fail "cannot give the hopper pot for the break phase"
ctl wait 2 >/dev/null
ctl select "$HOPPER" >/dev/null || fail "cannot select the hopper pot"
ctl wait 2 >/dev/null
placed=$(ctl place "$BX" "$BY" "$BZ" --item "$HOPPER" 2>&1) \
    || fail "cannot place the hopper pot for the break phase: $placed"
ctl wait 3 >/dev/null
[ "$(ctl block "$BX" "$BY" "$BZ" | jq -r '.block // ""')" = "$HOPPER" ] \
    || fail "the break-phase hopper pot did not place"
# Plant dirt + wheat seeds through the pot's menu, aiming at the south face
# (the pot's shape is half a block high, so a centre click can miss it).
break_put() { # slot item
    ctl command "clear @s" >/dev/null
    ctl give "$2" 1 >/dev/null || fail "cannot give $2 for the break phase"
    ctl wait 2 >/dev/null
    ctl interact "$BX" "$BY" "$BZ" south >/dev/null || fail "the break-phase menu click failed"
    ctl wait-for screen container --timeout 10 >/dev/null || fail "the break-phase pot opened no menu"
    put_in_slot "$1" "$2"
    ctl close >/dev/null 2>&1 || true
    ctl wait 3 >/dev/null
}
break_put 300 minecraft:dirt
break_put 301 minecraft:wheat_seeds
# Three bone meals reach the cap (required - 20); the pot then ripens on its
# own ticks and the hopper tick harvests into storage.
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null
ctl select 1 >/dev/null || fail "cannot select the bone-meal hotbar slot"
ctl wait 2 >/dev/null
for _ in 1 2 3; do
    ctl interact "$BX" "$BY" "$BZ" south >/dev/null || fail "the break-phase bone meal click failed"
    ctl close >/dev/null 2>&1 || true
    ctl wait 25 >/dev/null
done
ctl wait 40 >/dev/null
empty_hand
ctl interact "$BX" "$BY" "$BZ" south >/dev/null || fail "the break-phase storage menu click failed"
ctl wait-for screen container --timeout 10 >/dev/null || fail "the break-phase storage menu did not open"
stored_wheat=$(storage_count minecraft:wheat)
stored_seeds=$(storage_count minecraft:wheat_seeds)
ctl close >/dev/null 2>&1 || true
ctl wait 2 >/dev/null
echo "the pot's storage before the break: $stored_wheat wheat, $stored_seeds seeds"
[ "$stored_wheat" -ge 1 ] || fail "the break-phase pot harvested no wheat into storage"
# Clear the arena and any pot item the inventory already held, break the pot
# as a survival player (a creative break drops no block item), then read the
# floor.
ctl command "kill @e[type=minecraft:item,distance=..64]" >/dev/null
ctl wait 4 >/dev/null
ctl command "clear @s $HOPPER" >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl wait 3 >/dev/null
ctl break "$BX" "$BY" "$BZ" --timeout 60 >/dev/null || fail "cannot break the hopper pot"
ctl wait 10 >/dev/null
ctl command "gamemode creative @s" >/dev/null
ctl wait 2 >/dev/null
[ "$(ctl block "$BX" "$BY" "$BZ" | jq -r '.block // ""')" = "minecraft:air" ] \
    || fail "the hopper pot did not break"
pot_dropped=$(dropped_item "$HOPPER" 16)
wheat_dropped=$(dropped_item minecraft:wheat 16)
wheat_held=$(count_item minecraft:wheat)
seeds_dropped=$(dropped_item minecraft:wheat_seeds 16)
echo "after the break: $pot_dropped pot item(s), $wheat_dropped wheat on the ground (+ $wheat_held picked up), $seeds_dropped seeds on the ground"
# A frame of the spill, inside this same default leg (hosted exports it as
# e2e-shots-<runid>; read-open after the mirror, then deleted locally).
if [ -n "${SHOT_DIR:-}" ]; then
    if ctl screenshot "$SHOT_DIR/break-spill.png" >/dev/null 2>&1; then
        for _ in $(seq 10); do
            [ -s "$SHOT_DIR/break-spill.png" ] && break
            ctl wait 2 >/dev/null
        done
        if [ -s "$SHOT_DIR/break-spill.png" ]; then
            echo "screenshot: $SHOT_DIR/break-spill.png ($(stat -c %s "$SHOT_DIR/break-spill.png") bytes)"
        else
            echo "screenshot: ctl screenshot wrote no file"
        fi
    else
        echo "screenshot: ctl screenshot failed"
    fi
fi
[ "$pot_dropped" = 1 ] || fail "the broken pot dropped $pot_dropped pot items, expected its own 1"
# The survival breaker can pick the spilled wheat up before the read (the
# break-spill frame shows it in the hotbar), so the item is kept across the
# ground and the inventory; a destroyed stack is still absent from both.
wheat_kept=$((wheat_dropped + wheat_held))
[ "$wheat_kept" -ge "$stored_wheat" ] \
    || fail "the broken pot spilled $wheat_dropped wheat on the ground and $wheat_held in the inventory, expected its stored $stored_wheat"
if [ "$SELFTEST" = break ]; then
    # The counterfactual: if nothing spilled, the assertion above proves nothing.
    [ "$wheat_kept" -eq 0 ] \
        || fail "SELFTEST: the broken pot kept $wheat_kept wheat (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw no spilled wheat"
    exit 1
fi
# Put the same pot item back: it carries nothing, so the pot reads empty (the
# spill branch of upstream, not a carried block_entity_data).
ctl command "tp @s $BX.5 101 $(($BZ + 1)).5" >/dev/null
ctl wait 20 >/dev/null
for _ in $(seq 5); do
    if [ "$(count_item "$HOPPER")" -ge 1 ]; then break; fi
    # The drops can sit just outside the pickup reach of the offset stand
    # (measured boundary flake, run 50489170979): stand in the pot's own
    # column and give the pickup another moment before calling it lost.
    ctl command "tp @s $BX.5 101 $BZ.5" >/dev/null
    ctl wait 10 >/dev/null
done
[ "$(count_item "$HOPPER")" -ge 1 ] || fail "the dropped pot item was not picked up"
ctl command "tp @s $BX.5 101 $(($BZ + 3)).5" >/dev/null
ctl look 180 0 >/dev/null
ctl wait 4 >/dev/null
ctl command "clear @s minecraft:wheat" >/dev/null
# `select` only reaches the hotbar; if the pickup went to a main slot, place a
# fresh pot item instead and say so (the replaced readout is the same claim).
if ! ctl select "$HOPPER" >/dev/null 2>&1; then
    echo "  the picked-up pot is not in the hotbar; placing a fresh one"
    ctl give "$HOPPER" 1 >/dev/null || fail "cannot give a replacement hopper pot"
    ctl wait 2 >/dev/null
    ctl select "$HOPPER" >/dev/null || fail "cannot select the replacement hopper pot"
fi
replaced=$(ctl place "$BX" "$BY" "$BZ" --item "$HOPPER" 2>&1) \
    || fail "cannot replace the hopper pot: $replaced"
ctl wait 3 >/dev/null
line=$(info "$BX" "$BY" "$BZ")
echo "the replaced pot: $line"
echo "$line" | grep -q "soil=none seed=none" || fail "the replaced pot carries its old contents: $line"
# The differential: an empty vanilla chest broken in the same arena drops only
# itself, so the pot's extra items were its contents.
ctl setblock $((BX + 3)) 101 "$BZ" minecraft:chest >/dev/null
ctl wait 3 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl wait 3 >/dev/null
ctl break $((BX + 3)) 101 "$BZ" --timeout 60 >/dev/null || fail "cannot break the differential chest"
ctl wait 10 >/dev/null
ctl command "gamemode creative @s" >/dev/null
ctl wait 2 >/dev/null
chest_dropped=$(dropped_item minecraft:chest 16)
echo "the empty chest beside it dropped: $chest_dropped chest item(s)"
[ "$chest_dropped" = 1 ] || fail "the differential chest dropped $chest_dropped items, expected only itself"
# The counter's own negative control: with the arena cleared, the same read
# answers 0, so the counts above were the entities and not a constant.
ctl command "kill @e[type=minecraft:item,distance=..64]" >/dev/null
ctl wait 4 >/dev/null
cleared_pot=$(dropped_item "$HOPPER" 16)
cleared_wheat=$(dropped_item minecraft:wheat 16)
echo "after clearing the arena: $cleared_pot pot item(s), $cleared_wheat wheat on the ground"
{ [ "$cleared_pot" = 0 ] && [ "$cleared_wheat" = 0 ]; } \
    || fail "the item counter still reads items after the arena was cleared"
ctl command "execute in minecraft:the_end run forceload remove $((BX - 8)) $((BZ - 8)) $((BX + 8)) $((BZ + 8))" >/dev/null

if [ "$SELFTEST" = basic ]; then
    # The slice-1 counterfactual: the no-soil pot must have harvested.
    # Isolate the selftest from the scenario that ran before it. The harvest
    # above pops its wheat at X1 with a 10-tick pickup delay and the player
    # stands one block away, so the wheat is usually *in the inventory* by now
    # (the 2026-11-10 run read "wheat in inventory 1, wheat on the ground 0"
    # here and exited "SELFTEST unexpectedly saw 1 wheat": a contaminated
    # checker, not a no-soil harvest). Clear the inventory and the arena's
    # dropped items (Overworld, item entities within 24 blocks of the platform
    # only, so nothing unrelated is touched), then assert the pre-state is
    # clean — after that the click below is the only possible source of wheat,
    # so the verdict is the pot's and not the scenario's.
    say "selftest: isolate the player and the arena before the impossible assertion"
    ctl command "clear @s" >/dev/null || fail "SELFTEST: cannot clear the player inventory"
    ctl command "execute in minecraft:overworld run kill @e[type=minecraft:item,x=$PX,y=101,z=$PZ,distance=..24]" >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
    wheat=$(count_item minecraft:wheat)
    left=$(dropped_item minecraft:wheat)
    echo "selftest isolation: wheat in inventory $wheat, wheat on the ground $left"
    { [ "$wheat" = 0 ] && [ "$left" = 0 ]; } \
        || fail "SELFTEST: the arena is not isolated ($wheat wheat held, $left on the ground)"
    say "selftest: expect the no-soil pot to have harvested (must fail)"
    ctl interact "$X2" "$Y" "$Z2" >/dev/null || true
    ctl wait 8
    wheat=$(count_item minecraft:wheat)
    [ "$wheat" -ge 1 ] || fail "SELFTEST: the no-soil pot harvested nothing (the check is alive) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw $wheat wheat"
    exit 1
fi

echo "PASS: the basic pot grows soil+seed crops on its own tick (not a random tick), a wrong soil or a non-crop seed does not grow, bone meal forces growth, and a click harvests the mature crop's loot and resets; a waxed pot planted with dirt and wheat seed never grows over 200 ticks while the basic pot beside it grows, and bone meal does nothing to it; the hopper pot crafts from hopper + pot, places, joins #botanypots:botany_pots, opens its fifteen slots, harvests itself into the twelve storage slots, exports them into the container below, pops an overflow instead of destroying it, the basic pot does not self-harvest, and an Efficiency V iron hoe in slot 2 shortens the required growth (1200 to 960) and takes one damage per self-harvest; a glazed hopper pot places, joins the tag, opens its fifteen slots, harvests itself into storage and exports it into the chest below, and so does a concrete hopper pot; a concrete waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal, and so does a coloured terracotta hopper pot (self-harvest into storage, export into the chest below); a coloured terracotta waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal; a glazed terracotta waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal; a brick waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal; /botanypots info is operator-only: a level-0 LAN guest is refused while /help and a /msg to the owner still answer that same guest, the owner's /list names the guest, and the world's owner still reads the pot; a hopper pot with a harvest in storage broken by a survival player spills its slots as item entities and drops its own pot item (a replaced pot reads empty), while an empty vanilla chest broken beside it drops only itself; a pot's saved growth, soil and seed survive a save-and-relaunch of the world (a sand pot's bone-mealed counter reads back exactly, a ready dirt pot reads ready with its comparator at 15 again), while a freshly placed pot reads empty; a pot clicked with a hoe turns its dirt soil to farmland (required 1200 -> 1090) and wears the hoe by one, a shovel flattens it to a dirt path, a water-bucket soil becomes stone under a lava bucket (and freezes the crop) and lava-bucket soil becomes obsidian under a water bucket, while a stick click changes nothing, and a cactus planted on sand grows at the 1200 default, harvests cactus and resets the pot; a sugar cane planted on sand or on dirt grows at the 1200 default (the jar's either soil ingredient), harvests sugar cane and resets the pot keeping its seed; a dandelion planted in dirt grows at the 1200 default, harvests dandelion and resets the pot keeping its seed; a pumpkin planted in dirt grows at the 1200 default and its harvest yields a pumpkin (the jar's pumpkin table, not the stem's seed table), resets the pot and keeps the seed; a torchflower planted in dirt from its seeds or from the flower itself grows at the 1200 default, harvests torchflower and resets the pot keeping the planted seed; the cave vines planted from glow berries grow on dirt at the 1200 default and harvest exactly one glow berry while a stone control stays at 0, and the twisting vine on nylium, the weeping vine on netherrack and the glow lichen on dirt each grow, the glow lichen harvesting its carried table and keeping its seed; the short grass and the fern grow on dirt at the 1200 default and harvest their carried grass and ferns tables (one alternative each) while a stone control stays at 0, and seagrass grows on a water bucket and harvests its carried table"
