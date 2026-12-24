#[compute]
#version 450

// liq_settle: the settle stage (liquid settling design 2026-11-23,
// sections 6.1 to 6.9, 7.3 and 9.1; the settling plan's decision 7 and
// Tasks 18 and 19), the transcription of the device form the plan wrote
// out in GDScript first, LiquidSettlePack
// (tests/integration/liquids/liquid_settle_pack.gd), function for function
// under its names and statement for statement in its order, and so
// bit-equal to the twin's stage LiqSettle (src/liquids/twin/stage_settle.gd),
// to which the unit suite holds the pack (tests/unit/
// test_liquid_settle_pack.gd) and the windowed parity this stage
// (test_liquid_parity_stages.gd, clause 12). The pack's header is this
// stage's account of its forms (the plain walk, the merge of the two runs,
// the classes by their densities, the second transfer valued by the shift
// of the slopes, S15 in closed form, the groups of an exchange walked by
// their count, the paced keys a fixed array, the swaps passed over in a
// pair of one class) and of its arithmetic (every value that can pass a
// signed word two words through liquid_math.glslinc, no quotient formed
// that could pass a word); this header says what is the GLSL's own.
//
// The dispatch. Four parts, selected by the push block's `part`, each one
// phase of the stage (S2), the pack's run_phase: one invocation per cell,
// dispatched over the nodes (16 by 16 per group over (width + 1) by
// (height + 1), so an invocation past the grid returns, as liq_cell_sort's
// does); an invocation runs the pair whose a its cell is, the left cell in
// phases 0 and 1 and the upper one in 2 and 3, its x or y of the phase's
// parity, and returns otherwise (invocation). The pairs of a phase share no
// cell and an invocation reads and writes the particles of its own pair's
// two runs alone, and the scratch words of those particles alone, so the
// invocations of a dispatch run in any order to one state. The stage
// whole, the twin's LiqSettle.run, is the four parts in order, each behind
// the five dispatches of the cell lists (LiquidDispatchPlan.dispatches_of
// ("liq_settle")); the cell lists are read for the runs' indexes alone,
// never rebuilt inside a phase. A substep the solver sleeps through runs no
// stage (design 6.4): main returns first when idle() holds.
//
// The forms that are the GLSL's own, each equal to the pack's line:
//   - the functions stand callee first, each defined before its first
//     caller (GLSL calls only what stands above it, and the file declares
//     no prototype, which the guards' readers of functions would misread),
//     unlike the pack's order, which reads from the stage down; the
//     statements inside a function stand in the pack's order;
//   - the asserts are dropped (the pack's header: they stop a run where
//     the twin stops, and a state the solver takes stops neither);
//   - the walk reads the lists through the apply include's run_first,
//     run_count and run_particle (LIQUID_APPLY_RUNS): cell_start held to
//     0 .. capacity, a run's length to what the lists have left and an
//     entry to the pool's slots, as liq_cell_sort and liq_merge_split hold
//     them. On lists that are a prefix sum, which the cell lists are when
//     a phase runs, the holds change nothing: run_end(c) is cell_start[c +
//     1] and every entry a particle index, the pack's reads; and no word
//     the buffers could hold sends a read outside them;
//   - a two-word value is an int high word and a uint low word, through
//     out parameters, where the pack has a PackedInt32Array [hi, lo]; the
//     slopes' four words are four out parameters; a cursor of the walk is
//     an ivec2 and the read of a key an ivec3, as the pack has them. A
//     word the pack hands LiquidMath as an unsigned word (a low word, a
//     non-negative amount or fill, a quotient's operands) is cast to uint
//     here, the same 32 bits; every such value is non-negative where it is
//     cast but the low words, which are bit patterns either way;
//   - the pack's member variables are the invocation's globals, each at
//     the value the pack's _init leaves (paced_keys' words are read below
//     paced_count alone, every one written first, and the memo's below
//     slope_count and under_count alone, as "The loops" says); the pack's
//     slope_words, four words a kept class in the order slopes returns
//     them, are four arrays here, slope_a_hi, slope_a_lo, slope_b_hi and
//     slope_b_lo, the low words uint;
//   - clamp stands for clampi: at every call its low end is at most its
//     high end (optimum's range is a point when it is empty, a share's
//     limits stand either side of 0, the credit's are -POS_ONE and
//     POS_ONE), where the two agree;
//   - the pack's gain is sink_gain here: liq_viscosity.glsl has a function
//     gain of its own law, and no function is defined by two files of the
//     directory (guard_liquids_shared_functions_one_text); the pack's
//     same_key is the readback include's (LIQUID_READBACK_KEY), which
//     liq_merge_split's same_key moved to, one text of one law (substance,
//     kind and the two solutes, word by word), and the pack's
//     set_particle is the grid include's, as the pack says it is;
//   - run_end is the one function the pack does not have: the end of a
//     run, first entry plus length, which the pack reads as cell_start[c +
//     1];
//   - mark_paced stores while paced_count is under PACED_KEYS and does
//     nothing past it, where the pack asserts: the bound cannot bind (a
//     pass marks at most two keys, a marked key is never marked again in
//     its pair, a pair has at most SETTLE_PASS_CAP = 32 passes), so the
//     guard changes no result and keeps every index inside the array.
//
// The loops. Every loop runs under a count, the pack's own condition where
// the pack has one, and each count that is not the pack's own condition is
// one that cannot end a loop the condition would not:
//   - a walk of the pair's two runs (every walk_start .. walk_more loop)
//     runs under 2 * k.capacity turns: each turn moves one cursor by one
//     inside its run, each run is at most capacity entries (run_count),
//     so the walk ends by walk_more at run_count(a) + run_count(b) turns,
//     at most 2 * capacity;
//   - the passes run under SETTLE_PASS_CAP, the pack's own condition;
//   - exchanges_from's classes run under 2 * k.capacity turns: each turn
//     takes a class of a live particle of the two runs strictly under the
//     one before (next_class), the amounts do not change while a pass
//     values its candidates, so there are at most as many turns as the
//     runs hold particles, and the walk ends at the class 0 first;
//   - is_paced runs to paced_count, which mark_paced keeps at most
//     PACED_KEYS;
//   - the memo's two scans, slopes' and next_class's, run to slope_count
//     and under_count, which begin_pass sets to 0 and which slopes and
//     next_class raise by one, each only while it is under CLASS_MEMO or
//     UNDER_MEMO, so each is at most its constant. No word of the memo's
//     arrays is read before it is written: a scan reads the entries below
//     its count, and the count passed each of them in the same pass, in
//     the statement behind the stores of that entry's words.
// No loop is `while (true)`, and no bound stands that a state could reach.
//
// The rule of a value read from a buffer (ruling R131 of 2026-11-11 as
// ruling R165 of 2026-11-16 words it: liq_merge_split's header has it
// whole). The valuing functions store nothing but the scratch (begin_pair
// writes both words of every particle of the two runs before any is read;
// due accrues a holder's credit and keeps its gain, each store reading
// its own word in the statement that stores it, and the credit read again
// behind the store); every value they form from a particle's words is
// used before any store to the particles. The stores to the particles are
// the grid include's set_particle, in apply_best and finish_pair, and each
// value they store is an operand of the store to its own word or is read
// again behind it, in the pack's order: pass_word stores the receiver's
// word and then the giver's, `whole` the giver's word read before both,
// its one use behind a store the receiver's (another particle's word);
// pass_amount the three shared words, then the receiver's amount, then
// the giver's, `held` the giver's amount, used behind stores to other
// words alone; cross_over reads the word it mirrors in the statement that
// stores it; swap_places reads its four words as the arguments of
// exchange_words, whose parameters are passed by value (F07); a mark
// (take_share, take_exchange_share) is formed from substance words, which
// nothing here stores; finish_pair stores a credit read from the scratch in
// the statement that stores it. cross_group tests a particle's place
// before it moves it, in the statement that calls the move, and meets
// each particle once. A kept slope or next class (slopes, next_class: the
// pass's memo) is a value formed from particle words and used later in
// the same pass, at a later asking of its class or key; every such use
// stands before any store to the particles (the valuing functions store
// none, and apply_best stores behind the last asking of its pass), and the
// value dies at begin_pass, which empties the memo before the next pass
// asks. So no value of the rule's subject is used behind a store to its
// word, and the stage holds no exception: there is no parity row to name.
//
// The cost. A pair is one invocation, serial over its two runs: a pass
// values every candidate, each from the slopes of its classes and, for an
// exchange, the classes densest first. A pass forms a class's slopes and a
// next class by one scan of the runs at its first asking and reads them
// from its memo at every later asking (slopes, next_class; a class or an
// asking past the memo's room is scanned at every asking); the other scans
// of a candidate (read_key, first_of_key, exchange_with, change_receiver,
// gain_of) and the walks that enumerate the candidates are made at every
// asking, so a pass over n particles walks the runs about n^2 times, and
// more for an exchange. The count made at the pause after Task 20
// (tests/perf/liquids/settling/diagnosis/device/task-20/cost-probe/
// task-20-cost-probe.md, items 1 to 3) gives the share of the two scans
// the memo serves: on the scene poured at tick 57 they made 70 to 80
// percent of the stage's member-walk steps in phases 0 to 2, nearly all of
// it the same class or key walked again in the same pass. The windowed
// parity prints, on each driver, the stage's compile time and its time on
// the slowest states (clause 12's line).

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer CellStart { int cell_start[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer CellParticles { int cell_particles[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer P { int p[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 10, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 11, std430) restrict readonly buffer SubstanceViscosity { int substance_viscosity[]; };
layout(set = 0, binding = 12, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 13, std430) restrict buffer SettleWork { int settle_work[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2
#define LIQUID_READBACK_KEY
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc 829fef3301019c080999753835cc2aaa
#define LIQUID_APPLY_RUNS
#include "liquid_apply.glslinc"
// include-hash liquid_apply.glslinc 02a37c3eb270ff084e839fbc1a78e161
#include "liquid_settle.glslinc"
// include-hash liquid_settle.glslinc c0743724c89bd3b1ce466cf2e39f07eb

// The pair, read once at its start (the pack's member variables).
int cell_a = 0;
int cell_b = 0;
bool horizontal = false;
int hh_a = 0;
int w_a_hi = 0;
uint w_a_lo = 0u;
int w_b_hi = 0;
uint w_b_lo = 0u;
bool loud = false;
bool classes_many = false;
bool paced_on = false;
bool row_even = false;
// The pass, formed again at every pass.
int fill_a = 0;
int fill_b = 0;
bool gravity = false;
bool relief_only = false;
// The best candidate of the pass so far (S7).
int best_kind = NONE;
int best_dcomp_hi = 0;
uint best_dcomp_lo = 0u;
int best_dgrav_hi = 0;
uint best_dgrav_lo = 0u;
int best_i = -1;
int best_j = -1;
int best_dir = 0;
int best_rho = 0;
int best_m = 0;
int best_giver = -1;
int best_receiver = -1;
int best_giver_back = -1;
int best_receiver_back = -1;
int best_amount = 0;
int best_holder = -1;
// The keys that shared at their pace in this pair, a particle of each.
int paced_keys[PACED_KEYS];
int paced_count = 0;
// The pass's memo, emptied by begin_pass: the classes kept (slope_rho) and
// their slopes, a's and b's two words each; the askings of next_class kept
// (under_key) and their answers (under_next). Each array is read below its
// count alone, every word written first.
int slope_count = 0;
int slope_rho[CLASS_MEMO];
int slope_a_hi[CLASS_MEMO];
uint slope_a_lo[CLASS_MEMO];
int slope_b_hi[CLASS_MEMO];
uint slope_b_lo[CLASS_MEMO];
int under_count = 0;
int under_key[UNDER_MEMO];
int under_next[UNDER_MEMO];

// The end of cell c's run of the lists: cell_start[c + 1] on lists that
// are a prefix sum (the header).
int run_end(int c) {
    return run_first(c) + run_count(c);
}

// LiquidSettlePack.walk_start: the cursor of a walk of the pair's two
// runs, a place in a's run and one in b's.
ivec2 walk_start() {
    return ivec2(run_first(cell_a), run_first(cell_b));
}

// LiquidSettlePack.walk_more
bool walk_more(ivec2 at) {
    return at.x < run_end(cell_a) || at.y < run_end(cell_b);
}

// LiquidSettlePack.walk_in_a: whether the walk's next particle is a's
// run's, the smaller index of the two heads.
bool walk_in_a(ivec2 at) {
    if (at.x >= run_end(cell_a)) {
        return false;
    }
    if (at.y >= run_end(cell_b)) {
        return true;
    }
    return run_particle(at.x) < run_particle(at.y);
}

// LiquidSettlePack.walk_head
int walk_head(ivec2 at) {
    return walk_in_a(at) ? run_particle(at.x) : run_particle(at.y);
}

// LiquidSettlePack.walk_next
ivec2 walk_next(ivec2 at) {
    return walk_in_a(at) ? ivec2(at.x + 1, at.y) : ivec2(at.x, at.y + 1);
}

// LiquidSettlePack.word_of
int word_of(int i, int word) {
    return particles[i * PARTICLE_WORDS + word];
}

// LiquidSettlePack.amount_of
int amount_of(int i) {
    return word_of(i, W_AMOUNT);
}

// LiquidSettlePack.class_of: the particle's class, its substance's density
// shifted (S3; N8: 2 to 2^20 - 1).
int class_of(int i) {
    return substance_density[word_of(i, W_SUBSTANCE)] >> SETTLE_RHO_SHIFT;
}

// LiquidSettlePack.viscosity_of
int viscosity_of(int i) {
    return substance_viscosity[word_of(i, W_SUBSTANCE)];
}

// LiquidSettlePack.side_of: 0 when the particle of the pair is in cell a
// now, 1 when in b.
int side_of(int i) {
    return (cell_of_particle(i) == cell_a) ? 0 : 1;
}

// LiquidSettlePack.member_of: whether the particle is live and in the
// side's cell now.
bool member_of(int i, int side) {
    return amount_of(i) > 0 && side_of(i) == side;
}

// LiquidSettlePack.takes_part
bool takes_part(int i) {
    return (settle_work[i * WORK_WORDS + 1] & WORK_OUT) == 0;
}

// LiquidSettlePack.toward_b: an amount leaving the side's cell as a
// transfer from a to b.
int toward_b(int side, int v) {
    return (side == 0) ? v : -v;
}

// LiquidSettlePack.speeds: the quiet gate on a velocity word (S5), with no
// magnitude formed.
bool speeds(int v) {
    return v >= QUIET_SPEED_Q || v <= -QUIET_SPEED_Q;
}

// LiquidSettlePack.holds_live: whether either cell's run holds a live
// particle (S2).
bool holds_live() {
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (amount_of(i) > 0) {
            return true;
        }
    }
    return false;
}

// LiquidSettlePack.in_flight: S4's flight, in a cell typed AIR, not carried
// from below, over a cell that is not FLUID.
bool in_flight(int i) {
    int cell = cell_of_particle(i);
    if (type[cell] != TYPE_AIR || carried_below(i)) {
        return false;
    }
    return type[cell + k.width] != TYPE_FLUID;
}

// LiquidSettlePack.begin_pair: the weights of the two pressures (S6), the
// height of a over b, whether the pair is loud (S5; gas alone is, C11) and
// holds more than one class, whether the pace acts (S18) and its row's
// parity; and both scratch words of every particle of the two runs,
// written before any of it is read.
void begin_pair() {
    hh_a = horizontal ? 0 : FRAC_ONE;
    mul64(SETTLE_PV_W, max(0, p[cell_a]), w_a_hi, w_a_lo);
    mul64(SETTLE_PV_W, max(0, p[cell_b]), w_b_hi, w_b_lo);
    bool gas_alone = true;
    bool fast = false;
    int first_rho = 0;
    bool many = false;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (amount_of(i) == 0) {
            continue;
        }
        if (word_of(i, W_KIND) == KIND_LIQUID || word_of(i, W_KIND) == KIND_SEDIMENT) {
            gas_alone = false;
        }
        if (speeds(word_of(i, W_VEL_X)) || speeds(word_of(i, W_VEL_Y))) {
            fast = true;
        }
        if (first_rho == 0) {
            first_rho = class_of(i);
        } else if (class_of(i) != first_rho) {
            many = true;
        }
    }
    loud = fast || gas_alone;
    classes_many = many;
    paced_on = many && !horizontal;
    row_even = ((cell_a / k.width) & 1) == 0;
    paced_count = 0;
    at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        int flags = 0;
        if (amount_of(i) > 0) {
            if ((word_of(i, W_KIND) == KIND_GAS && !gas_alone) || in_flight(i)) {
                flags = flags | WORK_OUT;
            }
            if (side_of(i) == 0) {
                flags = flags | WORK_UPPER;
            }
        }
        settle_work[i * WORK_WORDS] = 0;
        settle_work[i * WORK_WORDS + 1] = flags;
    }
}

// LiquidSettlePack.guard_open: N5's guard, ((rho_hi * x_hi >> 20) + 1) *
// (FRAC_ONE + f_hi + x_hi) under 2^40.
bool guard_open(int x_hi, int rho_hi, int f_hi) {
    int p_hi;
    uint p_lo;
    mul64(rho_hi, x_hi, p_hi, p_lo);
    int q = int(shr64(uint(p_hi), p_lo, uint(GUARD_SHIFT))) + 1;
    int m_hi;
    uint m_lo;
    add64(0, uint(FRAC_ONE + x_hi), 0, uint(f_hi), m_hi, m_lo);
    int product_hi;
    uint product_lo;
    mul64_32(m_hi, m_lo, q, product_hi, product_lo);
    return less64(product_hi, product_lo, GUARD_LIMIT_HI, 0u);
}

// LiquidSettlePack.begin_pass: the two fills (N1), the guard on the
// largest live amount, the densest class and the larger fill (N5), an
// empty memo and no best candidate.
void begin_pass() {
    fill_a = 0;
    fill_b = 0;
    int x_hi = 0;
    int rho_hi = 0;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (amount_of(i) == 0) {
            continue;
        }
        if (side_of(i) == 0) {
            fill_a += amount_of(i);
        } else {
            fill_b += amount_of(i);
        }
        x_hi = max(x_hi, amount_of(i));
        rho_hi = max(rho_hi, class_of(i));
    }
    gravity = guard_open(x_hi, rho_hi, max(fill_a, fill_b));
    relief_only = loud || !gravity;
    slope_count = 0;
    under_count = 0;
    best_kind = NONE;
    best_dcomp_hi = 0;
    best_dcomp_lo = 0u;
    best_dgrav_hi = 0;
    best_dgrav_lo = 0u;
}

// LiquidSettlePack.comp_change: the compression change of a cell of fill
// `fill` that takes x (S6, N2), (e' - e) * (e' + e + w), the excess after
// formed from the excess.
void comp_change(int fill, int x, int w_hi, uint w_lo, out int r_hi, out uint r_lo) {
    int e = max(0, fill - FRAC_ONE);
    int e_after = max(0, (fill - FRAC_ONE) + x);
    int span_hi;
    uint span_lo;
    add64(0, uint(e_after), 0, uint(e), span_hi, span_lo);
    add64(span_hi, span_lo, w_hi, w_lo, span_hi, span_lo);
    mul64_32(span_hi, span_lo, e_after - e, r_hi, r_lo);
}

// LiquidSettlePack.compression: dcomp of t passing from a to b (t
// negative: from b to a).
void compression(int t, out int r_hi, out uint r_lo) {
    int of_a_hi;
    uint of_a_lo;
    comp_change(fill_a, -t, w_a_hi, w_a_lo, of_a_hi, of_a_lo);
    int of_b_hi;
    uint of_b_lo;
    comp_change(fill_b, t, w_b_hi, w_b_lo, of_b_hi, of_b_lo);
    add64(of_a_hi, of_a_lo, of_b_hi, of_b_lo, r_hi, r_lo);
}

// LiquidSettlePack.slope_of: D = 2 * (rho_k * (hh + below + own) + lifted)
// (S6, N4).
void slope_of(int hh, int below, int own, int lifted_hi, uint lifted_lo, int rho_k, out int r_hi, out uint r_lo) {
    int factor_hi;
    uint factor_lo;
    add64(0, uint(hh), 0, uint(below), factor_hi, factor_lo);
    add64(factor_hi, factor_lo, 0, uint(own), factor_hi, factor_lo);
    int weighed_hi;
    uint weighed_lo;
    mul64_32(factor_hi, factor_lo, rho_k, weighed_hi, weighed_lo);
    add64(weighed_hi, weighed_lo, lifted_hi, lifted_lo, weighed_hi, weighed_lo);
    add64(weighed_hi, weighed_lo, weighed_hi, weighed_lo, r_hi, r_lo);
}

// LiquidSettlePack.slopes_walk: the slopes of class rho_k in the two cells
// as they stand, a's and b's, by one scan.
void slopes_walk(int rho_k, out int a_hi, out uint a_lo, out int b_hi, out uint b_lo) {
    int below_a = 0;
    int own_a = 0;
    int lifted_a_hi = 0;
    uint lifted_a_lo = 0u;
    int below_b = 0;
    int own_b = 0;
    int lifted_b_hi = 0;
    uint lifted_b_lo = 0u;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (amount_of(i) == 0) {
            continue;
        }
        bool in_a = side_of(i) == 0;
        if (class_of(i) > rho_k) {
            if (in_a) {
                below_a += amount_of(i);
            } else {
                below_b += amount_of(i);
            }
        } else if (class_of(i) == rho_k) {
            if (in_a) {
                own_a += amount_of(i);
            } else {
                own_b += amount_of(i);
            }
        } else {
            int term_hi;
            uint term_lo;
            mul64(class_of(i), amount_of(i), term_hi, term_lo);
            if (in_a) {
                add64(lifted_a_hi, lifted_a_lo, term_hi, term_lo, lifted_a_hi, lifted_a_lo);
            } else {
                add64(lifted_b_hi, lifted_b_lo, term_hi, term_lo, lifted_b_hi, lifted_b_lo);
            }
        }
    }
    slope_of(hh_a, below_a, own_a, lifted_a_hi, lifted_a_lo, rho_k, a_hi, a_lo);
    slope_of(0, below_b, own_b, lifted_b_hi, lifted_b_lo, rho_k, b_hi, b_lo);
}

// LiquidSettlePack.slopes: the slopes of class rho_k in the two cells as
// the pass found them: the memo's words when the class is kept, else the
// walk's (slopes_walk), kept while the memo has room.
void slopes(int rho_k, out int a_hi, out uint a_lo, out int b_hi, out uint b_lo) {
    for (int n = 0; n < slope_count; n++) {
        if (slope_rho[n] == rho_k) {
            a_hi = slope_a_hi[n];
            a_lo = slope_a_lo[n];
            b_hi = slope_b_hi[n];
            b_lo = slope_b_lo[n];
            return;
        }
    }
    slopes_walk(rho_k, a_hi, a_lo, b_hi, b_lo);
    if (slope_count < CLASS_MEMO) {
        slope_rho[slope_count] = rho_k;
        slope_a_hi[slope_count] = a_hi;
        slope_a_lo[slope_count] = a_lo;
        slope_b_hi[slope_count] = b_hi;
        slope_b_lo[slope_count] = b_lo;
        slope_count += 1;
    }
}

// LiquidSettlePack.cell_change: the gravity change of a cell whose class
// of slope D takes x, x * (D + rho_k * x) (S6; N5).
void cell_change(int d_hi, uint d_lo, int rho_k, int x, out int r_hi, out uint r_lo) {
    int term_hi;
    uint term_lo;
    mul64(rho_k, x, term_hi, term_lo);
    int inner_hi;
    uint inner_lo;
    add64(d_hi, d_lo, term_hi, term_lo, inner_hi, inner_lo);
    mul64_32(inner_hi, inner_lo, x, r_hi, r_lo);
}

// LiquidSettlePack.transfer_change: dgrav of t of class rho_k passing from
// a to b, on the class sums as a transfer of t_first of class rho_first
// from a to b left them (t_first 0: as they stand).
void transfer_change(int rho_k, int t, int rho_first, int t_first, out int r_hi, out uint r_lo) {
    int d_a_hi;
    uint d_a_lo;
    int d_b_hi;
    uint d_b_lo;
    slopes(rho_k, d_a_hi, d_a_lo, d_b_hi, d_b_lo);
    int shift_hi;
    uint shift_lo;
    mul64(min(rho_k, rho_first) << 1, t_first, shift_hi, shift_lo);
    sub64(d_a_hi, d_a_lo, shift_hi, shift_lo, d_a_hi, d_a_lo);
    add64(d_b_hi, d_b_lo, shift_hi, shift_lo, d_b_hi, d_b_lo);
    int of_a_hi;
    uint of_a_lo;
    cell_change(d_a_hi, d_a_lo, rho_k, -t, of_a_hi, of_a_lo);
    int of_b_hi;
    uint of_b_lo;
    cell_change(d_b_hi, d_b_lo, rho_k, t, of_b_hi, of_b_lo);
    add64(of_a_hi, of_a_lo, of_b_hi, of_b_lo, r_hi, r_lo);
}

// LiquidSettlePack.pair_change: dgrav of two transfers of two classes, the
// second valued behind the first (S6).
void pair_change(int rho_1, int t_1, int rho_2, int t_2, out int r_hi, out uint r_lo) {
    int first_hi;
    uint first_lo;
    transfer_change(rho_1, t_1, rho_1, 0, first_hi, first_lo);
    int second_hi;
    uint second_lo;
    transfer_change(rho_2, t_2, rho_1, t_1, second_hi, second_lo);
    add64(first_hi, first_lo, second_hi, second_lo, r_hi, r_lo);
}

// LiquidSettlePack.value_under: whether (dcomp, dgrav) is strictly under
// the best so far, dcomp first (S6).
bool value_under(int d_hi, uint d_lo, int g_hi, uint g_lo) {
    if (less64(d_hi, d_lo, best_dcomp_hi, best_dcomp_lo)) {
        return true;
    }
    if (d_hi != best_dcomp_hi || d_lo != best_dcomp_lo) {
        return false;
    }
    return less64(g_hi, g_lo, best_dgrav_hi, best_dgrav_lo);
}

// LiquidSettlePack.offer: the candidate becomes the best when its value is
// strictly under the best so far (ties to the first, S7); its fields are
// then the caller's to set.
bool offer(int kind, int d_hi, uint d_lo, int g_hi, uint g_lo) {
    if (!value_under(d_hi, d_lo, g_hi, g_lo)) {
        return false;
    }
    best_kind = kind;
    best_dcomp_hi = d_hi;
    best_dcomp_lo = d_lo;
    best_dgrav_hi = g_hi;
    best_dgrav_lo = g_lo;
    best_i = -1;
    best_j = -1;
    best_dir = 0;
    best_rho = 0;
    best_m = 0;
    best_giver = -1;
    best_receiver = -1;
    best_giver_back = -1;
    best_receiver_back = -1;
    best_amount = 0;
    best_holder = -1;
    return true;
}

// LiquidSettlePack.paces
bool paces(int viscosity_q) {
    return max(1, viscosity_q) > SHARE_PACE_Q;
}

// LiquidSettlePack.gain: S18's gain of a holder a pair, SINK_Q * (rho_h -
// rho_l) / rho_h, paced by a medium more viscous than SHARE_PACE_Q, at
// least 1 (N9). Named sink_gain here (the header).
int sink_gain(int rho_h, int rho_l, int viscosity_q) {
    int g = int(mul_div_u(uint(SINK_Q), uint(rho_h - rho_l), uint(rho_h)));
    if (paces(viscosity_q)) {
        g = int(mul_div_u(uint(g), uint(SHARE_PACE_Q), uint(viscosity_q)));
    }
    return max(1, g);
}

// LiquidSettlePack.gain_of: the gain between two classes of the pair; the
// medium is the class of the larger amount over the two cells, the more
// viscous of the two at equal amounts (S18), a class's viscosity its live
// particles' largest; the amounts over two cells compared in two words.
int gain_of(int rho_1, int rho_2) {
    int rho_h = max(rho_1, rho_2);
    int rho_l = min(rho_1, rho_2);
    int in_a_h = 0;
    int in_b_h = 0;
    int thick_h = 0;
    int in_a_l = 0;
    int in_b_l = 0;
    int thick_l = 0;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (amount_of(i) == 0) {
            continue;
        }
        if (class_of(i) == rho_h) {
            thick_h = max(thick_h, viscosity_of(i));
            if (side_of(i) == 0) {
                in_a_h += amount_of(i);
            } else {
                in_b_h += amount_of(i);
            }
        } else if (class_of(i) == rho_l) {
            thick_l = max(thick_l, viscosity_of(i));
            if (side_of(i) == 0) {
                in_a_l += amount_of(i);
            } else {
                in_b_l += amount_of(i);
            }
        }
    }
    int total_h_hi;
    uint total_h_lo;
    add64(0, uint(in_a_h), 0, uint(in_b_h), total_h_hi, total_h_lo);
    int total_l_hi;
    uint total_l_lo;
    add64(0, uint(in_a_l), 0, uint(in_b_l), total_l_hi, total_l_lo);
    int medium = thick_l;
    if (less64(total_l_hi, total_l_lo, total_h_hi, total_h_lo)) {
        medium = thick_h;
    } else if (!less64(total_h_hi, total_h_lo, total_l_hi, total_l_lo)) {
        medium = max(thick_h, thick_l);
    }
    return sink_gain(rho_h, rho_l, medium);
}

// LiquidSettlePack.share_cap: the most an exchange share of the two
// classes passes under the pace (S18), FRAC_ONE * g / POS_ONE, g * 16.
int share_cap(int rho_1, int rho_2) {
    return gain_of(rho_1, rho_2) << CAP_SHIFT;
}

// LiquidSettlePack.due: whether the holder's credit lets its candidate
// pass (S18). At the holder's first asking in the pair its credit accrues
// by the gain of that candidate's two classes, and the gain is kept.
bool due(int holder, int rho_1, int rho_2) {
    if ((settle_work[holder * WORK_WORDS + 1] & WORK_GAIN_MASK) == 0) {
        int g = gain_of(rho_1, rho_2);
        settle_work[holder * WORK_WORDS] = word_of(holder, W_SINK_CREDIT) + g;
        settle_work[holder * WORK_WORDS + 1] = settle_work[holder * WORK_WORDS + 1] | g;
    }
    return settle_work[holder * WORK_WORDS] >= POS_ONE;
}

// LiquidSettlePack.moves_from: the whole moves out of the side's cell, in
// its order (S7).
void moves_from(int side) {
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (!member_of(i, side) || !takes_part(i)) {
            continue;
        }
        int t = toward_b(side, amount_of(i));
        int d_hi;
        uint d_lo;
        compression(t, d_hi, d_lo);
        if (relief_only && d_hi >= 0) {
            continue;
        }
        int g_hi = 0;
        uint g_lo = 0u;
        if (gravity) {
            transfer_change(class_of(i), t, class_of(i), 0, g_hi, g_lo);
        }
        if (offer((side == 0) ? MOVE_AB : MOVE_BA, d_hi, d_lo, g_hi, g_lo)) {
            best_i = i;
        }
    }
}

