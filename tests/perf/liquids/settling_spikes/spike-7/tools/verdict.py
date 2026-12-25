#!/usr/bin/env python3
"""Spike 7: the comparison of two arms from their logs alone.

usage: verdict.py <logs of arm A (the reference, R0)> <logs of arm B (the candidate)>
                  [--yard <logs of the yardstick arm, A run with SPK_SHIFT=1>]
                  [--json <file>] [--only <scene,...>]

Reads the spk_course.gd lines (CRSH, CRS, CRSW, CRSE, CRSR) of every .log file
of each directory, a scene by its name. Prints markdown: A (the end state), B
(stillness), C (times), D (the course against the yardstick), E (the physical
scenes), then the verdict lines and the section-1 counts. Every rule is in the
function that applies it; the report's section 2 quotes them.
"""
import sys, os, glob, json, collections

ONE = 1 << 20          # FRAC_ONE, a cell of liquid in q
DRAW_Q = ONE // 16
POS_CELL = 65536 >> 8  # the course's position sums are amount * (pos >> 8)
# The liquids by their palette colour (the registry's and the test props'
# colours agree for water and mercury): name, density, viscosity (ppm / 1e6).
LIQ = {'3380e6': ('Water', 1.0, 0.30), 'c7ccd9': ('Mercury', 13.5, 0.15), '66e633': ('Acid', 1.4, 0.40),
       '4d400d': ('Oil', 0.8, 0.70), '8c4d99': ('Hot water', 0.95, 0.25)}
LATER = 10             # C: an arm is later when behind by more than 10 ticks
QUIET = 10             # B: quiet from the first tick after the stop that starts 10 ticks with no drawn change
GRACE = 20             # B: drawn changes later than 20 ticks after the quiet are flicker
CHURN = 10             # B: a cell A, B, A within 10 ticks is a churn
SPREAD_TOL = ONE // 64 # A: a spread worse by more than 1/64 cell counts as worse in q


def rle_decode(text):
    out = []
    for run in text.split(','):
        v, n = run.split('*')
        out.extend([int(v)] * int(n))
    return out


class Scene:
    def __init__(self, name):
        self.name = name
        self.w = self.h = 0
        self.pal = {}
        self.ticks = []      # dicts
        self.walls = None
        self.end_cells = {}
        self.end_subs = {}
        self.res = {}


def parse_dir(d):
    scenes = {}
    for f in sorted(glob.glob(os.path.join(d, '*.log'))):
        cur = {}
        for line in open(f, errors='replace'):
            line = line.rstrip('\n')
            if not line.startswith('CRS'):
                continue
            tag, _, rest = line.partition(' ')
            parts = rest.split(' | ')
            name = parts[0]
            if tag == 'CRSH':
                key = name
                k = 2
                while key in scenes:
                    key = '%s#%d' % (name, k)
                    k += 1
                sc = Scene(key)
                scenes[key] = sc
                cur[name] = sc
                sc.w = int(parts[1].split()[1])
                sc.h = int(parts[2].split()[1])
                for item in parts[3].split()[1:]:
                    i, full, part = item.split(':')
                    sc.pal[int(i)] = (full, part)
                continue
            sc = cur.get(name)
            if sc is None:
                continue
            if tag == 'CRS':
                fields = {}
                for p in parts[1:]:
                    k, _, v = p.partition(' ')
                    fields[k] = v
                subs = {}
                for item in fields['subs'].split():
                    s_, a, x, y = item.split(':')
                    subs[int(s_)] = (int(a), int(x), int(y))
                px, py = fields['mom'].split(',')
                sc.ticks.append({'t': int(fields['t']), 'live': int(fields['live']), 'unsorted': int(fields['unsorted']),
                                 'spread': int(fields['spread']), 'over': int(fields['over']), 'holes': int(fields['holes']),
                                 'nonzero': int(fields['nonzero']), 'px': int(px), 'py': int(py), 'subs': subs,
                                 'g': rle_decode(fields['g'])})
            elif tag == 'CRSW':
                sc.walls = rle_decode(parts[1])
            elif tag == 'CRSE':
                cells = parts[1].split()[1:]
                for item in cells:
                    i, fl, n = item.split(':')
                    sc.end_cells[int(i)] = (int(fl), int(n))
                for item in parts[2].split()[1:]:
                    s_, a = item.split(':')
                    sc.end_subs[int(s_)] = int(a)
            elif tag == 'CRSR':
                for p in parts[1:]:
                    k, _, v = p.partition(' ')
                    sc.res[k] = int(v)
    return {k: v for k, v in scenes.items() if v.ticks}


