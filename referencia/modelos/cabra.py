#!/usr/bin/env python3
# A cabra-montesa (M24): a pele do cervo, atarracada e peluda, de barba, com dois chifrões que fazem a volta pra trás. Escreve assets/modelos/cabra.glb: python3 referencia/modelos/cabra.py
import cervo
from math import cos, sin, radians as rad
from pele import ponto, face, mix, galho, grava, tubo, V, W, F, OSSOS as O, CORES

CORES.update(pelo="#cdbfa8", claro="#f4eee0", escuro="#5a4a3e", chifre="#8a7458", chifre_c="#b59c78", olho="#f0c23c", pupila="#201b18", preto="#4a3a34")
def dono(i): return max(W[i], key=W[i].get)
# fora: a galhada, a risca do dorso e o rabo comprido
risca = {i for ps, m in F if m == "escuro" and all(dono(i) == "peito" and V[i][1] > 1.02 for i in ps) for i in ps}
F[:] = [(ps, m) for ps, m in F if m != "galhada" and not set(ps) <= risca and not any(dono(i).startswith("rabo") for i in ps)]
F[:] = [(ps, "escuro" if m == "pelo" and all(dono(i).startswith(("mao_", "ante_", "jarrete_", "dedos_")) for i in ps) else m) for ps, m in F]   # canela escura

Y0 = .80   # o pescoço dela é curto: a cabeça desce até quase a linha das costas
def mexe(p, o):
    x, y, z = p
    if o in ("lombo", "quadril", "peito", "costelas", "crista"): x *= 1.16; y = .90 + (y - .90) * 1.10
    if o == "pescoco": x *= 1.30; y = .97 + (y - .97) * .62; z += .015
    if o in ("nuca", "cabeca", "mandibula", "olhos") or o.startswith("orelha"):
        k = 1.12; cx, cy, cz = 0, 1.355, .515; x *= k; y = cy + (y - cy) * k - .165; z = cz + (z - cz) * .96 + .03
    if o.startswith("orelha"):   # caída pro lado
        s = 1 if x > 0 else -1; a = abs(x) - .070; x = s * (.070 + a * 1.05); y = 1.265 + (y - 1.285) * .25 - max(a, 0) * .30
    if o.startswith(("escapula_", "umero_", "ante_", "mao_", "dedos_f", "coxa_", "canela_", "jarrete_", "dedos_t")):
        s = 1 if x > 0 else -1; x = s * (.128 + (abs(x) - .115) * 1.22); y = y * .90 if y < .60 else .54 + (y - .60) * 1.02
    return x, y, z
for i, p in enumerate(V): V[i] = tuple(round(q, 4) for q in mexe(p, dono(i)))
for o, (pai, p) in list(O.items()): O[o] = (pai, mexe(p, o))
q = O["cabeca"][1]
# ---------- a pupila deitada, como a de toda cabra
for s in (1, -1):
    ox, oy, oz = O["olhos"][1]; x = s * .0985
    a = [ponto(x, oy + dy, oz + dz, "olhos") for dy, dz in ((.005, -.018), (.005, .016), (-.006, .016), (-.006, -.018))]; face("pupila", *a); face("pupila", *a[::-1])
# ---------- os chifres: sobem, abrem, e fazem meia volta pra trás, com anéis
for s in (1, -1):
    cs = [(s * (.040 + .075 * u * u + .020 * u), 1.285 + .235 * sin(rad(150 * u)) + .02 * u, .535 - .29 * (1 - cos(rad(150 * u))) * .72) for u in (0, .14, .28, .42, .56, .70, .84, 1)]
    rs = [.043, .044, .039, .036, .031, .026, .019]
    for k in range(7):   # um gomo por anel, cada um mais largo embaixo
        galho([cs[k], cs[k + 1]], [rs[k], rs[k] * .80], "cabeca", "chifre" if k % 2 else "chifre_c", n=6, bico=False) if k < 6 else galho([cs[k], cs[k + 1]], [rs[k], .004], "cabeca", "chifre", n=6)
# ---------- a barba e o pelo do peito, em pontas
b = O["mandibula"][1]
for dx, dz, h in ((-.020, .150, .10), (.020, .150, .10), (0, .175, .155), (0, .115, .11)):
    x, y, z = dx, b[1] - .035, b[2] + dz; r = .024; a = [ponto(x - r, y, z - r, "mandibula"), ponto(x + r, y, z - r, "mandibula"), ponto(x, y, z + r, "mandibula")]; t = ponto(x * .5, y - h, z - .025, "mandibula")
    for i, j in ((0, 1), (1, 2), (2, 0)): face("claro", a[i], a[j], t); face("claro", a[j], a[i], t)
for x, y, z, h in ((-.085, .80, .420, .10), (0, .775, .455, .13), (.085, .80, .420, .10), (-.12, .69, .22, .10), (.12, .69, .22, .10), (-.13, .69, .02, .09), (.13, .69, .02, .09), (-.12, .70, -.16, .08), (.12, .70, -.16, .08)):
    o = "peito" if z > .1 else "lombo"; r = .062; a = [ponto(x - r, y + .03, z - r * .6, o), ponto(x + r, y + .03, z - r * .6, o), ponto(x, y + .045, z + r, o)]; t = ponto(x * 1.06, y - h, z - .03, o)
    for i, j in ((0, 1), (1, 2), (2, 0)): face("claro", a[i], a[j], t); face("claro", a[j], a[i], t)
# ---------- o rabinho em pé
for o, p in {"rabo_1": (0, 1.02, -.485), "rabo_2": (0, 1.05, -.515), "rabo_3": (0, 1.085, -.540), "rabo_4": (0, 1.115, -.555), "rabo_fim": (0, 1.15, -.560)}.items(): O[o] = (O[o][0], p)
rb = tubo([(0, 1.005, -.465), O["rabo_1"][1], O["rabo_2"][1], O["rabo_3"][1]], [(.040, .030), (.050, .034), (.046, .030), (.030, .020)], ["quadril", mix("rabo_1", "rabo_2", .5), mix("rabo_2", "rabo_3", .5), "rabo_4"], ["claro"] * 3, ponta=(0, 1.16, -.565), bico="claro"); face("claro", *rb[0][::-1])
T = .84
for i, p in enumerate(V): V[i] = tuple(round(q * T, 4) for q in p)
for o, (pai, p) in list(O.items()): O[o] = (pai, tuple(round(q * T, 4) for q in p))

if __name__ == "__main__":
    grava("cabra")