// LiquidSettlePack.waits: whether a candidate of a swap or an exchange
// waits for its pace (S18).
bool waits(int d_hi, uint d_lo, int g_hi, int holder, int rho_1, int rho_2) {
    if (!paced_on || best_dcomp_hi != 0 || best_dcomp_lo != 0u || d_hi != 0 || d_lo != 0u || g_hi >= 0) {
        return false;
    }
    return !due(holder, rho_1, rho_2);
}

// LiquidSettlePack.swaps: a's order outer and b's inner (S7); the holder
// is the upper particle.
void swaps() {
    if (!classes_many) {
        return;
    }
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (!member_of(i, 0) || !takes_part(i)) {
            continue;
        }
        ivec2 at_b = walk_start();
        for (int turn_b = 0; turn_b < 2 * k.capacity && walk_more(at_b); turn_b++) {
            int j = walk_head(at_b);
            at_b = walk_next(at_b);
            if (!member_of(j, 1) || !takes_part(j) || class_of(j) == class_of(i)) {
                continue;
            }
            int d_hi;
            uint d_lo;
            compression(amount_of(i) - amount_of(j), d_hi, d_lo);
            if (relief_only && d_hi >= 0) {
                continue;
            }
            int g_hi = 0;
            uint g_lo = 0u;
            if (gravity) {
                pair_change(class_of(i), amount_of(i), class_of(j), -amount_of(j), g_hi, g_lo);
            }
            if (waits(d_hi, d_lo, g_hi, i, class_of(i), class_of(j))) {
                continue;
            }
            if (offer(SWAP, d_hi, d_lo, g_hi, g_lo)) {
                best_i = i;
                best_j = j;
                best_holder = i;
            }
        }
    }
}

