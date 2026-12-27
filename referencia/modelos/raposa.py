#!/usr/bin/env python3
# A raposa (M24): a pele do lobo, menor, mais fina e de focinho comprido, com orelhão, meia preta e um rabo que é quase metade dela. Escreve assets/modelos/raposa.glb: python3 referencia/modelos/raposa.py
import lobo
from pele import ponto, face, mix, liga, tubo, grava, V, W, F, OSSOS as O, CORES, ACESOS

CORES.update(pelo="#dd7430", dorso="#c05a20", claro="#f8ead4", meia="#3b2722", olho="#f0a830", dente="#fff6ea", nariz="#241a1a", miolo="#f3d9bd")
ACESOS["olho"] = .25
PERNA = ("ante_", "mao_", "dedos_", "jarrete_", "canela_")
def dono(i): return max(W[i], key=W[i].get)
# fora: a crista arrepiada e o rabo do lobo. O escuro do lobo vira meia na perna e dorso no resto; o miolo da orelha é escuro
novas = []
for ps, m in F:
    d = {dono(i) for i in ps}
    if m == "dente" and d <= {"cabeca", "mandibula"}: continue   # de boca fechada, dente nenhum
    if d == {"crista"} or any(o.startswith("rabo") for o in d): continue
    if m == "escuro": m = "meia" if any(o.startswith(PERNA) for o in d) else "meia" if any(o.startswith("orelha") for o in d) else "dorso"
    if m == "pelo" and all(o.startswith("orelha") for o in d): m = "miolo"
    novas.append((ps, m))
F[:] = novas
# no lobo a crista tapa o vão entre a gola e a cabeça; aqui a pele emenda uma na outra
liga(lobo.T[9], lobo.H[0], "pelo")

def mexe(p, o):  # um ponto do lobo, no corpo da raposa (ainda no tamanho dele)
    x, y, z = p
    if o in ("lombo", "quadril", "peito", "costelas", "crista"):   # tronco mais fino, barriga recolhida
        x *= .92; y = .70 + (y - .70) * (.86 if y < .70 else .92)
    if o in ("pescoco", "nuca"): x *= .90
    if o in ("cabeca", "mandibula", "olhos", "nuca") or o.startswith("orelha"):
        cx, cy, cz = 0, .925, .56; x *= 1.02; y = cy + (y - cy) * 1.02
        if z > .70: f = (z - .70) / .18; x *= 1 - .34 * min(f, 1); y = .905 + (y - .905) * (1 - .26 * min(f, 1)); z += .045 * f   # focinho comprido e fino
        if o in ("cabeca", "nuca") and abs(x) > .10 and z < .64: x *= 1.10   # bochechuda
    if o.startswith("orelha") and y > 1.0: b = 1.005; y = b + (y - b) * 1.12; s = 1 if x > 0 else -1; x = s * (.098 + (abs(x) - .098) * 1.30); z = .565 + (z - .565) * 1.35
    if o.startswith(("escapula_", "umero_", "ante_", "mao_", "dedos_f", "coxa_", "canela_", "jarrete_", "dedos_t")):
        s = 1 if x > 0 else -1; eixo = .100; x = s * (eixo + (abs(x) - .120) * (.78 if y < .5 else .88)); y = y * .84 if y < .55 else .462 + (y - .55) * 1.03
    return x, y, z
for i, p in enumerate(V): V[i] = tuple(round(q, 4) for q in mexe(p, dono(i)))
for o, (pai, p) in list(O.items()): O[o] = (pai, mexe(p, o))
# ---------- o rabo: fininho na raiz, gordo no meio, ponta branca
for o, p in {"rabo_1": (0, .765, -.45), "rabo_2": (0, .715, -.63), "rabo_3": (0, .640, -.83), "rabo_4": (0, .560, -1.03), "rabo_fim": (0, .505, -1.25)}.items(): O[o] = (O[o][0], p)
r = [O["rabo_%d" % k][1] for k in (1, 2, 3, 4)]
rb = tubo([(0, .755, -.40), (0, .752, -.47), (0, .725, -.60), (0, .680, -.73), r[2], (0, .600, -.93), r[3], (0, .530, -1.13)],
    [(.046, .044), (.052, .050), (.092, .088), (.132, .126), (.150, .144), (.146, .140), (.122, .118), (.078, .074)],
    ["quadril", mix("quadril", "rabo_1", .6), mix("rabo_1", "rabo_2", .6), mix("rabo_2", "rabo_3", .3), mix("rabo_2", "rabo_3", .8), mix("rabo_3", "rabo_4", .4), "rabo_4", "rabo_4"], ["pelo", "pelo", ["dorso", "pelo", "pelo", "pelo", "pelo", "pelo", "dorso", "dorso"], ["dorso", "pelo", "pelo", "pelo", "pelo", "pelo", "dorso", "dorso"], "pelo", "claro", "claro"], n=8, giro=22, ponta=(0, .490, -1.27), bico="claro")
face("pelo", *rb[0][::-1])
# o branco desce da bochecha até o peito
T = .66
for i, p in enumerate(V): V[i] = tuple(round(q * T, 4) for q in p)
for o, (pai, p) in list(O.items()): O[o] = (pai, tuple(round(q * T, 4) for q in p))

if __name__ == "__main__":
    grava("raposa")