# ---------------------------------------------------------------- helpers

def liquid_of(sc, sub):
    full = sc.pal.get(sub, ('?', '?'))[0]
    return LIQ.get(full, ('sub%d' % sub, None, None))


def density(sc, sub):
    d = liquid_of(sc, sub)[1]
    return d if d is not None else 0.0


def solid(sc, idx):
    return sc.walls is not None and sc.walls[idx] != 0


def neighbours4(sc, idx):
    x, y = idx % sc.w, idx // sc.w
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < sc.w and 0 <= ny < sc.h:
            yield ny * sc.w + nx


def components(sc, g):
    seen = {}
    comps = []
    for i, c in enumerate(g):
        if c == 0 or i in seen:
            continue
        stack = [i]
        seen[i] = len(comps)
        comp = []
        while stack:
            j = stack.pop()
            comp.append(j)
            for n in neighbours4(sc, j):
                if g[n] != 0 and n not in seen:
                    seen[n] = len(comps)
                    stack.append(n)
        comps.append(comp)
    return comps


def floating(sc, g):
    """A drawn cell with an open cell (not wall, not powder or body, not drawn) directly under it."""
    out = []
    for i, c in enumerate(g):
        if c == 0:
            continue
        b = i + sc.w
        if b >= len(g):
            continue
        if g[b] == 0 and not solid(sc, b):
            out.append(i)
    return out