// LiquidSettlePack.next_class_walk: the densest class of the pair's live
// particles under `under`, or 0.
int next_class_walk(int under) {
    int found = 0;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (amount_of(i) > 0 && class_of(i) < under) {
            found = max(found, class_of(i));
        }
    }
    return found;
}

// LiquidSettlePack.next_class: the densest class under `under` as the pass
// found it: the memo's answer when the asking is kept, else the walk's
// (next_class_walk), kept while the memo has room.
int next_class(int under) {
    for (int n = 0; n < under_count; n++) {
        if (under_key[n] == under) {
            return under_next[n];
        }
    }
    int found = next_class_walk(under);
    if (under_count < UNDER_MEMO) {
        under_key[under_count] = under;
        under_next[under_count] = found;
        under_count += 1;
    }
    return found;
}

// LiquidSettlePack.try_exchange: one try, i against the first m particles
// of the class, whose amounts sum to sum_group.
void try_exchange(int side, int i, int rho_c, int m, int sum_group, int holder) {
    int amount = amount_of(i);
    int d_hi;
    uint d_lo;
    compression(toward_b(side, amount - sum_group), d_hi, d_lo);
    int g_hi;
    uint g_lo;
    pair_change(class_of(i), toward_b(side, amount), rho_c, toward_b(side, -sum_group), g_hi, g_lo);
    if (waits(d_hi, d_lo, g_hi, holder, class_of(i), rho_c)) {
        return;
    }
    if (offer(EXCHANGE, d_hi, d_lo, g_hi, g_lo)) {
        best_i = i;
        best_dir = side;
        best_rho = rho_c;
        best_m = m;
        best_holder = holder;
    }
}

