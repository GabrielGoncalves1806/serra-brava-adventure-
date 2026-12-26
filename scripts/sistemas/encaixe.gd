extends RefCounted
class_name Encaixe
# Onde uma peça da casa pode ir, e qual vaga a pessoa quis dizer. Tudo estático.

const ALCANCE := 9.0  # do olho até o meio da vaga
const PERTO := 2.6    # quanto a vaga pode estar longe do ponto mirado
const P := Peca.PASSO
const LADOS: Array[Vector3i] = [Vector3i(-P, 0, 0), Vector3i(P, 0, 0), Vector3i(0, 0, -P), Vector3i(0, 0, P)]
# As quatro bordas de um módulo, a partir da célula dele: [quanto anda, giro da parede].
const BORDAS := [[Vector3i(0, 0, -1), 0], [Vector3i(0, 0, 3), 0], [Vector3i(-1, 0, 0), 1], [Vector3i(3, 0, 0), 1]]
const ONDE := {"fundacao": "Aqui não cabe a fundação", "parede": "Parede vai na borda da fundação ou do piso", "modulo": "Vai em cima de uma parede"}

# {p, dir} da vaga mais perto de onde se olha, ou {}. raio: {origem, dir, ate}, com `ate` = onde ele bateu em alguma coisa.
static func achar(id: StringName, giro: int, raio: Dictionary, de: Vector3, obras: Construcao) -> Dictionary:
	var origem: Vector3 = raio["origem"]
	var dir: Vector3 = raio["dir"]
	var ate: float = raio["ate"]
	var ponto := origem + dir * minf(ate, 7.0)
	var adiante := ponto + Vector3(dir.x, 0, dir.z).normalized() * 0.8
	var melhor := {}
	var nota := INF
	for v in vagas(id, obras, de):
		var caixa := _caixa(id, v["p"], v["dir"])
		var no_raio: Variant = caixa.intersects_ray(origem, dir)
		var dela := INF
		if no_raio != null and origem.distance_to(no_raio) <= ate + 0.6:
			dela = origem.distance_to(no_raio) - 100.0
		else:
			var longe := adiante.distance_to(adiante.clamp(caixa.position, caixa.end))
			if longe <= PERTO:
				dela = longe
		if dela < nota:
			nota = dela
			melhor = v
	if id == &"fundacao":
		return _fundacao(melhor, origem, dir, ate, obras)
	if not melhor.is_empty() and Peca.forma(id) == "modulo":
		melhor["dir"] = giro
	return melhor

# Longe das outras ela vai solta, onde se mira; perto, gruda.
static func _fundacao(grudada: Dictionary, origem: Vector3, dir: Vector3, ate: float, obras: Construcao) -> Dictionary:
	if not grudada.is_empty():
		return grudada
	if ate > ALCANCE or dir.y > 0.2:
		return {}
	return solta(Vector3i((origem + dir * (ate - 0.02)).floor()), origem, obras.mundo())

# No chão puro: o miolo começa um pouco adiante de quem mira, em cima do ponto mais alto.
static func solta(mirada: Vector3i, de: Vector3, mundo: Mundo) -> Dictionary:
	var p := mirada - Vector3i(1, 0, 1)
	var falta := Vector3(mirada) + Vector3(0.5, 0, 0.5) - de
	var e := 0 if absf(falta.x) > absf(falta.z) else 2
	if absf(falta[e]) < 4.0:
		p[e] += int(signf(falta[e]))
	var alto := -1
	for x in 5:
		for z in 5:
			for y in range(mirada.y + 3, mirada.y - Peca.FUNDO, -1):
				if mundo.solido(Vector3i(p.x - 1 + x, y, p.z - 1 + z)):
					alto = maxi(alto, y + 1)
					break
	return {"p": Vector3i(p.x, alto if alto >= 0 else mirada.y, p.z), "dir": 0}

# As vagas livres em volta do que já existe.
static func vagas(id: StringName, obras: Construcao, de: Vector3) -> Array[Dictionary]:
	var achadas := {}
	for e: Peca in obras.pecas:
		if absf(e.position.x - de.x) + absf(e.position.z - de.z) > ALCANCE + P * 2:
			continue
		var tipo := StringName(e.tipo)
		var modulo := Peca.forma(tipo) == "modulo"
		if id == &"fundacao":
			if e.tipo == "fundacao":
				for d in LADOS:
					achadas[[e.celula + d, 0]] = true
		elif Peca.forma(id) == "parede":
			if modulo and e.tipo != "telhado":
				for b: Array in BORDAS:
					achadas[[e.celula + b[0] + Vector3i.UP, b[1]]] = true
		elif modulo and e.tipo != "fundacao":
			for d in LADOS:
				achadas[[e.celula + d, 0]] = true
		elif not modulo:
			var q := e.quina() + Vector3i(1, 3, 1)
			achadas[[q, 0]] = true
			achadas[[q - (Vector3i(P, 0, 0) if e.giro % 2 == 1 else Vector3i(0, 0, P)), 0]] = true
	var livres: Array[Dictionary] = []
	for v: Array in achadas:
		var dela := obras.no_canto(v[0])
		var tomada := dela is Peca and Peca.forma(StringName(dela.tipo)) == Peca.forma(id)
		if not tomada and _caixa(id, v[0], v[1]).get_center().distance_to(de) <= ALCANCE:
			livres.append({"p": v[0], "dir": v[1]})
	return livres

