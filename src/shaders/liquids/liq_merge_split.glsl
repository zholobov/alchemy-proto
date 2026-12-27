#[compute]
#version 450

// liq_merge_split: the boundary's walk with the size rule, the mend, the
// merge and the split (liquids design 2026-11-02, 4 and 5; settling design
// 2026-11-23, 6.11 and 6.9; exact P2, P3, R1, R3, S1; bounds B1 and B5;
// rulings R7, R10, R13, R29, R75, R78, R91, R108, R120, R188, R190 and
// R191; plan Task 21b; the settling plan's Task 17; settling amendment 3's
// S33, its Tasks F6 and F8), the transcription of
// LiqMergeSplit (src/liquids/twin/stage_merge_split.gd), bit-equal to it,
// in the form LiquidApplyPack.merge_split writes out in GDScript
// (tests/integration/liquids/liquid_apply_pack.gd), function for function
// under the same names. A cell, whatever its count, mends: a sliver, a
// live particle under SIZE_MIN_Q, joins a particle of its key with which
// its amount is within SIZE_MAX_Q. A cell that then holds more than
// MERGE_ABOVE live particles merges pairs of one key within the spawn
// amount. And a particle splits when it is above SIZE_MAX_Q, whatever the
// cell holds, or above the spawn amount while the cell, with the splits
// made so far, holds fewer than SPLIT_BELOW; and, by S33 (amendment 3,
// 5.9), a particle neither of those two clauses takes that is liquid, of
// two slivers or more, alone of its key in its cell, in a cell that with
// the splits made so far holds fewer than MERGE_ABOVE, and not in flight
// (S4's test on stage 3's fields as the last substep left them, which no
// stage of the apply writes); SPLITS_PER_CELL at the most a cell, each
// while the pool has a free slot for the half.
//
// The twin walks the cells in index order and a cell's list in order,
// cell_particles[cell_start[c] .. cell_start[c + 1]) ascending (the two
// list stages, run just before, after the spawns). A mend and a merge
// touch their own cell's particles alone, so the cells mend and merge side
// by side. A split appends, and an append has an order: the twin's k-th
// split of the walk lands in the slot live + k and happens only while the
// pool has a free slot. So the splits are counted, summed and then made.
// Three parts, selected by the push block's `part`:
//   part 0  one invocation per cell (reshape_cell): the cell mends
//           (mend_run), whatever its count; its live particles and the
//           least of their amounts are counted behind the mend
//           (count_pass); above MERGE_ABOVE it merges (merge_run) and its
//           live particles are counted again behind the merge. Then the
//           splits it is due are counted into its word of `splits`
//           (splits_due): the particles of its list, in list order, that
//           one of the three clauses takes (split_clause: the size rule's
//           two, divides_at, then S33's, lone_divides), each counted into
//           what the clause in force reads, until SPLITS_PER_CELL are
//           counted. That count does not depend on the pool: the twin's
//           split pass considers each particle of the list once, splits
//           one a clause takes, counts it into what the clause in force
//           reads, and leaves at the third split or at the first the pool
//           has no slot for; so with slots to spare it makes exactly
//           these, in list order, and with too few it makes the first of
//           them;
//   part 1  the invocation of index 0 alone, a serial walk over the cells
//           (sum_splits): each cell's word takes the splits due in the
//           cells before it, the running sum; the header takes the slot
//           of the walk's first half (SL_FIRST, the live count as it
//           stands) and the slots the pool has free (SL_FREE, capacity -
//           live: a slot a mend or a merge of this walk emptied is in use
//           until the compaction that follows); `live` moves on by the
//           splits that happen, the lesser of the sum and the free slots.
//           The part is dispatched over one group of this file's 64
//           invocations, and its first line is the test that lets the
//           first of them alone walk (ruling R113);
//   part 2  one invocation per cell: its live particles are counted again,
//           as part 0 left them, and a cell that holds any walks its list
//           (split_run) by the same three clauses and the same cap; its t-th
//           split, counted from 0, is split number before + t of the whole
//           walk, happens when that number is under the free slots, and
//           lands in the slot SL_FIRST + before + t, the index the twin's
//           append has. So the first `free` splits of the twin's walk
//           happen and the rest do not, each cell making a prefix of its
//           own.
//
// The count the clause in force reads (ruling R190) is the cell's live
// particles behind the mend and behind the merge, with the splits of the
// pass so far. Part 0 counts behind the mend, and again behind the merge
// in a cell that merged; part 2 counts the cell as part 0 left it, a
// split killing none. A count taken once, before the mend, is another
// walk: a cell of four that the mend takes to three splits its particle
// above the spawn amount (TestLiquidSizeRule.laid_count_after_mend, among
// LiquidApplyStates.sized_cases). The count behind the merge is the
// twin's and is kept (ruling R191), though as the constants stand no
// result hangs on it: the merge joins only while the cell holds more than
// MERGE_ABOVE = 16, so it leaves 16 or more, and the clause in force is
// silent from SPLIT_BELOW = 4 whether it reads that count or the one
// before the merge (liquid_constants_pinned holds MERGE_ABOVE >=
// SPLIT_BELOW; when that breaks, the count behind the merge is a result).
//
// The mend (mend_run), in a form that equals the twin's and costs less.
// The twin (LiqMergeSplit._mend) searches the list from its first
// particle for the lowest-index sliver that has a partner, joins it with
// its lowest-index partner into the lower index of the two, and searches
// again from the first, until no sliver has a partner. A partner of a
// sliver is another live particle of the list, before it or behind it,
// that shares substance, kind and the two solute ids with it and whose
// amount with the sliver's is within SIZE_MAX_Q. Here the walk goes on
// from where it stood. At each live sliver i of the list in turn, a first
// scan looks through the list before i for a partner and joins i into the
// first it meets; i is dead then and the walk goes on. When it meets none,
// a second scan goes through the list behind i and joins into i every
// partner it meets, going on behind each, while i is a sliver. The two
// make the same joins in the same order:
//   - no sliver gains a partner by a join. A join grows one particle,
//     kills another and changes no key. A particle that was no partner of
//     a sliver t, by its key or because its amount with t's passed the
//     size, is none after it grew, and a dead one is none; and when t
//     itself grew, its sum with every other amount grew with it. So a
//     sliver a search of the twin has passed, having no partner, is passed
//     by every later search;
//   - when the walk stands at i, the twin's search, started over, passes
//     every particle before i. Each is dead, or no sliver (a join makes
//     none: it grows an amount or kills its particle), or a sliver the
//     walk left without a partner: its first scan met none before it and
//     its second reached the list's end, every particle it passed being no
//     partner when it was passed, and the sliver having only grown since.
//     And the twin's search takes i when i has a partner, with the
//     lowest-index partner of the whole list;
//   - when that partner lies before i, the first scan meets it first, and
//     the join is into it, the lower index of the two. The next search
//     passes i, which is dead;
//   - when no partner lies before i, the first one the second scan meets
//     is the lowest of the list, and the join is into i. The twin's next
//     search comes to i again, and if i is still a sliver its next partner
//     lies behind the one just taken: the particles before i were no
//     partners and i has only grown, and the live ones between i and the
//     one taken were none when it was taken, it being the lowest;
//   - the second scan leaves when i has grown to SIZE_MIN_Q, where the
//     twin's search passes i as no sliver, or at the list's end, where i
//     has no partner left and gains none.
// So the walk ends as the twin's search does, with no sliver of the list
// holding a partner, after the same joins. No cap and no bound stands in
// the form: it scans to the list's end wherever the twin's search would
// look that far.
//
// The merge (merge_run), in a form that equals the twin's and costs less
// (ruling R120 (5)). The twin searches the list from its first particle
// for the lowest-index live particle that has a partner, joins it with its
// lowest-index partner, and searches again from the first, while the cell
// holds more than MERGE_ABOVE. A partner of i is a live particle j behind
// it in the list that shares substance, kind and the two solute ids with
// it and whose amount with i's is within the spawn amount. Here the search
// goes on from where it stood: after i absorbed its lowest partner j the
// scan goes on behind j, and when it reaches the list's end i is left and
// the next live particle absorbs. The two make the same joins in the same
// order:
//   - no particle before i gains a partner by a join. Each of them had
//     none (the twin's search passed them). A join grows the absorber and
//     kills its partner, and changes no key: a particle that was no
//     partner of p, by its key or because its amount with p's passed the
//     spawn amount, is none after it grew, and a dead one is none;
//   - i's next partner lies behind j. The live particles between i and j
//     were no partners of i when j was taken, the lowest one being j, and
//     i has only grown since;
//   - when the scan behind i ends, i has no partner left and gains none,
//     so the twin's next search passes every particle up to i as well.
// A particle that with the least live amount of the cell would pass the
// spawn amount has no partner, and is passed over without a scan: the
// least amount the count pass behind the mend found stays a lower bound,
// since a join only grows an amount or kills its particle.
//
// The rule of a value read from a buffer (ruling R131 of 2026-11-11 as
// ruling R165 of 2026-11-16 words it, after rulings R161 and R162 of
// 2026-11-15; this header is the one every other stage's header points to,
// and the forms it names are the record's, below).
//
// Its subject: a value formed from a buffer read, directly, by an
// expression or through a function that stores nothing, that the source
// assigns once. Outside the rule: a local assigned more than once (a
// running sum, a counter, a value assigned on several paths: a variable in
// every translation, F16), a parameter passed by value (F07), the result
// of a function that itself stores (F15).
//
// The rule: such a value is not used behind a store to its word.
//
// The one exception, only where no order of statements removes the use:
// one of the value's uses stands, in the text, behind a plain store of the
// function's own text to that buffer (the path then keeps the value for
// every use, a loop's next turn among them: F04, F19, F20, F26). Such a
// value is named in its stage's header with the parity row that holds it;
// liq_cell_sort's two are the only ones.
//
// Never an exception: a value none of whose uses stands behind such a
// store in the text (F05); a store through a call (F01, F02, F02b, F08,
// F10, F12); a store by an atomic (F06).
//
// Why. A use behind a store is right GLSL and right on Metal, and on the
// Vulkan path of this machine (Godot 4.6.2 over the MoltenVK it carries)
// it can read what the store left. The engine's Vulkan driver hands a
// local that is assigned once to its uses as the value itself, and the
// translator to Metal's language under it decides where that value is
// evaluated. What it does was measured on 24 small forms (the source
// review of the safety item's part 3, 2026-11-15; plan Task 21b's source
// review had measured 21 forms of this scan and of join on that path and
// eight of them on Metal): none differs from its source on Metal, eight do
// on Vulkan, none does on Vulkan with the engine's step turned off. On the
// Vulkan path:
//   - Evaluated where it is used, unless the third list keeps it: a bare
//     read, however often it is used and at any loop depth (F01, F10, F12;
//     F05; F06); an expression over reads (F08), or the result of a
//     function that stores nothing (F02, F02b), used once at the depth
//     where it was formed.
//   - Not seen as a store: a store in a called function to a `restrict`
//     buffer, which every buffer of the stages is (F01, F02, F02b, F08,
//     F10, F12; without `restrict` the call is taken for one, F23 and
//     F24); an atomic of the function's own text (F06); a plain store of
//     the function's own text behind which, in the text, none of the
//     value's uses stands, so that a loop's next turn reads the word it
//     left (F05).
//   - Kept: a value one of whose uses stands, in the text, behind a plain
//     store of the function's own text to its buffer, whichever word that
//     store names, and then for every use (F04, F13, F19, F26), a loop's
//     next turn among them (F20); an expression or a function's result
//     used twice (F09, F03) or formed before a loop and used in it (F11,
//     F14); and what stands outside the rule, a local assigned more than
//     once (F16), a parameter by value (F07), the result of a function
//     that itself stores (F15).
// A store to another word of the buffer, through a call too, changes
// nothing a read made again would read (F17, F27): the rule is by word.
// For a value of its subject the rule leans on none of this keeping but
// the exception's one clause: it asks that no use stand behind the store
// at all. The forms are kept as a probe to be run by hand on a new machine
// or engine version, tests/perf/exact_arith/gpu_reread_forms.gd, with this
// machine's rows in tests/perf/exact_arith/REPORT.md (probe 5); the
// reading of every function of every stage against the rule is
// tests/perf/exact_arith/STAGES_REREAD.md.
//
// The first form of this scan held such a use. It kept the absorber's
// amount in a local and added the partner's to it behind the join, `a_i
// += a_j`; on Vulkan that added the 0 the join had just stored in the
// partner, so the local stood still while the buffer held the grown
// amount, and the absorber went on absorbing past the spawn amount (the
// parity on that driver found it; the report of plan Task 21b has the
// runs). It is not the carrying of a local from step to step that fails:
// the form that adds to the local before the join is right on both
// drivers. So the scan reads both amounts from the buffer at every step,
// where the last join stored them, and names neither behind the call of
// join; and join's two stores of an amount stand behind every use of the
// two amounts it read (its own comment).
//
// What holds the rule. No check of a text does: the one that named a_i
// and a_j behind two stores was no guard of it and is gone, and no
// headless test can see a wrong form, which is right GLSL. The windowed
// parities do, run on both drivers at every change of a stage's text,
// Vulkan first: the Vulkan run alone fails on a wrong form (the Metal
// run and the headless gate pass it), and it is never run with
// --generate-spirv-debug-info, which keeps the engine's step off and so
// hides every such form. Beside them stand the two records named above
// and the headers of the stages that hold a value across a store (the
// header of tests/unit/test_static_guards.gd says the same).
//
// The other locals of this file that live across a store, and why each
// is right:
//   - mend_run's amounts. Of the first scan, `a_j` is the partner's amount,
//     read in the step that weighs it and used in that step's test alone,
//     before the join into j that stores to its word, and the scan leaves
//     behind that join; the sliver's amount is read in the test itself,
//     with no local. The second scan reads both amounts, a_i and a_j, at
//     every step, where the last join stored them, and names neither
//     behind the call of join, as merge_run does. The walk's own test of
//     a sliver reads its amount in the test as well;
//   - reshape_cell's `count` and `least`, written by the count pass
//     (count_pass, out parameters) behind the mend and again behind the
//     merge: each is assigned at two places and so outside the rule by
//     its subject (F16). `least` is used once, passed to merge_run by
//     value before the merge's first join; `count` is what a count taken
//     again reads, since it is one;
//   - merge_run's `count` and `least` are parameters by value, outside
//     the rule by its subject (F07), and each is right by a law as well.
//     They come from the count pass behind the mend, before any join of
//     the merge. `count` is a counter, one less at each join, which is
//     what a count taken again would read (a join kills one particle and
//     no more). `least` is used as a bound alone: the least live amount
//     the count pass found stays under every live amount behind the
//     joins, and a least taken again behind them, which could only be
//     larger, would pass over no particle that has a partner (the
//     paragraph on the merge above), so the joins are the same for either;
//   - splits_due's `due` is a counter, and the amount it weighs is read in
//     the call of split_clause; part 0 stores no particle behind the merge;
//   - split_clause, lone_divides and in_flight (the grid include's, its
//     section LIQUID_GRID_FLIGHT) store nothing: their reads
//     (the particle's amount and kind, the run's amounts and keys, the
//     cells' type and the support test's words) are used in the function
//     that read them, and their callers store the particle behind the
//     answer;
//   - split_run's `count`, a parameter by value too, is the cell's live
//     particles before its splits. A split by either clause kills no
//     particle of the list (an amount above the spawn amount, or of two
//     slivers or more under S33, halves to two amounts above 0), so a
//     count taken again behind a split reads the same; `made` counts the
//     halves beside it, and what a step weighs is read in the call of
//     split_clause, before that step's stores.
//     `before` and `free_slots` are words of `splits`, which part 2 does
//     not store. Each use of `place` is an operand of the one store to
//     its word;
//   - halve reads `whole`, stores the half to the half's slot and then
//     the rest to the particle's own word, its last use. The half's slot
//     is another word: it lies at or past SL_FIRST, the live count the
//     lists were built under, and the list's particles lie under it;
//   - sum_splits adds a cell's count of splits to the running sum before
//     it stores the sum in the count's place (until the safety item's
//     part 3 it added a local behind the store: right on both drivers of
//     this machine, the plain store standing in sum_splits' own text
//     between the read and that use, and not kept, because the rule does
//     not lean on what a translator keeps). The running sum is carried
//     from cell to cell, a local assigned at every cell and so outside
//     the rule by its subject (F16), and names no word to read again; the
//     live count is read once and stored last, behind the two words of
//     the header formed from it.
//
// The joins are the twin's _join, the mend's and the merge's alike: the
// amount-weighted means of the position, the velocity and the sink credit
// (LiqMergeSplit.MEAN_WORDS), each a sum of two products of a word and an
// amount (mul64, add64) divided by the summed amount by orientation
// (div_oriented64); a credit's product needs the second word as a
// velocity's does, a credit of POS_ONE by an amount of SIZE_MAX_Q - 1
// being 2^34 less 2^16 (N9: under 2^36). Then the sums of the amount, the
// energy and the two solute amounts in the absorber, the other one dead.
//
// The split (split_run): the half is a copy of the particle's words, the
// two carries and the sink credit among them, with its amount, energy and
// solute amounts halved by orientation (div_oriented: the twin's `whole /
// 2`; the odd quantum stays with the original), its position offset by
// SPLIT_OFFSET_Q on the axis FixedMath.hash32(run_seed, tick, cell,
// SPLIT_AXIS_SALT) & 1 chooses, forward when that place lies in the
// particle's cell and backward otherwise (R91).
//
// The wake (ruling R29). A mended, merged or split particle is motion
// state no substep has mapped to itself: an invocation whose cell mended,
// merged or split sets the driver's wake word, once, at the end of
// reshape_cell (an atomic OR of 1), the twin's `_woken = true` for
// `reshaped`, which the CPU reads with the driver's words. Every store to
// a particle of the list goes through set_particle (the changed flag);
// the half's slot is written whole, as an append is.
//
// Order-free (exact S1, P3). In parts 0 and 2 an invocation reads and
// writes the particles of its own cell's run alone, which stand in no
// other run, and its own word of `splits`; the slots part 2 writes are
// one per (cell, t), all distinct and all past the lists' particles; the
// changed flag and the wake take atomic ORs. Part 1 is one invocation.
// Part 2's walk is the one part 0 counted, by a law: part 0 changed no
// other cell, and part 2 counts its own cell's live particles as part 0
// left them, which is the count part 0's splits_due read (behind the
// mend, or behind the merge in a cell that merged); both walk the list in
// order with split_clause(i, first, n, count + made) and stop at
// SPLITS_PER_CELL, and part 2 makes the first of them its slots allow.
// S33's walk for another of the key reads the same in part 0 and in part
// 2: a particle halved earlier in part 2's walk keeps its key, and its half
// lands in a slot outside the run; the fields S33's flight test reads
// (type, fill_all, dominant, obstacle, the density table) are of the
// particle's own cell and the cell below it, and no stage of the apply
// writes them. A merged cell may
// split: under the size clause a particle above SIZE_MAX_Q divides
// whatever the cell holds.
//
// The roads (B1). Every loop over a run is bounded by the pool's capacity
// and leaves at the run's end; the serial walk by the grid's cells. A
// run's bounds and a particle's index are held to their buffers where they
// are read (the apply's include), a cell's count of splits to
// SPLITS_PER_CELL (the apply's last cover, LiquidApplyLayout.covers, is
// that many a cell), the half's slot to the pool. What it costs in a cell
// of n particles: each count pass n reads; the splits' count and the
// split at most n each; the mend and the merge as below.
//
// What the mend costs. The walk reads each amount once, and each live
// sliver it meets scans the list once: the part before it up to the
// partner it joins, or all of that part and then the part behind it,
// n - 1 steps at the most, a step a read of an amount and, where the
// amounts allow, a comparison of the key. So at most n + S * (n - 1)
// steps for the S slivers the cell holds when the walk starts (a join
// makes no sliver), n reads in a cell without one, and n * n where every
// particle is a sliver and none has a partner (keys that are all
// different): twice the merge's longest search on such a cell. The twin's
// search starts over after every join and weighs every sliver that has no
// partner against the whole list each time. Measured (the settling plan's
// Task 17, on 2026-12-23; the apply parity's crowd_keys: slivers of 32, no
// two of one key, so the mend's two scans run the whole list for each
// sliver and the merge's search follows, n * n steps and n * (n - 1) / 2
// beside them): 512 in a cell took 75 ms on Vulkan and 75 ms on Metal, 1024
// took 281 ms and 280 ms. The merge's search alone on the same crowd took
// 26 ms and 98 ms on Vulkan before the stage took the rule, so the mend is
// about twice it, as the count says. At 1024 that is under a third of the
// second the Metal driver waits for a dispatch; at the square's rate a cell
// of about 1900 such slivers would reach it. A cell of one key, every
// particle a sliver (crowd_one_key: 4096 of 32, which the mend joins into
// the first), took 19 ms on either driver.
//
// What the merge's search costs (ruling R124 of 2026-11-11; the safety
// item's part 3 of 2026-11-15 and its fix round). A particle whose amount
// with the cell's least passes the spawn amount is passed over without a
// scan; one that is not scans the list behind it, to its end when it
// finds no partner. So with no pair in a cell and no particle passed
// over, the search is n * (n - 1) / 2 steps in one invocation: that wants
// particles that pair with none while the least stays small. Measured on
// such a crowd (plan Task 21b, the apply parity's crowd_no_pair: water of
// half the spawn amount and a quantum each beside a quantum of mercury):
// 1024 in a cell, 523_776 steps, took 65 to 98 ms, and 4096, 8_386_560
// steps, outlasted the second the Metal driver waits for a dispatch,
// which since the safety item's part 2 is a loud loss of the solver
// (LiquidGpuSolver.lost) and no longer a pool read back empty. A cell of
// one key alone with no pair costs far less here: every particle but the
// least is passed over (one that is not would be within the spawn amount
// of the least, and so its partner) and the least scans the list once, at
// most 2n - 1 steps. That bound is by reading merge_run (n steps of its
// outer walk and at most n - 1 of the least's one scan); it was not
// measured. Measured too (plan Task 22a): the most particles of one key
// the sandbox's size showed in a cell, under a stream of a cell a tick,
// is 93; this search on them is at most 185 steps. Task 22a's figure for
// that cell, 4278 steps and about 0.5 to 0.75 ms, is an estimate and no
// measurement: n * (n - 1) / 2 at 93, timed by the figure at 1024. It is
// the twin's search on such a cell, which passes nothing over, and this
// one's on 93 particles of which no two share a key. No law of the walk
// changes for the cost.
//
// The boundary does not sleep: the stage asks the fault alone (halted).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer CellStart { int cell_start[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer CellParticles { int cell_particles[]; };
layout(set = 0, binding = 5, std430) restrict buffer Driver { int driver[]; };
layout(set = 0, binding = 6, std430) restrict buffer Splits { int splits[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 10, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 11, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#define LIQUID_GRID_FLIGHT
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc d3634fd7758421b3683b16246e70270a
// same_key, LiqMergeSplit._same_key, is the readback include's
// (LIQUID_READBACK_KEY; since the settling plan's Task 19, whose settle
// stage asks it too).
#define LIQUID_READBACK_KEY
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 2947bc6c946e90bd8252f7d2f50b3443
#define LIQUID_APPLY_HALT
#define LIQUID_APPLY_RUNS
#include "liquid_apply.glslinc"
// include-hash liquid_apply.glslinc 02a37c3eb270ff084e839fbc1a78e161


// The size rule's three figures (LiquidConstants.SIZE_MAX_Q and
// SIZE_MIN_Q, LiquidApplyLayout.SPLITS_PER_CELL), no words of the push
// block: the unit suite holds each line to the solver's constant of its
// name and value (shaders_stage_texts_agree).
const int SIZE_MAX_Q = 262144;
const int SIZE_MIN_Q = 16384;
const int SPLITS_PER_CELL = 3;

// The amount-weighted mean of LiqMergeSplit._join for one word: (p_i * a_i
// + p_j * a_j) / (a_i + a_j) by orientation, each product a word times an
// amount, their sum two words.
int mean_of(int p_i, int a_i, int p_j, int a_j) {
    int hi_i;
    uint lo_i;
    mul64(p_i, a_i, hi_i, lo_i);
    int hi_j;
    uint lo_j;
    mul64(p_j, a_j, hi_j, lo_j);
    int hi;
    uint lo;
    add64(hi_i, lo_i, hi_j, lo_j, hi, lo);
    return div_oriented64(hi, lo, a_i + a_j);
}

// LiqMergeSplit._join: particle j merged into particle i, the weighted
// means (the sink credit's among them), the sums, j dead. The order of its
// statements is a requirement (the header's rule of a value read from a
// buffer): a_i and a_j are read from the particle buffer, the two stores
// of an amount below are the first stores to those two words, and every
// use of a_i and of a_j stands before them: the five means, then the
// operands of the store of the sum itself, read before it stores. No
// statement behind them names either. With the amounts stored before the
// means, which is right GLSL, the means on the Vulkan path are formed from
// the amounts the stores left, the sum and 0.
void join(int i, int j) {
    int a = i * PARTICLE_WORDS;
    int b = j * PARTICLE_WORDS;
    int a_i = particles[a + W_AMOUNT];
    int a_j = particles[b + W_AMOUNT];
    set_particle(i, W_POS_X, mean_of(particles[a + W_POS_X], a_i, particles[b + W_POS_X], a_j));
    set_particle(i, W_POS_Y, mean_of(particles[a + W_POS_Y], a_i, particles[b + W_POS_Y], a_j));
    set_particle(i, W_VEL_X, mean_of(particles[a + W_VEL_X], a_i, particles[b + W_VEL_X], a_j));
    set_particle(i, W_VEL_Y, mean_of(particles[a + W_VEL_Y], a_i, particles[b + W_VEL_Y], a_j));
    set_particle(i, W_SINK_CREDIT, mean_of(particles[a + W_SINK_CREDIT], a_i, particles[b + W_SINK_CREDIT], a_j));
    set_particle(i, W_AMOUNT, a_i + a_j);
    set_particle(j, W_AMOUNT, 0);
    set_particle(i, W_ENERGY, particles[a + W_ENERGY] + particles[b + W_ENERGY]);
    set_particle(j, W_ENERGY, 0);
    set_particle(i, W_SOLUTE_AMT_A, particles[a + W_SOLUTE_AMT_A] + particles[b + W_SOLUTE_AMT_A]);
    set_particle(j, W_SOLUTE_AMT_A, 0);
    set_particle(i, W_SOLUTE_AMT_B, particles[a + W_SOLUTE_AMT_B] + particles[b + W_SOLUTE_AMT_B]);
    set_particle(j, W_SOLUTE_AMT_B, 0);
}

// The count pass of a cell, the run of n entries from `first`: `count` its
// live particles, `least` the least of their amounts (FRAC_ONE when none
// lives).
void count_pass(int first, int n, out int count, out int least) {
    count = 0;
    least = FRAC_ONE;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int amount = particles[run_particle(first + at) * PARTICLE_WORDS + W_AMOUNT];
        if (amount > 0) {
            count++;
            least = min(least, amount);
        }
    }
}

// LiqMergeSplit._mend on the run of n entries from `first`, in the
// order-equal form of the header; returns whether any sliver joined. The
// walk goes on from where it stood: a live sliver joins the first partner
// the list holds before it, or, having none there, takes every partner
// behind it in turn while it is a sliver. The amounts a step weighs are
// read from the particle buffer in that step and named by no statement
// behind the call of join, which stores to both words (the header's rule
// of a value read from a buffer): in the first scan the partner's, a_j,
// and the sliver's in the test itself; in the second a_i and a_j, as
// merge_run reads them.
bool mend_run(int first, int n) {
    bool mended = false;
    for (int ki = 0; ki < k.capacity; ki++) {
        if (ki >= n) {
            break;
        }
        int i = run_particle(first + ki);
        int at = i * PARTICLE_WORDS + W_AMOUNT;
        if (particles[at] == 0 || particles[at] >= SIZE_MIN_Q) {
            continue;
        }
        for (int kj = 0; kj < k.capacity; kj++) {
            if (kj >= ki) {
                break;
            }
            int j = run_particle(first + kj);
            int a_j = particles[j * PARTICLE_WORDS + W_AMOUNT];
            if (a_j == 0 || a_j > SIZE_MAX_Q - particles[at] || !same_key(j, i)) {
                continue;
            }
            join(j, i);
            mended = true;
            break;
        }
        for (int kj = ki + 1; kj < k.capacity; kj++) {
            int a_i = particles[at];
            if (kj >= n || a_i == 0 || a_i >= SIZE_MIN_Q) {
                break;
            }
            int j = run_particle(first + kj);
            int a_j = particles[j * PARTICLE_WORDS + W_AMOUNT];
            if (a_j == 0 || a_j > SIZE_MAX_Q - a_i || !same_key(i, j)) {
                continue;
            }
            join(i, j);
            mended = true;
        }
    }
    return mended;
}

// LiqMergeSplit._merge on the run of n entries from `first`, which holds
// `count` live particles, the least of them of amount `least`, in the
// order-equal form of the header; returns whether any pair merged. The
// two amounts of a step, a_i and a_j, are read from the particle buffer in
// that step and named by no statement behind the call of join, which
// stores to both words (the header's rule of a value read from a buffer).
bool merge_run(int first, int n, int count, int least) {
    bool merged = false;
    for (int ki = 0; ki < k.capacity; ki++) {
        if (ki >= n || count <= k.merge_above) {
            break;
        }
        int i = run_particle(first + ki);
        int at = i * PARTICLE_WORDS + W_AMOUNT;
        if (particles[at] == 0 || particles[at] > k.spawn_amount_q - least) {
            continue;
        }
        for (int kj = ki + 1; kj < k.capacity; kj++) {
            int a_i = particles[at];
            if (kj >= n || count <= k.merge_above || a_i > k.spawn_amount_q - least) {
                break;
            }
            int j = run_particle(first + kj);
            int a_j = particles[j * PARTICLE_WORDS + W_AMOUNT];
            if (a_j == 0 || a_j > k.spawn_amount_q - a_i || !same_key(i, j)) {
                continue;
            }
            join(i, j);
            count--;
            merged = true;
        }
    }
    return merged;
}

// The two clauses of LiqMergeSplit._split on a particle of `amount` in a
// cell that holds `held` live particles, the pass's splits so far among
// them: above SIZE_MAX_Q whatever the cell holds, or above the spawn
// amount in a cell under SPLIT_BELOW (the clause in force). It is
// LiquidApplyPack.divides under another name (ruling R301): Metal's
// library holds a function object `divides` (metal_functional), and the
// source the engine's Metal driver translates a stage to opens that
// namespace, so a call of a stage function of that name is ambiguous and
// the driver refused the stage ("error: reference to 'divides' is
// ambiguous ... candidate found by name lookup is 'metal::divides'",
// tests/perf/liquids/settling/logs/device/windowed_metal_task17_refused.log).
// shaders_names_clear_of_metal_functors holds every stage's names clear of
// that family.
bool divides_at(int amount, int held) {
    return amount > SIZE_MAX_Q || (amount > k.spawn_amount_q && held < k.split_below);
}

// S33 (settling amendment 3, 5.9; LiqMergeSplit._lone and the flight test
// after it, the grid include's in_flight): live particle i of the cell's run (first, n) is divided when
// it holds two slivers or more, the cell with the divisions made here
// holds fewer than MERGE_ABOVE (held), it is liquid, no other live
// particle of the run has its key (one walk of the run), and it is not in
// flight, asked in that order. It reads only, before any store to i (its
// callers store i behind it).
bool lone_divides(int i, int first, int n, int held) {
    int base = i * PARTICLE_WORDS;
    if (particles[base + W_AMOUNT] < 2 * SIZE_MIN_Q || held >= k.merge_above || particles[base + W_KIND] != KIND_LIQUID) {
        return false;
    }
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n) {
            break;
        }
        int j = run_particle(first + at);
        if (j != i && particles[j * PARTICLE_WORDS + W_AMOUNT] > 0 && same_key(i, j)) {
            return false;
        }
    }
    return !in_flight(i);
}

