# the switch sets (sourced by the runs); zsh arrays
C=(SPIKE_SETTLE=1 SPIKE_CORR=0 SPIKE_BUOY=0 SPIKE_FIT=1 SPIKE_ZERO=1 SPIKE_NOFLIGHT=1 SPIKE_XCH=1 SPIKE_PV=1 SPIKE_K15=2)
# C without K15 (the pressure's free surface as in force)
C0=(SPIKE_SETTLE=1 SPIKE_CORR=0 SPIKE_BUOY=0 SPIKE_FIT=1 SPIKE_ZERO=1 SPIKE_NOFLIGHT=1 SPIKE_XCH=1 SPIKE_PV=1)
S1=($C SPIKE_SHARE=1)
S2=($C SPIKE_SHARE=1 SPIKE_SHARE_VISC=157286)
S3=($C SPIKE_SHARE=2 SPIKE_SHARE_REM=1 SPIKE_SHARE_MIN=256 SPIKE_SHARE_VISC=157286)
S4=($S3 SPIKE_SHARE_X=1)
# the stream, the sand and the bubble
FIX=(SPIKE_STILL=655 SPIKE_QUIET=16384 SPIKE_GAS_OUT=2 SPIKE_BUOY=2)
# S4 without K15, and the winner: with the quiet-pair gate, gas out of the stage and stage 13b for gas alone
S40=($C0 SPIKE_SHARE=2 SPIKE_SHARE_REM=1 SPIKE_SHARE_MIN=256 SPIKE_SHARE_VISC=157286 SPIKE_SHARE_X=1)
Q=(SPIKE_QUIET=16384 SPIKE_GAS_OUT=2 SPIKE_BUOY=2)
WIN=($S40 $Q)
# spike 4: B = the winner at the design's dead band (C1)
B=($WIN SPIKE_SHARE_MIN=1024)
# A = B with the sink pace: A1 the credit form, A2 the clock form, A3 the exchange share's cap alone
A1=($B SPIKE_SINK=1)
A2=($B SPIKE_SINK=2)
A3=($B SPIKE_SINK=3)
# the exchange with change (a particle of any size passes through full cells), on B and on A
BX=($B SPIKE_CHANGE=1)
AX=($A1 SPIKE_CHANGE=1)
