class_name LiquidApplyStates
extends RefCounted
## The states the stages of the boundary's apply are judged on, each
## alone against the twin's stage (liquids design 2026-11-02, sections 3
## step 4, 5 and 7.3; rulings R75 to R79, R91, R108 and R120; plan Task
## 21b). Not a test: no test_ prefix. The windowed parity
## (test_liquid_parity_apply.gd) runs the device's stage on each and the
## twin's beside it; tests/unit/test_liquid_apply_pack.gd proves the
## fixture headless: every state is one the solver takes and the twin
## runs without stopping, the cases together meet what they were laid for
## (MUST_SEE over tally), and the device's forms in GDScript
## (LiquidApplyPack) equal the twin on each. The twin's laws themselves
## are derived by hand in tests/unit/test_liquid_boundary.gd; no figure of
## a law is pinned again here.
##
## A case is {"name", "stage": the stage of the apply it runs
## (LiquidDispatchPlan's APPLY, COMPACT, SPAWN, MERGE_SPLIT) or WHOLE for a
## whole apply, "state": the state it starts from, "edits", "spawns",
## "tick", "seed", "props": the substance table its solvers are set up
## on, the fixture's for every case but the two of the dense cell}. The
## edits' and the merge and split's cases hold the cell lists of their
## particles (LiqCellLists, the stage that runs just before each in an
## apply). The edits (design 7.3):
##   edits_each_kind         a cell with every kind of edit, queued out of
##                           order: a remove whose shares leave a
##                           remainder of one quantum, a scale of a solute
##                           held in either slot, an add that lands in a
##                           held slot, claims an empty first slot and an
##                           empty second one and leaves a remainder, and
##                           an energy, shared among the live particles of
##                           two substances and two kinds with a dead one
##                           in the run, and a particle of the remove's
##                           substance and another kind, which the remove
##                           and the add pass over; a quantum of the
##                           solvent with two empty slots, whose share of
##                           the add floors to nothing and claims none of
##                           them; the dead one holds an energy and solute
##                           amounts, words no law leaves on a dead
##                           particle, so that an edit that touched it
##                           would show (R10: the energy stores 0 there
##                           and the scale passes it over); a second cell
##                           with two adds and an energy;
##   edits_removes_kill      a remove of a key's whole amount (three
##                           sediment grains die, their energy and solute
##                           amounts with them), an energy for what is
##                           left, and a remove of nothing;
##   edits_one_key_twice     two removes of one key in a cell, each with
##                           the key's whole amount as its total: the
##                           second finds less, and its remainder kills a
##                           particle and takes from the next;
##   edits_energy_wide       an energy past a word shared among six
##                           particles; a cell whose every fine mass is 0
##                           (the lowest takes all); a cell of dead
##                           particles alone with an energy of 0;
##   edits_two_batches       on a 2x2 grid, twenty rows where a batch has
##                           room for sixteen: twelve scales of one cell,
##                           by ratios above and below 1, a remove, an
##                           add and four energies, and two edits of
##                           another cell;
##   edits_crowded           a cell that holds a 16x16 grid's whole pool,
##                           4096 particles of a cell each: an add whose
##                           total of amounts is 2^32 and an energy past a
##                           word whose total of fine masses is 2^42;
##   edits_dense             six cells of LiquidTestHelpers.dense_cell's
##                           crowd, thirty-three particles of the liquid at
##                           the registry's ceiling (its own table,
##                           dense_props: the case's "props"), each cell
##                           with an energy whose product with a
##                           particle's fine mass passes 63 bits or stands
##                           one quantum under it (the safety item's part
##                           1, rulings R65 and R135: the twin's share is a
##                           wide quotient there, and the stage's is its
##                           96-round one): the last figure the 64-bit
##                           product held, the first past it, a cell at
##                           the bound at 2000 degrees, the cell at the
##                           10_000-degree ceiling (the product's third
##                           word in use, with the carry into it) and two
##                           figures near the top of what a particle's
##                           word can then hold.
## The compaction, each on 4x4 with particles whose every word tells its
## index: compact_dead_first, compact_dead_last, compact_dead_run (a
## hundred dead in a row, across a block and a half), compact_none_dead,
## compact_all_dead, compact_alternate (a full pool, every second one
## dead) and compact_empty.
## The spawns: spawn_into_empty (a request of two and a half cells, three
## entries; a second request of its cell, whose rank goes on; a sediment
## grain of a cell; a quantum of mercury), spawn_one_slot (three entries
## at a pool with one free slot), spawn_full_pool (two at none),
## spawn_wide_draws (a tick and a run seed past a word), spawn_none and
## spawn_past_the_pool (an empty pool of 256 slots and a list of 301
## entries, two hundred cells of water in one cell and a hundred cells
## and seven quanta of mercury in another: the pool takes the first 256,
## the cut inside the second request, and the tail is refused; the CPU's
## side forms no entry past the pool's slots, ruling R137, and on an
## empty pool one entry fewer than the slots shows as a slot left free).
## The merge and split:
##   merge_blocked           a cell of seventeen with no pair by amount
##                           (two of 70_000 pass the spawn amount), one of
##                           seventeen with no pair by key (each its own
##                           solute id), one where the only pair is one
##                           quantum past the spawn amount and is weighed
##                           (a quantum of another key keeps the cell's
##                           least amount at 1), and one of seventeen
##                           whose only pairs within the spawn amount
##                           share substance and solute ids and differ in
##                           kind (the key's kind alone keeps them apart);
##   merge_cascade           thirty of 5000 (the first absorbs fourteen);
##                           twenty-four of 30_000 (an absorber fills at
##                           120_000 and the next one takes over); dead
##                           particles between them; odd energies and
##                           solute amounts;
##   merge_means             pairs at the spawn amount exactly, their
##                           velocities at both ends of a word and their
##                           positions at their cell's ends;
##   split_axes              sixteen cells of one particle above the spawn
##                           amount, near the cell's low and high ends on
##                           both axes, of odd amount, energy and solute
##                           amounts; a cell of two and one of three; one
##                           at the spawn amount exactly, which no clause
##                           of the size rule divides and the lone clause
##                           (amendment 3, S33) halves, on the grid's
##                           last row;
##   split_axes_wide         the same state at a tick and a run seed past
##                           a word: the axis draws read both words of
##                           each (in most of its cells the draw of the
##                           low words alone chooses the other axis);
##   split_pool_short        a pool with three free slots and four splits
##                           due: the first three of the walk happen;
##   split_order             the halves' slots follow the cells, not the
##                           particles' indices;
##   merge_frees_no_slot     a full pool with a merging cell before a
##                           splitting one: the merged particles' slots
##                           are in use until the compaction;
##   reshape_crowded         a 7x7 grid's centre cell with seven hundred
##                           particles of five keys and drawn amounts,
##                           some dead: scans that go on, absorbers that
##                           fill, keys that do not pair.
## And whole applies (WHOLE): apply_mixed (edits that kill, spawns that
## take the slots the first compaction frees, a mend, splits and a
## spigot event), apply_nothing (no edit, no request, an event that is
## off), apply_full (a full pool with dead slots: the entries taken
## are the slots freed), apply_dense (edits_dense's state and energies
## through a whole apply: the edits' two-word rows as the apply packs
## them) and apply_past_the_pool (spawn_past_the_pool's list through a
## whole apply on the empty pool).
##
## The crowd (crowd_cases; ruling R120 (5): what each stage costs at 4096
## particles in one cell): nine more cases in the same form, on a 16x16
## grid, whose pool is 4096 slots, every particle in cell CROWD_CELL.
## They are no part of cases(): the twin's merge searches a cell from
## its first particle after every join, which is a second a state in
## GDScript, so the windowed parity alone runs them, once a process, and
## times the device's stage on each beside the comparison.
##
## The size rule (sized_cases; settling design 2026-11-23, 6.11 and 6.9;
## the settling plan's Tasks 11 and 14; rulings R188 and R190): the
## states the boundary's walk with the size rule is judged on,
## LiqMergeSplit.run against the device's form of it, LiquidApplyPack.
## merge_split. Their stage is MERGE_SPLIT, the one walk since the fold
## of the settling plan's Task 14 (Task 11 laid them for a second walk
## beside the walk before the rule). They are no part of cases(), whose
## states the walk is held on as well, lists built (tests/unit/
## test_liquid_apply_pack.gd); since the stage's text took the rule (the
## settling plan's Task 17) the windowed parity runs them on the
## device's stage beside cases(), with the drawn states and the width
## box's boundaries below.
## Each state is laid by the builder of the unit test that derives its
## figures by hand (TestLiquidSizeRule's tests and builders, the three
## credit tests of TestLiquidBoundary, and the states of the tests in
## force TestLiquidSizeRule walks, TestLiquidBoundary's and
## TestLiquidPool's): no state is laid twice and no figure of a law is
## pinned again here. Three cases alone are laid here: the ceiling's
## (laid_ceiling) and the last two (laid_lone_over, the lone clause's
## majority below a lone particle, described in the list below). The
## ceiling's is laid because the device's form of the mend finds a
## partner by two scans where the twin has one search, and each scan has
## its own edge at the size. A
## test of several walks gives a case a walk, the
## later ones' states being what the twin's walk, the compaction
## and the cell lists leave of the case before (_walks):
##   size_mend_partner_and_ceiling        the mend's partner, its index
##                                        and its ceiling, eight cells;
##   size_division_edge                   262_144 and 262_145 in a cell
##                                        of four, and the next boundary;
##   size_cap_of_three                    five above the size in a cell,
##                                        and a size split that closes
##                                        the clause in force; three
##                                        boundaries;
##   size_whole_cell_in_two_boundaries    a particle of a cell, alone
##                                        and among four; three
##                                        boundaries;
##   size_mend_merge_split_in_one_cell    nineteen in a cell: a mend, a
##                                        merge and a split;
##   size_clause_in_force_counts_after_the_mend
##                                        a cell of four the mend takes
##                                        to three, which then splits
##                                        (R190), and its control;
##   size_moves_nothing_between_cells     two cells with their matter at
##                                        the border between them;
##   size_walk_in_force_within            the fifteen states of seven
##                                        tests of the merge and the
##                                        split on which the rule is
##                                        silent, each at its test's
##                                        ticks and seed;
##   size_walk_in_force_departs           the states of three tests of
##                                        the merge and the split on
##                                        which the rule acts: the
##                                        cells of slivers beside
##                                        partners, the full pool with
##                                        twenty slivers and its next
##                                        boundary, and the cells of one,
##                                        two and three above the size
##                                        with the grid of two a cell;
##   size_returns_reshaped                a mend alone, a division alone,
##                                        neither, and a sliver with no
##                                        partner;
##   credit_merge_and_mend_mean, credit_split_copies and
##   credit_range_merge_products          credits of both signs and at
##                                        both ends of their range
##                                        through a merge, a mend and a
##                                        split;
##   sized_ceiling_on_either_side         a sliver whose amount with a
##                                        particle of its key is the
##                                        size, and a quantum past it,
##                                        the particle behind it and
##                                        before it: four cells;
##   size_rule_lone_* (amendment 3, S33; ruling R421)
##                                        the cells of the lone clause's
##                                        ten tests, eighteen states: a
##                                        lone particle divided and its
##                                        next boundary; one under two
##                                        slivers; one beside a second
##                                        of its key; gas and sediment;
##                                        the flight test's six cells
##                                        with their fields laid, the
##                                        same at the next boundary with
##                                        the cell below typed FLUID,
##                                        and the drops;
##                                        a cell at MERGE_ABOVE; the cap
##                                        of three over three
##                                        boundaries; the full pool and
##                                        the pool with one slot; the
##                                        halves at the next boundary;
##                                        and the counts' cells;
##   sized_lone_over_a_lighter_majority and
##   sized_lone_over_a_denser_majority (amendment 3, S33; Task F6's
##   review)                              a lone water in a cell typed
##                                        AIR over a cell it does not
##                                        fit by one quantum, which is
##                                        not typed FLUID: the majority
##                                        below steam (lighter: not
##                                        carried, in flight, left) and
##                                        mercury (denser: carried,
##                                        divided). Laid here
##                                        (laid_lone_over): the one
##                                        place the fixture reaches the
##                                        density test of carried_below
##                                        on its lighter side.
## What they must show between them is SIZED_MUST_SEE (tally_sized and
## tally_lone).
##
## Two more sets of the walk, run by the windowed parity's clause 1 beside
## cases() and sized_cases() (the settling plan's Task 17):
##   - drawn_sized(n), n from 0 to SIZED_DRAWN - 1: 400 states drawn by
##     a seeded integer generator, each a case of the stage MERGE_SPLIT
##     alone on a 4x4 grid (slivers, particles above SIZE_MAX_Q, amounts
##     at the edges of the rule's figures, credits across their range,
##     crowds, dead particles, a pool short of slots in every fourth).
##     The stage alone and not a whole apply: a whole apply would
##     compact the dead particles the draws lay before the walk sees
##     them. tests/unit/test_liquid_apply_pack.gd holds the device's form
##     of the walk to the twin on them, so that a failing line "sized
##     drawn n" is the same state headless and windowed;
##   - box_cases(): the width box's nine boundaries at which the live
##     count rises (ruling R288), replayed headless by the twin
##     (box_replay), each a WHOLE case of the state just before its
##     apply. tests/unit/test_liquid_apply_pack.gd holds that they are
##     nine, that the replay ends where TestLiquidSettleScenes.
##     FRONT_BOUNDARY says and that the device's form of the apply
##     equals the twin's on each. Nine under the flat settle law
##     (amendment 3, Task F6; twelve under the stage's first law): the
##     replay finds no particle above SIZE_MAX_Q at any of them and a
##     sliver at one; their rises are divisions by the clause in force
##     and, at three of them, two by the lone clause (S33).

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")