// The split pass's clauses for particle i of the run: the two of the size
// rule (divides_at), then S33 (lone_divides). Not named `divides`: the
// Metal translation meets metal::divides.
bool split_clause(int i, int first, int n, int held) {
    return divides_at(particles[i * PARTICLE_WORDS + W_AMOUNT], held) || lone_divides(i, first, n, held);
}

// The splits a cell of `count` live particles is due, the run of n entries
// from `first`, the pool apart: the particles of its list a clause takes,
// in list order, each split counted into what the clause in force reads,
// SPLITS_PER_CELL at the most (the cover's three a cell).
int splits_due(int first, int n, int count) {
    int due = 0;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n || due >= SPLITS_PER_CELL) {
            break;
        }
        if (split_clause(run_particle(first + at), first, n, count + due)) {
            due++;
        }
    }
    return due;
}

// One of the split's sums, the word `word` of particle i: the half goes
// to the new slot at `to`, the rest stays (the twin's `whole / 2` and
// `whole - half`).
void halve(int i, int to, int word) {
    int whole = particles[i * PARTICLE_WORDS + word];
    int part = div_oriented(whole, 2);
    particles[to + word] = part;
    set_particle(i, word, whole - part);
}

// LiqMergeSplit._split on the run of n entries from `first` of cell
// `cell`, which holds `count` live particles: the walk splits_due counted,
// made. The cell's t-th split is split number before + t of the walk,
// happens while that number is under the free slots and lands in the slot
// that number names; a particle is considered once, as it stood before the
// pass (a half joins no list of this walk). Returns whether it split.
bool split_run(int cell, int first, int n, int count) {
    int before = splits[SL_HEADER_WORDS + cell];
    int free_slots = splits[SL_FREE];
    uint draw = hash32(uint(k.run_seed_hi), uint(k.run_seed_lo), uint(k.tick_hi), uint(k.tick_lo), 0u, uint(cell), 0u,
            uint(SPLIT_AXIS_SALT));
    int pos_word = ((draw & 1u) == 0u) ? W_POS_X : W_POS_Y;
    int made = 0;
    for (int at = 0; at < k.capacity; at++) {
        if (at >= n || made >= SPLITS_PER_CELL || before + made >= free_slots) {
            break;
        }
        int i = run_particle(first + at);
        int from = i * PARTICLE_WORDS;
        if (!split_clause(i, first, n, count + made)) {
            continue;
        }
        int to = clamp(splits[SL_FIRST] + before + made, 0, k.capacity - 1) * PARTICLE_WORDS;
        for (int word = 0; word < PARTICLE_WORDS; word++) {
            particles[to + word] = particles[from + word];
        }
        halve(i, to, W_AMOUNT);
        halve(i, to, W_ENERGY);
        halve(i, to, W_SOLUTE_AMT_A);
        halve(i, to, W_SOLUTE_AMT_B);
        int place = particles[to + pos_word];
        int forward = place + k.split_offset_q;
        particles[to + pos_word] = ((forward >> POS_SHIFT) == (place >> POS_SHIFT)) ? forward : place - k.split_offset_q;
        made++;
    }
    return made > 0;
}

