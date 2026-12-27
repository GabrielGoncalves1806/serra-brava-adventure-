#!/usr/bin/env python3
# O coelho (M19), numa pele só, facetada, com as cores do de antes: anca redonda, pé comprido deitado no chão, orelhão e pompom. Escreve assets/modelos/coelho.glb: python3 referencia/modelos/coelho.py
from pele import ponto, face, mix, anel, liga, tampa, tubo, olho, orelha, grava, OSSOS as O, CORES

CORES.update(pelo="#b99b78", claro="#eee0ce", rosa="#e09a9c", olho="#201b18")
P_, C_, R_, N_ = "pelo", "claro", "rosa", "olho"
O.update({"lombo": (None, (0, .20, -.045)), "quadril": ("lombo", (0, .20, -.09)), "peito": ("lombo", (0, .20, .015)), "costelas": ("peito", (0, .185, .03)), "crista": ("peito", (0, .26, .04)),
    "pescoco": ("peito", (0, .225, .095)), "nuca": ("pescoco", (0, .250, .125)), "cabeca": ("nuca", (0, .280, .150)), "mandibula": ("cabeca", (0, .258, .215)), "olhos": ("cabeca", (0, .322, .222)),
    "rabo_1": ("quadril", (0, .205, -.225)), "rabo_2": ("rabo_1", (0, .213, -.240)), "rabo_3": ("rabo_2", (0, .222, -.255)), "rabo_4": ("rabo_3", (0, .232, -.268)), "rabo_fim": ("rabo_4", (0, .245, -.280))})
for l, s in (("e", 1), ("d", -1)):
    O["orelha_" + l] = ("cabeca", (s * .030, .368, .160))
    O["escapula_" + l] = ("peito", (s * .045, .235, .060)); O["umero_" + l] = ("escapula_" + l, (s * .052, .155, .112)); O["ante_" + l] = ("umero_" + l, (s * .056, .108, .070)); O["mao_" + l] = ("ante_" + l, (s * .052, .050, .096)); O["dedos_f_" + l] = ("mao_" + l, (s * .052, .016, .108))
    O["coxa_" + l] = ("quadril", (s * .072, .190, -.105)); O["canela_" + l] = ("coxa_" + l, (s * .094, .118, -.030)); O["jarrete_" + l] = ("canela_" + l, (s * .088, .046, -.160)); O["dedos_t_" + l] = ("jarrete_" + l, (s * .088, .016, -.062))
# ---------- tronco: baixo na frente, a anca redonda atrás
cost = {"peito": .5, "costelas": .5}
T = [anel(.200, -.232, -20, .035, .036, .045, "quadril", gordo=1.1),
    anel(.203, -.200, -8, .084, .082, .088, "quadril", sh=.64, gordo=1.1),
    anel(.208, -.130, 0, .116, .112, .108, "quadril", sh=.62, lo=.64, gordo=1.1),
    anel(.203, -.055, 0, .114, .112, .106, mix("lombo", "quadril", .5), sh=.62, lo=.64, gordo=1.1),
    anel(.194, .015, 0, .100, .094, .100, cost, sh=.62, lo=.64, gordo=1.1),
    anel(.196, .075, 8, .086, .080, .094, "peito", sh=.62, lo=.64, gordo=1.1),
    anel(.220, .115, 28, .070, .064, .084, mix("peito", "pescoco", .6), sh=.62, lo=.66, gordo=1.1),
    anel(.252, .140, 35, .058, .054, .062, mix("pescoco", "nuca", .6), sh=.62, lo=.64, gordo=1.1)]
lado = [P_, P_, P_, C_, C_, P_, P_, P_]
for a, b, m in zip(T, T[1:], [P_, P_, lado, lado, lado, [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, C_, C_, C_, C_, P_, P_]]): liga(a, b, m)
tampa(T[0], P_, False)
# ---------- cabeça redonda, de focinho curto
H = [anel(.284, .143, 22, .066, .064, .064, mix("nuca", "cabeca", .7), sh=.64, lo=.70),
    anel(.306, .172, 4, .079, .070, .072, "cabeca", sh=.66, lo=.76, vy=-.006, su=.84),
    anel(.306, .215, -4, .078, .064, .066, "cabeca", sh=.66, lo=.78, vy=-.010, su=.84),
    anel(.294, .262, -12, .055, .046, .042, "cabeca", sh=.66, lo=.80, vy=-.008, su=.84),
    anel(.284, .292, -12, .032, .028, .024, "cabeca", sh=.68, lo=.80, su=.84)]
