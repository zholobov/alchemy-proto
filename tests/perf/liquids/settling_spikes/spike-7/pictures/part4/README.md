# Pictures of spike 7 part 4 (tools/pictures.py, from the course lines alone)

The columns are log folders: `BR0` the tree, `BFX` FX, `BLV` the candidate LV (FX with `liqfall`, `lone`, `loudway`; in one liquid FX with `lone`), `BLS` the candidate with `seatshare`.

- `sheet_bowl_32_72.png`, `anim_bowl_32_72.gif`: the deep narrow bowl of item 2a (`w:bowl:32:72`: water poured over the middle until tick 56). The sheet: the tree, FX, LV, LV with `seatshare`; the animation: the tree, LV, LV with `seatshare`.
- `sheet_film_R0_FX_LV.png`: the laid film of item 2c (`b:film:64:2:12:3`: three eighths of a cell along 12 columns at each wall of a pool 64 wide), the tree, FX, LV: the strip that `lone` closes.

The full-width vessel's sheets and animations are the controller's: `logs/controller/vessel/sheet_vessel.png`, `sheet_vessel_lone.png`, `anim_vessel.gif`, `anim_vessel_lone.gif`.
- `sheet_rise_oil.png`: the lone cell of oil under water of item 4 (`b:rise:Oil` with the tick boundary), the tree (`R0b`), LV (`LVb`), LV with `rounds4` (`LWb`): from tick 7 no cell is drawn as oil under any of the three (the cell's oil is the lesser part of every cell that holds it), which is why the row is a price and not a drawn difference.
- `sheet_dam_oil.png`: the oil dam with the tick boundary (`b:dam:Oil`), the tree (`R0bb`), LV (`LVb`), LV with `seatshare` (`LXb`).
- `sheet_vessel_seatshare.png`: the full-width vessel in this part's runner (`w:bowl:96:72`, the stop at tick 184): FX (`BFX`, which stops 40 ticks after the pour's stop: later rows show its last state, marked) and LV with `seatshare` (`VLS`, to its end at tick 323).
