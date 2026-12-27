#!/usr/bin/env python3
# O cavaleiro esquecido (M24): um velho barbudo de armadura gasta, espada e escudo, numa pele só. Escreve assets/modelos/cavaleiro.glb e o escudo que ele dá, assets/modelos/escudo_do_cavaleiro.glb: python3 referencia/modelos/cavaleiro.py
import sys
from math import cos, sin, tau
import goblin
from goblin import volta, anelao
import pele
from pele import ponto, face, mix, liga, tampa, caixinha, tubo, galho, grava, V, W, F, OSSOS as O, CORES, ACESOS

V.clear(); W.clear(); F.clear(); O.clear(); ACESOS.clear(); pele.VARIA = .34
CORES.update(aco="#98a0a8", aco_e="#69717a", aco_c="#c6ccd1", ferrugem="#94643f", pano="#8c3f3a", pano_e="#642c2b", creme="#d9c79f", couro="#6a4830", couro_e="#4a3222", pele="#d9a67f", pele_e="#bd8762", barba="#e4e1da", barba_e="#bab5ab", olho="#fbf6ec", iris="#4d7a94", preto="#1d1a1c", pluma="#b5402f", pluma_e="#8c2e24", ouro="#d9a440", madeira="#7a5233", madeira_e="#694529")
# ---------- ossos
O.update({"quadril": (None, (0, .930, 0)), "cintura": ("quadril", (0, 1.050, 0)), "peito": ("cintura", (0, 1.240, -.005)), "barriga": ("cintura", (0, 1.090, .06)), "pescoco": ("peito", (0, 1.500, -.010)), "cabeca": ("pescoco", (0, 1.580, .005)),
    "mandibula": ("cabeca", (0, 1.640, .010)), "olhos": ("cabeca", (0, 1.722, .135)), "testa": ("cabeca", (0, 1.762, .140)), "barba_1": ("cabeca", (0, 1.600, .110)), "barba_2": ("barba_1", (0, 1.480, .150)), "pluma_1": ("cabeca", (0, 1.900, -.060)), "pluma_2": ("pluma_1", (0, 1.930, -.190)), "saia": ("quadril", (0, .960, 0))})
for l, s in (("e", 1), ("d", -1)):
    O["braco_" + l] = ("peito", (s * .245, 1.420, -.005)); O["ante_" + l] = ("braco_" + l, (s * .285, 1.150, -.020)); O["mao_" + l] = ("ante_" + l, (s * .305, .900, .010))
    O["coxa_" + l] = ("quadril", (s * .105, .900, 0)); O["canela_" + l] = ("coxa_" + l, (s * .115, .500, .018)); O["pe_" + l] = ("canela_" + l, (s * .115, .110, -.020)); O["dedos_" + l] = ("pe_" + l, (s * .118, .035, .095))
O["espada"] = ("mao_d", (-.312, .850, .020)); O["escudo"] = ("ante_e", (.330, 1.020, .000))
# ---------- tronco: cota por baixo, peitoral por cima, e o tabardo com a faixa
T = [volta(.880, 0, .150, .115, .120, "quadril"), volta(.960, 0, .172, .130, .140, mix("quadril", "cintura", .4)), volta(1.060, .002, .168, .126, .148, mix("cintura", "barriga", .5)), volta(1.160, .004, .186, .138, .160, mix("cintura", "peito", .6)),
    volta(1.280, .002, .212, .150, .172, "peito"), volta(1.390, -.006, .218, .150, .156, "peito"), volta(1.470, -.012, .150, .112, .106, mix("peito", "pescoco", .3)), volta(1.530, -.012, .088, .082, .076, "pescoco"), volta(1.620, -.006, .080, .078, .072, mix("pescoco", "cabeca", .6))]