for a, b, m in zip([T[-1]] + H, H, [[P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, C_, C_, C_, C_, P_, P_], [P_, C_, C_, C_, C_, C_, C_, P_]]): liga(a, b, m)
tampa(H[-1], C_)
# nariz rosa, em triângulo, e o queixinho
n = [ponto(x, y, z, "cabeca") for x, y, z in ((-.015, .302, .294), (.015, .302, .294), (0, .284, .302), (0, .300, .308))]; face(R_, n[0], n[3], n[1]); face(R_, n[1], n[3], n[2]); face(R_, n[2], n[3], n[0])
q = [ponto(x, y, z, "mandibula") for x, y, z in ((-.028, .262, .232), (.028, .262, .232), (.014, .262, .288), (-.014, .262, .288), (0, .242, .240), (0, .250, .282))]
for t in ((q[0], q[4], q[1]), (q[0], q[3], q[5]), (q[0], q[5], q[4]), (q[1], q[4], q[5]), (q[1], q[5], q[2]), (q[2], q[5], q[3]), (q[0], q[1], q[2], q[3])): face(C_, *t)
for l, s in (("e", 1), ("d", -1)):
    olho(.0755, .320, .216, .0165, s, None, "olho", "claro", cova=C_, vira=.55, sobe=1.15)
    orelha(s, "orelha_" + l, P_, R_, (.032, .362, .160), (.066, .605, .118), .027, .018)
# ---------- pompom
rb = tubo([(0, .205, -.212), (0, .216, -.242), (0, .228, -.268)], [(.026, .026), (.046, .044), (.036, .034)], ["quadril", mix("rabo_1", "rabo_2", .6), "rabo_3"], [C_, C_], ponta=(0, .240, -.292), bico=C_); face(C_, *rb[0][::-1])
# ---------- pernas
def pe(x, z0, z1, w, alto, osso):  # pé macio: atrás baixo, dedos na frente
    a = [ponto(x + u * w, y, z0, osso) for u, y in ((-.7, alto), (.7, alto), (.9, 0), (-.9, 0))]; b = [ponto(x + u * w, y, z1 - (z1 - z0) * .3, osso) for u, y in ((-.8, alto * .95), (.8, alto * .95), (1.05, 0), (-1.05, 0))]; c = [ponto(x + u * w, y, z1, osso) for u, y in ((-.45, alto * .45), (.45, alto * .45), (.55, 0), (-.55, 0))]
    for r, t in ((a, b), (b, c)):
        for k in range(4): face(P_, r[k], t[k], t[(k + 1) % 4], r[(k + 1) % 4])
    face(P_, *c[::-1]); face(P_, *a)
for l, s in (("e", 1), ("d", -1)):
    es, um, an, ma, df = [k + l for k in ("escapula_", "umero_", "ante_", "mao_", "dedos_f_")]
    tubo([(s * .052, .235, .065), (s * .064, .180, .090), (s * .062, .125, .086), (s * .056, .080, .084), (s * .053, .036, .100)], [(.018, .030), (.030, .042), (.027, .032), (.019, .021), (.018, .019)], [es, mix(es, um, .4), mix(um, an, .4), an, mix(an, ma, .7)], [P_, P_, P_, P_])
    pe(s * .052, .084, .134, .021, .028, df)
    cx, ca, ja, dt = [k + l for k in ("coxa_", "canela_", "jarrete_", "dedos_t_")]
    # a anca: uma coxa grande por cima do corpo, a canela dobrada, e o pé deitado
    tubo([(s * .070, .275, -.120), (s * .100, .225, -.115), (s * .112, .155, -.085), (s * .104, .105, -.075), (s * .094, .065, -.125)], [(.026, .044), (.034, .080), (.036, .088), (.030, .062), (.024, .034)], [cx, cx, mix(cx, ca, .3), mix(cx, ca, .7), mix(ca, ja, .4)], [P_, P_, P_, P_])
    tubo([(s * .090, .050, -.172), (s * .088, .030, -.110), (s * .088, .024, -.050)], [(.021, .021), (.022, .020), (.024, .018)], [ja, ja, mix(ja, dt, .6)], [P_, P_])
    pe(s * .088, -.090, -.012, .025, .032, dt)

if __name__ == "__main__":
    grava("coelho")
