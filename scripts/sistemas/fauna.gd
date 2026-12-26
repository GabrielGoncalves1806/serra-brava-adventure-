extends Node3D
class_name Fauna
# Quem nasce, quem some e quem está perto de quem.

const MAXIMO := 10
const SOME_A := 45.0
const LOBOS_MAX := 6
const MEDO_DE_LOBO := 7.5
const MATILHA := 3              # de dia, no máximo
const UIVO_ANTES_S := 4.0       # de dia, uivam e só depois chegam
const ENTRE_MATILHAS := [100.0, 150.0]  # s sem lobo nenhum até a próxima
const SORTEIO := {
	Terreno.Bioma.CAMPO: ["coelho", "coelho", "cervo", "javali"],
	Terreno.Bioma.MATA: ["cervo", "cervo", "javali"],
	Terreno.Bioma.SERRA: ["cervo", "coelho"],
	Terreno.Bioma.PANTANO: ["javali", "coelho"],
}

var bichos: Array[Animal] = []
var sorte := RandomNumberGenerator.new()
var _mundo: Mundo
var _nasce_em := 0.0
var _lobo_em := 0.0
var _matilha_em := 12.0
var _uivou_de: Variant = null
var _bandos := 0

func montar(mundo: Mundo) -> void:
	_mundo = mundo

func criar(especie: String, onde: Vector3) -> Animal:
	var a: Animal = Lobo.new() if especie == "lobo" else Animal.new()
	a.configurar(especie, onde, self, _mundo)
	a.morreu.connect(func(quem: Animal) -> void: bichos.erase(quem))
	bichos.append(a)
	add_child(a)
	return a

func _physics_process(dt: float) -> void:
	if Jogo.mais_perto(Vector3.ZERO) == null:
		return
	for a: Animal in bichos.duplicate():
		var perto := Jogo.mais_perto(a.corpo.position)
		if perto == null or _distancia(a.corpo.position, perto.corpo.position) > SOME_A:
			sumir(a)
	_nasce_em -= dt
	if _nasce_em <= 0:
		_nasce_em = sorte.randf_range(8.0, 15.0)
		if bichos.size() - _lobos() < MAXIMO - 2:
			var tipos: Array = SORTEIO.get(_mundo.bioma(_pessoa_para_nascer().corpo.position), SORTEIO[Terreno.Bioma.CAMPO])
			_nascer_bando(tipos[sorte.randi() % tipos.size()])
	if Relogio.e_noite():
		_lobo_da_noite(dt)
	else:
		_matilha_do_dia(dt)

func _lobo_da_noite(dt: float) -> void:
	_uivou_de = null
	_matilha_em = maxf(_matilha_em, 40.0)
	_lobo_em -= dt
	if _lobo_em > 0 or _lobos() >= mini(1 + Relogio.dia(), LOBOS_MAX):
		return
	_lobo_em = Dados.const_("lobo_surge_cada_s")
	var onde: Variant = lugar(_pessoa_para_nascer().corpo.position, 14.0, 18.0, 9.0, 14.0)
	if onde != null:
		criar("lobo", onde)
		Sons.tocar("uivo", onde)

# Só conta o tempo com gente na terra deles e nenhum lobo por aí.
func _matilha_do_dia(dt: float) -> void:
	var pessoa := _pessoa_para_nascer()
	if _lobos() > 0 or not terra_de_lobo(pessoa.corpo.position):
		_uivou_de = null
		return
	_matilha_em -= dt
	if _matilha_em > UIVO_ANTES_S:
		return
	if _uivou_de == null:
		_matilha_em = UIVO_ANTES_S
		_uivou_de = lugar(pessoa.corpo.position, 16.0, 20.0, 9.0, 16.0)
		if _uivou_de == null or not terra_de_lobo(_uivou_de):
			_uivou_de = null
			_matilha_em += 1.0
			return
		Sons.tocar("uivo", _uivou_de)
	if _matilha_em > 0:
		return
	var longe := _distancia(_uivou_de, pessoa.corpo.position)
	if longe > 12.0 and longe < 26.0:
		_nascer_bando("lobo", _uivou_de)
		_matilha_em = sorte.randf_range(ENTRE_MATILHAS[0], ENTRE_MATILHAS[1])
	else:  # a pessoa andou: procura outro canto
		_matilha_em = UIVO_ANTES_S
	_uivou_de = null

# Onde lobo anda: em qualquer lugar de noite, e na mata e na serra sempre.
func terra_de_lobo(p: Vector3) -> bool:
	return Relogio.e_noite() or _mundo.bioma(p) in [Terreno.Bioma.MATA, Terreno.Bioma.SERRA]

