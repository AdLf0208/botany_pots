// The botany pot's pure engine: which crop a seed grows, how much soil and a
// harvest tool shorten the growth, when the pot is ready, what bone meal adds
// and how many times a harvest rolls.
//
// Game-free: the build script's block-entity tick, the interaction hook and
// the command are thin adapters over these functions, and the same file is the
// standalone library's `cargo test` target.
//
// Read from Botany Pots 21.1.44 (`BotanyPotBlockEntity.tickPot`,
// `Helpers.getRequiredGrowthTicks` / `determineRollCount`, `BasicCrop`,
// `BasicSoil`, `BasicFertilizer`). See `../FINDINGS.md`.

/// The suffix every botany pot block id ends with (`botanypots:terracotta_botany_pot`).
const POT_SUFFIX: &str = "_botany_pot";

/// The suffix a hopper pot's id ends with (`botanypots:terracotta_hopper_botany_pot`).
const HOPPER_POT_SUFFIX: &str = "_hopper_botany_pot";

/// The suffix a waxed pot's id ends with (`botanypots:terracotta_waxed_botany_pot`).
const WAXED_POT_SUFFIX: &str = "_waxed_botany_pot";

/// A basic pot's slots: soil then seed (`AbstractBotanyPotBlockEntity`).
pub const BASIC_SLOT_COUNT: usize = 2;

/// A hopper pot's slots: soil, seed, tool, and twelve storage slots.
pub const SLOT_COUNT: usize = 15;

/// The soil slot, in both pots.
pub const SOIL_SLOT: usize = 0;
/// The seed slot, in both pots.
pub const SEED_SLOT: usize = 1;
/// The harvest-tool slot: a hopper pot only.
pub const TOOL_SLOT: usize = 2;
/// The first storage slot: a hopper pot's twelve output slots.
pub const STORAGE_FIRST: usize = 3;

/// The twelve storage slots a hopper pot auto-harvests into and exports from
/// (`STORAGE_SLOTS = IntStream.range(3, SLOT_COUNT)`).
#[must_use]
pub fn storage_slots() -> std::ops::Range<usize> {
    STORAGE_FIRST..SLOT_COUNT
}

/// A crop's `grow_time` when its data file does not set one (`BasicCrop.Properties.growTime`).
pub const DEFAULT_GROW_TIME: u32 = 1200;

/// The soil tag `BasicCrop` uses when a crop names none.
pub const DEFAULT_SOIL_TAG: &str = "botanypots:soil/dirt";

/// `minecraft:farmland`'s growth modifier in the jar's own soil data.
pub const FARMLAND_GROWTH_MODIFIER: f32 = 0.10;

/// `Gameplay.efficiency_growth_modifier`: growth added per efficiency level.
pub const EFFICIENCY_GROWTH_MODIFIER: f32 = 0.05;

/// `bone_meal.json`'s ranged growth (`min`..=`max`).
pub const BONE_MEAL_MIN: u32 = 400;
pub const BONE_MEAL_MAX: u32 = 600;
/// `BasicFertilizer`'s default cooldown, in ticks.
pub const BONE_MEAL_COOLDOWN: u32 = 20;
/// Bone meal never grows a pot past `required - 20`.
pub const BONE_MEAL_MARGIN: u32 = 20;

/// A crop and what a pot does with its seed (`BlockDerivedCrop` + `BasicCrop`).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Crop {
    /// The item planted in the seed slot.
    pub seed: &'static str,
    /// The block whose loot table a harvest rolls.
    pub block: &'static str,
    /// The item a mature break of `block` drops (`BlockStateDrops`' state-gated
    /// pool). The SDK's `roll_loot` cannot pass a block state, so the port names
    /// the produce here instead (see `notes.md`, "Gaps").
    pub produce: &'static str,
    /// The `age` whose state is harvested.
    pub mature_age: u32,
    /// Ticks the crop needs at a growth modifier of 1 (`BasicCrop.growTime`).
    pub grow_time: u32,
    /// The item tag the pot's soil must be in (`BasicCrop.soil`).
    pub soil_tag: &'static str,
    /// `BasicCrop.baseYield`.
    pub base_yield: f32,
    /// `BasicCrop.yieldScale`.
    pub yield_scale: f32,
}

