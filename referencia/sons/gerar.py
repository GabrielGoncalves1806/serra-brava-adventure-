#!/usr/bin/env python3
"""Sintetiza os efeitos do jogo em assets/sons. Precisa de numpy e ffmpeg.
Uso: python3 referencia/sons/gerar.py [nome...]   (sem nome, faz todos; sempre sai igual)"""
import subprocess, sys, tempfile, wave, zlib
from pathlib import Path
import numpy as np

TAXA = 44100
SAIDA = Path(__file__).resolve().parents[2] / "assets"
sorte = np.random.default_rng(0)


def tempo(s): return np.arange(int(s * TAXA)) / TAXA
def cai(s, tau): return np.exp(-tempo(s) / tau)


def ruido(s, de, ate):
    """Ruído só na faixa pedida. Sai periódico: o fim emenda no começo."""
    n = int(s * TAXA)
    f = np.fft.rfftfreq(n, 1 / TAXA)
    forma = 1 / (1 + (de / np.maximum(f, 1)) ** 4) / (1 + (f / ate) ** 4)
    x = np.fft.irfft(np.fft.rfft(sorte.standard_normal(n)) * forma, n)
    return x / np.abs(x).max()


def ressoa(s, modos):
    """Corpo que vibra: [frequência, segundos até morrer, força]."""
    t = tempo(s)
    return sum(forca * np.sin(2 * np.pi * f * t) * np.exp(-t / tau) for f, tau, forca in modos)


def desliza(s, pontos, harmonicos=(1.0,), vibra=(0, 0)):
    """Voz: o tom passa pelos pontos [segundo, Hz]."""
    t = tempo(s)
    f = np.interp(t, [p[0] for p in pontos], [p[1] for p in pontos]) * (1 + vibra[1] * np.sin(2 * np.pi * vibra[0] * t))
    fase = 2 * np.pi * np.cumsum(f) / TAXA
    return sum(a * np.sin(fase * (k + 1)) for k, a in enumerate(harmonicos))


def por(base, som, em, forca=1.0, volta=False):
    i = int(em * TAXA)
    if volta:
        base[np.arange(i, i + len(som)) % len(base)] += som * forca
    else:
        fim = min(len(base), i + len(som))
        base[i:fim] += som[:fim - i] * forca


def graos(s, quantos, de, ate, tau, forca=1.0):
    """Farelo: estalinhos espalhados, mais fracos no fim."""
    x = np.zeros(int(s * TAXA))
    for em in np.sort(sorte.uniform(0, s * 0.8, quantos)):
        por(x, ruido(0.03, de, ate) * cai(0.03, tau), em, forca * sorte.uniform(0.3, 1) * (1 - em / s))
    return x


def borda(x, entra=0.002, sai=0.02):
    """Tira o estalo do começo e do fim."""
    a, b = int(entra * TAXA), int(sai * TAXA)
    x = x.copy()
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    return x


def sala(x, tau, forca):
    """Eco de lugar aberto."""
    r = ruido(tau * 4, 200, 4000) * cai(tau * 4, tau)
    n = len(x) + len(r)
    molhado = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(r, n), n)
    return np.pad(x, (0, len(r))) + molhado / np.abs(molhado).max() * np.abs(x).max() * forca


def soma(s, *camadas):
    x = np.zeros(int(s * TAXA))
    for som, em, forca in camadas:
        por(x, som, em, forca)
    return x


# ---------- passos e golpes; v muda um pouco cada variação ----------
def passo_grama(v):
    pisa = lambda f: ruido(.12, 500, 3200) * cai(.12, .022) * f
    return soma(.26, (pisa(1), 0, .7), (pisa(1), .055 + .01 * v, .5), (graos(.2, 14, 1500, 6000, .004), 0, .5), (ressoa(.1, [(88, .025, 1)]), 0, .55))

def passo_pedra(v):
    return soma(.22, (ruido(.08, 900, 5000) * cai(.08, .009), 0, .8), (ressoa(.12, [(390 * (1 + .06 * v), .016, .6), (930, .011, .4), (105, .025, .9)]), 0, .8),
        (graos(.18, 7, 2000, 7000, .003), .03, .35))

def passo_agua(v):
    x = soma(.42, (ruido(.4, 350, 2600) * np.minimum(tempo(.4) / .03, 1) * cai(.4, .08), 0, .9))
    for i in range(5):
        f = sorte.uniform(420, 900)
        por(x, borda(desliza(.05, [(0, f), (.05, f * 1.7)]) * cai(.05, .018)), .05 + .05 * i + sorte.uniform(0, .02), .22)
    return x

def golpe_madeira(v):
    k = [1, 1.09, .93][v]
    return soma(.4, (ressoa(.4, [(178 * k, .06, 1), (402 * k, .042, .7), (695 * k, .028, .5), (1130 * k, .018, .35), (1760 * k, .01, .25)]), 0, .8),
        (ruido(.1, 900, 5500) * cai(.1, .008), 0, .8), (ressoa(.2, [(82, .045, 1)]), 0, .6), (graos(.25, 6, 1500, 6000, .003), .04, .22))

def golpe_pedra(v):
    k = [1, 1.12, .9][v]
    return soma(.42, (ressoa(.3, [(1240 * k, .03, .5), (2210 * k, .024, .4), (3460 * k, .016, .3), (165, .03, .9)]), 0, .7),
        (ruido(.12, 1500, 8000) * cai(.12, .01), 0, .9), (graos(.36, 12, 2200, 8000, .003), .05, .4))

def golpe_metal(v):
    k = [1, 1.13][v]
    return soma(.7, (golpe_pedra(v), 0, .8), (ressoa(.7, [(2090 * k, .16, .5), (3390 * k, .12, .35), (5240 * k, .07, .2)]), 0, .38))

def racha(v):
    """A coisa por um fio: estalo seco e farelo que escorre."""
    k = [1, .88][v]
    return soma(.5, (ruido(.05, 2200 * k, 9000) * cai(.05, .006), 0, 1), (ruido(.05, 1400 * k, 6000) * cai(.05, .007), .035, .7), (ressoa(.12, [(640 * k, .016, 1), (1490 * k, .01, .6)]), 0, .6),
        (graos(.45, 26, 1800, 8000, .004), .04, .6))

def resvala(v):
    """A ferramenta escorrega: tinido curto e raspada, sem pancada nenhuma."""
    k = [1, 1.09][v]
    return soma(.5, (ressoa(.5, [(1870 * k, .07, .6), (2940 * k, .06, .5), (4630 * k, .035, .3)]), 0, .6), (ruido(.12, 2600, 9500) * cai(.12, .02), .006, .6))

def golpe_terra(v):
    return soma(.34, (ruido(.25, 180, 1900) * cai(.25, .035), 0, 1), (ressoa(.2, [(76 + 6 * v, .04, 1)]), 0, .8), (graos(.3, 16, 700, 3800, .005), .02, .5))

def golpe_bicho(v):
    return soma(.26, (ruido(.2, 220, 1700) * cai(.2, .022), 0, .9), (desliza(.2, [(0, 150 - 12 * v), (.12, 68)]) * cai(.2, .045), 0, 1))

def golpe_folha(v):
    """Galho fino e folha sacudindo."""
    k = [1, 1.14][v]
    return soma(.42, (ruido(.3, 1200 * k, 6200 * k) * cai(.3, .05), 0, .8), (ruido(.2, 900, 4200) * cai(.2, .04), .07, .45),
        (ressoa(.1, [(310 * k, .014, 1), (720 * k, .009, .5)]), 0, .4), (graos(.4, 22, 1500, 6500, .004), .02, .5))

def vento(v):
    """A arma cortando o ar: sopro que sobe e desce de tom."""
    s, k = .26, [1, 1.18, .84][v]
    t = tempo(s)
    pico = np.exp(-((t - .1) / .042) ** 2)
    grave = ruido(s, 300 * k, 1100 * k) * np.exp(-((t - .1) / .06) ** 2)
    return grave * .7 + ruido(s, 1300 * k, 4200 * k) * pico

def rolar(v):
    """Cambalhota: pano arrastando, as costas batendo no chão macio e o pé que planta no fim."""
    s, k = .62, [1, .9][v]
    t = tempo(s)
    pano = ruido(s, 420 * k, 2400 * k) * (np.exp(-((t - .1) / .06) ** 2) + .7 * np.exp(-((t - .3) / .09) ** 2))
    costas = ruido(.2, 120, 900) * cai(.2, .04) + ressoa(.2, [(72 * k, .05, 1)])
    return soma(s, (pano, 0, .6), (costas, .13, .8), (costas, .26, .45), (graos(.4, 18, 700, 3600, .005), .1, .3), (passo_grama(v), .47, .55))

def lamina(v):
    """O fio entrando: raspada curta de metal por cima da pancada."""
    k = [1, 1.12][v]
    return soma(.4, (ruido(.09, 2600, 9500) * cai(.09, .016), 0, .8), (ruido(.12, 300, 1500) * cai(.12, .02), .004, .8),
        (ressoa(.4, [(2650 * k, .07, .4), (4180 * k, .05, .3), (6120 * k, .03, .2)]), 0, .3))

def segura_madeira(v):
    """Pancada seca numa tábua presa no braço: bem mais grave que cortar árvore."""
    k = [1, .91][v]
    return soma(.42, (ressoa(.4, [(96 * k, .07, 1), (214 * k, .05, .8), (467 * k, .026, .45)]), 0, 1), (golpe_madeira(v), 0, .5),
        (ruido(.1, 250, 2200) * cai(.1, .014), 0, .8), (graos(.3, 7, 900, 3600, .004), .05, .2))

def segura_ferro(v):
    """Chapa que tine, abafada pelo couro e pelo braço."""
    k = [1, 1.08][v]
    return soma(.8, (ressoa(.8, [(523 * k, .13, .8), (1187 * k, .1, .5), (1931 * k, .07, .35), (3120 * k, .04, .2)]), 0, .7),
        (ressoa(.3, [(104 * k, .06, 1)]), 0, .8), (ruido(.08, 1200, 7000) * cai(.08, .009), 0, .7))

def apara(v):
    """Tinido claro que sobe: acertou a hora."""
    return soma(1.0, (ressoa(1.0, [(1568, .2, .6), (2352, .24, .6), (3136, .16, .35), (4704, .09, .2)]), .015, .6),
        (ruido(.12, 2500, 9500) * cai(.12, .02), 0, .7), (vento(1), .02, .35))

def abre_guarda(v):
    """O braço vai embora: tombo grave, sopro e o resto do escudo chacoalhando."""
    return soma(.75, (ressoa(.4, [(68, .1, 1), (131, .07, .6)]), 0, 1.1), (golpe_madeira(2), .01, .6), (vento(2), .06, .5),
        (golpe_madeira(1), .22, .25), (golpe_madeira(0), .33, .15))

# o arco: a madeira rangendo enquanto verga, a corda que estala e canta, e a ponta entrando
def estica(v):
    s, n = .85, 26
    x = np.zeros(int(s * TAXA))
    for i in range(n):
        p = i / n
        por(x, ressoa(.05, [(210 + 190 * p, .010, 1), (560 + 420 * p, .006, .55), (1500 + 700 * p, .003, .25)]) * sorte.uniform(.55, 1), .02 + s * .88 * p ** .85, .35 + .5 * p)
    return borda(x + ruido(s, 300, 1500) * .05 * np.linspace(.3, 1, len(x)), .02, .08)