const WHOLE := "whole"
const SEED := 2111
const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const WORDS := LiquidConstants.PARTICLE_WORDS
## The cell that holds the pool of a crowd's case.
const CROWD_CELL := 37
## The amount of a small particle of the crowd: 4096 of them are the
## spawn amount.
const CROWD_GRAIN := 32
## The tick and the run seed past one word of spawn_wide_draws and of
## split_axes_wide.
const WIDE_TICK := (3 << 32) + 9
const WIDE_SEED := (5 << 32) + 42
## The sized walk's drawn states (drawn_sized): how many, and the seed of
## their draws. State n is a function of the seed and n alone
## (FixedMath.hash32, no engine randomness): a failing draw is named
## "sized drawn n" and drawn_sized(n) lays it again.
const SIZED_DRAWN := 400
const SIZED_SEED := 31_117
const SIZE_MAX := LiquidConstants.SIZE_MAX_Q
const SIZE_MIN := LiquidConstants.SIZE_MIN_Q
## Amounts at the edges of the rule's three figures, for the draws.
const EDGE_AMOUNTS: Array[int] = [1, SIZE_MIN - 1, SIZE_MIN, SPAWN, SPAWN + 1, SIZE_MAX, SIZE_MAX + 1, ONE]
## edits_dense and apply_dense: the six open cells of the 5x4 state that
## hold the dense crowd. The energy each takes, in the cells' order, is
## the figure of a row of LiquidTestHelpers.DENSE_PARTITIONS (the one
## list of the six: dense_figures), whose shares
## tests/unit/test_liquid_apply_pack.gd holds by hand
## (apply_pack_set_energy_past_63_bits): 2_147_485_696 times a full
## particle's mass, 4_294_963_200, is the last product under 2^63; one
## quantum more passes it; 4_194_312_345 is a cell at the bound at 2000
## degrees and 12_345 more; 20_971_500_000, two words, the cell at the
## 10_000-degree ceiling, whose product has 67 bits; and 68_000_000_000
## and 68_719_000_000 stand near the top of what a particle's energy word
## can then hold (products of 68 bits: a full particle's share of the
## last is 2_147_468_302, under 2^31 = 2_147_483_648).
const DENSE_CELLS: Array[int] = [6, 7, 8, 11, 12, 13]
## What the cases must show between them, each at least once (tally).
const MUST_SEE: PackedStringArray = [
	"a remove that kills a particle", "two removes of one key in a cell", "a remove of nothing", "a scale of a solute",
	"an add that claims a first slot", "an add that claims a second slot", "an add into a held slot", "an energy past a word",
	"an energy over a dead particle", "a list of edits past the rows' room", "a total of amounts past a word",
	"dead particles before the first survivor", "dead particles behind the last survivor", "a dead run longer than a block",
	"a compaction with no dead particle", "a compaction of dead particles alone", "a compaction of no particle",
	"a spawn entry refused", "every spawn entry refused", "a request of several entries", "a tick and a seed past a word",
	"an apply with no request", "a cell that merges", "a crowded cell that does not merge", "a dead particle in a merging cell",
	"a split forward on x", "a split backward on x", "a split forward on y", "a split backward on y", "an odd amount halved",
	"a split refused for want of a slot", "a cell that splits twice", "a merge and a refused split in one walk",
	"an add whose share of nothing claims no slot", "an energy over a dead particle that holds energy",
	"a scale over a dead particle that holds the solute", "a pair within the spawn amount that the kind alone keeps apart",
	"a split whose axis the high words of the tick and the seed choose",
	"an energy whose product with a fine mass passes 63 bits", "an energy whose product with a fine mass carries into a third word",
	"a spawn list longer than the pool", "a pool that takes a part of a request",
]

## What the size rule's cases must show between them, each at least once
## (tally_sized, whose comment says by what each is known).
const SIZED_MUST_SEE: PackedStringArray = [
	"a sliver joined into a particle before it", "a sliver that takes a partner behind it",
	"a sliver that stays beside a particle of its key", "a sliver alone of its key",
	"a crowded cell the mend takes under MERGE_ABOVE", "a cell that mends, merges and splits",
	"a split by the size in a cell not under SPLIT_BELOW", "a cell the mend takes under SPLIT_BELOW, which then splits",
	"a cell that stops at three splits", "a particle the clause in force leaves once the pass's splits fill the cell",
	"a particle above the size left for want of a slot", "a join whose credit product passes a word",
	"a join of a negative credit", "a half that copies a credit",
	"a lone particle the lone clause divides", "a lone particle in flight, which the lone clause leaves",
]


static func cases() -> Array[Dictionary]:
	## The cases in the header's order.
	return [
		_case("edits_each_kind", LiquidDispatchPlan.APPLY, _each_kind_state(), _each_kind_edits()),
		_case("edits_removes_kill", LiquidDispatchPlan.APPLY, _kill_state(), _kill_edits()),
		_case("edits_one_key_twice", LiquidDispatchPlan.APPLY, _twice_state(), _twice_edits()),
		_case("edits_energy_wide", LiquidDispatchPlan.APPLY, _wide_state(), _wide_edits()),
		_case("edits_two_batches", LiquidDispatchPlan.APPLY, _batches_state(), _batches_edits()),
		_case("edits_crowded", LiquidDispatchPlan.APPLY, _crowded_edit_state(), _crowded_edits()),
		_case("edits_dense", LiquidDispatchPlan.APPLY, _dense_state(), _dense_edits(), [], 3, SEED, L.dense_props()),
		_case("compact_dead_first", LiquidDispatchPlan.COMPACT, _numbered(150, 0, 3, 1)),
		_case("compact_dead_last", LiquidDispatchPlan.COMPACT, _numbered(150, 147, 150, 1)),
		_case("compact_dead_run", LiquidDispatchPlan.COMPACT, _numbered(230, 70, 170, 1)),
		_case("compact_none_dead", LiquidDispatchPlan.COMPACT, _numbered(77, 0, 0, 1)),
		_case("compact_all_dead", LiquidDispatchPlan.COMPACT, _numbered(130, 0, 130, 1)),
		_case("compact_alternate", LiquidDispatchPlan.COMPACT, _numbered(256, 1, 256, 2)),
		_case("compact_empty", LiquidDispatchPlan.COMPACT, blank(4, 4)),
		_case("spawn_into_empty", LiquidDispatchPlan.SPAWN, blank(4, 4), null, _requests(), 5),
		_case("spawn_one_slot", LiquidDispatchPlan.SPAWN, _numbered(255, 0, 0, 1), null, _requests(), 6),
		_case("spawn_full_pool", LiquidDispatchPlan.SPAWN, _numbered(256, 0, 0, 1), null, _requests().slice(2), 7),
		_case("spawn_wide_draws", LiquidDispatchPlan.SPAWN, _numbered(9, 0, 0, 1), null, _requests(), WIDE_TICK, WIDE_SEED),
		_case("spawn_none", LiquidDispatchPlan.SPAWN, _numbered(9, 2, 4, 1)),
		_case("spawn_past_the_pool", LiquidDispatchPlan.SPAWN, blank(4, 4), null, _long_requests(), 8),
		_case("merge_blocked", LiquidDispatchPlan.MERGE_SPLIT, _blocked_state()),
		_case("merge_cascade", LiquidDispatchPlan.MERGE_SPLIT, _cascade_state()),
		_case("merge_means", LiquidDispatchPlan.MERGE_SPLIT, _means_state()),
		_case("split_axes", LiquidDispatchPlan.MERGE_SPLIT, _axes_state(), null, [], 11),
		_case("split_axes_wide", LiquidDispatchPlan.MERGE_SPLIT, _axes_state(), null, [], WIDE_TICK, WIDE_SEED),
		_case("split_pool_short", LiquidDispatchPlan.MERGE_SPLIT, _short_state(247), null, [], 12),
		_case("split_order", LiquidDispatchPlan.MERGE_SPLIT, _order_state(), null, [], 13),
		_case("merge_frees_no_slot", LiquidDispatchPlan.MERGE_SPLIT, _frees_state(), null, [], 14),
		_case("reshape_crowded", LiquidDispatchPlan.MERGE_SPLIT, _crowded_state(), null, [], 15),
		_case("apply_mixed", WHOLE, _mixed_state(), _mixed_edits(), _requests(), 21),
		_case("apply_nothing", WHOLE, _cascade_state(), null, [], 22),
		_case("apply_full", WHOLE, _numbered(256, 100, 104, 1), null, _requests(), 23),
		_case("apply_dense", WHOLE, _dense_state(), _dense_edits(), [], 24, SEED, L.dense_props()),
		_case("apply_past_the_pool", WHOLE, blank(4, 4), null, _long_requests(), 25),
	]


