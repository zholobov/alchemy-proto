# Manual sandbox checklist, integer build (2026-11-02)

Run: `godot --path . src/cells/cells_sandbox.tscn` on `experiment/blocky-grid` at 3950619 or later.
Window 1280x720; the grid is the 768x576 area at the top left (96x72 cells of 8 px); the side column starts at x = 784.
Keys: B burner, H heat overlay, P pin, R reset, left drag sand, right drag steam, F2 game log, F3 perf monitor.

The list of 2026-10-18 was run on the float build up to item 6, where the FPS collapse stopped it. Items 7 to 17 were never reported, and the build has changed twice since (gas pooling, then integers), so every item is open. What changed since that list is marked **new**. Report anything that differs with the item number and, where useful, the inspector text of the cell.

## Look and layout

1. **Static scene.** Near-black background. Iron-grey walls: two-cell-thick sides from y = 96 px (row 12, the rim) straight down to row 39, then the oval bottom narrowing to row 70, the bottom row all wall. Above the rim the sides are open. Air is not drawn, so the interior looks like background. Failure: a wall gap, or colour where no sand or steam exists.
2. **FPS overlay** at the top left reads about 60 FPS with a small ms figure while nothing moves.
3. **Side column.** The inspector panel at y = 16. F3: the perf monitor at y = 200. F2: the game log at y = 420 with one cyan help line. Nothing overlaps or runs off the window.

## Physics

4. **Sand falls in steps.** One left click above the bowl paints a tan 3x3 blob (the tick fills each cell after pushing its air out, so the blob's neighbours get a little pressure). It drops 3 cells (24 px) per tick, about 240 px per second, and lands in about 2 seconds. Failure: sand hanging over empty cells, sand through a wall, sand vanishing.
5. **Piles slope.** Keep pouring in one spot: 45-degree sides, grains rolling to either side, no overhang; a pile against the side wall holds. Cells between a quarter and three quarters full draw in the darker tone; under a quarter they draw empty. **2026-11-02 finding, fixed:** the stream landing on the pile flashed into a 6-wide lattice of alternating empty rows and cycled between that and a packed column, because the diagonal phase of `powder_pass.gd` passed over a grain whose support had just rolled away; the grain now steps down in the same phase (`_roll_cell`, design 6.1 as amended), so a landed column stays packed and sheds one grain per side per substep. Failure now: an empty cell under a sand cell inside the standing stream.
6. **Paint fills room.** Paint sand into a pile: full cells do not change, only cells with room fill. No sand amount above 1.00 in the inspector.
7. **Steam rises, spreads and leaves.** **new numbers.** A right drag adds about 0.06 of a cell of steam per tick to each cell of the blob (0.6 per second), so a one-second drag makes a faint white puff, not a flood. It rises visibly faster than on the float build: a puff from the bowl's bottom should reach the rim within a few seconds, spread sideways as it goes, and fade at the top edge and at the open sides above the rim, where the sky takes it. Within about 10 to 20 seconds of stopping, no tint remains. Failure: steam sinking, a tint that never fades, tint inside walls.
8. **Steam under a pile** (**new**, gas pooling design). Pour a pile on the bowl's floor, then right-drag on the floor beside it so steam ends up under or inside the pile: the tint seeps out through the sand over a few seconds rather than appearing above it at once or staying trapped forever. Hover a cell inside the pile while this happens: `P` reads above 1.00 (a pocket under a pile holds pressure) and falls back toward 1.00 as the steam leaves.
9. **Burner.** Press B: the log says `burner on` and the heat starts on the next tick. H for the overlay: everything gets a blue wash (ambient). Over a few seconds the wall cells tracing the oval bottom shift through purple toward red; the flanks warm before the very bottom. **new:** the burner holds its cells at 800 absolute, so a hovered burner cell reads `T 800.0` once on. B again: `burner off`, the walls cool slowly toward blue. Expect the red to reach only the bottom wall and a thin layer above it in the first minute: iron spreads heat along the wall fast, into the air slowly.
10. **Convection.** Burner on, overlay off: steam painted near the bottom rises faster than on the cold vessel. Overlay on: a faint warm plume in the air column over the burner.
11. **Sand on the burner.** A pile on the bottom, B on, H on: the pile warms from below and the red climbs through it over a minute or two.

## Tools, sleep and performance

12. **Inspector hover.** **new format:** line 1 `cell (x, y)  open|wall|sky  chunk active|asleep`; line 2 `T 293.0  room 1.00  P 1.00` for still air (temperature is absolute now, 293 not 20); then one line per portion such as `  Air 1.00 gas`. A wall reads `wall material Iron Ingot` with `room 0.00`. Cells above the rim on the grid edge read `sky`.
13. **Pin.** P over a cell: the panel stops following the pointer; P again: it follows.
14. **Chunk sleep.** **new windows.** A quiet area reads `chunk asleep`; pour nearby: `chunk active` while anything moves. A pile's chunk is asleep 2 ticks after it stops; a steam puff's chunks about 3 ticks after the last tint leaves. With the burner on, the chunks along the warm walls stay active while heat still flows, which is expected. Failure: `tick total` staying high with nothing moving and the burner off.
15. **Perf monitor (F3).** **new numbers.** Lines `tick heat`, `tick powder`, `tick gas`, `tick total`, `render`. Idle (everything asleep, burner off): `tick total` about 0.5 ms, where the float build showed 5. Right after R: one build tick of about 45 ms. While a big pour falls: expect `tick gas` of 10 to 15 ms and `tick total` under about 50 ms; a dense steam cloud is the expensive case, up to about 45 ms of gas at its first tick. Note three numbers for me: idle total, total while a large pile falls, total while a big steam cloud rises. The FPS may dip for the frame that runs a heavy tick; the 5 FPS collapse of the float build should be gone.
16. **Game log (F2).** Only the cyan help line, yellow `burner on` / `burner off` / `reset`. Any orange line is a bug: `portion overflows`, `spawn requests`, or `input events for a tick already run`.
17. **Reset (R).** The vessel empties, the burner turns off, the log says `reset`. A pinned cell stays pinned by design; the panel shows the new empty world.
18. **Edges.** Sand painted in the open sky beside the vessel above the rim falls and rests on the wall top at row 12 instead of vanishing; sand painted inside the sky over the bowl falls in. Painting outside the grid or on the side column does nothing.