static func _caixa(id: StringName, p: Vector3i, dir: int) -> AABB:
	var q := Vector3(Peca.quina_de(id, p, dir)) + Vector3(0.5, 0, 0.5)
	if Peca.forma(id) == "parede":
		return AABB(q - Vector3(0.25, 0, 0), Vector3(0.5, 3, P)) if dir % 2 == 1 else AABB(q - Vector3(0, 0, 0.25), Vector3(P, 3, 0.5))
	return AABB(q, Vector3(P, 2.0 if id == &"telhado" else 1.0, P))

# "" = pode. A mesma conta vale pra quem clica e pro fantasma.
static func problema(id: StringName, p: Vector3i, dir: int, obras: Construcao) -> String:
	var mundo := obras.mundo()
	if obras.no_canto(p) != null:
		return "Já tem uma aqui"
	if not Mundo.dentro(p - Vector3i(1, 4, 1)) or not Mundo.dentro(p + Vector3i(4, 6, 4)):
		return "Não cabe aqui"
	if id == &"fundacao":
		var buraco := _chao(p, mundo)
		if buraco != "":
			return buraco
	elif Peca.forma(id) == "parede":
		if not _encosta(obras, p, dir):
			return ONDE["parede"]
	elif not LADOS.any(func(d: Vector3i) -> bool: return _e(obras.no_canto(p + d), "modulo", p + d) and obras.no_canto(p + d).tipo != "fundacao") \
			and not BORDAS.any(func(b: Array) -> bool: return _parede_em(obras, p + b[0] + Vector3i(0, -3, 0), b[1])):
		return ONDE["modulo"]
	if id == &"piso_escada" and not _e(obras.no_canto(p - Vector3i(0, P, 0)), "modulo", p - Vector3i(0, P, 0)):
		return "A escada precisa de piso embaixo"
	var t := Estrutura.tamanho(id, dir)
	for c in Peca.lugares(id, p, dir):
		if mundo.selado(c):
			return Selo.AVISO
		var dela: Variant = mundo.ocupados.get(c)
		var no_miolo := c.x >= p.x and c.z >= p.z and c.x < p.x + t.x and c.z < p.z + t.z
		if dela != null and not _leve(dela) and (no_miolo or not dela is Peca) and not (dela is Peca and not (dela as Peca).miolo(c)):
			return "Tem coisa no caminho"
		if id != &"fundacao" and no_miolo and mundo.solido(c):
			return "Não cabe aqui"
		if Peca.forma(id) == "parede" or id == &"piso_escada":
			if Jogo.jogador != null and Jogo.jogador.ocupa(c):
				return "Você está em cima"
			for pessoa: Pessoa in Jogo.pessoas:
				if is_instance_valid(pessoa) and pessoa.ocupa(c):
					return "Tem alguém em cima"
	return ""

# Graveto, flor e pedrinha não seguram uma casa: quem põe a peça leva.
static func _leve(o: ObjetoMundo) -> bool:
	return not o is Estrutura and o.dados().has("pega")

# Chão embaixo dela toda, sem morro por cima.
static func _chao(p: Vector3i, mundo: Mundo) -> String:
	for x in 5:
		for z in 5:
			var c := p + Vector3i(x - 1, 0, z - 1)
			if mundo.solido(c + Vector3i.UP):
				return "O morro aqui é alto demais"
			var fundo := 0
			while not mundo.solido(c + Vector3i(0, -fundo - 1, 0)):
				fundo += 1
				var vazia := c + Vector3i(0, -fundo, 0)
				if mundo.bloco(vazia) == Mundo.Bloco.AGUA:
					return "Tem água embaixo"
				var dela: Variant = mundo.ocupados.get(vazia)
				if fundo > Peca.FUNDO:
					return "O chão está longe demais"
				if dela != null and not _leve(dela) and not dela is Peca:
					return "Tem coisa no caminho"
			if mundo.bloco(c) == Mundo.Bloco.AGUA:
				return "Tem água aqui"
	return ""

static func _e(o: Estrutura, qual: String, p: Vector3i) -> bool:
	return o is Peca and o.celula == p and Peca.forma(StringName(o.tipo)) == qual

static func _parede_em(obras: Construcao, p: Vector3i, dir: int) -> bool:
	return _e(obras.no_canto(p), "parede", p) and obras.no_canto(p).giro % 2 == dir

# A parede assenta na borda de um módulo, de um lado ou do outro.
static func _encosta(obras: Construcao, p: Vector3i, dir: int) -> bool:
	for b: Array in BORDAS:
		var m: Vector3i = p - b[0] + Vector3i.DOWN
		if b[1] == dir % 2 and _e(obras.no_canto(m), "modulo", m) and obras.no_canto(m).tipo != "telhado":
			return true
	return false