peitoral = ["aco", "aco", "aco_e", "aco", "aco_c", "aco_c", "aco", "aco_e", "aco", "ferrugem"]
for a, b, m in zip(T, T[1:], ["aco_e", "couro", "couro", peitoral, ["aco", "ferrugem", "aco", "aco", "aco_c", "aco_c", "aco", "aco", "aco_e", "aco"], "aco_e", "aco_e", "pele"]): liga(a, b, m)
tampa(T[0], "couro_e", False)
# o tabardo: um pano na frente e outro atrás, por cima do peitoral, preso no cinto, e solto dali pra baixo
def pano(z, s, lados):
    linhas = [(1.420, .115, "peito"), (1.280, .135, "peito"), (1.160, .128, mix("cintura", "peito", .6)), (1.040, .125, mix("cintura", "quadril", .5))]; fora = [.168, .186, .176, .160] if s > 0 else [.166, .160, .150, .142]; r = []
    for (y, w, o), f in zip(linhas, fora): r.append([ponto(x * w, y, s * f - s * abs(x) * .030, o) for x in (-1, -.34, .34, 1)])
    for y, w, f, q in ((.900, .140, .172, .35), (.700, .160, .186, .8), (.560, .170, .190, .95)):
        r.append([ponto(x * w, y + (.030 if abs(x) < .5 and y < .6 else 0), s * f - s * abs(x) * .026, {"quadril": round(1 - q, 3), ("coxa_e" if x > 0 else "coxa_d"): round(q * .7, 3), ("coxa_d" if x > 0 else "coxa_e"): round(q * .3, 3)}) for x in (-1, -.34, .34, 1)])
    for a, b in zip(r, r[1:]):
        for k, m in enumerate(("pano", "creme", "pano")): q = (a[k], a[k + 1], b[k + 1], b[k])[::-s]; face(m, *q); face("pano_e", *q[::-1])
pano(0, 1, 0); pano(0, -1, 0)
# o cinto, com a fivela e a bolsinha
anelao([volta(1.010, 0, .182, .150, .172, mix("quadril", "cintura", .5)), volta(1.012, 0, .196, .164, .186, mix("quadril", "cintura", .5)), volta(1.058, 0, .194, .162, .184, mix("quadril", "cintura", .6)), volta(1.060, 0, .180, .148, .170, mix("quadril", "cintura", .6))], ["couro_e", "couro_e", "couro", "couro"])
caixinha("ouro", mix("quadril", "cintura", .5), [(-.034, 1.066, .176), (.034, 1.066, .176), (.034, 1.004, .176), (-.034, 1.004, .176), (-.034, 1.066, .200), (.034, 1.066, .200), (.034, 1.004, .200), (-.034, 1.004, .200)])
caixinha("couro", "quadril", [(.120, 1.010, .110), (.205, 1.010, .070), (.200, .900, .070), (.120, .900, .110), (.150, 1.010, .180), (.230, 1.010, .130), (.225, .900, .135), (.150, .900, .185)])
# ---------- cabeça: rosto magro, nariz grande, elmo aberto
H = [volta(1.600, .012, .088, .080, .100, "cabeca"), volta(1.650, .010, .112, .100, .122, "cabeca"), volta(1.715, .004, .122, .116, .126, "cabeca"), volta(1.785, -.004, .122, .120, .122, "cabeca"), volta(1.850, -.012, .098, .100, .094, "cabeca")]
for a, b in zip(H, H[1:]): liga(a, b, "pele")
tampa(H[-1], "pele"); tampa(H[0], "pele_e", False)
galho([(0, 1.745, .118), (0, 1.700, .158), (0, 1.672, .176)], (.017, .026, .022), "cabeca", "pele", 5, bico=False); caixinha("pele_e", "cabeca", [(-.024, 1.672, .120), (.024, 1.672, .120), (.024, 1.656, .120), (-.024, 1.656, .120), (-.030, 1.676, .178), (.030, 1.676, .178), (.022, 1.658, .172), (-.022, 1.658, .172)])
for s in (1, -1):
    em = lambda u, v, f, w="olhos": ponto(s * (.050 + u * .026), 1.722 + v * .017, .1245 - abs(u) * .004 - (.006 if u > 0 else 0) + f, w)
    q = [em(u, v, 0) for u, v in ((-1, 0), (0, -1), (1, .1), (0, 1))]; face("olho", *(q if s > 0 else q[::-1])); face("olho", *(q[::-1] if s > 0 else q))
    q = [em(u, v, .003) for u, v in ((-.42, 0), (-.05, -.80), (.32, 0), (-.05, .80))]; face("iris", *q); face("iris", *q[::-1])
    q = [em(u, v, .005) for u, v in ((-.22, .05), (-.05, -.35), (.12, .05), (-.05, .45))]; face("preto", *q); face("preto", *q[::-1])
    galho([(s * .018, 1.756, .140), (s * .055, 1.768, .142), (s * .100, 1.752, .108)], (.013, .017), "testa", "barba", 4)   # sobrancelha branca, grossa
    galho([(s * .010, 1.662, .150), (s * .050, 1.652, .158), (s * .095, 1.618, .140)], (.017, .021), "cabeca", "barba", 5)   # bigode
    tubo([(s * .108, 1.735, .045), (s * .116, 1.680, .058), (s * .096, 1.625, .084)], [(.014, .030), (.020, .038), (.026, .040)], ["cabeca"] * 3, ["barba_e", "barba"], n=5)   # costeleta