def solta_corda(v):
    tom = [118, 131][v - 1]
    corda = desliza(.34, [(0, tom * 1.5), (.03, tom * 1.08), (.34, tom)], (1, .7, .5, .32, .2, .12)) * cai(.34, .07)
    return soma(.42, (corda, .004, .8), (ruido(.05, 1200, 7000) * cai(.05, .006), 0, .9), (ressoa(.12, [(300, .02, 1), (720, .012, .5)]), 0, .5),
        (ruido(.3, 700, 3200) * np.sin(np.pi * tempo(.3) / .3) ** 2, .03, .35))


def crava(v):
    tom = [235, 268][v - 1]
    treme = desliza(.2, [(0, tom * .62), (.2, tom * .55)], (1, .4)) * (1 + .6 * np.sin(2 * np.pi * 34 * tempo(.2))) * cai(.2, .05)
    return soma(.3, (ressoa(.14, [(tom, .022, 1), (tom * 2.3, .012, .5), (tom * 4.1, .006, .3)]), 0, 1), (ruido(.03, 900, 6000) * cai(.03, .004), 0, .7), (treme, .012, .35))


def quebra(golpe, de, ate, tau, farelo):
    x = soma(.85, (golpe(0), 0, 1), (golpe(1), .045, .7), (golpe(0), .11, .5), (graos(.75, farelo, de, ate, tau), .04, .7))
    return x

def quebra_madeira(v): return quebra(golpe_madeira, 700, 5000, .006, 30)
def quebra_pedra(v): return quebra(golpe_pedra, 900, 6500, .006, 42)
def quebra_terra(v): return quebra(golpe_terra, 400, 3000, .008, 36)

def quebra_folha(v):
    """Os galhos estalam e as folhas se espalham."""
    estalo = lambda f: ressoa(.08, [(f, .012, 1), (f * 2.3, .007, .6)]) + ruido(.08, 1200, 6000) * cai(.08, .006)
    return soma(.8, (golpe_folha(0), 0, 1), (golpe_folha(1), .06, .8), (estalo(520), .01, .6), (estalo(680), .06, .5), (estalo(430), .12, .4),
        (ruido(.7, 1300, 6000) * cai(.7, .13), .04, .45), (graos(.7, 40, 1400, 6000, .005), .05, .5))

def arvore_cai(v):
    """Rangido que acelera e a copa cortando o ar."""
    s = 1.25
    t = tempo(s)
    x = np.zeros(len(t))
    em = 0.0
    while em < .95:
        por(x, ressoa(.07, [(480, .012, 1), (1050, .008, .7), (1850, .005, .4)]), em, sorte.uniform(.35, .8))
        em += np.interp(em, [0, .95], [.075, .018]) * sorte.uniform(.7, 1.3)
    return x + ruido(s, 350, 2600) * np.interp(t, [0, .4, 1.1, 1.25], [0, .08, .75, 0])

def arvore_bate(v):
    folhas = ruido(.9, 1300, 6000) * cai(.9, .16)
    return soma(1.1, (ressoa(.6, [(54, .13, 1), (97, .07, .6)]), 0, 1.1), (golpe_madeira(2), .01, .5), (folhas, .02, .55), (graos(.9, 40, 1200, 5500, .006), .05, .5))

# ---------- bichos ----------
def rouco(s, tom, faixas, sopro):
    """Garganta: pulsos no tom, passando por faixas de ressonância."""
    t = tempo(s)
    f = np.interp(t, np.linspace(0, s, len(tom)), tom) * (1 + .05 * ruido(s, 5, 60))
    pulso = np.maximum(0, np.sin(2 * np.pi * np.cumsum(f) / TAXA)) ** 6 + sopro * ruido(s, 200, 4000)
    n = len(pulso)
    fr = np.fft.rfftfreq(n, 1 / TAXA)
    forma = sum(a / (1 + ((fr - c) / larg) ** 2) for c, larg, a in faixas)
    x = np.fft.irfft(np.fft.rfft(pulso - pulso.mean()) * forma, n)
    return borda(x / np.abs(x).max(), .015, s * .4)

def mordida(v):
    estalo = ruido(.05, 900, 4500) * cai(.05, .006)
    return soma(.4, (rouco(.36, [95, 120, 80], [(420, 160, 1), (1100, 300, .5)], .25), 0, .6), (estalo, .09, .9), (estalo, .135, .7), (ressoa(.1, [(140, .02, 1)]), .09, .6))

def rosna(v):
    """O aviso do lobo: garganta que cresce até o bote."""
    s = .72
    cresce = np.interp(tempo(s), [0, .06, .5, s], [0, .5, 1, .55])
    grave = rouco(s, [[62, 70, 88, 104], [56, 68, 80, 98]][v], [(260, 110, 1), (700, 220, .8), (1700, 500, .35)], .3)
    return borda(np.tanh(2.2 * grave * (1 + .45 * np.sin(2 * np.pi * [27, 24][v] * tempo(s)))) * cresce, .01, .08)

def ameaca(v):
    """O lobo que te encara: ronco baixo e comprido, que sobe e desce, com a respiração por cima."""
    s = [1.7, 1.5][v]
    onda = np.interp(tempo(s), np.linspace(0, s, 7), [[0, .55, .75, .6, .95, .7, 0], [0, .7, .6, .9, .8, .6, 0]][v])
    grave = rouco(s, [[44, 50, 54, 50, 58, 52], [40, 46, 52, 56, 50, 46]][v], [(190, 90, 1), (520, 180, .6), (1250, 400, .18)], .22)
    return borda(np.tanh(1.8 * grave * (1 + .35 * np.sin(2 * np.pi * [19, 17][v] * tempo(s)))) * onda, .05, .25)

def ronca(v):
    """O javali que te encara: grunhido grosso, puxado três vezes."""
    ronco = lambda s: rouco(s, [50, 64, 52], [(230, 90, 1), (600, 190, .55), (1400, 400, .2)], .45)
    return soma(1.3, (ronco(.34), 0, .8), (ronco(.3), .42, .7), (ronco(.42), .8, 1))

def bufa(v):
    """O aviso do javali: duas bufadas pelo nariz e a pata raspando a terra."""
    sopro = lambda s: ruido(s, 250, 2600) * np.interp(tempo(s), [0, .03, s], [0, 1, 0]) ** 1.5
    ronco = rouco(.5, [[58, 74, 66], [52, 68, 60]][v], [(240, 100, 1), (640, 200, .6)], .4)
    raspa = graos(.3, 26, 300, 2600, .007)
    return soma(.8, (sopro(.24), 0, .9), (sopro(.3), .34, 1), (ronco, .1, .6), (raspa, .12, .5), (raspa, .45, .5))

def uivo(v):
    voz = desliza(3.3, [(0, 300), (.45, 455), (.8, 500), (2.1, 485), (2.7, 420), (3.3, 300)], (1, .42, .16, .07), (5.2, .008))
    forma = np.interp(tempo(3.3), [0, .35, 1, 2.2, 3.3], [0, .7, 1, .8, 0])
    return borda(sala((voz + .05 * ruido(3.3, 400, 1500)) * forma, .55, .5), .01, .5)

def lobo(v):
    ganido = lambda f: borda(desliza(.17, [(0, f * .8), (.04, f), (.17, f * .55)], (1, .6, .35, .2)) * cai(.17, .09), .008, .05)
    return soma(.42, (ganido(880), 0, .8), (ganido(760), .2, .55))

def javali(v):
    ronco = lambda: rouco(.2, [72, 90, 58], [(330, 120, 1), (850, 220, .6), (1900, 500, .25)], .5)
    return soma(.55, (ronco(), 0, 1), (ronco(), .24, .8))

def coelho(v):
    return borda(desliza(.2, [(0, 1500), (.05, 2300), (.2, 1450)], (1, .25, .1)) * cai(.2, .08), .006, .05)

def cervo(v):
    return rouco(.5, [330, 410, 350, 290], [(620, 150, 1), (1250, 250, .6), (2400, 500, .2)], .12) * (1 + .35 * np.sin(2 * np.pi * 21 * tempo(.5)))

# ---------- o ogro ----------
def gutural(s, tom, faixas, sopro, aperta=2.0):
    """O dobro do tamanho de um lobo: garganta grossa com o peito vibrando uma oitava abaixo."""
    x = rouco(s, tom, faixas, sopro) + .55 * rouco(s, [f / 2 for f in tom], [(95, 45, 1), (210, 80, .5)], .1)
    return np.tanh(aperta * x / np.abs(x).max())

def ogro(v):
    """Levou uma: um 'hunf' curto."""
    k = [1, .88][v]
    return borda(gutural(.42, [92 * k, 118 * k, 70 * k], [(330, 110, 1), (720, 200, .55), (1600, 400, .15)], .2) * cai(.42, .16), .008, .1)

def resmunga(v):
    """Encarando: resmungo comprido, com as sílabas de quem fala sozinho."""
    s = [1.5, 1.35][v]
    fala = .55 + .45 * np.sin(2 * np.pi * [3.1, 3.6][v] * tempo(s)) ** 2
    x = gutural(s, [[58, 72, 60, 80, 56], [64, 58, 76, 62, 50]][v], [(260, 90, 1), (560, 160, .6), (1100, 300, .2)], .18, 1.6)
    return borda(x * fala * np.interp(tempo(s), [0, .1, s - .3, s], [0, 1, .8, 0]), .03, .2)

def ergue(v):
    """O aviso da porretada: puxa o ar e o rugido sobe com o porrete."""
    s = 1.05
    cresce = np.interp(tempo(s), [0, .15, .8, .95, s], [0, .4, 1, .9, 0])
    return borda(gutural(s, [52, 60, 78, 104, 126], [(300, 110, 1), (680, 200, .7), (1500, 400, .25)], .22) * cresce + .12 * ruido(s, 500, 2600) * cresce, .02, .08)

def gira(v):
    """O aviso da varrida: 'hrrm' grave que desce, e o porrete arrastando na terra."""
    s = .9
    voz = gutural(s, [112, 90, 70, 58], [(240, 90, 1), (520, 160, .5)], .18) * np.interp(tempo(s), [0, .06, .6, s], [0, 1, .7, 0])
    return soma(s, (voz, 0, .8), (graos(.7, 50, 350, 2600, .008), .1, .7), (ruido(.7, 200, 1200) * np.hanning(int(.7 * TAXA)), .1, .25))

def dispara(v):
    """O aviso da investida: duas bufadas e o pé raspando."""
    sopro = lambda s: ruido(s, 160, 1900) * np.interp(tempo(s), [0, .04, s], [0, 1, 0]) ** 1.4
    ronco = gutural(.32, [60, 78, 58], [(230, 90, 1), (540, 170, .5)], .3)
    return soma(.95, (sopro(.3), 0, .9), (ronco, .02, .6), (sopro(.36), .42, 1), (ronco, .45, .8), (graos(.3, 26, 300, 2200, .009), .16, .5), (graos(.3, 26, 300, 2200, .009), .6, .5))