# Lobo da noite que passou do que cabe de dia.
func sobra(l: Lobo) -> bool:
	return not Relogio.e_noite() and bichos.filter(func(a: Animal) -> bool: return a is Lobo).find(l) >= MATILHA

func _lobos() -> int:
	return bichos.filter(func(a: Animal) -> bool: return a is Lobo).size()

func sumir(a: Animal) -> void:
	bichos.erase(a)
	a.queue_free()

func _nascer_bando(especie: String, primeiro: Variant = null) -> void:
	if primeiro == null:
		primeiro = lugar(_pessoa_para_nascer().corpo.position, 10.0, 32.0, 5.0, 10.0)
	if primeiro == null:
		return
	_bandos += 1
	for i in 2 if especie == "javali" or especie == "lobo" and Relogio.dia() == 1 else sorte.randi_range(2, 3):
		var onde: Variant = primeiro if i == 0 else lugar(primeiro, 1.4, 3.6, 5.0, 10.0)
		if onde != null and bichos.size() - _lobos() < MAXIMO:
			var a := criar(especie, onde)
			a.bando = _bandos
			a.lider = i == 0

# Distribui os bandos sem aumentar o limite total de bichos.
func _pessoa_para_nascer() -> Pessoa:
	var validas: Array[Pessoa] = []
	for pessoa: Pessoa in Jogo.pessoas:
		if is_instance_valid(pessoa) and not pessoa.is_queued_for_deletion() and pessoa.corpo != null:
			validas.append(pessoa)
	if validas.is_empty():
		return Jogo.mais_perto(Vector3.ZERO)
	return validas[0] if validas.size() == 1 else validas[sorte.randi_range(0, validas.size() - 1)]

# Um canto livre em volta de `centro`, em terra e longe de fogueira; null se não achou.
func lugar(centro: Vector3, de: float, ate: float, longe_do_fogo: float, longe_das_pessoas := 0.0) -> Variant:
	for tentativa in 24:
		var giro := sorte.randf() * TAU
		var p := centro + Vector3(cos(giro), 0, sin(giro)) * sorte.randf_range(de, ate)
		var c := Vector3i(floori(p.x), 0, floori(p.z))
		if c.x < 1 or c.z < 1 or c.x > Mundo.TAM.x - 2 or c.z > Mundo.TAM.z - 2 or _mundo.bloco(Vector3i(c.x, Mundo.NIVEL_AGUA, c.z)) == Mundo.Bloco.AGUA:
			continue
		var chao := _mundo.altura(c.x, c.z)
		var livre := not _mundo.barra(Vector3i(c.x, chao, c.z)) and _mundo.agua(Vector3i(c.x, chao, c.z)) == 0 and absf(chao - centro.y) <= 4.0
		var nascimento := Vector3(c.x + 0.5, chao, c.z + 0.5)
		if longe_das_pessoas > 0 and Jogo.pessoas.size() > 1:
			var perto := Jogo.mais_perto(nascimento)
			if perto != null and _distancia(nascimento, perto.corpo.position) < longe_das_pessoas:
				continue
		if livre and not _mundo.coberto(nascimento) and fogo_perto(Vector3(p.x, chao, p.z), longe_do_fogo) == null:
			return nascimento
	return null

func fogo_perto(p: Vector3, raio: float) -> Variant:
	for f: Vector3 in Jogo.construcao.fogueiras() if Jogo.construcao != null else []:
		if _distancia(f, p) < raio:
			return f
	return null

# De quem um bicho arisco foge agora, ou null.
func perigo_perto(a: Animal) -> Variant:
	var pessoa := Jogo.mais_perto(a.corpo.position)
	if pessoa != null and _distancia(a.corpo.position, pessoa.corpo.position) < Animal.MEDO:
		return pessoa.corpo.position
	for outro in bichos:
		if outro is Lobo and _distancia(a.corpo.position, outro.corpo.position) < MEDO_DE_LOBO:
			return outro.corpo.position
	return null

func lider_de(a: Animal) -> Animal:
	if a.bando != 0 and not a.lider:
		for outro in bichos:
			if outro.bando == a.bando and outro.lider:
				return outro
	return null

# O primeiro bicho que o raio acerta: {bicho, distancia}, ou {}.
func no_raio(origem: Vector3, dir: Vector3, alcance: float) -> Dictionary:
	var melhor := {}
	for a in bichos:
		var ponto: Variant = a.caixa().intersects_ray(origem, dir)
		if ponto != null and origem.distance_to(ponto) < (melhor["distancia"] if not melhor.is_empty() else alcance):
			melhor = {"bicho": a, "distancia": origem.distance_to(ponto)}
	return melhor

static func _distancia(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
