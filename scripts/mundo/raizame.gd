extends RefCounted
class_name Raizame
# A planta que cresce: o miolo (tronco, salão e ninho) procura rocha inteira, e cada raiz sai dele peça por peça, de boca em boca, só por onde não tem caverna nem outra raiz.
# As peças são os desenhos de data/salas.json com `bocas`, separados por `peca`. A receita está em `cresce`, em data/masmorras.json. Só conta, e roda fora da linha principal: quem chama é o Masmorras.achar_em.
# Daqui sai uma Planta livre como qualquer outra. A mesma ilha dá sempre a mesma.

const BASE := Gomo.BASE
const PASSO := 2
const RAIO_PLANO := 8       # m em volta do tronco em que o chão de cima é quase plano
const LIVRE_EM_CIMA := 13   # e em que não pode ter nada construído: a casca, a porta e uns passos na frente dela
const ENTRE := [5.0, 0.12]  # m entre um ponto e outro, e quanto isso aumenta a cada m que ele é pior que o melhor: quem não cresce aqui também não cresce um passo pro lado
const LUGARES := 150        # miolos que se tenta fazer crescer, do melhor pro pior
const POR_PONTO := 3        # deles no mesmo ponto: virado pra outro lado, mais fundo, com o ninho mais baixo
const VOLTAS := [3, 6, 14]  # vezes por miolo: primeiro umas poucas em cada um, e só depois insiste
const TENTA := 26           # peças por boca
const CAPRICHO := 90        # achada uma planta, quantas vezes ainda se tenta outra ali perto em que uma raiz passe por baixo da outra
const PERTO := 6.0          # m: até quanto pior o lugar pode ser por isso
const CRUZA := 8            # colunas em comum pra se ver que uma passa por baixo
const FOLEGO := 420         # peças experimentadas numa raiz antes de largar

var _lote: Lote
var _largo := 0
var _livre: PackedInt64Array
var _ocupa: PackedInt64Array  # o ar do que já foi posto, com um bloco de folga
var _sorte := RandomNumberGenerator.new()
var _postas: Array[Dictionary] = []  # {peca, onde: Vector3i do canto dela, porta, bocas livres}
var _folego := 0

func _init(lote: Lote, semente: int) -> void:
	_lote = lote
	_largo = lote.janela.size.x
	_livre = lote.livre()
	_sorte.seed = semente

# Os bits desta peça, com o chão dela em y, estão todos ligados (querem = true) ou todos desligados na grade?
func _confere(grade: PackedInt64Array, colunas: Array[PackedInt64Array], onde: Vector3i, querem: bool) -> bool:
	var x0 := onde.x - _lote.janela.position.x
	var z0 := onde.z - _lote.janela.position.y
	var fundo := _lote.janela.size.y
	var sobe := onde.y - BASE
	for c in colunas:
		var x := x0 + c[0]
		var z := z0 + c[1]
		if x < 0 or z < 0 or x >= _largo or z >= fundo:
			return false
		var bits := c[2] << sobe if sobe >= 0 else c[2] >> -sobe
		var tem := grade[x + z * _largo] & bits
		if tem != (bits if querem else 0) or sobe < 0 and bits << -sobe != c[2]:
			return false
	return true

func _marcar(colunas: Array[PackedInt64Array], onde: Vector3i) -> void:
	for c in colunas:
		var i := onde.x - _lote.janela.position.x + c[0] + (onde.z - _lote.janela.position.y + c[1]) * _largo
		_ocupa[i] |= c[2] << (onde.y - BASE) if onde.y >= BASE else c[2] >> (BASE - onde.y)

# O vão que sai desta boca pro lado dela: as duas células mais longe da sala, com folga, não podem ser de ninguém. {} = não dá.
func _vao(boca: Vector3i, lado: Vector2i) -> Array[PackedInt64Array]:
	var colunas: Array[PackedInt64Array] = []
	for longe: int in [2, 3]:
		for n in range(-2, 3):
			colunas.append(PackedInt64Array([lado.x * longe + absi(lado.y) * n, lado.y * longe + absi(lado.x) * n, Gomo.bits(-1, 3)]))
	return colunas

# Planta e lugar, ou [] se não coube. nota: ver Lote.achar. receita = o `cresce` da dungeon.
static func achar(lote: Lote, id: String, semente: int, nota: Callable) -> Array:
	var eu := Raizame.new(lote, hash("%s %d" % [id, semente]))
	var receita: Dictionary = Dados.masmorra(id)["cresce"]
	var lugares := eu._lugares(receita, nota)
	var achou := []
	var vale := 0.0
	var falta := CAPRICHO
	for vezes: int in VOLTAS:
		for lugar in lugares:
			for volta in vezes:
				if not achou.is_empty():
					falta -= 1
					if falta < 0 or lugar["vale"] < vale - PERTO:
						return achou
				if eu._crescer(receita, lugar) and (achou.is_empty() or eu._cruzam()):
					vale = lugar["vale"] if achou.is_empty() else vale
					achou = [eu._planta(id), {"canto": lugar["eixo"], "giro": 0, "desce": lugar["desce"], "porta": lugar["porta"]}]
					if eu._cruzam():
						return achou
	return achou

