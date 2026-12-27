#!/usr/bin/env python3
# O javali (M19), numa pele só, facetada, com as cores do de antes: corcova alta, cunha de cabeça, disco no focinho, presa. Escreve assets/modelos/javali.glb: python3 referencia/modelos/javali.py
from pele import ponto, face, mix, anel, liga, tampa, caixinha, tubo, galho, casco, olho, orelha, grava, V, OSSOS as O, CORES

CORES.update(pelo="#5d483c", crina="#352822", focinho="#8a6a5a", presa="#efe3c8", olho="#1a1412", preto="#1a1412")
C_, P_, F_, N_ = "crina", "pelo", "focinho", "preto"
O.update({"lombo": (None, (0, .62, -.06)), "quadril": ("lombo", (0, .60, -.17)), "peito": ("lombo", (0, .62, .05)), "costelas": ("peito", (0, .58, .08)), "crista": ("peito", (0, .88, .14)),
    "pescoco": ("peito", (0, .635, .28)), "nuca": ("pescoco", (0, .625, .36)), "cabeca": ("nuca", (0, .61, .43)), "mandibula": ("cabeca", (0, .485, .56)), "olhos": ("cabeca", (0, .628, .605)),
    "rabo_1": ("quadril", (0, .67, -.52)), "rabo_2": ("rabo_1", (0, .605, -.560)), "rabo_3": ("rabo_2", (0, .54, -.580)), "rabo_4": ("rabo_3", (0, .475, -.590)), "rabo_fim": ("rabo_4", (0, .40, -.592))})
for l, s in (("e", 1), ("d", -1)):
    O["orelha_" + l] = ("cabeca", (s * .125, .765, .44))
    O["escapula_" + l] = ("peito", (s * .15, .74, .17)); O["umero_" + l] = ("escapula_" + l, (s * .165, .47, .285)); O["ante_" + l] = ("umero_" + l, (s * .172, .345, .175)); O["mao_" + l] = ("ante_" + l, (s * .165, .155, .238)); O["dedos_f_" + l] = ("mao_" + l, (s * .165, .045, .255))
    O["coxa_" + l] = ("quadril", (s * .14, .505, -.35)); O["canela_" + l] = ("coxa_" + l, (s * .158, .335, -.225)); O["jarrete_" + l] = ("canela_" + l, (s * .150, .180, -.405)); O["dedos_t_" + l] = ("jarrete_" + l, (s * .150, .045, -.370))
# ---------- tronco: a corcova no ombro, e a garupa baixa
cost = {"peito": .5, "costelas": .5}
T = [anel(.625, -.545, -25, .075, .075, .10, "quadril", gordo=1.12),
    anel(.600, -.480, -10, .175, .150, .19, "quadril", sh=.62, gordo=1.12),
    anel(.590, -.360, 0, .232, .205, .235, "quadril", sh=.60, lo=.62, gordo=1.12),
    anel(.585, -.190, 0, .252, .255, .265, mix("lombo", "quadril", .5), sh=.56, lo=.62, gordo=1.12),
    anel(.590, -.030, 0, .268, .300, .290, mix("lombo", "peito", .5), sh=.54, lo=.62, gordo=1.12),
    anel(.595, .115, 0, .282, .335, .300, cost, sh=.52, lo=.62, gordo=1.12),
    anel(.605, .235, 5, .275, .315, .290, "peito", sh=.52, lo=.60, gordo=1.12),
    anel(.610, .335, 4, .245, .265, .245, mix("peito", "pescoco", .5), sh=.56, lo=.62, gordo=1.12),
    anel(.610, .405, 0, .215, .215, .215, mix("pescoco", "nuca", .5), sh=.60, lo=.64, gordo=1.12)]
