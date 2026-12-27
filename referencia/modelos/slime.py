#!/usr/bin/env python3
# O slime (M24): uma gota de gosma numa pele só. Anéis em pé, presos a quatro ossos empilhados, que achatam, esticam e balançam; a cara vai na frente, cada olho no seu osso; e em cima, um dos três enfeites. Escreve assets/modelos/slime.glb, ou, com `rei`, o slime_rei.glb: python3 referencia/modelos/slime.py [rei]
import math, sys
from math import cos, sin, radians as rad
import pele
from pele import ponto, face, mix, grava, OSSOS as O, CORES, ACESOS

REI = "rei" in sys.argv[1:]
pele.VARIA = .20   # gosma é lisa: os tons quase não variam de uma face pra outra
CORES.update(fundo="#1f7f9c", gel="#35a9c0", claro="#5fcfd6", topo="#96ece4", luz="#ecfffb", bolha="#8ae6e2", olho="#14283a", brilho="#ffffff", boca="#174a63", lingua="#f08a94", rosa="#f2a2a0", sobr="#1c6480",
    caule="#4f8f34", folha="#86c83e", folha_e="#5fa53a", petala="#fff6e6", miolo="#ffc93f", chapeu="#d9583f", pinta="#fff0d8", pe="#f3e3c4")
ACESOS.update(fundo=.10, gel=.14, claro=.18, topo=.22, luz=.45, bolha=.24, brilho=.6)   # a luz passa por dentro dele
if REI: CORES.update(fundo="#4a2f8f", gel="#6b46bd", claro="#9068dc", topo="#b995f2", luz="#f6ecff", bolha="#ac84ec", olho="#1c1230", boca="#2c1a5c", sobr="#3a2378", rosa="#e88bb0",
    ouro="#f2b632", ouro_c="#ffe07a", ouro_e="#b9791c", rubi="#e2384f", aco="#c3ccd4", aco_e="#8d98a3", cabo="#6b4428", osso="#efe4c8")
ALTO = [0, .20, .42, .64]
for k, y in enumerate(ALTO): O["gel_%d" % k] = ("gel_%d" % (k - 1) if k else None, (0, y, 0))
LADOS = 12
#        y,   raio, quanto os gomos da saia aparecem
PERFIL = [(.0, .43, .05), (.045, .535, .045), (.15, .565, .03), (.29, .54, .012), (.43, .47, 0), (.56, .36, 0), (.665, .215, 0)]

def peso(y):
    for k in range(3):
        if y <= ALTO[k + 1]: return mix("gel_%d" % k, "gel_%d" % (k + 1), min(max((y - ALTO[k]) / (ALTO[k + 1] - ALTO[k]), 0), 1))
    return "gel_3"

def raio(y):  # o do perfil nesta altura
    for (a, ra, _), (b, rb, _) in zip(PERFIL, PERFIL[1:]):
        if y <= b: return ra + (rb - ra) * (y - a) / (b - a)
    return PERFIL[-1][1]

aneis = []
for i, (y, r, saia) in enumerate(PERFIL):
    volta = []
    for k in range(LADOS):
        a = math.tau * (k + .5 * (i % 2)) / LADOS
        q = r + saia * sin(a * 3 + .7) + saia * .6 * sin(a * 5 + 2)
        volta.append(ponto(q * sin(a), y, q * cos(a) * .97, peso(y)))
    aneis.append(volta)
CAMADA = ["fundo", "gel", "gel", "claro", "claro", "topo"]
for i, (a, b) in enumerate(zip(aneis, aneis[1:])):   # losangos: cada anel meio passo adiante do de baixo
    for k in range(LADOS):
        q = (k + 1) % LADOS
        if i % 2 == 0: face(CAMADA[i], a[k], a[q], b[k]); face(CAMADA[i], a[q], b[q], b[k])
        else: face(CAMADA[i], a[k], b[q], b[k]); face(CAMADA[i], a[k], a[q], b[q])
bico = ponto(0, .715, 0, "gel_3")
for k in range(LADOS): face("topo", aneis[-1][k], aneis[-1][(k + 1) % LADOS], bico)
face("fundo", *aneis[0][::-1])

CORPO = [[pele.V[i] for i in (t[0], t[k], t[k + 1])] for t, _ in pele.F for k in range(1, len(t) - 1)]
def ate_a_face(giro, y):  # do eixo pra fora, até a face de verdade: a gota é facetada, e o raio do perfil passa por fora dela
    d = (sin(giro), 0, cos(giro)); longe = 0
    for a, b, c in CORPO:
        e, f, s = [b[k] - a[k] for k in range(3)], [c[k] - a[k] for k in range(3)], [-a[0], y - a[1], -a[2]]; vez = lambda p, q: [p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]]; dot = lambda p, q: sum(i * j for i, j in zip(p, q))
        h = vez(d, f); det = dot(e, h)
        if abs(det) < 1e-9: continue
        u = dot(s, h) / det; q = vez(s, e); v = dot(d, q) / det
        if u >= -1e-6 and v >= -1e-6 and u + v <= 1 + 1e-6: longe = max(longe, dot(f, q) / det)
    return longe

