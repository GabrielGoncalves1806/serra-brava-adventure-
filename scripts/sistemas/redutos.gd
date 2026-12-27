extends Node3D
class_name Redutos
# Onde moram os mini chefes soltos no mundo: um canto só pra cada um, na ilha de casa, sempre o mesmo naquela partida. Quem está perto acha ele lá; vencido, volta dias depois.
# É o que o Covil faz pelo ogro. Mini chefe novo: uma linha em QUEM, e como se enfeita o lugar dele em _enfeitar.

# ruinas = mora do lado de uma destas, e as primeiras valem mais; biomas; dias = até voltar; meio = [de, ate] m do meio da ilha; obra = m de construção, e o mínimo se não couber; quintal; volta = m de chão liso; aviso = o que a tela diz quando ele cai
const QUEM := {
	"slime_rei": {"biomas": [Terreno.Bioma.CAMPO, Terreno.Bioma.PANTANO], "dias": 3, "meio": [42.0, 100.0], "obra": [34.0, 18.0], "quintal": 7.0, "volta": 7, "aviso": "O slime rei caiu!"},
	"cavaleiro": {"ruinas": ["acampamento", "templo", "circulo", "casa", "torre"], "biomas": [Terreno.Bioma.CAMPO, Terreno.Bioma.MATA, Terreno.Bioma.SERRA, Terreno.Bioma.PANTANO], "dias": 3, "meio": [20.0, 118.0], "obra": [24.0, 10.0], "quintal": 1.0, "volta": 5, "aviso": "O cavaleiro se rendeu: \"Boa luta. Volte quando quiser\""},
}
const NASCE_ATE := 66.0
const SOME_A := 78.0
const NASCE_DE := 22.0        # nunca mais perto que isto de quem olha
const AO_ABRIR := 14.0        # a não ser que a partida tenha sido aberta ali do lado
const EM_CIMA := 7.0
const LONGE_DE_LUGAR := 18.0  # m de boca de caverna, de ruína, de dungeon, do covil e do meio de uma ravina
const OLHA_A_CADA := 0.5
const PASSO := 3
const OLHA_DE_PERTO := 40

class Um:
	var lugar := Vector3.INF
	var volta_em := 0.0       # Jogo.tempo
	var visto := false
	var bicho: Animal
	var procurou := false
	var enfeite: Node3D
	var em_paz: CavaleiroEmPaz    # vencido, e sentado na fogueira

var todos := {}               # espécie -> Um
var _mundo: Mundo
var _objetos: Objetos
var _olha_em := 0.0
var _abriu := 2

func montar(mundo: Mundo, objetos: Objetos) -> void:
	_mundo = mundo
	_objetos = objetos
	for especie: String in QUEM:
		todos[especie] = Um.new()
	add_to_group("persistente")

func em_casa(especie: String) -> bool:
	return Jogo.tempo >= todos[especie].volta_em

func _physics_process(dt: float) -> void:
	_olha_em -= dt
	if _olha_em > 0.0 or Jogo.fauna == null or not _objetos.montado():
		return
	_olha_em = OLHA_A_CADA
	_abriu -= 1
	for especie: String in QUEM:
		_olhar(especie, todos[especie])

func _olhar(especie: String, u: Um) -> void:
	var como: Dictionary = QUEM[especie]
	if u.bicho != null:
		var dele := Jogo.mais_perto(u.bicho.corpo.position)
		var longe := Fauna._distancia(u.bicho.corpo.position, dele.corpo.position) if dele != null else INF
		u.visto = u.visto or longe < 28.0
		if longe > SOME_A:
			Jogo.fauna.sumir(u.bicho)
			u.bicho = null
		return
	if not em_casa(especie):
		if especie == "cavaleiro" and u.lugar != Vector3.INF:
			_descansando(u)
		return
	if not u.procurou:
		u.procurou = true
		if u.lugar == Vector3.INF or not _serve(u.lugar, EM_CIMA):
			u.lugar = _escolher(especie, como)
		_enfeitar(especie, u)
	var pessoa := Jogo.mais_perto(u.lugar)
	if u.lugar == Vector3.INF or pessoa == null:
		return
	var d := Fauna._distancia(u.lugar, pessoa.corpo.position)
	if d < NASCE_ATE and (_abriu >= 0 and d > AO_ABRIR or d > NASCE_DE and not Jogo.fauna.a_vista(u.lugar)):
		if not _serve(u.lugar, EM_CIMA):
			u.procurou = false   # construíram aqui: procura outro
			return
		if u.em_paz != null:
			u.em_paz.queue_free()
			u.em_paz = null
		u.bicho = Jogo.fauna.criar(especie, u.lugar)
		if u.bicho is Cavaleiro:
			(u.bicho as Cavaleiro).fogo = _do_fogo(u.lugar)
		u.bicho.casa = u.lugar
		u.bicho.quintal = como["quintal"]
		u.bicho.cochila = true
		u.bicho.morreu.connect(func(_quem: Animal) -> void: _ao_morrer(especie))

