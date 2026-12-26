#[compute]
#version 450

// liq_flat_plan: spike 6 (throwaway; tests/perf/liquids/settling_spikes/
// spike-6). The plan pass of the flat settle stage, the twin's
// LiqSettleFlat._plan under spike 5's arm F9 (LIQ_SPIKE=flat,change,both,
// paceup,paydue), and, compiled with FLAT_LOUDX defined (the frame's
// second pipeline of this one text, liq_flat_plan_x), the arm F9 + loudx.
// No other switch of LiqSpike is ported.
//
// One invocation a pair of the phase (part = phase), dispatched over the
// nodes as liq_settle is: the invocation whose cell is a pair's a plans the
// pair. It reads its two cells' runs of the cell lists, the particles'
// words, the stage 3 fields, the pressure and the table, and writes the
// order words (flat_orders, FLAT_WORDS a particle slot) of its own two
// cells' particles and nothing else. The apply pass (liq_flat_apply)
// carries the orders out, a particle an invocation, and clears each op word
// it reads, so a plan finds every op word at 0.
//
// The order words of particle i: [0] the op word, its low 7 bits the twin's
// OP_ bits, above them two marks of this pass's own (OP_OUT, the particle
// takes no part, S4; the class index into the pair's classes, bits 8 to 15)
// written by the gather before anything reads them; [1] the share's amount,
// [2] its energy, [3] and [4] its two solute parts, [5] the holder's gain.
//
// The routines taken from liq_settle.glsl, the same text: guard_open,
// slope_of, held_to, the compression part of optimum, paces, paced_amount,
// sink_gain, xshare_amount, in_flight, speeds. The slopes are formed from
// the pair's class sums as the plan stands (the twin's
// LiqSettlePotential.slope on its arrays), not by a scan of the particles.
//
// The loops and their bounds: a walk of one cell's run runs to run_count,
// at most the pool's slots; a loop over classes runs to n_cls, at most
// FLAT_CLASSES (the pair's classes are distinct substances' densities, at
// most the table's sub_cap; the runner holds sub_cap <= FLAT_CLASSES); the
// rounds of an exchange run to ROUNDS. No loop ends a walk early.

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
layout(set = 0, binding = 12, std430) restrict buffer FlatOrders { int flat_orders[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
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

const int FLAT_WORDS = 6;
const int OP_CROSS = 1;
const int OP_GIVE = 2;
const int OP_RECV = 4;
const int OP_HOLDER = 8;
const int OP_UPPER = 16;
const int OP_EVEN = 32;
const int OP_PAY = 64;
const int OP_ORDERED = 7;
const int OP_OUT = 128;
const int OP_CLASS_SHIFT = 8;
const int OP_CLASS_MASK = 255;
const int FLAT_CLASSES = 24;
const int ROUNDS = 3;
const int SIZE_MIN_Q = 16384;

// One side of a transfer (the twin's _deliver's array, and what its
// _crossers list is: the crossers are the eligible particles of the class
// in the giving cell before the stopper, all of them when none stopped).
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
};

int cell_a = 0;
int cell_b = 0;
bool horizontal = false;
int hh_a = 0;
int w_a_hi = 0;
uint w_a_lo = 0u;
int w_b_hi = 0;
uint w_b_lo = 0u;
int n_cls = 0;
int rho_c[FLAT_CLASSES];
int sums_a[FLAT_CLASSES];
int sums_b[FLAT_CLASSES];
int visc_c[FLAT_CLASSES];
int fill_a = 0;
int fill_b = 0;
bool skip_ordered = false;

int word_of(int i, int word) {
    return particles[i * PARTICLE_WORDS + word];
}

int amount_of(int i) {
    return word_of(i, W_AMOUNT);
}

int class_of(int i) {
    return substance_density[word_of(i, W_SUBSTANCE)] >> SETTLE_RHO_SHIFT;
}

int viscosity_of(int i) {
    return substance_viscosity[word_of(i, W_SUBSTANCE)];
}

int op_of(int i) {
    return flat_orders[i * FLAT_WORDS];
}

void op_or(int i, int bits) {
    flat_orders[i * FLAT_WORDS] = flat_orders[i * FLAT_WORDS] | bits;
}

int class_at(int i) {
    return (op_of(i) >> OP_CLASS_SHIFT) & OP_CLASS_MASK;
}

bool takes_part(int i) {
    return (op_of(i) & OP_OUT) == 0;
}

// LiqSettleFlat._passed: under "both", while the exchanges are planned, a
// particle that holds an order of this phase is passed over.
bool passed(int i) {
    return skip_ordered && (op_of(i) & OP_ORDERED) != 0;
}

bool speeds(int v) {
    return v >= QUIET_SPEED_Q || v <= -QUIET_SPEED_Q;
}

bool in_flight(int i) {
    int cell = cell_of_particle(i);
    if (type[cell] != TYPE_AIR || carried_below(i)) {
        return false;
    }
    return type[cell + k.width] != TYPE_FLUID;
}

// liq_settle.glsl's guard_open.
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

// liq_settle.glsl's slope_of: D = 2 * (rho_k * (hh + below + own) + lifted).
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

// LiqSettlePotential.slope of class index kc on side's class sums as the
// plan stands: below, the denser classes' amount; lifted, the lighter
// classes' rho * amount.
void slope_flat(int kc, int side, out int r_hi, out uint r_lo) {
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

// liq_settle.glsl's held_to.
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

// LiqSettlePotential.optimum of class index kc on the plan's sums and fills
// (liq_settle.glsl's optimum, the slopes from slope_flat).
int optimum_flat(int kc, bool with_gravity) {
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
    slope_flat(kc, 0, d_a_hi, d_a_lo);
    slope_flat(kc, 1, d_b_hi, d_b_lo);
    int n_g_hi;
    uint n_g_lo;
    sub64(d_a_hi, d_a_lo, d_b_hi, d_b_lo, n_g_hi, n_g_lo);
    return clamp(div_oriented64(n_g_hi, n_g_lo, rho_c[kc] << 2), low, high);
}

bool paces(int viscosity_q) {
    return max(1, viscosity_q) > SHARE_PACE_Q;
}

int paced_amount(int t, int viscosity_q) {
    if (!paces(viscosity_q) || t == 0) {
        return t;
    }
    int q = max(1, int(mul_div_u(uint(abs(t)), uint(SHARE_PACE_Q), uint(viscosity_q))));
    return (t < 0) ? -q : q;
}

int sink_gain(int rho_h, int rho_l, int viscosity_q) {
    int g = int(mul_div_u(uint(SINK_Q), uint(rho_h - rho_l), uint(rho_h)));
    if (paces(viscosity_q)) {
        g = int(mul_div_u(uint(g), uint(SHARE_PACE_Q), uint(viscosity_q)));
    }
    return max(1, g);
}

// LiqSettleSink.gain_of of class indexes k1 < k2 (k1 the denser): the
// medium is the class of the larger amount over the two cells (a class's
// amount over the pair does not change as the plan moves it), the more
// viscous on a tie.
int gain_flat(int k1, int k2) {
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

// liq_settle.glsl's xshare_amount.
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

// Whether particle i may cross whole in the delivery d: not no_whole, and
// in a delivery of due holders only a holder at a cell of credit.
bool eligible(Delivery d, int i) {
    return !d.no_whole && (!d.due_only || word_of(i, W_SINK_CREDIT) + d.gain >= POS_ONE);
}

// Whether live particle i of the delivery's giving cell is one of its
// crossers, as the walk of deliver found them (stopper: the walk's).
bool is_crosser(Delivery d, int i, int stopper) {
    if (!takes_part(i) || class_at(i) != d.klass || passed(i) || !eligible(d, i)) {
        return false;
    }
    return stopper < 0 || i < stopper;
}

// LiqSettleFlat._deliver under F9 (change on, limit -1, relief unread):
// at most `target` of class kc out of cell src, the other cell dst.
Delivery deliver(int src, int dst, int kc, int target, bool due_only, int gain, int cap, bool no_whole) {
    Delivery d;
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

// LiqSettleFlat._write: the crossers' orders (with OP_PAY beside when
// `pay`, the paced exchange's loop over cross_1), then for a share the
// giver's and the receiver's amount and the parts of S14.
void write_delivery(Delivery d, int share, bool pay) {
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
    op_or(receiver, OP_RECV);
    flat_orders[giver * FLAT_WORDS + 1] = share;
    flat_orders[giver * FLAT_WORDS + 2] = e;
    flat_orders[giver * FLAT_WORDS + 3] = sa;
    flat_orders[giver * FLAT_WORDS + 4] = sb;
    flat_orders[receiver * FLAT_WORDS + 1] = share;
    flat_orders[receiver * FLAT_WORDS + 2] = e;
    flat_orders[receiver * FLAT_WORDS + 3] = sa;
    flat_orders[receiver * FLAT_WORDS + 4] = sb;
}

// Step 2 of the plan (LiqSettleFlat._exchanges under "both", the twin's
// `none` as `used`, one planning: cap_used is never read nonzero).
void exchanges() {
    int avail_a[FLAT_CLASSES];
    int avail_b[FLAT_CLASSES];
    int used[FLAT_CLASSES];
    int held_class[FLAT_CLASSES];
    for (int c = 0; c < n_cls; c++) {
        avail_a[c] = 0;
        avail_b[c] = 0;
        used[c] = 0;
        held_class[c] = 0;
    }
    for (int side = 0; side < 2; side++) {
        int cell = (side == 0) ? cell_a : cell_b;
        int first = run_first(cell);
        int end = first + run_count(cell);
        for (int at = first; at < end; at++) {
            int i = run_particle(at);
            if (amount_of(i) <= 0) {
                continue;
            }
            if (takes_part(i) && !passed(i)) {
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
            slope_flat(k1, 1, b1_hi, b1_lo);
            slope_flat(k1, 0, a1_hi, a1_lo);
            slope_flat(k2, 1, b2_hi, b2_lo);
            slope_flat(k2, 0, a2_hi, a2_lo);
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
                gain = gain_flat(k1, k2);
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
                            flat_orders[i * FLAT_WORDS + 5] = gain;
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
            for (int turn = 0; turn < ROUNDS; turn++) {
                d1 = deliver(cell_a, cell_b, down, v, paced, gain, cap, false);
                bool no_whole = paced && d1.whole == 0 && d1.change == 0;
                if (no_whole && d1.due == 1 && d1.share > 0) {
                    no_whole = false;
                }
                d2 = deliver(cell_b, cell_a, up, v, false, 0, 0, no_whole);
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
            write_delivery(d1, share_1, paced);
            if (paced) {
                if (d1.change == 1) {
                    op_or(d1.giver, OP_PAY);
                }
                if (d1.due == 1 && share_1 > 0 && d2.whole > 0) {
                    op_or(d1.giver, OP_PAY);
                }
            }
            write_delivery(d2, share_2, false);
            sums_a[down] -= v;
            sums_b[down] += v;
            sums_a[up] += v;
            sums_b[up] -= v;
            used[k1] = 1;
            used[k2] = 1;
        }
    }
}

// LiqSettleFlat._plan under F9 (and F9 + loudx with FLAT_LOUDX).
void plan_pair() {
    if (obstacle[cell_a] == 1 || obstacle[cell_b] == 1) {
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
            if (known || n_cls >= FLAT_CLASSES) {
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
        return;
    }
    bool loud = fast || gas_alone;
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
    // Walk 2: each particle's op word written (its class and out mark),
    // the class sums, the fills and each class's greatest viscosity.
    for (int side = 0; side < 2; side++) {
        int cell = (side == 0) ? cell_a : cell_b;
        int first = run_first(cell);
        int end = first + run_count(cell);
        for (int at = first; at < end; at++) {
            int i = run_particle(at);
            if (amount_of(i) <= 0) {
                flat_orders[i * FLAT_WORDS] = 0;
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
            flat_orders[i * FLAT_WORDS] = (kc << OP_CLASS_SHIFT) | (is_out ? OP_OUT : 0);
            if (side == 0) {
                sums_a[kc] += amount_of(i);
                fill_a += amount_of(i);
            } else {
                sums_b[kc] += amount_of(i);
                fill_b += amount_of(i);
            }
            visc_c[kc] = max(visc_c[kc], viscosity_of(i));
        }
    }
    bool gravity = guard_open(x_hi, rho_c[0], max(fill_a, fill_b));
    bool relief_only = loud || !gravity;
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
        int t = optimum_flat(kc, !relief_only);
        if (t == 0) {
            continue;
        }
        int from = (t > 0) ? 0 : 1;
        Delivery d = deliver((from == 0) ? cell_a : cell_b, (from == 0) ? cell_b : cell_a, kc, abs(t), false, 0, 0, false);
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
        write_delivery(d, share, false);
        int signed_x = (from == 0) ? x : -x;
        sums_a[kc] -= signed_x;
        sums_b[kc] += signed_x;
        fill_a -= signed_x;
        fill_b += signed_x;
    }
    // Step 2: the exchanges, among the particles with no order yet.
    bool plans = !relief_only;
#ifdef FLAT_LOUDX
    plans = plans || gravity;
#endif
    if (plans && n_cls >= 2) {
        skip_ordered = true;
        exchanges();
        skip_ordered = false;
    }
}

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