/// The vanilla crops the jar's own `data/botanypots/recipe/minecraft/crop/`
/// files define, with each one's seed and harvest state.
pub const CROPS: [Crop; 5] = [
    Crop {
        seed: "minecraft:wheat_seeds",
        block: "minecraft:wheat",
        produce: "minecraft:wheat",
        mature_age: 7,
        grow_time: DEFAULT_GROW_TIME,
        soil_tag: DEFAULT_SOIL_TAG,
        base_yield: 1.0,
        yield_scale: 1.0,
    },
    Crop {
        seed: "minecraft:carrot",
        block: "minecraft:carrots",
        produce: "minecraft:carrot",
        mature_age: 7,
        grow_time: DEFAULT_GROW_TIME,
        soil_tag: DEFAULT_SOIL_TAG,
        base_yield: 1.0,
        yield_scale: 1.0,
    },
    Crop {
        seed: "minecraft:potato",
        block: "minecraft:potatoes",
        produce: "minecraft:potato",
        mature_age: 7,
        grow_time: DEFAULT_GROW_TIME,
        soil_tag: DEFAULT_SOIL_TAG,
        base_yield: 1.0,
        yield_scale: 1.0,
    },
    Crop {
        seed: "minecraft:beetroot_seeds",
        block: "minecraft:beetroots",
        produce: "minecraft:beetroot",
        mature_age: 3,
        grow_time: DEFAULT_GROW_TIME,
        soil_tag: DEFAULT_SOIL_TAG,
        base_yield: 1.0,
        yield_scale: 1.0,
    },
    // nether_wart.json: the soul-sand tag (soul sand and soul soil are carried
    // in it), no grow_time override, so BasicCrop's 1200-tick default.
    Crop {
        seed: "minecraft:nether_wart",
        block: "minecraft:nether_wart",
        produce: "minecraft:nether_wart",
        mature_age: 3,
        grow_time: DEFAULT_GROW_TIME,
        soil_tag: "botanypots:soil/soul_sand",
        base_yield: 1.0,
        yield_scale: 1.0,
    },
];

/// Whether `block` is a botany pot of this mod.
#[must_use]
pub fn is_pot(block: &str) -> bool {
    block.starts_with("botanypots:") && block.ends_with(POT_SUFFIX)
}

/// Whether `block` is a waxed pot: the pot that never grows, is never
/// fertilised and never harvests (`PotType.WAXED` — "Does not tick or have
/// any other logic", its `useItemOn` is skipped entirely).
#[must_use]
pub fn is_waxed_pot(block: &str) -> bool {
    block.starts_with("botanypots:") && block.ends_with(WAXED_POT_SUFFIX)
}

/// Whether `block` is a hopper pot: the pot that harvests on its own tick and
/// exports its twelve storage slots downwards (`PotType.HOPPER`).
#[must_use]
pub fn is_hopper_pot(block: &str) -> bool {
    block.starts_with("botanypots:") && block.ends_with(HOPPER_POT_SUFFIX)
}

/// The crop `seed` plants, if this slice knows it.
#[must_use]
pub fn crop_for_seed(seed: &str) -> Option<&'static Crop> {
    CROPS.iter().find(|crop| crop.seed == seed)
}

/// The growth modifier `soil` contributes: `minecraft:farmland` +0.10, every
/// other dirt-family item 0 (`BasicSoil`'s default in the jar's data).
#[must_use]
pub fn soil_growth_modifier(soil: &str) -> f32 {
    if soil == "minecraft:farmland" {
        FARMLAND_GROWTH_MODIFIER
    } else {
        0.0
    }
}

/// How a pot-interaction recipe names the held item or a soil: one item id or
/// an item tag (`Ingredient`'s two shapes in the jar's own data).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Ingredient {
    /// One exact item id.
    Item(&'static str),
    /// An item tag (`#minecraft:hoes`), matched by the game's merged tag.
    Tag(&'static str),
}

impl Ingredient {
    /// Whether `id` is this ingredient: equal for an item, and in the tag for a
    /// tag (`in_tag` answers the game's membership test for the same item).
    #[must_use]
    pub fn accepts(self, id: &str, in_tag: &dyn Fn(&str) -> bool) -> bool {
        match self {
            Self::Item(want) => id == want,
            Self::Tag(tag) => in_tag(tag),
        }
    }
}

/// What a pot interaction does to the held stack (`damage_held` first,
/// `consume_held` otherwise, as the jar's codec defaults them).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum HeldUse {
    /// `damage_held`, the default: one durability, as `hurtAndBreak(1)`.
    Damage,
    /// `consume_held`: one item leaves the hand.
    Consume,
    /// Neither flag: the held stack is untouched.
    Keep,
}