def urro(v):
    s = 1.35
    forma = np.interp(tempo(s), [0, .12, .35, .95, s], [0, .6, 1, .8, 0])
    voz = gutural(s, [88, 132, 150, 128, 84], [(420, 140, 1), (880, 240, .8), (1900, 500, .35)], .3, 2.6)
    return borda(sala(voz * forma * (1 + .25 * np.sin(2 * np.pi * 23 * tempo(s))), .28, .35), .01, .4)

def porretada(v):
    """O chão leva: soco grave que balança, terra e pedra voando."""
    grave = desliza(.9, [(0, 92), (.12, 48), (.9, 34)], (1, .3)) * cai(.9, .2)
    return soma(1.2, (grave, 0, 1.2), (ruido(.4, 120, 1500) * cai(.4, .05), 0, 1), (golpe_madeira(2), 0, .5), (quebra_terra(0), .01, .6), (graos(1.0, 60, 500, 4200, .008), .05, .5))

def passo_ogro(v):
    k = [1, .9][v]
    return soma(.45, (desliza(.35, [(0, 84 * k), (.1, 46 * k), (.35, 40 * k)]) * cai(.35, .07), 0, 1), (ruido(.2, 140, 1100) * cai(.2, .035), 0, .55), (graos(.35, 14, 600, 3200, .006), .03, .3))

def ronco(v):
    """Dormindo: puxa serrando, solta soprando."""
    puxa = gutural(1.1, [44, 52, 60, 54], [(280, 90, 1), (760, 200, .45)], .35, 1.5) * np.interp(tempo(1.1), [0, .4, .95, 1.1], [0, .7, 1, 0])
    solta = ruido(1.0, 200, 1300) * np.interp(tempo(1.0), [0, .2, 1.0], [0, .3, 0])
    return borda(soma(2.5, (puxa, 0, .8), (solta, 1.35, .7)), .02, .2)

# ---------- o goblin ----------
def guincho(s, tom, sopro=.18, aperta=1.6):
    """Voz fina e rouca, de garganta pequena."""
    x = rouco(s, tom, [(900, 260, 1), (1900, 420, .8), (3300, 800, .35)], sopro) + .35 * desliza(s, [(s * k / (len(tom) - 1), f) for k, f in enumerate(tom)], (1, .5, .3, .15))
    return np.tanh(aperta * x / np.abs(x).max())

def goblin(v):
    """Levou uma: 'ai!' curto que sobe e cai."""
    k = [1, 1.18][v]
    return borda(guincho(.3, [330 * k, 560 * k, 420 * k, 250 * k]) * cai(.3, .13), .006, .08)

def risada(v):
    """'He-he-he-he': sílabas curtas, cada uma mais baixa, com uma puxada de ar no fim."""
    quantas, base, passo = [(6, 420, .125), (5, 500, .11)][v]
    partes = []
    for i in range(quantas):
        f = base * (1.12 if i == 1 else 1) * .94 ** i
        partes.append((borda(guincho(.1, [f * 1.15, f, f * .8], .3) * np.hanning(int(.1 * TAXA)), .004, .03), .02 + i * passo, 1 - .07 * i))
    fim = .02 + quantas * passo
    partes.append((ruido(.16, 900, 4200) * np.hanning(int(.16 * TAXA)), fim, .16))
    return soma(fim + .25, *partes)

def atica(v):
    """O aviso, e a provocação: 'iá-iá!' que sobe."""
    k = [1, .87][v]
    return soma(.55, (borda(guincho(.16, [300 * k, 470 * k, 380 * k]), .006, .05), 0, .8), (borda(guincho(.3, [380 * k, 640 * k, 720 * k, 560 * k]), .006, .12), .19, 1))

def pavor(v):
    """Sobrou sozinho: grito comprido que treme e vai sumindo."""
    s = .95
    voz = guincho(s, [420, 820, 760, 860, 700, 480], .2) * (1 + .35 * np.sin(2 * np.pi * 15 * tempo(s)))
    return borda(voz * np.interp(tempo(s), [0, .05, .5, s], [0, 1, .8, 0]), .01, .2)

# ---------- a aranha ----------
def aranha(v):
    """Levou uma: 'iip!' fininho."""
    k = [1, 1.16][v]
    return borda(guincho(.24, [620 * k, 1040 * k, 760 * k, 480 * k], .12) * cai(.24, .1), .005, .07)

def chia(v):
    """O aviso, no fio e no chão: 'tsc-tsc' de dentinho e um chiado que sobe."""
    s = [.62, .56][v]
    sopro = ruido(s, 2200, 7800) * np.interp(tempo(s), [0, .1, s - .12, s], [0, .3, 1, 0]) * (.6 + .4 * np.sin(2 * np.pi * 31 * tempo(s)))
    voz = guincho(s, [[420, 560, 900, 1150], [480, 620, 980, 1220]][v], .15) * np.interp(tempo(s), [0, .12, s - .1, s], [0, .4, 1, 0])
    tique = ressoa(.05, [(1900, .008, 1), (3100, .005, .6)])
    return soma(s + .02, (tique, 0, .9), (tique, .09, .9), (sopro, .02, .55), (voz, .02, .7))

def farfalha(v):
    """As folhas da copa: alguma coisa se mexeu lá em cima."""
    s = [.95, .85][v]
    x = graos(s, 90, 1400, 7500, .007)
    for em in ([.0, .3, .52], [.05, .24, .55])[v]:
        por(x, ruido(.3, 900, 5200) * np.hanning(int(.3 * TAXA)), em, .55)
    return x

# ---------- o sapo gigante ----------
def coaxo(s, tom, grao):
    """Garganta mole: estalos graves bem juntos, dentro de uma bolha."""
    t = tempo(s)
    pulso = np.clip(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, s], grao)) / TAXA), 0, 1) ** 3
    x = gutural(s, tom, [(300, 90, 1), (640, 150, .7), (1250, 260, .25)], .1, 1.8)
    return x * (.25 + .75 * pulso)

def coaxa(v):
    """'Cro-oac': duas sílabas, a segunda mais funda."""
    k = [1, .9][v]
    a = borda(coaxo(.3, [96 * k, 118 * k, 104 * k], (34, 40)), .01, .06)
    b = borda(coaxo(.46, [112 * k, 88 * k, 66 * k], (36, 24)), .01, .14)
    return soma(.95, (a, 0, .8), (b, .34, 1))

def incha(v):
    """O aviso: o papo enchendo, glup-glup que sobe, e o ar preso no fim."""
    s = .95
    x = np.zeros(int(s * TAXA))
    for i in range(6):
        f = 130 * 1.17 ** i
        por(x, borda(desliza(.13, [(0, f), (.09, f * 1.7), (.13, f * 1.5)], (1, .35, .12)) * np.hanning(int(.13 * TAXA)), .004, .02), .03 + i * .125, .55 + .08 * i)
    return x + .35 * borda(gutural(s, [58, 70, 92, 120], [(260, 90, 1), (560, 160, .6)], .15) * np.interp(tempo(s), [0, .2, .85, s], [0, .5, 1, 0]), .02, .05)

def estala(v):
    """A língua molhada batendo."""
    return soma(.3, (ruido(.07, 700, 6500) * cai(.07, .012), 0, 1), (desliza(.2, [(0, 260), (.05, 120), (.2, 80)], (1, .3)) * cai(.2, .05), 0, .9), (graos(.24, 14, 900, 5200, .006), .03, .4))

def sapo(v):
    """Levou uma: 'uóp!'."""
    k = [1, 1.14][v]
    return borda(gutural(.32, [120 * k, 230 * k, 130 * k], [(420, 130, 1), (900, 220, .6)], .12) * cai(.32, .13), .006, .08)

# ---------- o slime ----------
def gota(s, de, ate, forca=1.0):
    """Um 'blup': o tom sobe depressa, como bolha que solta."""
    return borda(desliza(s, [(0, de), (s * .55, ate), (s, ate * .9)], (1, .28, .10)) * np.hanning(int(s * TAXA)) ** .6, .003, .015) * forca

def slime(v):
    """Levou uma: 'plóc!', molhado e curto."""
    k = [1, 1.16][v]
    return soma(.34, (gota(.11, 210 * k, 520 * k), 0, 1), (ruido(.12, 500, 2600) * cai(.12, .018), 0, .5), (gota(.09, 330 * k, 700 * k), .10, .45), (gota(.07, 420 * k, 860 * k), .18, .25))

def ploft(v):
    """Cai no chão: mole por baixo, e a gosma acomodando."""
    k = [1, .9][v]
    return soma(.32, (desliza(.16, [(0, 190 * k), (.06, 92 * k), (.16, 70 * k)], (1, .3)) * cai(.16, .045), 0, 1), (ruido(.14, 260, 1500) * cai(.14, .03), .004, .55), (gota(.08, 240 * k, 430 * k), .11, .35))

def borbulha(v):
    """De cara fechada: bolhas que sobem de dentro."""
    k = [1, .88][v]
    x = np.zeros(int(.8 * TAXA))
    for i in range(7):
        por(x, gota(.10 + .01 * i, (170 + 22 * (i % 3)) * k, (330 + 60 * ((i * 2) % 5)) * k), .02 + i * .092, .45 + .5 * np.sin(np.pi * (i + 1) / 8))
    return x

def gosma_aperta(v):
    """O aviso: ele se espreme no chão, o som desce e range, e prende."""
    s = .85
    aperta = desliza(s, [(0, 340), (.35, 170), (.62, 140), (s, 250)], (1, .5, .3, .16), (27, .06)) * np.interp(tempo(s), [0, .05, .6, s], [0, 1, .8, 0])
    return soma(s, (aperta, 0, .8), (graos(.7, 26, 500, 2600, .006), .05, .35), (gota(.12, 200, 560), .70, .8))

def grosso(x, k):
    """O mesmo som, k vezes mais lento e mais grave."""
    n = int(len(x) * k); return np.interp(np.arange(n) / k, np.arange(len(x)), x)

def slime_rei(v):
    """Levou uma: a pancada afunda numa bacia de gosma."""
    return grosso(slime(v), 1.75)

def slime_rei_ronca(v):
    return grosso(borbulha(v), 1.9) + .0

def slime_rei_aperta(v):
    """O aviso: o corpo todo se espreme, com um grave que sobe até prender."""
    s = 1.2; grave = desliza(s, [(0, 62), (.7, 48), (s, 96)], (1, .6, .3), (18, .05)) * np.interp(tempo(s), [0, .1, 1.0, s], [0, .8, 1, 0])
    return soma(s, (grosso(gosma_aperta(v), 1.35), 0, .8), (grave, 0, .9))

def slime_rei_urra(v):
    """'Blooooorgh': bolha enorme subindo pela garganta."""
    s = 1.15; x = borda(gutural(s, [70, 118, 92, 60], [(300, 110, 1), (640, 180, .7)], .22) * np.interp(tempo(s), [0, .12, .8, s], [0, 1, .8, 0]), .02, .1)
    for i in range(9): por(x, gota(.13, 95 + 14 * (i % 4), 190 + 40 * (i % 3)), .06 + i * .105, .35)
    return x

