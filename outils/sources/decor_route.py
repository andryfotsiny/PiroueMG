"""Le décor de la RN7 d'après OpenStreetMap, en mètres. Utilisé par preparer_route.py.

Placés par OpenStreetMap : bâtiments, bois, rangées d'arbres, rizières, cultures, eau, petites routes.
Estimés : hauteur et sorte des maisons, place exacte de chaque arbre, largeur des ruisseaux et des chemins, buissons isolés,
bornes et poteaux du bord (aucun n'est dans OpenStreetMap).
"""
import collections
import math
import random

import numpy as np

AUTOUR_DECOR = 300.0          # m : au-delà, seul le relief est dessiné
SOLS = {"herbe": 0, "riz": 1, "culture": 2, "bois": 3, "village": 4}
CHEMINS = {"tertiary": 5.0, "unclassified": 4.0, "residential": 4.0, "service": 3.5, "track": 3.0, "path": 1.4, "footway": 1.4}
EUCALYPTUS, JEUNE, ROND, BUISSON = range(4)
TOIT, PLATE, HANGAR = range(3)


def contours(e):
    """Un ou plusieurs contours fermés (lat, lon) d'un objet."""
    if "geometry" in e:
        return [[(q["lat"], q["lon"]) for q in e["geometry"] if q]]
    bouts = [[(q["lat"], q["lon"]) for q in m["geometry"] if q] for m in e.get("members", []) if m.get("role") == "outer" and m.get("geometry")]
    faits = []
    while bouts:                                    # met les morceaux bout à bout
        c = bouts.pop()
        while c[0] != c[-1]:
            suite = next((b for b in bouts if c[-1] in (b[0], b[-1])), None)
            if suite is None: break
            bouts.remove(suite); c += suite[1:] if suite[0] == c[-1] else suite[-2::-1]
        if c[0] == c[-1]: faits.append(c)
    return faits


def dedans(X, Y, Q):
    """Vrai pour chaque point (X, Y) dans le contour Q."""
    r = np.zeros(X.shape, bool); boite = (X >= Q[:, 0].min()) & (X <= Q[:, 0].max()) & (Y >= Q[:, 1].min()) & (Y <= Q[:, 1].max())
    if not boite.any(): return r
    x, y = X[boite], Y[boite]; s = np.zeros(x.shape, bool)
    for (x0, y0), (x1, y1) in zip(Q, np.roll(Q, -1, 0)):
        if y0 != y1: s ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
    r[boite] = s; return r


def densifier(Q, pas):
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(Q, axis=0).T))]); n = max(2, int(s[-1] / pas) + 1); d = np.linspace(0, s[-1], n)
    return np.stack([np.interp(d, s, Q[:, 0]), np.interp(d, s, Q[:, 1])], 1)


def rectangle(Q):
    """Le plus petit rectangle posé sur un côté du bâtiment : centre, longueur, largeur, angle."""
    meilleur = None
    for v in np.diff(Q, axis=0):
        if np.hypot(*v) < .5: continue
        a = math.atan2(v[1], v[0]); R = np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]); q = Q @ R.T
        bas, haut = q.min(0), q.max(0); aire = np.prod(haut - bas)
        if meilleur is None or aire < meilleur[0]: meilleur = (aire, (bas + haut) / 2 @ R, haut - bas, a)
    if meilleur is None: return None
    _, c, (l, w), a = meilleur
    return (c, l, w, a) if l >= w else (c, w, l, a + math.pi / 2)


