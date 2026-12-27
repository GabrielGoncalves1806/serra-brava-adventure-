#!/usr/bin/env python3
# O cervo (M19), numa pele só, facetada, com as cores do de antes: perna fina, pescoço comprido, galhada, e o rabo branco que levanta na fuga. Escreve assets/modelos/cervo.glb: python3 referencia/modelos/cervo.py
from pele import ponto, face, mix, anel, liga, tampa, caixinha, tubo, galho, casco, olho, orelha, grava, V, OSSOS as O, CORES

CORES.update(pelo="#a5764a", claro="#ecdcc0", escuro="#6b4a30", galhada="#d3b78a", olho="#201b18", preto="#201b18")
P_, C_, E_, N_ = "pelo", "claro", "escuro", "preto"
O.update({"lombo": (None, (0, .90, -.06)), "quadril": ("lombo", (0, .91, -.17)), "peito": ("lombo", (0, .90, .06)), "costelas": ("peito", (0, .85, .10)), "crista": ("peito", (0, 1.0, .20)),
    "pescoco": ("peito", (0, .97, .36)), "nuca": ("pescoco", (0, 1.17, .455)), "cabeca": ("nuca", (0, 1.355, .515)), "mandibula": ("cabeca", (0, 1.335, .62)), "olhos": ("cabeca", (0, 1.392, .640)),
    "rabo_1": ("quadril", (0, .985, -.480)), "rabo_2": ("rabo_1", (0, .950, -.522)), "rabo_3": ("rabo_2", (0, .910, -.545)), "rabo_4": ("rabo_3", (0, .870, -.555)), "rabo_fim": ("rabo_4", (0, .820, -.560))})
for l, s in (("e", 1), ("d", -1)):
    O["orelha_" + l] = ("cabeca", (s * .062, 1.440, .505))
    O["escapula_" + l] = ("peito", (s * .10, 1.00, .24)); O["umero_" + l] = ("escapula_" + l, (s * .110, .775, .380)); O["ante_" + l] = ("umero_" + l, (s * .120, .660, .262)); O["mao_" + l] = ("ante_" + l, (s * .115, .345, .305)); O["dedos_f_" + l] = ("mao_" + l, (s * .115, .060, .320))
    O["coxa_" + l] = ("quadril", (s * .110, .860, -.370)); O["canela_" + l] = ("coxa_" + l, (s * .128, .630, -.250)); O["jarrete_" + l] = ("canela_" + l, (s * .115, .420, -.470)); O["dedos_t_" + l] = ("jarrete_" + l, (s * .115, .060, -.430))
# ---------- tronco e pescoço
cost = {"peito": .5, "costelas": .5}
T = [anel(.935, -.500, -28, .058, .060, .075, "quadril", gordo=1.1),
    anel(.915, -.445, -10, .132, .128, .145, "quadril", sh=.62, gordo=1.1),
    anel(.905, -.330, 0, .170, .150, .175, "quadril", sh=.60, gordo=1.1),
    anel(.895, -.165, 0, .152, .146, .180, mix("lombo", "quadril", .5), sh=.58, gordo=1.1),
    anel(.885, -.005, 0, .162, .154, .222, mix("lombo", "peito", .5), sh=.60, gordo=1.1),
    anel(.880, .140, 0, .180, .168, .245, cost, sh=.58, lo=.60, gordo=1.1),
    anel(.892, .270, 8, .176, .175, .240, "peito", sh=.56, lo=.58, gordo=1.1),
    anel(.945, .362, 34, .140, .155, .215, mix("peito", "pescoco", .45), sh=.60, lo=.62, gordo=1.1),
    anel(1.050, .428, 58, .104, .115, .145, "pescoco", sh=.62, lo=.64, gordo=1.1),
    anel(1.165, .468, 63, .086, .094, .110, mix("pescoco", "nuca", .5), sh=.62, lo=.64, gordo=1.1),
    anel(1.275, .505, 58, .078, .084, .088, mix("nuca", "cabeca", .4), sh=.62, lo=.62, gordo=1.1)]
corpo = [P_, P_, P_, C_, C_, P_, P_, P_]; anca = [P_, P_, P_, P_, P_, P_, P_, P_]
for a, b, m in zip(T, T[1:], [[C_, P_, C_, C_, C_, C_, P_, C_], anca, corpo, corpo, corpo, corpo, anca, [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, P_, C_, C_, P_, P_, P_]]): liga(a, b, m)
tampa(T[0], C_, False)
# o pelo do pescoço cai em pontas por cima do peito
for k, (dx, dy, dz) in {2: (1.10, -.035, -.01), 6: (1.10, -.035, -.01), 3: (1.04, .01, .01), 5: (1.04, .01, .01), 4: (1, -.05, .015)}.items():
    x, y, z = V[T[7][k]]; V[T[7][k]] = (x * dx, y + dy, z + dz)
# ---------- cabeça
H = [anel(1.335, .520, 36, .083, .084, .084, mix("nuca", "cabeca", .7), sh=.62, lo=.66),
    anel(1.385, .555, 0, .094, .074, .088, "cabeca", sh=.62, lo=.74, vy=-.012, su=.86),
    anel(1.380, .640, -8, .080, .068, .066, "cabeca", sh=.62, lo=.74, vy=-.006, su=.84),
    anel(1.358, .725, -12, .054, .051, .038, "cabeca", sh=.64, lo=.80, su=.85),
    anel(1.338, .805, -9, .043, .041, .027, "cabeca", sh=.68, lo=.84, su=.85),
    anel(1.331, .848, -6, .038, .034, .022, "cabeca", sh=.68, lo=.84, su=.85)]
