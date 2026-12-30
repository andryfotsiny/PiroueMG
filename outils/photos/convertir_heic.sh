#!/bin/bash
# Convertit des photos .heic du téléphone en .jpg, sans GPS. Les originaux ne sont pas modifiés.
# Fedora ne sait pas lire ce format : c'est Blender qui décode les carreaux de la photo.
# Usage : BLENDER=chemin/blender outils/photos/convertir_heic.sh dossier_sortie photo1.heic photo2.heic ...
set -euo pipefail
ici=$(cd "$(dirname "$0")" && pwd); sortie=$1; shift; mkdir -p "$sortie"
for photo in "$@"; do
  nom=$(basename "${photo%.*}"); tmp=$(mktemp -d)
  infos=$(ffprobe -hide_banner "$photo" 2>&1)
  taille=$(grep -m1 "Tile Grid" <<<"$infos" | grep -oE "[0-9]{3,}x[0-9]{3,}")
  angle=$(grep -m1 -oE "rotation of -?[0-9]+" <<<"$infos" | grep -oE -- "-?[0-9]+$" || echo 0)
  liste=$(ffprobe -v error -show_entries stream=index,width -of csv=p=0 "$photo" | cut -d, -f1,2 | sort -t, -nu -k1,1)
  cote=$(cut -d, -f2 <<<"$liste" | sort -n | uniq -c | sort -rn | awk 'NR==1{print $2}')
  options=(); for i in $(awk -F, -v c="$cote" '$2==c{print $1}' <<<"$liste"); do
    options+=(-map "0:$i" -c copy -f hevc "$tmp/$(printf %04d "$i").hevc"); done
  ffmpeg -v error -y -i "$photo" "${options[@]}"
  cat "$tmp"/*.hevc > "$tmp/tout.h265"
  ffmpeg -v error -y -r 25 -f hevc -i "$tmp/tout.h265" -c copy -tag:v hvc1 "$tmp/tout.mp4" 2>/dev/null
  "${BLENDER:-blender}" --background --factory-startup --python-exit-code 1 --python "$ici/lire_carreaux.py" -- "$tmp/tout.mp4" "$tmp" "$cote" >/dev/null 2>&1
  colonnes=$(( (${taille%x*} + cote - 1) / cote ))
  magick montage "$tmp"/t_*.jpg -tile "${colonnes}x" -geometry +0+0 miff:- |
    magick - -crop "$taille+0+0" +repage -resize 3000x3000 -rotate "$(( -angle ))" -strip -quality 92 "$sortie/$nom.jpg"
  echo "$nom.jpg $(magick identify -format %wx%h "$sortie/$nom.jpg")"; rm -rf "$tmp"
done