def slime_rei_cai(v):
    """Toneladas de gosma no chão, e o que respinga."""
    s = .95; x = soma(s, (desliza(.4, [(0, 120), (.1, 52), (.4, 38)], (1, .4)) * cai(.4, .13), 0, 1), (ruido(.35, 160, 1300) * cai(.35, .07), 0, .8), (ruido(.6, 700, 3200) * cai(.6, .16), .05, .25))
    for i in range(8): por(x, gota(.07, 260 + 60 * (i % 4), 520 + 90 * (i % 3)), .16 + i * .085, .22 * (1 - i / 10))
    return x

def trampolim(v):
    """'Bóoing': mola mole que solta."""
    s = .6; return borda(desliza(s, [(0, 120), (.08, 260), (.2, 330), (s, 300)], (1, .35, .12), (13, .10)) * cai(s, .18), .004, .08) + soma(s, (ploft(0), 0, .5))

# ---------- a raposa e a cabra ----------
def raposa(v):
    """'Ráu!': latido fino e rouco."""
    k = [1, 1.14][v]
    return soma(.42, (borda(guincho(.20, [620 * k, 1050 * k, 560 * k], .30) * cai(.20, .09), .004, .05), 0, 1), (borda(gutural(.22, [310 * k, 420 * k, 260 * k], [(900, 220, 1), (1900, 380, .5)], .30) * cai(.22, .09), .004, .06), .01, .7))

def bee(s, k, treme):
    """Berro de cabra: a voz se quebra em soluço."""
    t = tempo(s); voz = gutural(s, [250 * k, 340 * k, 320 * k, 250 * k], [(620, 130, 1), (1350, 220, .7), (2500, 350, .3)], .12)
    return borda(voz * (.55 + .45 * np.sign(np.sin(2 * np.pi * treme * t)) * np.minimum(1, t / .12)) * np.interp(t, [0, .04, s * .7, s], [0, 1, .8, 0]), .01, .08)

def berra(v):
    return bee([.85, .62][v], [1, 1.16][v], [15, 18][v])

def cabra(v):
    """Encarando, ou levando uma: berro curto e grosso, com bufo."""
    return soma(.55, (bee(.38, [.82, .9][v], 21), 0, 1), (ruido(.16, 500, 2400) * cai(.16, .05), .30, .5))

def cabra_raspa(v):
    """O aviso: o casco raspando a pedra três vezes, e o bufo."""
    x = np.zeros(int(1.1 * TAXA))
    for i in range(3): por(x, ruido(.17, 700, 4200) * np.hanning(int(.17 * TAXA)), .04 + i * .24, .7 + .12 * i); por(x, golpe_pedra(i), .16 + i * .24, .28)
    por(x, ruido(.3, 260, 1700) * np.interp(tempo(.3), [0, .05, .3], [0, 1, 0]), .76, 1); return x

# ---------- o mímico ----------
def range_porta(s, de, ate, forca=1.0):
    """Dobradiça seca: estalinhos que se apertam até virar gemido."""
    t = tempo(s); f = np.interp(t, [0, s], [de, ate]); fase = np.cumsum(f) / TAXA
    pulso = np.exp(-((fase % 1.0) / .10) ** 2); corpo = ressoa(s, [(1, 9, 0)]) + np.sin(2 * np.pi * 610 * t) * .5 + np.sin(2 * np.pi * 1130 * t + 3 * np.sin(2 * np.pi * 7 * t)) * .35 + np.sin(2 * np.pi * 1720 * t) * .2
    return borda(pulso * corpo * np.sin(np.pi * t / s) ** .5, .01, .05) * forca

def mimico(v):
    """Levou uma: madeira oca, e um 'ugh' lá de dentro."""
    k = [1, .9][v]
    return soma(.4, (golpe_madeira(v), 0, .9), (borda(gutural(.26, [170 * k, 240 * k, 130 * k], [(480, 130, 1), (1000, 220, .5)], .2) * cai(.26, .1), .006, .06), .03, .8))

def mimico_abre(v):
    """A tampa salta: rangido que dispara, e o rosnado molhado que sai de dentro."""
    return soma(.85, (range_porta(.26, 38, 130), 0, .8), (golpe_madeira(0), .17, .7), (borda(gutural(.60, [90, 150, 110, 80], [(380, 120, 1), (820, 200, .8), (2000, 400, .3)], .3), .03, .12), .20, 1), (gota(.09, 260, 560), .34, .3), (gota(.09, 300, 620), .48, .3))

def mimico_fecha(v):
    """Tac: a tampa batendo na caixa."""
    return soma(.3, (golpe_madeira(1), 0, 1), (ressoa(.2, [(118, .05, 1)]), 0, .8), (ruido(.03, 2500, 8000) * cai(.03, .004), 0, .5))

def mimico_range(v):
    return range_porta(.9, 16, 34)

# ---------- o cavaleiro ----------
def cavaleiro(v):
    """Levou uma: lata amassada, e um 'hm!' de homem velho."""
    k = [1, .9][v]
    return soma(.5, (golpe_metal(v), 0, .7), (borda(rouco(.24, [150 * k, 175 * k, 110 * k], [(560, 120, 1), (1150, 180, .5)], .2) * cai(.24, .1), .008, .06), .03, .9))

def cavaleiro_chama(v):
    """'Hum!': limpa a garganta e bate duas vezes a espada no escudo."""
    return soma(1.0, (borda(rouco(.32, [105, 128, 96], [(420, 110, 1), (900, 180, .5)], .15), .03, .10), 0, .8), (golpe_metal(0), .40, .6), (golpe_metal(1), .62, .75))

def cavaleiro_ergue(v):
    """A lâmina sobe cantando, com o ar que ele puxa."""
    t = tempo(.55)
    return soma(.75, (borda(ruido(.40, 900, 3600) * np.interp(tempo(.40), [0, .3, .40], [0, 1, 0]), .02, .05), 0, .35), (ressoa(.70, [(1480, .22, .5), (2260, .17, .35), (3710, .09, .2)]), .06, .55), (borda(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, .55], [900, 1750])) / TAXA) * np.sin(np.pi * t / .55) ** 2, .01, .05), 0, .16))

def cavaleiro_ombro(v):
    """Encolhe atrás do escudo: couro, ferro arrastado e um rosnado que cresce."""
    x = soma(1.0, (borda(rouco(.85, [88, 100, 140], [(400, 120, 1), (950, 200, .6)], .25) * np.interp(tempo(.85), [0, .7, .85], [.2, 1, .7]), .03, .08), .05, .9), (golpe_metal(1), 0, .5))
    for i in range(2): por(x, ruido(.2, 500, 3800) * np.hanning(int(.2 * TAXA)), .2 + i * .3, .5)
    return x

def cavaleiro_rende(v):
    """A ponta da espada finca no chão, o joelho bate, e o ar sai todo."""
    return soma(1.4, (golpe_metal(0), .05, .7), (golpe_terra(0), .42, 1), (borda(ruido(.7, 300, 1900) * np.interp(tempo(.7), [0, .15, .7], [0, 1, 0]), .02, .1), .55, .35), (borda(rouco(.5, [120, 104, 84], [(420, 120, 1), (900, 200, .4)], .4), .05, .2), .6, .5))

# ---------- o morcego ----------
def morcego(v):
    """Levou uma: 'quic!'."""
    k = [1, 1.13][v]
    return borda(guincho(.17, [1500 * k, 2300 * k, 1300 * k], .1) * cai(.17, .07), .004, .05)

def guincha(v):
    """O aviso: 'qui-qui-quiii', cada vez mais alto e mais comprido."""
    k = [1, 1.1][v]
    a = borda(guincho(.09, [1150 * k, 1500 * k], .1), .004, .03)
    b = borda(guincho(.36, [1300 * k, 1900 * k, 2350 * k, 1800 * k], .16) * np.interp(tempo(.36), [0, .05, .26, .36], [.3, 1, .9, 0]), .005, .08)
    return soma(.72, (a, 0, .6), (a, .13, .75), (b, .27, 1), (ruido(.36, 3000, 8000) * np.hanning(int(.36 * TAXA)), .27, .12))

def mola(v):
    """A bota de mola: o metal se solta e canta, com o tom balançando."""
    x = np.zeros(int(.62 * TAXA))
    por(x, desliza(.6, [(0, 170), (.05, 420), (.6, 300)], (1, .5, .28, .12), (17, .10)) * cai(.6, .13), 0, .8)
    por(x, ressoa(.5, [(1240, .05, .5), (1890, .035, .3), (2710, .025, .2)]), .004, .5)
    por(x, ruido(.05, 800, 5000) * cai(.05, .012), 0, .4)
    return x


def asas(v):
    """Pano batendo no ar: flap-flap."""
    x = np.zeros(int(.34 * TAXA))
    for em, forca in ([(0, 1), (.15, .75)], [(0, .85), (.17, 1)])[v]:
        por(x, ruido(.11, 120, 900) * np.hanning(int(.11 * TAXA)), em, forca)
        por(x, ruido(.05, 700, 2600) * cai(.05, .02), em + .035, .22 * forca)
    return x

# ---------- o golem ----------
def raspando(s, de, ate, grao):
    """Pedra raspando em pedra: grave, aos trancos."""
    t = tempo(s)
    tranco = .35 + .65 * np.clip(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, s], grao)) / TAXA), 0, 1)
    return (ruido(s, de, ate) + .5 * ruido(s, de * 3, ate * 3)) * tranco

def golem(v):
    """Levou uma de picareta: a pedra estala e solta um 'uh' de barril."""
    k = [1, 1.12][v]
    return soma(.42, (ressoa(.2, [(210 * k, .03, 1), (540 * k, .018, .7), (1300 * k, .01, .5)]), 0, 1), (graos(.3, 16, 900, 5200, .006), .02, .5), (borda(gutural(.32, [74 * k, 58 * k], [(180, 80, 1), (420, 140, .5)], .1), .01, .12), .04, .8))

def raspa(v):
    """O aviso: uma laje sendo erguida, cada vez mais aguda."""
    s = [1.05, .95][v]
    x = raspando(s, 90, 520, (9, 24)) * np.interp(tempo(s), [0, .1, s - .15, s], [0, .6, 1, 0])
    return soma(s + .02, (x, 0, 1), (borda(gutural(s, [48, 60, 84], [(170, 70, 1), (380, 120, .6)], .12), .05, .1) * np.interp(tempo(s), [0, s], [.4, 1]), 0, .7))

def ressona(v):
    """Encolhido: um suspiro fundo dentro da pedra e umas pedrinhas caindo."""
    s = [1.3, 1.2][v]
    sopro = ruido(s, 60, 260) * np.hanning(int(s * TAXA))
    return soma(1.6, (sopro, 0, .8), (borda(gutural(s, [44, 52, 40], [(150, 60, 1)], .08) * np.hanning(int(s * TAXA)), .02, .1), 0, .5), (graos(.5, 7, 1500, 6000, .004), .9, .35))