// The splits due before each cell, in cell order, and what the walk's
// splits leave of the pool (the twin's free_slots() through its walk).
void sum_splits() {
    int running = 0;
    for (int c = 0; c < k.width * k.height; c++) {
        int before = running;
        running += clamp(splits[SL_HEADER_WORDS + c], 0, SPLITS_PER_CELL);
        splits[SL_HEADER_WORDS + c] = before;
    }
    int first = clamp(sc.live, 0, k.capacity);
    int free_slots = k.capacity - first;
    splits[SL_FIRST] = first;
    splits[SL_FREE] = free_slots;
    sc.live = first + min(running, free_slots);
}

// One cell of LiqMergeSplit.run. Part 0: the mend; the count behind it;
// the merge above MERGE_ABOVE and the count again behind it; the splits
// due into the cell's word. Part 2: the count as part 0 left the cell,
// and the splits. A cell that mended, merged or split wakes the driver.
void reshape_cell(int c) {
    int first = run_first(c);
    int n = run_count(c);
    bool woken = false;
    if (k.part == 0) {
        woken = mend_run(first, n);
    }
    int count;
    int least;
    count_pass(first, n, count, least);
    if (k.part == 0) {
        if (count > k.merge_above) {
            if (merge_run(first, n, count, least)) {
                woken = true;
            }
            count_pass(first, n, count, least);
        }
        splits[SL_HEADER_WORDS + c] = splits_due(first, n, count);
    } else if (count > 0) {
        woken = split_run(c, first, n, count);
    }
    if (woken) {
        atomicOr(driver[D_WOKEN], 1);
    }
}

// LiqMergeSplit.run, as the parts above
void main() {
    if (halted()) {
        return;
    }
    int c = int(gl_GlobalInvocationID.x);
    if (k.part == 1) {
        if (gl_GlobalInvocationID.x == 0u) {
            sum_splits();
        }
    } else if (c < k.width * k.height) {
        reshape_cell(c);
    }
}