static func crowd_cases() -> Array[Dictionary]:
	## The crowd's cases, a 16x16 grid with its particles in cell
	## CROWD_CELL. Five hold the pool's whole 4096 slots:
	##   crowd_edits     water of CROWD_GRAIN each, 131_072 in all, with a
	##                   remove of 50_000 of it (a share of 12 each, then
	##                   a remainder of 848 that kills forty-two particles
	##                   and takes 8 from the next), a scale of its ash,
	##                   an add of 10_000 of ash and an energy of
	##                   1_000_000: four rows, each a walk of the run;
	##   crowd_compact   that pool with every second particle dead;
	##   crowd_spawn     an empty pool and eight requests of the cell, 512
	##                   cells of water each (a request's amount is a
	##                   word): 4096 entries of a cell each;
	##   crowd_one_key   water of CROWD_GRAIN each, every one a sliver:
	##                   since the stage took the size rule (the settling
	##                   plan's Task 17) the mend joins the 4095 others
	##                   into the first, which holds 131_072 behind them,
	##                   and nothing is left to merge;
	##   crowd_at_spawn  water at the spawn amount each: every particle is
	##                   passed over without a scan.
	## And four hold a crowd in which no particle has a partner and none
	## is passed over, the merge's longest search, n * (n - 1) / 2 steps
	## for n particles, at 512 and at 1024 (130_816 and 523_776 steps: the
	## cost at a count is the square's; at the pool's whole 4096 the
	## search is 8_386_560 steps, which the device does not finish within
	## the second the Metal driver waits for it: the report of plan Task
	## 21b has the run):
	##   crowd_no_pair_512, crowd_no_pair_1024
	##                   water of half the spawn amount and a quantum each
	##                   and, last, a quantum of mercury: no two of the
	##                   water are within the spawn amount, and the least
	##                   amount of the cell is 1, so every scan runs to
	##                   the list's end on the amounts alone;
	##   crowd_keys_512, crowd_keys_1024
	##                   a particle of CROWD_GRAIN of each of the first
	##                   keys the fixture's table gives (eight substances,
	##                   three kinds, nine ids in either solute slot): no
	##                   pair by the keys, each step a key compared; each
	##                   particle a sliver with no partner, so the mend's
	##                   two scans run the whole list for each before the
	##                   merge's search, n * n steps beside it.
	var edits := LiquidEdits.new()
	edits.add_set_energy(CROWD_CELL, 1_000_000)
	edits.add_add_solute(CROWD_CELL, H.WATER, H.ASH, 10_000)
	edits.add_scale_solute(CROWD_CELL, H.ASH, 1, 3)
	edits.add_remove(CROWD_CELL, H.WATER, LIQUID, 50_000, CROWD_GRAIN * 4096)
	var half_dead := _crowd(CROWD_GRAIN)
	for i in range(1, half_dead.live, 2):
		half_dead.particles[i * WORDS + LiquidConstants.W_AMOUNT] = 0
		half_dead.particles[i * WORDS + LiquidConstants.W_ENERGY] = 0
	var requests: Array[Dictionary] = []
	for _n in range(8):
		requests.append({"cell": CROWD_CELL, "substance": H.WATER, "kind": LIQUID, "amount": 512 * ONE, "energy": 512_000})
	return [
		_case("crowd_edits", LiquidDispatchPlan.APPLY, _listed(_crowd(CROWD_GRAIN)), edits),
		_case("crowd_compact", LiquidDispatchPlan.COMPACT, half_dead),
		_case("crowd_spawn", LiquidDispatchPlan.SPAWN, blank(16, 16), null, requests),
		_case("crowd_one_key", LiquidDispatchPlan.MERGE_SPLIT, _listed(_crowd(CROWD_GRAIN))),
		_case("crowd_at_spawn", LiquidDispatchPlan.MERGE_SPLIT, _listed(_crowd(SPAWN))),
		_case("crowd_no_pair_512", LiquidDispatchPlan.MERGE_SPLIT, _listed(_no_pair(512))),
		_case("crowd_no_pair_1024", LiquidDispatchPlan.MERGE_SPLIT, _listed(_no_pair(1024))),
		_case("crowd_keys_512", LiquidDispatchPlan.MERGE_SPLIT, _listed(_keys_apart(512))),
		_case("crowd_keys_1024", LiquidDispatchPlan.MERGE_SPLIT, _listed(_keys_apart(1024))),
	]


static func _crowd(amount: int) -> LiquidState:
	## A 16x16 grid whose whole pool, 4096 particles of water of `amount`
	## each, stands in cell CROWD_CELL.
	var s := blank(16, 16)
	for _n in range(s.capacity):
		put(s, CROWD_CELL, H.WATER, LIQUID, amount, 10)
	return s


static func _no_pair(count: int) -> LiquidState:
	## A 16x16 grid with `count` particles in cell CROWD_CELL: water of
	## half the spawn amount and a quantum each and, last, a quantum of
	## mercury.
	var s := blank(16, 16)
	for _n in range(count - 1):
		put(s, CROWD_CELL, H.WATER, LIQUID, SPAWN / 2 + 1, 10)
	put(s, CROWD_CELL, H.MERCURY, LIQUID, 1, 10)
	return s


static func _keys_apart(count: int) -> LiquidState:
	## A 16x16 grid with `count` particles of CROWD_GRAIN in cell
	## CROWD_CELL, each of a key of its own: the first `count` of the
	## 1944 the fixture's table gives, by substance, kind and the two
	## solute ids.
	var s := blank(16, 16)
	var ids := L.props().size()
	for sub in range(1, ids):
		for kind in range(LiquidState.MERGE_KINDS):
			for a in range(ids):
				for b in range(ids):
					if s.live < count:
						put(s, CROWD_CELL, sub, kind, CROWD_GRAIN, 10, [a, mini(a, 1), b, mini(b, 1)])
	return s


static func sized_cases() -> Array[Dictionary]:
	## The size rule's cases in the header's order, sixty-five: each
	## state but the ceiling's and the last two from its test's own
	## builder, at that test's ticks and seed; the lone clause's eighteen
	## behind the ceiling, and last the two of the majority below a lone
	## particle (laid_lone_over).
	var rows: Array[Dictionary] = []
	_walks(rows, "size_mend_partner_and_ceiling", TestLiquidSizeRule.laid_mend(), [0], 1)
	_walks(rows, "size_division_edge", TestLiquidSizeRule.laid_edge(), [2, 3], 1)
	_walks(rows, "size_cap_of_three", TestLiquidSizeRule.laid_cap(), [2, 3, 4], 1)
	_walks(rows, "size_whole_cell_in_two_boundaries", TestLiquidSizeRule.laid_whole(), [2, 3, 4], 1)
	_walks(rows, "size_mend_merge_split_in_one_cell", TestLiquidSizeRule.laid_three_acts(), [2], 1)
	_walks(rows, "size_clause_in_force_counts_after_the_mend", TestLiquidSizeRule.laid_count_after_mend(), [2], 1)
	_walks(rows, "size_moves_nothing_between_cells", TestLiquidSizeRule.laid_border(), [2], 1)
	for row: Array in TestLiquidSizeRule.within_states():
		_walks(rows, "size_walk_in_force_within: %s" % str(row[0]), row[1], row[2], row[3])
	_walks(rows, "size_walk_in_force_departs: the mended cells", _listed(TestLiquidBoundary.laid_merge_mends()), [0], 1)
	_walks(rows, "size_walk_in_force_departs: the dead slot", TestLiquidPool.laid_dead_slot(), [3, 3], 42)
	for n: int in [1, 2, 3]:
		_walks(rows, "size_walk_in_force_departs: %d above the size" % n, TestLiquidPool.laid_once_each(n), [3], 42)
	_walks(rows, "size_walk_in_force_departs: the grid of two a cell", TestLiquidPool.laid_once_each_grid(), [3], 42)
	for build in range(4):
		_walks(rows, "size_returns_reshaped: %d" % build, TestLiquidSizeRule.reshaped_state(build), [2], 1)
	_walks(rows, "credit_merge_and_mend_mean", TestLiquidBoundary.laid_credit_means(), [0], 1)
	_walks(rows, "credit_split_copies", TestLiquidBoundary.laid_credit_split(), [2], 1)
	_walks(rows, "credit_range_merge_products", TestLiquidBoundary.laid_credit_edges(), [0], 1)
	_walks(rows, "sized_ceiling_on_either_side", laid_ceiling(), [2], 1)
	_walks(rows, "size_rule_lone_divides", TestLiquidSizeRule.laid_lone(), [2, 3], 1)
	_walks(rows, "size_rule_lone_refused_under_two_slivers", TestLiquidSizeRule.laid_lone_two_slivers(), [2, 3], 1)
	_walks(rows, "size_rule_lone_refused_with_a_second_of_its_key", TestLiquidSizeRule.laid_lone_second_of_key(), [2], 1)
	_walks(rows, "size_rule_lone_refused_for_gas_and_sediment", TestLiquidSizeRule.laid_lone_kinds(), [2], 1)
	_walks(rows, "size_rule_lone_refused_in_flight", TestLiquidSizeRule.laid_lone_flight(), [2], 1)
	_walks(rows, "size_rule_lone_refused_in_flight: the cell below typed FLUID", TestLiquidSizeRule.laid_lone_flight_later(), [3], 1)
	_walks(rows, "size_rule_lone_refused_in_flight: the drops", TestLiquidSizeRule.laid_lone_drops(), [2], 1)
	_walks(rows, "size_rule_lone_refused_at_merge_above", TestLiquidSizeRule.laid_lone_merge_above(), [2], 1)
	_walks(rows, "size_rule_lone_inside_the_cap_of_three", TestLiquidSizeRule.laid_lone_cap(), [2, 3, 4], 1)
	_walks(rows, "size_rule_lone_refused_without_a_free_slot: the pool full", TestLiquidSizeRule.laid_lone_pool(254), [3], 42)
	_walks(rows, "size_rule_lone_refused_without_a_free_slot: one slot", TestLiquidSizeRule.laid_lone_pool(253), [3], 42)
	_walks(rows, "size_rule_lone_halves_not_joined_at_the_same_boundary", TestLiquidSizeRule.laid_lone_halves(), [2, 3], 1)
	_walks(rows, "size_rule_lone_counts", TestLiquidSizeRule.laid_lone_counts(), [2], 1)
	_walks(rows, "sized_lone_over_a_lighter_majority", laid_lone_over(H.STEAM), [2], 1)
	_walks(rows, "sized_lone_over_a_denser_majority", laid_lone_over(H.MERCURY), [2], 1)
	return rows


static func laid_lone_over(majority: int) -> LiquidState:
	## The state of sized_lone_over_a_lighter_majority (majority STEAM)
	## and of sized_lone_over_a_denser_majority (majority MERCURY), the
	## lists built: a 4x4 state with no obstacle and one particle, a
	## water of 40_000 at energy 2 in cell 5 = (1, 1). The stage 3 fields
	## are set by hand, as TestLiquidSizeRule.laid_lone_flight's are:
	## every one 0 (each cell typed AIR, TYPE_AIR being 0) but two of the
	## cell below, 9 = (1, 2): fill_all[9] = FRAC_ONE - 40_000 + 1 =
	## 1_008_577, and dominant[9] = majority.
	## The water is liquid, alone in its cell and so alone of its key,
	## of two slivers or more (40_000 >= 32_768) and not above the spawn
	## amount, so neither clause of the size rule divides it, and its
	## cell holds one, under MERGE_ABOVE: the lone clause (S33) comes to
	## its flight test. The particle's cell is typed AIR. The cell below
	## is on the grid and no obstacle, and the particle does not fit it
	## by one quantum (1_008_577 > 1_048_576 - 40_000 = 1_008_576), so
	## carried_below comes to its last line, the majority's density
	## against the particle's:
	##   - steam, density_q 629, is lighter than water, 1_048_576: the
	##     cell below does not carry the particle; it is not typed FLUID
	##     either, so the particle is in flight and S33 leaves it. The
	##     walk changes nothing and returns false.
	##   - mercury, density_q 14_155_776, is not lighter: carried, not in
	##     flight, and S33 halves it: 20_000 at energy 1 in index 0 and
	##     20_000 at energy 1 in index 1, both in cell 5; live 2; the
	##     walk returns true.
	## The side on which the densities are equal (water over water) is
	## laid_lone_flight's index 3. Without the lighter state a form that
	## read "carried" wherever the particle does not fit passed every
	## state of the fixture (the review's mutant of LiquidApplyPack.
	## carried_below, its last line `return true`).
	var s := blank(4, 4)
	put(s, 5, H.WATER, LIQUID, 40_000, 2)
	s.fill_all[9] = ONE - 40_000 + 1
	s.dominant[9] = majority
	return _listed(s)


static func laid_ceiling() -> LiquidState:
	## The state of sized_ceiling_on_either_side, the lists built: a 4x4
	## state of 24 particles, six in each of the cells 5, 6, 9 and 10. A
	## cell holds a water sliver of 10_000 with energy 1, a water
	## particle with energy 2 and four mercuries of 70_000 with energy 1,
	## which share no key with the water, are no slivers and keep the
	## cell at SPLIT_BELOW or more. In cells 5 and 6 the sliver comes
	## first (indices 0 and 6) and the particle behind it (1 and 7); in
	## cells 9 and 10 the particle first (12 and 18) and the sliver
	## behind it (13 and 19). The particle holds SIZE_MAX_Q - 10_000 =
	## 252_144 in cells 5 and 9, the sliver's last partner by the amount,
	## and 252_145 in cells 6 and 10, the first amount that is none.
	var s := blank(4, 4)
	var cells: Array[int] = [5, 6, 9, 10]
	for n in range(4):
		var large := LiquidConstants.SIZE_MAX_Q - 10_000 + n % 2
		if n >= 2:
			put(s, cells[n], H.WATER, LiquidConstants.KIND_LIQUID, large, 2)
		put(s, cells[n], H.WATER, LiquidConstants.KIND_LIQUID, 10_000, 1)
		if n < 2:
			put(s, cells[n], H.WATER, LiquidConstants.KIND_LIQUID, large, 2)
		for _k in range(4):
			put(s, cells[n], H.MERCURY, LiquidConstants.KIND_LIQUID, 70_000, 1)
	return _listed(s)


