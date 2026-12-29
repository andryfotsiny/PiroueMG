#!/usr/bin/env python3
"""
Associe chaque image réelle d'un MP4 à son horodatage (t_ns, horloge elapsedRealtime du téléphone).

Pourquoi : frames.csv liste les images que la caméra a *produites* (une ligne par capture), alors que
le MP4 contient seulement celles que l'encodeur a *acceptées* entre son démarrage et son arrêt.
CameraX n'indique pas laquelle est la première. Il y a donc quelques lignes en trop au début et à la fin.

Méthode :
  1. ffprobe donne le temps (pts) de chaque image du MP4  -> intervalles exacts entre images.
  2. Le décalage (nombre de lignes de frames.csv à ignorer au début) est trouvé en comparant le
     MOUVEMENT visible dans la vidéo avec la rotation mesurée par le gyroscope (même horloge).
     Le bon décalage est celui où les deux courbes se superposent.
  3. Pour chaque image : t_ns = ligne de frames.csv correspondante (ou temps vidéo si la ligne manque).

Usage :  python3 aligner_frames.py /sdcard/.../trajet_XXXX [--morceau 1] [--csv-mouvement] [--sortie DOSSIER]
(Copie du projet trajet-3d ; seule l'option --sortie a été ajoutée, pour ne pas écrire dans les originaux.)
Prérequis : ffmpeg + ffprobe dans le PATH. numpy est facultatif (accélère le calcul).
"""
import argparse
import bisect
import csv
import glob
import json
import math
import os
import re
import subprocess
import sys

try:
    import numpy as np
except ImportError:  # le script fonctionne sans, un peu plus lentement
    np = None

W, H = 64, 36                 # vidéo réduite en niveaux de gris pour mesurer le mouvement
TAIL_MAX = 8                  # images du MP4 qui peuvent ne pas avoir de ligne dans frames.csv (fin de morceau)
# Le contenu d'une image est daté au milieu de son exposition et de sa lecture : décalage c = exposition/2 + skew/2
# par rapport au t_ns du CSV. Si info.json contient ces mesures (application récente), on teste autour de c ;
# sinon on balaie 0..31 ms (moins d'une image, donc sans ambiguïté entre deux décalages voisins).
OFFSETS_DEFAUT_MS = (0, 8, 16, 24, 31)
MAX_CORR_IMAGES = 2500        # on corrèle sur les 2500 premières images (assez et rapide)


def sh(cmd):
    return subprocess.check_output(cmd, stderr=subprocess.DEVNULL)


def video_pts(path):
    """Liste triée des pts (en secondes) de toutes les images du MP4."""
    tb = sh(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=time_base",
             "-of", "default=nw=1:nk=1", path]).decode().strip()
    num, den = (int(x) for x in tb.split("/"))
    out = sh(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "packet=pts",
              "-of", "csv=p=0", path]).decode().split()
    pts = sorted(int(x) for x in out if re.fullmatch(r"-?\d+", x))
    return [p * num / den for p in pts], tb


def motion_signal(path, n_expected):
    """Mouvement moyen entre images successives (0 pour la première)."""
    base = ["ffmpeg", "-v", "error", "-i", path, "-vf", f"scale={W}:{H},format=gray",
            "-f", "rawvideo", "-pix_fmt", "gray", "-"]
    for passthrough in (["-fps_mode", "passthrough"], ["-vsync", "0"]):
        try:
            raw = sh(base[:-1] + passthrough + base[-1:])
            break
        except subprocess.CalledProcessError:
            raw = None
    if raw is None:
        sys.exit("ffmpeg n'a pas pu décoder la vidéo")
    sz = W * H
    n = len(raw) // sz
    if n != n_expected:
        print(f"  ! ffmpeg a décodé {n} images, ffprobe en annonce {n_expected}")
    if np is not None:
        a = np.frombuffer(raw[: n * sz], dtype=np.uint8).reshape(n, sz).astype(np.int16)
        m = [0.0] + np.abs(np.diff(a, axis=0)).mean(axis=1).tolist()
    else:
        fr = [raw[i * sz:(i + 1) * sz] for i in range(n)]
        m = [0.0] + [sum(abs(x - y) for x, y in zip(fr[j - 1], fr[j])) / sz for j in range(1, n)]
    return m


def read_frames_csv(trip):
    rows = []
    with open(os.path.join(trip, "frames.csv")) as f:
        for r in csv.DictReader(f):
            rows.append((int(r["image"]), int(r["morceau"]), int(r["t_ns"])))
    return rows


def read_offset_ms(trip):
    """Décalage physique c (ms) mesuré par l'application, ou None."""
    try:
        with open(os.path.join(trip, "info.json")) as f:
            segs = json.load(f).get("segments", [])
        exp = [s["exposition_moyenne_ms"] for s in segs if "exposition_moyenne_ms" in s]
        skw = [s["rolling_shutter_skew_moyen_ms"] for s in segs if "rolling_shutter_skew_moyen_ms" in s]
        if exp and skw:
            return sum(exp) / len(exp) / 2 + sum(skw) / len(skw) / 2
    except (OSError, ValueError, KeyError):
        pass
    return None


