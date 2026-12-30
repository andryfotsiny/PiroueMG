#!/bin/bash
# Met la photo et le modèle Blender côte à côte, vus du même endroit.
# Usage : BLENDER=<blender> outils/photos/comparer.sh 146 130 ...   (fin du nom des photos)
# points_de_vue.txt : place de l'appareil autour du scooter, calculée avec les photos (aucune position GPS).
cd "$(dirname "$0")/../.." || exit 1
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
planche=()
for n in "$@"; do
    v=$(grep "^$n " outils/photos/points_de_vue.txt | cut -d' ' -f2)
    [ -n "$v" ] || { echo "Pas de point de vue pour $n"; exit 1; }
    "$BLENDER" -t 3 --background --factory-startup --python-exit-code 1 --python outils/blender/creer_moto.py -- \
        --sans-fichier --apercu "$T" --photo "$n" "$v" > "$T/$n.log" 2>&1 &
    planche+=("(" donnees/moto/jpg/*062"$n".jpg -resize x1000 ")" "(" "$T/ph_$n.png" -resize x1000 ")")
    [ $(($(jobs -r | wc -l) % 4)) = 0 ] && wait
done
wait
mkdir -p build/captures
magick "${planche[@]}" +append -quality 90 build/captures/comparaison.jpg && echo "build/captures/comparaison.jpg"
