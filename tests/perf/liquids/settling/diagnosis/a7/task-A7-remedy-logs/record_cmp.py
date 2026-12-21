import json, re, sys, glob, os

def rows(d):
    out = {}
    for f in sorted(glob.glob(os.path.join(d, "*.log"))):
        if os.path.basename(f).startswith("gates"):
            continue
        for line in open(f, errors="replace"):
            if not line.startswith("ROW "):
                continue
            s = line[4:].strip()
            s = re.sub(r"Array\[int\]\((\[[^\]]*\])\)", r"\1", s)
            s = re.sub(r'"clauses": PackedStringArray\((.*?)\), "first_sleep"', lambda m: '"clauses": %d, "first_sleep"' % (0 if m.group(1).strip() in ("", "[]") else 1 + m.group(1).count('", "')), s)
            s = re.sub(r"PackedStringArray\((\[[^\]]*\])?\)", lambda m: m.group(1) or "[]", s)
            try:
                r = json.loads(s)
            except Exception as e:
                print("PARSE FAIL", f, e, s[:160], file=sys.stderr)
                continue
            key = str(r.get("set", "?")) + "|" + str(r.get("scene", "?"))
            if key in out:
                print("DUP", key, f, file=sys.stderr)
            out[key] = r
    return out

def flat(r, pre=""):
    d = {}
    for k, v in r.items():
        if isinstance(v, dict):
            d.update(flat(v, pre + k + "."))
        else:
            d[pre + k] = v
    return d

rec, new = rows(sys.argv[1]), rows(sys.argv[2])
print("record rows %d, remedy rows %d" % (len(rec), len(new)))
print("only in the record:", sorted(set(rec) - set(new)))
print("only in the remedy:", sorted(set(new) - set(rec)))
equal, differ = 0, []
fields = {}
for k in sorted(set(rec) & set(new)):
    a, b = flat(rec[k]), flat(new[k])
    diff = sorted(f for f in set(a) | set(b) if f != "ms" and a.get(f) != b.get(f))
    if not diff:
        equal += 1
    else:
        differ.append((k, diff, a, b))
        for f in diff:
            fields[f] = fields.get(f, 0) + 1
print("rows equal in every field but the time: %d of %d" % (equal, len(set(rec) & set(new))))
print("fields that differ, by count of rows:", dict(sorted(fields.items(), key=lambda x: -x[1])))
hash_differs = [k for k, diff, a, b in differ if "hash" in diff or "twin_hash" in diff]
print("rows whose end hash differs: %d %s" % (len(hash_differs), hash_differs))
for k, diff, a, b in differ:
    print("\n%s" % k)
    for f in diff:
        print("   %-18s record %-28s remedy %s" % (f, str(a.get(f))[:28], str(b.get(f))[:60]))