// LiquidSettlePack.change_receiver: S17's receiver, or -1: of the giver's
// key, taking part, with room for the remainder under the ceiling, the
// smallest, the first among equals: the side's cell in its order, then the
// group that crosses into it, in the walk's order.
int change_receiver(int side, int giver, int need, int rho_c, int crossing) {
    int found = -1;
    int least = 0;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int x = walk_head(at);
        at = walk_next(at);
        if (!member_of(x, side) || !takes_part(x) || !same_key(x, giver)) {
            continue;
        }
        if (amount_of(x) <= SHARE_CEIL_Q - need && (found < 0 || amount_of(x) < least)) {
            found = x;
            least = amount_of(x);
        }
    }
    int counted = 0;
    at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at) && counted < crossing; turn++) {
        int x = walk_head(at);
        at = walk_next(at);
        if (!member_of(x, 1 - side) || !takes_part(x) || class_of(x) != rho_c) {
            continue;
        }
        counted += 1;
        if (same_key(x, giver) && amount_of(x) <= SHARE_CEIL_Q - need && (found < 0 || amount_of(x) < least)) {
            found = x;
            least = amount_of(x);
        }
    }
    return found;
}

// LiquidSettlePack.try_change: the exchange with change (S17), valued
// while nothing lowers the compression, at no compression change.
void try_change(int side, int i, int rho_c, int crossing, int before, int giver, int holder) {
    if (best_dcomp_hi != 0 || best_dcomp_lo != 0u) {
        return;
    }
    int amount = amount_of(i);
    int need = amount - before;
    int receiver = change_receiver(side, giver, need, rho_c, crossing);
    if (receiver < 0) {
        return;
    }
    int g_hi;
    uint g_lo;
    pair_change(class_of(i), toward_b(side, amount), rho_c, toward_b(side, -amount), g_hi, g_lo);
    if (waits(0, 0u, g_hi, holder, class_of(i), rho_c)) {
        return;
    }
    if (offer(CHANGE, 0, 0u, g_hi, g_lo)) {
        best_i = i;
        best_dir = side;
        best_rho = rho_c;
        best_m = crossing;
        best_giver = giver;
        best_receiver = receiver;
        best_amount = need;
        best_holder = holder;
    }
}