def pedra_acorda(v):
    """A pedra se levanta: racha, ronca e assenta."""
    x = raspando(1.35, 70, 420, (7, 19)) * np.interp(tempo(1.35), [0, .2, 1.1, 1.35], [.2, 1, .8, 0])
    return soma(1.6, (ressoa(.3, [(120, .06, 1), (330, .03, .6)]), 0, 1), (x, .08, .9), (graos(1.1, 40, 800, 5000, .006), .15, .4), (ressoa(.34, [(82, .08, 1), (190, .04, .5)]), 1.2, 1))

# ---------- o dragão da geleira ----------
def dragao(v):
    """Levou uma: garganta enorme, curta, com o peito cheio de ar."""
    k = [1, .87][v]
    return borda(sala(gutural(.62, [70 * k, 96 * k, 48 * k], [(260, 100, 1), (610, 190, .6), (1500, 420, .2)], .28, 2.4) * cai(.62, .24), .2, .3), .008, .2)

def dragao_rosna(v):
    """O aviso da mordida: rosnado que sobe, com estalo de dente no fim."""
    s = 1.05
    voz = gutural(s, [44, 50, 58, 74], [(230, 90, 1), (560, 170, .6), (1300, 380, .25)], .26, 2.2) * np.interp(tempo(s), [0, .12, .85, s], [0, .7, 1, .2])
    return borda(soma(1.15, (voz * (1 + .3 * np.sin(2 * np.pi * 17 * tempo(s))), 0, 1), (ressoa(.1, [(1900, .012, 1), (3100, .008, .6)]), 1.0, .5)), .02, .08)

def dragao_puxa(v):
    """O aviso do fogo: puxa o ar da sala inteira, e a brasa acende lá dentro."""
    s = 1.5
    sobe = np.interp(tempo(s), [0, .25, 1.35, s], [0, .35, 1, 0])
    ar = ruido(s, 300, 2400) * sobe + .5 * ruido(s, 1600, 6000) * sobe ** 2
    peito = gutural(s, [40, 44, 52, 66], [(180, 70, 1), (420, 140, .4)], .12, 1.6) * sobe
    return borda(soma(s, (ar, 0, .8), (peito, 0, .55), (graos(.7, 24, 1200, 6000, .005), .75, .5)), .03, .05)

def dragao_fogo(v):
    """O fogo saindo: bafo grosso que ronca, com estalo de brasa por cima."""
    s = 1.55
    t = tempo(s)
    forma = np.interp(t, [0, .06, .9, 1.25, s], [0, 1, .95, .5, 0])
    bafo = ruido(s, 70, 700) * (1 + .4 * np.sin(2 * np.pi * 13 * t) * np.sin(2 * np.pi * 3.1 * t)) + .45 * ruido(s, 700, 3800)
    return borda(sala(soma(1.8, (bafo * forma, 0, 1), (desliza(s, [(0, 70), (.3, 52), (s, 40)], (1, .4)) * forma, 0, .5), (graos(1.5, 60, 1400, 7000, .005), .1, .6)), .3, .25), .01, .4)

def dragao_ruge(v):
    """O rugido: duas gargantas juntas, uma grave e uma rasgada, e o salão devolve."""
    s = 1.7
    forma = np.interp(tempo(s), [0, .1, .4, 1.2, s], [0, .7, 1, .75, 0])
    grave = gutural(s, [58, 92, 104, 84, 50], [(320, 120, 1), (760, 220, .7), (1700, 450, .35)], .32, 2.8)
    rasga = gutural(s, [150, 236, 262, 210, 130], [(900, 260, 1), (2200, 600, .6)], .4, 2.2)
    return borda(sala(soma(s, (grave * forma, 0, 1), (rasga * forma * (1 + .3 * np.sin(2 * np.pi * 27 * tempo(s))), 0, .45)), .45, .45), .01, .5)

def dragao_asas(v):
    """O couro grande batendo o ar: três remadas, cada uma mais funda."""
    s = .52
    rema = (ruido(s, 60, 520) + .35 * ruido(s, 500, 1800)) * np.interp(tempo(s), [0, .1, .2, s], [0, 1, .5, 0])
    couro = ressoa(.12, [(140, .05, 1), (310, .02, .5)])
    return borda(soma(1.6, (rema, 0, .8), (couro, .08, .5), (rema, .46, 1), (couro, .54, .6), (rema, .94, 1.1), (couro, 1.02, .6)), .02, .1)

def gelo_racha(v):
    """A coluna derretendo: estalos secos que se apertam, e um rangido de vidro."""
    x = np.zeros(int(1.0 * TAXA))
    for k in range(15):
        por(x, ressoa(.12, [(1500 + 260 * (k % 5), .02, 1), (3300 + 310 * (k % 4), .012, .6)]) + .4 * ruido(.12, 1500, 8000) * cai(.12, .01), .85 * (k / 15) ** .6, .35 + .04 * k)
    return borda(soma(1.05, (x, 0, 1), (desliza(.9, [(0, 620), (.9, 1150)], (1, .4, .3), (31, .04)) * np.interp(tempo(.9), [0, .5, .9], [0, .25, .5]), 0, .3)), .002, .06)

def vento_chega(v):
    """A rajada da geleira: um assobio fino que sobe na fresta, e o sopro largo que passa."""
    s = 3.4
    t = tempo(s)
    fino = desliza(s, [(0, 520), (.9, 880), (1.3, 1240), (2.1, 700), (s, 430)], (1, .22, .08), (5.5, .02)) * np.interp(t, [0, .5, 1.25, 2.0, s], [0, .5, 1, .3, 0])
    sopro = ruido(s, 240, 2600) * np.interp(t, [0, .9, 1.5, 2.2, s], [0, .1, 1, .55, 0])
    chiado = ruido(s, 2600, 8000) * np.interp(t, [0, 1.1, 1.6, 2.3, s], [0, .05, 1, .4, 0])
    return borda(soma(s, (fino, 0, .3), (sopro, 0, 1.0), (chiado, 0, .32)), .05, .3)

def sopro(v):
    """Ar passando numa fresta de pedra: um assobio rouco, que sobe, treme e morre."""
    s = 2.1
    t = tempo(s)
    alto = [610, 540][v]
    forca = np.interp(t, [0, .3, .75, 1.25, s], [0, .5, 1, .55, 0])
    fino = desliza(s, [(0, alto * .82), (.75, alto * 1.18), (1.25, alto * 1.02), (s, alto * .74)], (1, .16, .05), (6.5, .012)) * forca * (.72 + .28 * np.sin(2 * np.pi * 3.1 * t))
    ar = ruido(s, alto * .7, alto * 3.2) * forca
    return borda(soma(s, (fino, 0, .42), (ar, 0, 1.0), (ruido(s, 90, 420) * forca, 0, .45)), .05, .35)

def degrau(v):
    """Mão e pé no pau da escada de corda: toque surdo de madeira e a corda rangendo."""
    toque = ressoa(.12, [(300 + 40 * v, .03, 1), (690 + 60 * v, .016, .5)])
    range_ = desliza(.22, [(0, 190 + 25 * v), (.1, 240 + 30 * v), (.22, 170)], (1, .6, .5, .35), (43, .05)) * np.interp(tempo(.22), [0, .05, .16, .22], [0, .5, .3, 0])
    return borda(soma(.3, (toque, 0, 1.0), (range_, .03, .28), (ruido(.08, 500, 3500) * cai(.08, .012), 0, .4)), .001, .05)

def gelo_cai(v):
    """O teto no chão: tranco grave e vidro grosso se espalhando."""
    caco = np.zeros(int(1.6 * TAXA))
    for k in range(34):
        por(caco, ressoa(.16, [(sorte.uniform(1300, 4200), .03, 1), (sorte.uniform(4200, 7600), .015, .5)]), sorte.uniform(0, 1) ** 1.7 * 1.2, .5 * sorte.uniform(.3, 1))
    return borda(sala(soma(1.9, (baque(44, .3), 0, 1.7), (ruido(.45, 90, 1700) * cai(.45, .09), 0, 1.1), (caco, .03, .6), (graos(1.2, 50, 900, 7000, .006), .04, .6)), .4, .35), .001, .4)

# ---------- a Aranha-rainha ----------
def aranha_rainha(v):
    """Levou uma na barriga: o 'iip' das outras, três vezes maior, com o peito oco."""
    k = [1, .86][v]
    return borda(sala(soma(.5, (guincho(.42, [240 * k, 430 * k, 330 * k, 190 * k], .16) * cai(.42, .17), 0, 1), (gutural(.4, [96 * k, 130 * k, 70 * k], [(340, 120, 1), (900, 260, .5)], .3, 2.2) * cai(.4, .15), 0, .5)), .2, .25), .006, .12)

def rainha_chia(v):
    """O aviso dela: dentes grandes batendo, e um chiado que enche o ninho."""
    s = 1.25
    t = tempo(s)
    sopro = ruido(s, 1300, 6800) * np.interp(t, [0, .15, .9, s], [0, .4, 1, 0]) * (.6 + .4 * np.sin(2 * np.pi * 24 * t))
    voz = guincho(s, [180, 260, 420, 560, 380], .2) * np.interp(t, [0, .2, .95, s], [0, .4, 1, 0])
    dente = ressoa(.09, [(720, .016, 1), (1500, .01, .6)])
    return borda(sala(soma(1.35, (dente, 0, 1), (dente, .13, 1), (dente, .24, .8), (sopro, .05, .6), (voz, .05, .75)), .35, .35), .004, .25)

def rainha_cospe(v):
    """O cuspe: um puxão molhado e o fio saindo."""
    jato = ruido(.4, 600, 5200) * np.interp(tempo(.4), [0, .03, .18, .4], [0, 1, .4, 0])
    return soma(.5, (desliza(.12, [(0, 240), (.12, 90)], (1, .5)) * cai(.12, .05), 0, .9), (jato, .05, .8), (desliza(.34, [(0, 900), (.34, 2100)], (1, .3)) * cai(.34, .1), .06, .25))

def rainha_cai(v):
    """De costas no chão: baque de coisa grande e mole, as pernas batendo no casco, e o guincho de susto."""
    perna = np.zeros(int(.9 * TAXA))
    for k in range(9):
        por(perna, ressoa(.08, [(420 + 60 * (k % 4), .014, 1), (1300 + 90 * (k % 3), .008, .5)]), .05 + .085 * k, .9 - .06 * k)
    return borda(sala(soma(1.5, (baque(52, .24), 0, 1.6), (ruido(.35, 80, 1200) * cai(.35, .08), 0, .9), (perna, .1, .5), (guincho(.7, [520, 760, 430, 300], .2) * cai(.7, .28), .08, .7)), .35, .3), .001, .3)

def rainha_passo(v):
    """As garras no chão: três toques secos."""
    toque = soma(.07, (ressoa(.06, [(950, .01, 1), (2300, .006, .5)]), 0, .7), (ruido(.05, 200, 1800) * cai(.05, .012), 0, .6))
    return soma(.22, (toque, 0, .8), (toque, .06, 1), (toque, .13, .7))

