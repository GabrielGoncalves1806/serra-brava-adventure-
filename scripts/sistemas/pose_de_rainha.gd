extends RefCounted
class_name PoseDeRainha
# Que pose a Aranha-rainha faz em cada hora. Só conta: quem põe no esqueleto, e dá o passo, o atraso e o balanço, é o CorpoDeRainha. Quem manda no tempo é o Ataque.
# Ângulos em rad: x positivo baixa a frente e levanta a barriga, y vira, z rola; de barriga pra cima, corpo.z = PI. sobe = m que o corpo sai da altura de em pé. folego = quanto a barriga enche.
# presas = [abre pros lados, levanta, estica o dente]; palpos = [levanta, abre]; olho = quanto a pálpebra desce; brilho = quanto a marca da barriga acende; vivo = quanto ela mexe sozinha.
# pes = [_, a que altura estão os apoios (0 = o chão, ALTO = os fios), quanto as pernas abrem].
# par_1 a par_4, da frente pra trás = [1 solta o pé do apoio, e aí ele fica a: m pra fora da junta, m pra cima dela], contado do corpo. As soltas também usam:
# leque = [rad que elas viram pra frente (+) ou pra trás, rad pro lado esquerdo dela], unha = pra onde aponta a ponta (0 = pra baixo, PI/2 = pra fora),
# rema = [m, vezes por s] que elas se debatem, puxa = [m, vezes por s, m] que vão e vêm no comprido do corpo, uma de cada vez.

const ALTO := 2.5   # m do pé dela até os fios em que se segura, pendurada

const EM_PE := {"corpo": Vector3.ZERO, "sobe": Vector3.ZERO, "bunda": Vector3.ZERO, "rabicho": Vector3.ZERO, "cabeca": Vector3.ZERO, "folego": Vector3.ZERO, "presas": Vector3(0.04, 0, 0), "palpos": Vector3.ZERO, "olho": Vector3(0.12, 0, 0),
	"vivo": Vector3.RIGHT, "brilho": Vector3.ZERO, "pes": Vector3(0, 0, 1), "par_1": Vector3(0, 2.1, -1.2), "par_2": Vector3(0, 2.0, -1.2), "par_3": Vector3(0, 1.9, -1.2), "par_4": Vector3(0, 2.1, -1.2),
	"leque": Vector3.ZERO, "unha": Vector3(0.4, 0, 0), "rema": Vector3(0, 7, 0), "puxa": Vector3(0, 1.4, 0)}

# A pose inteira de um instante, sem guardar nada: serve pra foto e pra teste. ritmo = 0 parada, 1 correndo; alto = está pendurada nos fios.
static func quadro(jeito: String, fase: int, p: float, t: float, ritmo: float, alto := false) -> Dictionary:
	var alvo := EM_PE.duplicate()
	alvo.merge({"corpo": Vector3(0.06 * ritmo, 0, 0), "sobe": Vector3(0, -0.1 * ritmo, 0), "bunda": Vector3(0.05 + 0.08 * ritmo, 0, 0), "palpos": Vector3(0.12 + 0.2 * ritmo, 0, 0)}, true)
	if alto:
		alvo.merge(_pendurada(t), true)
	match jeito:
		"ameaca": alvo.merge(_ameaca(t), true)
		"tece": alvo.merge(_tece(t), true)
		"escala": alvo.merge(_escala(t), true)
		"cai": alvo.merge(_cai(t), true)
		"queda": alvo.merge(_queda(p, t), true)
		"bote": alvo.merge(_bote(fase, p, t), true)
		"mergulho": alvo.merge(_mergulho(fase, p, t), true)
		"cuspe": alvo.merge(_cuspe(fase, p, t, alto), true)
		"varrida": alvo.merge(_varrida(fase, p, t), true)
		"morta": alvo.merge(_morta(), true)
	return alvo

static func _treme(t: float, quanto: float) -> float:
	return sin(t * 47.0) * quanto

static func _todas(solta: float, fora: float, cima: float) -> Dictionary:
	var v := Vector3(solta, fora, cima)
	return {"par_1": v, "par_2": v, "par_3": v, "par_4": v}