// LiquidSettlePack.exchange_with: the tries of particle i against class
// rho_c across the face (S8): the count one short first when the reaching
// count passes the amount, then the reaching count, then the exchange
// with change when it passes. The order of the two tries is law (the
// state exchange_tries_tie holds it).
void exchange_with(int side, int i, int rho_c) {
    int amount = amount_of(i);
    int reached = 0;
    int before = 0;
    int m = 0;
    int first = -1;
    int last = -1;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at) && reached < amount; turn++) {
        int j = walk_head(at);
        at = walk_next(at);
        if (!member_of(j, 1 - side) || !takes_part(j) || class_of(j) != rho_c) {
            continue;
        }
        before = reached;
        reached += amount_of(j);
        m += 1;
        if (first < 0) {
            first = j;
        }
        last = j;
    }
    if (m == 0) {
        return;
    }
    int holder = (side == 0) ? i : first;
    if (reached > amount && m > 1) {
        try_exchange(side, i, rho_c, m - 1, before, holder);
    }
    try_exchange(side, i, rho_c, m, reached, holder);
    if (reached > amount) {
        try_change(side, i, rho_c, m - 1, before, last, holder);
    }
}

// LiquidSettlePack.exchanges_from: the exchanges of one particle of the
// side's cell for a group of another class across the face, and those
// with change (S8, S17): in no loud pair, in no closed pass, in no pair of
// one class.
void exchanges_from(int side) {
    if (loud || !gravity || !classes_many) {
        return;
    }
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (!member_of(i, side) || !takes_part(i)) {
            continue;
        }
        int rho_c = next_class(RHO_END);
        for (int n = 0; n < 2 * k.capacity && rho_c > 0; n++) {
            if (rho_c != class_of(i)) {
                exchange_with(side, i, rho_c);
            }
            rho_c = next_class(rho_c);
        }
    }
}