def read_events(trip):
    """{(evenement, raison): [t_ns, ...]} depuis evenements.csv (absent sur les anciens trajets)."""
    ev = {}
    try:
        with open(os.path.join(trip, "evenements.csv")) as f:
            for r in csv.DictReader(f):
                ev.setdefault((r["evenement"], r["raison"].split(" ")[0]), []).append(int(r["t_ns"]))
    except (OSError, ValueError, KeyError):
        pass
    return ev


def read_gyro(trip):
    t, g = [], []
    with open(os.path.join(trip, "sensors.csv")) as f:
        for r in csv.DictReader(f):
            if r["capteur"] == "gyro":
                t.append(int(r["t_ns"]))
                g.append(math.sqrt(float(r["x"]) ** 2 + float(r["y"]) ** 2 + float(r["z"]) ** 2))
    return t, g


def interp(gt, gm, t):
    k = bisect.bisect_left(gt, t)
    if k <= 0:
        return gm[0]
    if k >= len(gt):
        return gm[-1]
    f = (t - gt[k - 1]) / (gt[k] - gt[k - 1])
    return gm[k - 1] * (1 - f) + gm[k] * f


def pearson(a, b):
    n = len(a)
    ma, mb = sum(a) / n, sum(b) / n
    sa = math.sqrt(sum((x - ma) ** 2 for x in a))
    sb = math.sqrt(sum((y - mb) ** 2 for y in b))
    if sa == 0 or sb == 0:
        return 0.0
    return sum((x - ma) * (y - mb) for x, y in zip(a, b)) / (sa * sb)


