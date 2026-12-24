#!/usr/bin/env python3
"""Compõe as músicas em assets/musica, com os instrumentos sintetizados aqui.
Uso: python3 referencia/sons/musica.py [nome...]"""
import re, sys
import gerar as g
import numpy as np

NOTAS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(nota):
    letra, sustenido, oitava = re.fullmatch(r"([A-G])(#?)(\d)", nota).groups()
    return 440 * 2 ** ((NOTAS[letra] + len(sustenido) - 9) / 12 + int(oitava) - 4)


# ---------- instrumentos ----------
def harpa(f, forca):
    s = 2.8
    return g.borda(g.ressoa(s, [(f * k * (1 + .0002 * k * k), .95 / k ** .8, k ** -1.7 * (1 if k % 2 else .7)) for k in range(1, 9) if f * k < 9000]), .003, .4) * forca

def kalimba(f, forca):
    s = 2.2
    x = g.ressoa(s, [(f, .6, 1), (f * 2, .28, .18), (f * 5.4, .035, .16), (f * 8.9, .012, .07)])
    return g.borda(x, .002, .3) * forca

def sino(f, forca):
    s = 4.0
    return g.borda(g.ressoa(s, [(f, 1.3, 1), (f * 2.003, .8, .3), (f * 3.01, .35, .14), (f * 4.24, .15, .06)]), .012, .8) * forca

def cama(notas, s):
    """Acorde de fundo: cada nota são três vozes quase iguais, que ondulam juntas."""
    t = g.tempo(s)
    x = sum(a * np.sin(2 * np.pi * hz(n) * k * d * t + 6.28 * g.sorte.random()) for n in notas for d in (.9975, 1, 1.0028) for k, a in ((1, 1), (2, .22), (3, .07)))
    return x * np.minimum(1, t / (s * .3)) * np.minimum(1, (s - t) / (s * .35)) / len(notas) / 3

def baixo(f, s):
    return g.borda(g.ressoa(s, [(f, 1.1, 1), (f * 2, .5, .35), (f * 3, .2, .1)]), .02, .3)


# acorde: baixo e as notas do meio
ACORDES = {
    "D": "D2 A3 D4 F#4", "G": "G2 G3 B3 D4", "Bm": "B2 F#3 B3 D4", "A": "A2 A3 C#4 E4", "Em": "E2 G3 B3 E4",
    "C": "C2 G3 C4 E4", "Am": "A2 A3 C4 E4", "F": "F2 A3 C4 F4", "Dm": "D2 A3 D4 F4", "F7M": "F2 A3 C4 E4",
}


def tocar(melodia, acordes, tempos, bpm, voz, acompanha, desenho, volume_cama):
    """melodia: um texto por compasso, "nota:tempos" (- = pausa). desenho: que nota do acorde em cada meio tempo."""
    batida = 60 / bpm
    dura = len(melodia) * tempos * batida
    seco = np.zeros((int((dura + 5) * g.TAXA), 2))

    def por(x, em, forca, lado):
        i = int(max(0, em) * g.TAXA)
        x = x[:len(seco) - i]
        seco[i:i + len(x)] += x[:, None] * forca * [np.sqrt(1 - lado), np.sqrt(lado)]

    solta = lambda: g.sorte.normal(0, .008)  # ninguém toca cravado no tempo
    for c, (frase, nome) in enumerate(zip(melodia, acordes)):
        inicio = c * tempos * batida
        fundo, *meio = ACORDES[nome].split()
        por(baixo(hz(fundo), tempos * batida * 1.05), inicio, .34, .5)
        por(cama(meio, tempos * batida * 1.5), inicio - .15 * batida, volume_cama, .5)
        for i, qual in enumerate(desenho):
            if qual >= 0:
                por(acompanha(hz(meio[qual]), g.sorte.uniform(.75, 1)), inicio + i * batida / 2 + solta(), .13, .3)
        em = 0.0
        for parte in frase.split():
            nota, vale = parte.split(":")
            if nota != "-":
                por(voz(hz(nota), g.sorte.uniform(.85, 1) * (1.08 if em == 0 else 1)), inicio + em * batida + solta(), .40, .62)
            em += float(vale)
        assert abs(em - tempos) < .01, (nome, frase)
    # sala grande, um eco diferente de cada lado
    saida = seco.copy()
    for lado in (0, 1):
        r = g.ruido(4, 150, 3200) * g.cai(4, 1.0)
        n = len(seco) + len(r)
        molhado = np.fft.irfft(np.fft.rfft(seco[:, lado], n) * np.fft.rfft(r, n), n)[:len(seco)]
        saida[:, lado] += molhado / np.abs(molhado).max() * np.abs(seco).max() * .34
    fim = int(3 * g.TAXA)
    saida[-fim:] *= np.linspace(1, 0, fim)[:, None] ** 1.5
    return np.tanh(saida / np.abs(saida).max() * 1.15)


