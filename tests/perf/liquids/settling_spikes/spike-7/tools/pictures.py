#!/usr/bin/env python3
"""Spike 7: the pictures, from the course lines alone.

usage: pictures.py sheet <scene> <out.png> <logs arm 1> [<logs arm 2> ...] [--ticks t1,t2,...] [--scale k]
       pictures.py anim  <scene> <out.gif> <logs arm 1> [<logs arm 2> ...] [--scale k] [--every n]

Every cell is drawn by the renderer's rule as the course lines carry it (spk_course.gd:
the dominant substance's palette colour, its partial tone when the cell's fill is at
most 191/255 of a cell, nothing under a sixteenth). Wall is mid grey, a powder or a
body light brown, empty the compose shader's background (0.08, 0.08, 0.10). A sheet has
one row a chosen tick and one column an arm; the default ticks are a quarter, a half and
three quarters of the way to the stop (every panel cropped to the cells any arm ever draws, two cells around), the stop, then +5, +10, +20, +40 and each arm's
last tick (a tick past an arm's run shows its last state, marked "(end)").
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import verdict as V
from PIL import Image, ImageDraw

BG = (20, 20, 26)
WALL = (110, 110, 110)
POWDER = (160, 128, 80)


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


BOX = None   # (x0, y0, x1, y1) of the cells drawn: every drawn cell of every tick of every arm, two cells around


def panel(sc, g, k):
    x0, y0, x1, y1 = BOX if BOX else (0, 0, sc.w - 1, sc.h - 1)
    img = Image.new('RGB', ((x1 - x0 + 1) * k, (y1 - y0 + 1) * k), BG)
    d = ImageDraw.Draw(img)
    for i, c in enumerate(g):
        x, y = i % sc.w, i // sc.w
        if not (x0 <= x <= x1 and y0 <= y <= y1):
            continue
        x, y = x - x0, y - y0
        col = None
        if c:
            full, part = sc.pal.get(c // 2, ('ff00ff', 'ff00ff'))
            col = hexrgb(part if c % 2 else full)
        elif sc.walls is not None and sc.walls[i] == 1:
            col = WALL
        elif sc.walls is not None and sc.walls[i] == 2:
            col = POWDER
        if col:
            d.rectangle([x * k, y * k, x * k + k - 1, y * k + k - 1], fill=col)
    return img


def at(sc, t):
    by = {r['t']: r['g'] for r in sc.ticks}
    if t in by:
        return by[t], False
    last = sc.ticks[-1]
    return last['g'], t > last['t']


def main(argv):
    mode, scene, out = argv[1], argv[2], argv[3]
    dirs, ticks, k, every = [], None, None, 1
    i = 4
    while i < len(argv):
        if argv[i] == '--ticks':
            ticks = [int(v) for v in argv[i + 1].split(',')]; i += 2
        elif argv[i] == '--scale':
            k = int(argv[i + 1]); i += 2
        elif argv[i] == '--every':
            every = int(argv[i + 1]); i += 2
        else:
            dirs.append(argv[i]); i += 1
    arms = []
    for d in dirs:
        S = V.parse_dir(d)
        if scene not in S:
            print('no %s in %s' % (scene, d))
            return 1
        arms.append((os.path.basename(d.rstrip('/')), S[scene]))
    sc0 = arms[0][1]
    global BOX
    xs, ys = [], []
    for _, sc in arms:
        for t in sc.ticks:
            for i, c in enumerate(t['g']):
                if c:
                    xs.append(i % sc.w)
                    ys.append(i // sc.w)
    if xs:
        BOX = (max(0, min(xs) - 2), max(0, min(ys) - 2), min(sc0.w - 1, max(xs) + 2), min(sc0.h - 1, max(ys) + 2))
    bw = BOX[2] - BOX[0] + 1 if BOX else sc0.w
    bh = BOX[3] - BOX[1] + 1 if BOX else sc0.h
    if k is None:
        k = max(2, min(16, 384 // bw))
    label_h = 14
    if mode == 'sheet':
        if ticks is None:
            stop = max(V.stop_of(sc) for _, sc in arms)
            ends = [sc.ticks[-1]['t'] for _, sc in arms]
            ticks = sorted(set([stop // 4, stop // 2, 3 * stop // 4, stop, stop + 5, stop + 10, stop + 20, stop + 40] + ends))
            ticks = [t for t in ticks if t <= max(ends)]
        pw, ph = bw * k, bh * k
        sheet = Image.new('RGB', (len(arms) * (pw + 4) + 4, len(ticks) * (ph + label_h + 4) + label_h + 4), (255, 255, 255))
        d = ImageDraw.Draw(sheet)
        d.text((4, 2), '%s  (columns: %s; stop at tick %d)' % (scene, ', '.join(a for a, _ in arms), max(V.stop_of(sc) for _, sc in arms)), fill=(0, 0, 0))
        for r, t in enumerate(ticks):
            for c, (name, sc) in enumerate(arms):
                g, past = at(sc, t)
                x0 = 4 + c * (pw + 4)
                y0 = label_h + 4 + r * (ph + label_h + 4)
                d.text((x0, y0), '%s  %s  tick %d%s' % (scene, name, t, ' (end)' if past else ''), fill=(0, 0, 0))
                sheet.paste(panel(sc, g, k), (x0, y0 + label_h))
        sheet.save(out, optimize=True)
    else:
        end = max(sc.ticks[-1]['t'] for _, sc in arms)
        pw, ph = bw * k, bh * k
        frames = []
        for t in range(0, end + 1, every):
            fr = Image.new('RGB', (len(arms) * (pw + 4) + 4, ph + label_h + 4), (255, 255, 255))
            d = ImageDraw.Draw(fr)
            for c, (name, sc) in enumerate(arms):
                g, past = at(sc, t)
                x0 = 4 + c * (pw + 4)
                d.text((x0, 1), '%s %s t%d%s' % (scene, name, t, ' end' if past else ''), fill=(0, 0, 0))
                fr.paste(panel(sc, g, k), (x0, label_h + 2))
            frames.append(fr.convert('P', palette=Image.ADAPTIVE, colors=64))
        frames[0].save(out, save_all=True, append_images=frames[1:], duration=100 * every, loop=0, optimize=True)
    print('%s: %s, %d bytes' % (out, mode, os.path.getsize(out)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