# Alguma raiz passa por baixo da outra?
func _cruzam() -> bool:
	var dona := {}
	var juntas := 0
	for k in range(3, _postas.size()):
		for c in _postas[k]["peca"].ar:
			var i := Vector2i(_postas[k]["onde"].x + c[0], _postas[k]["onde"].z + c[1])
			if dona.get(i, k) != k and absi(_postas[dona[i]]["onde"].y - _postas[k]["onde"].y) >= 5:
				juntas += 1
			dona[i] = k
	return juntas >= CRUZA * 3  # a conta do ar tem um bloco de folga em volta

# Onde o miolo cabe: [{eixo: Vector3i no chão do salão, desce, porta, centro, entrada, ninho: Gomo, no_ninho: Vector3i}], do melhor pro pior.
func _lugares(receita: Dictionary, nota: Callable) -> Array[Dictionary]:
	var salao: Array = Gomo.pecas(receita["centro"]).filter(func(p: Gomo) -> bool: return p.giro < 4)
	var tronco: Array = Gomo.pecas(receita["entrada"])
	var por_nome := {}
	for n: Gomo in Gomo.pecas(receita["chefe"]):
		por_nome.get_or_add(n.nome, []).append(n)
	var ninhos := por_nome.values()
	var pontos := []
	var j := _lote.janela
	for x in range(j.position.x + RAIO_PLANO, j.end.x - RAIO_PLANO, PASSO):
		for z in range(j.position.y + RAIO_PLANO, j.end.y - RAIO_PLANO, PASSO):
			var chao := _plano(x, z)
			if chao > 0:
				pontos.append([nota.call({"canto": Vector3i(x, chao, z), "giro": 0, "desce": 0, "porta": Vector3i(x, chao, z)}), x, z, chao])
	pontos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and (a[1] < b[1] or a[1] == b[1] and a[2] < b[2]))
	var achados: Array[Dictionary] = []
	var usados: Array[Vector2] = []
	for p: Array in pontos:
		var aqui := Vector2(p[1], p[2])
		var entre: float = ENTRE[0] + ENTRE[1] * (pontos[0][0] - p[0])
		if usados.any(func(u: Vector2) -> bool: return u.distance_to(aqui) < entre):
			continue
		var jeitos := []  # [altura do salão, virado pra onde, com que ninho]
		for y in range(p[3] - 11, 11, -PASSO):
			for q in salao.size() * ninhos.size():
				jeitos.append([y, salao[q % salao.size()], ninhos[q / salao.size()]])
		_embaralhar(jeitos)
		var neste := []
		var cabe := {}  # altura -> o salão cabe? Ele é redondo: se não cabe de um lado, não cabe de nenhum
		for jeito: Array in jeitos:
			var eixo := Vector3i(p[1], jeito[0], p[2])
			var s: Gomo = jeito[1]
			var canto := eixo - Vector3i(s.eixo.x, 0, s.eixo.y)
			if not cabe.has(jeito[0]):
				cabe[jeito[0]] = _confere(_livre, s.rocha, canto, true) and _poco_inteiro(eixo, p[3])
			var boca: Dictionary = s.bocas[1]
			var n := _virado(jeito[2], -boca["lado"])
			var no_ninho := _encostar(n, n.bocas[0], canto + Vector3i(boca["c"].x, 0, boca["c"].y), boca["lado"])
			if cabe[jeito[0]] and _confere(_livre, n.rocha, no_ninho, true):
				var desce: int = p[3] - eixo.y - 1
				neste.append({"vale": p[0], "eixo": eixo, "desce": desce, "porta": eixo + Caracol.porta(desce), "centro": s, "entrada": tronco[s.giro], "ninho": n, "no_ninho": no_ninho})
				if neste.size() == POR_PONTO:
					break
		if not neste.is_empty():
			usados.append(aqui)
		achados.append_array(neste)
		if achados.size() >= LUGARES:
			break
	return achados

# O jeito, sem espelhar, em que a primeira boca dá pra este lado.
static func _virado(jeitos: Array, lado: Vector2i) -> Gomo:
	return jeitos[jeitos.find_custom(func(g: Gomo) -> bool: return g.bocas[0]["lado"] == lado)]