func _ao_morrer(especie: String) -> void:
	var u: Um = todos[especie]
	u.bicho = null
	u.visto = true
	u.procurou = false
	u.volta_em = Jogo.tempo + QUEM[especie]["dias"] * float(Dados.const_("dia_segundos"))
	Eventos.aviso.emit(QUEM[especie]["aviso"])

# O mais liso e aberto que não encosta em nada de ninguém. A conta é do Terreno: a mesma ilha dá sempre a mesma lista.
func _escolher(especie: String, como: Dictionary) -> Vector3:
	var lista := _candidatos(como)
	for folga: float in como["obra"]:
		for c: Vector2i in lista:
			var p := Vector3(c.x + 0.5, _mundo.altura(c.x, c.y), c.y + 0.5)
			if _serve(p, folga):
				return p
	push_warning("sem lugar pra " + especie)
	return Vector3.INF

func _candidatos(como: Dictionary) -> Array[Vector2i]:
	var t := Terreno.da(Jogo.semente)
	if como.has("ruinas"):
		return _do_lado_das_ruinas(como, t)
	var evita: Array[Vector2] = []
	for b: Dictionary in t.cavernas.bocas + t.ruinas.lista:
		evita.append(Vector2(b["pos"].x, b["pos"].z))
	if Jogo.masmorras != null:
		for m: Masmorra in Jogo.masmorras.lista:
			evita.append(Vector2(m.porta_de_fora().x, m.porta_de_fora().z))
	if Jogo.covil != null and Jogo.covil.lugar != Vector3.INF:
		evita.append(Vector2(Jogo.covil.lugar.x, Jogo.covil.lugar.z))
	evita.append_array(_das_ravinas())
	var ate: int = int(como["meio"][1])
	var notas := {}
	for x in range(Mundo.MEIO - ate, Mundo.MEIO + ate + 1, PASSO):
		for z in range(Mundo.MEIO - ate, Mundo.MEIO + ate + 1, PASSO):
			var i := x + z * Terreno.TAM
			var r := Vector2(x - Mundo.MEIO, z - Mundo.MEIO).length()
			if r < como["meio"][0] or r > ate or not t.bioma[i] in como["biomas"] or t.topo[i] == 0:
				continue
			if evita.any(func(b: Vector2) -> bool: return b.distance_to(Vector2(x, z)) < LONGE_DE_LUGAR):
				continue
			var torto := 0.0
			for raio: int in range(2, int(como["volta"]) + 1, 2):
				for k in 8:
					var y: int = t.topo[x + roundi(cos(k * TAU / 8) * raio) + (z + roundi(sin(k * TAU / 8) * raio)) * Terreno.TAM]
					torto += minf(absf(y - t.topo[i]), 6.0)  # água: topo 0
			notas[Vector2i(x, z)] = -torto - r * 0.02
	var lista: Array[Vector2i] = []
	lista.assign(notas.keys())
	var melhor := func(a: Vector2i, b: Vector2i) -> bool: return notas[a] > notas[b] if notas[a] != notas[b] else a.x * 1000 + a.y < b.x * 1000 + b.y
	lista.sort_custom(melhor)
	lista = lista.slice(0, OLHA_DE_PERTO)
	for c in lista:
		notas[c] -= 1.5 * _estorvos(c, t, int(como["volta"]))
	lista.sort_custom(melhor)
	return lista

# Pontos pelo meio de cada ravina, de uma ponta à outra: o Terreno não sabe que ali é buraco.
static func _das_ravinas() -> Array[Vector2]:
	var pontos: Array[Vector2] = []
	for r: Ravina in Jogo.ravinas.lista if Jogo.ravinas != null else []:
		for u in range(-int(r.metade()), int(r.metade()) + 1, 8):
			pontos.append(Vector2(r.coluna(u, 0.0)))
	return pontos

