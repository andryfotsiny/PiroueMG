#!/bin/bash
# Lance tous les essais du jeu. Usage : GODOT=chemin/godot outils/essais/lancer.sh
# Les réglages du joueur ne sont pas touchés : chaque essai a son propre dossier.
cd "$(dirname "$0")/../.." || exit 1
export ESSAIS=${ESSAIS:-$(mktemp -d)}; mkdir -p "$ESSAIS"; ici=$PWD/outils/essais; G=${GODOT:-godot}
essai() { nom=$1; shift; XDG_DATA_HOME=$(mktemp -d -p "$ESSAIS") timeout ${DUREE:-110} "$G" "${@:2}" --path jeu -s "$ici/$1" > "$ESSAIS/$nom.txt" 2>&1; [ $? = 124 ] && echo "ECHEC $nom coupé : trop long, pas fini" >> "$ESSAIS/$nom.txt"; }
sans=(--headless --fixed-fps 60)
avec=(--resolution 1544x720 --disable-vsync --max-fps 60)          # sans vsync : une fenêtre cachée n'est plus ralentie
for p in 0 1 2 3 4 5; do DUREE=220 PART=$p essai "murs$p" murs.gd "${sans[@]}" & done
essai trajet trajet.gd "${sans[@]}" & essai piste piste.gd "${sans[@]}" & DUREE=170 essai course course.gd "${sans[@]}" & essai scooter_tombe scooter_tombe.gd "${sans[@]}" & DUREE=200 essai rn7 rn7.gd "${sans[@]}" & essai largeur largeur.gd "${sans[@]}" & essai mesures mesures.gd "${sans[@]}" & essai vitesse vitesse.gd "${sans[@]}" & essai force force.gd "${sans[@]}" & essai glisse glisse.gd "${sans[@]}" & essai freins freins.gd "${sans[@]}" & essai pencher pencher.gd "${sans[@]}" & essai bosses bosses.gd "${sans[@]}" & essai chocs chocs.gd "${sans[@]}" & essai ejecte ejecte.gd "${sans[@]}" & essai camera camera.gd "${sans[@]}" & essai reglages reglages.gd "${sans[@]}" & essai vue_libre vue_libre.gd "${sans[@]}" & essai apres_chute apres_chute.gd "${sans[@]}" & PARTIE=1 essai casse1 casse.gd "${sans[@]}" & PARTIE=2 essai casse2 casse.gd "${sans[@]}" & essai rayures rayures.gd "${sans[@]}" & essai scooter scooter.gd "${sans[@]}" &
python3 -m unittest discover -s outils/tests > "$ESSAIS/python.txt" 2>&1 &
wait
for p in 0 1 2 3 4 5; do LIBRE=1 DUREE=220 PART=$p essai "libre$p" murs.gd "${sans[@]}" & done; wait
essai menus menus.gd "${avec[@]}" & essai conduite conduite.gd --disable-vsync --max-fps 60 & wait
essai garage garage.gd "${avec[@]}" & PART=pots essai pots garage.gd "${avec[@]}" & wait
PART=essai essai route garage.gd "${avec[@]}"          # seul : trois fenêtres remplissent la carte graphique
cat "$ESSAIS"/murs?.txt | python3 "$ici/sorties.py"
echo "Python : $(tail -1 "$ESSAIS/python.txt")"
echo "Trajet : $(grep 'pos 16' "$ESSAIS/trajet.txt")"
cat "$ESSAIS"/libre?.txt | python3 "$ici/sorties.py" | sed "s/murs/murs sans limiteur/"
for n in scooter menus conduite garage pots route piste course rn7 largeur mesures vitesse force glisse freins pencher bosses chocs ejecte scooter_tombe casse1 casse2 rayures apres_chute camera vue_libre reglages; do echo "$n : $(grep -c '^OK' "$ESSAIS/$n.txt") OK, $(grep -c ECHEC "$ESSAIS/$n.txt") échec(s)"; grep ECHEC "$ESSAIS/$n.txt"; done
# Un essai qui coupe le jeu pendant que le moteur sonne laisse « resources still in use » : sans gravité.
grep -E "ERROR" "$ESSAIS"/*.txt | grep -v "resources still in use at exit" | sed 's/^/Erreur dans /'
true