static func _walks(rows: Array[Dictionary], case_name: String, s: LiquidState, ticks: Array, run_seed: int) -> void:
	## Appends a case of the walk for each tick of a test's walks: the
	## state as laid (its lists built) at the first, and at each later
	## one the state the twin's walk at the tick before, the
	## compaction that follows a walk and the next boundary's lists leave
	## of the case before, named "<name>, walk k".
	for k in range(ticks.size()):
		var tick: int = ticks[k]
		if k > 0:
			var earlier: int = ticks[k - 1]
			s = LiquidParity.copy_of(s)
			LiqMergeSplit.run(s, earlier, run_seed)
			LiqCompact.run(s)
			LiqCellLists.run(s)
		rows.append(_case(case_name if k == 0 else "%s, walk %d" % [case_name, k + 1], LiquidDispatchPlan.MERGE_SPLIT, s, null, [], tick,
			run_seed))


static func _pick(n: int, k: int, modulus: int) -> int:
	## The k-th draw of the n-th drawn state of the sized walk, 0 to
	## modulus - 1.
	return FixedMath.hash32(SIZED_SEED, n, k, 13) % modulus


static func _drawn_amount(shape: int, kind: int, r: int) -> int:
	## The amount of a particle of a drawn state by its cell's shape,
	## from two draws: kind, 0 to 15, and r, 0 to 2^30 - 1. A slivered
	## crowd (shape 2), by kind's low three bits: three in eight slivers,
	## three no slivers under 60_384, one dead and one of any amount up
	## to a cell. A crowd of small ones (3): five in eight from 16_384 to
	## 60_383 (they merge), one sliver, one above the spawn amount that a
	## sliver still fits (131_073 to 245_760) and one above the size.
	## Else, of sixteen: one dead, four slivers, one of 200 or less, one
	## at an edge of the rule's figures (EDGE_AMOUNTS), two up to 65_536,
	## two up to the spawn amount, two up to the size, one within a
	## sliver of the size and two above it.
	var wide := SIZE_MAX + 1 + r % (ONE - SIZE_MAX)
	if shape == 2:
		kind %= 8
		if kind == 0:
			return 0
		if kind <= 3:
			return 1 + r % (SIZE_MIN - 1)
		return SIZE_MIN + r % 44_000 if kind <= 6 else 1 + r % ONE
	if shape == 3:
		kind %= 8
		if kind == 0:
			return 1 + r % (SIZE_MIN - 1)
		if kind == 1:
			return SPAWN + 1 + r % (SIZE_MAX - SIZE_MIN - SPAWN)
		return wide if kind == 2 else SIZE_MIN + r % 44_000
	if kind == 0:
		return 0
	if kind <= 4:
		return 1 + r % (SIZE_MIN - 1)
	if kind == 5:
		return 1 + r % 200
	if kind == 6:
		return EDGE_AMOUNTS[r % EDGE_AMOUNTS.size()]
	if kind <= 8:
		return SIZE_MIN + r % (ONE / 16 - SIZE_MIN + 1)
	if kind <= 10:
		return ONE / 16 + 1 + r % (ONE / 16)
	if kind <= 12:
		return SPAWN + 1 + r % SPAWN
	return SIZE_MAX - r % SIZE_MIN if kind == 13 else wide


static func drawn_sized(n: int) -> Dictionary:
	## The n-th drawn state of the sized walk, a case of the stage
	## MERGE_SPLIT on a 4x4 grid, whose pool is 256 slots, laid a cell
	## at a time. A cell is empty (one in eight), holds one to five particles (three
	## in eight), six to sixteen (two in eight) or seventeen to thirty,
	## a slivered crowd or a crowd of small ones (one in eight each); the
	## amounts by _drawn_amount. A particle is water, or mercury one time
	## in five, a liquid, or sediment one time in nine, plain or carrying
	## ash one time in four: a few keys a cell, so that slivers find
	## partners and keys keep particles apart. Its place is drawn over
	## its whole cell (a half near the far side is set backward), its
	## velocity within 2^20 either way or, one time in nine, at an end of
	## a word, its energy and solute amount odd or even as drawn, and its
	## sink credit 0 (two in six), the range's top or bottom (one in six
	## each) or drawn over the range -POS_ONE to POS_ONE. A particle's
	## draws are six words of the hash, the first cut into its small
	## fields by division, the two speeds two windows of 21 bits of
	## one. The laying stops a drawn zero to eight slots
	## short of the pool, and every fourth state is then filled to within
	## three slots of it, in one cell, with particles of 70_000 of a key
	## of their own, which join nothing and split nothing: a pool with
	## fewer free slots than the splits want. Every seventh state walks
	## at a tick and a run seed past a word. Named "sized drawn n".
	var s := blank(4, 4)
	var at := 0
	var short := _pick(n, 1, 9)
	for cell in range(16):
		var shape := 0
		var count := 0
		var drawn := _pick(n, 100 + cell, 8)
		if drawn >= 1 and drawn <= 3:
			count = 1 + _pick(n, 200 + cell, 5)
		elif drawn == 4 or drawn == 5:
			count = 6 + _pick(n, 200 + cell, 11)
		elif drawn >= 6:
			count = 17 + _pick(n, 200 + cell, 14)
			shape = drawn - 4
		for _k in range(count):
			at += 1
			if s.live >= s.capacity - short:
				break
			var h := _pick(n, 1000 + 6 * at, 1 << 32)
			var sub := H.MERCURY if h % 5 == 0 else H.WATER
			h /= 5
			var kind := SEDIMENT if h % 9 == 0 else LIQUID
			h /= 9
			var carries := h % 4 == 0
			h /= 4
			var credit := h % 6
			h /= 6
			var ends: Array[int] = [h % 18, (h / 18) % 18]
			h /= 324
			var amount := _drawn_amount(shape, h % 16, _pick(n, 1001 + 6 * at, 1 << 30))
			var sums := _pick(n, 1002 + 6 * at, 1 << 32)
			var solutes: Array[int] = [0, 0, 0, 0]
			if carries:
				solutes = [H.ASH, (sums / 200_001) % 5001, 0, 0]
			var i := put(s, cell, sub, kind, amount, sums % 200_001, solutes)
			var base := i * WORDS
			var place := _pick(n, 1003 + 6 * at, 1 << 32)
			s.particles[base + LiquidConstants.W_POS_X] = (cell % 4) * POS_ONE + (place & 0xFFFF)
			s.particles[base + LiquidConstants.W_POS_Y] = (cell / 4) * POS_ONE + (place >> 16)
			var speeds := _pick(n, 1004 + 6 * at, 1 << 32)
			for axis in range(2):
				var speed := ((speeds >> (11 * axis)) & 0x1FFFFF) - (1 << 20)
				if ends[axis] < 2:
					speed = LiquidMath.I32_MAX if ends[axis] == 0 else LiquidMath.I32_MIN
				s.particles[base + LiquidConstants.W_VEL_X + axis] = speed
			if credit == 2:
				s.particles[base + LiquidConstants.W_SINK_CREDIT] = POS_ONE
			elif credit == 3:
				s.particles[base + LiquidConstants.W_SINK_CREDIT] = -POS_ONE
			elif credit >= 4:
				s.particles[base + LiquidConstants.W_SINK_CREDIT] = _pick(n, 1005 + 6 * at, 2 * POS_ONE + 1) - POS_ONE
	if n % 4 == 0:
		var crowd := _pick(n, 2, 16)
		while s.live < s.capacity - _pick(n, 3, 4):
			put(s, crowd, H.WATER, LIQUID, 70_000, 7, [H.MERCURY, 1, 0, 0])
	LiqCellLists.run(s)
	var wide := n % 7 == 3
	return _case("sized drawn %d" % n, LiquidDispatchPlan.MERGE_SPLIT, s, null, [], WIDE_TICK + n if wide else n,
		WIDE_SEED + n if wide else SIZED_SEED + n)


static func box_replay() -> Dictionary:
	## The width box's replay (ruling R288; the settling plan's
	## amendment 2, C27): TestLiquidSettleScenes.front_box(true) again,
	## the box FRONT_SCENE (width:16:Oil, an 18 by 6 grid, a bare twin
	## over the game's registry at SettlingScenes.TWIN_SEED, 1), a tick
	## at a time from tick 1 to at most FRONT_TICKS: its twelve
	## substeps, then the tick's boundary (the twin's apply with no
	## edit, no spawn, the spigot as the state holds it, the tick's
	## index), stopping after the first tick whose twelve substeps were
	## all skipped, its boundary applied. Each boundary whose apply
	## raises the live count (a division) lays a WHOLE case: the state
	## copied just before that apply, at that tick and seed 1, its
	## solvers on the registry's table, named "box_boundary, tick t".
	## Returns {"cases", "after": the state the replay's apply left of
	## each case's, "spigots": whether the event each case's apply was
	## handed is CellTick.spigot_off(), the event a WHOLE case hands
	## (event_of), "figures": [the tick the replay stopped at (-1 for none), the
	## twin's hash there, the live count]}.
	var solver := SettlingScenes.build_twin(TestLiquidSettleScenes.FRONT_SCENE)
	var props := SettlingScenes._registry()
	var no_spawns: Array[Dictionary] = []
	var rows: Array[Dictionary] = []
	var after: Array[LiquidState] = []
	var spigots: Array[bool] = []
	var asleep := -1
	for tick in range(1, TestLiquidSettleScenes.FRONT_TICKS + 1):
		var skipped := solver.substeps_skipped()
		solver.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		var before := LiquidParity.copy_of(solver.state)
		var event := solver.state.spigot.duplicate()
		solver.apply(LiquidEdits.new(), no_spawns, event, tick)
		if solver.state.live > before.live:
			rows.append(_case("box_boundary, tick %d" % tick, WHOLE, before, null, [], tick, SettlingScenes.TWIN_SEED, props))
			after.append(LiquidParity.copy_of(solver.state))
			var off := CellTick.spigot_off()
			var same := true
			for key: String in LiquidTwinSolver.EVENT_KEYS:
				same = same and event[key] == off[key]
			spigots.append(same)
		if solver.substeps_skipped() - skipped == LiquidConstants.SUBSTEPS_PER_TICK:
			asleep = tick
			break
	var figures: Array[int] = [asleep, solver.state_hash(), solver.state.live]
	return {"cases": rows, "after": after, "spigots": spigots, "figures": figures}


static func box_cases() -> Array[Dictionary]:
	## The width box's boundaries that divide, as WHOLE cases (box_replay).
	var rows: Array[Dictionary] = box_replay()["cases"]
	return rows