def na_pele(giro, y, fora=.0):  # um ponto da superfície, e pra onde ela olha ali
    r = ate_a_face(giro, y) + fora; dy = .03; cai = (raio(y - dy) - raio(y + dy)) / (2 * dy); t = math.hypot(1, cai)
    return (r * sin(giro), y, r * cos(giro)), (sin(giro) / t, cai / t, cos(giro) / t)

def disco(m, osso, giro, y, w, h, fora=.012, n=8, gomo=.0, torto=0, meio=None):  # um botão colado na pele; gomo = quanto o meio dele pula pra fora
    c, d = na_pele(giro, y, fora); l = (cos(giro), 0, -sin(giro)); u = (d[1] * l[2] - d[2] * l[1], d[2] * l[0] - d[0] * l[2], d[0] * l[1] - d[1] * l[0])
    if u[1] < 0: u = tuple(-q for q in u)
    em = lambda a, b, f: ponto(*[c[k] + l[k] * a * w + u[k] * b * h + d[k] * f for k in range(3)], osso)
    ps = [em(cos(rad(torto) + math.tau * (k + .5) / n), sin(rad(torto) + math.tau * (k + .5) / n), 0) for k in range(n)]; t = em(0, 0, gomo)
    atras = [em(1.12 * cos(rad(torto) + math.tau * (k + .5) / n), 1.12 * sin(rad(torto) + math.tau * (k + .5) / n), -.05) for k in range(n)]
    for k in range(n): face(m, ps[k], ps[(k + 1) % n], t); face(m, atras[k], atras[(k + 1) % n], ps[(k + 1) % n], ps[k])
    return em

# ---------- a cara
GIRO = .40
for l, s in (("e", 1), ("d", -1)):
    c, d = na_pele(s * GIRO, .375); O["olho_" + l] = ("gel_2", c)
    em = disco("olho", "olho_" + l, s * GIRO, .375, .070, .098, .010, 8, .020)
    for a, b, r in ((-.28, .40, .42), (.34, -.42, .20)):  # a luz grande no alto, a pequena embaixo: do mesmo lado nos dois
        q = [em(a + r * cos(k * math.tau / 5 + .3), b + r * .8 * sin(k * math.tau / 5 + .3), .030) for k in range(5)]; face("brilho", *q)
    c, d = na_pele(s * GIRO, .505); O["sobr_" + l] = ("gel_2", c)   # a sobrancelha: só aparece bravo
    em = disco("sobr", "sobr_" + l, s * GIRO, .505, .105, .030, .020, 6, .014)
    disco("rosa", peso(.262), s * .74, .262, .058, .034, .003, 6, .005)
O["boca"] = ("gel_1", na_pele(0, .268)[0])
em = disco("boca", "boca", 0, .268, .082, .070, .018, 8, .004)
q = [em(.62 * cos(math.pi + k * math.pi / 4), -.12 + .62 * sin(math.pi + k * math.pi / 4), .012) for k in range(5)]; face("lingua", *q)
# ---------- a luz de cima e as bolhas de dentro
for g, y, w, h, t in ((-.72, .555, .085, .050, 18), (-1.02, .455, .032, .032, 0)): disco("luz", peso(y), g, y, w, h, .004, 6, .004, t)
for g, y, r in ((1.35, .40, .045), (1.75, .24, .030), (2.6, .46, .050), (3.25, .22, .036), (3.9, .38, .030), (4.7, .30, .048), (5.05, .19, .026)): disco("bolha", peso(y), g, y, r, r, .001, 6, .006)

# ---------- os enfeites, cada um no seu osso: quem monta o corpo mostra um só
def folha(osso, giro, comp, larg, sobe, m, m2):
    c, s = cos(giro), sin(giro); em = lambda r, w, y: ponto(r * s + w * c, .715 + y, r * c - w * s, osso)
    a, b, d, e, f, n1, n2 = em(0, 0, .085), em(comp * .45, larg, sobe * .8), em(comp * .45, -larg, sobe * .8), em(comp, 0, sobe * .55), em(comp * .78, larg * .55, sobe * .85), em(comp * .45, 0, sobe * .62), em(comp * .78, -larg * .55, sobe * .85)
    for x in ((a, b, n1), (b, f, n1), (f, e, n1)): face(m, *x); face(m2, *x[::-1])
    for x in ((a, n1, d), (d, n1, n2), (n2, n1, e)): face(m2, *x); face(m, *x[::-1])
def haste(osso, alto, r, m, x=0):
    b = [ponto(r * cos(k * math.tau / 5), .69, r * sin(k * math.tau / 5), osso) for k in range(5)]; t = [ponto(x + r * .7 * cos(k * math.tau / 5), .715 + alto, r * .7 * sin(k * math.tau / 5), osso) for k in range(5)]
    for k in range(5): face(m, b[k], b[(k + 1) % 5], t[(k + 1) % 5], t[k])
    face(m, *t)