// LiquidSettlePack.first_of_key: whether no live particle before i in the
// side's cell is of i's key.
bool first_of_key(int i, int side) {
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int j = walk_head(at);
        at = walk_next(at);
        if (j == i) {
            return true;
        }
        if (member_of(j, side) && same_key(j, i)) {
            return false;
        }
    }
    return true;
}

// LiquidSettlePack.is_paced: whether i's key has shared at its pace in
// this pair (S12, S18).
bool is_paced(int i) {
    for (int n = 0; n < paced_count; n++) {
        if (same_key(paced_keys[n], i)) {
            return true;
        }
    }
    return false;
}

// LiquidSettlePack.mark_paced, its bound kept by a test where the pack
// asserts it (the header).
void mark_paced(int i) {
    if (paced_count < PACED_KEYS) {
        paced_keys[paced_count] = i;
        paced_count += 1;
    }
}

// LiquidSettlePack.read_key: the side's cell read for the key of particle
// `of` (S10), (the giver, the receiver, the least amount).
ivec3 read_key(int side, int of) {
    int giver = -1;
    int receiver = -1;
    int most = 0;
    int under = SHARE_CEIL_Q;
    int least = FRAC_ONE + 1;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if (!member_of(i, side) || !takes_part(i) || !same_key(i, of)) {
            continue;
        }
        if (amount_of(i) > most) {
            most = amount_of(i);
            giver = i;
        }
        if (amount_of(i) < under) {
            under = amount_of(i);
            receiver = i;
        }
        least = min(least, amount_of(i));
    }
    return ivec3(giver, receiver, least);
}

// LiquidSettlePack.share_limit: the most the giver may pass to the
// receiver (S11); 0 with no receiver.
int share_limit(int giver, int receiver) {
    if (receiver < 0) {
        return 0;
    }
    return min(amount_of(giver), SHARE_CEIL_Q - amount_of(receiver));
}

// LiquidSettlePack.held_to: a two-word value held to [low, high], low
// first (clampi's law).
void held_to(int n_hi, uint n_lo, int low_hi, uint low_lo, int high_hi, uint high_lo, out int r_hi, out uint r_lo) {
    if (less64(n_hi, n_lo, low_hi, low_lo)) {
        r_hi = low_hi;
        r_lo = low_lo;
        return;
    }
    if (less64(high_hi, high_lo, n_hi, n_lo)) {
        r_hi = high_hi;
        r_lo = high_lo;
        return;
    }
    r_hi = n_hi;
    r_lo = n_lo;
}

// LiquidSettlePack.optimum: S13's optimum of a share of class rho_k from a
// to b, the compression's range or point (N3), then the gravity optimum
// held to it (N4).
int optimum(int rho_k) {
    int low = fill_a - FRAC_ONE;
    int high = FRAC_ONE - fill_b;
    if (low > high) {
        int n_hi;
        uint n_lo;
        mul64(2, fill_a - fill_b, n_hi, n_lo);
        add64(n_hi, n_lo, w_a_hi, w_a_lo, n_hi, n_lo);
        sub64(n_hi, n_lo, w_b_hi, w_b_lo, n_hi, n_lo);
        int low_hi;
        uint low_lo;
        mul64(4, high, low_hi, low_lo);
        int high_hi;
        uint high_lo;
        mul64(4, low, high_hi, high_lo);
        held_to(n_hi, n_lo, low_hi, low_lo, high_hi, high_lo, n_hi, n_lo);
        low = div_oriented64(n_hi, n_lo, 4);
        high = low;
    }
    if (!gravity) {
        return clamp(0, low, high);
    }
    int d_a_hi;
    uint d_a_lo;
    int d_b_hi;
    uint d_b_lo;
    slopes(rho_k, d_a_hi, d_a_lo, d_b_hi, d_b_lo);
    int by = rho_k << 2;
    int n_g_hi;
    uint n_g_lo;
    sub64(d_a_hi, d_a_lo, d_b_hi, d_b_lo, n_g_hi, n_g_lo);
    return clamp(div_oriented64(n_g_hi, n_g_lo, by), low, high);
}

