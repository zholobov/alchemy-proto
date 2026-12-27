#!/usr/bin/env python3
"""Task 12 reviewer, risk 6: the Task 8 reviewer's row.py with its takes counted per substep per phase,
to test whether the twin's one-substep difference is the phase alignment: the twin's phase 0 pairs
grid x even, and the row's cell 0 sits at grid x 1, so the twin's phase 0 is the model's phase 1.
Prediction: twin substeps with a take = model's + 1 exactly when the model's last active substep
took in its phase 1. Imports the Task 8 reviewer's impl_model.py and replay.py unchanged."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', 'task-8-logs', 'reviewer'))
import impl_model as M
import replay as R
F = 1 << 20
SUB = {'m': (8, 221_184, 157_286), 'w': (4, 16_384, 314_572), 's': (2, 40_960, 0)}

def run(n, step, grain, order, max_substeps=200000):
    ps = []; idx = 0; g = {}
    for x in range(n):
        m = 500_000 + step * x
        rows = [('m', m), ('w', F - m - (grain if x == 0 else 0))] + ([('s', grain)] if x == 0 else [])
        for sub, amount in rows:
            p = M.P(idx, 0, amount, SUB[sub][1], sub, SUB[sub][2]); g[idx] = x; ps.append(p); idx += 1
    per = []; sub = 0; total = 0
    while sub < max_substeps:
        sub += 1; row = []
        for phase in order:
            took_phase = 0
            for x in range(phase, n - 1, 2):
                mine = [p for p in ps if g[p.idx] in (x, x + 1)]
                for p in mine: p.cell = g[p.idx] - x
                pr = M.Pair(mine, False)
                for _ in range(M.CAP):
                    best, _g = M.choose(pr)
                    if best.kind == 'NONE': break
                    M.apply(pr, best); took_phase += 1
                for p in mine: g[p.idx] = x + p.cell
            row.append(took_phase)
        total += sum(row)
        if sum(row) == 0: break
        per.append(row)
    return per, total

if __name__ == '__main__':
    for n, step, grain in [(8, 2000, 50), (8, 2000, 313), (8, 2000, 7), (8, 2000, 1), (16, 2000, 1), (33, 2040, 1), (16, 2000, 50), (33, 2040, 50)]:
        if n >= 16 and grain == 1 and len(sys.argv) < 2 and n == 16: pass
        model, t1 = run(n, step, grain, (0, 1))
        twin, t2 = run(n, step, grain, (1, 0))
        print(f'n {n} step {step} grain {grain}: model order (0,1): {len(model)} substeps with a take, {t1} takes; last {model[-1] if model else None}; '
              f'twin order (1,0): {len(twin)} substeps, {t2} takes; first {twin[0] if twin else None} last {twin[-1] if twin else None}')
