"""Dessine la carte et le profil des 5 km dans build/captures/ (jamais sur GitHub)."""
import numpy as np
from route_osm import LONGUEUR, extraire, metres

r = extraire(); P, S, m = r["P"], r["S"], r["m"]; k = m <= LONGUEUR
ici = lambda d: (float(np.interp(d, S, P[:, 0])), float(np.interp(d, S, P[:, 1])))
R = np.array([ici(d) for d in np.arange(0, LONGUEUR + 1, 10)])
x0, x1, y0, y1 = R[:, 0].min() - 250, R[:, 0].max() + 250, R[:, 1].min() - 330, R[:, 1].max() + 330
L = 2000; e = L / (x1 - x0); H = (y1 - y0) * e
X = lambda q: ((q[0] - x0) * e, (y1 - q[1]) * e + 90)
def forme(Q, style, ferme=False): return '<path d="M%s%s" %s/>' % (" L".join("%.1f %.1f" % X(q) for q in Q), "Z" if ferme else "", style)
def txt(x, y, s, t=24, c="#1f1f1d", a="start", g="normal"): return f'<text x="{x:.0f}" y="{y:.0f}" font-size="{t}" fill="{c}" text-anchor="{a}" font-weight="{g}" font-family="Noto Sans,DejaVu Sans,sans-serif" paint-order="stroke" stroke="#fbfaf6" stroke-width="5">{s}</text>'
fond, eau, rues, toits = [], [], [], []
for w in r["el"]:
    if w["type"] != "way" or "geometry" not in w: continue
    t = w["tags"] if "tags" in w else {}; Q = [metres(q["lat"], q["lon"], r["o"]) for q in w["geometry"]]
    if "building" in t: toits.append(forme(Q, 'fill="#8d4a37"', True))
    elif t.get("landuse") == "forest": fond.append(forme(Q, 'fill="#a9c99a"', True))
    elif t.get("crop") == "rice": fond.append(forme(Q, 'fill="#dbe58c"', True))
    elif t.get("landuse") == "farmland": fond.append(forme(Q, 'fill="#efe3bd"', True))
    elif t.get("natural") == "water": eau.append(forme(Q, 'fill="#86b6e8"', True))
    elif "waterway" in t: eau.append(forme(Q, 'fill="none" stroke="#5a98d8" stroke-width="%d"' % (5 if t["waterway"] == "river" else 2)))
    elif "highway" in t and t.get("ref") != "N 7": rues.append(forme(Q, 'fill="none" stroke="#b5b1a6" stroke-width="2"'))
s = fond + eau + rues + toits + [forme(P, 'fill="none" stroke="#77746b" stroke-width="5"'), forme(R, 'fill="none" stroke="#fff" stroke-width="14"'), forme(R, 'fill="none" stroke="#d03b3b" stroke-width="8"')]
for i in range(11):
    x, y = X(ici(i * 500)); s += [f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{11 if i % 2 == 0 else 7}" fill="#fff" stroke="#1f1f1d" stroke-width="4"/>', txt(x, y - 24, "%s km" % str(i / 2).replace(".", ",").replace(",0", ""), 26, a="middle", g="bold")]
x, y = X(ici(0)); s.append(txt(20, y + 48, "DÉPART Ampopoka", 26, g="bold"))
for d, n in ((964, "pont 16 m"), (3647, "pont 42 m"), (4614, "pont 191 m")): x, y = X(ici(d)); s.append(txt(x + 8, y + 44, n, 22))
for d, n in ((3521, "Sendrinalina"), (4213, "Ankijàna")): x, y = X(ici(d)); s.append(txt(x, y + 80, n, 24, "#52514e", "middle"))
cadre = f'<clipPath id="c"><rect x="0" y="90" width="{L}" height="{H:.0f}"/></clipPath>'
yl = H + 90
leg = [txt(30, 58, "RN7, d'Ampopoka vers Ambalakely : les 5 premiers km", 36, g="bold")]
for i, (c, n) in enumerate((("#d03b3b", "route du jeu"), ("#8d4a37", "bâtiments"), ("#dbe58c", "rizières"), ("#efe3bd", "autres cultures"), ("#a9c99a", "bois"), ("#5a98d8", "eau"), ("#b5b1a6", "petites routes"))):
    leg += [f'<rect x="{30 + i * 235}" y="{yl + 18:.0f}" width="28" height="24" fill="{c}"/>', txt(66 + i * 235, yl + 39, n, 24)]
leg += [f'<path d="M{L - 330} {yl + 32:.0f}h{500 * e:.0f}" stroke="#1f1f1d" stroke-width="4"/>', txt(L - 330 + 250 * e, yl + 66, "500 m", 22, a="middle")]
# profil : la hauteur est grossie, c'est écrit dessus
yp, hp, xg, lg = yl + 150, 330, 110, L - 160
bas, haut = 1060, 1100; ux = lambda d: xg + d / LONGUEUR * lg; uy = lambda a: yp + hp - (a - bas) / (haut - bas) * hp
q = [txt(30, yp - 40, "Altitude de la route, en mètres (hauteur grossie %d fois)" % round((hp / (haut - bas)) / (lg / LONGUEUR)), 30, g="bold")]
for a in range(bas, haut + 1, 10): q += [f'<path d="M{xg} {uy(a):.0f}h{lg}" stroke="#e1e0d9" stroke-width="2"/>', txt(xg - 14, uy(a) + 8, a, 22, "#52514e", "end")]
for i in range(11): q.append(txt(ux(i * 500), yp + hp + 36, "%s km" % str(i / 2).replace(".", ",").replace(",0", ""), 22, "#52514e", "middle"))
tr = lambda v: "M" + " L".join("%.1f %.1f" % (ux(a), uy(b)) for a, b in zip(m[k], v[k]))
q += [f'<path d="{tr(r["brut"])}" fill="none" stroke="#a5a39b" stroke-width="2"/>', f'<path d="{tr(r["doux"])}" fill="none" stroke="#2a78d6" stroke-width="5"/>']
q += [f'<path d="M{L - 760} {yp - 50}h50" stroke="#a5a39b" stroke-width="2"/>', txt(L - 700, yp - 42, "satellite, brut", 24), f'<path d="M{L - 440} {yp - 50}h50" stroke="#2a78d6" stroke-width="5"/>', txt(L - 380, yp - 42, "lissé, pour le jeu", 24)]
T = yp + hp + 110
q.append(txt(30, T - 24, "© les contributeurs d'OpenStreetMap (ODbL). Altitude : Copernicus DEM GLO-30, © DLR 2010-2014 et © Airbus 2014-2018, fourni par l'UE et l'ESA.", 22, "#52514e"))
open("build/captures/route_5km.svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{L}" height="{T:.0f}">{cadre}<rect width="100%" height="100%" fill="#fbfaf6"/><g clip-path="url(#c)">{"".join(s)}</g>{"".join(leg + q)}</svg>')
