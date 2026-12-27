#[compute]
#version 450

// liq_viscosity: stage 11 of the substep (liquids design 2026-11-02, 6.1
// stage 11, 6.5; bounds B1 and B5; rulings R6 and R15), the transcription
// of LiqViscosity.run (src/liquids/twin/stage_viscosity.gd), bit-equal to
// it: an explicit diffusion of the face field by the five-point Laplacian
// at the rate the liquid's data sets. Every face stage 4 keeps (u_kept,
// v_kept) gains div_oriented(visc_face * laplacian, VISC_RATE_DEN *
// FRAC_ONE), the laplacian left + right + above + below - 4 * face over
// the neighbour faces of its own lattice as they were when the stage began
// (as words whatever their keeping; one off the lattice counts as 0), and
// visc_face = (V_a + V_b) / (W_a + W_b) over the face's two cells, V a
// cell's sum of amount * viscosity_q and W its sum of amount over its
// KIND_LIQUID particles (stage 2's cell_visc_lo/hi and cell_visc_w), 0
// where the weight sum is 0. A face with a wall side is left alone. Two
// parts, selected by the push block's `part`:
//   part 0  the twin's copies taken before any write: u_src takes u and
//           v_src takes v, every face;
//   part 1  the update: every kept face is written from the copies.
// u_src and v_src are the solver's scratch (LiquidGpuFrame.non_state_rows:
// sized once, exact S5; no state, never read back), the twin's two local
// duplicates. Part 0 writes every word of them before part 1 reads one, so
// nothing they held before the stage reaches the faces.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the u face u_index(x, y) where y < height and the v face
// v_index(x, y) where x < width, and their words of the copies. Order-free
// (exact S1, P3): in part 0 an invocation writes its own two words of the
// copies and reads its own two faces, which that dispatch does not write;
// in part 1 it writes its own two faces and reads the copies, the types
// and the cells' sums, none of which that dispatch writes.
//
// The roads (B1): the weight sum is an unsigned word (each weight a word
// under 2^31, the sum under 2^32 and past a signed word from 2^31 on: the
// twin asserts it, LiqViscosity.weight_fits), so it is formed and divided
// by unsigned; the two cells' sums are joined by add64 and the quotient, a
// weighted mean of viscosity_q words, goes through udiv64_32 (the sum's
// high word is under the weight). The Laplacian is five words summed in
// one; visc_face * laplacian is one signed product (mul64, imulExtended),
// divided by VISC_RATE_DEN * FRAC_ONE by orientation (div_oriented64).
// For a table a solver took by setup, wherever the Laplacian is a word
// the quotient and the face it is added to are words too: the table check
// holds every liquid's viscosity_q, and so visc_face, to 3 * FRAC_ONE
// (LiquidTableRange.VISCOSITY_MAX_Q, ruling R152 of 2026-11-12), a
// quarter of the divisor, so the quotient is at most a quarter of the
// Laplacian and the new face lies within the range of the five faces
// read. The Laplacian itself is a word only for faces the gradient left
// small enough, which nothing holds (LiqViscosity's header and
// LiquidTableRange's: the lightest weight carried times the pool's
// pressure, B4, which the settling design of 2026-11-23 keeps open, 7.4):
// there the twin stops on its assert, and this stage sums on in one word
// and keeps what the sum wraps to.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer CellViscLo { int cell_visc_lo[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer CellViscHi { int cell_visc_hi[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer CellViscW { int cell_visc_w[]; };
layout(set = 0, binding = 4, std430) restrict buffer U { int u[]; };
layout(set = 0, binding = 5, std430) restrict buffer V { int v[]; };
layout(set = 0, binding = 6, std430) restrict buffer USrc { int u_src[]; };
layout(set = 0, binding = 7, std430) restrict buffer VSrc { int v_src[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 9, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86

// LiqViscosity.face_viscosity: the viscosity of the face between the
// cells of indices a and b, (V_a + V_b) / (W_a + W_b), 0 where the weight
// sum is 0.
int face_viscosity(int a, int b) {
    uint weight = uint(cell_visc_w[a]) + uint(cell_visc_w[b]);
    if (weight == 0u) {
        return 0;
    }
    int total_hi;
    uint total_lo;
    add64(cell_visc_hi[a], uint(cell_visc_lo[a]), cell_visc_hi[b], uint(cell_visc_lo[b]), total_hi, total_lo);
    return int(udiv64_32(uint(total_hi), total_lo, weight));
}

// LiqViscosity._laplacian's read of one neighbour: the face (nx, ny) of
// the copy of a lattice of cols by rows faces (u_src where u_lattice,
// else v_src), 0 for one off the lattice.
int copied(bool u_lattice, int nx, int ny, int cols, int rows) {
    if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) {
        return 0;
    }
    return u_lattice ? u_src[ny * cols + nx] : v_src[ny * cols + nx];
}

// LiqViscosity._laplacian: left + right + above + below - 4 * face at (x,
// y) of the copy of a lattice of cols by rows faces.
int laplacian(bool u_lattice, int x, int y, int cols, int rows) {
    return -4 * copied(u_lattice, x, y, cols, rows)
        + copied(u_lattice, x - 1, y, cols, rows) + copied(u_lattice, x + 1, y, cols, rows)
        + copied(u_lattice, x, y - 1, cols, rows) + copied(u_lattice, x, y + 1, cols, rows);
}

// LiqViscosity.run's gain of one face: div_oriented(visc * lap,
// VISC_RATE_DEN * FRAC_ONE).
int gain(int visc, int lap) {
    int hi;
    uint lo;
    mul64(visc, lap, hi, lo);
    return div_oriented64(hi, lo, k.visc_rate_den * FRAC_ONE);
}

// LiqViscosity.run
void main() {
    if (idle()) {
        return;
    }
    int x = int(gl_GlobalInvocationID.x);
    int y = int(gl_GlobalInvocationID.y);
    int w = k.width;
    int h = k.height;
    if (x > w || y > h) {
        return;
    }
    if (k.part == 0) {
        if (y < h) {
            int f = y * (w + 1) + x;
            u_src[f] = u[f];
        }
        if (x < w) {
            int f = y * w + x;
            v_src[f] = v[f];
        }
        return;
    }
    if (y < h && u_kept(x, y)) {
        int f = y * (w + 1) + x;
        u[f] = u_src[f] + gain(face_viscosity(y * w + x - 1, y * w + x), laplacian(true, x, y, w + 1, h));
    }
    if (x < w && v_kept(x, y)) {
        int f = y * w + x;
        v[f] = v_src[f] + gain(face_viscosity((y - 1) * w + x, y * w + x), laplacian(false, x, y, w, h + 1));
    }
}
