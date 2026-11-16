#[compute]
#version 450

// liq_seal: the stamp of a plain read (liquids design 2026-11-02, sections
// 8 and 13; ruling R154 of 2026-11-15, the safety item's part 2, fix round
// 1). No stage of the twin's: the frame's own step (LiquidGpuFrame, the
// seal). A read of the device is believed by a word chosen for it, which
// the device can only hand back by doing the read. For the readback's read
// that word is stamped by the build's last stage (liq_merge_escaped); for
// every other read it is stamped here, into the seal's word of the buffer
// about to be read: one dispatch, recorded behind whatever is out and in
// front of the read. Until the ruling the CPU wrote the word, and a write
// is staged: staged behind a wait that gave up, it lay on the bytes of a
// write the device had yet to take.
//
// The buffer bound is the one being read, whichever it is: the frame keeps
// a uniform set a buffer for this file (LiquidGpuFrame._seal_set), each
// binding that buffer where the file declares `driver`, the name the
// loader reads its one binding by (LiquidDispatchPlan.seal_row is the
// dispatch). The push block's `live` carries the place of the buffer's
// seal (LiquidGpuFrame.PUSH_SEAL_AT_WORD: the word behind the buffer's
// row, and the header's word 9 of the readback buffer) and `substep` the
// word chosen (PUSH_NONCE_WORD).
//
// One invocation and one store: the file's local size is 1 and its
// dispatch is one group (ruling R113). It asks neither idle() nor sleeps()
// nor the fault: a read is stamped whatever the driver holds. Nothing is
// read from the buffer, so nothing read before the store can be used
// after it (ruling R131).

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Driver { int driver[]; };

#include "liquid_math.glslinc"
// include-hash liquid_math.glslinc 419d95e2795ff7615a136e2e45e03ba8
#include "liquid_grid.glslinc"
// include-hash liquid_grid.glslinc 1064bc475722aabbe2cef586e52a6d65

void main() {
    driver[k.live] = k.substep;
}
