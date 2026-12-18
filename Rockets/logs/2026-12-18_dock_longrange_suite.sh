cd /tmp/claude-0/s/474812851981/scratchpad/smc; source rd.sh
n=0; ok=0; first=0; tt=""
for c in "DX0=1200 DZ0=300 DY0=150 DVX=-40" "DX0=1500 DZ0=0 DY0=100 DVZ=50" "DX0=-1000 DZ0=800 DY0=200 DVX=30 DVZ=-30" "DX0=800 DZ0=-800 DY0=80 DVX=-60" "DX0=1000 DZ0=500 DY0=120 CR=400 CV=50" "DX0=300 DZ0=0 DY0=100 CR=150 CV=70" "DX0=600 DZ0=200 DY0=180 DVX=70" "DX0=2000 DZ0=0 DY0=150 DVX=-30" "DX0=900 DZ0=-300 DY0=60 DVZ=40 LAG=3" "DX0=1300 DZ0=600 DY0=250 DVX=-20 DVZ=-20"; do
 a="SMODE=DOCK BOAT=1 RR=${RRX:-150} BPN=1.5 BVN=5 RPN=0.4 HULLR=4 CONE=30 TMAX=150 $c"
 r $a >/dev/null; d=u_$(echo "$a" | tr ' =' '_-')
 n=$((n+1)); p=$(grep -c PASSED $d/sim_spacemc.txt); dk=$(grep -o "DOCKED.*(t [0-9.]*" $d/sim_spacemc.txt | grep -o "[0-9.]*$" | head -1)
 [ -n "$dk" ] && ok=$((ok+1)); [ -n "$dk" ] && [ "$p" = "0" ] && first=$((first+1))
 tt="$tt ${dk:-X}/$p"
done; echo "DOCKED $ok/$n FIRST $first/$n  t/passes:$tt"