// LiquidSettlePack.paced_amount: S12's pace, t * SHARE_PACE_Q / viscosity
// toward zero, at least a quantum.
int paced_amount(int t, int viscosity_q) {
    if (!paces(viscosity_q) || t == 0) {
        return t;
    }
    int q = max(1, int(mul_div_u(uint(abs(t)), uint(SHARE_PACE_Q), uint(viscosity_q))));
    return (t < 0) ? -q : q;
}

// LiquidSettlePack.shares: the shares, a key at a time in the order of a's
// particles (S10 to S14).
void shares() {
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int first = walk_head(at);
        at = walk_next(at);
        if (!member_of(first, 0) || !first_of_key(first, 0) || is_paced(first)) {
            continue;
        }
        ivec3 of_a = read_key(0, first);
        ivec3 of_b = read_key(1, first);
        if (of_a.x < 0 || of_b.x < 0) {
            continue;
        }
        int t_hi = share_limit(of_a.x, of_b.y);
        int t_lo = -share_limit(of_b.x, of_a.y);
        if (t_hi == 0 && t_lo == 0) {
            continue;
        }
        int t_star = optimum(class_of(first));
        int least_a = relief_only ? FRAC_ONE + 1 : of_a.z;
        int least_b = relief_only ? FRAC_ONE + 1 : of_b.z;
        if ((t_star > 0 && t_star >= least_a) || (t_star < 0 && -t_star >= least_b)) {
            continue;
        }
        int held = clamp(t_star, t_lo, t_hi);
        if (abs(held) < SHARE_MIN_Q) {
            continue;
        }
        int t = paced_amount(held, viscosity_of(first));
        int d_hi;
        uint d_lo;
        compression(t, d_hi, d_lo);
        if (relief_only && d_hi >= 0) {
            continue;
        }
        int g_hi = 0;
        uint g_lo = 0u;
        if (gravity) {
            transfer_change(class_of(first), t, class_of(first), 0, g_hi, g_lo);
        }
        if (offer(SHARE, d_hi, d_lo, g_hi, g_lo)) {
            best_giver = (t > 0) ? of_a.x : of_b.x;
            best_receiver = (t > 0) ? of_b.y : of_a.y;
            best_amount = abs(t);
        }
    }
}

// LiquidSettlePack.xshare_g: S15's g in closed form, (D_b(1) - D_a(1)) -
// (D_b(2) - D_a(2)), the slopes as they stand (N7).
void xshare_g(int rho_1, int rho_2, out int r_hi, out uint r_lo) {
    int a_1_hi;
    uint a_1_lo;
    int b_1_hi;
    uint b_1_lo;
    slopes(rho_1, a_1_hi, a_1_lo, b_1_hi, b_1_lo);
    int a_2_hi;
    uint a_2_lo;
    int b_2_hi;
    uint b_2_lo;
    slopes(rho_2, a_2_hi, a_2_lo, b_2_hi, b_2_lo);
    int of_1_hi;
    uint of_1_lo;
    sub64(b_1_hi, b_1_lo, a_1_hi, a_1_lo, of_1_hi, of_1_lo);
    int of_2_hi;
    uint of_2_lo;
    sub64(b_2_hi, b_2_lo, a_2_hi, a_2_lo, of_2_hi, of_2_lo);
    sub64(of_1_hi, of_1_lo, of_2_hi, of_2_lo, r_hi, r_lo);
}

// LiquidSettlePack.xshare_amount: S15's amount, 0 when g is not negative;
// else -g / (2 * h), at most t_max, the comparison before the quotient
// (N7).
int xshare_amount(int g_hi, uint g_lo, int h, int t_max) {
    if (g_hi >= 0) {
        return 0;
    }
    int rise_hi;
    uint rise_lo;
    sub64(0, 0u, g_hi, g_lo, rise_hi, rise_lo);
    int twice = h << 1;
    int full_hi;
    uint full_lo;
    mul64(twice, t_max, full_hi, full_lo);
    if (!less64(rise_hi, rise_lo, full_hi, full_lo)) {
        return t_max;
    }
    return int(udiv64_32(uint(rise_hi), rise_lo, uint(twice)));
}

// LiquidSettlePack.exchange_shares: a share of one key from a to b against
// a share of a key of another class from b to a, the first key's walk
// outer; only while nothing lowers the compression, in no loud pair, in no
// closed pass; under the pace the amount is capped (S15, S18).
void exchange_shares() {
    if (loud || !gravity || !classes_many || best_dcomp_hi != 0 || best_dcomp_lo != 0u) {
        return;
    }
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int first_a = walk_head(at);
        at = walk_next(at);
        if (!member_of(first_a, 0) || !first_of_key(first_a, 0) || is_paced(first_a)) {
            continue;
        }
        int giver = read_key(0, first_a).x;
        ivec3 of_b = read_key(1, first_a);
        if (giver < 0 || of_b.x < 0) {
            continue;
        }
        ivec2 at_b = walk_start();
        for (int turn_b = 0; turn_b < 2 * k.capacity && walk_more(at_b); turn_b++) {
            int first_b = walk_head(at_b);
            at_b = walk_next(at_b);
            if (!member_of(first_b, 1) || !first_of_key(first_b, 1) || is_paced(first_b)) {
                continue;
            }
            int giver_back = read_key(1, first_b).x;
            ivec3 of_a = read_key(0, first_b);
            if (giver_back < 0 || of_a.x < 0) {
                continue;
            }
            int rho_1 = class_of(giver);
            int rho_2 = class_of(giver_back);
            if (rho_2 == rho_1) {
                continue;
            }
            int t_max = min(share_limit(giver, of_b.y), share_limit(giver_back, of_a.y));
            if (t_max < max(2, SHARE_MIN_Q)) {
                continue;
            }
            int slope_hi;
            uint slope_lo;
            xshare_g(rho_1, rho_2, slope_hi, slope_lo);
            int held = xshare_amount(slope_hi, slope_lo, abs(rho_1 - rho_2) << 1, t_max);
            if (held < SHARE_MIN_Q) {
                continue;
            }
            int t = paced_amount(held, max(viscosity_of(giver), viscosity_of(giver_back)));
            if (paced_on) {
                t = max(1, min(t, share_cap(rho_1, rho_2)));
            }
            int g_hi;
            uint g_lo;
            pair_change(rho_1, t, rho_2, -t, g_hi, g_lo);
            if (offer(XSHARE, 0, 0u, g_hi, g_lo)) {
                best_giver = giver;
                best_receiver = of_b.y;
                best_giver_back = giver_back;
                best_receiver_back = of_a.y;
                best_amount = t;
            }
        }
    }
}

