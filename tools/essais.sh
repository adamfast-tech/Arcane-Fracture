#!/bin/bash
# Parties automatiques en parallèle : tools/essais.sh <godot> <adresse 0 à 1> <graines…> ; options en plus dans OPT.
# Une classe différente par graine. Échoue si une partie se bloque, ne rend pas de bilan, ou lève une erreur de script.
G=$1; A=$2; shift 2
cd "$(dirname "$0")/.." || exit 1
rm -rf essais; mkdir -p essais; touch essais/.gdignore
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c "XDG_DATA_HOME=\$PWD/essais/h{} timeout 600 $G --headless --fixed-fps 60 --path . -- --robot=$A --graine={} \$(set -- epeiste mage archer clerc necromancien chevalier berserker; shift \$((({} - 1) % 7)); echo --classe=\$1) $OPT > essais/{}.log 2>&1"
ko=0
for g in "$@"; do grep -h "ESSAI" essais/$g.log || { echo "SANS BILAN graine=$g"; ko=1; }; done
grep -q "ESSAI BLOQUE" essais/*.log && ko=1
if grep -hE "SCRIPT ERROR" essais/*.log > /dev/null; then grep -hE -A1 "SCRIPT ERROR" essais/*.log | sort | uniq -c | sort -rn | head -12; ko=1; fi
rm -rf essais
[ $ko = 0 ] && echo "OK essais"
exit $ko