dorso = [C_, P_, P_, P_, P_, P_, P_, C_]; flanco = [C_, P_, P_, C_, C_, P_, P_, C_]
for a, b, m in zip(T, T[1:], [dorso, dorso, dorso, dorso, dorso, flanco, flanco, dorso]): liga(a, b, m)
tampa(T[0], P_, False); tampa(T[-1], P_)
# a pelagem do ombro acaba em pontas, por cima do lombo
for k, (dx, dy, dz) in {1: (1.05, .0, -.055), 7: (1.05, .0, -.055), 2: (1.03, 0, .015), 6: (1.03, 0, .015), 3: (1.08, -.02, -.05), 5: (1.08, -.02, -.05)}.items():
    x, y, z = V[T[5][k]]; V[T[5][k]] = (x * dx, y + dy, z + dz)
# ---------- cabeça: uma cunha, do cangote ao disco
H = [anel(.615, .360, -8, .205, .200, .200, mix("nuca", "cabeca", .4), sh=.62, lo=.66, gordo=1.06),
    anel(.612, .470, -12, .195, .180, .195, "cabeca", sh=.64, lo=.74, vy=-.02, su=.86, gordo=1.06),
    anel(.585, .575, -17, .165, .145, .135, "cabeca", sh=.62, lo=.78, vy=-.03, su=.84, gordo=1.06),
    anel(.545, .680, -19, .118, .112, .088, "cabeca", sh=.62, lo=.80, vy=-.012, su=.84, gordo=1.06),
    anel(.505, .770, -17, .090, .086, .058, "cabeca", sh=.66, lo=.84, su=.86, gordo=1.06),
    anel(.478, .830, -12, .078, .074, .050, "cabeca", sh=.68, lo=.84, su=.86, gordo=1.06)]
for a, b, m in zip(H, H[1:], [[C_, P_, P_, P_, P_, P_, P_, C_], [C_, P_, P_, P_, P_, P_, P_, C_], [P_, P_, P_, N_, N_, P_, P_, P_], [P_, P_, P_, N_, N_, P_, P_, P_], [P_, P_, F_, N_, N_, F_, P_, P_]]): liga(a, b, m)
D = [anel(.472, .826, -12, .092, .088, .066, "cabeca", sh=.72, lo=.76, su=.84), anel(.466, .862, -12, .086, .082, .062, "cabeca", sh=.72, lo=.76, su=.84)]
tampa(D[0], F_, False); liga(D[0], D[1], F_); tampa(D[1], F_)
for s in (1, -1):  # narinas
    i = [ponto(s * x, y, z, "cabeca") for x, y, z in ((.018, .492, .872), (.044, .498, .872), (.046, .462, .8635), (.024, .456, .8635))]; face(N_, *(i if s < 0 else i[::-1]))
