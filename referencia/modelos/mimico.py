#!/usr/bin/env python3
# O mímico (M24): o baú do jogo, face por face, com a tampa presa numa dobradiça, e a boca escondida entre ela e a caixa. Fechado, só se vê o baú. Escreve assets/modelos/mimico.glb: python3 referencia/modelos/mimico.py
import json, struct
from math import cos, sin, tau
from pathlib import Path
import pele
from pele import ponto, face, tubo, grava, OSSOS as O, CORES, ACESOS

DOBRA = (0, .470, -.285)
O.update({"caixa": (None, (0, 0, 0)), "tampa": ("caixa", DOBRA), "dentes_c": ("tampa", (0, .484, 0)), "dentes_b": ("caixa", (0, .484, 0)),
    "lingua_1": ("caixa", (0, .492, .02)), "lingua_2": ("lingua_1", (0, .505, .17)), "lingua_3": ("lingua_2", (0, .505, .33)), "lingua_4": ("lingua_3", (0, .505, .47)),
    "olho_e": ("caixa", (.150, .495, -.120)), "olho_d": ("caixa", (-.150, .495, -.120))})
for n, (x, z) in {"pe_1": (.352, .25), "pe_2": (-.352, .25), "pe_3": (.352, -.25), "pe_4": (-.352, -.25)}.items(): O[n] = ("caixa", (x, .085, z))
CORES.update(goela="#5a1420", goela_e="#33090f", dente="#f4ecd6", lingua="#d9566e", lingua_c="#f0869a", olho="#ffd34a", pupila="#1b0f12", brilho="#ffffff")
ACESOS.update(olho=1.6)
# ---------- o baú de sempre, tirado do GLB dele
b = (Path(__file__).resolve().parents[2] / "assets/modelos/bau.glb").read_bytes(); n = struct.unpack("<I", b[12:16])[0]; g = json.loads(b[20:20 + n]); buf = b[28 + n:]
def le(k):
    a = g["accessors"][k]; v = g["bufferViews"][a["bufferView"]]; q = {"VEC3": 3, "SCALAR": 1}[a["type"]]; f, t = {5126: ("f", 4), 5123: ("H", 2), 5125: ("I", 4)}[a["componentType"]]; de = v.get("byteOffset", 0) + a.get("byteOffset", 0); passo = v.get("byteStride", q * t)
    return [struct.unpack_from("<%d%s" % (q, f), buf, de + i * passo) for i in range(a["count"])]
def srgb(c): return c * 12.92 if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055
for m in g["materials"]: CORES[m["name"]] = "#%02x%02x%02x" % tuple(round(255 * srgb(c)) for c in m["pbrMetallicRoughness"]["baseColorFactor"][:3])
PES = {"pe": "pe_1", "pe_esp": "pe_2", "pe_t": "pe_3", "pe_t_esp": "pe_4"}
def gira(p, r):  # só o buraco da fechadura vem girado: 90 graus em x
    return (p[0], -p[2], p[1]) if r else p
for no in g["nodes"]:
    if "mesh" not in no: continue
    t = no.get("translation", (0, 0, 0)); prim = g["meshes"][no["mesh"]]["primitives"][0]; ps = [tuple(q + d for q, d in zip(gira(p, no.get("rotation")), t)) for p in le(prim["attributes"]["POSITION"])]; idx = [i[0] for i in le(prim["indices"])] if "indices" in prim else list(range(len(ps))); mat = g["materials"][prim["material"]]["name"]
    for k in range(0, len(idx), 3):
        tri = [ps[i] for i in idx[k:k + 3]]; nome = no["name"]
        if nome == "tampa" or nome.startswith("cinta") and min(p[1] for p in tri) >= .47: o = "tampa"
        elif nome.startswith("cinta") and max(p[1] for p in tri) > .49:   # a cinta passa da caixa pra tampa: corta na boca
            for corta, osso in ((False, "caixa"), (True, "tampa")): face(mat, *[ponto(p[0], max(p[1], .486) if corta else min(p[1], .478), p[2], osso) for p in tri])
            continue
        elif nome in ("fecho", "buraco"): o = "tampa"   # o fecho abre com ela, como queixo
        else: o = PES.get(nome, "caixa")
        face(mat, *[ponto(*p, o) for p in tri])
