# How many storage buffers one compute stage may bind (2026-12-22)

A scratch measurement by the controller before Task 16b of the settling plan's Phase C
(`docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md`): amendment 1's laws
bring `liq_normalise.glsl` to 29 storage buffers in set 0, and the most any stage of the
liquid solver bound before was 24 (`liq_p2g.glsl`). The question: does this machine take a
stage of 29 on both drivers.

## What was run

A project of its own, outside the repository, so nothing here is imported or scanned by the
game's project: `project.godot.txt` and `bind_probe.gd.txt` are its two files (kept under a
`.txt` name so they stay records). The probe makes a local rendering device, as
`LiquidGpuFrame` does, and for each N of 24, 27, 29, 30, 31 and 32 compiles a compute stage
with N storage buffers in set 0 beside a push block of 32 words (128 bytes, the solver's
size), binds one uniform set, dispatches one group, and reads every buffer back: buffer i
must hold the push block's last word plus i + 1. It never asks for more than a limit the
device states (a limit read as -1 is the unsigned word's end: none stated).

    godot --path <scratch> --script bind_probe.gd < /dev/null                      # Metal
    godot --path <scratch> --rendering-driver vulkan --script bind_probe.gd < /dev/null

No debugger. Godot 4.8.stable.official.6b1d9928d, Apple M5 Max.

## What it showed

| driver | the device's stated limit of storage buffers a set | N = 24 | 27 | 29 | 30 | 31 | 32 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Metal 4.0 (22:09:10 to 22:09:11, status 0) | none stated (-1) | ok | ok | ok | ok | ok | ok |
| Vulkan 1.2.357 (22:09:14 to 22:09:15, status 0) | 155 | ok | ok | ok | ok | ok | ok |

"ok": the stage compiled, the set and the pipeline were made, and every one of the N buffers
held its word after the dispatch. `metal.log` and `vulkan.log` are the two runs' whole
output. Neither holds an error line. So a stage of 29 buffers is inside what both drivers
take here; nothing above 32 was tried.

To run it again: copy the two `.txt` files into an empty directory under their names without
`.txt` and run the two commands above.