# a boca e a barba: três mechas compridas, que balançam
caixinha("preto", "mandibula", [(-.030, 1.640, .080), (.030, 1.640, .080), (.030, 1.626, .080), (-.030, 1.626, .080), (-.026, 1.640, .128), (.026, 1.640, .128), (.026, 1.624, .128), (-.026, 1.624, .128)])
B = [volta(1.632, .060, .082, .020, .084, "cabeca", n=8), volta(1.560, .082, .092, .030, .088, "barba_1", n=8), volta(1.470, .104, .074, .030, .072, mix("barba_1", "barba_2", .5), n=8), volta(1.390, .118, .044, .024, .046, "barba_2", n=8)]
for a, b in zip(B, B[1:]): liga(b, a, ["barba_e", "barba", "barba", "barba", "barba_e", "barba", "barba", "barba"])
t = ponto(0, 1.300, .122, "barba_2")
for k in range(8): face("barba", B[-1][k], B[-1][(k + 1) % 8], t); face("barba", B[-1][(k + 1) % 8], B[-1][k], t)
for x, y, h in ((-.050, 1.500, .10), (.052, 1.510, .11)): galho([(x, y + .04, .130), (x * 1.1, y - .03, .155), (x * .9, y - h, .140)], (.024, .022), "barba_1", "barba", 5)
# elmo: cocuruto redondo, aba na testa, guarda-nuca, e o friso do meio
E = [volta(1.775, -.004, .140, .140, .142, "cabeca"), volta(1.800, -.006, .146, .146, .146, "cabeca"), volta(1.865, -.012, .130, .134, .126, "cabeca"), volta(1.920, -.018, .080, .086, .076, "cabeca")]
liga(E[0], E[1], "aco_c"); liga(E[1], E[2], ["aco", "aco_e", "aco", "aco", "aco_c", "aco_c", "aco", "ferrugem", "aco", "aco_e"]); liga(E[2], E[3], "aco"); tampa(E[-1], "aco")
N = [ponto(*p, "cabeca") for p in ((-.132, 1.780, -.030), (-.110, 1.780, -.105), (0, 1.780, -.142), (.110, 1.780, -.105), (.132, 1.780, -.030))]; M = [ponto(*p, "cabeca") for p in ((-.142, 1.640, -.020), (-.128, 1.590, -.125), (0, 1.575, -.172), (.128, 1.590, -.125), (.142, 1.640, -.020))]
for k in range(4): face("aco_e", N[k], N[k + 1], M[k + 1], M[k]); face("couro_e", M[k], M[k + 1], N[k + 1], N[k])
galho([(0, 1.800, .148), (0, 1.880, .110), (0, 1.932, .010), (0, 1.915, -.090), (0, 1.840, -.150)], (.012, .016, .018, .016, .012), "cabeca", "aco_c", 4, bico=False)
# a pluma, gasta: duas penas caídas pra trás
for (x, h, m) in ((.012, 0, "pluma"), (-.022, -.040, "pluma_e")):
    P = [(x, 1.915 + h * .3, -.050), (x * 1.4, 1.985 + h, -.120), (x * 1.9, 1.950 + h, -.215), (x * 2.2, 1.850 + h, -.285), (x * 2.2, 1.750 + h, -.300)]
    tubo(P, [(.014, .016), (.026, .036), (.030, .042), (.024, .034), (.010, .012)], ["pluma_1", "pluma_1", mix("pluma_1", "pluma_2", .5), "pluma_2", "pluma_2"], [m] * 4, n=5, ponta=(x * 2.2, 1.700 + h, -.290), bico=m)
# ---------- braços: ombreira em duas chapas, cotoveleira, manopla
def mao(l, s):
    w = "mao_" + l; x0, y0, z0 = s * .310, .850, .018; A = [[ponto(x0 + s * x, y0 + y, z0 + z, w) for x, z in q] for y, q in ((.045, ((-.030, -.034), (.030, -.034), (.030, .036), (-.030, .036))), (.005, ((-.038, -.044), (.038, -.044), (.040, .048), (-.038, .048))), (-.040, ((-.032, -.040), (.032, -.040), (.034, .044), (-.032, .044))))]
    for p, q in zip(A, A[1:]):
        for k in range(4): face("couro_e" if k != 1 and k != (3 if s < 0 else 1) else "aco_e", p[k], p[(k + 1) % 4], q[(k + 1) % 4], q[k])
    face("couro_e", *A[0][::-1]); face("couro_e", *A[-1])
    galho([(x0 - s * .026, y0 + .016, z0 + .036), (x0 - s * .046, y0 - .008, z0 + .056), (x0 - s * .024, y0 - .034, z0 + .062)], (.016, .015), w, "couro_e", 4)
    for zz in (-.028, .002, .032): galho([(x0 + s * .024, y0 - .034, z0 + zz), (x0 + s * .002, y0 - .058, z0 + zz + .004), (x0 - s * .034, y0 - .040, z0 + zz + .006)], (.017, .016), w, "couro_e", 4)