# ---------- a boca: o céu na tampa, o chão na caixa
for y, o, m in ((.4865, "caixa", "goela"), (.4835, "tampa", "goela_e")):
    q = [ponto(x, y, z, o) for x, z in ((-.40, -.28), (.40, -.28), (.40, .285), (-.40, .285))]; face(m, *q); face(m, *q[::-1])
def dente(x, z, h, r, o, pra):  # pra = -1 da tampa pra baixo, 1 da caixa pra cima
    y = .4835 if pra < 0 else .4865; a = [ponto(x + r * cos(tau * k / 4 + .78), y, z + r * sin(tau * k / 4 + .78), o) for k in range(4)]; t = ponto(x * .97, y + pra * h, z * .97, o)
    for k in range(4): face("dente", a[k], a[(k + 1) % 4], t); face("dente", a[(k + 1) % 4], a[k], t)
for k in range(7):
    x = -.345 + k * .115; dente(x, .262, .125 if k in (1, 5) else .080, .036, "dentes_c", -1)
    if k < 6: dente(x + .0575, .250, .115 if k in (0, 5) else .070, .034, "dentes_b", 1)
for s in (1, -1):
    for k in range(3): dente(s * .372, .14 - k * .135, .070, .032, "dentes_c", -1); dente(s * .362, .07 - k * .135, .060, .030, "dentes_b", 1)
# ---------- a língua, chata e comprida, e os dois olhos lá no fundo
ys = [(.498, -.06, .085), (.503, .06, .105), (.505, .17, .110), (.505, .33, .105), (.505, .47, .085)]
dono = ["lingua_1", "lingua_1", "lingua_2", "lingua_3", "lingua_4"]; aneis = []
for (y, z, w), o in zip(ys, dono): aneis.append([ponto(x, y + dy, z, o) for x, dy in ((-w, 0), (-w * .5, .018), (0, .008), (w * .5, .018), (w, 0), (0, -.016))])
for a, c in zip(aneis, aneis[1:]):
    for k in range(6): q = (k + 1) % 6; face("lingua_c" if k in (1, 2) else "lingua", a[k], c[k], c[q], a[q]); face("lingua_c" if k in (1, 2) else "lingua", a[q], c[q], c[k], a[k])
t = ponto(0, .503, .565, "lingua_4")
for k in range(6): face("lingua", aneis[-1][k], aneis[-1][(k + 1) % 6], t); face("lingua", aneis[-1][(k + 1) % 6], aneis[-1][k], t)
for l, s in (("e", 1), ("d", -1)):
    o = "olho_" + l; cx, cy, cz = O[o][1]; cy += .055; r = .062
    volta = [[ponto(cx + r * cos(f) * cos(tau * k / 8), cy + r * sin(f), cz + r * cos(f) * sin(tau * k / 8), o) for k in range(8)] for f in (-.9, 0, .9)]
    for a, c in zip(volta, volta[1:]):
        for k in range(8): face("olho", a[k], c[k], c[(k + 1) % 8], a[(k + 1) % 8])
    face("olho", *volta[-1][::-1])
    q = [ponto(cx + dx, cy + dy, cz + r * 1.02, o) for dx, dy in ((-.011, 0), (0, -.042), (.011, 0), (0, .042))]; face("pupila", *q); face("pupila", *q[::-1])
    q = [ponto(cx + .018 + dx, cy + .020 + dy, cz + r * 1.03, o) for dx, dy in ((-.010, 0), (0, -.010), (.010, 0), (0, .010))]; face("brilho", *q); face("brilho", *q[::-1])

if __name__ == "__main__":
    grava("mimico")
