#!/usr/bin/env python3
# O Rei da mina (M19), ele e o carrinho numa pele só, com as cores do de antes. Escreve assets/modelos/rei_da_mina.glb: python3 referencia/modelos/rei_da_mina.py
# É um goblin grande: a cabeça, as mãos e os pés são os do goblin.py, maiores. O osso "corpo" é o carrinho; ele fica em pé no fundo dele, em FUNDO.
import math, random
from math import cos, sin, tau
import pele
from pele import ponto, face, mix, liga, tampa, caixinha, tubo, galho, grava, V, W, F, OSSOS, CORES, ACESOS
import goblin
from goblin import volta, anelao, frente

G_V, G_W, G_F, G_O = list(V), list(W), list(F), dict(OSSOS)
for tudo in (V, W, F, OSSOS): tudo.clear()
CORES.update(pano="#a8483a", pano_escuro="#7c3330", gola="#e8dcc0", ouro="#d9a53a", ouro_claro="#f0c860", rubi="#d8402c", madeira="#7a5233", madeira_clara="#8b6040", madeira_escura="#583822", ferro="#4b525a", ferro_claro="#8b929b", cristal="#36c6de", couro="#5a3a26", pavio="#ffb84d")
ACESOS.update(cristal=.95, pavio=2)
P_, C_, E_, N_ = "pele", "clara", "escura", "preto"
FUNDO = .52
# ---------- ossos
O = OSSOS
Cab, Mao, Pe = 2.3, 2.45, 2.0   # quantas vezes a do goblin
gc = G_O["cabeca"][1]
def na_cabeca(p): return (p[0] * Cab, (p[1] - gc[1]) * Cab + 1.95, (p[2] - gc[2]) * Cab + .02)
O.update({"corpo": (None, (0, .3, 0)), "quadril": ("corpo", (0, .96, -.12)), "cintura": ("quadril", (0, 1.12, -.12)), "peito": ("cintura", (0, 1.46, -.13)), "barriga": ("cintura", (0, 1.22, .02)), "pescoco": ("peito", (0, 1.82, -.08)), "cabeca": ("pescoco", (0, 1.95, .02))})
for n in ("mandibula", "olhos", "testa"): O[n] = ("cabeca", na_cabeca(G_O[n][1]))
O["coroa"] = ("cabeca", (0, 2.50, -.02))
for l, s in (("e", 1), ("d", -1)):
    O["orelha_" + l] = ("cabeca", na_cabeca(G_O["orelha_" + l][1])); b = O["orelha_" + l][1]; O["ponta_" + l] = ("orelha_" + l, (b[0] + s * .30, b[1] + .09, b[2] - .06))
    O["braco_" + l] = ("peito", (s * .60, 1.74, -.08)); O["ante_" + l] = ("braco_" + l, (s * .67, 1.38, -.06)); O["mao_" + l] = ("ante_" + l, (s * .67, .985, -.01))
    O["coxa_" + l] = ("quadril", (s * .22, .97, -.12)); O["canela_" + l] = ("coxa_" + l, (s * .25, .80, -.05)); O["pe_" + l] = ("canela_" + l, (s * .24, FUNDO + .136, -.15)); O["dedos_" + l] = ("pe_" + l, (s * .24, FUNDO + .048, .04))
for k, (y, z) in enumerate(((1.66, -.58), (1.37, -.63), (1.10, -.66))): O["manto_%d" % (k + 1)] = ("manto_%d" % k if k else "peito", (0, y, z))
O["picareta"] = ("mao_d", (-.68, .905, .01)); O["banana"] = ("mao_e", (.68, .905, .03))
for k, (x, z) in enumerate(((.6, .6), (-.6, .6), (.6, -.6), (-.6, -.6))): O["roda_%d" % (k + 1)] = ("corpo", (x, .3, z))

# ---------- do goblin: as faces inteiras destas juntas, cada ponto passado por `leva`
def pega(juntas, leva, troca=lambda i, m: m):
    novo = {}
    for i, m in G_F:
        if any(o not in juntas for q in i for o in G_W[q]) or troca(i, m) is None: continue
        for q in i:
            if q not in novo: novo[q] = ponto(*leva(G_V[q], G_W[q]), G_W[q])
        F.append(([novo[q] for q in i], troca(i, m)))