for l, s in (("e", 1), ("d", -1)):
    br, an, ma = "braco_" + l, "ante_" + l, "mao_" + l
    tubo([(s * .200, 1.440, -.006), (s * .245, 1.420, -.006), (s * .262, 1.330, -.008), (s * .278, 1.215, -.014), (s * .285, 1.150, -.018), (s * .294, 1.060, -.010), (s * .303, .945, .006), (s * .308, .890, .012)],
        [(.052, .066), (.074, .078), (.066, .070), (.056, .058), (.052, .056), (.056, .060), (.044, .048), (.040, .044)], [mix("peito", br, .3), mix("peito", br, .75), br, br, mix(br, an, .5), an, mix(an, ma, .3), ma], ["aco_e", "couro", "couro", "couro", "aco_e", "aco", "couro_e"], n=7)
    for y0, y1, r0, r1, m in ((1.500, 1.400, .055, .118, "aco"), (1.430, 1.335, .100, .112, "aco_e")):   # ombreira
        a = [ponto(s * (.232 + .30 * (1.42 - y0)) + r0 * cos(tau * k / 8), y0 + .02 * abs(cos(tau * k / 8)), -.006 + r0 * 1.02 * sin(tau * k / 8), br) for k in range(8)]; b = [ponto(s * .262 + r1 * cos(tau * k / 8), y1 + (.020 if s * cos(tau * k / 8) < 0 else 0), -.006 + r1 * 1.02 * sin(tau * k / 8), br) for k in range(8)]
        for k in range(8): q = (k + 1) % 8; face(m if k not in (1, 6) else "aco_c", a[k], a[q], b[q], b[k]); face("couro_e", b[k], b[q], a[q], a[k])
        face(m, *a[::-1]); face(m, *a)
    galho([(s * .240, 1.150, -.020), (s * .335, 1.150, -.022)], (.062, .050), an, "aco_c", 6, bico=False)
    mao(l, s)
