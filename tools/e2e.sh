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

CLONE=${CLONE:-$(cd "$(dirname "$0")/.." && pwd)}
# The port root is this script's parent directory in both layouts (campaign
# ports/botanypots locally, the author-repo root hosted); honour a PORT env
# override. (gh-slice's old PORT adaptation assumed the hosted CLONE is the
# port root, which dropped the repo directory and broke the manifest check.)
PORT=${PORT:-$(cd "$(dirname "$0")/.." && pwd)}
# The control binary is shared at the campaign pin it was published for; it must
# speak the same protocol as GAME, so point CTL at a horizon-ctl built from the
# game's own build when one is published for it. The game is the launcher build
# carrying this package.
CTL=${CTL:-$CLONE/ports/_shared/bin/horizon-11cd443/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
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
fail() { echo "FAIL: $*" >&2; exit 1; }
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
    "$CTL" --socket "$SOCK" launch "${args[@]}"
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
bone_meal_to_ready "$X22" "$Y" "$Z22"
[ "$(ready_of "$X22" "$Y" "$Z22")" = true ] || fail "the nether wart pot is not ready after bone meal"
# A bone-meal click at the cap falls through to the menu; close it so the
# harvest click cannot land on a screen instead of the pot.
ctl close >/dev/null 2>&1 || true
ctl wait 2 >/dev/null
# Click with a stick in hand: use_item_on always runs for a held item, and a
# ready basic pot harvests before the held item is even looked at. An
# empty-hand click is the fallback (it can land on the menu instead).
ctl command "clear @s" >/dev/null
ctl give minecraft:stick 1 >/dev/null || fail "cannot give the harvest stick"
ctl select minecraft:stick >/dev/null || fail "cannot select the harvest stick"
ctl wait 2 >/dev/null
# A server tp: the client-side one can be swallowed after a menu was open.
ctl command "tp @s $X22.5 101 $(($Z22 + 1)).5" >/dev/null
ctl wait 4 >/dev/null
before_wart=$(( $(count_item minecraft:nether_wart) + $(dropped_item minecraft:nether_wart) ))
ctl interact "$X22" "$Y" "$Z22" >/dev/null || fail "the nether wart harvest click failed"
ctl wait 20
wart=$(count_item minecraft:nether_wart)
wart_dropped=$(dropped_item minecraft:nether_wart)
echo "nether wart harvest (stick in hand): $before_wart -> $((wart + wart_dropped)) (inventory $wart, ground $wart_dropped)"
if [ $((wart + wart_dropped)) -le "$before_wart" ]; then
    say "the stick click gave nothing; retrying with an empty hand"
    echo "  chat around the click: $(ctl messages 6 | jq -r '.chat[]' 2>/dev/null | tr '\n' '|')"
    ctl close >/dev/null 2>&1 || true
    ctl command "clear @s" >/dev/null
    ctl wait 2 >/dev/null
    ctl interact "$X22" "$Y" "$Z22" >/dev/null || fail "the nether wart harvest click (empty hand) failed"
    ctl wait 20
    wart=$(count_item minecraft:nether_wart)
    wart_dropped=$(dropped_item minecraft:nether_wart)
fi
echo "nether wart harvest: in inventory $wart, on the ground $wart_dropped"
line=$(info "$X22" "$Y" "$Z22")
echo "after the nether wart harvest: $line"
[ $((wart + wart_dropped)) -ge 1 ] || fail "the nether wart harvest gave 0 nether wart, expected at least 1"
[ "$(seed_of "$X22" "$Y" "$Z22")" = "minecraft:nether_wart" ] || fail "the harvest lost the nether wart seed: $line"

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
seeds_dropped=$(dropped_item minecraft:wheat_seeds 16)
echo "after the break: $pot_dropped pot item(s), $wheat_dropped wheat, $seeds_dropped seeds on the ground"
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
[ "$wheat_dropped" -ge "$stored_wheat" ] \
    || fail "the broken pot spilled $wheat_dropped wheat, expected its stored $stored_wheat"
if [ "$SELFTEST" = break ]; then
    # The counterfactual: if nothing spilled, the assertion above proves nothing.
    [ "$wheat_dropped" -eq 0 ] \
        || fail "SELFTEST: the broken pot spilled $wheat_dropped wheat (the check is alive) (selftest: must fail)"
    echo "SELFTEST unexpectedly saw no spilled wheat"
    exit 1
fi
# Put the same pot item back: it carries nothing, so the pot reads empty (the
# spill branch of upstream, not a carried block_entity_data).
ctl command "tp @s $BX.5 101 $(($BZ + 1)).5" >/dev/null
ctl wait 20 >/dev/null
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

echo "PASS: the basic pot grows soil+seed crops on its own tick (not a random tick), a wrong soil or a non-crop seed does not grow, bone meal forces growth, and a click harvests the mature crop's loot and resets; a waxed pot planted with dirt and wheat seed never grows over 200 ticks while the basic pot beside it grows, and bone meal does nothing to it; the hopper pot crafts from hopper + pot, places, joins #botanypots:botany_pots, opens its fifteen slots, harvests itself into the twelve storage slots, exports them into the container below, pops an overflow instead of destroying it, the basic pot does not self-harvest, and an Efficiency V iron hoe in slot 2 shortens the required growth (1200 to 960) and takes one damage per self-harvest; a glazed hopper pot places, joins the tag, opens its fifteen slots, harvests itself into storage and exports it into the chest below, and so does a concrete hopper pot; a concrete waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal, and so does a coloured terracotta hopper pot (self-harvest into storage, export into the chest below); a coloured terracotta waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal; a glazed terracotta waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal; a brick waxed pot places, joins the tag, never grows beside a growing basic pot and takes no bone meal; /botanypots info is operator-only: a level-0 LAN guest is refused while /help and a /msg to the owner still answer that same guest, the owner's /list names the guest, and the world's owner still reads the pot; a hopper pot with a harvest in storage broken by a survival player spills its slots as item entities and drops its own pot item (a replaced pot reads empty), while an empty vanilla chest broken beside it drops only itself; a pot's saved growth, soil and seed survive a save-and-relaunch of the world (a sand pot's bone-mealed counter reads back exactly, a ready dirt pot reads ready with its comparator at 15 again), while a freshly placed pot reads empty; a pot clicked with a hoe turns its dirt soil to farmland (required 1200 -> 1090) and wears the hoe by one, a shovel flattens it to a dirt path, a water-bucket soil becomes stone under a lava bucket (and freezes the crop) and lava-bucket soil becomes obsidian under a water bucket, while a stick click changes nothing"