static func tally_sized(before: LiquidState, after: LiquidState, seen: Dictionary) -> void:
	## Counts in `seen` what a sized walk shows of SIZED_MUST_SEE: `before`
	## is a state with its lists and `after` what the twin's sized walk
	## made of it. Each is known from the two states alone, cell by cell,
	## by a sign that only it leaves (a walk may show a thing and leave no
	## such sign: the count is of the cases known to show it). In a cell's
	## run, with b a particle's amount before and a its amount after, the
	## halves the particles the walk appended that stand in the cell:
	##   - in a cell of MERGE_ABOVE or fewer live particles nothing
	##     merges, so a particle that died there joined in the mend, as
	##     the higher index of a sliver and its partner. A sliver that
	##     died with no sliver of its key before it in the run was no
	##     partner of an earlier sliver: it joined a particle before it;
	##   - a sliver grows first at its own turn, by a partner behind it
	##     (before its turn a join can only kill it); where the cell has
	##     no half its amount after tells that it grew;
	##   - a sliver whose amount stands was touched by nothing (one that
	##     grew is halved only from above the spawn amount, and half of
	##     that is no sliver's amount): it found no partner, beside a
	##     live particle of its key or alone of it;
	##   - the merge stops at MERGE_ABOVE: a cell above it before and
	##     under it after was taken there by the mend;
	##   - the merge leaves no particle above the spawn amount, so a
	##     particle that grew and stands above it was mended; and a
	##     sliver takes at most one particle that is no sliver, being
	##     none itself from then on, so a key with more dead particles
	##     that were no slivers than slivers lost one to the merge;
	##   - no join makes a particle above the size (a mend's sum is
	##     within it and a merge's within the spawn amount), and the lone
	##     clause (amendment 3, S33) is asked only of a particle the size
	##     rule's two clauses leave: a particle that stood above the size
	##     and holds less was halved by the size clause, whatever the
	##     cell holds; where the cell is left SPLIT_BELOW or more the
	##     clause in force had no say in it;
	##   - a half of more than half the spawn amount comes of a particle
	##     above the spawn amount, which the lone clause halves only in a
	##     cell that holds SPLIT_BELOW or more with the pass's splits so
	##     far; where what the run leaves and the cell's halves together
	##     are SPLIT_BELOW or fewer no division of the pass stood at
	##     that, so in a cell that held no particle above the size such
	##     a half is the clause in force's, which the mend opened where
	##     the cell held SPLIT_BELOW or more before;
	##   - while the pool has a slot left at the walk's end no split
	##     waited for one: a particle that stands as it was above the
	##     size beside three halves waits for the cap, and one that
	##     stands as it was above the spawn amount in a cell under
	##     SPLIT_BELOW was left when the pass's splits filled the cell;
	##     in a full pool a particle that stands as it was above the size
	##     beside fewer than three halves waits for a slot;
	##   - a dead particle keeps the credit it died with, and died
	##     holding at least its amount before: the two bound one of its
	##     join's two products from below.
	var roomy := after.live < after.capacity
	var halves_in := PackedInt32Array()
	halves_in.resize(before.cell_count)
	halves_in.fill(0)
	var large_halves_in := PackedInt32Array()
	large_halves_in.resize(before.cell_count)
	large_halves_in.fill(0)
	for half in range(before.live, after.live):
		halves_in[after.cell_of_particle(half)] += 1
		if after.particle(half, LiquidConstants.W_AMOUNT) > SPAWN / 2:
			large_halves_in[after.cell_of_particle(half)] += 1
		if after.particle(half, LiquidConstants.W_SINK_CREDIT) != 0:
			LiquidParity.count(seen, "a half that copies a credit")
	for cell in range(before.cell_count):
		var run := before.cell_particles.slice(before.cell_start[cell], before.cell_start[cell + 1])
		var halves := halves_in[cell]
		# By key: [the run's place of its first sliver, its slivers, its dead particles that were no slivers, its particles left].
		var keys := {}
		var live := 0
		var left := 0
		var above_before := 0
		var above_waiting := 0
		var above_halved := 0
		var mended := false
		for k in range(run.size()):
			var i := run[k]
			var b := before.particle(i, LiquidConstants.W_AMOUNT)
			var a := after.particle(i, LiquidConstants.W_AMOUNT)
			if b == 0:
				continue
			live += 1
			var key := _key_of(before, i)
			if not keys.has(key):
				keys[key] = [-1, 0, 0, 0]
			var of_key: Array = keys[key]
			if b < LiquidConstants.SIZE_MIN_Q:
				of_key[1] += 1
				if of_key[0] < 0:
					of_key[0] = k
			elif a == 0:
				of_key[2] += 1
			if a > 0:
				left += 1
				of_key[3] += 1
			if b > LiquidConstants.SIZE_MAX_Q:
				above_before += 1
				if a == b:
					above_waiting += 1
				elif a > 0:
					above_halved += 1
			if a > b and a > SPAWN:
				mended = true
		var merged := false
		for key: Array in keys:
			var of_key: Array = keys[key]
			if of_key[2] > of_key[1]:
				merged = true
		for k in range(run.size()):
			var i := run[k]
			var b := before.particle(i, LiquidConstants.W_AMOUNT)
			var a := after.particle(i, LiquidConstants.W_AMOUNT)
			if b == 0:
				continue
			var of_key: Array = keys[_key_of(before, i)]
			var sliver := b < LiquidConstants.SIZE_MIN_Q
			if sliver and a == 0 and live <= LiquidConstants.MERGE_ABOVE and of_key[0] == k:
				LiquidParity.count(seen, "a sliver joined into a particle before it")
			if sliver and a > b and live <= LiquidConstants.MERGE_ABOVE and halves == 0:
				LiquidParity.count(seen, "a sliver that takes a partner behind it")
			if sliver and a == b:
				LiquidParity.count(seen, "a sliver that stays beside a particle of its key" if of_key[3] > 1 else "a sliver alone of its key")
			if a == 0:
				var credit := after.particle(i, LiquidConstants.W_SINK_CREDIT)
				if absi(credit) * b > LiquidMath.I32_MAX:
					LiquidParity.count(seen, "a join whose credit product passes a word")
				if credit < 0:
					LiquidParity.count(seen, "a join of a negative credit")
			if (roomy and a == b and b > SPAWN and b <= LiquidConstants.SIZE_MAX_Q and left < LiquidConstants.SPLIT_BELOW
					and halves > 0):
				LiquidParity.count(seen, "a particle the clause in force leaves once the pass's splits fill the cell")
		if live > LiquidConstants.MERGE_ABOVE and left < LiquidConstants.MERGE_ABOVE:
			LiquidParity.count(seen, "a crowded cell the mend takes under MERGE_ABOVE")
		if mended and merged and halves > 0:
			LiquidParity.count(seen, "a cell that mends, merges and splits")
		if above_halved > 0 and left >= LiquidConstants.SPLIT_BELOW:
			LiquidParity.count(seen, "a split by the size in a cell not under SPLIT_BELOW")
		if (large_halves_in[cell] > 0 and left + halves <= LiquidConstants.SPLIT_BELOW and above_before == 0
				and live >= LiquidConstants.SPLIT_BELOW and live <= LiquidConstants.MERGE_ABOVE):
			LiquidParity.count(seen, "a cell the mend takes under SPLIT_BELOW, which then splits")
		if roomy and halves == LiquidApplyLayout.SPLITS_PER_CELL and above_waiting > 0:
			LiquidParity.count(seen, "a cell that stops at three splits")
		if not roomy and halves < LiquidApplyLayout.SPLITS_PER_CELL and above_waiting > 0:
			LiquidParity.count(seen, "a particle above the size left for want of a slot")


static func tally_lone(row: Dictionary, seen: Dictionary) -> void:
	## Counts in `seen` what a case's sized walk shows of the lone clause
	## (amendment 3, S33), the two last things of SIZED_MUST_SEE, by the
	## twin's own counts (LiqSettleTally.lone_splits and lone_flight,
	## which LiqMergeSplit.run feeds when it is handed a tally) on a
	## copy of the case's state at its tick and seed: the particles the
	## clause divided, and those every condition of it held for but the
	## flight test. The two states alone do not tell a half of the lone
	## clause from one of the clause in force by a sign that only it
	## leaves.
	var counts := LiqSettleTally.new()
	LiqMergeSplit.run(LiquidParity.copy_of(row["state"]), row["tick"], row["seed"], counts)
	var divided := "a lone particle the lone clause divides"
	var flying := "a lone particle in flight, which the lone clause leaves"
	seen[divided] = int(seen.get(divided, 0)) + counts.lone_splits
	seen[flying] = int(seen.get(flying, 0)) + counts.lone_flight


static func _key_of(s: LiquidState, i: int) -> Array:
	## Particle i's merge key: its substance, kind and two solute ids.
	var key: Array = []
	for at: int in LiqMergeSplit.KEY_WORDS:
		key.append(s.particle(i, at))
	return key


static func event_of(row: Dictionary) -> Dictionary:
	## The spigot event a whole apply of the case hands: on for
	## apply_mixed, water from the middle of cell (1, 1) at the scenes'
	## rate, else off.
	if row["name"] == "apply_mixed":
		return {"on": true, "x_q": POS_ONE + POS_ONE / 2, "y_q": POS_ONE + POS_ONE / 2, "vel_x_q": 0, "vel_y_q": L.POUR_AIM_Y_Q,
			"substance": H.WATER, "rate_q": L.POUR_RATE_Q}
	return CellTick.spigot_off()


static func run_twin(row: Dictionary, s: LiquidState) -> Dictionary:
	## The twin's stage of the case on s (for WHOLE the twin solver's
	## apply over s, the solver fresh at the case's seed); returns
	## {"taken": the spawn entries the pool took, 0 for a stage that spawns
	## nothing, "woken": whether the stage woke the solver}.
	var stage: String = row["stage"]
	var edits: LiquidEdits = row["edits"]
	var spawns: Array[Dictionary] = row["spawns"]
	var tick: int = row["tick"]
	var run_seed: int = row["seed"]
	var taken := 0
	var woken := false
	match stage:
		LiquidDispatchPlan.APPLY:
			edits.sort()
			LiqApply.run(s, edits)
		LiquidDispatchPlan.COMPACT:
			LiqCompact.run(s)
		LiquidDispatchPlan.SPAWN:
			taken = LiqSpawn.run(s, spawns, tick, run_seed)
		LiquidDispatchPlan.MERGE_SPLIT:
			woken = LiqMergeSplit.run(s, tick, run_seed)
		WHOLE:
			var props: CellProps = row["props"]
			var twin := LiquidParity.twin_over(s, props, run_seed, 0)
			twin.apply(edits, spawns, event_of(row), tick)
			taken = twin.get(LiquidParity.TWIN_SPAWNS_TAKEN)
			woken = twin.get(LiquidParity.TWIN_WOKEN)
	return {"taken": taken, "woken": woken}


static func tally(row: Dictionary, before: LiquidState, after: LiquidState, result: Dictionary, seen: Dictionary) -> void:
	## Counts in `seen` what the case shows of MUST_SEE: `before` is the
	## case's state and `after` what the twin's stage made of it, `result`
	## what run_twin returned.
	var stage: String = row["stage"]
	var edits: LiquidEdits = row["edits"]
	var spawns: Array[Dictionary] = row["spawns"]
	var tick: int = row["tick"]
	var run_seed: int = row["seed"]
	if stage == LiquidDispatchPlan.APPLY:
		_tally_edits(edits, before, after, seen)
	elif stage == LiquidDispatchPlan.COMPACT:
		_tally_compact(before, seen)
	elif stage == LiquidDispatchPlan.SPAWN:
		var handed := LiqSpawn.entries_of(spawns)
		var taken: int = result["taken"]
		if spawns.is_empty():
			LiquidParity.count(seen, "an apply with no request")
		if handed > taken and taken > 0:
			LiquidParity.count(seen, "a spawn entry refused")
		if handed > 0 and taken == 0:
			LiquidParity.count(seen, "every spawn entry refused")
		if handed > before.capacity:
			LiquidParity.count(seen, "a spawn list longer than the pool")
		var place := 0
		for request in spawns:
			var parts := LiqSpawn.parts_of(int(request["amount"]))
			if parts > 1:
				LiquidParity.count(seen, "a request of several entries")
			if taken > place and taken < place + parts:
				LiquidParity.count(seen, "a pool that takes a part of a request")
			place += parts
		if tick > LiquidMath.MASK32 and run_seed > LiquidMath.MASK32:
			LiquidParity.count(seen, "a tick and a seed past a word")
	elif stage == LiquidDispatchPlan.MERGE_SPLIT:
		_tally_reshape(before, after, tick, run_seed, seen)