# No terreiro em volta de cada ruína, que é liso. Longe de boca de caverna, de dungeon, da ravina, do ogro e do slime rei.
func _do_lado_das_ruinas(como: Dictionary, t: Terreno) -> Array[Vector2i]:
	var evita: Array[Vector3] = []
	for b: Dictionary in t.cavernas.bocas:
		evita.append(Vector3(b["pos"]))
	if Jogo.masmorras != null:
		for m: Masmorra in Jogo.masmorras.lista:
			evita.append(m.porta_de_fora())
	for l: Vector3 in [Jogo.covil.lugar if Jogo.covil != null else Vector3.INF, todos["slime_rei"].lugar]:
		if l != Vector3.INF:
			evita.append(l)
	for c in _das_ravinas():
		evita.append(Vector3(c.x, 0, c.y))
	var notas := {}
	for r: Dictionary in t.ruinas.lista:
		var vez: int = como["ruinas"].find(r["tipo"])
		if vez < 0:
			continue
		var raio: int = r["raio"]
		for x in range(-raio - 7, raio + 8):
			for z in range(-raio - 7, raio + 8):
				var c := Vector2i(r["pos"].x + x, r["pos"].z + z)
				var i := c.x + c.y * Terreno.TAM
				var longe := Vector2(x, z).length()
				var do_meio := Vector2(c.x - Mundo.MEIO, c.y - Mundo.MEIO).length()
				if longe < raio or longe > raio + 7 or t.topo[i] == 0 or do_meio < como["meio"][0] or do_meio > como["meio"][1]:
					continue
				if evita.any(func(b: Vector3) -> bool: return Fauna._distancia(b, Vector3(c.x, 0, c.y)) < LONGE_DE_LUGAR):
					continue
				var torto := 0.0
				for k in 16:
					var y: int = t.topo[c.x + roundi(cos(k * TAU / 8) * (3 + k / 8 * 3)) + (c.y + roundi(sin(k * TAU / 8) * (3 + k / 8 * 3))) * Terreno.TAM]
					torto += minf(absf(y - t.topo[i]), 6.0)
				notas[c] = -torto - longe * 0.3 - vez * 7.0
	var lista: Array[Vector2i] = []
	lista.assign(notas.keys())
	var melhor := func(a: Vector2i, b: Vector2i) -> bool: return notas[a] > notas[b] if notas[a] != notas[b] else a.x * 1000 + a.y < b.x * 1000 + b.y
	lista.sort_custom(melhor)
	for c in lista.slice(0, OLHA_DE_PERTO):
		notas[c] -= 1.5 * _estorvos(c, t, 3)
	lista.sort_custom(melhor)
	return lista

func _estorvos(c: Vector2i, t: Terreno, volta: int) -> int:
	var quantos := 0
	for x in range(-volta, volta + 1):
		for z in range(-volta, volta + 1):
			var p := Vector3i(c.x + x, t.topo[c.x + x + (c.y + z) * Terreno.TAM] + 1, c.y + z)
			var o: Variant = _mundo.ocupados.get(p)
			quantos += 1 if o is ObjetoMundo and o.tapa(o.celula) or _mundo.segura_de_longe(p) else 0
	return quantos

func _serve(p: Vector3, folga: float) -> bool:
	var pe := Vector3i(p.floor())
	if pe.y <= Mundo.NIVEL_AGUA or not _mundo.solido(pe + Vector3i.DOWN):
		return false
	for x in range(-1, 2):
		for z in range(-1, 2):
			for y in range(1, 3):
				if _mundo.barra_mesmo_longe(pe + Vector3i(x, y, z)):
					return false
	var achados: Array = Terreno.da(Jogo.semente).ruinas.baus.map(func(b: Dictionary) -> Vector3i: return b["pos"])
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		if Fauna._distancia(e.position, p) < folga and not achados.has(e.celula):
			return false
	for i: int in _mundo.diferencas:
		if _mundo.diferencas[i] != Mundo.Bloco.AR and Fauna._distancia(Vector3(Mundo.lugar(i)), p) < minf(folga, 12.0):
			return false
	return true

# Só desenho: não ocupa lugar, e não muda um bloco.
func _enfeitar(especie: String, u: Um) -> void:
	if u.enfeite != null:
		u.enfeite.queue_free()
		u.enfeite = null
	if u.lugar == Vector3.INF:
		return
	u.enfeite = Node3D.new()
	add_child(u.enfeite)
	match especie:
		"slime_rei":
			_pocas(u)
		"cavaleiro":
			_fogueira(u)

# ---------- o cavaleiro
const FOGO_A := 1.7      # m entre onde ele senta e a fogueira
const AQUECE := 5.0

# Do lado mais plano dele, pra o fogo não ficar enterrado nem no ar.
func _do_fogo(lugar: Vector3) -> Vector3:
	var melhor := lugar + Vector3(0, 0, FOGO_A)
	var pior := INF
	for k in 8:
		var p := lugar + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * FOGO_A
		var y := float(_mundo.altura(floori(p.x), floori(p.z)))
		var ocupado := 3.0 if _mundo.barra_mesmo_longe(Vector3i(floori(p.x), int(y), floori(p.z))) else 0.0
		if absf(y - lugar.y) + ocupado < pior:
			pior = absf(y - lugar.y) + ocupado
			melhor = Vector3(p.x, y, p.z)
	return melhor

func _fogueira(u: Um) -> void:
	var onde := _do_fogo(u.lugar)
	var m := MeshInstance3D.new()
	m.mesh = Modelos.malha("fogueira")
	m.position = onde
	u.enfeite.add_child(m)
	var fogo := Fogo.da_fogueira()
	fogo.position = onde
	u.enfeite.add_child(fogo)

