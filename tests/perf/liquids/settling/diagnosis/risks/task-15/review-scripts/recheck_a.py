rows={1:[1182773,1181092,1179376,1178185,1176469,1174788],2:[1184045,1182359,1180637,1179442,1177721,1176034],3:[1049352,1049094,1049179,1049534,1048576,1048576],4:[1048576]*6}
C=1048576
allc=[v for r in rows.values() for v in r]
print(sum(allc),sum(allc)-24*C,24*C)
for y,r in rows.items(): print(y,sum(v-C for v in r),[v-C for v in r])
print(sum(1 for v in allc if v>C))
print(sum(1 for v in allc if v-C>147814+256), sum(1 for v in allc if v-C>256))
print(sum(1 for v in allc if v>C+256), min(v-C for v in rows[1]+rows[2]),max(v-C for v in rows[1]+rows[2]))
print(sum(rows[1])-6*C,sum(rows[2])-6*C, sum(rows[1]+rows[2])-12*C)
