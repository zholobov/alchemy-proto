# usage: python3 summarize.py <log>... : one markdown row per log, then details.
import sys, re
FR = 1 << 20
def e(q): return '%.2f' % (q * 8.0 / FR)
rows = []
details = []
for f in sys.argv[1:]:
    t = open(f).read()
    name = f.split('/')[-1][:-4]
    end = re.search(r'^END first_sleep (-?\d+) last_wake (-?\d+) ran_to (\d+) live (\d+) amount (\d+) \(start (\d+), (\w+)\) hash (-?\d+)', t, re.M)
    ex = re.search(r'^exit (\d+)', t, re.M)
    errs = t.count('SCRIPT ERROR')
    if not end:
        rows.append('| %s | (no END line; exit %s, script errors %d) |' % (name, ex.group(1) if ex else '?', errs)); continue
    fs, lw, ran, live, a1, a0, eq, h = end.groups()
    sleep = fs if int(fs) >= 0 else 'awake at %s' % ran
    out = {}
    for y in ('3', '4'):
        m = re.search(r'^ROW %s \(x:q/eighths/count\) (.*)$' % y, t, re.M)
        cells = [tuple(int(v) if i != 2 else v for i, v in enumerate(re.split('[:/]', c))) for c in m.group(1).split()]
        q = [c[1] for c in cells]; n = [c[3] for c in cells]
        front = max([i + 1 for i, v in enumerate(q) if v > 0] or [0])
        film = q[:front]
        steps = [abs(film[i] - film[i - 1]) for i in range(1, len(film))]
        st = max(steps) if steps else 0
        at = steps.index(st) + 1 if steps else 0
        out[y] = dict(front=front, w=len(q), lo=min(film) if film else 0, hi=max(film) if film else 0, step=st, at=at, frontq=q[front - 1] if front else 0,
                      frontn=n[front - 1] if front else 0, q=q, n=n)
    lg = re.search(r'^LARGEST particle (\d+) q at (\S+ \S+) \| over SIZE_MAX_Q \(\d+\): (\d+)', t, re.M)
    win = re.search(r'^WINDOW substeps (\d+) from substep (\d+) \| reps (\d+) \| first (.*?) \| periods (.*)$', t, re.M)
    st = re.search(r'^WINDOW stores: substeps with a store (\d+) \| particles storing a substep \(count: substeps\) (.*?) \| cells \(substeps with a store there\) (.*)$', t, re.M)
    nz = re.findall(r'^T (\d+) hash \S+ live \d+ amount \d+ nonzero (\d+)', t, re.M)
    r3 = out['3']; r4 = out['4']
    rows.append('| %s | %s | %s | %s | %s %s | col %d of %d (front cell %s e, %d particle%s) | %s to %s e | %d q (%s e) at %d\u2013%d | %s |' % (
        name, sleep, h, live, a1, 'equal' if eq == 'equal' else 'DIFFERENT from %s' % a0, r3['front'], r3['w'], e(r3['frontq']), r3['frontn'],
        '' if r3['frontn'] == 1 else 's', e(r3['lo']), e(r3['hi']), r3['step'], e(r3['step']), r3['at'], r3['at'] + 1,
        '%s q (%s)' % (lg.group(1), lg.group(2)) + ('; %s over SIZE_MAX_Q' % lg.group(3))))
    d = ['### %s' % name, '- exit %s, script errors %d; ran to tick %s; first tick asleep %s; last wake after the first sleep %s' % (ex.group(1) if ex else '?', errs, ran, fs, lw),
         '- nonzero velocities at the printed ticks: ' + ', '.join('%s:%s' % p for p in nz),
         '- row 3 by column (eighths): ' + ' '.join(e(v) for v in r3['q']),
         '- row 3 particle counts: ' + ' '.join(str(v) for v in r3['n']),
         '- floor row 4 by column (eighths): ' + ' '.join(e(v) for v in r4['q']) + '; least %s e, largest step %d q at %d\u2013%d' % (e(min(r4['q'])), r4['step'], r4['at'], r4['at'] + 1)]
    if win:
        d.append('- window (last ticks of the run, from substep %s, %s substeps): repeats %s, first %s, periods %s' % (win.group(2), win.group(1), win.group(3), win.group(4), win.group(5)))
    if st:
        d.append('- window stores: substeps with a particle store %s; particles storing a substep {count: substeps} %s; cells the storing particles ended in {cell: substeps} %s' % st.groups())
    b = re.search(r'^BOUNDARY (.*)$', t, re.M)
    if b: d.append('- boundary: ' + b.group(1))
    details.append('\n'.join(d))
print('| run | first tick asleep | end hash | live | total amount (q) | film front (row 3) | film fill range | largest step between film neighbours | largest particle |')
print('|---|---|---|---|---|---|---|---|---|')
print('\n'.join(rows))
print()
print('\n\n'.join(details))