def order_faults(sc, g):
    """A drawn cell over a drawn cell in its column whose dominant is lighter (by the data's density)."""
    n = 0
    for i, c in enumerate(g):
        b = i + sc.w
        if c == 0 or b >= len(g) or g[b] == 0:
            continue
        if density(sc, c // 2) > density(sc, g[b] // 2):
            n += 1
    return n


def speckle(sc, g):
    """A drawn cell with two or more drawn neighbours (4), every one of another dominant."""
    n = 0
    for i, c in enumerate(g):
        if c == 0:
            continue
        nb = [g[j] for j in neighbours4(sc, i) if g[j] != 0]
        if len(nb) >= 2 and all(v // 2 != c // 2 for v in nb):
            n += 1
    return n


def surface(sc, g, comp):
    """The main pool's surface: each column's top cell of the component. Returns
    (mottle: a top cell whose tone differs from both neighbours' top cells, both on its row;
     steps: neighbouring columns whose top rows differ)."""
    top = {}
    for i in comp:
        x, y = i % sc.w, i // sc.w
        if x not in top or y < top[x]:
            top[x] = y
    mottle = steps = 0
    for x, y in top.items():
        if x + 1 in top and top[x + 1] != y:
            steps += 1
        if x - 1 in top and x + 1 in top and top[x - 1] == y and top[x + 1] == y:
            t = g[y * sc.w + x] % 2
            if g[y * sc.w + x - 1] % 2 != t and g[y * sc.w + x + 1] % 2 != t:
                mottle += 1
    return mottle, steps


def end_state(sc):
    """A: the checks at the run's last tick (each arm at its rest + SPK_PAST, or its run's end)."""
    last = sc.ticks[-1]
    g = last['g']
    comps = components(sc, g)
    main = max(comps, key=len) if comps else []
    stranded = [i for comp in comps if len(comp) < 4 for i in comp]
    stranded_q = sum(sc.end_cells.get(i, (0, 0))[0] for i in stranded)
    beads = 0
    for i, (fl, n) in sc.end_cells.items():
        if n < 2:
            continue
        x = i % sc.w
        for j in (i - 1, i + 1):
            if 0 <= j < len(g) and abs(j % sc.w - x) == 1 and g[j] == 0 and not solid(sc, j):
                beads += 1
                break
    mottle, steps = surface(sc, g, main)
    amount = sum(a for a, _, _ in last['subs'].values())
    drawn = sum(1 for c in g if c)
    books = sc.res.get('books', -1)
    return {'books': books, 'order': order_faults(sc, g), 'unsorted_q': last['unsorted'], 'floating': len(floating(sc, g)),
            'spread_q': last['spread'], 'mottle': mottle, 'steps': steps, 'over': last['over'], 'holes': last['holes'],
            'drawn': drawn, 'amount_cells': round(amount / ONE, 2), 'drawn_less_amount': round(drawn - amount / ONE, 2),
            'stranded': len(stranded), 'stranded_q': stranded_q, 'beads': beads, 'speckle': speckle(sc, g), 'pools': len(comps)}


def changes(sc):
    out = [0]
    for a, b in zip(sc.ticks, sc.ticks[1:]):
        out.append(sum(1 for x, y in zip(a['g'], b['g']) if x != y))
    return out


def stop_of(sc):
    s = sc.res.get('stop', 0)
    return s if s >= 0 else 0


def stillness(sc):
    """B: quiet from the first tick at or after the stop that starts QUIET ticks without a drawn change;
    flicker = the drawn changes later than GRACE ticks after it; churn = a cell going A, B, A within CHURN ticks
    (counted among the flicker and, apart, anywhere after the stop)."""
    ch = changes(sc)
    ts = [t['t'] for t in sc.ticks]
    stop = stop_of(sc)
    quiet = None
    for k in range(len(ch)):
        if ts[k] < stop:
            continue
        if k + QUIET <= len(ch) and all(c == 0 for c in ch[k:k + QUIET]):
            quiet = ts[k]
            break
    last_change = max([ts[k] for k in range(len(ch)) if ch[k] > 0], default=0)
    still = max(stop, last_change)
    flick = sum(ch[k] for k in range(len(ch)) if quiet is not None and ts[k] > quiet + GRACE)
    churn_late = churn_all = 0
    w = len(sc.ticks[0]['g'])
    for i in range(w):
        hist = []
        prev = sc.ticks[0]['g'][i]
        for k in range(1, len(sc.ticks)):
            v = sc.ticks[k]['g'][i]
            if v != prev:
                hist.append((ts[k], prev, v))
                prev = v
        for (t1, a, b), (t2, b2, a2) in zip(hist, hist[1:]):
            if a2 == a and b2 == b and t2 - t1 <= CHURN and t1 > stop:
                churn_all += 1
                if quiet is not None and t1 > quiet + GRACE:
                    churn_late += 1
    return {'quiet_from': quiet, 'still_from': still, 'flicker': flick, 'churn_late': churn_late, 'churn_after_stop': churn_all,
            'changes_after_stop': sum(ch[k] for k in range(len(ch)) if ts[k] > stop), 'ran_to': ts[-1]}


def times(sc):
    """C: from the scene's stop (a time before the stop reads 0): sorted from (the probe's, else the first tick from which
    unsorted is 0 to the end; amounts, not visible as such), drawn sorted from (the first tick from which no drawn cell
    is over a drawn cell of a lighter dominant, to the end),
    drawn-still from, at rest (the probe's held rest; -9 where the runner has none), motion 0 from (every particle's
    velocity 0 from that tick to the end)."""
    stop = stop_of(sc)
    ts = [t['t'] for t in sc.ticks]
    srt = sc.res.get('sorted_from', -9)
    if srt == -9:
        srt = -1
        for k in range(len(ts) - 1, -1, -1):
            if sc.ticks[k]['unsorted'] != 0:
                break
            srt = ts[k]
    m0 = -1
    for k in range(len(ts) - 1, -1, -1):
        if sc.ticks[k]['nonzero'] != 0:
            break
        m0 = ts[k]
    dsrt = -1
    for k in range(len(ts) - 1, -1, -1):
        if order_faults(sc, sc.ticks[k]['g']) != 0:
            break
        dsrt = ts[k]
    st = stillness(sc)
    rest = sc.res.get('rest', -9)
    rel = lambda v: None if v is None or v < 0 else max(0, v - stop)
    return {'stop': stop, 'sorted': rel(srt) if srt >= 0 else None, 'drawn sorted': rel(dsrt) if dsrt >= 0 else None, 'still': rel(st['still_from']),
            'rest': rel(rest) if rest >= 0 else ('n/a' if rest == -9 else None), 'motion0': rel(m0) if m0 >= 0 else None}


def series(sc, mirror=False):
    """D: a value a tick: com_x/com_y by liquid (cells), top row, left and right drawn columns, airborne cells,
    drawn cells, |momentum| (sum of |amount * v| on both axes, in cells of amount times POS a substep), speckle."""
    out = collections.OrderedDict()
    for t in sc.ticks:
        g = t['g']
        row = {}
        for sub, (a, sx, sy) in t['subs'].items():
            if a <= 0:
                continue
            nm = liquid_of(sc, sub)[0]
            cx = sx / a / POS_CELL
            row['com_x ' + nm] = (sc.w - cx) if mirror else cx
            row['com_y ' + nm] = sy / a / POS_CELL
        xs = [i % sc.w for i, c in enumerate(g) if c]
        ys = [i // sc.w for i, c in enumerate(g) if c]
        row['top row'] = min(ys) if ys else -1
        if xs:
            l, r = min(xs), max(xs)
            row['left'] = (sc.w - 1 - r) if mirror else l
            row['right'] = (sc.w - 1 - l) if mirror else r
        row['airborne'] = len(floating(sc, g))
        row['drawn'] = len(xs)
        row['momentum'] = (abs(t['px']) + abs(t['py'])) / ONE / 65536
        row['speckle'] = speckle(sc, g)
        out[t['t']] = row
    return out


def gap(sa, sb, key, shift=0):
    """The greatest |a(t) - b(t + shift(t))| over the ticks of the longer run, each run read as frozen after its last
    tick; shift is a number or a function of t."""
    sh = shift if callable(shift) else (lambda t: shift)
    ta = sorted(sa)
    tb = sorted(sb)
    end = max(ta[-1], tb[-1] - sh(ta[-1]))
    best = (0.0, None, None, None)
    va = vb = None
    for t in range(0, end + 1):
        if t in sa and key in sa[t]:
            va = sa[t][key]
        u = t + sh(t)
        if u in sb and key in sb[u]:
            vb = sb[u][key]
        elif u > tb[-1] and tb[-1] in sb and key in sb[tb[-1]]:
            vb = sb[tb[-1]][key]
        if va is None or vb is None:
            continue
        d = abs(va - vb)
        if d > best[0]:
            best = (d, t, va, vb)
    return best


FLOOR = {'com': 0.5, 'top row': 1, 'left': 1, 'right': 1, 'airborne': 1, 'drawn': 1, 'speckle': 1}


def floor_of(key, ref):
    for k, v in FLOOR.items():
        if key.startswith(k):
            return v
    if key == 'momentum':
        return 0.02 * max([abs(r.get('momentum', 0)) for r in ref.values()] + [0])
    return 0


SAY = {'com_y': ('lower (falls or sinks sooner)', 'higher (falls or sinks later)'),
       'com_x': ('further right', 'further left'),
       'top row': ('its highest drawn liquid lower', 'its highest drawn liquid higher (splashes higher)'),
       'left': ('its left edge further right (spreads less to the left)', 'its left edge further left (spreads further or sooner left)'),
       'right': ('its right edge further right (spreads further or sooner right)', 'its right edge further left (spreads less right)'),
       'airborne': ('more airborne drawn cells', 'fewer airborne drawn cells'),
       'drawn': ('more drawn cells', 'fewer drawn cells'),
       'momentum': ('more momentum (moves more)', 'less momentum (calms sooner)'),
       'speckle': ('more speckle', 'less speckle')}


def describe(key, vb, va):
    for k, (more, less) in SAY.items():
        if key.startswith(k):
            return more if vb > va else less
    return 'differs'


SECOND_POUR = {'pour2:wm': 60, 'pour2:mw': 40}


def course(a, b, y, shift):
    """D for one scene: the yardstick's scatter (A against Y, Y read `shift` ticks later), and B's gap to A. In the
    two-liquid pours the second pour starts when the first pool sleeps, a tick that differs by arm: from A's second
    start on, B and Y are read aligned on their own second start (their stop less the second pour's ticks)."""
    sa, sb = series(a), series(b)
    sy = series(y, mirror=y.name.endswith(':m'))
    keys = sorted(set(k for r in sa.values() for k in r) & set(k for r in sb.values() for k in r))
    sh_b, sh_y = 0, shift
    if a.name in SECOND_POUR:
        L = SECOND_POUR[a.name]
        db, dy = stop_of(b) - stop_of(a), stop_of(y) - stop_of(a)
        sb_from, sy_from = min(stop_of(a), stop_of(b)) - L, min(stop_of(a), stop_of(y)) - L
        sh_b = lambda t: 0 if t < sb_from else db
        sh_y = lambda t: shift if t < sy_from else dy
    rows = []
    for k in keys:
        sc_, tsc, _, _ = gap(sa, sy, k, sh_y)
        g_, tg, va, vb = gap(sa, sb, k, sh_b)
        lim = 2 * max(sc_, floor_of(k, sa))
        diff = g_ > lim
        rows.append({'key': k, 'scatter': sc_, 'gap': g_, 'at': tg, 'ref': va, 'cand': vb, 'limit': lim, 'different': diff,
                     'what': describe(k, vb, va) if diff and va is not None else ''})
    return rows


# ---------------------------------------------------------------- judging

VISIBLE_A = ['order', 'floating', 'mottle', 'steps', 'holes', 'stranded', 'beads', 'speckle']
Q_A = ['books', 'unsorted_q', 'over']


def judge_a(ea, eb):
    worse_v, better_v, worse_q, better_q = [], [], [], []
    for k in VISIBLE_A:
        if eb[k] > ea[k]:
            worse_v.append('%s %d for %d' % (k, eb[k], ea[k]))
        elif eb[k] < ea[k]:
            better_v.append('%s %d for %d' % (k, eb[k], ea[k]))
    d = abs(eb['drawn_less_amount']) - abs(ea['drawn_less_amount'])
    if d >= 2:
        worse_v.append('drawn cells against the amount %+.2f for %+.2f' % (eb['drawn_less_amount'], ea['drawn_less_amount']))
    elif d <= -2:
        better_v.append('drawn cells against the amount %+.2f for %+.2f' % (eb['drawn_less_amount'], ea['drawn_less_amount']))
    for k in Q_A:
        if eb[k] > ea[k]:
            worse_q.append('%s %d for %d' % (k, eb[k], ea[k]))
        elif eb[k] < ea[k]:
            better_q.append('%s %d for %d' % (k, eb[k], ea[k]))
    if eb['spread_q'] > ea['spread_q'] + SPREAD_TOL:
        worse_q.append('spread %d q for %d' % (eb['spread_q'], ea['spread_q']))
    elif eb['spread_q'] < ea['spread_q'] - SPREAD_TOL:
        better_q.append('spread %d q for %d' % (eb['spread_q'], ea['spread_q']))
    return verdict(worse_v, better_v, worse_q, better_q)


def verdict(worse_v, better_v, worse_q, better_q):
    if worse_v:
        v = 'worse'
    elif better_v:
        v = 'better'
    elif worse_q and not better_q:
        v = 'worse in q'
    elif better_q and not worse_q:
        v = 'better in q'
    else:
        v = 'same'
    return v, worse_v, better_v, worse_q, better_q


def judge_b(ba, bb):
    wv, bv = [], []
    for k in ('flicker', 'churn_late'):
        if bb[k] > ba[k]:
            wv.append('%s %d for %d' % (k, bb[k], ba[k]))
        elif bb[k] < ba[k]:
            bv.append('%s %d for %d' % (k, bb[k], ba[k]))
    if bb['quiet_from'] is None and ba['quiet_from'] is not None:
        wv.append('never quiet (A quiet from %d)' % ba['quiet_from'])
    elif ba['quiet_from'] is None and bb['quiet_from'] is not None:
        bv.append('quiet from %d (A never)' % bb['quiet_from'])
    return verdict(wv, bv, [], [])


def later(va, vb):
    if va is None and vb is None:
        return 0
    if vb is None:
        return 10 ** 6
    if va is None:
        return -10 ** 6
    return vb - va


def judge_c(ta, tb):
    wv, bv, wq, bq = [], [], [], []
    for k, vis in (('drawn sorted', True), ('still', True), ('sorted', False), ('rest', False), ('motion0', False)):
        if ta[k] == 'n/a' or tb[k] == 'n/a':
            continue
        d = later(ta[k], tb[k])
        text = '%s +%s for +%s' % (k, tb[k] if tb[k] is not None else 'never', ta[k] if ta[k] is not None else 'never')
        if d > LATER:
            (wv if vis else wq).append(text)
        elif d < -LATER:
            (bv if vis else bq).append(text)
    return verdict(wv, bv, wq, bq)


def fmt(v):
    if v is None:
        return 'never'
    if isinstance(v, float):
        return '%.2f' % v
    return str(v)


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    A = parse_dir(argv[1])
    B = parse_dir(argv[2])
    Y = {}
    out_json = None
    only = None
    i = 3
    while i < len(argv):
        if argv[i] == '--yard':
            Y = parse_dir(argv[i + 1]); i += 2
        elif argv[i] == '--json':
            out_json = argv[i + 1]; i += 2
        elif argv[i] == '--only':
            only = set(argv[i + 1].split(',')); i += 2
        else:
            i += 1
    na, nb = os.path.basename(argv[1].rstrip('/')), os.path.basename(argv[2].rstrip('/'))
    # A name met twice (the flips set repeats four family scenes; the order set runs each scene again
    # reversed) is read once: its later runs ('#2') are left out of the tables and the counts.
    names = [n for n in A if n in B and '#' not in n and (only is None or n in only)]
    missing = sorted(set(A) ^ set(B))
    print('# verdict: %s (A) against %s (B), %d scenes in both%s' % (na, nb, len(names),
          '' if not missing else '; in one arm only: ' + ', '.join(missing)))
    summary = {}
    print('\n## A. the end state (at the run\'s last tick)\n')
    cols = ['books', 'order', 'unsorted_q', 'floating', 'spread_q', 'mottle', 'steps', 'over', 'holes', 'drawn', 'amount_cells',
            'drawn_less_amount', 'stranded', 'stranded_q', 'beads', 'speckle', 'pools']
    print('| scene | arm | ' + ' | '.join(cols) + ' |')
    print('|' + ' --- |' * (len(cols) + 2))
    for n in names:
        ea, eb = end_state(A[n]), end_state(B[n])
        for arm, e in ((na, ea), (nb, eb)):
            print('| %s | %s | ' % (n, arm) + ' | '.join(fmt(e[c]) for c in cols) + ' |')
        summary.setdefault(n, {})['A'] = judge_a(ea, eb)
        summary[n]['A_vals'] = (ea, eb)
    print('\n## B. stillness\n')
    cols = ['quiet_from', 'still_from', 'flicker', 'churn_late', 'churn_after_stop', 'changes_after_stop', 'ran_to']
    print('| scene | arm | stop | ' + ' | '.join(cols) + ' |')
    print('|' + ' --- |' * (len(cols) + 3))
    for n in names:
        ba, bb = stillness(A[n]), stillness(B[n])
        for arm, s, sc in ((na, ba, A[n]), (nb, bb, B[n])):
            print('| %s | %s | %d | ' % (n, arm, stop_of(sc)) + ' | '.join(fmt(s[c]) for c in cols) + ' |')
        summary[n]['B'] = judge_b(ba, bb)
    print('\n## C. times from the stop (ticks; never = not within the run)\n')
    print('| scene | stop A | stop B | sorted A | sorted B | drawn sorted A | drawn sorted B | drawn-still A | drawn-still B | at rest A | at rest B | motion 0 A | motion 0 B | verdict |')
    print('|' + ' --- |' * 14)
    dist = collections.defaultdict(list)
    for n in names:
        ta, tb = times(A[n]), times(B[n])
        summary[n]['C'] = judge_c(ta, tb)
        summary[n]['C_vals'] = (ta, tb)
        print('| %s | %d | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |' % (n, ta['stop'], tb['stop'], fmt(ta['sorted']), fmt(tb['sorted']),
              fmt(ta['drawn sorted']), fmt(tb['drawn sorted']),
              fmt(ta['still']), fmt(tb['still']), fmt(ta['rest']), fmt(tb['rest']), fmt(ta['motion0']), fmt(tb['motion0']), summary[n]['C'][0]))
        for k in ('sorted', 'drawn sorted', 'still', 'rest', 'motion0'):
            d = later(ta[k], tb[k]) if ta[k] != 'n/a' and tb[k] != 'n/a' else None
            if d is not None:
                dist[k].append(d)
    print('\n### C: the distribution of B less A (ticks; +1e6 = B never where A does, -1e6 the reverse)\n')
    print('| time | scenes | B later by > %d | within %d | B sooner by > %d | median | least | greatest |' % (LATER, LATER, LATER))
    print('| --- | --- | --- | --- | --- | --- | --- | --- |')
    for k, v in dist.items():
        v = sorted(v)
        print('| %s | %d | %d | %d | %d | %s | %s | %s |' % (k, len(v), sum(1 for d in v if d > LATER), sum(1 for d in v if -LATER <= d <= LATER),
              sum(1 for d in v if d < -LATER), v[len(v) // 2], v[0], v[-1]))
    if Y:
        print('\n## D. the course (B against A, beside the yardstick: A against its own run with the inputs a tick later, read a tick later; '
              'a scene laid by hand against its mirror)\n')
        print('| scene | measure | scatter (A vs yardstick) | B\'s gap to A | at tick | A there | B there | limit | verdict |')
        print('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
        for n in names:
            y = Y.get(n)
            shift = 1
            if y is None and (n + ':m') in A:
                y, shift = A[n + ':m'], 0
            if y is None:
                continue
            rows = course(A[n], B[n], y, shift)
            diffs = [r for r in rows if r['different']]
            summary[n]['D'] = ('different' if diffs else 'unremarkable', ['%s: %s (gap %.2f at tick %s, A %.2f B %.2f, limit %.2f)' % (
                r['key'], r['what'], r['gap'], r['at'], r['ref'], r['cand'], r['limit']) for r in diffs])
            for r in rows:
                print('| %s | %s | %.2f | %.2f | %s | %s | %s | %.2f | %s |' % (n, r['key'], r['scatter'], r['gap'], r['at'], fmt(r['ref']),
                      fmt(r['cand']), r['limit'], ('different: ' + r['what']) if r['different'] else 'unremarkable'))
    print('\n## The verdict lines (B against A)\n')
    counts = collections.defaultdict(collections.Counter)
    for n in names:
        for L in ('A', 'B', 'C'):
            v, wv, bv, wq, bq = summary[n][L]
            counts[L][v] += 1
            if v != 'same':
                print('- %s %s: %s%s%s%s%s' % (n, L, v, ('; worse: ' + '; '.join(wv)) if wv else '', ('; better: ' + '; '.join(bv)) if bv else '',
                      ('; worse in q: ' + '; '.join(wq)) if wq else '', ('; better in q: ' + '; '.join(bq)) if bq else ''))
        if 'D' in summary[n]:
            counts['D'][summary[n]['D'][0]] += 1
            if summary[n]['D'][1]:
                print('- %s D: different: %s' % (n, '; '.join(summary[n]['D'][1])))
    print('\n## Counts\n')
    for L in ('A', 'B', 'C', 'D'):
        print('- %s: %s' % (L, ', '.join('%s %d' % kv for kv in sorted(counts[L].items()))))
    if out_json:
        js = {n: {L: summary[n][L] for L in summary[n] if L in ('A', 'B', 'C', 'D')} for n in names}
        js['_vals'] = {n: {'A': summary[n]['A_vals'], 'C': summary[n]['C_vals']} for n in names}
        with open(out_json, 'w') as f:
            json.dump(js, f, indent=1, default=str)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