for a, b, m in zip([T[-1]] + H, H, [[P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, P_, C_, C_, P_, P_, P_], [P_, P_, C_, N_, N_, C_, P_, P_], [E_, E_, C_, N_, N_, C_, E_, E_]]): liga(a, b, m)
tampa(H[-1], E_)
caixinha(N_, "cabeca", [(-.028, 1.368, .832), (.028, 1.368, .832), (.026, 1.330, .842), (-.026, 1.330, .842), (-.021, 1.360, .868), (.021, 1.360, .868), (.012, 1.334, .864), (-.012, 1.334, .864)])
J = [[ponto(x, y, z, "mandibula") for x, y, z in q] for q in ([(-.052, 1.322, .620), (.052, 1.322, .620), (.036, 1.286, .630), (-.036, 1.286, .630)], [(-.040, 1.318, .735), (.040, 1.318, .735), (.027, 1.290, .735), (-.027, 1.290, .735)], [(-.029, 1.310, .832), (.029, 1.310, .832), (.018, 1.293, .824), (-.018, 1.293, .824)])]
for a, b in zip(J, J[1:]):
    for k, m in enumerate((N_, C_, C_, C_)): face(m, a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
face(C_, *J[-1][::-1]); face(C_, *J[0])
for l, s in (("e", 1), ("d", -1)):
    olho(.0790, 1.395, .640, .0225, s, None, "olho", "claro", cova=E_, vira=.7)
    orelha(s, "orelha_" + l, P_, C_, (.066, 1.440, .505), (.205, 1.535, .470), .040, .030)
    # galhada: a haste sobe abrindo, com três pontas
    galho([(s * .036, 1.440, .520), (s * .072, 1.520, .490), (s * .135, 1.610, .455), (s * .205, 1.700, .452), (s * .248, 1.800, .485), (s * .262, 1.900, .535)], [.0235, .0215, .0190, .0165, .0125], "cabeca", "galhada", n=5)
    galho([(s * .060, 1.500, .500), (s * .066, 1.555, .565), (s * .070, 1.640, .610)], [.0145, .0110], "cabeca", "galhada")
    galho([(s * .125, 1.600, .458), (s * .118, 1.700, .505), (s * .112, 1.785, .560)], [.0150, .0115], "cabeca", "galhada")
    galho([(s * .200, 1.695, .452), (s * .290, 1.780, .430), (s * .355, 1.875, .425)], [.0140, .0105], "cabeca", "galhada")
# ---------- a espinha escura do dorso: rente, e só se mexe com o peito
for z, y in ((-.06, 1.043), (.06, 1.049), (.18, 1.067)):
    a, b, c, d = (ponto(x, yy, zz, "peito") for x, yy, zz in ((-.030, y - .012, z), (.030, y - .012, z), (0, y - .010, z + .07), (0, y + .016, z - .06))); face(E_, a, c, d); face(E_, c, b, d); face(E_, b, a, d)
# ---------- rabo: castanho por cima, branco por baixo
r = [O["rabo_%d" % k][1] for k in (1, 2, 3, 4)]; tinta = [P_, P_, P_, C_, C_, C_]
rb = tubo([(0, 1.000, -.455), r[1], r[2], r[3]], [(.036, .026), (.050, .026), (.052, .024), (.036, .018)], ["quadril", mix("rabo_1", "rabo_2", .5), mix("rabo_2", "rabo_3", .5), "rabo_4"], [[C_, C_, C_, P_, P_, P_]] * 3, ponta=(0, .800, -.562), bico=C_)
face(P_, *rb[0][::-1])
# ---------- pernas: finas, de casco
for l, s in (("e", 1), ("d", -1)):
    es, um, an, ma, df = [q + l for q in ("escapula_", "umero_", "ante_", "mao_", "dedos_f_")]
    tubo([(s * .110, 1.035, .245), (s * .130, .940, .280), (s * .140, .820, .325), (s * .134, .720, .290), (s * .124, .640, .268), (s * .118, .500, .284), (s * .115, .355, .304), (s * .115, .325, .308), (s * .115, .200, .312), (s * .115, .092, .316)],
        [(.035, .066), (.058, .102), (.068, .114), (.063, .094), (.050, .062), (.037, .042), (.035, .039), (.031, .034), (.025, .027), (.031, .032)],
        [es, es, mix(es, um, .45), mix(um, an, .3), mix(um, an, .65), an, mix(an, ma, .4), mix(an, ma, .7), ma, mix(ma, df, .5)], [P_, P_, P_, P_, P_, P_, P_, P_, P_])
    casco(s * .115, .327, .041, .094, df, E_)
    cx, ca, ja, dt = [q + l for q in ("coxa_", "canela_", "jarrete_", "dedos_t_")]
    tubo([(s * .095, 1.000, -.355), (s * .124, .905, -.355), (s * .142, .780, -.320), (s * .136, .650, -.270), (s * .130, .580, -.320), (s * .120, .490, -.410), (s * .115, .415, -.466), (s * .115, .375, -.462), (s * .115, .220, -.446), (s * .115, .092, -.434)],
        [(.044, .080), (.072, .136), (.080, .143), (.063, .098), (.050, .071), (.038, .048), (.034, .043), (.030, .036), (.026, .028), (.031, .032)],
        [cx, cx, cx, mix(cx, ca, .5), ca, ca, mix(ca, ja, .4), mix(ca, ja, .75), ja, mix(ja, dt, .5)], [P_, P_, P_, P_, P_, P_, P_, P_, P_])
    casco(s * .115, -.423, .041, .094, dt, E_)

if __name__ == "__main__":
    grava("cervo")