static func _tally_edits(edits: LiquidEdits, before: LiquidState, after: LiquidState, seen: Dictionary) -> void:
	## The edits' branches: what the list holds and what the particles show
	## of it.
	var removes := {}
	for e in range(edits.size()):
		var kind := edits.kind[e]
		if kind == LiquidEdits.REMOVE:
			if edits.c[e] == 0:
				LiquidParity.count(seen, "a remove of nothing")
			var key := "%d %d %d" % [edits.cell[e], edits.a[e], edits.b[e]]
			if removes.has(key):
				LiquidParity.count(seen, "two removes of one key in a cell")
			removes[key] = true
		elif kind == LiquidEdits.SCALE_SOLUTE:
			LiquidParity.count(seen, "a scale of a solute")
			for i in range(before.live):
				if before.cell_of_particle(i) != edits.cell[e] or before.particle(i, LiquidConstants.W_AMOUNT) != 0:
					continue
				# A dead particle of the cell that holds the id with an amount the ratio would change: a scale that touched it would show.
				for slot: PackedInt32Array in [PackedInt32Array([LiquidConstants.W_SOLUTE_A, LiquidConstants.W_SOLUTE_AMT_A]),
						PackedInt32Array([LiquidConstants.W_SOLUTE_B, LiquidConstants.W_SOLUTE_AMT_B])]:
					var solute_amount := before.particle(i, slot[1])
					if before.particle(i, slot[0]) == edits.a[e] and FixedMath.mul_div(solute_amount, edits.b[e], edits.c[e]) != solute_amount:
						LiquidParity.count(seen, "a scale over a dead particle that holds the solute")
		elif kind == LiquidEdits.SET_ENERGY:
			if edits.a[e] > LiquidMath.MASK32:
				LiquidParity.count(seen, "an energy past a word")
			for i in range(before.live):
				if before.cell_of_particle(i) == edits.cell[e] and before.particle(i, LiquidConstants.W_AMOUNT) > 0:
					_tally_product(edits.a[e], before, i, seen)
				if before.cell_of_particle(i) == edits.cell[e] and before.particle(i, LiquidConstants.W_AMOUNT) == 0:
					LiquidParity.count(seen, "an energy over a dead particle")
					if before.particle(i, LiquidConstants.W_ENERGY) != 0:
						LiquidParity.count(seen, "an energy over a dead particle that holds energy")
		elif kind == LiquidEdits.ADD_SOLUTE and edits.c[e] != 0:
			var total := 0
			for i in range(before.live):
				if before.cell_of_particle(i) == edits.cell[e] and before.particle(i, LiquidConstants.W_SUBSTANCE) == edits.a[e]:
					total += before.particle(i, LiquidConstants.W_AMOUNT)
			if total > LiquidMath.MASK32:
				LiquidParity.count(seen, "a total of amounts past a word")
			_tally_empty_share(edits, e, after, seen)
	if LiquidApplyLayout.pack_edits(edits, before.cell_count).size() > 1:
		LiquidParity.count(seen, "a list of edits past the rows' room")
	for i in range(before.live):
		if before.particle(i, LiquidConstants.W_AMOUNT) > 0 and after.particle(i, LiquidConstants.W_AMOUNT) == 0:
			LiquidParity.count(seen, "a remove that kills a particle")
		var a_was := before.particle(i, LiquidConstants.W_SOLUTE_A)
		var b_was := before.particle(i, LiquidConstants.W_SOLUTE_B)
		if a_was == 0 and after.particle(i, LiquidConstants.W_SOLUTE_A) != 0:
			LiquidParity.count(seen, "an add that claims a first slot")
		if b_was == 0 and after.particle(i, LiquidConstants.W_SOLUTE_B) != 0:
			LiquidParity.count(seen, "an add that claims a second slot")
		if a_was != 0 and after.particle(i, LiquidConstants.W_SOLUTE_AMT_A) > before.particle(i, LiquidConstants.W_SOLUTE_AMT_A):
			LiquidParity.count(seen, "an add into a held slot")


static func _tally_product(energy: int, before: LiquidState, i: int, seen: Dictionary) -> void:
	## The product of a SET_ENERGY's figure and the fine thermal mass of
	## live particle i, as the stage forms it (liq_apply.glsl's
	## mul_div_wide: three words, the figure's low word times the mass with
	## the figure's high word times it a word up): counted when it passes 63
	## bits, where the twin's 64-bit product wrapped until the safety item's
	## part 1 (the third word in use, or the second word's top bit set), and
	## when the sum that forms the second word carries into the third, the
	## stage's first hold.
	var sub := before.particle(i, LiquidConstants.W_SUBSTANCE)
	var fine := LiquidMath.thermal_mass_fine(before.particle(i, LiquidConstants.W_AMOUNT), before.substance_density[sub],
		before.substance_capacity[sub]) & LiquidMath.MASK32
	var low := LiquidApplyPack.umul(energy & LiquidMath.MASK32, fine)
	var high := LiquidApplyPack.umul((energy >> 32) & LiquidMath.MASK32, fine)
	var second := high[1] + low[0]
	var third := high[0] + (second >> 32)
	if third != 0 or (second & LiquidMath.MASK32) > LiquidMath.I32_MAX:
		LiquidParity.count(seen, "an energy whose product with a fine mass passes 63 bits")
	if second > LiquidMath.MASK32:
		LiquidParity.count(seen, "an energy whose product with a fine mass carries into a third word")


static func _tally_empty_share(edits: LiquidEdits, e: int, after: LiquidState, seen: Dictionary) -> void:
	## The add_solute e, whose amount is above 0: counts a particle of the
	## solvent whose share of it floors to 0 and which would show a slot
	## claimed for nothing. The shares are formed on the amounts the cell's
	## removes left, which `after` holds (the removes run before the adds,
	## and neither an add nor an energy changes an amount): floor(c * a_i /
	## A) over the cell's live liquid particles of the solvent, A their
	## sum. The particle counted is not the lowest of them (the remainder's
	## taker), holds the solute in neither slot and has an empty one, which
	## is empty still.
	var cell := edits.cell[e]
	var solvent := edits.a[e]
	var solute := edits.b[e]
	var total := 0
	var lowest := -1
	var members := PackedInt32Array()
	for i in range(after.live):
		if (after.cell_of_particle(i) == cell and after.particle(i, LiquidConstants.W_AMOUNT) > 0
				and after.particle(i, LiquidConstants.W_SUBSTANCE) == solvent and after.particle(i, LiquidConstants.W_KIND) == LIQUID):
			members.append(i)
			total += after.particle(i, LiquidConstants.W_AMOUNT)
			if lowest < 0:
				lowest = i
	for i in members:
		var slot_a := after.particle(i, LiquidConstants.W_SOLUTE_A)
		var slot_b := after.particle(i, LiquidConstants.W_SOLUTE_B)
		if (i != lowest and FixedMath.mul_div(edits.c[e], after.particle(i, LiquidConstants.W_AMOUNT), total) == 0
				and slot_a != solute and slot_b != solute and (slot_a == 0 or slot_b == 0)):
			LiquidParity.count(seen, "an add whose share of nothing claims no slot")


static func _tally_compact(before: LiquidState, seen: Dictionary) -> void:
	## The compaction's shapes: where the dead particles of the state lie.
	var dead := 0
	var longest := 0
	var run := 0
	var first_live := -1
	var last_live := -1
	for i in range(before.live):
		if before.particle(i, LiquidConstants.W_AMOUNT) == 0:
			dead += 1
			run += 1
			longest = maxi(longest, run)
		else:
			run = 0
			if first_live < 0:
				first_live = i
			last_live = i
	if before.live == 0:
		LiquidParity.count(seen, "a compaction of no particle")
	elif dead == 0:
		LiquidParity.count(seen, "a compaction with no dead particle")
	elif dead == before.live:
		LiquidParity.count(seen, "a compaction of dead particles alone")
	else:
		if first_live > 0:
			LiquidParity.count(seen, "dead particles before the first survivor")
		if last_live < before.live - 1:
			LiquidParity.count(seen, "dead particles behind the last survivor")
	if longest > LiquidApplyLayout.COMPACT_BLOCK:
		LiquidParity.count(seen, "a dead run longer than a block")


static func _tally_reshape(before: LiquidState, after: LiquidState, tick: int, run_seed: int, seen: Dictionary) -> void:
	## The merge's and the split's branches, cell by cell: what the cell
	## held before and what the twin left.
	var appended := after.live - before.live
	var due_all := 0
	var merged_any := false
	for cell in range(before.cell_count):
		var live := 0
		var dead := 0
		var large := 0
		var killed := 0
		var halved := 0
		for k in range(before.cell_start[cell], before.cell_start[cell + 1]):
			var i := before.cell_particles[k]
			var amount := before.particle(i, LiquidConstants.W_AMOUNT)
			var left := after.particle(i, LiquidConstants.W_AMOUNT)
			if amount == 0:
				dead += 1
				continue
			live += 1
			if amount > SPAWN:
				large += 1
			if left == 0:
				killed += 1
			elif left < amount:
				halved += 1
				if amount % 2 == 1:
					LiquidParity.count(seen, "an odd amount halved")
		if live > LiquidConstants.MERGE_ABOVE:
			if killed > 0:
				merged_any = true
				LiquidParity.count(seen, "a cell that merges")
				if dead > 0:
					LiquidParity.count(seen, "a dead particle in a merging cell")
			else:
				LiquidParity.count(seen, "a crowded cell that does not merge")
				if _kind_alone_parts(before, cell):
					LiquidParity.count(seen, "a pair within the spawn amount that the kind alone keeps apart")
		elif live > 0 and live < LiquidConstants.SPLIT_BELOW:
			due_all += mini(large, LiquidConstants.SPLIT_BELOW - live)
			if halved > 1:
				LiquidParity.count(seen, "a cell that splits twice")
	if due_all > appended:
		LiquidParity.count(seen, "a split refused for want of a slot")
		if merged_any:
			LiquidParity.count(seen, "a merge and a refused split in one walk")
	for n in range(appended):
		var half := before.live + n
		var cell := after.cell_of_particle(half)
		var on_y := FixedMath.hash32(run_seed, tick, cell, LiqMergeSplit.SPLIT_AXIS_SALT) & 1 == 1
		# The draw of the low words alone, the axis a stage that dropped the high words of the seed and of the tick would choose.
		var low_on_y := FixedMath.hash32(run_seed & LiquidMath.MASK32, tick & LiquidMath.MASK32, cell, LiqMergeSplit.SPLIT_AXIS_SALT) & 1 == 1
		if low_on_y != on_y:
			LiquidParity.count(seen, "a split whose axis the high words of the tick and the seed choose")
		var at := LiquidConstants.W_POS_Y if on_y else LiquidConstants.W_POS_X
		var from := -1
		for k in range(before.cell_start[cell], before.cell_start[cell + 1]):
			var i := before.cell_particles[k]
			if absi(after.particle(i, at) - after.particle(half, at)) == LiquidConstants.SPLIT_OFFSET_Q and from < 0:
				from = i
		if from >= 0:
			var forward := after.particle(half, at) > after.particle(from, at)
			LiquidParity.count(seen, "a split %s on %s" % ["forward" if forward else "backward", "y" if on_y else "x"])


static func _kind_alone_parts(s: LiquidState, cell: int) -> bool:
	## Whether the run of `cell` in the lists of s holds two live particles
	## whose amounts together are within the spawn amount and which share
	## substance and both solute ids and differ in kind: a pair the merge
	## key's kind alone keeps apart.
	for ki in range(s.cell_start[cell], s.cell_start[cell + 1]):
		var i := s.cell_particles[ki]
		var a_i := s.particle(i, LiquidConstants.W_AMOUNT)
		if a_i == 0:
			continue
		for kj in range(ki + 1, s.cell_start[cell + 1]):
			var j := s.cell_particles[kj]
			var a_j := s.particle(j, LiquidConstants.W_AMOUNT)
			if a_j == 0 or a_i + a_j > SPAWN or s.particle(i, LiquidConstants.W_KIND) == s.particle(j, LiquidConstants.W_KIND):
				continue
			if (s.particle(i, LiquidConstants.W_SUBSTANCE) == s.particle(j, LiquidConstants.W_SUBSTANCE)
					and s.particle(i, LiquidConstants.W_SOLUTE_A) == s.particle(j, LiquidConstants.W_SOLUTE_A)
					and s.particle(i, LiquidConstants.W_SOLUTE_B) == s.particle(j, LiquidConstants.W_SOLUTE_B)):
				return true
	return false


