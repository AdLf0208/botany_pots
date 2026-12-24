#!/usr/bin/env python3
"""Craft the Botany Pots hopper-pot recipe in a real crafting table.

Called by tools/e2e.sh with the open game's control socket. Uses the harness's
crafting grid (`ctl screen`: slots 100-108 row-major, result 200), gives the
ingredients, and asserts:

1. one `minecraft:hopper` + one `botanypots:terracotta_botany_pot` -> one
   `botanypots:terracotta_hopper_botany_pot` (the jar's shapeless recipe), the
   crafted stack reaches the inventory, and both ingredients were consumed;
2. control: the pot alone crafts nothing (the recipe needs both);
3. control: the hopper alone crafts nothing;
4. the white glazed hopper pot: hopper + white glazed basic pot -> one
   `botanypots:white_glazed_terracotta_hopper_botany_pot`, ingredients consumed,
   with the white glazed basic pot alone as the control;
5. the white concrete hopper pot: hopper + white concrete basic pot -> one
   `botanypots:white_concrete_hopper_botany_pot`, ingredients consumed, with
   the white concrete basic pot alone as the control;
6. the white concrete waxed pot: honeycomb + white concrete basic pot -> one
   `botanypots:white_concrete_waxed_botany_pot`, ingredients consumed, with
   the white concrete basic pot alone as the control;
7. the white terracotta hopper pot: hopper + white terracotta basic pot -> one
   `botanypots:white_terracotta_hopper_botany_pot`, ingredients consumed, with
   the white terracotta basic pot alone as the control;
8. the white terracotta waxed pot: honeycomb + white terracotta basic pot -> one
   `botanypots:white_terracotta_waxed_botany_pot`, ingredients consumed, with
   the white terracotta basic pot alone as the control;
9. the stone bricks pot: 5 stone bricks + flower pot -> one
   `botanypots:stone_bricks_botany_pot`, ingredients consumed, with stone
   bricks alone as the control;
10. the stone bricks hopper pot: hopper + stone bricks basic pot -> one
    `botanypots:stone_bricks_hopper_botany_pot`, ingredients consumed, with the
    stone bricks basic pot alone as the control;
11. the stone bricks waxed pot: honeycomb + stone bricks basic pot -> one
    `botanypots:stone_bricks_waxed_botany_pot`, ingredients consumed, with the
    stone bricks basic pot alone as the control.

The table is replaced before every case, so a failed/untaken result cannot leak
into the next grid. Exits 1 with the observed result on the first mismatch.
"""
import json
import subprocess
import sys

HOPPER = "minecraft:hopper"
POT = "botanypots:terracotta_botany_pot"
HOPPER_POT = "botanypots:terracotta_hopper_botany_pot"
WAXED_POT = "botanypots:terracotta_waxed_botany_pot"
WHITE_POT = "botanypots:white_terracotta_botany_pot"
WHITE_GLAZED_POT = "botanypots:white_glazed_terracotta_botany_pot"
WHITE_CONCRETE_POT = "botanypots:white_concrete_botany_pot"
WHITE_GLAZED_HOPPER = "botanypots:white_glazed_terracotta_hopper_botany_pot"
WHITE_CONCRETE_HOPPER = "botanypots:white_concrete_hopper_botany_pot"
WHITE_CONCRETE_WAXED = "botanypots:white_concrete_waxed_botany_pot"
WHITE_COLOURED_HOPPER = "botanypots:white_terracotta_hopper_botany_pot"
WHITE_COLOURED_WAXED = "botanypots:white_terracotta_waxed_botany_pot"
WHITE_GLAZED_WAXED = "botanypots:white_glazed_terracotta_waxed_botany_pot"
STONE_BRICKS_POT = "botanypots:stone_bricks_botany_pot"
STONE_BRICKS_HOPPER = "botanypots:stone_bricks_hopper_botany_pot"
STONE_BRICKS_WAXED = "botanypots:stone_bricks_waxed_botany_pot"


