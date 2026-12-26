#!/usr/bin/env python3
# Spike 8: spike 6's tool, copied unchanged.
"""Spike 6, check 2: compares the HASH lines of two scene_hashes.gd logs (the twin's
and the device's), tick by tick. Prints the ticks compared, the first tick whose
full hash or state hash differs, and the count of differing ticks.
    compare_hashes.py <twin log> <device log>
"""
import re
import sys

LINE = re.compile(r"^HASH (\S+) (\S+) tick (\d+) full (-?\d+) state (-?\d+) live (\d+)")


def read(path):
    rows = {}
    with open(path, errors="replace") as f:
        for line in f:
            m = LINE.match(line)
            if m:
                rows[int(m.group(3))] = (m.group(4), m.group(5), m.group(6))
    return rows


def main():
    twin = read(sys.argv[1])
    dev = read(sys.argv[2])
    ticks = sorted(set(twin) & set(dev))
    differ = [t for t in ticks if twin[t] != dev[t]]
    first = differ[0] if differ else None
    print("compared %d ticks (twin %d lines, device %d lines); differing ticks %d; first differing %s%s" % (
        len(ticks), len(twin), len(dev), len(differ), first,
        "" if first is None else " (twin %s, device %s)" % (twin[first], dev[first])))


main()