static func _case(case_name: String, stage: String, s: LiquidState, edits: LiquidEdits = null, spawns: Array = [], tick: int = 3,
		run_seed: int = SEED, props: CellProps = null) -> Dictionary:
	## One case; no edits is an empty list, the requests are typed, and no
	## table is the fixture's.
	var requests: Array[Dictionary] = []
	requests.assign(spawns)
	return {"name": case_name, "stage": stage, "state": s, "edits": edits if edits != null else LiquidEdits.new(), "spawns": requests,
		"tick": tick, "seed": run_seed, "props": props if props != null else L.props()}


static func blank(width: int, height: int) -> LiquidState:
	## A width by height state with the fixture's substance table, no
	## obstacle and no particle.
	var s := LiquidState.new(width, height, L.props().size())
	s.set_substance_table(L.props())
	return s


static func put(s: LiquidState, cell: int, sub: int, kind: int, amount: int, energy: int, solutes: Array[int] = [0, 0, 0, 0]) -> int:
	## Appends a particle in `cell`, at a place and a velocity its index
	## gives it, with its two solute slots [id a, amount a, id b, amount
	## b]; returns its index.
	var n := s.live
	var x := (cell % s.width) * POS_ONE + 2000 + (n * 37) % 60_000
	var y := (cell / s.width) * POS_ONE + 3000 + (n * 91) % 60_000
	var i := L.add(s, x, y, 11 * (n % 17) - 80, 70 - 9 * (n % 13), sub, kind, amount, energy)
	var base := i * WORDS
	s.particles[base + LiquidConstants.W_SOLUTE_A] = solutes[0]
	s.particles[base + LiquidConstants.W_SOLUTE_AMT_A] = solutes[1]
	s.particles[base + LiquidConstants.W_SOLUTE_B] = solutes[2]
	s.particles[base + LiquidConstants.W_SOLUTE_AMT_B] = solutes[3]
	return i


static func _listed(s: LiquidState) -> LiquidState:
	## s with the cell lists of its particles built, as the stage before
	## the edits and before the merge leaves them.
	LiqCellLists.run(s)
	return s


static func _each_kind_state() -> LiquidState:
	## edits_each_kind: cell 5 holds three water particles (400_000,
	## 300_000 and 300_000, a cell's worth) with ash and gravel in their
	## slots, a steam bubble, a dead particle, a particle of water of the
	## gas kind (the edits' key is the substance and the kind: neither the
	## remove nor the add may touch it) and, last, a quantum of water with
	## two empty slots; and cell 6 a water and a mercury particle, the two
	## cells' particles laid in turn. The dead particle holds an energy of
	## 555, 21 of ash and 8 of gravel (plan Task 21b's fix round 1, the
	## tests review's Minor 3): the cell's energy stores 0 over the 555,
	## and its scale of the ash by 1 / 3, which would make the 21 a 7,
	## passes the particle over (R10). The quantum (the review's Important
	## 3 (b)): the remove's share of it is floor(1 * 250_001 / 1_000_000)
	## = 0 and the remainder is the first particle's, so it stays 1; the
	## add of 77 of gravel then shares over 299_999 + 225_000 + 225_000 +
	## 1 = 750_000 of water: 30, 23, 23 and, for the quantum, floor(77 * 1
	## / 750_000) = 0, which claims neither of its empty slots; the 1 left
	## of the 77 goes to the first particle.
	var s := blank(4, 4)
	put(s, 5, H.WATER, LIQUID, 400_000, 4000, [H.ASH, 90, 0, 0])
	put(s, 6, H.WATER, LIQUID, 200_000, 2000)
	put(s, 5, H.WATER, LIQUID, 300_000, 3000, [H.GRAVEL, 40, H.ASH, 31])
	put(s, 5, H.STEAM, GAS, 50_000, 700)
	put(s, 5, H.WATER, LIQUID, 0, 555, [H.ASH, 21, H.GRAVEL, 8])
	put(s, 5, H.WATER, LIQUID, 300_000, 3000)
	put(s, 6, H.MERCURY, LIQUID, 500_000, 900, [H.ASH, 5, H.GRAVEL, 6])
	put(s, 5, H.WATER, GAS, 123_456, 77)
	put(s, 5, H.WATER, LIQUID, 1, 3)
	return _listed(s)


static func _each_kind_edits() -> LiquidEdits:
	## The edits of edits_each_kind, queued out of the order they run in.
	var edits := LiquidEdits.new()
	edits.add_set_energy(5, 1_000_003)
	edits.add_add_solute(5, H.WATER, H.GRAVEL, 77)
	edits.add_set_energy(6, 55)
	edits.add_remove(5, H.WATER, LIQUID, 250_001, 1_000_000)
	edits.add_add_solute(6, H.WATER, H.GRAVEL, 5)
	edits.add_scale_solute(5, H.ASH, 1, 3)
	edits.add_add_solute(6, H.MERCURY, H.ASH, 10)
	return edits


static func _kill_state() -> LiquidState:
	## edits_removes_kill: cell 9 holds three sand grains with energies and
	## solute amounts and two water particles, cell 10 a water particle.
	var s := blank(4, 4)
	put(s, 9, H.SAND, SEDIMENT, 100, 11, [H.ASH, 7, H.GRAVEL, 3])
	put(s, 9, H.WATER, LIQUID, 600_000, 6000)
	put(s, 9, H.SAND, SEDIMENT, 200, 22, [H.ASH, 9, 0, 0])
	put(s, 9, H.SAND, SEDIMENT, 300, 33)
	put(s, 9, H.WATER, LIQUID, 300_000, 3000)
	put(s, 10, H.WATER, LIQUID, 123_456, 77)
	return _listed(s)


static func _kill_edits() -> LiquidEdits:
	## The whole of the sand of cell 9, an energy for the cell, and a
	## remove of nothing in cell 10.
	var edits := LiquidEdits.new()
	edits.add_set_energy(9, 5000)
	edits.add_remove(9, H.SAND, SEDIMENT, 600, 600)
	edits.add_remove(10, H.WATER, LIQUID, 0, 123_456)
	return edits


static func _twice_state() -> LiquidState:
	## edits_one_key_twice: cell 5 holds 300_000, 300_000 and 400_000 of
	## water.
	var s := blank(4, 4)
	put(s, 5, H.WATER, LIQUID, 300_000, 3000)
	put(s, 5, H.WATER, LIQUID, 300_000, 3000)
	put(s, 5, H.WATER, LIQUID, 400_000, 4000)
	return _listed(s)


static func _twice_edits() -> LiquidEdits:
	## Two removes of the cell's water, 300_000 and then 500_000 of the
	## 1_000_000 the merge reported.
	var edits := LiquidEdits.new()
	edits.add_remove(5, H.WATER, LIQUID, 300_000, 1_000_000)
	edits.add_remove(5, H.WATER, LIQUID, 500_000, 1_000_000)
	return edits


static func _wide_state() -> LiquidState:
	## edits_energy_wide: cell 6 holds six mercury particles of a cell
	## each, cell 9 three steam particles of one quantum (their fine masses
	## 0), cell 10 two dead particles.
	var s := blank(4, 4)
	for _n in range(6):
		put(s, 6, H.MERCURY, LIQUID, ONE, 100)
	for _n in range(3):
		put(s, 9, H.STEAM, GAS, 1, 5)
	put(s, 10, H.WATER, LIQUID, 0, 0)
	put(s, 10, H.WATER, LIQUID, 0, 0)
	return _listed(s)


static func _wide_edits() -> LiquidEdits:
	## An energy of 2^33 + 12_345 for cell 6, 999 for cell 9 and 0 for
	## cell 10.
	var edits := LiquidEdits.new()
	edits.add_set_energy(6, 2 * LiquidMath.TWO32 + 12_345)
	edits.add_set_energy(9, 999)
	edits.add_set_energy(10, 0)
	return edits


static func _batches_state() -> LiquidState:
	## edits_two_batches: a 2x2 grid, three water particles with ash and
	## gravel in cell 1 and two in cell 2.
	var s := blank(2, 2)
	put(s, 1, H.WATER, LIQUID, 500_000, 5000, [H.ASH, 900, H.GRAVEL, 300])
	put(s, 1, H.WATER, LIQUID, 300_000, 3000, [H.GRAVEL, 70, 0, 0])
	put(s, 1, H.WATER, LIQUID, 200_000, 2000)
	put(s, 2, H.WATER, LIQUID, 250_000, 2500)
	put(s, 2, H.WATER, LIQUID, 150_000, 1500)
	return _listed(s)


static func _batches_edits() -> LiquidEdits:
	## Twenty edits: for cell 1 twelve scales (ash and gravel in turn, by
	## 7 / 3, 2 / 5 and 1 / 1), a remove, an add of gravel (a slot each
	## particle holds or has free) and four energies; for cell 2 a remove
	## of all it holds and an energy of 0.
	var edits := LiquidEdits.new()
	var ratios: Array[Array] = [[7, 3], [2, 5], [1, 1]]
	for n in range(12):
		var ratio: Array = ratios[n % 3]
		edits.add_scale_solute(1, H.ASH if n % 2 == 0 else H.GRAVEL, ratio[0], ratio[1])
	for n in range(4):
		edits.add_set_energy(1, 40_000 + 1000 * n)
	edits.add_remove(1, H.WATER, LIQUID, 100_000, 1_000_000)
	edits.add_add_solute(1, H.WATER, H.GRAVEL, 1000)
	edits.add_remove(2, H.WATER, LIQUID, 400_000, 400_000)
	edits.add_set_energy(2, 0)
	return edits


static func _crowded_edit_state() -> LiquidState:
	## edits_crowded: a 16x16 grid whose whole pool, 4096 particles of a
	## cell of water each, stands in cell 37.
	var s := blank(16, 16)
	for _n in range(s.capacity):
		put(s, 37, H.WATER, LIQUID, ONE, 1000)
	return _listed(s)


static func _crowded_edits() -> LiquidEdits:
	## An add of 1_000_000 of ash to the water of cell 37 and an energy of
	## 2^32 + 7 for it: a cell of water has a fine mass of 2^30, so the
	## twin's product of the energy and a mass stays under 2^63 (the
	## design's bound: a cell's energy under 2^33).
	var edits := LiquidEdits.new()
	edits.add_add_solute(37, H.WATER, H.ASH, 1_000_000)
	edits.add_set_energy(37, LiquidMath.TWO32 + 7)
	return edits


static func _dense_state() -> LiquidState:
	## edits_dense and apply_dense: a 5x4 state over LiquidTestHelpers.
	## dense_props' table with dense_cell's crowd in each of the six cells
	## DENSE_CELLS, laid a cell at a time: thirty-one particles of FRAC_ONE
	## of Dense, one of FRAC_ONE / 2 and one of FRAC_ONE / 2 + 7, at rest at
	## the cell's centre, energy 0; 198 particles of the grid's 320 slots,
	## the cell lists built. A full particle's fine thermal mass is
	## 4_294_963_200, 4096 under 2^32 (LiquidTestHelpers.DENSE_MASSES).
	var p := L.dense_props()
	var s := LiquidState.new(5, 4, p.size())
	s.set_substance_table(p)
	for cell in DENSE_CELLS:
		for amount in L.dense_amounts():
			L.add(s, (cell % s.width) * POS_ONE + POS_ONE / 2, (cell / s.width) * POS_ONE + POS_ONE / 2, 0, 0, L.DENSE, LIQUID, amount, 0)
	return _listed(s)


static func dense_figures() -> Array[int]:
	## The energies of the dense cases, one a cell of DENSE_CELLS: the
	## figures of LiquidTestHelpers.DENSE_PARTITIONS' rows, in their order.
	var figures: Array[int] = []
	for row: Array in L.DENSE_PARTITIONS:
		var figure: int = row[0]
		figures.append(figure)
	return figures


static func _dense_edits() -> LiquidEdits:
	## An energy for each of the six cells of _dense_state, dense_figures
	## in the cells' order, queued from the last cell to the first.
	var figures := dense_figures()
	var edits := LiquidEdits.new()
	for k in range(DENSE_CELLS.size() - 1, -1, -1):
		edits.add_set_energy(DENSE_CELLS[k], figures[k])
	return edits