def dia_1():
    return tocar(["F#5:1.5 E5:.5 D5:2", "B4:1 D5:1 G5:2", "F#5:1.5 E5:.5 D5:1 B4:1", "C#5:1 E5:3",
        "F#5:1.5 G5:.5 A5:2", "B5:1 A5:1 G5:2", "G5:1 F#5:1 E5:1 D5:1", "E5:4",
        "B5:1.5 A5:.5 G5:1 D5:1", "F#5:2 A5:2", "G5:1.5 F#5:.5 E5:1 B4:1", "D5:3 -:1",
        "B4:1 D5:1 G5:1 B5:1", "A5:2 F#5:2", "E5:1 F#5:1 E5:1 C#5:1", "D5:4",
        "-:4", "D5:2 B4:2", "C#5:1 E5:1 C#5:2", "D5:4"],
        "D G Bm A D G Em A G D Em Bm G D A D Bm G A D".split(), 4, 70, harpa, harpa, [0, 1, 2, 1, 0, 1, 2, 1], .38)

def dia_2():
    um = ["E5:1 G5:2", "E5:1 C5:2", "A4:1 C5:1 F5:1", "D5:3", "E5:1 G5:1 C6:1", "A5:2 G5:1", "F5:1 E5:1 D5:1", "B4:1 D5:2",
        "A5:2 G5:1", "E5:3", "F5:1 A5:1 F5:1", "E5:3", "C5:1 F5:1 A5:1", "G5:2 D5:1", "E5:1 D5:1 C5:1", "C5:3"]
    dois = ["-:3", "E5:1 A5:2", "C6:1 A5:1 F5:1", "G5:3", "-:1 G5:1 C6:1", "E5:2 C5:1", "D5:1 F5:1 A5:1", "G5:3"] + um[8:]
    acordes = "C Am F G C Am Dm G F C Dm Am F G C C".split()
    return tocar(um + dois, acordes * 2, 3, 92, kalimba, kalimba, [0, -1, 1, 2, 1, -1], .34)

def noite_1():
    return tocar(["E5:3 -:1", "C5:2 A4:2", "G4:1 C5:3", "B4:2 D5:2", "A5:3 G5:1", "E5:2 C5:2", "D5:1 F5:1 A5:2", "B4:4",
        "A4:2 C5:2", "D5:3 E5:1", "C5:2 A4:2", "A4:4"],
        "Am F7M C G Am F7M Dm Em F7M G Am Am".split(), 4, 52, sino, harpa, [0, -1, 1, -1, 2, -1, 1, -1], .6)


if __name__ == "__main__":
    for i, f in enumerate([dia_1, dia_2, noite_1]):
        if len(sys.argv) == 1 or f.__name__ in sys.argv[1:]:
            g.sorte = np.random.default_rng(70 + i)
            g.gravar(f(), g.SAIDA / "musica" / f"{f.__name__}.ogg", "5")
