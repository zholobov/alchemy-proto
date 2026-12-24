#!/bin/bash
# Spike 5: the arms, each a value of the environment's LIQ_SPIKE (a comma
# list of the switches of src/liquids/liq_spike.gd in spike.diff).
# Source this file and export LIQ_SPIKE="$F4" before the probe or
# tests/perf/liquids/settling/run_arm.sh; R0 is LIQ_SPIKE unset.
#
#   R0  the laws in the tree (LiqSettle), the probe carrying the spike's
#       measures (SPK lines): logs R0/
#   F0  the flat law as first built, with a slip: a loud pair asked the
#       optimum with gravity on (kept as the switch loudlevel): logs F0/
#   F1  the flat law as the controller sketched it: prefix crossings
#       never over the optimum, the remainder as a share, exchanges
#       balanced in at most three rounds, S18's credit: logs F1/
#   F3  F1 and "near": a whole particle may cross past the optimum when
#       no share can be made and that ends nearer it: logs F3/
#   F2  F3 and "change": the crossing with change in single transfers
#       and in exchanges: logs F2/
#   F4  F3 and "xchange": the crossing with change in exchanges only:
#       logs F4/
#   F5  F4 and "hold"; F6  F4 and "both": logs F5/, F6/
#   F8  F1 and "change", "both" and "paceup" (no "near"): F9 without
#       "paydue"; it leaves slivers of the lighter liquid unsorted: logs F8/
#   F9  the arm the report recommends: F8 and "paydue": logs F9/, and
#       F9r/ (the family and pour:Water a second time, the replay)
#   order check: F9 with "shuf" (under the probe's order set the second
#       run's threads go in a seeded shuffle and not reversed): logs
#       F9shuf/; the reversed order is the order set's own, logs F9/
#   F10 F9 and "nodead" (the dead band S11 off): eight scenes, logs F10/
#   Ta to Tg  smoke arms of a few scenes each (logs T*/): Ta F4+hold+paceup,
#       Tb F4+both+paceup, Tc F4+both+hold+paceup, Td = F8,
#       Te flat,change,hold,paceup, Tf flat,change,paceup, Tg = F9
R0=""
F0="flat,loudlevel"
F1="flat"
F3="flat,near"
F2="flat,near,change"
F4="flat,near,xchange"
F5="flat,near,xchange,hold"
F6="flat,near,xchange,both"
F8="flat,change,both,paceup"
F9="flat,change,both,paceup,paydue"
F9SHUF="flat,change,both,paceup,paydue,shuf"
F10="flat,change,both,paceup,paydue,nodead"
