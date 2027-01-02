#!/bin/bash
# Lance les essais du jeu, par petits groupes : trop d'essais en même temps ralentissent le PC et donnent de faux échecs.
#   outils/essais/lancer.sh               tous les essais
#   outils/essais/lancer.sh rn7 course    seulement ceux-là (le début du nom suffit)
#   GODOT=chemin/godot                    si « godot » n'est pas installé ;  ENSEMBLE=4  pour un PC plus lent
# Les réglages du joueur ne sont pas touchés : chaque essai a son propre dossier.
cd "$(dirname "$0")/../.." || exit 1
export ESSAIS=${ESSAIS:-$(mktemp -d)}; mkdir -p "$ESSAIS"; rm -f "$ESSAIS"/*.txt
ici=$PWD/outils/essais; G=${GODOT:-godot}; ENSEMBLE=${ENSEMBLE:-6}; choix=("$@")
command -v "$G" > /dev/null || { echo "Godot introuvable : GODOT=chemin/godot outils/essais/lancer.sh"; exit 1; }

# nom | fichier | fenêtre : non, oui, ou seule (aucun autre essai à côté) | secondes au plus | nombre de « OK » attendus | variables
# Un essai qui s'arrête en route affiche moins de « OK » : c'est un échec, même sans message. « - » : voir sorties.py.
liste='
murs0|murs|non|220|-|PART=0
murs1|murs|non|220|-|PART=1
murs2|murs|non|220|-|PART=2
murs3|murs|non|220|-|PART=3
murs4|murs|non|220|-|PART=4
murs5|murs|non|220|-|PART=5
libre0|murs|non|220|-|LIBRE=1 PART=0
libre1|murs|non|220|-|LIBRE=1 PART=1
libre2|murs|non|220|-|LIBRE=1 PART=2
libre3|murs|non|220|-|LIBRE=1 PART=3
libre4|murs|non|220|-|LIBRE=1 PART=4
libre5|murs|non|220|-|LIBRE=1 PART=5
trajet|trajet|non|110|-|
rn7|rn7|non|200|15|
course|course|non|170|18|
piste|piste|non|110|14|
largeur|largeur|non|110|7|
mesures|mesures|non|110|9|
vitesse|vitesse|non|110|10|
force|force|non|110|10|
glisse|glisse|non|110|22|
freins|freins|non|110|18|
pencher|pencher|non|110|8|
bosses|bosses|non|110|9|
chocs|chocs|non|110|12|
ejecte|ejecte|non|110|10|
scooter_tombe|scooter_tombe|non|110|19|
camera|camera|non|110|26|
fluide|fluide|non|110|19|IPS=120
apres_chute0|apres_chute|non|110|17|DISTANCE=0
apres_chute1|apres_chute|non|110|17|DISTANCE=1
apres_chute2|apres_chute|non|110|17|DISTANCE=2
relever1|relever|non|110|15|PARTIE=1
relever2|relever|non|110|9|PARTIE=2
casse1|casse|non|110|11|PARTIE=1
casse2|casse|non|110|8|PARTIE=2
rayures|rayures|non|110|10|
pieces1|pieces|non|110|14|PARTIE=1
pieces2|pieces|non|110|4|PARTIE=2
fiche|fiche|non|110|11|
sols1|sols|non|110|11|PARTIE=1
sols2|sols|non|110|7|PARTIE=2
sols3|sols|non|110|9|PARTIE=3
chrono_rn7|chrono_rn7|non|110|18|
main_droite|main_droite|non|110|2|
avertir|avertir|non|110|21|
affichage2|affichage|non|110|8|PARTIE=2
scooter|scooter|non|110|81|
affichage1|affichage|oui|110|35|PARTIE=1
vue_libre|vue_libre|oui|110|19|
reglages|reglages|oui|110|49|
menus|menus|oui|110|35|
conduite|conduite|oui|110|39|
garage|garage|oui|150|39|
pots|garage|oui|110|29|PART=pots
route|garage|seule|110|14|PART=essai
'

voulu() { [ ${#choix[@]} = 0 ] && return 0; local c; for c in "${choix[@]}"; do [[ $1 == "$c"* ]] && return 0; done; return 1; }
essai() {          # nom fichier fenêtre durée variables
	local args=(--headless --fixed-fps 60) debut=$SECONDS
	[[ $5 == *IPS=120* ]] && args=(--headless --fixed-fps 120)          # un écran 120 Hz, calculs toujours à 60
	[ "$3" = non ] || args=(--resolution 1544x720 --disable-vsync --max-fps 60)          # sans vsync : une fenêtre cachée n'est plus ralentie
	env $5 XDG_DATA_HOME="$(mktemp -d -p "$ESSAIS")" timeout "$4" "$G" "${args[@]}" --path jeu -s "$ici/$2.gd" > "$ESSAIS/$1.txt" 2>&1
	[ $? = 124 ] && echo "ECHEC $1 coupé : trop long, pas fini" >> "$ESSAIS/$1.txt"
	echo $((SECONDS - debut)) > "$ESSAIS/$1.duree"
}
groupe() {         # fenêtre, combien à la fois
	local nom fichier fenetre duree ok variables
	while IFS='|' read -r nom fichier fenetre duree ok variables; do
		[ "$fenetre" = "$1" ] && voulu "$nom" || continue
		while (( $(jobs -rp | wc -l) >= $2 )); do wait -n; done
		essai "$nom" "$fichier" "$fenetre" "$duree" "$variables" < /dev/null &
	done <<< "$liste"
	wait
}

if voulu python; then python3 -m unittest discover -s outils/tests > "$ESSAIS/python.txt" 2>&1; fi
groupe non "$ENSEMBLE"; groupe oui 2; groupe seule 1

rate=0
while IFS='|' read -r nom fichier fenetre duree ok variables; do
	[ -n "$nom" ] && [ -f "$ESSAIS/$nom.txt" ] || continue
	n=$(grep -c '^OK' "$ESSAIS/$nom.txt"); e=$(grep -c ECHEC "$ESSAIS/$nom.txt"); mot="bon  "
	if (( e > 0 )) || grep -q "SCRIPT ERROR" "$ESSAIS/$nom.txt" || { [[ $ok =~ ^[0-9]+$ ]] && (( n != ok )); }; then mot="RATÉ "; rate=$((rate + 1)); fi
	[ "$ok" = - ] && [ "$mot" = "bon  " ] && continue
	echo "$mot $nom : $n OK (attendu : $ok), $e échec(s), $(cat "$ESSAIS/$nom.duree") s"; grep ECHEC "$ESSAIS/$nom.txt"
done <<< "$liste"
if compgen -G "$ESSAIS/murs?.txt" > /dev/null; then cat "$ESSAIS"/murs?.txt | python3 "$ici/sorties.py"; fi
if compgen -G "$ESSAIS/libre?.txt" > /dev/null; then cat "$ESSAIS"/libre?.txt | python3 "$ici/sorties.py" | sed "s/murs/murs sans limiteur/"; fi
[ -f "$ESSAIS/trajet.txt" ] && echo "Trajet : $(grep 'pos 16' "$ESSAIS/trajet.txt")"
if [ -f "$ESSAIS/python.txt" ]; then echo "Python : $(tail -1 "$ESSAIS/python.txt")"; grep -q "^OK" "$ESSAIS/python.txt" || rate=$((rate + 1)); fi
# Un essai qui coupe le jeu pendant que le moteur sonne laisse « resources still in use » : sans gravité.
grep -E "ERROR" "$ESSAIS"/*.txt | grep -vE "resources still in use at exit|leaked" | sed 's/^/Erreur dans /'
echo "$rate essai(s) raté(s), en $((SECONDS / 60)) min $((SECONDS % 60)) s. Détails : $ESSAIS"
(( rate == 0 ))
