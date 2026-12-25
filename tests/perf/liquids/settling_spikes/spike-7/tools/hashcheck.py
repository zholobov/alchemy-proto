#!/usr/bin/env python3
"""Spike 7: the arms' end hashes against the records of spike 5 (that the course
switches change nothing of the law's run, and that FX is the arm spike 5 ran as F9 +
loudx).

usage: hashcheck.py <spike 7 arm logs> <spike 5 logs dir> [<spike 5 logs dir> ...]

A scene's solver hash (the ROW's twin_hash where the scene is a world scene: the
world's own hash goes on changing while the solver sleeps, its air's energy and the
tick; else the ROW's hash; a runner scene's CRSR hash) is read
against the hash of the ROW line of the same scene in the record (taken at the held
rest); the two can only differ if something changed while the solver slept or the run
is not the same run. The first record that holds the scene is used.
"""
import sys, os, glob, re

ROW_SCENE = re.compile(r'"scene": "([^"]+)"')
ROW_HASH = re.compile(r'"hash": (-?\d+)')
ROW_TWIN = re.compile(r'"twin_hash": (-?\d+)')


def rows(d):
    out = {}
    for f in sorted(glob.glob(os.path.join(d, '*.log'))):
        for line in open(f, errors='replace'):
            if line.startswith('ROW '):
                s, h = ROW_SCENE.search(line), (ROW_TWIN.search(line) or ROW_HASH.search(line))
                if s and h and s.group(1) not in out:
                    out[s.group(1)] = int(h.group(1))
    return out


def mine(d):
    out = rows(d)
    for f in sorted(glob.glob(os.path.join(d, '*.log'))):
        for line in open(f, errors='replace'):
            if line.startswith('CRSR '):
                parts = line.rstrip('\n')[5:].split(' | ')
                kv = dict(p.split(' ', 1) for p in parts[1:])
                out.setdefault(parts[0], int(kv['hash']))
    return out


def main(argv):
    m = mine(argv[1])
    refs = [(d, rows(d)) for d in argv[2:]]
    same = differ = none = 0
    for scene in sorted(m):
        for d, r in refs:
            if scene in r:
                ok = r[scene] == m[scene]
                same += ok
                differ += not ok
                print('%s %s: %d against %d in %s' % ('EQUAL ' if ok else 'DIFFER', scene, m[scene], r[scene], os.path.basename(d.rstrip('/'))))
                break
        else:
            none += 1
            print('NONE   %s: no record holds it' % scene)
    print('equal %d, differ %d, without a record %d' % (same, differ, none))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
