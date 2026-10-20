#[compute]
#version 450

// exact_arith probe 3(c)(d): one diffusion tick of probe 1's variant B in
// int32 on the 96x72 grid: flux = (snapshot[nb] - snapshot[cell]) / 5 over
// the in-bounds 4-neighbours, applied to a second buffer (ping-pong).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Snap { int snap[]; };
layout(set = 0, binding = 1, std430) restrict writeonly buffer Res { int res[]; };

const int W = 96;
const int H = 72;
const int N = W * H;
const int DIVISOR = 5;

void main() {
    int i = int(gl_GlobalInvocationID.x);
    if (i >= N) {
        return;
    }
    int x = i % W;
    int y = i / W;
    int c = snap[i];
    int acc = 0;
    if (x > 0) {
        acc += (snap[i - 1] - c) / DIVISOR;
    }
    if (x < W - 1) {
        acc += (snap[i + 1] - c) / DIVISOR;
    }
    if (y > 0) {
        acc += (snap[i - W] - c) / DIVISOR;
    }
    if (y < H - 1) {
        acc += (snap[i + W] - c) / DIVISOR;
    }
    res[i] = c + acc;
}
