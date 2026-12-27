#!/usr/bin/env python3
# A borboleta, o vagalume e os potes em que eles moram (M24): python3 referencia/modelos/bichinhos.py
from math import cos, sin, tau
from solto import MAT, face, torno, vara, volta, grava

MAT.update(asa=("#ff9a3c", 1, 0), asa_azul=("#5aa9ff", 1, 0), clara=("#ffe2a8", 1, 0), clara_azul=("#d6ecff", 1, 0), preto=("#3a2a22", 1, 0), corpo=("#5a4030", 1, 0), casca=("#4a3a34", 1, 0), vermelho=("#c8503c", 1, 0), luz=("#e6ff6a", 1, 1),
    tampa=("#a8713f", 1, 0), tampa_clara=("#c99a62", 1, 0), corda=("#d8c79a", 1, 0), vidro=("#cfeef2", .3, 0), grama=("#79b34a", 1, 0), terra=("#7a5232", 1, 0))

def borboleta(cx, cy, cz, t, giro, abre, asa="asa", clara="clara"):  # abre = quanto a asa levanta (rad)
    def em(u, v, f=0):  # u = pro lado da asa, v = pra frente
        s = 1 if u >= 0 else -1; x = s * abs(u) * cos(abre); y = abs(u) * sin(abre) + f; return (cx + t * (x * cos(giro) + v * sin(giro)), cy + t * y, cz + t * (v * cos(giro) - x * sin(giro)))
    for s in (1, -1):
        for fora, dentro in ((((.06, .10), (.42, .62), (.92, .66), (1.0, .34), (.62, .02), (.06, -.02)), ((.14, .12), (.44, .50), (.80, .53), (.84, .34), (.56, .10))),
                             (((.06, .02), (.60, -.04), (.80, -.34), (.58, -.72), (.30, -.62), (.06, -.18)), ((.14, -.04), (.54, -.12), (.66, -.34), (.50, -.58), (.30, -.48)))):
            face("preto", *[em(s * u, v) for u, v in fora], dois=True)
            for f in (.012, -.012): face(asa, *[em(s * u, v, f) for u, v in dentro], dois=True)
        for f in (.022, -.022): face(clara, *[em(s * u, v, f) for u, v in ((.30, .24), (.44, .38), (.60, .36), (.48, .20))], dois=True)
        vara("preto", em(s * .02, .34, .04), em(s * .16, .62, .16), t * .014, 3)
    vara("corpo", em(.0001, -.46, .02), em(.0001, .34, .04), t * .062, 6)

def vagalume(cx, cy, cz, t):
    p = lambda x, y, z: (cx + x * t, cy + y * t, cz + z * t)
    vara("casca", p(0, .30, -.10), p(0, .32, .34), t * .15, 6); vara("vermelho", p(0, .32, .32), p(0, .33, .50), t * .12, 6); vara("preto", p(0, .33, .50), p(0, .32, .60), t * .085, 6)
    vara("luz", p(0, .28, -.42), p(0, .30, -.08), t * .165, 6)
    for s in (1, -1):
        face("casca", p(0, .46, .30), p(s * .16, .45, .22), p(s * .46, .60, -.30), p(s * .30, .62, -.42), p(s * .04, .48, -.12), dois=True)
        vara("preto", p(s * .04, .36, .58), p(s * .16, .50, .78), t * .016, 3)
        for z in (-.02, .14, .28): vara("preto", p(s * .10, .24, z), p(s * .26, .0, z + .04), t * .018, 3)

def pote():  # sem vidro na frente: só as quinas dele, que é o que se vê de um pote de verdade contra a luz
    torno("terra", [(.0, .15), (.02, .172), (.05, .172)], 8); torno("grama", [(.05, .160), (.075, .150)], 8)
    pe, meio, alto = volta(.03, .176, 8), volta(.33, .182, 8), volta(.385, .135, 8)
    for k in range(8): vara("vidro", pe[k], meio[k], .0075, 4); vara("vidro", meio[k], alto[k], .0075, 4); vara("vidro", meio[k], meio[(k + 1) % 8], .006, 4)
    torno("tampa", [(.385, .142), (.40, .150), (.445, .150), (.46, .138)], 8); torno("tampa_clara", [(.46, .10), (.468, .095)], 8); torno("corda", [(.375, .143), (.39, .149)], 8)
    for a, b in zip([(-.10, .46, 0), (-.085, .56, 0), (0, .60, 0), (.085, .56, 0)], [(-.085, .56, 0), (0, .60, 0), (.085, .56, 0), (.10, .46, 0)]): vara("corda", a, b, .010, 4)

borboleta(0, .12, 0, .26, .5, .55); grava("borboleta")
vagalume(0, 0, 0, .40); grava("vagalume")
pote(); borboleta(-.02, .24, .02, .105, .7, .7); borboleta(.055, .13, -.05, .075, -1.0, 1.05, "asa_azul", "clara_azul")
vara("grama", (.055, .07, -.05), (.055, .125, -.05), .006, 4); grava("pote_borboleta")
pote()
for x, y, z, r in ((-.06, .15, .04, .020), (.07, .22, .02, .024), (-.02, .29, -.05, .018), (.03, .12, -.07, .016), (-.08, .25, -.04, .014)): torno("luz", [(y - r, r * .4), (y - r * .4, r), (y + r * .4, r), (y + r, r * .4)], 6, x, z)
grava("pote_vagalume")

# O trampolim de gosma, do slime rei: um aro de madeira amarrado, e a gosma estufada dentro
MAT.update(gosma=("#8d63dc", .35, 0), gosma_clara=("#b995f2", .35, 0), gosma_luz=("#efe2ff", .3, 0))
torno("tampa", [(.0, .44), (.03, .475), (.15, .475), (.18, .44)], 12); torno("tampa_clara", [(.18, .44), (.181, .38)], 12, fecha=False)
torno("gosma", [(.10, .39), (.20, .395), (.26, .34)], 12, fecha=False); torno("gosma_clara", [(.26, .34), (.31, .23), (.335, .10)], 12); face("gosma_luz", (-.20, .300, .10), (-.12, .322, .15), (-.05, .334, .11), (-.12, .328, .06), dois=True)
for k in range(4):
    a = tau * (k + .5) / 4; c, s = cos(a), sin(a); vara("corda", (c * .487, .01, s * .487), (c * .487, .175, s * .487), .022, 4); vara("corda", (c * .487, .185, s * .487), (c * .40, .19, s * .40), .022, 4)
grava("trampolim")
