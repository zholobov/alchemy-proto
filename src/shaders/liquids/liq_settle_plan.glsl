#[compute]
#version 450

// liq_settle_plan: the plan of the settle stage's flat law, stage 14b
// (settling amendment 3 of 2026-12-26, sections 5.2 to 5.7 and 7: S26 to
// S32, N16; its plan's Task F8), the device's form of the twin's pair plan,
// LiqSettlePlan with LiqSettleDeliver, LiqSettlePair, LiqSettlePotential,
// LiqSettleShare and LiqSettleSink (src/liquids/twin/), to which the
// windowed stage parity holds it word for word, its order words and the
// state its apply then leaves (test_liquid_parity_stages.gd, clause 12).
// Its text is spike 8's (tests/perf/liquids/settling_spikes/spike-8), the
// candidate's switches fixed as the law has them and the others' branches
// not built.
//
// The dispatch. Four parts, selected by the push block's `part`, each the
// plans of one phase (S2; LiqSettle.run_phase's first half): one
// invocation a cell, dispatched over the nodes (16 by 16 a group over
// (width + 1) by (height + 1), so an invocation past the grid returns); an
// invocation plans the pair whose a its cell is, the left cell in phases 0
// and 1 and the upper one in 2 and 3, its x or y of the phase's parity, and
// returns otherwise (invocation). It reads its two cells' runs of the cell
// lists, the particles' words, stage 3's fields (type, fill_all through
// the support test, dominant), the pressure, the obstacle and the table,
// and writes the order words of its own two cells' particles
// (settle_orders, SETTLE_ORDER_WORDS a slot) and nothing else: no particle
// word changes until the apply (liq_settle_apply). The pairs of a phase
// share no cell, so the invocations of a dispatch run in any order to one
// set of orders. The twin's flags (LiqSettle.REVERSED and SHUFFLED, the
// order its threads run in) have no device form: the dispatch's order is
// the hardware's, never the twin's walk, and no flag is read here. That
// the twin's reversed and shuffled walks give one state is the law's
// (each thread writes its own pair's words alone), not evidence of this
// stage; the parity holds the device to the twin's plain walk.
//
// The order words a plan finds. The twin clears its whole array before a
// phase's plans (LiqSettle.run_phase); here every invocation clears the six
// words of each particle of the runs it owns before anything reads them
// (Task F9; that task's context, item 1): a pair's thread those of its two
// runs (in its gather's second walk, or both runs whole when S2 skips the
// pair), and the invocation of a cell that is in no pair of the phase (the
// first or the last column or row, by the phase's parity) its own run.
// Every slot in use is in one run of the cell lists, and the pairs and the
// cells alone share none, so the clears run in any order and every slot
// under `live` is clear before its own plan reads it: words that are not 0
// before a plan (a slot that came under `live` by a spawn or a division at
// the boundary, a state uploaded or a call halted where it left them)
// plan and apply as clear ones do, which the windowed stage parity holds
// (its stale orders case). The apply of the phase before clears each slot's
// six too (liq_settle_apply), and a fresh buffer is all 0. The gather
// writes the op word of each particle of the pair's runs: 0 for a dead
// particle, else the particle's class index (bits OP_CLASS_SHIFT on) and
// OP_OUT when it takes no part (S4: a gas beside a particle that is no gas,
// or a particle in flight). These two marks stand for the twin pair's arrays of the class
// and the out mark (LiqSettlePair), which the device has no room to keep
// per particle in a thread; they lie above the twin's eight bits, which
// the apply reads alone (OP_FLAGS), and the apply clears the whole word.
//
// The law, in LiqSettlePlan's order (plan_pair):
//   1. S2's skip: an obstacle cell, or no live particle in the two runs,
//      plans nothing.
//   2. The gather, two walks of the runs: the classes densest first
//      (S3: the substance's density >> SETTLE_RHO_SHIFT, distinct), gas
//      alone, the quiet gate (S5: any live particle at QUIET_SPEED_Q on
//      either axis makes the pair loud, and so does gas alone), the
//      largest amount; then the op words, the class sums, the fills, each
//      class's greatest viscosity, and the classes a particle that is no
//      gas holds (one bit a class index).
//   3. Read once: the guard (N5, gravity), and S31's third clause (fall: a
//      loud vertical pair whose guard is open, whose upper cell is typed
//      FLUID and whose particles that are no gas are of two classes or
//      more, bitCount of the bits, asks its single transfers with
//      gravity).
//   4. The upper marks: in a vertical pair of more than one class every
//      live particle of the upper cell is marked OP_UPPER, with OP_EVEN on
//      an even upper row.
//   5. The single transfers (S27), densest class first: S13's optimum
//      with gravity where the pair is quiet and the guard open or fall
//      holds; the delivery (deliver) with change allowed and nothing passed
//      over for an order or a motion; the share under SHARE_MIN_Q dropped,
//      else paced (S12); a crossing's remainder dropped when under
//      SIZE_MIN_Q or past the taker's room; the orders written and the
//      running sums and fills moved.
//   6. The exchanges (S29, S30, S31's first and second clauses), quiet or
//      loud, in a pair of two classes or more whose guard is open
//      (exchanges).
//
// N16 (the work). A walk of one cell's run runs to its count, at most the
// pool's slots; a loop over classes runs to n_cls, at most SETTLE_CLASSES
// (the pair's classes are distinct substances' densities, at most the
// table's, which the frame holds to SETTLE_CLASSES); an exchange's rounds
// run to SETTLE_ROUNDS. The gather is two walks of the two runs, and S31's
// class count rides in the second (the twin's classes_no_gas walks both
// lists a third time): the device's walks of a pair are the twin's less
// that one. No walk ends early but the prefix walk at its stopper.
//
// The arithmetic. Every product or sum that can pass a signed word is
// formed in two words through liquid_math.glslinc (the slopes, the guard,
// S15's g and the compression point), and every quotient is the twin's
// rounding (mul_div_u for the floored parts of S14 and the pace,
// div_oriented64 where the twin divides a signed value). A share's parts
// are a word by an amount over an amount, each at most 2^20 (N6).
//
// The rule of a value formed from a buffer read (ruling R165): the stage
// stores the order words alone, and reads them back through op_of where a
// later step needs them; no value read from a particle word is used behind
// a store to that word (no particle word is stored here). Its rows are in
// tests/perf/exact_arith/STAGES_REREAD.md.
//
// Functions stand callee first, each defined before its first caller. No
// function is named as one of Metal's function objects (`divides`,
// `plus`, ...: shaders_names_clear_of_metal_functors).

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer CellStart { int cell_start[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer CellParticles { int cell_particles[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer P { int p[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 10, std430) restrict readonly buffer SubstanceViscosity { int substance_viscosity[]; };
layout(set = 0, binding = 11, std430) restrict readonly buffer Driver { int driver[]; };
layout(set = 0, binding = 12, std430) restrict buffer SettleOrders { int settle_orders[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_FLIGHT
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86
#define LIQUID_READBACK_KEY
#include "liquid_readback.glslinc"
// include-hash liquid_readback.glslinc c3e029dec45552827e4088557ebe06a3
#define LIQUID_APPLY_RUNS
#include "liquid_apply.glslinc"
// include-hash liquid_apply.glslinc 9164ee20e5d7f4694990514428326916
#define LIQUID_SETTLE_WORDS
#define LIQUID_SETTLE_CLASSES
#define LIQUID_SETTLE_LAW
#include "liquid_settle.glslinc"
// include-hash liquid_settle.glslinc 007d0b1d185461cb5bff62272739a5cd

// One side of a transfer (LiqSettleDelivery): what crossed whole (whole),
// the giver and the receiver of a share or of a crossing's change, the
// share (the remainder of a crossing with change), whether it is a crossing
// with change, whether the giver is the prefix's stopper (due), and the
// delivery's own parameters, which write_orders reads again to find its
// crossers (the eligible particles of the class in the giving cell before
// the stopper, all of them when none stopped: is_crosser), where the twin
// keeps a list.
struct Delivery {
    int whole;
    int giver;
    int receiver;
    int share;
    int change;
    int due;
    int stopper;
    int src;
    int klass;
    int gain;
    bool due_only;
    bool no_whole;
    int against;
};

// The pair this invocation plans and its running figures (LiqSettlePair's
// fields and LiqSettlePlan's running sums): globals of the invocation.
int cell_a = 0;
int cell_b = 0;
bool horizontal = false;
int hh_a = 0;
int w_a_hi = 0;
uint w_a_lo = 0u;
int w_b_hi = 0;
uint w_b_lo = 0u;
int n_cls = 0;
int rho_c[SETTLE_CLASSES];
int sums_a[SETTLE_CLASSES];
int sums_b[SETTLE_CLASSES];
int visc_c[SETTLE_CLASSES];
int fill_a = 0;
int fill_b = 0;
bool skip_ordered = false;
bool loud_pair = false;

int op_of(int i) {
    return settle_orders[i * SETTLE_ORDER_WORDS];
}

// Slot i's six order words set to 0 (the twin's LiqSettle.run_phase clears
// its whole array before a phase's plans: the header's order words a plan
// finds).
void clear_orders(int i) {
    for (int w = 0; w < SETTLE_ORDER_WORDS; w++) {
        settle_orders[i * SETTLE_ORDER_WORDS + w] = 0;
    }
}

// The order words of every particle of cell's run set to 0.
void clear_run_orders(int cell) {
    int first = run_first(cell);
    int end = first + run_count(cell);
    for (int at = first; at < end; at++) {
        clear_orders(run_particle(at));
    }
}

void op_or(int i, int bits) {
    settle_orders[i * SETTLE_ORDER_WORDS] = settle_orders[i * SETTLE_ORDER_WORDS] | bits;
}

int class_at(int i) {
    return (op_of(i) >> OP_CLASS_SHIFT) & OP_CLASS_MASK;
}

bool takes_part(int i) {
    return (op_of(i) & OP_OUT) == 0;
}

// LiqSettleDeliver.passed (S29): while the exchanges are planned
// (skip_ordered), a particle that holds an order of this phase (CROSS,
// GIVE or RECV) is passed over.
bool passed(int i) {
    return skip_ordered && (op_of(i) & OP_ORDERED) != 0;
}

// LiqSettleDeliver.moves_against (S31's second clause): particle i moves,
// on the pair's axis and at S5's speed or more, against the way a delivery
// would take it (against -1: the delivery passes a to b; 1: b to a). The
// velocity word is compared as a signed word, no magnitude formed.
bool moving_against(int i, int against) {
    int v = word_of(i, horizontal ? W_VEL_X : W_VEL_Y);
    return (against < 0 && v <= -QUIET_SPEED_Q) || (against > 0 && v >= QUIET_SPEED_Q);
}

// LiqSettlePotential.slope of class index kc on side's class sums as the
// plan stands: below, the denser classes' amount; lifted, the lighter
// classes' rho * amount.
void class_slope(int kc, int side, out int r_hi, out uint r_lo) {
    int below = 0;
    int lifted_hi = 0;
    uint lifted_lo = 0u;
    for (int j = 0; j < n_cls; j++) {
        int s_j = (side == 0) ? sums_a[j] : sums_b[j];
        if (j < kc) {
            below += s_j;
        } else if (j > kc) {
            int t_hi;
            uint t_lo;
            mul64(rho_c[j], s_j, t_hi, t_lo);
            add64(lifted_hi, lifted_lo, t_hi, t_lo, lifted_hi, lifted_lo);
        }
    }
    int own = (side == 0) ? sums_a[kc] : sums_b[kc];
    slope_of((side == 0) ? hh_a : 0, below, own, lifted_hi, lifted_lo, rho_c[kc], r_hi, r_lo);
}

// LiqSettlePotential.optimum (S13) of class index kc on the plan's running
// sums and fills: the compression point alone, or with gravity the class's
// optimum, the slopes from class_slope.
int optimum(int kc, bool with_gravity) {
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
    if (!with_gravity) {
        return clamp(0, low, high);
    }
    int d_a_hi;
    uint d_a_lo;
    int d_b_hi;
    uint d_b_lo;
    class_slope(kc, 0, d_a_hi, d_a_lo);
    class_slope(kc, 1, d_b_hi, d_b_lo);
    int n_g_hi;
    uint n_g_lo;
    sub64(d_a_hi, d_a_lo, d_b_hi, d_b_lo, n_g_hi, n_g_lo);
    return clamp(div_oriented64(n_g_hi, n_g_lo, rho_c[kc] << 2), low, high);
}

// LiqSettleSink.gain_of (S18, S30) of class indexes k1 < k2 (k1 the
// denser): the medium is the class of the larger amount over the two
// cells (a class's amount over the pair does not change as the plan moves
// it), the more viscous on a tie.
int gain_of(int k1, int k2) {
    uint total_h = uint(sums_a[k1]) + uint(sums_b[k1]);
    uint total_l = uint(sums_a[k2]) + uint(sums_b[k2]);
    int medium = visc_c[k2];
    if (total_h > total_l) {
        medium = visc_c[k1];
    } else if (total_h == total_l) {
        medium = max(visc_c[k1], visc_c[k2]);
    }
    return sink_gain(rho_c[k1], rho_c[k2], medium);
}

// Whether particle i may cross whole in the delivery d: not no_whole, and
// in a delivery of due holders only a holder at a cell of credit.
bool eligible(Delivery d, int i) {
    return !d.no_whole && (!d.due_only || word_of(i, W_SINK_CREDIT) + d.gain >= POS_ONE);
}

// Whether live particle i of the delivery's giving cell is one of its
// crossers, as the walk of deliver found them (stopper: the walk's).
// `i < stopper` is "before the stopper in the walk" because the walk takes
// the run in its order and liq_cell_sort leaves every run ascending (the
// twin's LiqCellLists sorts each run, _all.sort()).
bool is_crosser(Delivery d, int i, int stopper) {
    if (!takes_part(i) || class_at(i) != d.klass || passed(i) || !eligible(d, i)) {
        return false;
    }
    if (d.against != 0 && moving_against(i, d.against)) {
        return false;
    }
    return stopper < 0 || i < stopper;
}

// LiqSettleDeliver.plan (S28): at most `target` of class kc out of cell
// src into the other cell dst, by the delivery's three steps (the prefix
// walk, the share, the crossing with change), the walks passing over a
// particle that takes no part, one of another class, one holding an order
// while skip_ordered is set, and one moving against `against`.
Delivery deliver(int src, int dst, int kc, int target, bool due_only, int gain, int cap, bool no_whole, int against) {
    Delivery d;
    d.against = against;
    d.src = src;
    d.klass = kc;
    d.gain = gain;
    d.due_only = due_only;
    d.no_whole = no_whole;
    int whole = 0;
    int giver = -1;
    int stopper = -1;
    bool stopped = false;
    int first = run_first(src);
    int end = first + run_count(src);
    for (int at = first; at < end; at++) {
        int i = run_particle(at);
        if (amount_of(i) <= 0) {
            continue;
        }
        if (!takes_part(i) || class_at(i) != kc || passed(i)) {
            continue;
        }
        if (against != 0 && moving_against(i, against)) {
            continue;
        }
        int amount = amount_of(i);
        if (eligible(d, i) && !stopped) {
            if (amount <= target - whole) {
                whole += amount;
                continue;
            }
            stopped = true;
            stopper = i;
            if (due_only) {
                giver = i;
            }
        }
        if (giver < 0) {
            giver = i;
        }
        if (stopped) {
            break;
        }
    }
    int share = 0;
    int receiver = -1;
    int rest = target - whole;
    if (rest > 0 && giver >= 0) {
        int under = SHARE_CEIL_Q;
        int first_d = run_first(dst);
        int end_d = first_d + run_count(dst);
        for (int at = first_d; at < end_d; at++) {
            int j = run_particle(at);
            if (amount_of(j) <= 0) {
                continue;
            }
            if (!takes_part(j) || !same_key(j, giver) || passed(j)) {
                continue;
            }
            int held = amount_of(j);
            if (held < under) {
                under = held;
                receiver = j;
            }
        }
        if (receiver >= 0) {
            share = min(min(rest, amount_of(giver)), SHARE_CEIL_Q - under);
            if (cap > 0) {
                share = min(share, cap);
            } else if (cap < 0) {
                share = 0;
            }
        }
        if (receiver < 0 && stopper >= 0 && rest >= SIZE_MIN_Q) {
            int back = amount_of(stopper) - rest;
            int least = SHARE_CEIL_Q;
            int taker = -1;
            for (int at = first; at < end; at++) {
                int j = run_particle(at);
                if (amount_of(j) <= 0) {
                    continue;
                }
                if (j == stopper || !takes_part(j) || !same_key(j, stopper) || is_crosser(d, j, stopper) || passed(j)) {
                    continue;
                }
                int held = amount_of(j);
                if (held < least && held + back <= SHARE_CEIL_Q) {
                    least = held;
                    taker = j;
                }
            }
            if (taker >= 0) {
                d.whole = whole;
                d.giver = stopper;
                d.receiver = taker;
                d.share = rest;
                d.change = 1;
                d.due = 1;
                d.stopper = stopper;
                return d;
            }
        }
    }
    d.whole = whole;
    d.giver = giver;
    d.receiver = receiver;
    d.share = share;
    d.change = 0;
    d.due = (stopper >= 0 && giver == stopper) ? 1 : 0;
    d.stopper = stopper;
    return d;
}

// LiqSettleDeliver.write (S26, S28, S32): the crossers' orders (with OP_PAY
// beside when `pay`, a paced exchange's down side), then for a share the
// giver's and the receiver's amount and the parts of S14, a share across
// the face seating its receiver (OP_SEAT) and a crossing with change
// writing its giver CROSS and its taker RECV alone.
void write_orders(Delivery d, int share, bool pay) {
    int bits = pay ? (OP_CROSS | OP_PAY) : OP_CROSS;
    int first = run_first(d.src);
    int end = first + run_count(d.src);
    for (int at = first; at < end; at++) {
        int i = run_particle(at);
        if (amount_of(i) <= 0) {
            continue;
        }
        if (is_crosser(d, i, d.stopper)) {
            op_or(i, bits);
        }
    }
    if (share <= 0) {
        return;
    }
    int giver = d.giver;
    int receiver = d.receiver;
    int held = amount_of(giver);
    if (d.change == 1) {
        op_or(giver, OP_CROSS);
        share = held - share;
    }
    int e = int(mul_div_u(uint(word_of(giver, W_ENERGY)), uint(share), uint(held)));
    int sa = int(mul_div_u(uint(word_of(giver, W_SOLUTE_AMT_A)), uint(share), uint(held)));
    int sb = int(mul_div_u(uint(word_of(giver, W_SOLUTE_AMT_B)), uint(share), uint(held)));
    op_or(giver, OP_GIVE);
    op_or(receiver, (d.change == 0) ? (OP_RECV | OP_SEAT) : OP_RECV);
    settle_orders[giver * SETTLE_ORDER_WORDS + ORDER_AMOUNT] = share;
    settle_orders[giver * SETTLE_ORDER_WORDS + ORDER_ENERGY] = e;
    settle_orders[giver * SETTLE_ORDER_WORDS + ORDER_SOLUTE_A] = sa;
    settle_orders[giver * SETTLE_ORDER_WORDS + ORDER_SOLUTE_B] = sb;
    settle_orders[receiver * SETTLE_ORDER_WORDS + ORDER_AMOUNT] = share;
    settle_orders[receiver * SETTLE_ORDER_WORDS + ORDER_ENERGY] = e;
    settle_orders[receiver * SETTLE_ORDER_WORDS + ORDER_SOLUTE_A] = sa;
    settle_orders[receiver * SETTLE_ORDER_WORDS + ORDER_SOLUTE_B] = sb;
}

// The exchanges of the pair (LiqSettlePlan's step 6; S29, S30, S31): the
// amounts that can take part summed once (in a loud pair less those moving
// against the way out of their own cell), then each two classes in class
// order that are in no exchange of the pair yet, by SETTLE_ROUNDS rounds of
// two deliveries at most.
void exchanges() {
    int avail_a[SETTLE_CLASSES];
    int avail_b[SETTLE_CLASSES];
    int used[SETTLE_CLASSES];
    int held_class[SETTLE_CLASSES];
    for (int c = 0; c < n_cls; c++) {
        avail_a[c] = 0;
        avail_b[c] = 0;
        used[c] = 0;
        held_class[c] = 0;
    }
    bool way = loud_pair;
    for (int side = 0; side < 2; side++) {
        int cell = (side == 0) ? cell_a : cell_b;
        int first = run_first(cell);
        int end = first + run_count(cell);
        for (int at = first; at < end; at++) {
            int i = run_particle(at);
            if (amount_of(i) <= 0) {
                continue;
            }
            if (takes_part(i) && !passed(i) && !(way && moving_against(i, (side == 0) ? -1 : 1))) {
                if (side == 0) {
                    avail_a[class_at(i)] += amount_of(i);
                } else {
                    avail_b[class_at(i)] += amount_of(i);
                }
            }
        }
    }
    bool paced = !horizontal && n_cls > 1;
    for (int k1 = 0; k1 < n_cls; k1++) {
        for (int k2 = k1 + 1; k2 < n_cls; k2++) {
            if (used[k1] == 1 || used[k2] == 1) {
                continue;
            }
            int b1_hi;
            uint b1_lo;
            int a1_hi;
            uint a1_lo;
            int b2_hi;
            uint b2_lo;
            int a2_hi;
            uint a2_lo;
            class_slope(k1, 1, b1_hi, b1_lo);
            class_slope(k1, 0, a1_hi, a1_lo);
            class_slope(k2, 1, b2_hi, b2_lo);
            class_slope(k2, 0, a2_hi, a2_lo);
            int of_1_hi;
            uint of_1_lo;
            sub64(b1_hi, b1_lo, a1_hi, a1_lo, of_1_hi, of_1_lo);
            int of_2_hi;
            uint of_2_lo;
            sub64(b2_hi, b2_lo, a2_hi, a2_lo, of_2_hi, of_2_lo);
            int g_hi;
            uint g_lo;
            sub64(of_1_hi, of_1_lo, of_2_hi, of_2_lo, g_hi, g_lo);
            int h = 2 * abs(rho_c[k1] - rho_c[k2]);
            if (g_hi == 0 && g_lo == 0u) {
                continue;
            }
            bool g_neg = g_hi < 0;
            int down = g_neg ? k1 : k2;
            int up = g_neg ? k2 : k1;
            if (paced && down != k1) {
                continue;
            }
            int t_max = min(min(avail_a[down], avail_b[up]), FRAC_ONE);
            int ng_hi = g_hi;
            uint ng_lo = g_lo;
            if (!g_neg) {
                sub64(0, 0u, g_hi, g_lo, ng_hi, ng_lo);
            }
            int t = xshare_amount(ng_hi, ng_lo, h, t_max);
            if (t <= 0) {
                continue;
            }
            int gain = 0;
            int cap = 0;
            if (paced) {
                gain = gain_of(k1, k2);
                cap = gain << CAP_SHIFT;
                if (held_class[down] == 0) {
                    int first = run_first(cell_a);
                    int end = first + run_count(cell_a);
                    for (int at = first; at < end; at++) {
                        int i = run_particle(at);
                        if (amount_of(i) <= 0) {
                            continue;
                        }
                        if (takes_part(i) && class_at(i) == down) {
                            op_or(i, OP_HOLDER);
                            settle_orders[i * SETTLE_ORDER_WORDS + ORDER_GAIN] = gain;
                        }
                    }
                }
                held_class[down] = 1;
                used[k1] = 1;
                used[k2] = 1;
            }
            int v = t;
            bool even = false;
            Delivery d1;
            Delivery d2;
            for (int turn = 0; turn < SETTLE_ROUNDS; turn++) {
                d1 = deliver(cell_a, cell_b, down, v, paced, gain, cap, false, way ? -1 : 0);
                bool no_whole = paced && d1.whole == 0 && d1.change == 0;
                if (no_whole && d1.due == 1 && d1.share > 0) {
                    no_whole = false;
                }
                d2 = deliver(cell_b, cell_a, up, v, false, 0, 0, no_whole, way ? 1 : 0);
                int x1 = d1.whole + d1.share;
                int x2 = d2.whole + d2.share;
                if (x1 == x2) {
                    even = true;
                    v = x1;
                    break;
                }
                v = min(x1, x2);
                if (v == 0) {
                    break;
                }
            }
            if (!even || v == 0) {
                continue;
            }
            int share_1 = d1.share;
            int share_2 = d2.share;
            bool pure = d1.whole == 0 && d2.whole == 0 && d1.change == 0 && d2.change == 0;
            if (pure) {
                if (v < max(2, SHARE_MIN_Q)) {
                    continue;
                }
                int thick = max(viscosity_of(d1.giver), viscosity_of(d2.giver));
                int v_paced = paced_amount(v, thick);
                if (paced) {
                    v_paced = max(1, min(v_paced, cap));
                }
                v = v_paced;
                share_1 = v;
                share_2 = v;
            }
            write_orders(d1, share_1, paced);
            if (paced) {
                if (d1.change == 1) {
                    op_or(d1.giver, OP_PAY);
                }
                if (d1.due == 1 && share_1 > 0 && d2.whole > 0) {
                    op_or(d1.giver, OP_PAY);
                }
            }
            write_orders(d2, share_2, false);
            sums_a[down] -= v;
            sums_b[down] += v;
            sums_a[up] += v;
            sums_b[up] -= v;
            used[k1] = 1;
            used[k2] = 1;
        }
    }
}

// LiqSettlePlan.run on the pair (cell_a, cell_b): the gather, what is read
// once, the upper marks, the single transfers, the exchanges.
void plan_pair() {
    if (obstacle[cell_a] == 1 || obstacle[cell_b] == 1) {
        clear_run_orders(cell_a);
        clear_run_orders(cell_b);
        return;
    }
    // The gather, walk 1: who is live, the classes densest first, gas
    // alone, the quiet gate, the largest amount.
    bool any_live = false;
    bool gas_alone = true;
    bool fast = false;
    int x_hi = 0;
    n_cls = 0;
    for (int side = 0; side < 2; side++) {
        int cell = (side == 0) ? cell_a : cell_b;
        int first = run_first(cell);
        int end = first + run_count(cell);
        for (int at = first; at < end; at++) {
            int i = run_particle(at);
            if (amount_of(i) <= 0) {
                continue;
            }
            any_live = true;
            if (word_of(i, W_KIND) == KIND_LIQUID || word_of(i, W_KIND) == KIND_SEDIMENT) {
                gas_alone = false;
            }
            if (speeds(word_of(i, W_VEL_X)) || speeds(word_of(i, W_VEL_Y))) {
                fast = true;
            }
            x_hi = max(x_hi, amount_of(i));
            int c = class_of(i);
            int place = n_cls;
            bool known = false;
            for (int n = 0; n < n_cls; n++) {
                if (rho_c[n] == c) {
                    known = true;
                    break;
                }
                if (rho_c[n] < c) {
                    place = n;
                    break;
                }
            }
            if (known || n_cls >= SETTLE_CLASSES) {
                continue;
            }
            for (int n = n_cls; n > place; n--) {
                rho_c[n] = rho_c[n - 1];
            }
            rho_c[place] = c;
            n_cls += 1;
        }
    }
    if (!any_live) {
        clear_run_orders(cell_a);
        clear_run_orders(cell_b);
        return;
    }
    bool loud = fast || gas_alone;
    loud_pair = loud;
    hh_a = horizontal ? 0 : FRAC_ONE;
    mul64(SETTLE_PV_W, max(0, p[cell_a]), w_a_hi, w_a_lo);
    mul64(SETTLE_PV_W, max(0, p[cell_b]), w_b_hi, w_b_lo);
    for (int n = 0; n < n_cls; n++) {
        sums_a[n] = 0;
        sums_b[n] = 0;
        visc_c[n] = 0;
    }
    fill_a = 0;
    fill_b = 0;
    // S31's third clause (falls): the classes that a live particle of a
    // kind other than gas holds, one bit a class index, gathered in walk 2
    // (the twin walks both lists again, LiqSettlePlan.classes_no_gas; the
    // device takes the count in the walk it makes anyway).
    uint no_gas = 0u;
    // Walk 2: each particle's six order words cleared and its op word
    // written (its class and out mark), the class sums, the fills and each
    // class's greatest viscosity.
    for (int side = 0; side < 2; side++) {
        int cell = (side == 0) ? cell_a : cell_b;
        int first = run_first(cell);
        int end = first + run_count(cell);
        for (int at = first; at < end; at++) {
            int i = run_particle(at);
            clear_orders(i);
            if (amount_of(i) <= 0) {
                continue;
            }
            int c = class_of(i);
            int kc = 0;
            for (int n = 0; n < n_cls; n++) {
                if (rho_c[n] == c) {
                    kc = n;
                    break;
                }
            }
            bool is_out = (word_of(i, W_KIND) == KIND_GAS && !gas_alone) || in_flight(i);
            settle_orders[i * SETTLE_ORDER_WORDS] = (kc << OP_CLASS_SHIFT) | (is_out ? OP_OUT : 0);
            if (side == 0) {
                sums_a[kc] += amount_of(i);
                fill_a += amount_of(i);
            } else {
                sums_b[kc] += amount_of(i);
                fill_b += amount_of(i);
            }
            visc_c[kc] = max(visc_c[kc], viscosity_of(i));
            if (word_of(i, W_KIND) != KIND_GAS) {
                no_gas = no_gas | (1u << uint(kc));
            }
        }
    }
    bool gravity = guard_open(x_hi, rho_c[0], max(fill_a, fill_b));
    bool relief_only = loud || !gravity;
    bool fall = loud && gravity && !horizontal && type[cell_a] == TYPE_FLUID && bitCount(no_gas) >= 2;
    if (!horizontal && n_cls > 1) {
        int marks = (((cell_a / k.width) & 1) == 0) ? (OP_UPPER | OP_EVEN) : OP_UPPER;
        int first = run_first(cell_a);
        int end = first + run_count(cell_a);
        for (int at = first; at < end; at++) {
            int i = run_particle(at);
            if (amount_of(i) > 0) {
                op_or(i, marks);
            }
        }
    }
    // Step 1: the single transfers, densest class first.
    skip_ordered = false;
    for (int kc = 0; kc < n_cls; kc++) {
        int t = optimum(kc, !relief_only || fall);
        if (t == 0) {
            continue;
        }
        int from = (t > 0) ? 0 : 1;
        Delivery d = deliver((from == 0) ? cell_a : cell_b, (from == 0) ? cell_b : cell_a, kc, abs(t), false, 0, 0, false, 0);
        int share = d.share;
        if (share < SHARE_MIN_Q) {
            share = 0;
        } else {
            share = paced_amount(share, viscosity_of(d.giver));
        }
        if (d.change == 1 && (share < SIZE_MIN_Q || amount_of(d.receiver) + amount_of(d.giver) - share > SHARE_CEIL_Q)) {
            share = 0;
        }
        int x = d.whole + share;
        if (x == 0) {
            continue;
        }
        write_orders(d, share, false);
        int signed_x = (from == 0) ? x : -x;
        sums_a[kc] -= signed_x;
        sums_b[kc] += signed_x;
        fill_a -= signed_x;
        fill_b += signed_x;
    }
    // Step 2 (S29, S31's first clause): the exchanges, quiet or loud, in a
    // pair of two classes or more whose guard is open, among the
    // particles with no order yet.
    if (gravity && n_cls >= 2) {
        skip_ordered = true;
        exchanges();
        skip_ordered = false;
    }
}

// The invocation of cell in a phase: the pair whose a it is planned; a cell
// that is a pair's b returns (its pair's thread owns its run); a cell in no
// pair of the phase (the first column or row when the phase pairs the odd
// ones, the last when it has no partner) clears its run's order words.
void invocation(int cell, int phase) {
    int parity = phase & 1;
    if (phase < VERTICAL_FROM) {
        int x = cell % k.width;
        if ((x & 1) != parity || x + 1 >= k.width) {
            if (((x & 1) != parity && x == 0) || ((x & 1) == parity && x + 1 >= k.width)) {
                clear_run_orders(cell);
            }
            return;
        }
        horizontal = true;
        cell_b = cell + 1;
    } else {
        int y = cell / k.width;
        if ((y & 1) != parity || y + 1 >= k.height) {
            if (((y & 1) != parity && y == 0) || ((y & 1) == parity && y + 1 >= k.height)) {
                clear_run_orders(cell);
            }
            return;
        }
        horizontal = false;
        cell_b = cell + k.width;
    }
    cell_a = cell;
    plan_pair();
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