# ---------- pernas: coxote, joelheira, greva e bota
def pe(l, s):
    w, d = "pe_" + l, "dedos_" + l; x0 = s * .116; Q = [[ponto(x0 + s * x, y, z, o) for x, y, z in q] for o, q in ((w, ((-.046, .125, -.080), (.046, .125, -.080), (.052, 0, -.092), (-.052, 0, -.092))), (w, ((-.050, .128, .018), (.052, .128, .016), (.062, 0, .020), (-.056, 0, .022))), (mix(w, d, .5), ((-.052, .078, .092), (.058, .078, .086), (.068, 0, .092), (-.056, 0, .098))), (d, ((-.036, .050, .170), (.046, .050, .162), (.050, 0, .176), (-.036, 0, .184))))]
    for a, b, m in zip(Q, Q[1:], ("couro", "aco_e", "aco")):
        for k in range(4): face(m if k != 2 else "couro_e", a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
    face("couro", *Q[0]); face("aco", *Q[-1][::-1])
for l, s in (("e", 1), ("d", -1)):
    cx, ca, p = "coxa_" + l, "canela_" + l, "pe_" + l
    tubo([(s * .085, .960, -.002), (s * .104, .860, .002), (s * .112, .700, .010), (s * .115, .560, .016), (s * .115, .495, .018), (s * .115, .400, .002), (s * .115, .250, -.012), (s * .115, .120, -.020)],
        [(.078, .090), (.098, .104), (.086, .092), (.072, .078), (.068, .074), (.074, .080), (.060, .064), (.054, .058)], [mix("quadril", cx, .4), cx, cx, mix(cx, ca, .25), mix(cx, ca, .6), ca, ca, mix(ca, p, .6)], ["couro", "aco_e", "couro", "couro", ["aco", "aco", "aco_e", "aco_e", "aco_e", "aco", "aco_c"], ["aco", "aco", "aco_e", "aco_e", "aco_e", "aco", "ferrugem"], "couro"], n=7, giro=90)
    galho([(s * .115, .510, .050), (s * .115, .505, .112)], (.062, .034), mix(cx, ca, .55), "aco_c", 6, bico=False)   # joelheira
    pe(l, s)
# ---------- a espada: comprida, de um gume cansado
hx, hy, hz = O["espada"][1]; w = "espada"
galho([(hx, hy - .115, hz), (hx, hy + .060, hz)], (.017, .017), w, "couro", 5, bico=False); galho([(hx, hy - .150, hz), (hx, hy - .112, hz)], (.030, .026), w, "ouro", 6, bico=False)
caixinha("ouro", w, [(hx - .022, hy + .088, hz - .120), (hx + .022, hy + .088, hz - .120), (hx + .022, hy + .058, hz - .120), (hx - .022, hy + .058, hz - .120), (hx - .022, hy + .088, hz + .120), (hx + .022, hy + .088, hz + .120), (hx + .022, hy + .058, hz + .120), (hx - .022, hy + .058, hz + .120)])
L = [[ponto(hx + x, hy + y, hz + z, w) for x, z in ((0, -g), (.011, 0), (0, g), (-.011, 0))] for y, g in ((.086, .040), (.420, .036), (.760, .030))]; t = ponto(hx, hy + .900, hz, w)
for a, b in zip(L, L[1:]):
    for k in range(4): face("aco_c" if k in (0, 3) else "aco", a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
for k in range(4): face("aco_c", L[-1][k], t, L[-1][(k + 1) % 4])
# ---------- o escudo: em gota, vinho de faixa creme, com o aro batido. Fica do lado de fora do antebraço
FORMA = [(0, .300), (.150, .285), (.215, .190), (.210, .020), (.140, -.190), (0, -.340), (-.140, -.190), (-.210, .020), (-.215, .190), (-.150, .285)]
def escudo(em, f):   # em(u, v, d) -> ponto: u pro lado, v pra cima, d pra fora
    n = len(FORMA); b = [em(u, v, .012 - .9 * u * u) for u, v in FORMA]; i = [em(u * .84, v * .86, .030 - .7 * u * u) for u, v in FORMA]; o = [em(u * 1.02, v * 1.02, -.012 - .9 * u * u) for u, v in FORMA]; c = [em(u * .34, v * .80, .046) for u, v in FORMA]; r = [em(u * .84, v * .86, -.018 - .7 * u * u) for u, v in FORMA]
    for k in range(n):
        q = (k + 1) % n; f("aco_c" if k in (0, 9, 3) else "aco", b[k], b[q], i[q], i[k]); f("aco_e", o[k], o[q], b[q], b[k]); f("pano" if k % 5 else "pano_e", i[k], i[q], c[q], c[k]); f("aco_e", o[q], o[k], r[k], r[q]); f("madeira" if k % 2 else "madeira_e", r[q], r[k], em(0, 0, -.022))
        f("creme", c[k], c[q], em(0, 0, .058))
    m = [em(.075 * cos(tau * k / 8), .075 * sin(tau * k / 8), .052) for k in range(8)]; t = em(0, 0, .105)
    for k in range(8): f("ouro", m[k], m[(k + 1) % 8], t)
    for u, v in ((-.06, .215), (.06, .215), (0, -.20)):   # as marcas de pancada
        f("ferrugem", em(u - .030, v, .062), em(u + .034, v + .022, .062), em(u + .010, v - .012, .062)); f("ferrugem", em(u + .010, v - .012, .062), em(u + .034, v + .022, .062), em(u - .030, v, .062))
cx, cy, cz = O["escudo"][1]
def dois(m, *ps): face(m, *ps); face(m, *ps[::-1])
escudo(lambda u, v, d: ponto(cx + .060 + d, cy + v, cz - u, "escudo"), dois)

if __name__ == "__main__":
    grava("cavaleiro")
    import solto
    solto.limpa()
    for m in ("aco", "aco_e", "aco_c", "pano", "pano_e", "creme", "couro", "couro_e", "madeira", "madeira_e", "ouro", "ferrugem"): solto.MAT[m] = (CORES[m], .4 if m.startswith(("aco", "ouro")) else 1, 0)
    escudo(lambda u, v, d: (u * 1.25, .42 + v * 1.18, d + .02), lambda m, *ps: solto.face(m, *ps, dois=True))
    # as costas, que é o que se vê na 1ª pessoa: a ripa em pé e as duas correias, em arco pro braço passar
    def bloco(m, x0, x1, y0, y1, z0, z1):
        p = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        for q in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): solto.face(m, *[p[i] for i in q], dois=True)
    bloco("couro_e", -.024, .024, .27, .57, -.030, -.012)
    for y in (.335, .475):
        for s in (1, -1): bloco("couro", *sorted((s * .070, s * .098)), y, y + .034, -.062, -.006)
        bloco("couro", -.098, .098, y, y + .034, -.074, -.058)
    solto.grava("escudo_do_cavaleiro")