// LiquidSettlePack.pay: a holder whose paced candidate is taken pays a
// crossing, and in an even row its gain beside (S18).
void pay(int holder) {
    if (row_even) {
        settle_work[holder * WORK_WORDS] = settle_work[holder * WORK_WORDS] - POS_ONE - (settle_work[holder * WORK_WORDS + 1] & WORK_GAIN_MASK);
    } else {
        settle_work[holder * WORK_WORDS] = settle_work[holder * WORK_WORDS] - POS_ONE;
    }
}

// LiquidSettlePack.finish_pair: the credits stored at the pair's end
// (S18): a holder's as accrued, held to -POS_ONE and POS_ONE; 0 for every
// other particle that was live in the upper cell at the pair's start.
void finish_pair() {
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at); turn++) {
        int i = walk_head(at);
        at = walk_next(at);
        if ((settle_work[i * WORK_WORDS + 1] & WORK_GAIN_MASK) != 0) {
            set_particle(i, W_SINK_CREDIT, clamp(settle_work[i * WORK_WORDS], -POS_ONE, POS_ONE));
        } else if ((settle_work[i * WORK_WORDS + 1] & WORK_UPPER) != 0) {
            set_particle(i, W_SINK_CREDIT, 0);
        }
    }
}

// LiquidSettlePack.seat: a particle that crossed keeps no velocity and no
// carry on the crossed axis (S9).
void seat(int i) {
    set_particle(i, horizontal ? W_VEL_X : W_VEL_Y, 0);
    set_particle(i, horizontal ? W_CARRY_X : W_CARRY_Y, 0);
}

// LiquidSettlePack.cross_over: the particle crosses the pair's face to its
// mirror place (S9), face + (face - 1 - pos) on the crossed axis.
void cross_over(int i) {
    int axis = horizontal ? W_POS_X : W_POS_Y;
    int face = (horizontal ? (cell_b % k.width) : (cell_b / k.width)) << POS_SHIFT;
    set_particle(i, axis, face + (face - 1 - word_of(i, axis)));
    seat(i);
}

// LiquidSettlePack.cross_group: the first m taking-part particles of the
// class in the side's cell cross, in its order.
void cross_group(int side, int rho_c, int m) {
    int crossed = 0;
    ivec2 at = walk_start();
    for (int turn = 0; turn < 2 * k.capacity && walk_more(at) && crossed < m; turn++) {
        int j = walk_head(at);
        at = walk_next(at);
        if (member_of(j, side) && takes_part(j) && class_of(j) == rho_c) {
            cross_over(j);
            crossed += 1;
        }
    }
}

// LiquidSettlePack.exchange_words
void exchange_words(int i, int word, int value_i, int j, int value_j) {
    set_particle(i, word, value_i);
    set_particle(j, word, value_j);
}

// LiquidSettlePack.swap_places: two particles take each other's place
// (S9).
void swap_places(int i, int j) {
    exchange_words(i, W_POS_X, word_of(j, W_POS_X), j, word_of(i, W_POS_X));
    exchange_words(i, W_POS_Y, word_of(j, W_POS_Y), j, word_of(i, W_POS_Y));
    seat(i);
    seat(j);
}

// LiquidSettlePack.pass_word: the part of a shared word that rides with d
// of the giver's held amount, word * d / held, down (S14).
void pass_word(int giver, int receiver, int word, int d, int held) {
    int whole = word_of(giver, word);
    int part = int(mul_div_u(uint(whole), uint(d), uint(held)));
    set_particle(receiver, word, word_of(receiver, word) + part);
    set_particle(giver, word, whole - part);
}

// LiquidSettlePack.pass_amount: d of the giver's amount passes to the
// receiver with its part of the energy and the two solute amounts (S14).
void pass_amount(int giver, int receiver, int d) {
    int held = amount_of(giver);
    pass_word(giver, receiver, W_ENERGY, d, held);
    pass_word(giver, receiver, W_SOLUTE_AMT_A, d, held);
    pass_word(giver, receiver, W_SOLUTE_AMT_B, d, held);
    set_particle(receiver, W_AMOUNT, amount_of(receiver) + d);
    set_particle(giver, W_AMOUNT, held - d);
}

// LiquidSettlePack.take_share: the best share is applied; a key that
// shared at its pace shares no more in this pair (S12).
void take_share() {
    bool marks = paces(viscosity_of(best_giver));
    pass_amount(best_giver, best_receiver, best_amount);
    if (marks) {
        mark_paced(best_giver);
    }
}

// LiquidSettlePack.take_exchange_share: its two shares, and its two keys
// marked when the more viscous of them paces or the pace acts (S15, S18).
void take_exchange_share() {
    bool marks = paced_on || paces(max(viscosity_of(best_giver), viscosity_of(best_giver_back)));
    pass_amount(best_giver, best_receiver, best_amount);
    pass_amount(best_giver_back, best_receiver_back, best_amount);
    if (marks) {
        mark_paced(best_giver);
        mark_paced(best_giver_back);
    }
}

// LiquidSettlePack.apply_best: the pass's best candidate is taken; a swap,
// an exchange or an exchange with change of no compression change in a
// pair the pace acts in pays first.
void apply_best() {
    if (paced_on && best_dcomp_hi == 0 && best_dcomp_lo == 0u && (best_kind == SWAP || best_kind == EXCHANGE || best_kind == CHANGE)) {
        pay(best_holder);
    }
    if (best_kind == XSHARE) {
        take_exchange_share();
    } else if (best_kind == SHARE) {
        take_share();
    } else if (best_kind == SWAP) {
        swap_places(best_i, best_j);
    } else if (best_kind == EXCHANGE || best_kind == CHANGE) {
        cross_group(1 - best_dir, best_rho, best_m);
        cross_over(best_i);
        if (best_kind == CHANGE) {
            pass_amount(best_giver, best_receiver, best_amount);
        }
    } else {
        cross_over(best_i);
    }
}

// LiquidSettlePack.settle_pair: the pair's passes (S7), at most
// SETTLE_PASS_CAP, each taking the candidate of the lowest value strictly
// under (0, 0); then the credits (S18).
void settle_pair() {
    begin_pair();
    for (int taken = 0; taken < SETTLE_PASS_CAP; taken++) {
        begin_pass();
        moves_from(0);
        moves_from(1);
        swaps();
        exchanges_from(0);
        exchanges_from(1);
        shares();
        exchange_shares();
        if (best_kind == NONE) {
            break;
        }
        apply_best();
    }
    if (paced_on) {
        finish_pair();
    }
}

// LiquidSettlePack.invocation: the pair of the phase whose a is `cell`, or
// nothing (S2).
void invocation(int cell, int phase) {
    int parity = phase & 1;
    if (phase < VERTICAL_FROM) {
        int x = cell % k.width;
        if ((x & 1) != parity || x + 1 >= k.width) {
            return;
        }
        horizontal = true;
        cell_b = cell + 1;
    } else {
        int y = cell / k.width;
        if ((y & 1) != parity || y + 1 >= k.height) {
            return;
        }
        horizontal = false;
        cell_b = cell + k.width;
    }
    cell_a = cell;
    if (obstacle[cell_a] == 1 || obstacle[cell_b] == 1) {
        return;
    }
    if (!holds_live()) {
        return;
    }
    settle_pair();
}

void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    if (x >= k.width || y >= k.height) {
        return;
    }
    invocation(y * k.width + x, k.part);
}
