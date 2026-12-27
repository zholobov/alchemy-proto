#[compute]
#version 450

// liq_extrapolate: stage 10 of the substep (liquids design 2026-11-02, 6.1
// stage 10, 6.2; bounds B1 and B5), the transcription of LiqExtrapolate
// (src/liquids/twin/stage_extrapolate.gd), bit-equal to it: the face field
// extrapolated into the air beside the fluid, twice, so that the viscosity
// of stage 11 sees a field a face or two past the last TYPE_FLUID cell
// (stage 12 zeroes these faces again before the particles sample). One
// dispatch is one pass of LiqExtrapolate._pass over both lattices, the
// pass the push block's `part` (0 the first, 1 the second: the twin's
// PASSES is 2). A face is a candidate when stage 4 does not keep it and it
// has no wall side (both its cells TYPE_AIR); in a pass, a candidate that
// was not valid when the pass began and has n >= 1 neighbour faces of its
// own lattice that were (left, right, above, below; one off the lattice is
// ignored) takes the oriented mean of those n (B5), and is valid from the
// next pass on. Valid when the first pass begins is "stage 4 kept it".
//
// The twin keeps the two masks as arrays and copies the faces and the
// validity at each pass's start. Both masks are functions of the types
// alone, and the stage has no scratch for them, so they are recomputed
// here: a face was valid when the second pass began if stage 4 kept it or
// if the first pass filled it, and the first pass fills exactly the
// candidates that have a kept neighbour in their lattice (was_valid). No
// copy of the faces is needed either: a pass writes only faces that were
// not valid when it began and reads only faces that were, so no invocation
// reads a face another writes.
//
// One invocation per node (x, y), x from 0 to width and y from 0 to
// height: it owns the u face u_index(x, y) where y < height and the v face
// v_index(x, y) where x < width. Order-free (exact S1, P3) by the two sets
// above: the faces written in a pass and the faces read in it are disjoint,
// each face written by its own invocation alone, and the types are not
// written by this dispatch.
//
// The roads (B1): the sum of up to four signed words goes in two words
// (add64, each word sign-extended) and is divided by orientation by its
// count, 1 to 4 (div_oriented64); the mean of words fits a word.
//
// A substep the solver sleeps through runs no stage (design 6.4): every
// invocation returns first when idle() holds (liquid_grid.glslinc), before
// it reads or writes a word of the state.

layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Type { int type[]; };
layout(set = 0, binding = 1, std430) restrict buffer U { int u[]; };
layout(set = 0, binding = 2, std430) restrict buffer V { int v[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Scalars {
    int live; int flag; int spigot_amount; int spigot_energy;
    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;
    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;
} sc;
layout(set = 0, binding = 4, std430) restrict readonly buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc e98ede74040ed6c3d97666578acc8672
#define LIQUID_GRID_TYPE
#define LIQUID_GRID_DRIVER
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc e3e230612a0b823dd402c30c37ef8f86

// LiqExtrapolate.candidate: whether a face between cells of types a and b
// is one the passes may fill, not kept by stage 4 and with no wall side.
bool candidate(int a, int b) {
    return !kept(a, b) && a != TYPE_WALL && b != TYPE_WALL;
}

// LiqExtrapolate.run's u_valid and v_valid as it builds them: whether
// stage 4 keeps the face (x, y) of a lattice, the u faces' where u_lattice
// (the face between the cells (x - 1, y) and (x, y)), else the v faces'
// (between (x, y - 1) and (x, y)).
bool face_kept(bool u_lattice, int x, int y) {
    return u_lattice ? u_kept(x, y) : v_kept(x, y);
}

// LiqExtrapolate.run's u_candidate and v_candidate: whether the face (x,
// y) of a lattice is a candidate.
bool face_candidate(bool u_lattice, int x, int y) {
    int first = u_lattice ? side_type(x - 1, y) : side_type(x, y - 1);
    return candidate(first, side_type(x, y));
}

// Whether the face (x, y) lies in a lattice of cols by rows faces and
// stage 4 keeps it: a neighbour off the lattice is ignored.
bool kept_in(bool u_lattice, int x, int y, int cols, int rows) {
    if (x < 0 || y < 0 || x >= cols || y >= rows) {
        return false;
    }
    return face_kept(u_lattice, x, y);
}

// LiqExtrapolate._pass's was_valid for the face (x, y) of a lattice of
// cols by rows faces: its validity when the pass k.part began. Stage 4 kept
// it; or, when the second pass begins, the first filled it: a candidate
// with a kept neighbour in the lattice.
bool was_valid(bool u_lattice, int x, int y, int cols, int rows) {
    if (face_kept(u_lattice, x, y)) {
        return true;
    }
    if (k.part == 0 || !face_candidate(u_lattice, x, y)) {
        return false;
    }
    return kept_in(u_lattice, x - 1, y, cols, rows) || kept_in(u_lattice, x + 1, y, cols, rows)
        || kept_in(u_lattice, x, y - 1, cols, rows) || kept_in(u_lattice, x, y + 1, cols, rows);
}

// LiqExtrapolate._pass for one neighbour (nx, ny) of a candidate: when it
// lies in the lattice and was valid, its value joins the two-word sum and
// the count.
void take(bool u_lattice, int nx, int ny, int cols, int rows, inout int total_hi, inout uint total_lo, inout int n) {
    if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) {
        return;
    }
    if (!was_valid(u_lattice, nx, ny, cols, rows)) {
        return;
    }
    int value = u_lattice ? u[ny * cols + nx] : v[ny * cols + nx];
    int sum_hi;
    uint sum_lo;
    add64(total_hi, total_lo, (value < 0) ? -1 : 0, uint(value), sum_hi, sum_lo);
    total_hi = sum_hi;
    total_lo = sum_lo;
    n += 1;
}

// LiqExtrapolate._pass for the face (x, y) of a lattice of cols by rows
// faces: a candidate that was not valid and has a valid neighbour takes the
// oriented mean of its valid neighbours (left, right, above, below: the
// sum is exact, so the order is free).
void extrapolate(bool u_lattice, int x, int y, int cols, int rows) {
    if (!face_candidate(u_lattice, x, y) || was_valid(u_lattice, x, y, cols, rows)) {
        return;
    }
    int total_hi = 0;
    uint total_lo = 0u;
    int n = 0;
    take(u_lattice, x - 1, y, cols, rows, total_hi, total_lo, n);
    take(u_lattice, x + 1, y, cols, rows, total_hi, total_lo, n);
    take(u_lattice, x, y - 1, cols, rows, total_hi, total_lo, n);
    take(u_lattice, x, y + 1, cols, rows, total_hi, total_lo, n);
    if (n == 0) {
        return;
    }
    int mean = div_oriented64(total_hi, total_lo, n);
    if (u_lattice) {
        u[y * cols + x] = mean;
    } else {
        v[y * cols + x] = mean;
    }
}

// LiqExtrapolate.run: one pass over the u lattice (width + 1 by height)
// and over the v lattice (width by height + 1)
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
    if (y < h) {
        extrapolate(true, x, y, w + 1, h);
    }
    if (x < w) {
        extrapolate(false, x, y, w, h + 1);
    }
}