def rainha_morre(v):
    """Vencida: o guincho desce, falha, e acaba num suspiro."""
    s = 2.1
    t = tempo(s)
    voz = guincho(s, [620, 780, 520, 360, 240, 130], .22) * (1 + .4 * np.sin(2 * np.pi * (14 - 4 * t) * t)) * np.interp(t, [0, .05, .8, 1.6, s], [0, 1, .75, .3, 0])
    return borda(sala(soma(2.3, (voz, 0, 1), (ruido(1.0, 300, 2400) * np.hanning(int(1.0 * TAXA)), 1.2, .35)), .45, .45), .01, .5)

def teia_arrebenta(v):
    """Um cabo grosso que estoura: estalo, chicote, e a teia inteira que vibra."""
    corda = sum(np.sin(2 * np.pi * f * tempo(.9)) * cai(.9, .2 / k) / k for k, f in enumerate((98, 196.7, 297), 1))
    return borda(sala(soma(1.0, (ressoa(.1, [(1100, .012, 1), (2600, .008, .7)]), 0, 1.1), (desliza(.2, [(0, 2600), (.2, 500)], (1, .4)) * cai(.2, .06), .01, .5), (corda, .02, .6), (ruido(.12, 900, 7000) * cai(.12, .02), 0, .8)), .25, .3), .001, .2)

def teia_gruda(v):
    """O novelo se abrindo no chão: ploft e um grude."""
    return soma(.4, (desliza(.1, [(0, 190), (.1, 80)], (1, .5)) * cai(.1, .04), 0, 1), (ruido(.3, 300, 2600) * cai(.3, .06), 0, .7), (graos(.3, 22, 700, 3600, .008), .04, .5))

# ---------- o que o jogador faz ----------
def pegar(v):
    gota = lambda a, b: borda(desliza(.07, [(0, a), (.07, b)], (1, .2)) * cai(.07, .028))
    return soma(.17, (gota(460, 640), 0, .8), (gota(690, 930), .06, .7))

def colocar(v):
    return soma(.26, (ressoa(.24, [(128, .04, 1), (292, .025, .5), (530, .015, .3)]), 0, .9), (ruido(.12, 300, 2200) * cai(.12, .014), 0, .7), (graos(.2, 7, 900, 4000, .004), .02, .3))

def comer(v):
    x = np.zeros(int(.75 * TAXA))
    for i in range(3):
        por(x, graos(.16, 16, 900, 5200, .006), .21 * i, [1, .8, .6][i])
        por(x, ressoa(.1, [(210, .02, 1)]), .21 * i, .3)
    return x

def ferido(v):
    return soma(.4, (desliza(.35, [(0, 190), (.25, 70)], (1, .4)) * cai(.35, .08), 0, 1), (ruido(.2, 200, 1500) * cai(.2, .03), 0, .7))

def fabricar(v):
    return soma(.75, (golpe_madeira(0), 0, .6), (golpe_madeira(1), .17, .75), (golpe_metal(0), .36, .4))

def fio(v):
    """Presilha que fecha e o cobre esticando."""
    estala = lambda: ruido(.05, 1800, 8000) * cai(.05, .004) + ressoa(.05, [(1900, .008, .6), (3100, .005, .4)])
    corda = desliza(.45, [(0, 520), (.05, 610), (.45, 590)], (1, .5, .3, .15), (17, .012)) * cai(.45, .10)
    return borda(soma(.6, (estala(), 0, .8), (estala(), .07, 1), (corda, .08, .35)), .001, .08)

def sino(f, s=1.2):
    return borda(ressoa(s, [(f, .42, 1), (f * 2, .24, .35), (f * 3.01, .12, .16), (f * 4.2, .05, .1)]), .004, .1)

def objetivo(v):
    x = soma(1.9, *[(sino(f), .11 * i, .7) for i, f in enumerate([523.25, 659.25, 783.99, 1046.5])])
    return borda(sala(x, .3, .3), .002, .4)

# ---------- dungeon ----------
def arrasta(s, de, ate, forca=1.0):
    """Pedra raspando em pedra, aos trancos."""
    t = tempo(s)
    return ruido(s, de, ate) * (.55 + .45 * np.abs(np.sin(2 * np.pi * 5.5 * t + 1.5 * np.sin(2 * np.pi * 1.7 * t)))) * forca

def baque(f=62, tau=.12):
    return soma(.6, (ressoa(.6, [(f, tau, 1), (f * 1.9, tau * .6, .5)]), 0, 1), (ruido(.2, 300, 2600) * cai(.2, .03), 0, .5), (graos(.5, 14, 900, 5000, .004), .03, .3))

def alavanca(v):
    return soma(.9, (golpe_metal(0), 0, .35), (arrasta(.3, 500, 2600) * cai(.3, .14), .03, .4), (golpe_metal(1), .3, .6), (baque(80, .08), .32, .7))

def arca(v):
    range_ = desliza(.5, [(0, 210), (.25, 330), (.5, 260)], (1, .6, .5, .4, .3)) * np.interp(tempo(.5), [0, .08, .4, .5], [0, 1, .7, 0])
    return soma(1.5, (golpe_madeira(2), 0, .4), (range_, .06, .16), (golpe_madeira(0), .5, .5), (sala(sino(783.99), .2, .3), .58, .3), (sala(sino(1174.66), .2, .3), .7, .26))

def trancada(v):
    return soma(.6, (golpe_metal(0), 0, .5), (golpe_metal(1), .13, .4), (golpe_madeira(2), .02, .5))

def destranca(v):
    return soma(.8, (golpe_metal(1), 0, .5), (ressoa(.3, [(2600, .03, .5), (3900, .02, .3)]), .12, .5), (golpe_metal(0), .24, .8), (golpe_madeira(1), .26, .5))

def porta_sobe(v):
    s = 1.35
    return borda(soma(s + .5, (arrasta(s, 140, 1500) * np.interp(tempo(s), [0, .1, s - .1, s], [0, 1, .8, 0]), 0, .8), (ressoa(s, [(48, .8, 1)]), 0, .3), (baque(70, .1), s - .06, .9)), .01, .1)

def porta_grande(v):
    s = 2.1
    return borda(sala(soma(s + .9, (arrasta(s, 70, 900) * np.interp(tempo(s), [0, .15, s - .1, s], [0, 1, .9, 0]), 0, .9), (ressoa(s, [(37, 1.4, 1), (55, 1.1, .5)]), 0, .45), (baque(46, .22), 0, .8), (baque(44, .26), s - .05, 1.2)), .35, .35), .01, .3)

def grade_desce(v):
    x = np.zeros(int(.9 * TAXA))
    for k in range(5):
        por(x, golpe_metal(k % 2), .045 * k, .16 + .04 * k)
    return soma(1.2, (x, 0, 1), (golpe_metal(0), .26, .9), (golpe_metal(1), .285, .7), (baque(58, .12), .26, 1.1))

def grade_sobe(v):
    x = np.zeros(int(1.3 * TAXA))
    for k in range(9):
        por(x, golpe_metal(k % 2), .115 * k, .22)
    return soma(1.5, (x, 0, .8), (arrasta(1.05, 300, 2000), 0, .16), (golpe_metal(0), 1.05, .5))

def sala_feita(v):
    """Quatro notas que sobem: deu certo, olha em volta."""
    return borda(sala(soma(1.7, *[(sino(f), .1 * i, .6) for i, f in enumerate([392.0, 466.16, 587.33, 783.99])]), .3, .35), .002, .3)

def selo(v):
    """A pedra responde: um 'ommm' curto de vidro, e nada quebra."""
    k = [1, 1.12][v]
    return borda(sala(soma(.9, (ressoa(.9, [(330 * k, .2, .8), (495 * k, .22, .6), (742 * k, .16, .5), (1480 * k, .08, .25)]), 0, .8), (ruido(.12, 1200, 6000) * cai(.12, .012), 0, .5), (ressoa(.3, [(82, .06, 1)]), 0, .7)), .2, .35), .002, .25)

def selo_cai(v):
    """Vidro grande que se solta: sobe, estala e vira chuva de sininho."""
    s = 1.5
    sobe = desliza(s, [(0, 110), (1.1, 440), (s, 460)], (1, .5, .3)) * np.interp(tempo(s), [0, 1.0, 1.15, s], [0, 1, .5, 0])
    chuva = np.zeros(int(3.2 * TAXA))
    for k in range(26):
        por(chuva, sino(sorte.choice([523.25, 659.25, 783.99, 987.77, 1174.66, 1568.0]), .8), .05 + k * .1 + sorte.uniform(0, .05), .34 * (1 - k / 30))
    return borda(sala(soma(4.6, (sobe, 0, .5), (arrasta(1.1, 60, 700), 0, .4), (baque(52, .3), 1.12, 1.2), (quebra_pedra(0), 1.12, .5), (chuva, 1.15, .7)), .4, .4), .01, .5)

def olho_abre(v):
    """Agora: duas notas claras que sobem, com um sopro de brasa. Tem que se ouvir no meio da briga."""
    return borda(sala(soma(.8, (sino(659.25, .6), 0, .7), (sino(987.77, .7), .07, .9), (ruido(.5, 700, 4200) * np.interp(tempo(.5), [0, .08, .5], [0, 1, 0]), 0, .35), (ressoa(.4, [(110, .1, 1)]), 0, .5)), .15, .25), .002, .2)

def olho_fecha(v):
    return soma(.45, (baque(96, .07), 0, .9), (golpe_pedra(0), 0, .6))

def altar_chama(v):
    """Alguma coisa grande ouviu: acorde grave que incha, e um tranco no chão."""
    s = 1.6
    incha = np.interp(tempo(s), [0, 1.2, s], [0, 1, .2])
    voz = sum(np.sin(2 * np.pi * f * tempo(s)) * a for f, a in [(73.4, 1), (110, .8), (116.5, .5), (220, .25)]) * incha
    return borda(sala(soma(2.4, (voz, 0, .5), (ruido(s, 100, 900) * incha, 0, .35), (sino(233.08, 1.4), 0, .4), (baque(48, .3), 1.25, 1.3)), .35, .4), .01, .4)

def chave(v):
    """Tilintar e uma terça clara."""
    return borda(sala(soma(1.4, (ressoa(.4, [(3100, .05, .5), (4700, .04, .4)]), 0, .35), (ressoa(.4, [(3500, .05, .5), (5200, .03, .3)]), .07, .3), (sino(1046.5), .1, .6), (sino(1318.5), .2, .6), (sino(1568.0), .3, .5)), .25, .3), .002, .3)

def raro(v):
    """Caiu coisa boa: um tilintar que sobe depressa, e um sino que fica."""
    notas = [(sino(f, .5), .055 * i, .4 + .05 * i) for i, f in enumerate([880.0, 1108.7, 1318.5, 1760.0])]
    return borda(sala(soma(1.7, (ressoa(.4, [(3100, .05, .5), (4700, .04, .4)]), 0, .3), *notas, (sino(2217.5, 1.3), .24, .6), (sino(1108.7, 1.3), .24, .45)), .3, .35), .002, .4)

def dourado(v):
    """Moedinha ao longe: dois toques finos que tremem."""
    s = 1.1
    treme = .7 + .3 * np.sin(2 * np.pi * 9 * tempo(s))
    return borda(sala(soma(1.5, (sino(1568.0, s) * treme, 0, .55), (sino(2349.3, s) * treme, .16, .5), (ressoa(.4, [(5200, .06, .4), (6800, .04, .3)]), .16, .25)), .3, .35), .004, .4)

