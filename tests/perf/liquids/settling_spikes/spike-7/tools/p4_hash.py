#!/usr/bin/env python3
"""Spike 7 part 4: two arms' end hashes, scene by scene.

usage: p4_hash.py <arm logs A> <arm logs B> [--only <text>]

A scene's hash is its ROW line's twin_hash where it has one (a world scene), else the
ROW's hash; a runner scene's (run96__*.log) is its CRSR line's hash. Every scene both
folders hold is compared; the scenes that differ are listed. No log over 200 MB is read.
"""
import sys, os, glob, re

ROW_SCENE = re.compile(r'"scene": "([^"]+)"')
ROW_HASH = re.compile(r'"hash": (-?\d+)')
ROW_TWIN = re.compile(r'"twin_hash": (-?\d+)')


def rows(d):
    out = {}
    for f in sorted(glob.glob(os.path.join(d, '*.log'))):
        if os.path.getsize(f) > 200 * 1048576:
            print('skipped (over 200 MB): %s' % f)
            continue
        runner = {}
        for line in open(f, errors='replace'):
            if line.startswith('ROW '):
                s, h = ROW_SCENE.search(line), (ROW_TWIN.search(line) or ROW_HASH.search(line))
                if s and h and s.group(1) not in out:
                    out[s.group(1)] = int(h.group(1))
            elif line.startswith('CRSR '):
                h = re.search(r'\| hash (-?\d+)', line)
                if h:
                    runner[line[5:].split('|')[0].strip()] = int(h.group(1))
        for s in runner:
            if s not in out:
                out[s] = runner[s]
    return out


def main():
    a, b = rows(sys.argv[1]), rows(sys.argv[2])
    only = sys.argv[4] if len(sys.argv) > 4 and sys.argv[3] == '--only' else ''
    both = [s for s in a if s in b and only in s]
    diff = [s for s in both if a[s] != b[s]]
    print('%s against %s: %d scenes in both, %d equal, %d differ' % (sys.argv[1], sys.argv[2], len(both), len(both) - len(diff), len(diff)))
    for s in diff:
        print('  differs: %s  %d  %d' % (s, a[s], b[s]))


main()