# De barriga pros fios, as oito seguras lá em cima, a cabeça mais baixa que a barriga: de baixo só se vê o casco.
static func _pendurada(t: float) -> Dictionary:
	return {"corpo": Vector3(0.26 + sin(t * 0.9) * 0.02, sin(t * 0.6) * 0.05, PI + sin(t * 0.75) * 0.05), "sobe": Vector3(sin(t * 0.75) * 0.05, -0.16 + sin(t * 1.5) * 0.03, 0), "bunda": Vector3(-0.12, 0, 0), "cabeca": Vector3(-0.2, 0, 0),
		"pes": Vector3(0, ALTO, 0.8), "palpos": Vector3(0.25, 0, 0)}

# Empina nas de trás e abre as quatro da frente: o aviso de rainha.
static func _ameaca(t: float) -> Dictionary:
	var abana := sin(t * 5.0)
	return {"corpo": Vector3(-0.42, abana * 0.05, abana * 0.03), "sobe": Vector3(0, 0.16, -0.22), "bunda": Vector3(-0.1, 0, 0), "rabicho": Vector3(-0.15, 0, 0), "cabeca": Vector3(0.24, 0, 0), "presas": Vector3(0.42, 0.45 + _treme(t, 0.04), 0.7), "palpos": Vector3(0.9, 0.4, 0),
		"par_1": Vector3(1, 1.15, 1.75 + abana * 0.12), "par_2": Vector3(1, 1.75, 1.05 - abana * 0.12), "unha": Vector3(2.0, 0, 0), "olho": Vector3(0.46, 0, 0), "folego": Vector3(0.08, 0, 0), "rema": Vector3(0.04, 2.0, 0)}

# Pendurada, puxa fio de si mesma com as duas de trás, uma de cada vez.
static func _tece(t: float) -> Dictionary:
	return {"par_4": Vector3(1, 0.62, -0.75), "leque": Vector3(-0.55, 0, 0), "puxa": Vector3(0.38, 2.2, -0.55), "unha": Vector3(-0.9, 0, 0), "rabicho": Vector3(-0.35 + sin(t * 14.0) * 0.06, sin(t * 7.0) * 0.12, 0), "bunda": Vector3(-0.3, 0, 0), "presas": Vector3(0.1, 0.1, 0)}

# Sobe por um fio, de pé, com as pernas da frente puxando uma depois da outra.
static func _escala(t: float) -> Dictionary:
	var d := _todas(1.0, 0.42, -0.95)
	d.merge({"corpo": Vector3(-1.32, 0, sin(t * 8.8) * 0.06), "sobe": Vector3(0, 0.35 + sin(t * 17.6) * 0.04, -0.75), "bunda": Vector3(-0.35, 0, 0), "rabicho": Vector3(-0.3, 0, 0), "cabeca": Vector3(0.35, 0, 0), "unha": Vector3(-0.7, 0, 0), "puxa": Vector3(0.42, 1.4, 0.35),
		"par_4": Vector3(1, 0.8, -1.0)}, true)
	return d

# No ar, de costas: agarra o que não tem, com as pernas ficando pra trás dela.
static func _cai(t: float) -> Dictionary:
	var d := _todas(1.0, 1.25, -1.5)
	d.merge({"corpo": Vector3(-0.1, 0, PI + sin(t * 9.0) * 0.1), "sobe": Vector3(0, -0.2, 0), "bunda": Vector3(0.12, 0, 0), "rabicho": Vector3(-0.1, 0, 0), "cabeca": Vector3(-0.3, 0, 0), "rema": Vector3(0.42, 3.2, 0), "unha": Vector3(0.5, 0, 0), "presas": Vector3(0.4, 0.4, 0.6), "palpos": Vector3(0.8, 0.5, 0), "olho": Vector3(-0.25, 0, 0)}, true)
	return d