if not REI:
    for o in ("broto", "flor", "cogumelo"): O[o] = ("gel_3", (0, .700, 0))
    haste("broto", .10, .018, "caule"); folha("broto", 1.25, .25, .075, .16, "folha", "folha_e"); folha("broto", -1.75, .20, .062, .20, "folha", "folha_e")
    haste("flor", .15, .015, "caule"); folha("flor", 2.2, .15, .045, .10, "folha", "folha_e")
    TOMBA = rad(48)   # a flor olha pra frente e pra cima: deitada, de lado ela some
    def petala(r, a, y): u, v = r * sin(a), r * cos(a); return ponto(u, .872 + y * cos(TOMBA) - v * -sin(TOMBA) * -1, .012 + v * cos(TOMBA) + y * sin(TOMBA), "flor")
    for k in range(6):
        a = k * math.tau / 6; p, q, r, s_ = petala(.035, a - .4, 0), petala(.125, a - .36, .02), petala(.125, a + .36, .02), petala(.035, a + .4, 0); face("petala", p, q, r, s_); face("petala", s_, r, q, p)
    m = [petala(.047, -k * math.tau / 6, .004) for k in range(6)]; t = petala(0, 0, .036)
    for k in range(6): face("miolo", m[k], m[(k + 1) % 6], t); face("miolo", m[(k + 1) % 6], m[k], t)
    haste("cogumelo", .09, .040, "pe")
    volta = [[ponto(r * cos(k * math.tau / 8), .715 + y, r * sin(k * math.tau / 8), "cogumelo") for k in range(8)] for r, y in ((.045, .075), (.135, .070), (.115, .125), (.055, .165))]
    for i, (a, b) in enumerate(zip(volta, volta[1:])):
        for k in range(8): face("pe" if i == 0 else "pinta" if (i, k) in ((1, 1), (1, 4), (2, 6)) else "chapeu", a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k])
    face("chapeu", *volta[-1])
else:
    O["coroa"] = ("gel_3", (0, .655, 0))
    N = 10; T = rad(9)   # torta pra um lado
    def c_(r, k, y): x, z = r * cos(k * math.tau / N), r * sin(k * math.tau / N); return ponto(x * cos(T) - y * sin(T), .655 + x * sin(T) + y * cos(T), z, "coroa")
    fora0, fora1, dentro1, dentro0 = [[c_(r, k, y) for k in range(N)] for r, y in ((.205, -.02), (.222, .075), (.200, .075), (.186, -.02))]
    aro0, aro1 = [[c_(r, k, y) for k in range(N)] for r, y in ((.214, -.028), (.219, .012))]
    for k in range(N):
        q = (k + 1) % N; face("ouro_e", aro0[k], aro0[q], aro1[q], aro1[k]); face("ouro", fora0[k], fora0[q], fora1[q], fora1[k]); face("ouro_e", dentro0[q], dentro0[k], dentro1[k], dentro1[q])
        if k % 2 == 0:   # cinco pontas, com uma bolinha em cada, e a pedra embaixo
            p, d = [c_(r, k + .5, .185) for r in (.236, .206)]; face("ouro_c", fora1[k], fora1[q], p); face("ouro_e", dentro1[q], dentro1[k], d); face("ouro", fora1[q], dentro1[q], d, p); face("ouro", dentro1[k], fora1[k], p, d)
            bola = [c_(.221 + .022 * u, k + .5 + v, .195 + h) for u, v, h in ((1, 0, 0), (0, .16, 0), (-1, 0, 0), (0, -.16, 0))]; cima, baixo = c_(.221, k + .5, .222), c_(.221, k + .5, .170)
            for i in range(4): face("ouro_c", bola[i], bola[(i + 1) % 4], cima); face("ouro_c", bola[(i + 1) % 4], bola[i], baixo)
            gema = [c_(.224, k + .5 + v, .028 + h) for v, h in ((-.24, 0), (0, -.026), (.24, 0), (0, .026))]; t = c_(.243, k + .5, .028)
            for i in range(4): face("rubi", gema[i], gema[(i + 1) % 4], t); face("rubi", gema[(i + 1) % 4], gema[i], t)
        else: face("ouro", fora1[k], fora1[q], dentro1[q], dentro1[k])
    # a espada que ele engoliu: entrou nas costas e ficou, com o cabo pra fora
    def e_(u, v, w): (bx, by, bz), a = na_pele(2.55, .44)[0], rad(52); v -= .075; f = v * cos(a); return ponto(bx + u * .8 + f * .55, by + v * sin(a), bz - f * .84 + w - u * .5, "gel_2")
    def barra(m, u, v0, v1, w): x = [[e_(su * u, v, sw * w) for su, sw in ((1, 1), (-1, 1), (-1, -1), (1, -1))] for v in (v0, v1)]; [face(m, x[0][i], x[0][(i + 1) % 4], x[1][(i + 1) % 4], x[1][i]) for i in range(4)]; face(m, *x[0][::-1]); face(m, *x[1])
    barra("aco", .030, -.06, .13, .010); barra("ouro_e", .090, .13, .160, .022); barra("cabo", .017, .160, .270, .017); barra("ouro", .028, .270, .305, .028)

if __name__ == "__main__":
    grava("slime_rei" if REI else "slime")