class Decor:
    def __init__(self, el, vers_metres, Q, xs, ys, D, sur_pont):
        self.el, self.m, self.Q, self.xs, self.ys, self.D, self.sur_pont = el, vers_metres, Q, xs, ys, D, sur_pont
        self.X, self.Y = np.meshgrid(xs, ys); self.sol = np.zeros(D.shape, int); self.riviere = np.full(D.shape, np.nan)
        self.hasard = random.Random(2026); self.compte = collections.Counter()

    def plan(self, c): return np.array([self.m(*q) for q in c])

    def loin(self, p): return float(np.hypot(*(self.Q - p).T).min())

    def sols(self):
        for quoi in ("village", "culture", "bois", "riz"):          # le dernier gagne
            for e in self.el:
                t = e.get("tags", {}); u = t.get("landuse")
                sorte = {"residential": "village", "forest": "bois", "farmland": "riz" if t.get("crop") == "rice" else "culture", "vineyard": "culture"}.get(u)
                if t.get("natural") == "wood": sorte = "bois"
                if sorte != quoi: continue
                for c in contours(e):
                    if len(c) > 3: self.sol[dedans(self.X, self.Y, self.plan(c))] = SOLS[quoi]

    def eau(self, F, G):
        """Creuse le lit des rivières et rend la hauteur de l'eau. Les lignes d'OpenStreetMap vont vers l'aval."""
        lignes = [(self.plan(contours(e)[0]), e["tags"]["waterway"]) for e in self.el if e.get("tags", {}).get("waterway") in ("river", "stream") and "geometry" in e]
        surface = np.zeros(F.shape, bool)
        for e in self.el:
            if e.get("tags", {}).get("natural") == "water":
                for c in contours(e):
                    if len(c) > 3: surface |= dedans(self.X, self.Y, self.plan(c))
        # d'amont en aval, une ligne après l'autre
        jointes = []
        while lignes:
            q, s = lignes.pop()
            for _ in range(200):
                i = next((i for i, (b, sb) in enumerate(lignes) if sb == s and (np.allclose(b[0], q[-1]) or np.allclose(b[-1], q[0]))), None)
                if i is None: break
                b, _s = lignes.pop(i); q = np.vstack([q, b[1:]]) if np.allclose(b[0], q[-1]) else np.vstack([b, q[1:]])
            jointes.append((q, s))
        proche = np.full(F.shape, np.inf); niveau = np.full(F.shape, np.nan); demi = np.full(F.shape, 0.0)
        pas = self.xs[1] - self.xs[0]
        for q, s in jointes:
            p = densifier(q, 5.0); bon = (p[:, 0] > self.xs[0]) & (p[:, 0] < self.xs[-1]) & (p[:, 1] > self.ys[0]) & (p[:, 1] < self.ys[-1]); p = p[bon]
            if len(p) < 3: continue
            j, i = ((p[:, 1] - self.ys[0]) / pas).round().astype(int), ((p[:, 0] - self.xs[0]) / pas).round().astype(int)
            h = G[j, i]; w = 15; h = np.convolve(np.pad(h, w, "edge"), np.ones(2 * w + 1) / (2 * w + 1), "valid"); h = h[::-1] if (envers := h[-1] > h[0] + 1) else h
            h = (np.minimum.accumulate(h) + np.maximum.accumulate(h[::-1])[::-1]) / 2; h = h[::-1] if envers else h          # l'eau ne remonte jamais
            zone = (self.X > p[:, 0].min() - 90) & (self.X < p[:, 0].max() + 90) & (self.Y > p[:, 1].min() - 90) & (self.Y < p[:, 1].max() + 90)
            x, y = self.X[zone], self.Y[zone]; d = np.empty(len(x)); k = np.empty(len(x), int)
            for a in range(0, len(x), 4000):
                e = np.hypot(x[a:a+4000, None] - p[:, 0], y[a:a+4000, None] - p[:, 1]); k[a:a+4000] = e.argmin(1); d[a:a+4000] = e.min(1)
            mieux = d < proche[zone]
            for tab, v in ((proche, d), (niveau, h[k]), (demi, np.full(len(x), 8.0 if s == "river" else 7.2))):
                t = tab[zone]; t[mieux] = v[mieux]; tab[zone] = t
        libre = (self.D > 15) | self.sur_pont
        mouille = ((proche < demi) | (surface & (proche < 90))) & libre
        t = np.clip((proche - demi) / 18, 0, 1); berge = (proche < demi + 18) & ~mouille & libre
        F[mouille] = np.minimum(F, niveau - 1.2)[mouille]
        F[berge] = np.maximum(np.minimum(F, niveau * (1 - t) + F * t), niveau + .15)[berge]
        self.sol[mouille] = 0; self.niveau = niveau - .35
        def grossir(A):
            B = A.copy(); B[1:] |= A[:-1]; B[:-1] |= A[1:]; C = B.copy(); C[:, 1:] |= B[:, :-1]; C[:, :-1] |= B[:, 1:]; return C
        rive = grossir(grossir(mouille)) & ~mouille & libre & np.isfinite(niveau); F[rive] = np.maximum(F, niveau + .15)[rive]          # l'eau s'arrête contre le sol
        voisin = mouille[:-1, :-1] | mouille[1:, :-1] | mouille[:-1, 1:] | mouille[1:, 1:]
        plein = np.isfinite(niveau); plein = plein[:-1, :-1] & plein[1:, :-1] & plein[:-1, 1:] & plein[1:, 1:]
        self.cases = np.argwhere(voisin & plein); self.mouille = mouille
        return F

    def chemins(self):
        r = []
        for e in self.el:
            t = e.get("tags", {})
            if e["type"] != "way" or t.get("highway") not in CHEMINS or t.get("ref") == "N 7" or t.get("bridge"): continue
            p = densifier(self.plan(contours(e)[0]), 6.0); d = np.array([self.loin(q) for q in p]); bon = d < AUTOUR_DECOR - 20; bout = []
            for q, dd, b in zip(p, d, bon):
                if b: bout.append((*q, dd))
                if not b or q is p[-1]:
                    if len(bout) > 1: r.append((CHEMINS[t["highway"]], int(t.get("surface") in ("asphalt", "paved", "concrete")), np.array(bout)))
                    bout = []
            if len(bout) > 1: r.append((CHEMINS[t["highway"]], int(t.get("surface") in ("asphalt", "paved", "concrete")), np.array(bout)))
        self.voies = r; return r

    def maisons(self):
        r = []
        for e in self.el:
            if "building" not in e.get("tags", {}): continue
            for c in contours(e):
                q = self.plan(c)
                if len(q) < 4 or self.loin(q.mean(0)) > AUTOUR_DECOR: continue
                b = rectangle(q)
                if b is None or b[1] * b[2] < 6: self.compte["trop petites"] += 1; continue
                (x, y), l, w, a = b
                if min(self.loin(v) for v in densifier(q, 2.0)) < 4.2: self.compte["sur la route"] += 1; continue
                v = self.Q[np.hypot(*(self.Q - (x, y)).T).argmin()] - (x, y)
                if v @ (math.sin(a), -math.cos(a)) < 0: a += math.pi          # la porte regarde la route
                h = self.hasard.random(); s = HANGAR if l * w > 190 or l > 20 else TOIT if l * w > 28 and h < .6 else PLATE
                r.append((s, x, y, l, w, a, self.hasard.uniform(.92, 1.12), self.hasard.randrange(4))); self.compte["maisons"] += 1
        self.toits = np.array([(m[1], m[2], max(m[3], m[4]) / 2) for m in r]); return r

    def libre(self, x, y, marge):
        if self.toits.size and (np.hypot(self.toits[:, 0] - x, self.toits[:, 1] - y) < self.toits[:, 2] + marge).any(): return False
        for l, _, p in self.voies:
            if (np.hypot(p[:, 0] - x, p[:, 1] - y) < l / 2 + 2.5).any(): return False
        i, j = int((x - self.xs[0]) / (self.xs[1] - self.xs[0])), int((y - self.ys[0]) / (self.ys[1] - self.ys[0]))
        return not self.mouille[j:j + 2, i:i + 2].any()

    def case(self, x, y): return int(round((y - self.ys[0]) / (self.ys[1] - self.ys[0]))), int(round((x - self.xs[0]) / (self.xs[1] - self.xs[0])))

    def arbres(self):
        r = []; h = self.hasard
        def planter(s, x, y, marge=1.5, taille=None):
            if self.libre(x, y, marge): r.append((s, x, y, taille or h.uniform(.7, 1.2))); return True
        for j, i in np.argwhere(self.sol == SOLS["bois"]):          # une chance par case de 10 m : serré au bord, clair au loin
            d = self.D[j, i]
            if 9 < d < AUTOUR_DECOR and h.random() < (.85 if d < 60 else .33):
                x, y = self.xs[i] + h.uniform(-5, 5), self.ys[j] + h.uniform(-5, 5); q = h.random()
                if self.loin((x, y)) > 8.5 and planter(EUCALYPTUS if q < .55 else JEUNE if q < .85 else ROND, x, y): self.compte["arbres des bois"] += 1
        for e in self.el:
            t = e.get("tags", {})
            if t.get("natural") == "tree_row" and "geometry" in e:
                for x, y in densifier(self.plan(contours(e)[0]), 7.0):
                    if 7 < self.loin((x, y)) < AUTOUR_DECOR and planter(JEUNE, x, y): self.compte["arbres en rang"] += 1
            if t.get("natural") == "tree" and "lat" in e:
                x, y = self.m(e["lat"], e["lon"])
                if 7 < self.loin((x, y)) < AUTOUR_DECOR and planter(ROND, x, y): self.compte["arbres seuls"] += 1
        for mx, my, rayon in self.toits:                              # estimé : un arbre pour trois maisons
            if h.random() < .33:
                a = h.uniform(0, math.tau); x, y = mx + math.cos(a) * (rayon + 4), my + math.sin(a) * (rayon + 4)
                if 9 < self.loin((x, y)) and planter(ROND, x, y): self.compte["près des maisons (estimé)"] += 1
        for i in range(0, len(self.Q) - 1, 5):                       # estimé : buissons et rares arbres au bord
            v = self.Q[i + 1] - self.Q[i]; n = np.array([v[1], -v[0]]) / np.hypot(*v)
            for c in (-1, 1):
                x, y = self.Q[i] + n * c * (8.5 + 45 * h.random() ** 1.5) + v * h.uniform(-2, 2); j, k = self.case(x, y)
                if self.loin((x, y)) > 8 and self.sol[j, k] in (0, 2, 4) and not self.sur_pont[j, k] and planter(BUISSON if h.random() < .8 else JEUNE, x, y): self.compte["bord de route (estimé)"] += 1
        return r

    def reperes(self):
        """Estimés : une borne tous les 50 m de chaque côté, en quinconce, et un poteau tous les 45 m à gauche. [sorte, point de route, côté, écart]"""
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(self.Q, axis=0).T))]); r = []
        for sorte, pas, debut, cote, ecart in ((0, 50, 0, 1, 4.1), (0, 50, 25, -1, 4.1), (1, 45, 12, -1, 6.6)):
            for d in np.arange(debut, s[-1], pas):
                i = min(int(np.searchsorted(s, d)), len(self.Q) - 2); v = self.Q[i + 1] - self.Q[i]; x, y = self.Q[i] + np.array([v[1], -v[0]]) / np.hypot(*v) * cote * ecart
                j, k = self.case(x, y)
                if not self.sur_pont[max(j - 1, 0):j + 2, max(k - 1, 0):k + 2].any() and self.loin((x, y)) > ecart - .5 and self.libre(x, y, .4):
                    r.append((sorte, i, cote, ecart, x, y)); self.compte["poteaux (estimé)" if sorte else "bornes (estimé)"] += 1
        return r

    def ranger(self, cases, zero):
        """Tout, rangé par morceau de sol : « colonne,ligne » -> listes de nombres."""
        T = collections.defaultdict(lambda: {"maisons": [], "arbres": [], "eau": [], "chemins": [], "reperes": []}); pas = self.xs[1] - self.xs[0]; r2 = lambda v: round(float(v), 2)
        cle = lambda x, y: "%d,%d" % ((x - self.xs[0]) // (pas * cases), (y - self.ys[0]) // (pas * cases))
        for s, x, y, l, w, a, h, c in self.maisons_faites: T[cle(x, y)]["maisons"] += [s, r2(x), r2(y), r2(l), r2(w), round(a, 3), r2(h), c, int(self.loin((x, y)) < 170)]
        for s, x, y, t in self.arbres_faits: T[cle(x, y)]["arbres"] += [s, r2(x), r2(y), r2(t)]
        for s, i, c, e, x, y in self.reperes_faits: T[cle(x, y)]["reperes"] += [s, i, c, e]
        for l, c in self.cases:
            T["%d,%d" % (c // cases, l // cases)]["eau"] += [int(c), int(l)] + [int(round((self.niveau[b, a] - zero) * 100)) for a, b in ((c, l), (c + 1, l), (c + 1, l + 1), (c, l + 1))]
        for large, dur, p in self.voies:
            for a, b, c, d in zip([p[0]] + list(p[:-2]), p[:-1], p[1:], list(p[2:]) + [p[-1]]):
                if max(b[2], c[2]) < 5.5: continue                   # déjà sous la terre du bord
                u, v = c[:2] - a[:2], d[:2] - b[:2]; u /= np.hypot(*u); v /= np.hypot(*v)
                T[cle(*b[:2])]["chemins"] += [dur, r2(large), r2(b[0]), r2(b[1]), r2(-u[1]), r2(u[0]), r2(c[0]), r2(c[1]), r2(-v[1]), r2(v[0])]
        return dict(T)

    def tout(self, F, G):
        self.sols(); F = self.eau(F, G); self.chemins(); self.maisons_faites = self.maisons(); self.arbres_faits = self.arbres(); self.reperes_faits = self.reperes(); return F