# De costas no chão, como tartaruga: o baque, as pernas se debatendo e fechando, a marca da barriga acesa; no fim balança, e se vira de uma vez.
static func _queda(p: float, t: float) -> Dictionary:
	var baque := 1.0 - smoothstep(0.0, 0.1, p)
	var cansa := 1.0 - 0.55 * smoothstep(0.15, 0.8, p)
	var fecha := smoothstep(-0.1, 0.75, sin(t * 2.1 - 0.9)) * (1.0 - baque)
	var embala := smoothstep(0.6, 0.84, p)
	var vira := smoothstep(0.86, 0.98, p)
	var rola := sin(t * 3.4) * (0.07 + 0.3 * embala) * (1.0 - vira)
	var d := _todas(1.0 - smoothstep(0.93, 0.97, p), lerpf(lerpf(1.25, 0.42, fecha), 2.8, baque), lerpf(lerpf(-1.75, -1.15, fecha), -0.8, baque))
	d.merge({"corpo": Vector3((sin(t * 2.3) * 0.03 - 0.1) * (1.0 - vira), 0, PI + rola + PI * vira), "sobe": Vector3(-rola * 0.5, lerpf(-0.06, 0.0, vira) + sin(PI * vira) * 0.75, 0), "bunda": Vector3(-0.3 * (1.0 - vira), 0, 0), "rabicho": Vector3(-0.2 + sin(t * 5.0) * 0.1, 0, 0) * (1.0 - vira),
		"cabeca": Vector3(0.42 + sin(t * 4.0) * 0.1, sin(t * 3.0) * 0.3 * cansa, 0) * (1.0 - vira), "folego": Vector3(0.05 * sin(t * 7.0) - 0.1 * baque, 0, 0), "rema": Vector3(0.34 * cansa * (1.0 - 0.7 * fecha), 2.0, 0), "unha": Vector3(lerpf(lerpf(0.45, -1.5, fecha), 1.2, baque), 0, 0),
		"presas": Vector3(0.25, 0.3, 0.5), "palpos": Vector3(0.7 + sin(t * 9.0) * 0.4, 0.3, 0), "olho": Vector3(-0.2 + 0.5 * fecha, 0, 0), "brilho": Vector3(1.0 - vira, 0, 0)}, true)
	return d

# Recolhe o corpo inteiro pra trás, com os pés no lugar, e treme; pula de pernas abertas; e chega agachada.
static func _bote(fase: int, p: float, t: float) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		var fim := smoothstep(0.7, 1.0, p)
		return {"corpo": Vector3(-0.2 * s, 0, _treme(t, 0.02 * fim)), "sobe": Vector3(_treme(t + 0.4, 0.015 * fim), -0.62 * s - 0.08 * fim, -0.62 * s - 0.1 * fim), "bunda": Vector3(0.38 * s, 0, 0), "rabicho": Vector3(0.2 * s, 0, 0), "cabeca": Vector3(0.12 * s, 0, 0), "presas": Vector3(0.4 * s, 0.5 * s, 0.8 * s),
			"palpos": Vector3(1.0 * s, 0.4 * s, 0), "olho": Vector3(0.12 + 0.36 * s, 0, 0), "folego": Vector3(0.1 * s, 0, 0)}
	if fase == Ataque.Fase.BATE:
		var d := _todas(1.0, 1.75, lerpf(-0.9, -1.25, p))
		d.merge({"corpo": Vector3(lerpf(-0.45, 0.3, p), 0, 0), "par_1": Vector3(1, 1.7, lerpf(0.9, -0.6, p)), "par_2": Vector3(1, 1.9, lerpf(0.3, -0.9, p)), "leque": Vector3(0.18, 0, 0), "unha": Vector3(0.9, 0, 0), "bunda": Vector3(-0.15, 0, 0), "presas": Vector3(0.5, 0.6, 0.9), "palpos": Vector3(0.9, 0.5, 0), "olho": Vector3(0.4, 0, 0)}, true)
		return d
	var v := 1.0 - smoothstep(0.1, 0.8, p)
	return {"corpo": Vector3(0.12 * v, 0, 0), "sobe": Vector3(0, -0.46 * v, 0.12 * v), "bunda": Vector3(0.3 * v, 0, 0), "cabeca": Vector3(-0.2 * v, sin(t * 7.0) * 0.12 * v, 0), "presas": Vector3(0.2 * v, 0.2 * v, 0)}

# Da teia: puxa o corpo pra cima e treme; solta, dá meia volta no ar e chega de pé, agachada.
static func _mergulho(fase: int, p: float, t: float) -> Dictionary:
	if fase == Ataque.Fase.DESCANSA:
		return _bote(fase, p, t)
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.5, p)
		var fim := smoothstep(0.65, 1.0, p)
		var d := _pendurada(t)
		d.merge({"corpo": d["corpo"] + Vector3(0.18 * s, 0, _treme(t, 0.03 * fim)), "sobe": d["sobe"] + Vector3(_treme(t + 0.3, 0.02 * fim), 0.42 * s + 0.1 * fim, 0), "bunda": Vector3(-0.3 * s, 0, 0), "presas": Vector3(0.45 * s, 0.5 * s, 0.8 * s), "palpos": Vector3(0.9 * s, 0.4 * s, 0),
			"olho": Vector3(0.12 + 0.36 * s, 0, 0), "folego": Vector3(0.1 * s, 0, 0)}, true)
		return d
	var d := _bote(fase, p, t)
	d["corpo"] = Vector3(lerpf(0.2, 0.3, p), 0, PI + PI * smoothstep(0.05, 0.6, p))
	return d