# O chão de cima, se o tronco pode ficar aqui: quase plano, sem água e de ninguém. 0 = não pode.
func _plano(x: int, z: int) -> int:
	var meio := _lote.chao(x, z)
	if meio == 0:
		return 0
	for dx in range(-RAIO_PLANO, RAIO_PLANO + 1, 2):
		for dz in range(-RAIO_PLANO, RAIO_PLANO + 1, 2):
			if dx * dx + dz * dz <= RAIO_PLANO * RAIO_PLANO + 4:
				var y := _lote.chao(x + dx, z + dz)
				if y == 0 or absi(y - meio) > 1:
					return 0
	return meio if _nada_em_cima(x, z) else 0

# Ruína, muro, mastro: o tronco e a frente da porta não podem cair em cima do que está em pé ali. Árvore e pedra do mapa saem sozinhas.
func _nada_em_cima(x: int, z: int) -> bool:
	for dx in range(-LIVRE_EM_CIMA, LIVRE_EM_CIMA + 1):
		for dz in range(-LIVRE_EM_CIMA, LIVRE_EM_CIMA + 1):
			var i := x + dx - _lote.janela.position.x + (z + dz - _lote.janela.position.y) * _largo
			if dx * dx + dz * dz <= LIVRE_EM_CIMA * LIVRE_EM_CIMA and i >= 0 and i < _livre.size() and _livre[i] >> _lote.chao(x + dx, z + dz) != 0:
				return false
	return true

# Do chão do salão até a rua, em volta do tronco, é tudo rocha.
func _poco_inteiro(eixo: Vector3i, chao: int) -> bool:
	var bits := ((1 << (chao - 1 - eixo.y)) - 1) << eixo.y
	for x in range(-7, 8):
		for z in range(-7, 8):
			if x * x + z * z <= 49 and _livre[eixo.x + x - _lote.janela.position.x + (eixo.z + z - _lote.janela.position.y) * _largo] & bits != bits:
				return false
	return true

# O canto da peça, com a boca dela na outra ponta do vão que sai de `fora`.
static func _encostar(p: Gomo, boca: Dictionary, fora: Vector3i, lado: Vector2i) -> Vector3i:
	return fora + Vector3i(lado.x * 4 - boca["c"].x, -boca["y"], lado.y * 4 - boca["c"].y)

func _crescer(receita: Dictionary, lugar: Dictionary) -> bool:
	_ocupa = PackedInt64Array()
	_ocupa.resize(_livre.size())
	_postas.clear()
	var eixo: Vector3i = lugar["eixo"]
	var s: Gomo = lugar["centro"]
	var t: Gomo = lugar["entrada"]
	_por(s, eixo - Vector3i(s.eixo.x, 0, s.eixo.y), {})
	_por(lugar["ninho"], lugar["no_ninho"], _porta(0, 1, "mestra", 1))
	_por(t, eixo - Vector3i(t.eixo.x, 0, t.eixo.y), _porta(-1, 0, "aberta", 1, receita.get("tapa", "")))
	for x in range(-6, 7):  # o tronco sobe até a rua
		for z in range(-6, 7):
			if x * x + z * z <= 36:
				_ocupa[eixo.x + x - _lote.janela.position.x + (eixo.z + z - _lote.janela.position.y) * _largo] |= -1 << eixo.y
	_postas[0]["bocas"] = _postas[0]["bocas"].slice(2)  # as duas primeiras são a do tronco e a da porta grande
	var grande: Dictionary = s.bocas[1]
	var fora: Vector3i = _postas[0]["onde"] + Vector3i(grande["c"].x, 0, grande["c"].y)
	_marcar(_vao(fora, grande["lado"]), fora)
	for galho: Dictionary in receita["galhos"]:
		_folego = FOLEGO
		if not _galho(0, galho, 0):
			return false
	for vez in int(receita.get("cofres", 0)):
		if not _pendurar(receita["cofre"]) and vez == 0:
			return false
	return true

# de = quem ganha a porta; -1 = o tronco, que é posto depois do salão.
func _porta(de: int, boca: int, liga: String, custa: int, tapa := "") -> Dictionary:
	return {"de": de, "boca": boca, "liga": liga, "custa": custa, "tapa": tapa}

func _por(p: Gomo, onde: Vector3i, porta: Dictionary) -> void:
	_postas.append({"peca": p, "onde": onde, "porta": porta, "bocas": range(p.bocas.size()), "galho": 0, "guarda": ""})
	_marcar(p.ar, onde)