def align_chunk(trip, video, k, rows, gt, gm, c_ms, events):
    path = os.path.join(trip, video)
    pts, tb = video_pts(path)
    N = len(pts)
    print(f"\n== {video} : {N} images dans le MP4 (base de temps {tb}), durée {pts[-1] - pts[0] + (pts[1] - pts[0]):.3f} s")

    idx = [i for i, r in enumerate(rows) if r[1] == k]
    if not idx:
        print("  aucune ligne de frames.csv pour ce morceau : impossible d'aligner")
        return []
    # lignes candidates : celles du morceau + les voisines "morceau 0" (avant le Start / après l'arrêt)
    lo, hi = idx[0], idx[-1]
    while lo > 0 and rows[lo - 1][1] == 0:
        lo -= 1
    while hi < len(rows) - 1 and rows[hi + 1][1] == 0:
        hi += 1
    R = rows[lo:hi + 1]
    T = [r[2] for r in R]
    dt = (T[-1] - T[0]) / max(1, len(T) - 1)
    print(f"  lignes de frames.csv candidates : {len(R)} (dont {sum(1 for r in R if r[1] == 0)} marquées morceau 0)")

    m = motion_signal(path, N)
    n_corr = min(N, MAX_CORR_IMAGES)

    def t_video(i0, j):          # temps de l'image j si la 1re image du MP4 est la ligne i0
        q = i0 + j
        return T[q] if q < len(T) else T[-1] + (q - len(T) + 1) * dt

    if c_ms is not None:
        offsets = sorted({round(c_ms * f, 1) for f in (0.6, 0.8, 1.0, 1.2, 1.4)})
        print(f"  décalage physique mesuré par l'application : {c_ms:.1f} ms (exposition/2 + lecture/2)")
    else:
        offsets = OFFSETS_DEFAUT_MS
        print("  pas de mesure d'exposition dans info.json : balayage 0..31 ms")

    scores = []
    for i0 in range(0, max(1, len(R) - N + TAIL_MAX + 1)):
        best = (-2.0, 0)
        for off in offsets:
            tm = [(t_video(i0, j - 1) + t_video(i0, j)) / 2 + off * 1e6 for j in range(1, n_corr)]
            c = pearson(m[1:n_corr], [interp(gt, gm, t) for t in tm])
            if c > best[0]:
                best = (c, off)
        scores.append((best[0], best[1], i0))
    scores.sort(reverse=True)
    (c1, off1, i0), second = scores[0], (scores[1] if len(scores) > 1 else (0.0, 0, -1))
    margin = c1 - second[0]
    mouv = max(m[1:]) - min(m[1:])
    if c1 >= 0.5 and margin >= 0.05:
        conf = "BONNE (mouvement vidéo et gyroscope superposés)"
    elif c1 >= 0.3:
        conf = "MOYENNE (peu de mouvement) : vérifier visuellement"
    else:
        conf = "FAIBLE (vidéo quasi immobile) : décalage non vérifié, secouez le téléphone 2 s au début d'un trajet de test"
        i0 = max(0, len(R) - N)   # repli : on suppose que le MP4 finit avec les lignes
    print(f"  décalage trouvé : le MP4 commence à la ligne {i0} de la fenêtre"
          f" (corrélation {c1:.3f} à +{off1} ms ; 2e meilleur i0={second[2]} : {second[0]:.3f})")
    print(f"  confiance : {conf}")
    tail_missing = max(0, i0 + N - len(R))
    print(f"  lignes ignorées au début : {i0} ; lignes ignorées à la fin : {max(0, len(R) - i0 - N)} ;"
          f" images du MP4 sans ligne (fin) : {tail_missing}")

    # Contrôle croisé avec evenements.csv : l'encodeur démarre APRÈS la demande de morceau, jamais avant.
    dem = events.get(("morceau_demande", video))
    if dem and not conf.startswith("FAIBLE"):
        t_first = T[min(i0, len(T) - 1)]
        prev = [d for d in dem if d <= t_first + 5e6]      # tolérance 5 ms
        if not prev:
            conf = "INCOHÉRENTE : la 1re image retenue précède la demande de démarrage du morceau (impossible), décalage à rejeter"
            print(f"  confiance : {conf}")
        else:
            lag = (t_first - max(prev)) / 1e6
            print(f"  première image du MP4 = {lag:.0f} ms après la demande de démarrage du morceau")
            if lag > 3000:
                print("  ! délai > 3 s entre la demande et la première image : à vérifier")

    out = []
    max_dev = 0.0
    dropped = 0
    t0_pts = pts[0]
    for j in range(N):
        q = i0 + j
        t_pts = T[i0] + (pts[j] - t0_pts) * 1e9
        if q < len(R) and abs(T[q] - t_pts) <= dt / 2:
            t, src, line = T[q], "csv", R[q][0]
        else:
            t, src, line = t_pts, "temps_video", (R[q][0] if q < len(R) else "")
        dev = (t - t_pts) / 1e6
        max_dev = max(max_dev, abs(dev))
        out.append([video, j, f"{pts[j]:.6f}", int(round(t)), src, line, f"{dev:.3f}"])
    gaps = sum(1 for a, b in zip(pts, pts[1:]) if (b - a) * 1e9 > 1.5 * dt)
    print(f"  cohérence interne ligne CSV / temps vidéo : {max_dev:.2f} ms max (ne prouve PAS le décalage : seule la "
          f"corrélation le fait) ; trous (images perdues) dans le MP4 : {gaps}")
    if os.environ.get("ALIGN_MOTION_CSV") or ARGS.csv_mouvement:
        p = os.path.join(ARGS.sortie, f"mouvement_{os.path.splitext(video)[0]}.csv")
        with open(p, "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["image_video", "t_ns", "mouvement_video", "gyro_rad_s"])
            for j in range(1, N):
                tm = (t_video(i0, j - 1) + t_video(i0, j)) / 2 + off1 * 1e6
                w.writerow([j, int(tm), f"{m[j]:.4f}", f"{interp(gt, gm, tm):.4f}"])
        print(f"  courbes écrites dans {p} (à tracer : mouvement_video et gyro_rad_s doivent se superposer)")
    return out


def main():
    global ARGS
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("trajet", help="dossier du trajet (contient frames.csv, sensors.csv, video_NNN.mp4)")
    ap.add_argument("--morceau", type=int, help="un seul morceau (ex. 1)")
    ap.add_argument("--csv-mouvement", action="store_true", help="écrit les courbes vidéo/gyro pour contrôle visuel")
    ap.add_argument("--sortie", help="dossier où écrire les résultats (défaut : le dossier du trajet)")
    ARGS = ap.parse_args()
    ARGS.sortie = ARGS.sortie or ARGS.trajet
    os.makedirs(ARGS.sortie, exist_ok=True)
    trip = ARGS.trajet
    videos = sorted(os.path.basename(p) for p in glob.glob(os.path.join(trip, "video_*.mp4")))
    if ARGS.morceau:
        videos = [v for v in videos if int(re.search(r"(\d+)", v).group(1)) == ARGS.morceau]
    if not videos:
        sys.exit("aucune vidéo trouvée")
    rows = read_frames_csv(trip)
    gt, gm = read_gyro(trip)
    c_ms = read_offset_ms(trip)
    events = read_events(trip)
    allrows = []
    for v in videos:
        k = int(re.search(r"video_(\d+)", v).group(1))
        allrows += align_chunk(trip, v, k, rows, gt, gm, c_ms, events)
    dest = os.path.join(ARGS.sortie, "frames_alignees.csv")
    with open(dest, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["video", "image_video", "pts_s", "t_ns", "source_t_ns", "ligne_frames_csv", "ecart_ms"])
        w.writerows(allrows)
    print(f"\n{len(allrows)} images écrites dans {dest}")


ARGS = None
if __name__ == "__main__":
    main()