# Puxa a cabeça, enche a barriga, e cospe a teia com o corpo indo atrás.
static func _cuspe(fase: int, p: float, t: float, alto: bool) -> Dictionary:
	var de: Dictionary = _pendurada(t) if alto else {"corpo": Vector3.ZERO, "sobe": Vector3.ZERO, "bunda": Vector3.ZERO, "cabeca": Vector3.ZERO}
	var s := smoothstep(0.0, 0.6, p) if fase == Ataque.Fase.AVISA else 0.0
	var vai := 1.0 - p * 0.3 if fase == Ataque.Fase.BATE else 0.0
	var fim := smoothstep(0.7, 1.0, p) if fase == Ataque.Fase.AVISA else 0.0
	return {"corpo": de["corpo"] + Vector3(-0.12 * s + 0.12 * vai, 0, _treme(t, 0.02 * fim)), "sobe": de["sobe"] + Vector3(0, 0, -0.35 * s + 0.3 * vai), "bunda": de["bunda"] + Vector3(-0.35 * s + 0.2 * vai, 0, 0), "cabeca": de["cabeca"] + Vector3(-0.35 * s + 0.2 * vai, 0, 0),
		"folego": Vector3(0.2 * s - 0.12 * vai, 0, 0), "presas": Vector3(0.15 * s + 0.75 * vai, 0.2 * s + 0.6 * vai, 0.4 * s + 0.8 * vai), "palpos": Vector3(0.5 * s + 0.9 * vai, 0.5 * s + 0.6 * vai, 0), "olho": Vector3(0.12 + 0.4 * s, 0, 0)}

# As duas da frente de um lado só, erguidas; e varrem rente ao chão até o outro.
static func _varrida(fase: int, p: float, t: float) -> Dictionary:
	if fase == Ataque.Fase.AVISA:
		var s := smoothstep(0.0, 0.55, p)
		return {"corpo": Vector3(-0.2 * s, 0.35 * s, 0.1 * s), "sobe": Vector3(0, -0.08 * s, -0.2 * s), "par_1": Vector3(smoothstep(0.0, 0.2, p), 1.75, 0.7 * s - 0.6), "par_2": Vector3(smoothstep(0.1, 0.3, p), 1.85, 0.25 * s - 0.8), "leque": Vector3(0, 0.75 * s + _treme(t, 0.03 * p), 0), "unha": Vector3(1.4, 0, 0),
			"cabeca": Vector3(0, -0.2 * s, 0), "presas": Vector3(0.3 * s, 0.3 * s, 0.3), "olho": Vector3(0.12 + 0.3 * s, 0, 0)}
	var u := smoothstep(0.0, 0.8, p) if fase == Ataque.Fase.BATE else 1.0
	var v := 1.0 if fase == Ataque.Fase.BATE else 1.0 - smoothstep(0.0, 0.7, p)
	return {"corpo": Vector3(0.1, lerpf(0.35, -0.4, u), -0.08) * v, "sobe": Vector3(0, -0.3, 0.2) * v, "par_1": Vector3(v, 2.15, -0.62), "par_2": Vector3(v, 2.1, -0.7), "leque": Vector3(0, lerpf(0.75, -0.95, u), 0), "unha": Vector3(1.1, 0, 0), "bunda": Vector3(0, lerpf(-0.2, 0.3, u) * v, 0)}

# Vencida: de costas, as oito fechadas em cima da barriga.
static func _morta() -> Dictionary:
	var d := _todas(1.0, 0.3, -0.85)
	d.merge({"corpo": Vector3(-0.1, 0, PI + 0.12), "sobe": Vector3(0, -0.06, 0), "bunda": Vector3(-0.3, 0, 0), "rabicho": Vector3(-0.2, 0, 0), "cabeca": Vector3(0.4, 0.25, 0), "unha": Vector3(-1.7, 0, 0), "olho": Vector3(1, 0, 0), "vivo": Vector3.ZERO, "palpos": Vector3(-0.3, -0.2, 0)}, true)
	return d
