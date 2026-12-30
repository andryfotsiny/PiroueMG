#!/bin/bash
# Lance tous les essais du jeu. Usage : GODOT=chemin/godot outils/essais/lancer.sh
# Les réglages du joueur ne sont pas touchés : chaque essai a son propre dossier.
cd "$(dirname "$0")/../.." || exit 1
export ESSAIS=${ESSAIS:-$(mktemp -d)}; mkdir -p "$ESSAIS"; ici=$PWD/outils/essais; G=${GODOT:-godot}
essai() { nom=$1; shift; XDG_DATA_HOME=$(mktemp -d -p "$ESSAIS") timeout ${DUREE:-110} "$G" "${@:2}" --path jeu -s "$ici/$1" > "$ESSAIS/$nom.txt" 2>&1; }
sans=(--headless --fixed-fps 60)
for p in 0 1 2 3 4 5; do DUREE=220 PART=$p essai "murs$p" murs.gd "${sans[@]}" & done
essai trajet trajet.gd "${sans[@]}" & essai piste piste.gd "${sans[@]}" & DUREE=170 essai course course.gd "${sans[@]}" & essai scooter scooter.gd "${sans[@]}" &
python3 -m unittest discover -s outils/tests > "$ESSAIS/python.txt" 2>&1 &
wait
for p in 0 1 2 3 4 5; do LIBRE=1 DUREE=220 PART=$p essai "libre$p" murs.gd "${sans[@]}" & done; wait
essai menus menus.gd --resolution 1544x720 & essai conduite conduite.gd & wait
essai garage garage.gd --resolution 1544x720 & PART=pots essai pots garage.gd --resolution 1544x720 & wait
PART=essai essai route garage.gd --resolution 1544x720          # seul : trois fenêtres remplissent la carte graphique
cat "$ESSAIS"/murs?.txt | python3 "$ici/sorties.py"
echo "Python : $(tail -1 "$ESSAIS/python.txt")"
echo "Trajet : $(grep 'pos 16' "$ESSAIS/trajet.txt")"
cat "$ESSAIS"/libre?.txt | python3 "$ici/sorties.py" | sed "s/murs/murs sans limiteur/"
for n in scooter menus conduite garage pots route piste course; do echo "$n : $(grep -c '^OK' "$ESSAIS/$n.txt") OK, $(grep -c ECHEC "$ESSAIS/$n.txt") échec(s)"; grep ECHEC "$ESSAIS/$n.txt"; done
# Un essai qui coupe le jeu pendant que le moteur sonne laisse « resources still in use » : sans gravité.
grep -E "ERROR" "$ESSAIS"/*.txt | grep -v "resources still in use at exit" | sed 's/^/Erreur dans /'
true