static func _long_requests() -> Array:
	## spawn_past_the_pool and apply_past_the_pool: two requests sorted by
	## cell, 301 entries for a pool of 256 slots. Two hundred cells of water
	## in cell 3, 200 entries of FRAC_ONE at an energy of 1000 each; and a
	## hundred cells and seven quanta of mercury in cell 9 at an energy of
	## 1_000_003, 101 entries: 104_857_607 = 101 * 1_038_194 + 13, so the
	## ranks 0 to 12 hold 1_038_195 and the rest 1_038_194, and 1_000_003 =
	## 101 * 9901 + 2, so the ranks 0 and 1 hold 9902 and the rest 9901. An
	## empty pool takes the 200 of water and the mercury's ranks 0 to 55;
	## its ranks 56 to 100 are the tail.
	return [
		{"cell": 3, "substance": H.WATER, "kind": LIQUID, "amount": 200 * ONE, "energy": 200_000},
		{"cell": 9, "substance": H.MERCURY, "kind": LIQUID, "amount": 100 * ONE + 7, "energy": 1_000_003},
	]


static func _numbered(count: int, dead_from: int, dead_to: int, step: int) -> LiquidState:
	## A 4x4 state of `count` water particles, sixteen a cell, each word of
	## each telling its index (its energy the index, its solute amounts
	## twice and three times it), the particles dead_from, dead_from + step
	## and so on under dead_to dead.
	var s := blank(4, 4)
	for n in range(count):
		var dead := n >= dead_from and n < dead_to and (n - dead_from) % step == 0
		put(s, n / 16, H.WATER, LIQUID, 0 if dead else 2000 + n, n, [H.ASH, 2 * n, H.GRAVEL, 3 * n])
	return s


static func _requests() -> Array:
	## Four spawn requests sorted by cell: two and a half cells of water
	## in cell 3 (three entries), a puff of steam there too (its rank goes
	## on from the water's), a cell of sand as sediment in cell 9 and a
	## quantum of mercury in cell 15.
	return [
		{"cell": 3, "substance": H.WATER, "kind": LIQUID, "amount": 5 * ONE / 2, "energy": 70_001},
		{"cell": 3, "substance": H.STEAM, "kind": GAS, "amount": 5000, "energy": 9},
		{"cell": 9, "substance": H.SAND, "kind": SEDIMENT, "amount": ONE, "energy": 0},
		{"cell": 15, "substance": H.MERCURY, "kind": LIQUID, "amount": 1, "energy": 1},
	]


static func _blocked_state() -> LiquidState:
	## merge_blocked: cell 5 holds seventeen of 70_000 (no two within the
	## spawn amount), cell 6 seventeen of 60_000, each with a solute id of
	## its own slot pattern (no two of one key), and cell 9 fifteen of
	## 70_000 with one of 65_537 and one of 65_536 (the only pair, one
	## quantum past the spawn amount) and a quantum of mercury behind
	## them: with a least amount of 1 in the cell no particle is passed
	## over, so the pair is weighed, by its amounts, and not skipped. And
	## cell 10 holds sixteen of 70_000 and, last, one of 60_000 of water
	## of the gas kind (plan Task 21b's fix round 1, the tests review's
	## Important 3 (c)): two of 70_000 pass the spawn amount, and 70_000
	## with the 60_000 are 130_000, within it (the least amount, 60_000,
	## lets none of the sixteen be passed over: 70_000 is under 131_072 -
	## 60_000), so each of the sixteen is a pair with the last by amount,
	## by substance and by solute ids, and the kind alone says no.
	var s := blank(4, 4)
	for _n in range(17):
		put(s, 5, H.WATER, LIQUID, 70_000, 700)
	for n in range(17):
		put(s, 6, H.WATER, LIQUID, 60_000, 600, [1 + n % 8, 5, 1 + n / 8, 6])
	for _n in range(15):
		put(s, 9, H.WATER, LIQUID, 70_000, 700)
	put(s, 9, H.WATER, LIQUID, 65_537, 655)
	put(s, 9, H.WATER, LIQUID, 65_536, 655)
	put(s, 9, H.MERCURY, LIQUID, 1, 1)
	for _n in range(16):
		put(s, 10, H.WATER, LIQUID, 70_000, 700)
	put(s, 10, H.WATER, GAS, 60_000, 600)
	return _listed(s)


static func _cascade_state() -> LiquidState:
	## merge_cascade: cell 5 holds thirty of 5000 with odd energies and
	## solute amounts and three dead particles between them; cell 10
	## twenty-four of 30_000.
	var s := blank(4, 4)
	for n in range(30):
		put(s, 5, H.WATER, LIQUID, 5000, 51 + 2 * n, [H.ASH, 3 + 2 * n, H.GRAVEL, 1 + 2 * n])
		if n % 10 == 4:
			put(s, 5, H.WATER, LIQUID, 0, 0, [H.ASH, 0, H.GRAVEL, 0])
	for _n in range(24):
		put(s, 10, H.WATER, LIQUID, 30_000, 301)
	return _listed(s)


static func _means_state() -> LiquidState:
	## merge_means: cell 5 holds fifteen of 70_000 of mercury and three
	## pairs of water at the spawn amount exactly, 1 with 131_071, 65_536
	## with 65_536 and 131_071 with 1, each pair of a kind of its own,
	## their velocities at both ends of a word and their positions at the
	## cell's first and last quanta.
	var s := blank(4, 4)
	for _n in range(15):
		put(s, 5, H.MERCURY, LIQUID, 70_000, 700)
	var pairs: Array[Array] = [[1, SPAWN - 1, LIQUID], [SPAWN / 2, SPAWN / 2, SEDIMENT], [SPAWN - 1, 1, GAS]]
	for pair in pairs:
		var first := put(s, 5, H.WATER, pair[2], pair[0], 9)
		var second := put(s, 5, H.WATER, pair[2], pair[1], 11)
		s.particles[first * WORDS + LiquidConstants.W_POS_X] = POS_ONE
		s.particles[first * WORDS + LiquidConstants.W_POS_Y] = 2 * POS_ONE - 1
		s.particles[second * WORDS + LiquidConstants.W_POS_X] = 2 * POS_ONE - 1
		s.particles[second * WORDS + LiquidConstants.W_POS_Y] = POS_ONE
		s.particles[first * WORDS + LiquidConstants.W_VEL_X] = LiquidMath.I32_MAX
		s.particles[first * WORDS + LiquidConstants.W_VEL_Y] = LiquidMath.I32_MIN
		s.particles[second * WORDS + LiquidConstants.W_VEL_X] = LiquidMath.I32_MIN
		s.particles[second * WORDS + LiquidConstants.W_VEL_Y] = LiquidMath.I32_MAX
	return _listed(s)


static func _big(s: LiquidState, cell: int, low: bool) -> int:
	## A water particle of the odd amount 400_001 in `cell`, with odd
	## energy and solute amounts, at the cell's low end on both axes (1000
	## quanta in) or at its high end (1000 quanta from the far side).
	var i := put(s, cell, H.WATER, LIQUID, 400_001, 4001, [H.ASH, 9, H.GRAVEL, 3])
	var inset := 1000 if low else POS_ONE - 1000
	s.particles[i * WORDS + LiquidConstants.W_POS_X] = (cell % s.width) * POS_ONE + inset
	s.particles[i * WORDS + LiquidConstants.W_POS_Y] = (cell / s.width) * POS_ONE + inset
	return i


static func _axes_state() -> LiquidState:
	## split_axes: a 6x6 grid. Cells 0 to 31 hold one particle above the
	## spawn amount each, at the low end of the cell in the even ones and
	## at the high end in the odd ones; cell 32 two of them, cell 33 three,
	## cell 34 one with a small one, and cell 35 one of the spawn amount
	## exactly (the lone clause's: alone of its key on the last row,
	## which nothing lies under).
	var s := blank(6, 6)
	for cell in range(32):
		_big(s, cell, cell % 2 == 0)
	_big(s, 32, true)
	_big(s, 32, false)
	for _n in range(3):
		_big(s, 33, true)
	_big(s, 34, false)
	put(s, 34, H.WATER, LIQUID, 1000, 10)
	put(s, 35, H.WATER, LIQUID, SPAWN, 1310)
	return _listed(s)


static func _short_state(crowd: int) -> LiquidState:
	## split_pool_short: a 4x4 grid whose cell 5 holds `crowd` of 70_000
	## (above MERGE_ABOVE and nothing to merge), cell 2 one particle above
	## the spawn amount, cell 9 two and cell 10 three: with 247 in the
	## crowd 253 slots are in use, three are free and four splits are due.
	var s := blank(4, 4)
	for _n in range(crowd):
		put(s, 5, H.WATER, LIQUID, 70_000, 700)
	_big(s, 2, true)
	_big(s, 9, true)
	_big(s, 9, false)
	for _n in range(3):
		_big(s, 10, true)
	return _listed(s)


static func _order_state() -> LiquidState:
	## split_order: a 4x4 grid with one particle above the spawn amount in
	## each of cells 14, 9, 3 and 6, laid in that order: the halves are
	## appended in the cells' order, 3, 6, 9, 14.
	var s := blank(4, 4)
	for cell: int in [14, 9, 3, 6]:
		_big(s, cell, cell % 2 == 0)
	return _listed(s)


static func _frees_state() -> LiquidState:
	## merge_frees_no_slot: a full 4x4 pool. Cell 1 holds twenty of 5000
	## (four merge away), cell 5 two hundred and thirty-five of 70_000 and
	## cell 9 one particle above the spawn amount, whose split finds no
	## slot.
	var s := blank(4, 4)
	for _n in range(20):
		put(s, 1, H.WATER, LIQUID, 5000, 50)
	for _n in range(235):
		put(s, 5, H.WATER, LIQUID, 70_000, 700)
	_big(s, 9, true)
	return _listed(s)


static func _crowded_state() -> LiquidState:
	## reshape_crowded: a 7x7 grid whose centre cell 24 holds seven hundred
	## particles of five keys (water with one of five solute ids), their
	## amounts drawn from 1 to 40_000 with every tenth one drawn up to the
	## spawn amount and every twenty-third dead; cells 3 and 40 hold a
	## particle above the spawn amount each.
	var s := blank(7, 7)
	for n in range(700):
		var amount := 1 + FixedMath.hash32(SEED, n, 1, 0) % 40_000
		if n % 10 == 3:
			amount = 1 + FixedMath.hash32(SEED, n, 2, 0) % SPAWN
		if n % 23 == 7:
			amount = 0
		put(s, 24, H.WATER, LIQUID, amount, n, [1 + FixedMath.hash32(SEED, n, 3, 0) % 5, n % 7, 0, 0])
	_big(s, 3, true)
	_big(s, 40, false)
	return _listed(s)


static func _mixed_state() -> LiquidState:
	## apply_mixed: a 4x4 pool of 254 slots in use. Cell 5 holds thirty of
	## 5000 (a merge), cell 6 a hundred and ninety of 70_000, cell 9 four
	## sand grains (the edits remove them all) with two water particles,
	## cell 12 two particles above the spawn amount (splits) and cell 3
	## twenty-six dead particles (the slots the first compaction frees).
	var s := blank(4, 4)
	for n in range(30):
		put(s, 5, H.WATER, LIQUID, 5000, 51 + n)
	for _n in range(190):
		put(s, 6, H.WATER, LIQUID, 70_000, 700)
	for n in range(4):
		put(s, 9, H.SAND, SEDIMENT, 100 + n, 10 + n)
	put(s, 9, H.WATER, LIQUID, 300_000, 3000)
	put(s, 9, H.WATER, LIQUID, 200_000, 2000)
	_big(s, 12, true)
	_big(s, 12, false)
	for _n in range(26):
		put(s, 3, H.WATER, LIQUID, 0, 0)
	return s


static func _mixed_edits() -> LiquidEdits:
	## apply_mixed's edits: the sand of cell 9 removed whole, 100_000 of
	## its water, an energy for it and one for cell 12.
	var edits := LiquidEdits.new()
	edits.add_set_energy(9, 4321)
	edits.add_remove(9, H.SAND, SEDIMENT, 406, 406)
	edits.add_remove(9, H.WATER, LIQUID, 100_000, 500_000)
	edits.add_set_energy(12, 80_000)
	return edits