# A fogueira dele esquenta igual à de gente, também depois que ele se rende.
func aquece(p: Vector3) -> bool:
	var u: Um = todos["cavaleiro"]
	return u.enfeite != null and u.lugar != Vector3.INF and Fauna._distancia(p, u.lugar) < AQUECE + FOGO_A and p.distance_to(_do_fogo(u.lugar)) < AQUECE  # achar o fogo é caro, e isto se pergunta todo quadro

# O que se rendeu passa a ser daqui. false = não é o deste lugar.
func descansar(q: CavaleiroEmPaz) -> bool:
	var u: Um = todos["cavaleiro"]
	if u.lugar == Vector3.INF or not q.casa.is_equal_approx(u.lugar):
		return false
	u.em_paz = q
	return true

# Vencido, e a partida abriu agora: ele está sentado lá.
func _descansando(u: Um) -> void:
	var pessoa := Jogo.mais_perto(u.lugar)
	var longe := Fauna._distancia(u.lugar, pessoa.corpo.position) if pessoa != null else INF
	if longe > SOME_A:
		if u.em_paz != null:
			u.em_paz.queue_free()
			u.em_paz = null
	elif u.em_paz == null and longe < NASCE_ATE:
		if u.enfeite == null:
			_enfeitar("cavaleiro", u)
		u.em_paz = CavaleiroEmPaz.sentado(self, _mundo, u.lugar, _do_fogo(u.lugar))

# Onde ele mora o chão é melado: poças de gosma em volta, na altura de cada bloco.
func _pocas(u: Um) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash([Jogo.semente, u.lugar])
	var m := Malha.new()
	for k in 15:
		var a := k * 2.4
		var r := 1.5 + k * 0.42
		var meio := u.lugar + Vector3(cos(a) * r, 0, sin(a) * r)
		var c := Vector3i(meio.floor())
		c.y = _mundo.altura(c.x, c.z)
		if absi(c.y - int(u.lugar.y)) > 2 or c.y <= Mundo.NIVEL_AGUA:
			continue
		meio = Vector3(c.x + 0.5, c.y + 0.02, c.z + 0.5)
		var raio := sorte.randf_range(0.22, 0.46)
		var volta: Array[Vector3] = []
		for i in 7:
			var q := raio * sorte.randf_range(0.78, 1.0)
			volta.append(meio + Vector3(cos(i * TAU / 7.0) * q, 0, sin(i * TAU / 7.0) * q))
		var alto := meio + Vector3.UP * raio * 0.22
		for i in 7:
			var dentro := volta[i].lerp(alto, 0.35) + Vector3.UP * raio * 0.12
			var dentro2 := volta[(i + 1) % 7].lerp(alto, 0.35) + Vector3.UP * raio * 0.12
			m.triangulo(volta[i], volta[(i + 1) % 7], dentro2, Color("#6b46bd"))
			m.triangulo(volta[i], dentro2, dentro, Color("#6b46bd"))
			m.triangulo(dentro, dentro2, alto, Color("#9068dc") if i % 3 else Color("#b995f2"))
	var malha := m.fechar(null, Malha.material_polido())
	if malha != null:
		var no := MeshInstance3D.new()
		no.mesh = malha
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		u.enfeite.add_child(no)

func pra_que_lado(especie: String, p: Vector3) -> String:
	return Ilhas.pra_que_lado(p, todos[especie].lugar)

func id_save() -> StringName:
	return &"redutos"

# O lugar vai contado do meio da ilha, como o do Covil.
func salvar() -> Dictionary:
	var d := {}
	for especie: String in todos:
		var u: Um = todos[especie]
		d[especie] = {"volta_em": u.volta_em, "visto": u.visto, "lugar": [] if u.lugar == Vector3.INF else [floori(u.lugar.x) - Mundo.MEIO, floori(u.lugar.z) - Mundo.MEIO]}
	return d

func carregar(d: Dictionary) -> void:
	_abriu = 2
	for especie: String in todos:
		var u: Um = todos[especie]
		if u.bicho != null:
			Jogo.fauna.sumir(u.bicho)
		var dele: Dictionary = d.get(especie, {})
		var l: Array = dele.get("lugar", [])
		u.bicho = null
		if u.em_paz != null:
			u.em_paz.queue_free()
			u.em_paz = null
		u.procurou = false
		u.volta_em = dele.get("volta_em", 0.0)
		u.visto = dele.get("visto", false)
		u.lugar = Vector3.INF
		if l.size() == 2:
			var x := int(l[0]) + Mundo.MEIO
			var z := int(l[1]) + Mundo.MEIO
			u.lugar = Vector3(x + 0.5, _mundo.altura(x, z), z + 0.5)
