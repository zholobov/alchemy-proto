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

## Liquids (2026-11)

Run: `godot --path . src/cells/cells_sandbox.tscn` on `feature/liquids` at the commit `feat(sandbox): spigot, liquid layer and inspector lines` or later, on a machine with a GPU (Metal on this Mac). The liquid solver runs on the GPU; on a machine without one the log says `no GPU: liquids off` and everything below is absent.

19. **Keys.** The cyan help line names them all: B burner, H heat, P pin, R reset, W spigot (aimed with the mouse), M next liquid, L held with the left drag paints the chosen liquid, left drag alone sand, right drag steam, F2 log, F3 perf. Under it a cyan `display refresh rate ... Hz` line and a yellow `liquid: Water`. M steps the liquid in id order, Water, Hot Water, Mercury, Oil, Acid, then Water again, and the log names each (`liquid: Mercury`). The choice serves both the spigot and the L paint.
20. **Spigot on and off.** W: `spigot on`. A stream leaves the rim's centre, cell (48, 12), toward the pointer at four cells a tick, a cell of liquid a tick. Moving the pointer swings the stream. W again: `spigot off` and the stream stops at once. Pressing M while it pours changes the liquid from the next tick.
21. **The pour calming.** Pour water for a few seconds, then switch the spigot off: the pool should slosh, then calm, and its chunks should go to `chunk asleep` in the inspector. `tick total` should drop back toward the idle figure.
22. **Water on mercury.** M to Mercury. Pour, or hold L and left-drag on the bowl's floor, to lay a layer of mercury (silver-grey). M to Water (three presses from Mercury), then pour water onto it. The water should stay on top of the mercury. Hover the interface: the portions read `Mercury ... liquid` below and `Water ... liquid` above.
23. **Steam bubbled under a pool.** Right-drag steam on the floor under a standing water pool. The bubbles should rise through the water and leave as gas at the surface, where the gas tint fades as in item 7.
24. **A sand pile washed by a stream.** Pour a sand pile on the floor, then aim the water stream at it. The stream should flow around and over the pile and wash grains away (erosion), and the pile should not stand in the air.
25. **The inspector's liquid lines.** Hover a cell holding liquid. Under the portions: `liquid v (vx, vy) particles n`, the cell's velocity in raw quanta (65_536 is a cell a tick) and its particle count. Under that, `live n`, the solver's particle count. When the particle pool nears its bound it reads `live n  waiting m`, with m the spawn entries waiting for room. A dry cell shows neither line.
26. **Perf lines (F3).** Beside `tick heat`, `tick powder`, `tick gas`, `tick total` and `render`, three new lines: `tick bridge` (the readback, the build and the apply, ms), `tick handoffs` (ms) and `solver frame` (the frame's call that submits two substeps to the GPU, ms). Note for me `tick total` and `tick bridge` while a pour falls, and again at rest.
27. **The log while liquid moves (F2).** An orange line that repeats tick after tick is shown once, then at most once every five seconds. If a line `tick N did not run: ...` appears, it is followed once by `liquids stopped: press R to reset`: the world then stands still until R. Report that line's text in full; it should not happen.

**Known and not yet mended: expect these.**
- Poured pools of two liquids do not come to rest.
- A layered pool rests when painted in place.
- Liquid can be thrown at the speed cap when a bubble becomes a mixed cell's medium.
- A fast stream loses water over the rim.
- While liquid moves a tick takes about 107 ms, so the picture runs at roughly nine frames a second and in slow motion, and it is smooth again at rest (the build's first driven run measured 83 ms in one tick, of which the gas pass took 50).
- Liquid is drawn at the tick's rate, so it moves in steps of a tenth of a second.
- A spigot aimed slowly is cut by its own tail in the nozzle's cell.
- Liquids are unproven on Windows and Linux graphics cards.
- A cell holding under a sixteenth of a cell of liquid draws nothing, and a cell under three quarters draws in the darker tone, so the thinnest spray can look broken. The inspector still lists the liquid in those cells.
- A cell whose largest share is a bubble draws in the gas's colour (steam's for a steam bubble), not the liquid's.
- Liquid in a cell that also holds settled powder draws as the powder, so water soaking a sand pile is hidden by the sand.
