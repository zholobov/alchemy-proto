#[compute]
#version 450

// liq_advect: stage 14 of the substep (liquids design 2026-11-02, 6.1
// stage 14, 6.2 and 6.8; design 4's carries; bounds B1 and B5; exact R1;
// rulings R5, R10, R16 and R25), the transcription of LiqAdvect.run
// (src/liquids/twin/stage_advect.gd), bit-equal to it: every live particle
// moves by its velocity over the substep. First gravity on a particle in a
// TYPE_AIR cell that the cell below does not carry (carried_below), vel_y
// plus GRAVITY_SUBSTEP_Q, capped. Then per axis, x first: total = vel +
// carry, step = total / SUBSTEPS_PER_TICK by orientation, carry = total -
// step * SUBSTEPS_PER_TICK; a step that is not 0 lands at pos + step, and
// when that place is off the grid or in an obstacle cell (blocked, read
// for y with the x just taken) the position is clamped to the current
// cell's edge nearest the wall and the axis's velocity and carry are
// zeroed; a step of 0 tests nothing (R16). Then both positions are held
// inside the grid. Finally the push-out: a particle whose cell is an
// obstacle moves to the centre of the first open 4-neighbour in the order
// up, down, left, right, with velocity and carries 0; with no open
// neighbour it keeps its velocity and its carries and stays (R16).
//
// One invocation per particle slot under `live`; a dead particle (amount
// 0) keeps its words (R10). Order-free (exact S1, P3): an invocation reads
// its own particle, the types, the obstacle mask and the words
// carried_below reads (dominant, fill_all, the substance table), none of
// which this dispatch writes, and writes its own particle's position,
// velocity and carries alone; the one shared write is the changed flag, an
// atomic OR of 1 by every invocation that stored a word different from the
// one it read (set_particle).
//
// The roads (B1). Gravity: the twin adds GRAVITY_SUBSTEP_Q to vel_y in 64
// bits and clamps the sum to the cap; here the comparison stands before
// the sum, so that no sum passes a word (ruling R111 of 2026-11-11: an
// uploaded velocity is any word, not a capped one). The quantum is above
// 0, so the sum can pass the top of a word alone: when vel_y is above cap
// - g the sum is above the cap and the clamp gives the cap; else the sum
// is at most the cap and above vel_y, a word, and the clamp is the
// twin's. The totals: vel plus carry is one word, which the twin asserts
// where it forms each (a velocity the stages stored is capped and a
// carry is under SUBSTEPS_PER_TICK); a position inside the grid plus a
// step is one word; the one division is div_oriented on a word. The cell
// a particle lies in is inside the grid: an uploaded state is range
// checked (LiquidStateRange) and this stage, the one that moves a
// particle, clamps what it stores.
//
// The six locals that live across the stores stand outside the rule of a
// value read from a buffer by its subject (ruling R131 of 2026-11-11 as
// R165 of 2026-11-16 words it: liq_merge_split's header has it whole). The
// position, the velocity and the two carries are read before anything is
// stored and stored at the end, a word each, through set_particle; each of
// the six is assigned on more than one path (the wall's clamp, the
// push-out), so each is a variable in every translation (the record's form
// F16) and no one read that could be made again, and its last use is the
// store to its own word. A carry and a position are formed from their
// axis's velocity as well: on the paths where the velocity is stored
// changed (a wall, the push-out: 0) the carry is the constant 0 too, and
// on the y axis the velocity stored is the one the carry was formed from,
// gravity's quantum in it.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 1, std430) restrict buffer Particles { int particles[]; };
layout(set = 0, binding = 2, std430) restrict buffer Changed { int changed[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer Obstacle { int obstacle[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer Dominant { int dominant[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer FillAll { int fill_all[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer SubstanceDensity { int substance_density[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#define LIQUID_GRID_PARTICLES
#define LIQUID_GRID_SUPPORT
#define LIQUID_GRID_DRIVER
#define LIQUID_GRID_STORE
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 902d1b850fc300ecc7566ed10faf4fe2

// LiqAdvect._blocked: whether the position (x, y) is off the grid or
// inside a cell the obstacle mask marks.
bool blocked(int x, int y) {
    if (x < 0 || y < 0 || x >= k.width * POS_ONE || y >= k.height * POS_ONE) {
        return true;
    }
    return obstacle[(y >> POS_SHIFT) * k.width + (x >> POS_SHIFT)] == 1;
}

// The push-out's test of one neighbour in LiqAdvect.run: whether the cell
// (nx, ny) is inside the grid and no obstacle.
bool open_cell(int nx, int ny) {
    if (nx < 0 || ny < 0 || nx >= k.width || ny >= k.height) {
        return false;
    }
    return obstacle[ny * k.width + nx] != 1;
}

// LiqAdvect.run for particle i. The push-out's neighbours are written out
// in the twin's order, up, down, left, right (DX, DY), the first open one
// taken.
void advect(int i) {
    int w = k.width;
    int h = k.height;
    int base = i * PARTICLE_WORDS;
    if (particles[base + W_AMOUNT] == 0) {
        return;
    }
    int px = particles[base + W_POS_X];
    int py = particles[base + W_POS_Y];
    int vx = particles[base + W_VEL_X];
    int vy = particles[base + W_VEL_Y];
    int carry_x = particles[base + W_CARRY_X];
    int carry_y = particles[base + W_CARRY_Y];
    int cx = px >> POS_SHIFT;
    int cy = py >> POS_SHIFT;
    if (type[cy * w + cx] == TYPE_AIR && !carried_below(i)) {
        vy = (vy > k.vel_cap_q - k.gravity_substep_q) ? k.vel_cap_q : clamp(vy + k.gravity_substep_q, -k.vel_cap_q, k.vel_cap_q);
    }
    int total_x = vx + carry_x;
    int step_x = div_oriented(total_x, k.substeps_per_tick);
    carry_x = total_x - step_x * k.substeps_per_tick;
    if (step_x != 0) {
        int new_x = px + step_x;
        if (blocked(new_x, py)) {
            px = (step_x > 0) ? (cx + 1) * POS_ONE - 1 : cx * POS_ONE;
            vx = 0;
            carry_x = 0;
        } else {
            px = new_x;
        }
    }
    int total_y = vy + carry_y;
    int step_y = div_oriented(total_y, k.substeps_per_tick);
    carry_y = total_y - step_y * k.substeps_per_tick;
    if (step_y != 0) {
        int new_y = py + step_y;
        if (blocked(px, new_y)) {
            py = (step_y > 0) ? (cy + 1) * POS_ONE - 1 : cy * POS_ONE;
            vy = 0;
            carry_y = 0;
        } else {
            py = new_y;
        }
    }
    px = clamp(px, 0, w * POS_ONE - 1);
    py = clamp(py, 0, h * POS_ONE - 1);
    cx = px >> POS_SHIFT;
    cy = py >> POS_SHIFT;
    if (obstacle[cy * w + cx] == 1) {
        int nx = cx;
        int ny = cy;
        bool found = true;
        if (open_cell(cx, cy - 1)) {
            ny = cy - 1;
        } else if (open_cell(cx, cy + 1)) {
            ny = cy + 1;
        } else if (open_cell(cx - 1, cy)) {
            nx = cx - 1;
        } else if (open_cell(cx + 1, cy)) {
            nx = cx + 1;
        } else {
            found = false;
        }
        if (found) {
            px = nx * POS_ONE + HALF;
            py = ny * POS_ONE + HALF;
            vx = 0;
            vy = 0;
            carry_x = 0;
            carry_y = 0;
        }
    }
    set_particle(i, W_POS_X, px);
    set_particle(i, W_POS_Y, py);
    set_particle(i, W_VEL_X, vx);
    set_particle(i, W_VEL_Y, vy);
    set_particle(i, W_CARRY_X, carry_x);
    set_particle(i, W_CARRY_Y, carry_y);
}

// LiqAdvect.run
void main() {
    if (idle()) {
        return;
    }
    int i = int(gl_GlobalInvocationID.x);
    if (i >= sc.live) {
        return;
    }
    advect(i);
}