/// One carried pot interaction (`BasicPotInteraction`): the held item used on
/// a pot whose soil is one of `soils` replaces that soil with `new_soil`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct PotInteraction {
    /// `held_item`.
    pub held: Ingredient,
    /// `soil_item`: one ingredient or a list of them.
    pub soils: &'static [Ingredient],
    /// `new_soil`'s item id.
    pub new_soil: &'static str,
    /// `extra_drops`' compiled item ids (the jar's rooted-dirt table drops one
    /// hanging roots).
    pub extra_drops: &'static [&'static str],
    /// What the interaction does to the held stack.
    pub held_use: HeldUse,
}

/// The six interaction recipes the jar's own data files define, in the jar's
/// file order (no two rules can match one held item and soil together, so the
/// order decides nothing).
pub const POT_INTERACTIONS: [PotInteraction; 6] = [
    // flatten_dirt_path.json
    PotInteraction {
        held: Ingredient::Tag("minecraft:shovels"),
        soils: &[
            Ingredient::Item("minecraft:grass_block"),
            Ingredient::Item("minecraft:dirt"),
            Ingredient::Item("minecraft:podzol"),
            Ingredient::Item("minecraft:coarse_dirt"),
            Ingredient::Item("minecraft:mycelium"),
            Ingredient::Item("minecraft:rooted_dirt"),
        ],
        new_soil: "minecraft:dirt_path",
        extra_drops: &[],
        held_use: HeldUse::Damage,
    },
    // lava_to_obsidian.json
    PotInteraction {
        held: Ingredient::Item("minecraft:water_bucket"),
        soils: &[Ingredient::Item("minecraft:lava_bucket")],
        new_soil: "minecraft:obsidian",
        extra_drops: &[],
        held_use: HeldUse::Damage,
    },
    // till_coarse_dirt.json
    PotInteraction {
        held: Ingredient::Tag("minecraft:hoes"),
        soils: &[Ingredient::Item("minecraft:coarse_dirt")],
        new_soil: "minecraft:dirt",
        extra_drops: &[],
        held_use: HeldUse::Damage,
    },
    // till_farmland.json
    PotInteraction {
        held: Ingredient::Tag("minecraft:hoes"),
        soils: &[Ingredient::Item("minecraft:dirt")],
        new_soil: "minecraft:farmland",
        extra_drops: &[],
        held_use: HeldUse::Damage,
    },
    // till_rooted_dirt.json: its extra_drops names the jar's loot table, whose
    // one pool drops one minecraft:hanging_roots
    PotInteraction {
        held: Ingredient::Tag("minecraft:hoes"),
        soils: &[Ingredient::Item("minecraft:rooted_dirt")],
        new_soil: "minecraft:dirt",
        extra_drops: &["minecraft:hanging_roots"],
        held_use: HeldUse::Damage,
    },
    // water_to_stone.json
    PotInteraction {
        held: Ingredient::Item("minecraft:lava_bucket"),
        soils: &[Ingredient::Item("minecraft:water_bucket")],
        new_soil: "minecraft:stone",
        extra_drops: &[],
        held_use: HeldUse::Damage,
    },
];

impl PotInteraction {
    /// Whether this rule is `held` used on a pot holding `soil`.
    fn matches(
        &self,
        held: &str,
        held_in_tag: &dyn Fn(&str) -> bool,
        soil: &str,
        soil_in_tag: &dyn Fn(&str) -> bool,
    ) -> bool {
        self.held.accepts(held, held_in_tag)
            && self
                .soils
                .iter()
                .any(|test| test.accepts(soil, soil_in_tag))
    }
}

/// The interaction `held` used on a pot holding `soil` matches, if any.
#[must_use]
pub fn pot_interaction(
    held: &str,
    held_in_tag: &dyn Fn(&str) -> bool,
    soil: &str,
    soil_in_tag: &dyn Fn(&str) -> bool,
) -> Option<&'static PotInteraction> {
    POT_INTERACTIONS
        .iter()
        .find(|rule| rule.matches(held, held_in_tag, soil, soil_in_tag))
}

/// Ticks a crop needs with `soil_modifier` added to the global 1.0
/// (`Helpers.getRequiredGrowthTicks`: `floor(cropTime / modifier)`).
#[must_use]
pub fn required_growth_ticks(grow_time: u32, soil_modifier: f32) -> u32 {
    let modifier = 1.0 + soil_modifier.max(0.0);
    let ticks = (f64::from(grow_time) / f64::from(modifier)).floor();
    (ticks.max(1.0) as u32).max(1)
}