# Mais uma peça da raiz, saindo da sala `de`, e as que vêm depois dela. Deixa tudo como estava se não der.
func _galho(de: int, galho: Dictionary, k: int) -> bool:
	if k == galho["pecas"].size():
		_postas[-1]["guarda"] = galho["guarda"]
		return true
	var bocas: Array = _postas[de]["bocas"].duplicate()
	_embaralhar(bocas)
	if k > 0:
		bocas.sort_custom(func(a: int, b: int) -> bool: return _longe(de, a) > _longe(de, b))  # a raiz vai pra fora
	for b: int in bocas:
		if _seguir(de, b, galho["pecas"][k], _porta(de, b, galho.get("porta", "aberta") if k == 0 else "aberta", int(galho.get("custa", 1)) if k == 0 else 1, galho.get("tapa", "") if k == 0 else ""), galho, k):
			return true
		if _folego <= 0:
			return false
	return false

func _seguir(de: int, b: int, grupo: String, porta: Dictionary, galho: Dictionary, k: int) -> bool:
	var dela: Gomo = _postas[de]["peca"]
	var lado: Vector2i = dela.bocas[b]["lado"]
	var fora: Vector3i = _postas[de]["onde"] + Vector3i(dela.bocas[b]["c"].x, dela.bocas[b]["y"], dela.bocas[b]["c"].y)
	var vao := _vao(fora, lado)
	if not _confere(_ocupa, vao, fora, false):
		return false
	var opcoes := Gomo.pecas(grupo).filter(func(p: Gomo) -> bool: return p.bocas[0]["lado"] == -lado)
	_embaralhar(opcoes)
	for p: Gomo in opcoes.slice(0, TENTA):
		_folego -= 1
		var onde := _encostar(p, p.bocas[0], fora, lado)
		if _folego <= 0 or onde.y < 3 or not _confere(_ocupa, p.ar, onde, false) or not _confere(_livre, p.rocha, onde, true):
			continue
		var antes := _ocupa.duplicate()
		_por(p, onde, porta)
		_marcar(vao, fora)
		_postas[-1]["bocas"].erase(0)
		_postas[-1]["galho"] = galho.get("numero", 0)
		_postas[de]["bocas"].erase(b)
		var aqui := _postas.size() - 1
		if galho.is_empty() or _galho(aqui, galho, k + 1):
			return true
		_postas.resize(aqui)
		_postas[de]["bocas"].append(b)
		_ocupa = antes
	return false

# Um cofre numa boca que sobrou de uma sala.
func _pendurar(grupo: String) -> bool:
	var salas := range(3, _postas.size()).filter(func(k: int) -> bool: return _postas[k]["peca"].tipo in ["luta", "enigma"])
	_embaralhar(salas)
	_folego = FOLEGO
	for de: int in salas:
		for b: int in _postas[de]["bocas"].duplicate():
			if _seguir(de, b, grupo, _porta(de, b, "aberta", 1, "teia"), {}, 0):
				_postas[de]["bocas"].clear()  # um por sala
				return true
	return false

func _longe(de: int, b: int) -> int:
	var c: Vector2i = _postas[de]["peca"].bocas[b]["c"]
	var tronco: Vector3i = _postas[0]["onde"]
	var eixo: Vector2i = _postas[0]["peca"].eixo
	return (Vector2i(_postas[de]["onde"].x, _postas[de]["onde"].z) + c - Vector2i(tronco.x, tronco.z) - eixo).length_squared()

func _embaralhar(l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var k := _sorte.randi() % (i + 1)
		var a: Variant = l[i]
		l[i] = l[k]
		l[k] = a

# O que cresceu vira Planta, contada do eixo do tronco.
func _planta(id: String) -> Planta:
	var p := Planta.new()
	p.id = id
	p.livre = true
	p.caracol = true
	var eixo: Vector3i = _postas[0]["onde"] + Vector3i(_postas[0]["peca"].eixo.x, 0, _postas[0]["peca"].eixo.y)
	var receita := Dados.masmorra(id)
	for q in _postas:
		var onde: Vector3i = q["onde"] - eixo
		PlantaDesenhada.por_sala(p, {"tipo": q["peca"].tipo, "onde": [onde.x, onde.y, onde.z], "giro": q["peca"].giro, "desenho": q["peca"].nome, "galho": q["galho"], "guarda": q["guarda"]})
		PlantaDesenhada.povoar(p.salas[-1], receita, _sorte)
	PlantaDesenhada.contar_baus(p)
	for k in range(1, _postas.size()):
		var v: Dictionary = _postas[k]["porta"]
		var de: int = v["de"] if v["de"] >= 0 else Planta.ENTRADA
		var ate: int = k if v["de"] >= 0 else Planta.CENTRO
		var boca: Dictionary = _postas[de]["peca"].bocas[v["boca"]]
		var lado: Vector2i = boca["lado"]
		var onde: Vector3i = _postas[de]["onde"] + Vector3i(boca["c"].x + lado.x * 2, boca["y"], boca["c"].y + lado.y * 2) - eixo
		PlantaDesenhada.por_porta(p, de, ate, onde, lado, Planta.Liga[String(v["liga"]).to_upper()], v["custa"], v["tapa"])
	return p
