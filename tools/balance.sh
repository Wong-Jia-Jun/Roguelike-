#!/bin/sh
# Runs the bot on several cores: tools/balance.sh [runs per core] [first seed, less one] [terms]
for i in 1 2 3 4; do godot --headless --path . -s tools/sim.gd -- ${1:-4} $((i + ${2:-0})) ${3:-0} > /tmp/sim$i.log 2>&1 & done; wait
grep -hE "^run|ERROR|STALL|at:" /tmp/sim?.log | sort | uniq -c | sort -rn | cut -c1-230
grep -hE "WINS|^joined" /tmp/sim?.log
awk '/n=[0-9]+ lost/{split($0,a," ");k=a[1]" "a[2];split(a[3],n,"=");split(a[4],l,"=");N[k]+=n[2];L[k]+=l[2];split($0,r,"rounds=");split(r[2],q," ");R[k]+=q[1]*n[2];split($0,c,"coffin lost=");split(c[2],d," ");C[k]+=d[1]*n[2];split($0,h,"hp lost=");split(h[2],g," ");HP[k]+=g[1]*n[2]}END{for(k in N)printf "%-9s n=%d lost=%d rounds=%.1f hp=%.1f coffin=%.1f\n",k,N[k],L[k],R[k]/N[k],HP[k]/N[k],C[k]/N[k]}' /tmp/sim?.log | sort