# ---------- a mina ----------
def vagonete(v):
    """Ferro rolando em ferro: um ronco baixo, e o tec-tec das emendas do trilho."""
    s = 1.7
    x = .5 * ruido(s, 90, 700) * np.interp(tempo(s), [0, .25, 1.3, s], [0, 1, .8, 0]) + .12 * ruido(s, 1800, 5200) * np.interp(tempo(s), [0, .3, 1.2, s], [0, 1, .6, 0])
    for k in range(8):
        por(x, golpe_metal(k % 2), .12 + k * .19, .13)
        por(x, baque(74, .05), .12 + k * .19, .2)
    return borda(x, .02, .2)

def batida_de_ferro(v):
    """O para-choque: um baque com ferro que ressoa."""
    return borda(sala(soma(1.0, (baque(58, .14), 0, 1.1), (golpe_metal(0), 0, .8), (golpe_metal(1), .03, .5), (ressoa(.8, [(310, .22, .5), (742, .14, .3), (1190, .1, .2)]), 0, .5)), .15, .2), .002, .2)

def acende_lanterna(v):
    """Risca, pega, e o vidro tilinta."""
    return soma(.7, (ruido(.1, 2500, 8000) * cai(.1, .03), 0, .5), (ruido(.45, 400, 2600) * np.interp(tempo(.45), [0, .06, .45], [0, 1, 0]), .07, .6), (sino(1318.5, .5), .1, .35))

def apaga_lanterna(v):
    return soma(.5, (ruido(.35, 900, 5000) * cai(.35, .09), 0, .6), (desliza(.3, [(0, 420), (.3, 180)]) * cai(.3, .1), .02, .4))

def rei_ri(v):
    """A risada do goblin, com barriga: mais grave, e com eco de galeria."""
    partes = []
    for i in range(6):
        f = 205 * (1.15 if i == 1 else 1) * .95 ** i
        partes.append((borda(gutural(.17, [f * 1.2, f, f * .75], [(620, 180, 1), (1250, 320, .8), (2500, 700, .3)], .25, 2.4) * np.hanning(int(.17 * TAXA)), .006, .05), .02 + i * .19, 1 - .06 * i))
    return borda(sala(soma(1.6, *partes), .3, .35), .004, .3)

def rei_da_mina(v):
    """Levou uma: 'Ugh!' de barrigudo, e o carrinho chacoalha."""
    k = [1, .86][v]
    return soma(.6, (borda(gutural(.32, [230 * k, 330 * k, 190 * k, 130 * k], [(600, 180, 1), (1200, 320, .7), (2400, 700, .25)], .2, 2.4) * cai(.32, .15), .006, .08), 0, 1), (golpe_metal(v), .04, .35), (golpe_metal(1 - v), .15, .2))

def rei_apita(v):
    """O aviso da disparada: dois apitos de trem pequeno, e a roda que raspa."""
    apito = lambda s, f: borda(sum(np.sin(2 * np.pi * f * m * tempo(s)) * a for m, a in [(1, 1), (1.26, .8), (1.5, .6), (2, .2)]) + .5 * ruido(s, 1500, 5000), .02, .08)
    return soma(1.1, (apito(.18, 740), 0, .5), (apito(.5, 740), .26, .6), (ruido(.8, 300, 2400) * np.interp(tempo(.8), [0, .6, .8], [0, 1, 0]), .1, .4))

def pavio(v):
    s = 1.1
    return borda(ruido(s, 2600, 9000) * (.6 + .4 * np.abs(ruido(s, 8, 30))) * np.interp(tempo(s), [0, .1, s], [0, .6, 1]), .02, .05)

def estouro(v):
    """Dinamite em lugar fechado: o tranco, a pedra que cai, o eco."""
    return borda(sala(soma(2.0, (baque(40, .3), 0, 1.6), (ruido(.5, 60, 1500) * cai(.5, .11), 0, 1.2), (ruido(.08, 800, 7000) * cai(.08, .02), 0, .8), (graos(1.6, 40, 500, 4500, .008), .12, .5)), .45, .4), .001, .5)

# ---------- laços: tudo aqui é periódico, pra emendar ----------
def fogo(v):
    s = 12
    t = tempo(s)
    sopra = 1 + .35 * np.sin(2 * np.pi * 5 * t / s) + .25 * np.sin(2 * np.pi * 13 * t / s + 1)
    x = .30 * ruido(s, 60, 380) * sopra + .05 * ruido(s, 1500, 5000) * sopra
    for em in sorte.uniform(0, s, 120):
        tau = sorte.uniform(.0015, .006)
        por(x, ruido(.04, 900, 7000) * cai(.04, tau), em, .12 + .55 * sorte.random() ** 4, True)
    for em in sorte.uniform(0, s, 7):  # estalo de lenha
        por(x, ressoa(.08, [(320, .012, 1), (870, .008, .6)]) + ruido(.08, 800, 5000) * cai(.08, .009), em, .5, True)
    return x

# ---------- o bumerangue
def joga_bumerangue(v):
    """O braço corta o ar, e ele sai zunindo."""
    k = [1, 1.1][v]; s = .38; t = tempo(s)
    return ruido(s, 380 * k, 2300 * k) * np.exp(-((t - .10) / .05) ** 2) + ruido(s, 900 * k, 3200) * np.exp(-((t - .20) / .05) ** 2) * .5

def bumerangue(v):
    """Meia volta: um vuf curto e macio. É a repetição que faz o zunido."""
    k = [1, 1.07, .94][v]; s = .15; t = tempo(s)
    return ruido(s, 300 * k, 1500 * k) * np.exp(-((t - .065) / .026) ** 2)

def bumerangue_bate(v):
    """Pau seco contra coisa dura."""
    k = [1, 1.12][v]
    return soma(.3, (ressoa(.25, [(610 * k, .030, 1), (1340 * k, .016, .6), (2350 * k, .008, .3)]), 0, 1), (ruido(.05, 900, 6000) * cai(.05, .008), 0, .5))

def pega_bumerangue(v):
    """A mão fecha na madeira."""
    return soma(.25, (ressoa(.2, [(290, .028, 1), (720, .014, .5)]), .01, 1), (ruido(.07, 300, 2600) * cai(.07, .014), 0, .8))

# ---------- a pesca
def joga_linha(v):
    """A vara corta o ar e a linha sai atrás, chiando fino."""
    k = [1, 1.12][v]
    s = .5
    t = tempo(s)
    sopro = ruido(s, 500 * k, 2600 * k) * np.exp(-((t - .09) / .045) ** 2)
    chia = ruido(s, 3200 * k, 8000) * np.clip((t - .08) / .05, 0, 1) * np.exp(-np.maximum(t - .12, 0) / .09)
    return sopro + chia * .35

def boia_cai(v):
    """Pluc: o corpo oco bate na água, uma bolha sobe."""
    k = [1, 1.1][v]
    return soma(.5, (desliza(.12, [(0, 300 * k), (.05, 520 * k), (.12, 760 * k)]) * cai(.12, .035), .01, 1), (ruido(.2, 700, 3800) * cai(.2, .03), 0, .45),
        (borda(desliza(.06, [(0, 620 * k), (.06, 980 * k)]) * cai(.06, .02)), .13, .35))

def belisca(v):
    """Uma cutucada: duas bolhinhas curtas."""
    k = [1, 1.13, .9][v]
    return soma(.3, (borda(desliza(.06, [(0, 520 * k), (.06, 900 * k)]) * cai(.06, .02)), 0, 1), (borda(desliza(.05, [(0, 700 * k), (.05, 1150 * k)]) * cai(.05, .016)), .07, .55), (ruido(.08, 900, 3600) * cai(.08, .015), 0, .25))

def fisga(v):
    """A boia some: um gole fundo e o espirro em cima. É o som que manda puxar."""
    gole = desliza(.3, [(0, 420), (.09, 190), (.3, 110)], (1, .35)) * cai(.3, .09)
    agua = ruido(.6, 400, 3600) * np.minimum(tempo(.6) / .015, 1) * cai(.6, .1)
    x = soma(.75, (gole, 0, 1), (agua, .02, .75))
    for i in range(6):
        f = sorte.uniform(450, 950)
        por(x, borda(desliza(.05, [(0, f), (.05, f * 1.7)]) * cai(.05, .018)), .12 + .055 * i, .25)
    return x

def peixe_sai(v):
    """Rasga a água pra cima, pinga, e o rabo bate no ar."""
    k = [1, 1.1][v]
    s = .9
    sobe = ruido(.5, 500 * k, 5200) * np.minimum(tempo(.5) / .04, 1) * cai(.5, .11)
    x = soma(s, (sobe, 0, 1), (ressoa(.2, [(95, .05, 1)]), 0, .5))
    for i in range(5):
        por(x, ruido(.05, 700 * k, 3200) * cai(.05, .012), .2 + .075 * i, .38 * (1 - i * .13))
    for i in range(7):
        f = sorte.uniform(700, 1500)
        por(x, borda(desliza(.04, [(0, f), (.04, f * 1.5)]) * cai(.04, .012)), .32 + sorte.uniform(0, .5), .16)
    return x

def agua(v):
    s = 14
    t = tempo(s)
    onda = lambda n, fase: np.maximum(0, np.sin(2 * np.pi * n * t / s + fase)) ** 1.6
    x = ruido(s, 250, 1500) * (.28 + .5 * onda(3, 0) + .3 * onda(5, 2)) + ruido(s, 1500, 5200) * (.05 + .17 * onda(3, -.5) + .1 * onda(5, 1.5))
    for em in sorte.uniform(0, s, 26):
        f = sorte.uniform(350, 800)
        por(x, borda(desliza(.06, [(0, f), (.06, f * 1.6)]) * cai(.06, .02)), em, sorte.uniform(.03, .10), True)
    return x

def noite(v):
    """Grilos, cada um no seu lado e no seu passo."""
    s = 16
    lados = np.zeros((int(s * TAXA), 2))
    for f, cantos, pulsos, forca, lado in [(4350, 21, 3, .34, .25), (4720, 17, 4, .22, .8), (4080, 26, 2, .18, .55), (5150, 13, 5, .10, .1)]:
        x = np.zeros(len(lados))
        canto = np.zeros(int(.036 * pulsos * TAXA))
        for i in range(pulsos):
            por(canto, np.sin(2 * np.pi * f * tempo(.022)) * np.hanning(int(.022 * TAXA)), .036 * i)
        for i in range(cantos):
            por(x, canto, (i + sorte.uniform(-.06, .06)) * s / cantos % s, forca * sorte.uniform(.7, 1), True)
        lados += x[:, None] * [np.sqrt(1 - lado), np.sqrt(lado)]
    return lados + .05 * ruido(s, 90, 420)[:, None]