def main():
    sock, ctl, x, y, z = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]

    def run(*args):
        out = subprocess.run([ctl, "--socket", sock, *args], text=True, capture_output=True)
        try:
            return json.loads(out.stdout)
        except json.JSONDecodeError:
            raise SystemExit(f"ctl {' '.join(args)}: {out.stdout}{out.stderr}")

    def wait(ticks=4):
        run("wait", str(ticks))

    def slots():
        screen = run("screen")
        if "slots" not in screen:
            raise SystemExit(f"no menu is open: {screen}")
        return screen["slots"]

    def find(item):
        for slot in slots():
            if slot.get("item") == item:
                return slot["slot"]
        raise SystemExit(f"missing ingredient {item} in the inventory")

    def result():
        """The result slot's stack, or None: an empty slot has `item: null`."""
        stack = [s for s in slots() if s["slot"] == 200]
        if not stack or not stack[0].get("item"):
            return None
        return stack[0]

    def place(item, targets):
        slot = find(item)
        run("click-slot", str(slot))
        wait(1)
        for target in targets:
            run("click-slot", str(target), "right")
            wait(1)
        run("click-slot", str(slot))
        wait(2)

    def setup(items):
        try:
            run("close")
        except SystemExit:
            pass
        wait(5)
        # Replace the table so its block entity, and therefore the crafting
        # grid, is fresh for this case.
        run("setblock", x, y, z, "minecraft:air")
        run("setblock", x, y, z, "minecraft:crafting_table")
        wait(2)
        # The caller's teleport can be swallowed while the inventory screen is
        # still closing (the control `tp` is client-side); a server `/tp` moves
        # the player even then. Y stays an integer.
        print("debug tp:", run("command", f"tp @s {float(x) - 0.5} {y} {float(z) + 0.5}"))
        wait(3)
        run("command", "clear @s")
        for item, count in items:
            run("give", item, str(count))
        wait(3)
        wait()
        print("debug interact:", run("interact", x, y, z))
        wait(5)

    failures = []

    # 1. The basic pot's own shaped recipe: 4 terracotta + 1 flower pot in the
    #    jar's pattern (`"M M" / "MPM" / " M "`), so every carried recipe is
    #    crafted, not just the hopper pot's.
    # The pattern has five M cells ("M M" / "MPM" / " M "), not four.
    setup([("minecraft:terracotta", 5), ("minecraft:flower_pot", 1)])
    place("minecraft:terracotta", ["100", "102", "103", "105", "107"])
    place("minecraft:flower_pot", ["104"])
    got = result()
    print("terracotta + flower pot ->", json.dumps(got))
    if not got or got.get("item") != POT or got.get("count") != 1:
        failures.append(f"the basic pot's recipe crafted {got}, expected 1 {POT}")
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(POT, 0)
        left = counts.get("minecraft:terracotta", 0) + counts.get("minecraft:flower_pot", 0)
        print(f"inventory: {made} botany pot, {left} ingredients left")
        if made < 1:
            failures.append(f"the crafted botany pot reached the inventory as {made}, not 1")
        if left:
            failures.append(f"the pot recipe did not consume its ingredients ({left} left)")

    # 2. The hopper pot's recipe: hopper + botany pot -> one hopper pot.
    setup([(HOPPER, 1), (POT, 1)])
    place(HOPPER, ["100"])
    place(POT, ["101"])
    got = result()
    print("hopper + botany pot ->", json.dumps(got))
    if not got or got.get("item") != HOPPER_POT or got.get("count") != 1:
        failures.append(f"hopper + botany pot crafted {got}, expected 1 {HOPPER_POT}")
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(HOPPER_POT, 0)
        left_pot = counts.get(POT, 0)
        left_hopper = counts.get(HOPPER, 0)
        print(
            f"inventory: {made} hopper pot, {left_pot} pot, {left_hopper} hopper"
        )
        if made < 1:
            failures.append(f"the crafted hopper pot reached the inventory as {made}, not 1")
        if left_pot or left_hopper:
            failures.append(
                f"the recipe did not consume its ingredients ({left_pot} pot, {left_hopper} hopper left)"
            )

    # 3. The waxed pot's recipe: honeycomb + botany pot -> one waxed pot.
    setup([("minecraft:honeycomb", 1), (POT, 1)])
    place("minecraft:honeycomb", ["100"])
    place(POT, ["101"])
    got = result()
    print("honeycomb + botany pot ->", json.dumps(got))
    if not got or got.get("item") != WAXED_POT or got.get("count") != 1:
        failures.append(f"honeycomb + botany pot crafted {got}, expected 1 {WAXED_POT}")
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WAXED_POT, 0)
        left_pot = counts.get(POT, 0)
        left_honeycomb = counts.get("minecraft:honeycomb", 0)
        print(
            f"inventory: {made} waxed pot, {left_pot} pot, {left_honeycomb} honeycomb"
        )
        if made < 1:
            failures.append(f"the crafted waxed pot reached the inventory as {made}, not 1")
        if left_pot or left_honeycomb:
            failures.append(
                f"the waxed recipe did not consume its ingredients ({left_pot} pot, {left_honeycomb} honeycomb left)"
            )

    # 4. The white coloured pot's shaped recipe: 5 white terracotta + 1 flower
    #    pot in the same pattern as the basic pot's.
    setup([("minecraft:white_terracotta", 5), ("minecraft:flower_pot", 1)])
    place("minecraft:white_terracotta", ["100", "102", "103", "105", "107"])
    place("minecraft:flower_pot", ["104"])
    got = result()
    print("white terracotta + flower pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_POT or got.get("count") != 1:
        failures.append(f"the white pot's recipe crafted {got}, expected 1 {WHITE_POT}")
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_POT, 0)
        left = counts.get("minecraft:white_terracotta", 0) + counts.get("minecraft:flower_pot", 0)
        print(f"inventory: {made} white pot, {left} ingredients left")
        if made < 1:
            failures.append(f"the crafted white pot reached the inventory as {made}, not 1")
        if left:
            failures.append(f"the white pot recipe did not consume its ingredients ({left} left)")

    # 5. Control: white terracotta alone is not the white pot's recipe.
    setup([("minecraft:white_terracotta", 1)])
    place("minecraft:white_terracotta", ["100"])
    got = result()
    print("white terracotta alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"white terracotta alone crafted {got['item']} x{got['count']}")

    # 6. Control: honeycomb alone is not the waxed pot's recipe.
    setup([("minecraft:honeycomb", 1)])
    place("minecraft:honeycomb", ["100"])
    got = result()
    print("honeycomb alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"honeycomb alone crafted {got['item']} x{got['count']}")

    # 5. Control: the pot alone is not the hopper pot's recipe.
    setup([(POT, 1)])
    place(POT, ["100"])
    got = result()
    print("botany pot alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"the pot alone crafted {got['item']} x{got['count']}")

    # 6. Control: the hopper alone is not the hopper pot's recipe.
    setup([(HOPPER, 1)])
    place(HOPPER, ["100"])
    got = result()
    print("hopper alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"the hopper alone crafted {got['item']} x{got['count']}")

    # 7. The white glazed pot's shaped recipe: 5 white glazed terracotta + 1
    #    flower pot in the same pattern as the basic pot's.
    setup([("minecraft:white_glazed_terracotta", 5), ("minecraft:flower_pot", 1)])
    place("minecraft:white_glazed_terracotta", ["100", "102", "103", "105", "107"])
    place("minecraft:flower_pot", ["104"])
    got = result()
    print("white glazed terracotta + flower pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_GLAZED_POT or got.get("count") != 1:
        failures.append(
            f"the white glazed pot's recipe crafted {got}, expected 1 {WHITE_GLAZED_POT}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_GLAZED_POT, 0)
        left = counts.get("minecraft:white_glazed_terracotta", 0) + counts.get(
            "minecraft:flower_pot", 0
        )
        print(f"inventory: {made} white glazed pot, {left} ingredients left")
        if made < 1:
            failures.append(
                f"the crafted white glazed pot reached the inventory as {made}, not 1"
            )
        if left:
            failures.append(
                f"the white glazed pot recipe did not consume its ingredients ({left} left)"
            )

    # 8. Control: white glazed terracotta alone is not the white glazed pot's recipe.
    setup([("minecraft:white_glazed_terracotta", 1)])
    place("minecraft:white_glazed_terracotta", ["100"])
    got = result()
    print("white glazed terracotta alone ->", json.dumps(got))
    if got is not None:
        failures.append(
            f"white glazed terracotta alone crafted {got['item']} x{got['count']}"
        )

    # 9. The white concrete pot's shaped recipe: 5 white concrete + 1 flower pot
    #    in the same pattern as the basic pot's.
    setup([("minecraft:white_concrete", 5), ("minecraft:flower_pot", 1)])
    place("minecraft:white_concrete", ["100", "102", "103", "105", "107"])
    place("minecraft:flower_pot", ["104"])
    got = result()
    print("white concrete + flower pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_CONCRETE_POT or got.get("count") != 1:
        failures.append(
            f"the white concrete pot's recipe crafted {got}, expected 1 {WHITE_CONCRETE_POT}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_CONCRETE_POT, 0)
        left = counts.get("minecraft:white_concrete", 0) + counts.get("minecraft:flower_pot", 0)
        print(f"inventory: {made} white concrete pot, {left} ingredients left")
        if made < 1:
            failures.append(
                f"the crafted white concrete pot reached the inventory as {made}, not 1"
            )
        if left:
            failures.append(
                f"the white concrete pot recipe did not consume its ingredients ({left} left)"
            )

    # 10. Control: white concrete alone is not the white concrete pot's recipe.
    setup([("minecraft:white_concrete", 1)])
    place("minecraft:white_concrete", ["100"])
    got = result()
    print("white concrete alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"white concrete alone crafted {got['item']} x{got['count']}")

    # 11. The white glazed hopper pot's recipe: hopper + white glazed basic pot
    #     -> one glazed hopper pot (the jar's shapeless recipe).
    setup([(HOPPER, 1), (WHITE_GLAZED_POT, 1)])
    place(HOPPER, ["100"])
    place(WHITE_GLAZED_POT, ["101"])
    got = result()
    print("hopper + white glazed pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_GLAZED_HOPPER or got.get("count") != 1:
        failures.append(
            f"hopper + white glazed pot crafted {got}, expected 1 {WHITE_GLAZED_HOPPER}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_GLAZED_HOPPER, 0)
        left_pot = counts.get(WHITE_GLAZED_POT, 0)
        left_hopper = counts.get(HOPPER, 0)
        print(
            f"inventory: {made} glazed hopper pot, {left_pot} glazed pot, {left_hopper} hopper"
        )
        if made < 1:
            failures.append(
                f"the crafted glazed hopper pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_hopper:
            failures.append(
                f"the glazed hopper recipe did not consume its ingredients ({left_pot} glazed pot, {left_hopper} hopper left)"
            )

    # 12. Control: the white glazed basic pot alone is not the glazed hopper recipe.
    setup([(WHITE_GLAZED_POT, 1)])
    place(WHITE_GLAZED_POT, ["100"])
    got = result()
    print("white glazed pot alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"the white glazed pot alone crafted {got['item']} x{got['count']}")

    # 13. The white concrete hopper pot's recipe: hopper + white concrete basic
    #     pot -> one concrete hopper pot (the jar's shapeless recipe).
    setup([(HOPPER, 1), (WHITE_CONCRETE_POT, 1)])
    place(HOPPER, ["100"])
    place(WHITE_CONCRETE_POT, ["101"])
    got = result()
    print("hopper + white concrete pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_CONCRETE_HOPPER or got.get("count") != 1:
        failures.append(
            f"hopper + white concrete pot crafted {got}, expected 1 {WHITE_CONCRETE_HOPPER}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_CONCRETE_HOPPER, 0)
        left_pot = counts.get(WHITE_CONCRETE_POT, 0)
        left_hopper = counts.get(HOPPER, 0)
        print(
            f"inventory: {made} concrete hopper pot, {left_pot} concrete pot, {left_hopper} hopper"
        )
        if made < 1:
            failures.append(
                f"the crafted concrete hopper pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_hopper:
            failures.append(
                f"the concrete hopper recipe did not consume its ingredients ({left_pot} concrete pot, {left_hopper} hopper left)"
            )

    # 14. Control: the white concrete basic pot alone is not the concrete hopper recipe.
    setup([(WHITE_CONCRETE_POT, 1)])
    place(WHITE_CONCRETE_POT, ["100"])
    got = result()
    print("white concrete pot alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"the white concrete pot alone crafted {got['item']} x{got['count']}")

    # 15. The white concrete waxed pot's recipe: honeycomb + white concrete
    #     basic pot -> one concrete waxed pot (the jar's shapeless recipe).
    setup([("minecraft:honeycomb", 1), (WHITE_CONCRETE_POT, 1)])
    place("minecraft:honeycomb", ["100"])
    place(WHITE_CONCRETE_POT, ["101"])
    got = result()
    print("honeycomb + white concrete pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_CONCRETE_WAXED or got.get("count") != 1:
        failures.append(
            f"honeycomb + white concrete pot crafted {got}, expected 1 {WHITE_CONCRETE_WAXED}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_CONCRETE_WAXED, 0)
        left_pot = counts.get(WHITE_CONCRETE_POT, 0)
        left_honeycomb = counts.get("minecraft:honeycomb", 0)
        print(
            f"inventory: {made} concrete waxed pot, {left_pot} concrete pot, {left_honeycomb} honeycomb"
        )
        if made < 1:
            failures.append(
                f"the crafted concrete waxed pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_honeycomb:
            failures.append(
                f"the concrete waxed recipe did not consume its ingredients ({left_pot} concrete pot, {left_honeycomb} honeycomb left)"
            )

    # 16. Control: the white concrete basic pot alone is not the waxed recipe.
    setup([(WHITE_CONCRETE_POT, 1)])
    place(WHITE_CONCRETE_POT, ["100"])
    got = result()
    print("white concrete pot alone (waxed) ->", json.dumps(got))
    if got is not None:
        failures.append(f"the white concrete pot alone crafted {got['item']} x{got['count']}")

    # 17. The white terracotta hopper pot's recipe: hopper + white terracotta
    #     basic pot -> one coloured hopper pot (the jar's shapeless recipe).
    setup([(HOPPER, 1), (WHITE_POT, 1)])
    place(HOPPER, ["100"])
    place(WHITE_POT, ["101"])
    got = result()
    print("hopper + white terracotta pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_COLOURED_HOPPER or got.get("count") != 1:
        failures.append(
            f"hopper + white terracotta pot crafted {got}, expected 1 {WHITE_COLOURED_HOPPER}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_COLOURED_HOPPER, 0)
        left_pot = counts.get(WHITE_POT, 0)
        left_hopper = counts.get(HOPPER, 0)
        print(
            f"inventory: {made} coloured hopper pot, {left_pot} white terracotta pot, {left_hopper} hopper"
        )
        if made < 1:
            failures.append(
                f"the crafted coloured hopper pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_hopper:
            failures.append(
                f"the coloured hopper recipe did not consume its ingredients ({left_pot} white terracotta pot, {left_hopper} hopper left)"
            )

    # 18. Control: the white terracotta basic pot alone is not the coloured
    #     hopper recipe.
    setup([(WHITE_POT, 1)])
    place(WHITE_POT, ["100"])
    got = result()
    print("white terracotta pot alone (coloured hopper) ->", json.dumps(got))
    if got is not None:
        failures.append(f"the white terracotta pot alone crafted {got['item']} x{got['count']}")

    # 19. The white terracotta waxed pot's recipe: honeycomb + white terracotta
    #     basic pot -> one coloured waxed pot (the jar's shapeless recipe).
    setup([("minecraft:honeycomb", 1), (WHITE_POT, 1)])
    place("minecraft:honeycomb", ["100"])
    place(WHITE_POT, ["101"])
    got = result()
    print("honeycomb + white terracotta pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_COLOURED_WAXED or got.get("count") != 1:
        failures.append(
            f"honeycomb + white terracotta pot crafted {got}, expected 1 {WHITE_COLOURED_WAXED}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_COLOURED_WAXED, 0)
        left_pot = counts.get(WHITE_POT, 0)
        left_honeycomb = counts.get("minecraft:honeycomb", 0)
        print(
            f"inventory: {made} coloured waxed pot, {left_pot} white terracotta pot, {left_honeycomb} honeycomb"
        )
        if made < 1:
            failures.append(
                f"the crafted coloured waxed pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_honeycomb:
            failures.append(
                f"the coloured waxed recipe did not consume its ingredients ({left_pot} white terracotta pot, {left_honeycomb} honeycomb left)"
            )

    # 20. Control: the white terracotta basic pot alone is not the coloured
    #     waxed recipe.
    setup([(WHITE_POT, 1)])
    place(WHITE_POT, ["100"])
    got = result()
    print("white terracotta pot alone (coloured waxed) ->", json.dumps(got))
    if got is not None:
        failures.append(f"the white terracotta pot alone crafted {got['item']} x{got['count']}")

    # 21. The white glazed waxed pot's recipe: honeycomb + white glazed basic
    #     pot -> one glazed waxed pot (the jar's shapeless recipe).
    setup([("minecraft:honeycomb", 1), (WHITE_GLAZED_POT, 1)])
    place("minecraft:honeycomb", ["100"])
    place(WHITE_GLAZED_POT, ["101"])
    got = result()
    print("honeycomb + white glazed pot ->", json.dumps(got))
    if not got or got.get("item") != WHITE_GLAZED_WAXED or got.get("count") != 1:
        failures.append(
            f"honeycomb + white glazed pot crafted {got}, expected 1 {WHITE_GLAZED_WAXED}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(WHITE_GLAZED_WAXED, 0)
        left_pot = counts.get(WHITE_GLAZED_POT, 0)
        left_honeycomb = counts.get("minecraft:honeycomb", 0)
        print(
            f"inventory: {made} glazed waxed pot, {left_pot} white glazed pot, {left_honeycomb} honeycomb"
        )
        if made < 1:
            failures.append(
                f"the crafted glazed waxed pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_honeycomb:
            failures.append(
                f"the glazed waxed recipe did not consume its ingredients ({left_pot} white glazed pot, {left_honeycomb} honeycomb left)"
            )

    # 22. Control: the white glazed basic pot alone is not the glazed waxed recipe.
    setup([(WHITE_GLAZED_POT, 1)])
    place(WHITE_GLAZED_POT, ["100"])
    got = result()
    print("white glazed pot alone (glazed waxed) ->", json.dumps(got))
    if got is not None:
        failures.append(f"the white glazed pot alone crafted {got['item']} x{got['count']}")

    # 23. The stone bricks pot's shaped recipe: 5 stone bricks + 1 flower pot in
    #     the basic pot's pattern.
    setup([("minecraft:stone_bricks", 5), ("minecraft:flower_pot", 1)])
    place("minecraft:stone_bricks", ["100", "102", "103", "105", "107"])
    place("minecraft:flower_pot", ["104"])
    got = result()
    print("stone bricks + flower pot ->", json.dumps(got))
    if not got or got.get("item") != STONE_BRICKS_POT or got.get("count") != 1:
        failures.append(
            f"the stone bricks pot's recipe crafted {got}, expected 1 {STONE_BRICKS_POT}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(STONE_BRICKS_POT, 0)
        left = counts.get("minecraft:stone_bricks", 0) + counts.get("minecraft:flower_pot", 0)
        print(f"inventory: {made} stone bricks pot, {left} ingredients left")
        if made < 1:
            failures.append(
                f"the crafted stone bricks pot reached the inventory as {made}, not 1"
            )
        if left:
            failures.append(
                f"the stone bricks pot recipe did not consume its ingredients ({left} left)"
            )

    # 24. Control: stone bricks alone are not the stone bricks pot's recipe.
    setup([("minecraft:stone_bricks", 1)])
    place("minecraft:stone_bricks", ["100"])
    got = result()
    print("stone bricks alone ->", json.dumps(got))
    if got is not None:
        failures.append(f"stone bricks alone crafted {got['item']} x{got['count']}")

    # 25. The stone bricks hopper pot's recipe: hopper + stone bricks basic pot
    #     -> one stone bricks hopper pot (the jar's shapeless recipe).
    setup([(HOPPER, 1), (STONE_BRICKS_POT, 1)])
    place(HOPPER, ["100"])
    place(STONE_BRICKS_POT, ["101"])
    got = result()
    print("hopper + stone bricks pot ->", json.dumps(got))
    if not got or got.get("item") != STONE_BRICKS_HOPPER or got.get("count") != 1:
        failures.append(
            f"hopper + stone bricks pot crafted {got}, expected 1 {STONE_BRICKS_HOPPER}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(STONE_BRICKS_HOPPER, 0)
        left_pot = counts.get(STONE_BRICKS_POT, 0)
        left_hopper = counts.get(HOPPER, 0)
        print(
            f"inventory: {made} stone bricks hopper pot, {left_pot} stone bricks pot, {left_hopper} hopper"
        )
        if made < 1:
            failures.append(
                f"the crafted stone bricks hopper pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_hopper:
            failures.append(
                f"the stone bricks hopper recipe did not consume its ingredients ({left_pot} stone bricks pot, {left_hopper} hopper left)"
            )

    # 26. Control: the stone bricks basic pot alone is not the brick hopper recipe.
    setup([(STONE_BRICKS_POT, 1)])
    place(STONE_BRICKS_POT, ["100"])
    got = result()
    print("stone bricks pot alone (brick hopper) ->", json.dumps(got))
    if got is not None:
        failures.append(f"the stone bricks pot alone crafted {got['item']} x{got['count']}")

    # 27. The stone bricks waxed pot's recipe: honeycomb + stone bricks basic
    #     pot -> one brick waxed pot (the jar's shapeless recipe).
    setup([("minecraft:honeycomb", 1), (STONE_BRICKS_POT, 1)])
    place("minecraft:honeycomb", ["100"])
    place(STONE_BRICKS_POT, ["101"])
    got = result()
    print("honeycomb + stone bricks pot ->", json.dumps(got))
    if not got or got.get("item") != STONE_BRICKS_WAXED or got.get("count") != 1:
        failures.append(
            f"honeycomb + stone bricks pot crafted {got}, expected 1 {STONE_BRICKS_WAXED}"
        )
    else:
        run("click-slot", "200")
        wait(5)
        run("click-slot", "9")
        wait(3)
        counts = run("inventory")["counts"]
        made = counts.get(STONE_BRICKS_WAXED, 0)
        left_pot = counts.get(STONE_BRICKS_POT, 0)
        left_honeycomb = counts.get("minecraft:honeycomb", 0)
        print(
            f"inventory: {made} brick waxed pot, {left_pot} stone bricks pot, {left_honeycomb} honeycomb"
        )
        if made < 1:
            failures.append(
                f"the crafted brick waxed pot reached the inventory as {made}, not 1"
            )
        if left_pot or left_honeycomb:
            failures.append(
                f"the brick waxed recipe did not consume its ingredients ({left_pot} stone bricks pot, {left_honeycomb} honeycomb left)"
            )

    # 28. Control: the stone bricks basic pot alone is not the brick waxed recipe.
    setup([(STONE_BRICKS_POT, 1)])
    place(STONE_BRICKS_POT, ["100"])
    got = result()
    print("stone bricks pot alone (brick waxed) ->", json.dumps(got))
    if got is not None:
        failures.append(f"the stone bricks pot alone crafted {got['item']} x{got['count']}")

    run("close")
    wait(3)
    if failures:
        for failure in failures:
            print(f"FAIL: {failure}", file=sys.stderr)
        raise SystemExit(1)
    print(
        "recipe PASS: terracotta + flower pot craft 1 botany pot, hopper + botany pot craft 1 "
        "hopper pot, honeycomb + botany pot craft 1 waxed pot, white terracotta + flower pot "
        "craft 1 white pot, white glazed terracotta + flower pot craft 1 white glazed pot, "
        "white concrete + flower pot craft 1 white concrete pot, hopper + white glazed pot "
        "craft 1 white glazed hopper pot and hopper + white concrete pot craft 1 white "
        "concrete hopper pot, honeycomb + white concrete pot crafts 1 white concrete "
        "waxed pot, honeycomb + white terracotta pot crafts 1 white terracotta waxed pot, "
        "honeycomb + white glazed pot crafts 1 white glazed waxed pot, "
        "stone bricks + flower pot crafts 1 stone bricks pot, "
        "hopper + stone bricks pot crafts 1 stone bricks hopper pot, "
        "honeycomb + stone bricks pot crafts 1 stone bricks waxed pot, "
        "all consuming their ingredients; pot-alone, hopper-alone, honeycomb-alone, "
        "white-terracotta-alone, white-glazed-terracotta-alone, white-concrete-alone, "
        "white-glazed-pot-alone, white-concrete-pot-alone, white-concrete-pot-alone "
        "waxed, white-terracotta-pot-alone waxed and white-glazed-pot-alone glazed "
        "waxed and stone-bricks-alone and stone-bricks-pot-alone controls stay empty"
    )


if __name__ == "__main__":
    main()