def cabeca(p, w):
    if any(o[:4] in ("orel", "pont") for o in w):
        l = next(o for o in w if o[:4] in ("orel", "pont"))[-1]; g = G_O["orelha_" + l][1]; a = O["orelha_" + l][1]
        return tuple(a[k] + (p[k] - g[k]) * 1.85 for k in range(3))
    x, y, z = na_cabeca(p); larga = min(1, max(0, (2.28 - y) / .25))   # a queixada: mais larga embaixo que em cima
    return (x * (1 + (.26 if "mandibula" in w else .17) * larga), y - (.05 if "mandibula" in w else 0), z + (.05 if "mandibula" in w else 0) * larga)
def ouro(i, m):  # os dentes de baixo e a argola são outros
    return None if m == "osso" and ("mandibula" in G_W[i[0]] or "ponta_d" in G_W[i[0]]) else m
pega({"cabeca", "mandibula", "olhos", "testa", "orelha_e", "orelha_d", "ponta_e", "ponta_d"}, cabeca, ouro)
for s in (1, -1): galho([(s * .30, 1.95, .35), (s * .345, 2.09, .43), (s * .335, 2.22, .435), (s * .305, 2.33, .40)], (.062, .056, .036), "mandibula", "osso", 5)   # as presas
for x, h, r, m in ((-.075, .15, .050, "ouro"), (.13, .075, .030, "osso"), (-.20, .06, .026, "osso")):  # o dente de ouro, e dois tocos
    a = [ponto(x + dx * r, y, z + dz, "mandibula") for y, z in ((1.97, .43 - abs(x) * .3),) for dx, dz in ((-1, -.03), (1, -.03), (1, .03), (-1, .03))]; b = [ponto(x + dx * r * .85, 1.99 + h, .47 - abs(x) * .3 + dz, "mandibula") for dx, dz in ((-1, -.02), (1, -.02), (1, .02), (-1, .02))]
    for k in range(4): face(m, a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
    face(m, *a); face(m, *b[::-1])
cx, cy, cz = O["orelha_e"][1][0] + .17, 2.17, -.07; r = [[ponto(cx + q * sin(tau * k / 8), cy + q * cos(tau * k / 8), cz + dz, "orelha_e") for k in range(8)] for q, dz in ((.055, -.035), (.120, -.035), (.120, .035), (.055, .035))]; anelao(r, ["ouro", "ouro_claro", "ouro", "ouro"])
for l, s in (("e", 1), ("d", -1)):
    g, a = G_O["mao_" + l][1], O["mao_" + l][1]; pega({"mao_" + l}, lambda p, w: tuple(a[k] + (p[k] - g[k]) * Mao for k in range(3)))
    pega({"pe_" + l, "dedos_" + l}, lambda p, w: (s * .24 + (p[0] - s * .104) * Pe, FUNDO + p[1] * Pe, -.11 + p[2] * Pe))

# ---------- a pança, e o papo por cima da gola
b1, b2, b3 = mix("quadril", "barriga", .45), mix("cintura", "barriga", .85), mix("cintura", "barriga", .6)
T = [volta(.86, -.12, .34, .30, .30, "quadril"), volta(.97, -.11, .54, .42, .52, frente(mix("quadril", "cintura", .3), b1)), volta(1.12, -.10, .65, .48, .74, frente(mix("quadril", "cintura", .8), b2, b3)),
     volta(1.30, -.10, .67, .48, .82, frente(mix("cintura", "peito", .2), b2, b3)), volta(1.48, -.11, .63, .47, .73, frente(mix("cintura", "peito", .6), b3)), volta(1.64, -.12, .56, .43, .56, "peito"),
     volta(1.78, -.11, .42, .36, .40, mix("peito", "pescoco", .3)), volta(1.90, -.08, .33, .30, .34, mix("pescoco", "cabeca", .4)), volta(2.00, -.04, .30, .28, .26, "cabeca")]
corpo = [P_] * 4 + [C_, C_] + [P_] * 4
for a, b, m in zip(T, T[1:], [P_, corpo, corpo, corpo, corpo, P_, P_, P_]): liga(a, b, m)
tampa(T[0], P_, False); tampa(T[-1], P_)
i = [ponto(x, y, z, "barriga") for x, y, z in ((-.045, 1.255, .735), (.045, 1.255, .735), (0, 1.17, .705))]; face(E_, *i)
papo = [volta(1.99, .10, .30, .10, .30, mix("cabeca", "mandibula", .6), n=8), volta(1.91, .10, .33, .12, .33, mix("cabeca", "mandibula", .5), n=8), volta(1.84, .08, .24, .10, .24, mix("pescoco", "cabeca", .6), n=8)]
for a, b in zip(papo, papo[1:]): liga(a, b, C_)
tampa(papo[0], C_, False); tampa(papo[-1], C_)
# ---------- calção e cinto de fivela
def com_as_coxas(n, q0):
    r = []
    for k in range(n):
        s = sin(tau * k / n); lado = "coxa_e" if s > .05 else "coxa_d" if s < -.05 else None
        r.append({"quadril": 1 - q0, lado: q0} if lado else {"quadril": 1 - q0, "coxa_e": q0 / 2, "coxa_d": q0 / 2})
    return r
anelao([volta(1.04, -.11, .54, .42, .54, mix("quadril", "cintura", .3)), volta(1.05, -.11, .63, .50, .66, mix("quadril", "cintura", .3)), volta(.88, -.12, .52, .44, .50, com_as_coxas(10, .3)), volta(.74, -.11, .47, .40, .44, com_as_coxas(10, .8)), volta(.80, -.11, .38, .32, .34, com_as_coxas(10, .7))], ["pano_escuro"] * 5)
anelao([volta(1.10, -.10, .62, .46, .68, mix("quadril", "cintura", .5)), volta(1.11, -.10, .70, .53, .79, mix("quadril", "cintura", .5)), volta(1.00, -.11, .64, .49, .68, mix("quadril", "cintura", .4)), volta(1.00, -.11, .56, .43, .56, mix("quadril", "cintura", .4))], ["couro"] * 4)
caixinha("ouro", mix("quadril", "cintura", .45), [(-.13, .99, .55), (.13, .99, .55), (.14, 1.14, .62), (-.14, 1.14, .62), (-.12, .985, .63), (.12, .985, .63), (.13, 1.125, .73), (-.13, 1.125, .73)])
# ---------- gola de pelo, em tufos, com o broche
tu = [.05, -.035]; ja = len(V)
anelao([volta(1.75, -.10, .44, .38, .44, "peito", n=14), volta(1.66, -.10, .67, .56, .66, "peito", n=14, cai=tu), volta(1.80, -.10, .72, .60, .70, "peito", n=14, cai=tu[::-1]), volta(1.93, -.09, .56, .47, .52, "peito", n=14, cai=tu), volta(1.88, -.09, .36, .32, .34, "peito", n=14)], ["gola"] * 5)
for i in range(ja, len(V)): x, y, z = V[i]; V[i] = (x, y - .10 * min(1, max(0, (z + .1) / .6)), z)   # na frente cai, e deixa o queixo livre
br = [ponto(x, y, z, "peito") for x, y, z in ((0, 1.73, .59), (.10, 1.63, .59), (0, 1.50, .57), (-.10, 1.63, .59), (0, 1.63, .70))]
for k in range(4): face("rubi", br[4], br[(k + 1) % 4], br[k])
# ---------- manto: dos ombros ao fundo do carrinho, em três gomos, forrado, com a barra de pelo
COL = 13; fora, forro = [], []
linhas = [(1.86, .42, .40, 146, "peito", "peito"), (1.66, .74, .60, 138, "peito", "manto_1"), (1.40, .72, .56, 122, "manto_1", "manto_2"), (1.13, .69, .55, 76, "manto_2", "manto_3"), (.96, .68, .57, 72, "manto_3", None), (.86, .68, .58, 71, "manto_3", None)]
sorte = random.Random(6)
for j, (y, rx, rz, abre, o1, o2) in enumerate(linhas):
    lf, ld = [], []
    for k in range(COL):
        u = k / (COL - 1) * 2 - 1; a = math.radians(abre) * u; onda = .035 * (1 if k % 2 else -1) * min(1, j / 3)
        w = {o1: 1} if j == 0 else {"peito": round(.55 * abs(u) ** 2, 3), o1: round(1 - .55 * abs(u) ** 2, 3)} if o1 != "peito" else {"peito": 1}
        dy = sorte.uniform(-.03, .03) if j >= 4 else 0
        if j == 2 and k in (0, 1, COL - 2, COL - 1): dy = .13 if k in (0, COL - 1) else -.06
        x, z = sin(a) * (rx + onda), -.10 - cos(a) * ((rz if cos(a) > 0 else (.40, .74, .88, .9, .9, .9)[j]) + onda)
        lf.append(ponto(x, y + dy, z, w)); ld.append(ponto(x * .955, y + dy, -.10 + (z + .10) * .94, w))
    fora.append(lf); forro.append(ld)
for j in range(len(linhas) - 1):
    m = "gola" if j == len(linhas) - 2 else "pano"
    for k in range(COL - 1):
        face(m, fora[j][k], fora[j][k + 1], fora[j + 1][k + 1], fora[j + 1][k]); face("pano_escuro" if m == "pano" else m, forro[j][k], forro[j + 1][k], forro[j + 1][k + 1], forro[j][k + 1])
    for k, vira in ((0, 0), (COL - 1, 1)): q = (fora[j][k], fora[j + 1][k], forro[j + 1][k], forro[j][k]); face("gola", *(q[::-1] if vira else q))
for k in range(COL - 1):
    face("gola", fora[-1][k], fora[-1][k + 1], forro[-1][k + 1], forro[-1][k]); face("pano", fora[0][k + 1], fora[0][k], forro[0][k], forro[0][k + 1])
# ---------- braços: manga fofa com punho de pelo, antebraço, pulseira
for l, s in (("e", 1), ("d", -1)):
    br, an, ma = "braco_" + l, "ante_" + l, "mao_" + l
    tubo([(s * .44, 1.76, -.09), (s * .58, 1.79, -.09), (s * .68, 1.70, -.09), (s * .70, 1.56, -.08), (s * .69, 1.44, -.07), (s * .68, 1.40, -.07)], [(.12, .16), (.19, .21), (.215, .225), (.215, .225), (.19, .20), (.12, .13)], [mix("peito", br, .4), mix("peito", br, .8), br, br, mix(br, an, .25), mix(br, an, .5)], ["pano"] * 5, n=8)
    p = [volta(y, -.07, r, r, r, mix(br, an, .45), n=8) for y, r in ((1.47, .17), (1.47, .235), (1.38, .24), (1.37, .13))]
    for q in p:
        for i in q: V[i] = (V[i][0] + s * .685, V[i][1], V[i][2])
    anelao(p, ["gola"] * 4)
    tubo([(s * .68, 1.45, -.07), (s * .675, 1.34, -.06), (s * .675, 1.20, -.04), (s * .67, 1.06, -.02), (s * .67, .97, -.005)], [(.10, .11), (.135, .145), (.14, .15), (.105, .11), (.085, .09)], [mix(br, an, .6), an, an, mix(an, ma, .3), ma], [P_, P_, P_, P_], n=7)
    if l == "d":
        p = [volta(y, -.025, r, r, r, an, n=8) for y, r in ((1.13, .10), (1.13, .165), (1.05, .155), (1.05, .09))]
        for q in p:
            for i in q: V[i] = (V[i][0] + s * .67, V[i][1], V[i][2])
        anelao(p, ["ouro", "ouro_claro", "ouro", "ouro"])
    cx, ca, pe_ = "coxa_" + l, "canela_" + l, "pe_" + l
    tubo([(s * .19, 1.00, -.12), (s * .23, .90, -.10), (s * .25, .80, -.06), (s * .245, .70, -.12), (s * .24, .63, -.15)], [(.15, .17), (.17, .18), (.135, .14), (.11, .12), (.095, .10)], [mix("quadril", cx, .4), cx, mix(cx, ca, .5), ca, pe_], [P_] * 4, n=6)
# ---------- coroa: grande demais pra ele, torta, com cinco pontas
gi, to = math.radians(-7), math.radians(5)
def na_coroa(x, y, z, w="coroa"):
    y2, z2 = y * cos(gi) - z * sin(gi), y * sin(gi) + z * cos(gi); x2, y3 = x * cos(to) - y2 * sin(to), x * sin(to) + y2 * cos(to); return ponto(x2, y3 + 2.475, z2 - .015, w)
def roda_dela(ys, rs, n=20): return [na_coroa(rs[k % len(rs)] * sin(tau * k / n), ys[k % len(ys)], -rs[k % len(rs)] * cos(tau * k / n)) for k in range(n)]
y_p, r_p = [.135, .205, .365, .205][::1], [.440, .452, .492, .452]
K = [roda_dela([0], [.365]), roda_dela([-.01], [.445]), roda_dela([.035], [.455]), roda_dela([.075], [.425]), roda_dela(y_p, r_p), roda_dela([q - .012 for q in y_p], [q - .045 for q in r_p])]
anelao(K, ["ouro", "ouro_claro", "ouro_claro", "ouro", "ouro_claro", "ouro"])
def pedrinha(m, x, y, z, r, alto=1., fundo=1.):
    c = [na_coroa(x + dx * r, y + dy * r * alto, z + dz * r * fundo) for dx, dy, dz in ((1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
    for k in range(4): face(m, c[k], c[(k + 1) % 4], c[4]); face(m, c[(k + 1) % 4], c[k], c[5])
for k in range(5): a = tau * (k * 4 + 2) / 20; pedrinha("ouro_claro", .492 * sin(a), .385, -.492 * cos(a), .040)
pedrinha("cristal", 0, .165, .470, .078, 1.35, .6)
for s in (1, -1): pedrinha("rubi", s * .435, .125, .15, .052, 1.1, 1.)
# ---------- picareta: cabo grosso, e a cabeça em arco
w = "picareta"; X, Z = -.68, .01
tubo([(X, .60, Z), (X, .64, Z), (X, 1.30, Z), (X, 2.00, Z), (X, 2.09, Z)], [(.045, .045), (.062, .062), (.050, .050), (.060, .060), (.040, .040)], [w] * 5, ["madeira"] * 4, n=6, ponta=(X, 2.10, Z));
for y0 in (.86, 1.34):
    p = [volta(y, Z, r, r, r, w, n=6) for y, r in ((y0 - .10, .05), (y0 - .09, .075), (y0 + .09, .070), (y0 + .10, .05))]
    for q in p:
        for i in q: V[i] = (V[i][0] + X, V[i][1], V[i][2])
    for a, b in zip(p, p[1:]): liga(a, b, "pano_escuro")
caixinha("ferro", w, [(X - .095, 1.80, Z - .13), (X + .095, 1.80, Z - .13), (X + .095, 2.05, Z - .13), (X - .095, 2.05, Z - .13), (X - .095, 1.80, Z + .13), (X + .095, 1.80, Z + .13), (X + .095, 2.05, Z + .13), (X - .095, 2.05, Z + .13)])
for s in (1, -1):
    secoes = [(.12, 1.93, .070, .105), (.36, 1.90, .062, .085), (.58, 1.80, .046, .060)]
    rr = [[ponto(X + a * lx, y + b * ly, Z + s * z + s * b * -.02, w) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, y, lx, ly in secoes]; t = ponto(X, 1.62, Z + s * .76, w)
    for a, b, m in zip(rr, rr[1:], ("ferro", "ferro_claro")):
        for k in range(4): face(m, a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
    for k in range(4): face("ferro_claro", rr[-1][k], t, rr[-1][(k + 1) % 4])
    face("ferro", *rr[0])
# ---------- a dinamite: três paus na mão esquerda
w = "banana"; X, Y, Z = .68, .905, .03
for dx, dy, dz, m in ((.055, 0, 0, "rubi"), (-.055, .02, .01, "rubi"), (0, .01, -.09, "pano")):
    tubo([(X + dx, Y + dy - .20, Z + dz), (X + dx, Y + dy + .22, Z + dz)], [(.060, .060)] * 2, [w] * 2, [m], n=6); tampa(list(range(len(V) - 6, len(V))), "gola"); tampa(list(range(len(V) - 12, len(V) - 6)), "gola", False)
p = [volta(Y + y, Z - .03, r, r, r, w, n=7) for y, r in ((-.05, .08), (-.05, .135), (.05, .135), (.05, .08))]
for q in p:
    for i in q: V[i] = (V[i][0] + X, V[i][1], V[i][2])
anelao(p, ["gola"] * 4)
galho([(X, Y + .20, Z - .03), (X + .01, Y + .29, Z - .04), (X + .05, Y + .36, Z - .02)], (.016, .015), w, "gola", 4, bico=False)
c = [ponto(X + .05 + x, Y + .38 + y, Z - .02 + z, w) for x, y, z in ((.045, 0, 0), (0, .07, 0), (-.045, 0, 0), (0, -.04, 0), (0, 0, .045), (0, 0, -.045))]
for k in range(4): face("pavio", c[k], c[(k + 1) % 4], c[4]); face("pavio", c[(k + 1) % 4], c[k], c[5])
# ---------- o carrinho: tábuas, quinas de ferro, aro amassado, a boca da lanterna
w = "corpo"; y0, y1 = .45, 1.23
lx = lambda h: .625 + .225 * h
lz = lambda h: .875 + .225 * h
yy = lambda h: y0 + (y1 - y0) * h
torto = random.Random(9)
corte = [0, .27, .52, .76, 1.0]; tons = ["madeira", "madeira_clara", "madeira", "madeira_escura", "madeira_clara", "madeira", "madeira", "madeira_clara"]
for lado in range(4):
    for k in range(4):
        h0, h1 = corte[k], corte[k + 1]; d = .012 + .018 * ((k + lado) % 2); e = torto.uniform(-.010, .010); g = -.075
        def p(u, h, f): return ((1 if lado == 0 else -1) * (lx(h) + f), yy(h) + u * e, u * lz(h)) if lado < 2 else (u * lx(h), yy(h) + u * e, (1 if lado == 2 else -1) * (lz(h) + f))
        caixinha(tons[(k + lado * 3) % 8], w, [p(-1, h0, g), p(-1, h0, d), p(-1, h1, d), p(-1, h1, g), p(1, h0, g), p(1, h0, d), p(1, h1, d), p(1, h1, g)])
caixinha("madeira_escura", w, [(-.60, .42, -.85), (.60, .42, -.85), (.60, .51, -.85), (-.60, .51, -.85), (-.60, .42, .85), (.60, .42, .85), (.60, .51, .85), (-.60, .51, .85)])
caixinha("ferro", w, [(-.48, .25, -.97), (.48, .25, -.97), (.50, .41, -.97), (-.50, .41, -.97), (-.48, .25, .97), (.48, .25, .97), (.50, .41, .97), (-.50, .41, .97)])
def aro(y, x, z, am=0): return [ponto(sx * x + am * torto.uniform(-.02, .02), y + am * torto.uniform(-.025, .02), sz * z + am * torto.uniform(-.02, .02), w) for sx, sz in ((-1, -1), (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0))]
anelao([aro(1.21, .79, 1.04), aro(1.20, .91, 1.16, 1), aro(1.345, .93, 1.18, 1), aro(1.35, .79, 1.04, 1)], ["ferro"] * 4)
def rebite(x, y, z, n, r=.040):  # n = pra onde ele sai: "x", "-x" ou "z"
    e = {"x": (0, 1), "-x": (0, -1), "z": (2, 1), "-z": (2, -1)}[n]; b = []
    for u, v in ((-r, -r), (r, -r), (r, r), (-r, r)): q = [x, y, z]; q[2 - e[0]] += u; q[1] += v; b.append(ponto(*q, w))
    q = [x, y, z]; q[e[0]] += e[1] * .035; t = ponto(*q, w); a = (e[1] > 0) != (e[0] == 0)
    for k in range(4): face("ferro_claro", *((b[k], b[(k + 1) % 4], t) if a else (b[(k + 1) % 4], b[k], t)))
for sx in (1, -1):
    for sz in (1, -1):  # as quinas
        q = []
        for h in (0, 1): q.append([(sx * (lx(h) + a), yy(h) - (.02 if h == 0 else 0), sz * (lz(h) + b)) for a, b in ((.050, .050), (-.16, .050), (-.16, .0), (0, 0), (0, -.16), (.050, -.16))])
        q = [[ponto(*p_, w) for p_ in r] for r in q]
        for k in range(6): i = (q[0][k], q[0][(k + 1) % 6], q[1][(k + 1) % 6], q[1][k]); face("ferro", *(i if sx * sz > 0 else i[::-1]))
        for r, baixo in ((q[0], 1), (q[1], 0)): i = r if (sx * sz > 0) == bool(baixo) else r[::-1]; face("ferro", i[0], i[1], i[2], i[3]); face("ferro", i[0], i[3], i[4], i[5])
        for h in (.18, .55, .88): rebite(sx * (lx(h) + .048), yy(h), sz * (lz(h) - .06), "x" if sx > 0 else "-x"); rebite(sx * (lx(h) - .06), yy(h), sz * (lz(h) + .048), "z" if sz > 0 else "-z")
    a = [(sx * (lx(h) + f), yy(h), z) for h, f, z in ((0, -.02, -.10), (0, .055, -.10), (1, .055, -.10), (1, -.02, -.10))]; caixinha("ferro", w, a + [(x, y, .10) for x, y, _ in a])
    for h in (.2, .75): rebite(sx * (lx(h) + .052), yy(h), 0, "x" if sx > 0 else "-x")
    caixinha("ferro_claro", w, [(sx * .44 - .09, .27, .88), (sx * .44 + .09, .27, .88), (sx * .44 + .09, .45, .88), (sx * .44 - .09, .45, .88), (sx * .44 - .09, .27, 1.28), (sx * .44 + .09, .27, 1.28), (sx * .44 + .09, .45, 1.28), (sx * .44 - .09, .45, 1.28)])
    r1, r2 = [[ponto(sx * .44 + .165 * sin(tau * k / 8), .36 + .165 * cos(tau * k / 8), z, w) for k in range(8)] for z in (1.27, 1.36)]
    liga(r1, r2, "ferro"); tampa(r2, "ferro"); tampa(r1, "ferro", False)
z_ = lambda y: lz((y - y0) / (y1 - y0))
caixinha("ferro", w, [(-.56, .50, z_(.50) - .02), (.56, .50, z_(.50) - .02), (.56, 1.20, z_(1.20) - .02), (-.56, 1.20, z_(1.20) - .02), (-.54, .52, z_(.52) + .065), (.54, .52, z_(.52) + .065), (.54, 1.18, z_(1.18) + .065), (-.54, 1.18, z_(1.18) + .065)])
for sx in (1, -1):
    for y in (.58, 1.12): rebite(sx * .47, y, z_(y) + .062, "z", .045)
r = [[ponto(q * sin(tau * (k + .5) / 8), .82 + q * cos(tau * (k + .5) / 8), z, w) for k in range(8)] for q, z in ((.44, .98), (.47, 1.18), (.45, 1.235), (.36, 1.235), (.34, 1.20))]
for a, b, m in zip(r, r[1:], ("ferro_claro", "ferro_claro", "ferro_claro", "preto")): liga(a, b, m)
tampa(r[-1], "preto"); tampa(r[0], "ferro", False)
i = [ponto(*q, w) for q in ((-.46, 1.16, 1.02), (.46, 1.16, 1.02), (.36, 1.22, 1.44), (-.36, 1.22, 1.44), (-.34, 1.37, 1.06), (.34, 1.37, 1.06), (.25, 1.30, 1.38), (-.25, 1.30, 1.38))]  # a aba por cima dela
for q in ((0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): face("ferro", *[i[k] for k in q])
for (x, y, z), (dx, dz), h, r in (((.38, 1.02, -.80), (.16, -.20), .82, .14), ((-.42, .98, -.78), (-.22, -.13), .70, .125), ((.02, 1.02, -.88), (.02, -.20), .62, .11), ((-.17, 1.02, -.86), (-.05, -.16), .42, .075), ((.60, 1.02, -.80), (.15, -.06), .44, .08)):
    galho([(x, y, z), (x + dx * .65, y + h * .65, z + dz * .65), (x + dx, y + h, z + dz)], (r * .88, r), w, "cristal", 6)
# ---------- rodas: aro grosso, cubo e a cruz
for k in range(4):
    w = "roda_%d" % (k + 1); x, y, z = O[w][1]; s = 1 if x > 0 else -1
    r = [[ponto(x + s * dx, y + q * cos(tau * j / 10), z + q * sin(tau * j / 10), w) for j in range(10)] for q, dx in ((.21, -.055), (.325, -.065), (.325, -.035), (.29, -.03), (.29, .065), (.21, .065))]
    anelao(r, ["ferro", "ferro", "ferro", "ferro", "ferro", "preto"])
    for a in (0, tau / 4):
        c, d = cos(a), sin(a); q = lambda u, v, f: (x + s * f, y + u * c - v * d, z + u * d + v * c)
        caixinha("ferro_claro", w, [q(-.24, -.045, -.035), q(-.24, .045, -.035), q(-.24, .045, .045), q(-.24, -.045, .045), q(.24, -.045, -.035), q(.24, .045, -.035), q(.24, .045, .045), q(.24, -.045, .045)])
    r = [[ponto(x + s * dx, y + .085 * cos(tau * j / 6), z + .085 * sin(tau * j / 6), w) for j in range(6)] for dx in (-.12, .085)]
    liga(r[0], r[1], "ferro"); tampa(r[1], "ouro" if k < 0 else "ferro_claro"); tampa(r[0], "ferro", False)

if __name__ == "__main__":
    grava("rei_da_mina")