def roda(v):
    """Pá batendo na água e madeira rangendo, uma volta de oito pás."""
    s = 8
    x = .10 * ruido(s, 300, 1800)
    for i in range(8):
        por(x, ruido(.7, 260, 2200) * np.hanning(int(.7 * TAXA)) ** 1.5, i * s / 8 + sorte.uniform(-.04, .04) + .05, sorte.uniform(.35, .55), True)
        for _ in range(3):
            f = sorte.uniform(380, 800)
            por(x, borda(desliza(.06, [(0, f), (.06, f * 1.5)]) * cai(.06, .02)), i * s / 8 + sorte.uniform(.2, .8), .08, True)
    for em in [1.35, 3.4, 5.45, 7.3]:
        f = sorte.uniform(150, 210)
        range_ = desliza(.55, [(0, f), (.3, f * 1.35), (.55, f * 1.1)], (1, .7, .5, .35, .25)) * np.hanning(int(.55 * TAXA))
        por(x, range_ * (.6 + .4 * np.sign(np.sin(2 * np.pi * 31 * tempo(.55)))), em, .11, True)
    return x

def serra(v):
    """Disco girando; os dentes pegam a madeira de tempo em tempo."""
    s = 5
    t = tempo(s)
    pega = np.clip(.5 + .9 * np.sin(2 * np.pi * 2 * t / s - 1), 0, 1)
    zumbe = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(120, .5), (240, .35), (361, .2), (722, .10)])
    canta = np.sin(2 * np.pi * 1480 * t + 2.2 * np.sin(2 * np.pi * 24 * t)) * .10
    return .30 * zumbe + canta * (.4 + pega) + ruido(s, 1400, 5200) * (.10 + .42 * pega) + ruido(s, 200, 700) * .22 * pega

def motor(v):
    """Pistão lento: batida grave, escape e uma válvula."""
    s = 4
    x = .05 * ruido(s, 90, 500)
    batidas = 28
    for i in range(batidas):
        em = i * s / batidas
        por(x, ressoa(.13, [(62, .045, 1), (118, .03, .5)]) + .5 * ruido(.13, 120, 900) * cai(.13, .03), em, .85 if i % 2 else 1, True)
        por(x, ruido(.03, 1500, 4500) * cai(.03, .005), em + .06, .16, True)
    return x


def caverna(v):
    """Ar parado, um ronco longe e gotas com eco."""
    s = 16
    t = tempo(s)
    x = .16 * ruido(s, 40, 160) * (.7 + .3 * np.sin(2 * np.pi * 2 * t / s)) + .03 * ruido(s, 300, 900)
    for em in [1.1, 3.9, 4.35, 7.2, 9.8, 12.1, 12.7, 14.6]:
        f = sorte.uniform(700, 1500)
        pingo = borda(desliza(.09, [(0, f), (.03, f * 1.7), (.09, f * 1.5)]) * cai(.09, .018), .001, .02)
        forca = sorte.uniform(.25, .6)
        for k in range(6):  # o eco, cada vez mais fraco
            por(x, pingo, (em + k * .19 + sorte.uniform(0, .02)) % s, forca * .52 ** k, True)
    return x


def canion(v):
    """Vento quente que assobia no paredão, areia correndo, e lá de vez em quando uma pedrinha que rola."""
    s = 18
    t = tempo(s)
    sopro = lambda n, fase: np.maximum(0, np.sin(2 * np.pi * n * t / s + fase)) ** 1.4
    x = ruido(s, 90, 480) * (.30 + .42 * sopro(2, 0) + .22 * sopro(3, 1.7)) + ruido(s, 2600, 7000) * (.015 + .075 * sopro(2, -.4))
    for f, n, fase, forca in [(410, 2, .3, .075), (615, 3, 2.1, .040), (305, 1, 4.0, .055)]:  # o assobio na quina
        ar = ruido(s, f * .94, f * 1.06)
        x += ar * sopro(n, fase) ** 1.6 * forca * 3.2
    for em in [3.2, 9.6, 15.1]:
        for k in range(int(sorte.integers(3, 6))):
            f = sorte.uniform(1300, 2600)
            por(x, ressoa(.05, [(f, .008, 1), (f * 1.7, .005, .5)]), (em + k * sorte.uniform(.10, .19)) % s, .10 * .75 ** k, True)
    return x


def outono(v):
    """Vento manso na copa, em ondas compridas; folha seca que corre no chão; e um passarinho longe, três vezes."""
    s = 20
    t = tempo(s)
    onda = lambda n, fase: np.maximum(0, .5 + .5 * np.sin(2 * np.pi * n * t / s + fase)) ** 1.8
    x = ruido(s, 160, 900) * (.10 + .20 * onda(2, 0) + .10 * onda(3, 2.0)) + ruido(s, 1800, 6200) * (.05 + .20 * onda(2, -.5) + .10 * onda(5, 1.1))
    for em in np.sort(sorte.uniform(0, s, 9)):  # um punhado de folha que o vento arrasta
        por(x, graos(1.1, int(sorte.integers(9, 18)), 2600, 7600, .006) * np.hanning(int(1.1 * TAXA)), em, sorte.uniform(.10, .20), True)
    for em, f in [(3.1, 2350), (9.4, 2050), (15.8, 2500)]:
        for k, (alto, dura) in enumerate([(1.0, .13), (1.16, .10), (.88, .22)]):
            canto = desliza(dura, [(0, f * alto), (dura * .4, f * alto * 1.05), (dura, f * alto * .94)], (1, .12)) * np.hanning(int(dura * TAXA))
            por(x, canto, em + k * .19, .045, True)
    return x


def passo_folha(v):
    """Pé em folha seca: um amasso macio e uma porção de estalinhos."""
    s = .24
    return .55 * ruido(s, 700 + 150 * v, 4200) * np.hanning(int(s * TAXA)) ** .8 * cai(s, .06) + .9 * graos(s, 24, 2200, 8000, .005)


def range_corda(v):
    """Corda velha esticando e a tábua batendo de leve."""
    s = .42
    f = [165, 205, 185][v]
    x = desliza(s, [(0, f), (.16, f * 1.4), (s, f * 1.15)], (1, .7, .5, .35, .25)) * np.hanning(int(s * TAXA)) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 33 * tempo(s))))
    por(x, ressoa(.12, [(310, .03, 1), (520, .02, .5)]), .05, .55)
    return x + .10 * ruido(s, 700, 2600) * np.hanning(int(s * TAXA))


def passo_areia(v):
    """Pé que afunda e arrasta um pouco."""
    s = .20
    return ruido(s, 500 + 120 * v, 3000) * np.hanning(int(s * TAXA)) ** .7 * cai(s, .07) + .5 * graos(s, 14, 1800, 6500, .004)


EFEITOS = {joga_bumerangue: 2, bumerangue: 3, bumerangue_bate: 2, pega_bumerangue: 1, cavaleiro: 2, cavaleiro_chama: 1, cavaleiro_ergue: 1, cavaleiro_ombro: 1, cavaleiro_rende: 1, joga_linha: 2, boia_cai: 2, belisca: 3, fisga: 1, peixe_sai: 2, mimico: 2, mimico_abre: 1, mimico_fecha: 1, mimico_range: 1, raposa: 2, berra: 2, cabra: 2, cabra_raspa: 1, slime_rei: 2, slime_rei_ronca: 1, slime_rei_aperta: 1, slime_rei_urra: 1, slime_rei_cai: 1, trampolim: 1, slime: 2, ploft: 2, borbulha: 2, gosma_aperta: 1, range_corda: 3, passo_areia: 3, passo_folha: 3, golem: 2, raspa: 2, ressona: 2, pedra_acorda: 1, morcego: 2, guincha: 2, asas: 2, mola: 1, aranha: 2, chia: 2, farfalha: 2, coaxa: 2, incha: 1, estala: 1, sapo: 2, estica: 1, solta_corda: 2, crava: 2, racha: 2, resvala: 2, segura_madeira: 2, segura_ferro: 2, apara: 1, abre_guarda: 1, goblin: 2, risada: 2, atica: 2, pavor: 1, ogro: 2, resmunga: 2, ergue: 1, gira: 1, dispara: 1, urro: 1, porretada: 1, passo_ogro: 2, ronco: 1,
    passo_grama: 3, passo_pedra: 3, passo_agua: 3, golpe_madeira: 3, golpe_pedra: 3, golpe_metal: 2, golpe_terra: 2, golpe_bicho: 2, golpe_folha: 2, vento: 3, lamina: 2, rolar: 2,
    quebra_madeira: 1, quebra_pedra: 1, quebra_terra: 1, quebra_folha: 1, arvore_cai: 1, arvore_bate: 1, mordida: 1, rosna: 2, ameaca: 2, ronca: 1, bufa: 2, uivo: 1, lobo: 1, javali: 1, coelho: 1, cervo: 1,
    pegar: 1, colocar: 1, comer: 1, ferido: 1, fabricar: 1, objetivo: 1, fio: 1,
    alavanca: 1, arca: 1, trancada: 1, destranca: 1, porta_sobe: 1, porta_grande: 1, grade_desce: 1, grade_sobe: 1, sala_feita: 1, chave: 1, raro: 1, dourado: 1, selo: 2, selo_cai: 1, olho_abre: 1, olho_fecha: 1, altar_chama: 1,
    sopro: 2, degrau: 3,
    vagonete: 1, batida_de_ferro: 1, acende_lanterna: 1, apaga_lanterna: 1, rei_ri: 1, rei_da_mina: 2, rei_apita: 1, pavio: 1, estouro: 1,
    dragao: 2, dragao_rosna: 1, dragao_puxa: 1, dragao_fogo: 1, dragao_ruge: 1, dragao_asas: 1, gelo_racha: 1, gelo_cai: 1, vento_chega: 1,
    aranha_rainha: 2, rainha_chia: 1, rainha_cospe: 1, rainha_cai: 1, rainha_passo: 1, rainha_morre: 1, teia_arrebenta: 1, teia_gruda: 1}
LACOS = [fogo, agua, noite, roda, serra, motor, caverna, canion, outono]


def gravar(x, destino, qualidade="4"):
    destino.parent.mkdir(parents=True, exist_ok=True)
    x = x / np.abs(x).max() * .8
    alvo = destino if destino.suffix == ".wav" else Path(tempfile.mkstemp(suffix=".wav")[1])
    with wave.open(str(alvo), "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else 2)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if alvo != destino:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", alvo, "-c:a", "libvorbis" if "libvorbis" in CODECS else "vorbis",
            "-strict", "-2", "-ac", "2", "-q:a", qualidade, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", destino], check=True)
        alvo.unlink()
    print(f"{destino.relative_to(SAIDA)}  {len(x) / TAXA:.2f}s")


CODECS = subprocess.run(["ffmpeg", "-hide_banner", "-encoders"], capture_output=True, text=True).stdout

if __name__ == "__main__":
    so = sys.argv[1:]
    for f, quantos in EFEITOS.items():
        for v in range(quantos):
            if not so or f.__name__ in so:
                sorte = np.random.default_rng(zlib.crc32(f"{f.__name__}{v}".encode()))
                gravar(borda(f(v)), SAIDA / "sons" / f"{f.__name__}_{v + 1}.wav")
    for f in LACOS:
        if not so or f.__name__ in so:
            sorte = np.random.default_rng(zlib.crc32(f.__name__.encode()))
            gravar(f(0), SAIDA / "sons" / f"{f.__name__}.ogg")