/// The growth modifier a harvest tool contributes (`Helpers.efficiencyModifier`):
/// the highest `increase_pot_growth` enchantment level (`minecraft:efficiency`
/// upstream) times `efficiency_growth_modifier` (0.05, `Gameplay.java`), plus
/// the tool stack's `botanypots:growth` attribute value.
#[must_use]
pub fn tool_growth_modifier(efficiency_level: u32, growth_attribute: f32) -> f32 {
    efficiency_level as f32 * EFFICIENCY_GROWTH_MODIFIER + growth_attribute
}

/// Ticks a crop needs with soil and tool modifiers (`Helpers.getRequiredGrowthTicks`).
#[must_use]
pub fn required_growth_ticks_with_tool(
    grow_time: u32,
    soil_modifier: f32,
    tool_modifier: f32,
) -> u32 {
    let modifier = 1.0 + soil_modifier.max(0.0) + tool_modifier.max(0.0);
    let ticks = (f64::from(grow_time) / f64::from(modifier)).floor();
    (ticks.max(1.0) as u32).max(1)
}

/// The comparator strength a pot publishes (`BotanyPotBlockEntity.updateComparatorLevel`):
/// 15 once the crop is ready, otherwise `Mth.ceil(14f * growth / required)`, and 0
/// while the pot holds no crop (`required == 0`).
///
/// The integer ceiling is the same function as upstream's float one:
/// `ceil(14 * growth / required)`.
#[must_use]
pub fn comparator_signal(growth: u32, required: u32, ready: bool) -> i32 {
    if ready {
        return 15;
    }
    if required == 0 {
        return 0;
    }
    let scaled = 14 * u64::from(growth);
    let steps = scaled.div_ceil(u64::from(required));
    i32::try_from(steps).unwrap_or(15).clamp(0, 15)
}

/// What one self-harvest does to the harvest tool (`hurtAndBreak(1)` guarded by
/// `damage_harvest_tool` and the `negate_harvest_damage` tag).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ToolDamage {
    /// No damage: no tool, or a tool with no durability.
    Unchanged,
    /// The tool took one damage: its new damage value.
    Damaged(u32),
    /// The tool reached its durability and broke: the slot empties.
    Broken,
}

/// One harvest's damage to a tool at `damage` of `max_damage` (0 = undamageable).
#[must_use]
pub fn tool_damage_step(damage: u32, max_damage: u32) -> ToolDamage {
    if max_damage == 0 {
        return ToolDamage::Unchanged;
    }
    let next = damage.saturating_add(1);
    if next >= max_damage {
        ToolDamage::Broken
    } else {
        ToolDamage::Damaged(next)
    }
}

/// The pot's growth counter (`BotanyPotBlockEntity.growthTime`).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Growth {
    ticks: u32,
}

impl Growth {
    #[must_use]
    pub const fn new() -> Self {
        Self { ticks: 0 }
    }

    /// A counter loaded from a block entity's saved growth.
    #[must_use]
    pub const fn from_ticks(ticks: u32) -> Self {
        let mut growth = Self::new();
        growth.set_ticks(ticks);
        growth
    }

    pub const fn set_ticks(&mut self, ticks: u32) {
        self.ticks = ticks;
    }

    #[must_use]
    pub const fn ticks(&self) -> u32 {
        self.ticks
    }

    pub const fn reset(&mut self) {
        self.ticks = 0;
    }

    /// The pot's tick: one more tick of growth, never past `required` (the
    /// counter is only read through `is_ready`, so clamping changes nothing
    /// and keeps the menu's 16-bit data slot in range).
    ///
    /// Returns whether the pot is ready to harvest.
    pub const fn tick(&mut self, required: u32) -> bool {
        if self.ticks < required {
            self.ticks += 1;
        }
        self.ticks >= required
    }

    #[must_use]
    pub const fn is_ready(&self, required: u32) -> bool {
        self.ticks >= required
    }
}

/// What one bone meal does to `current` growth (`BasicFertilizer.apply`):
/// `min(current + amount, required - BONE_MEAL_MARGIN)`. `None` when the pot
/// cannot be fertilised (`required <= 20`, or already at the cap).
#[must_use]
pub fn bone_meal_step(current: u32, required: u32, amount: u32) -> Option<u32> {
    if required <= BONE_MEAL_MARGIN {
        return None;
    }
    let cap = required - BONE_MEAL_MARGIN;
    if current >= cap {
        return None;
    }
    Some(current.saturating_add(amount).min(cap))
}

/// The total yield of a harvest (`Helpers.getTotalYield`): the crop's base
/// yield plus each modifier scaled by its `yield_scale`.
#[must_use]
pub fn total_yield(crop: &Crop, soil_modifier: f32, tool_modifier: f32) -> f32 {
    crop.base_yield + crop.yield_scale * (soil_modifier + tool_modifier)
}