# mandíbula, e as presas que saem dela
J = [[ponto(x, y, z, "mandibula") for x, y, z in q] for q in ([(-.105, .478, .560), (.105, .478, .560), (.080, .405, .565), (-.080, .405, .565)], [(-.078, .462, .690), (.078, .462, .690), (.058, .400, .690), (-.058, .400, .690)], [(-.056, .438, .800), (.056, .438, .800), (.040, .396, .790), (-.040, .396, .790)])]
for a, b in zip(J, J[1:]):
    for k, m in enumerate((N_, P_, P_, P_)): face(m, a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
face(P_, *J[-1][::-1]); face(P_, *J[0])
for s in (1, -1):
    galho([(s * .062, .440, .755), (s * .108, .470, .790), (s * .128, .530, .800), (s * .116, .610, .782)], [.022, .021, .015], "mandibula", "presa", n=4)
    olho(.1575, .628, .602, .0245, s, None, "olho", "presa", cova=C_, vira=.9)
for l, s in (("e", 1), ("d", -1)): orelha(s, "orelha_" + l, C_, P_, (.128, .765, .440), (.190, .915, .405), .052, .045)
# bochecha: um tufo de cada lado
for s in (1, -1):
    a, b, c, d = (ponto(s * x, y, z, "cabeca") for x, y, z in ((.165, .600, .500), (.150, .485, .515), (.176, .530, .560), (.215, .485, .440)))
    for q in ((a, c, d), (c, b, d), (b, a, d)): face(C_, *(q if s < 0 else q[::-1]))
# ---------- a crina: do cangote ao meio do lombo, e levanta quando ele se arrepia. Os dois da frente vão com o pescoço, senão boiam em cima da nuca quando ela sobe
meio = mix("peito", "pescoco", .5); vai = {.245: ("crista", "crista", meio, .085), .330: (meio, {"crista": .5, "peito": .25, "pescoco": .25}, mix("pescoco", "nuca", .5), .062)}  # z: peso da base, da ponta e da frente, e quanto a frente afunda
for z, y, t, h in ((-.17, .822, .060, .090), (-.06, .886, .068, .105), (.045, .934, .076, .120), (.150, .957, .080, .125), (.245, .943, .078, .118), (.330, .902, .070, .100)):
    ba, po, fr, fundo = vai.get(z, ("crista", "crista", "crista", .03)); a = ponto(-t * .8, y - .045, z + .02, ba); b = ponto(t * .8, y - .045, z + .02, ba); c = ponto(0, y - fundo, z + t * 1.0, fr); d = ponto(0, y + h * .62, z - t * 1.25, po)
    face(C_, a, c, d); face(C_, c, b, d); face(C_, b, a, d)
# ---------- rabo: um cordão com um tufo na ponta
r = [O["rabo_%d" % k][1] for k in (1, 2, 3, 4)]
rb = tubo([(0, .690, -.500), r[1], r[2], r[3], (0, .430, -.592)], [(.024, .022), (.017, .016), (.015, .014), (.024, .022), (.020, .018)], [mix("quadril", "rabo_1", .5), mix("rabo_1", "rabo_2", .5), mix("rabo_2", "rabo_3", .5), "rabo_4", "rabo_4"], [P_, P_, C_, C_], n=4, ponta=(0, .370, -.596), bico=C_)
face(P_, *rb[0][::-1])
# ---------- pernas: curtas e grossas em cima, finas embaixo, com casco
for l, s in (("e", 1), ("d", -1)):
    es, um, an, ma, df = [q + l for q in ("escapula_", "umero_", "ante_", "mao_", "dedos_f_")]
    tubo([(s * .165, .790, .185), (s * .196, .690, .215), (s * .204, .560, .245), (s * .192, .440, .215), (s * .180, .350, .185), (s * .170, .240, .210), (s * .166, .160, .236), (s * .165, .078, .250)],
        [(.050, .078), (.086, .134), (.098, .148), (.092, .124), (.077, .092), (.056, .063), (.048, .053), (.050, .054)],
        [es, es, mix(es, um, .45), mix(um, an, .3), mix(um, an, .65), an, mix(an, ma, .5), mix(ma, df, .5)], [P_, P_, P_, P_, C_, C_, C_])
    casco(s * .165, .264, .060, .085, df, N_)
    cx, ca, ja, dt = [q + l for q in ("coxa_", "canela_", "jarrete_", "dedos_t_")]
    tubo([(s * .140, .680, -.340), (s * .178, .580, -.335), (s * .190, .460, -.305), (s * .172, .345, -.245), (s * .162, .285, -.285), (s * .154, .220, -.360), (s * .150, .175, -.398), (s * .150, .078, -.375)],
        [(.056, .090), (.092, .156), (.096, .156), (.079, .110), (.065, .085), (.051, .064), (.046, .055), (.048, .053)],
        [cx, cx, cx, mix(cx, ca, .5), ca, ca, mix(ca, ja, .5), mix(ja, dt, .5)], [P_, P_, P_, P_, C_, C_, C_])
    casco(s * .150, -.360, .058, .085, dt, N_)

if __name__ == "__main__":
    grava("javali")