/// How many times the harvest rolls (`Helpers.determineRollCount`): `floor`
/// guaranteed rolls, plus one when a `roll` in `[0, 1)` beats the remainder.
#[must_use]
pub fn roll_count(chance: f32, roll: f32) -> u32 {
    if !chance.is_finite() || chance <= 0.0 {
        return 0;
    }
    let guaranteed = chance.floor() as u32;
    let remainder = chance - chance.floor();
    guaranteed + u32::from(roll < remainder)
}

/// What one storage slot holds, as the hopper pot's insert rule needs it.
///
/// The glue decides `Merge` by asking the game whether the slot's stack is the
/// drop's item with the same components; a slot holding anything else is
/// `Blocked` and skipped, never overwritten.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Held {
    /// Nothing: the slot takes a whole stack.
    Empty,
    /// The drop's item and components: it merges up to the stack limit.
    Merge { count: u32 },
    /// Another item, or the same item with other components: skipped.
    Blocked,
}

/// Where the items of one harvest drop went, and how many did not fit.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Insertion {
    /// `(slot, count)` in the order the rule filled them.
    pub into: Vec<(usize, u32)>,
    /// How many items did not fit. The caller pops them at the pot.
    pub left: u32,
}

/// The hopper pot's insert rule (`IGameplayHelper.addItem`): one pass in slot
/// order — a matching slot is topped up, the first empty slot takes what is
/// left, and a slot holding anything else is skipped. Answers what did not fit.
///
/// Upstream returns the remainder to a `Consumer` that discards it, which loses
/// the harvest when all twelve slots are full; [`Insertion::left`] is what the
/// port pops at the pot instead (see `notes.md`, "Upstream defects fixed").
#[must_use]
pub fn plan_insert(slots: &[Held], count: u32, max: u32) -> Insertion {
    let mut left = count;
    let mut into = Vec::new();
    if max == 0 {
        return Insertion { into, left };
    }
    for (index, slot) in slots.iter().enumerate() {
        if left == 0 {
            break;
        }
        match *slot {
            Held::Blocked => {}
            Held::Merge { count: held } => {
                let room = max.saturating_sub(held);
                let moved = left.min(room);
                if moved > 0 {
                    into.push((index, moved));
                    left -= moved;
                }
            }
            Held::Empty => {
                let moved = left.min(max);
                into.push((index, moved));
                left -= moved;
            }
        }
    }
    Insertion { into, left }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_pot_predicate_accepts_only_botany_pots() {
        assert!(is_pot("botanypots:terracotta_botany_pot"));
        assert!(is_pot("botanypots:white_terracotta_hopper_botany_pot"));
        assert!(!is_pot("botanypots:botany_pot_table"));
        assert!(!is_pot("minecraft:flower_pot"));
        assert!(!is_pot("othermod:terracotta_botany_pot"));
    }

    #[test]
    fn the_four_vanilla_crops_map_their_seed_items() {
        assert_eq!(
            crop_for_seed("minecraft:wheat_seeds").map(|crop| crop.block),
            Some("minecraft:wheat")
        );
        assert_eq!(
            crop_for_seed("minecraft:carrot").map(|crop| crop.block),
            Some("minecraft:carrots")
        );
        assert_eq!(
            crop_for_seed("minecraft:potato").map(|crop| crop.block),
            Some("minecraft:potatoes")
        );
        assert_eq!(
            crop_for_seed("minecraft:beetroot_seeds").map(|crop| crop.mature_age),
            Some(3)
        );
        assert!(crop_for_seed("minecraft:stick").is_none());
    }

    #[test]
    fn nether_wart_grows_on_the_soul_sand_tag_at_its_default_grow_time() {
        // nether_wart.json: block minecraft:nether_wart, soil #botanypots:soil/soul_sand,
        // and no grow_time/yield override (BasicCrop's defaults: 1200 ticks, yield 1).
        let crop = crop_for_seed("minecraft:nether_wart").expect("the jar's nether_wart crop");
        assert_eq!(crop.block, "minecraft:nether_wart");
        assert_eq!(crop.produce, "minecraft:nether_wart");
        assert_eq!(crop.mature_age, 3, "the nether wart block's age runs 0..=3");
        assert_eq!(crop.grow_time, DEFAULT_GROW_TIME);
        assert_eq!(crop.soil_tag, "botanypots:soil/soul_sand");
        assert_eq!(
            required_growth_ticks(crop.grow_time, soil_growth_modifier("minecraft:soul_sand")),
            1200,
            "soul sand adds no growth modifier, so the default 1200 stands"
        );
    }

    #[test]
    fn farmland_is_the_only_soil_with_a_growth_modifier() {
        assert_eq!(soil_growth_modifier("minecraft:farmland"), 0.10);
        assert_eq!(soil_growth_modifier("minecraft:dirt"), 0.0);
        assert_eq!(soil_growth_modifier("minecraft:sand"), 0.0);
    }

    #[test]
    fn the_required_growth_divides_by_the_modifier() {
        assert_eq!(required_growth_ticks(DEFAULT_GROW_TIME, 0.0), 1200);
        assert_eq!(required_growth_ticks(DEFAULT_GROW_TIME, 0.10), 1090);
        assert_eq!(required_growth_ticks(100, 0.0), 100);
        // A modifier that would make the division zero still costs one tick.
        assert_eq!(required_growth_ticks(0, 0.0), 1);
    }

    #[test]
    fn the_tool_modifier_is_five_points_per_efficiency_level_plus_the_attribute() {
        // `Gameplay.efficiency_growth_modifier` is 0.05 per level.
        assert_eq!(tool_growth_modifier(5, 0.0), 0.25);
        assert_eq!(tool_growth_modifier(1, 0.0), 0.05);
        assert_eq!(tool_growth_modifier(0, 0.0), 0.0, "no tool, no modifier");
        assert_eq!(tool_growth_modifier(3, 0.5), 0.65);
    }

    #[test]
    fn required_growth_divides_by_soil_and_tool_modifiers_together() {
        assert_eq!(required_growth_ticks_with_tool(1200, 0.0, 0.0), 1200);
        assert_eq!(required_growth_ticks_with_tool(1200, 0.0, 0.25), 960);
        assert_eq!(required_growth_ticks_with_tool(1200, 0.10, 0.25), 888);
    }

    #[test]
    fn a_self_harvest_damages_the_tool_once_and_breaks_it_at_its_durability() {
        assert_eq!(tool_damage_step(0, 250), ToolDamage::Damaged(1));
        assert_eq!(tool_damage_step(10, 250), ToolDamage::Damaged(11));
        assert_eq!(tool_damage_step(249, 250), ToolDamage::Broken);
        assert_eq!(tool_damage_step(250, 250), ToolDamage::Broken);
        assert_eq!(
            tool_damage_step(0, 0),
            ToolDamage::Unchanged,
            "an undamageable tool takes none"
        );
    }

    #[test]
    fn growth_advances_one_tick_at_a_time_and_stops_at_ready() {
        let mut growth = Growth::new();
        assert_eq!(growth.ticks(), 0);
        assert!(!growth.is_ready(3));
        assert!(!growth.tick(3));
        assert!(!growth.tick(3));
        assert!(growth.tick(3));
        assert_eq!(growth.ticks(), 3);
        // Further ticks do not run the counter past what it needs.
        assert!(growth.tick(3));
        assert_eq!(growth.ticks(), 3);
        growth.reset();
        assert_eq!(growth.ticks(), 0);
    }

    #[test]
    fn bone_meal_adds_a_ranged_amount_and_caps_below_ready() {
        assert_eq!(bone_meal_step(0, 1200, 500), Some(500));
        assert_eq!(bone_meal_step(800, 1200, 500), Some(1180));
        assert_eq!(bone_meal_step(1180, 1200, 500), None);
        assert_eq!(bone_meal_step(0, 20, 500), None);
        assert_eq!(bone_meal_step(0, 21, 500), Some(1));
    }

    #[test]
    fn yield_rolls_are_whole_plus_a_chance() {
        assert_eq!(roll_count(1.0, 0.0), 1);
        assert_eq!(roll_count(1.5, 0.4), 2);
        assert_eq!(roll_count(1.5, 0.6), 1);
        assert_eq!(roll_count(0.5, 0.6), 0);
        assert_eq!(roll_count(0.5, 0.4), 1);
        assert_eq!(roll_count(0.0, 0.0), 0);
    }

    #[test]
    fn total_yield_scales_each_modifier_by_the_crop() {
        let crop = &CROPS[0];
        assert_eq!(total_yield(crop, 0.0, 0.0), 1.0);
        assert_eq!(total_yield(crop, 0.25, 0.25), 1.5);
        let half_scale = Crop {
            yield_scale: 0.5,
            ..*crop
        };
        assert_eq!(total_yield(&half_scale, 0.5, 0.0), 1.25);
    }

    #[test]
    fn every_crop_names_the_produce_a_mature_break_drops() {
        // The crop block's own loot table is state-gated (the recorded
        // `roll_loot` gap), so the port names the produce itself, exactly as
        // the mature state's table pool would.
        assert_eq!(
            crop_for_seed("minecraft:wheat_seeds").unwrap().produce,
            "minecraft:wheat"
        );
        assert_eq!(
            crop_for_seed("minecraft:carrot").unwrap().produce,
            "minecraft:carrot"
        );
        assert_eq!(
            crop_for_seed("minecraft:potato").unwrap().produce,
            "minecraft:potato"
        );
        assert_eq!(
            crop_for_seed("minecraft:beetroot_seeds").unwrap().produce,
            "minecraft:beetroot"
        );
        // Carrots and potatoes plant the item they yield, so only the block
        // and the produce differ for those two; the seed is the produce.
        assert_eq!(
            crop_for_seed("minecraft:carrot").unwrap().seed,
            "minecraft:carrot"
        );
    }

    #[test]
    fn the_hopper_predicate_accepts_only_hopper_pots() {
        assert!(is_hopper_pot("botanypots:terracotta_hopper_botany_pot"));
        assert!(is_hopper_pot(
            "botanypots:white_terracotta_hopper_botany_pot"
        ));
        assert!(!is_hopper_pot("botanypots:terracotta_botany_pot"));
        assert!(!is_hopper_pot("botanypots:terracotta_waxed_botany_pot"));
        assert!(!is_hopper_pot("othermod:terracotta_hopper_botany_pot"));
        // A hopper pot is still a pot, so the readout answers on it.
        assert!(is_pot("botanypots:terracotta_hopper_botany_pot"));
    }

    #[test]
    fn the_waxed_predicate_accepts_only_waxed_pots() {
        assert!(is_waxed_pot("botanypots:terracotta_waxed_botany_pot"));
        assert!(is_waxed_pot("botanypots:white_terracotta_waxed_botany_pot"));
        assert!(!is_waxed_pot("botanypots:terracotta_botany_pot"));
        assert!(!is_waxed_pot("botanypots:terracotta_hopper_botany_pot"));
        assert!(!is_waxed_pot("othermod:terracotta_waxed_botany_pot"));
        // A waxed pot is still a pot, so the readout answers on it.
        assert!(is_pot("botanypots:terracotta_waxed_botany_pot"));
    }

    #[test]
    fn the_hopper_pot_has_fifteen_slots_and_twelve_of_storage() {
        assert_eq!(BASIC_SLOT_COUNT, 2, "the basic pot's soil and seed");
        assert_eq!(SLOT_COUNT, 15, "upstream's AbstractBotanyPotBlockEntity");
        assert_eq!([SOIL_SLOT, SEED_SLOT, TOOL_SLOT], [0, 1, 2]);
        assert_eq!(
            storage_slots().collect::<Vec<_>>(),
            (3..15).collect::<Vec<_>>(),
            "STORAGE_SLOTS is IntStream.range(3, SLOT_COUNT)"
        );
        assert_eq!(storage_slots().len(), 12, "a 4x3 grid");
    }

    #[test]
    fn a_drop_merges_into_a_matching_slot_it_reaches_before_an_empty_one() {
        // `IGameplayHelper.addItem` is one pass in slot order: a matching slot it
        // reaches first is topped up, and the first empty slot it reaches takes the
        // rest. Slots after the drop is placed are never touched.
        let slots = [
            Held::Blocked,
            Held::Merge { count: 60 },
            Held::Empty,
            Held::Empty,
        ];
        let plan = plan_insert(&slots, 8, 64);
        assert_eq!(
            plan.into,
            vec![(1, 4), (2, 4)],
            "4 top up slot 1 to 64, then 4 go into the next empty slot"
        );
        assert_eq!(plan.left, 0);
    }

    #[test]
    fn an_empty_slot_before_a_matching_one_takes_the_whole_drop() {
        // Upstream's single pass, not a merge-everywhere-first rule: the first empty
        // slot wins even when a later slot holds the same item.
        let plan = plan_insert(&[Held::Empty, Held::Merge { count: 60 }], 8, 64);
        assert_eq!(plan.into, vec![(0, 8)]);
        assert_eq!(plan.left, 0);
    }

    #[test]
    fn a_blocked_slot_is_skipped_and_a_full_storage_leaves_the_remainder() {
        let slots = [Held::Blocked, Held::Merge { count: 64 }, Held::Empty];
        let plan = plan_insert(&slots, 65, 64);
        assert_eq!(plan.into, vec![(2, 64)]);
        assert_eq!(
            plan.left, 1,
            "the remainder is what the caller pops at the pot"
        );
    }

    #[test]
    fn nothing_moves_without_room_or_a_drop() {
        assert_eq!(
            plan_insert(&[Held::Empty], 0, 64),
            Insertion {
                into: Vec::new(),
                left: 0
            }
        );
        assert_eq!(
            plan_insert(&[Held::Empty], 5, 0),
            Insertion {
                into: Vec::new(),
                left: 5
            },
            "an item with no stack limit takes nothing"
        );
        assert_eq!(
            plan_insert(&[], 5, 64),
            Insertion {
                into: Vec::new(),
                left: 5
            }
        );
    }

    #[test]
    fn the_comparator_signal_is_fourteen_steps_of_progress_and_fifteen_when_ready() {
        // `BotanyPotBlockEntity.updateComparatorLevel`: 15 once ready, else
        // `Mth.ceil(14f * growth / required)`, and 0 with no crop.
        assert_eq!(comparator_signal(0, 1200, false), 0);
        assert_eq!(comparator_signal(1, 1200, false), 1, "ceil(14/1200)");
        assert_eq!(comparator_signal(600, 1200, false), 7, "exactly half");
        assert_eq!(
            comparator_signal(601, 1200, false),
            8,
            "just over half rounds up"
        );
        assert_eq!(
            comparator_signal(1200, 1200, false),
            14,
            "at required but not flagged ready is still the scaled value"
        );
        assert_eq!(
            comparator_signal(1200, 1200, true),
            15,
            "ready is always 15"
        );
        assert_eq!(comparator_signal(0, 0, false), 0, "no crop reads 0");
        assert_eq!(comparator_signal(5000, 1200, false), 15, "clamped to 15");
    }

    /// The new soil of the interaction `held` on `soil` matches, if any.
    fn soil_after(
        held: &str,
        held_tag: &dyn Fn(&str) -> bool,
        soil: &str,
        soil_tag: &dyn Fn(&str) -> bool,
    ) -> Option<&'static str> {
        pot_interaction(held, held_tag, soil, soil_tag).map(|rule| rule.new_soil)
    }

    #[test]
    fn the_six_carried_pot_interactions_swap_the_soil_they_name() {
        let hoes = |tag: &str| tag == "minecraft:hoes";
        let shovels = |tag: &str| tag == "minecraft:shovels";
        let no_tags = |_: &str| false;
        let hoe = "minecraft:wooden_hoe";
        let shovel = "minecraft:iron_shovel";
        let dirt = "minecraft:dirt";
        let path = "minecraft:dirt_path";
        // Hoe: dirt -> farmland, coarse dirt and rooted dirt -> dirt.
        let tilled = soil_after(hoe, &hoes, dirt, &no_tags);
        assert_eq!(tilled, Some("minecraft:farmland"));
        let tilled = soil_after(hoe, &hoes, "minecraft:coarse_dirt", &no_tags);
        assert_eq!(tilled, Some(dirt));
        let rooted = pot_interaction(hoe, &hoes, "minecraft:rooted_dirt", &no_tags);
        assert_eq!(rooted.map(|rule| rule.new_soil), Some(dirt));
        let extra = rooted.map(|rule| rule.extra_drops);
        assert_eq!(extra, Some(&["minecraft:hanging_roots"][..]));
        // Shovel: the dirt-family blocks flatten to a path.
        let flattened = soil_after(shovel, &shovels, dirt, &no_tags);
        assert_eq!(flattened, Some(path));
        let grass = soil_after(shovel, &shovels, "minecraft:grass_block", &no_tags);
        assert_eq!(grass, Some(path));
        // Buckets: lava in hand on a water soil makes stone, and the reverse
        // makes obsidian.
        let water = "minecraft:water_bucket";
        let lava = "minecraft:lava_bucket";
        let stone = soil_after(lava, &no_tags, water, &no_tags);
        assert_eq!(stone, Some("minecraft:stone"));
        let obsidian = soil_after(water, &no_tags, lava, &no_tags);
        assert_eq!(obsidian, Some("minecraft:obsidian"));
        // Neither a stick nor a mismatched soil does anything.
        let stick = soil_after("minecraft:stick", &no_tags, dirt, &no_tags);
        assert_eq!(stick, None);
        let sand = soil_after(hoe, &hoes, "minecraft:sand", &no_tags);
        assert_eq!(sand, None);
        let farmland = soil_after(hoe, &hoes, "minecraft:farmland", &no_tags);
        assert_eq!(farmland, None);
    }
}
