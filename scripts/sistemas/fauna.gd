extends Node3D
class_name Fauna
# Quem nasce, quem some e quem está perto de quem.

const MAXIMO := 10
const SOME_A := 45.0
const LOBOS_MAX := 6
const MEDO_DE_LOBO := 7.5
const MATILHA := 3              # de dia, no máximo
const ENTRE_MATILHAS := [100.0, 150.0]  # s sem lobo nenhum, depois que a de antes morreu toda
const LOBO_NASCE := [26.0, 40.0]  # m de quem está mais perto: longe, e fora da vista
const LOBO_SOME_A := 58.0
const RONDA := 30.0             # de noite, o quanto se afastam de onde moram
const VE_ATE := 60.0            # m: mais longe que isto ninguém repara num bicho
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
var _matilha_em := 2.0
var _bandos := 0
var tocaias: Tocaias          # quem mora sempre no mesmo lugar; null em teste sem ilha
var visitas: Visitas          # e quem aparece em volta de quem joga; o mesmo

func montar(mundo: Mundo, objetos: Objetos = null) -> void:
	_mundo = mundo
	if objetos != null:
		tocaias = Tocaias.new(self, mundo, objetos)
		visitas = Visitas.new(self, mundo)

func criar(especie: String, onde: Vector3) -> Animal:
	var tipo: String = Animal.linha(especie).get("de", especie)  # o chefe de dungeon se mexe como o bicho de que ele parte
	var a: Animal = Lobo.new() if tipo == "lobo" else Ogro.new() if tipo == "ogro" else Goblin.new() if tipo == "goblin" else Aranha.new() if tipo == "aranha" else Sapo.new() if tipo == "sapo" else Morcego.new() if tipo == "morcego" else Golem.new() if tipo == "golem" else ReiDaMina.new() if tipo == "rei_da_mina" else Dragao.new() if tipo == "dragao" else Rainha.new() if tipo == "aranha_rainha" else Slime.new() if tipo == "slime" else Cavaleiro.new() if tipo == "cavaleiro" else Raposa.new() if tipo == "raposa" else Cabra.new() if tipo == "cabra" else Mimico.new() if tipo == "mimico" else SlimeRei.new() if tipo == "slime_rei" else Animal.new()
	a.configurar(especie, onde, self, _mundo)
	a.morreu.connect(_ao_morrer)
	bichos.append(a)
	add_child(a)
	return a

# Quem nasce sozinho no mundo passa por aqui: um em cada Dourado.UM_EM sai dourado.
func talvez_dourado(a: Animal) -> Animal:
	if sorte.randi() % Dourado.UM_EM == 0:
		a.dourar()
	return a

func _physics_process(dt: float) -> void:
	if Jogo.mais_perto(Vector3.ZERO) == null:
		return
	for a: Animal in bichos.duplicate():
		if a is Ogro or a is Goblin or a is Morcego or a is Golem or a is SlimeRei or a is Mimico or a is Cavaleiro or a.cerca.has_volume():  # quem cuida deles é o Covil, os Redutos, as Tocas e as dungeons
			continue
		var perto := Jogo.mais_perto(a.corpo.position)
		if perto == null or _distancia(a.corpo.position, perto.corpo.position) > (LOBO_SOME_A if a is Lobo else SOME_A):
			sumir(a)
	if tocaias != null:
		tocaias.passo(dt)
	if visitas != null:
		visitas.passo(dt)
	_nasce_em -= dt
	if _nasce_em <= 0:
		_nasce_em = sorte.randf_range(8.0, 15.0)
		if soltos() < MAXIMO - 2:
			var onde := _pessoa_para_nascer().corpo.position
			var bioma := _mundo.bioma(onde)
			var tipos := Ilhas.bichos(onde, bioma)
			if tipos.is_empty():
				tipos = SORTEIO.get(bioma, SORTEIO[Terreno.Bioma.CAMPO])
			_nascer_bando(tipos[sorte.randi() % tipos.size()])
	if Relogio.e_noite():
		_lobo_da_noite(dt)
	else:
		_matilha_do_dia(dt)

# Um lobo por vez, até o limite da noite. Três andam juntos; o quarto já é de outro bando.
func _lobo_da_noite(dt: float) -> void:
	_lobo_em -= dt
	if _lobo_em > 0 or _lobos() >= mini(1 + Relogio.dia(), LOBOS_MAX):
		return
	_lobo_em = Dados.const_("lobo_surge_cada_s")
	var pessoa := _pessoa_para_nascer().corpo.position
	var onde: Variant = _canto_de_lobo(pessoa)
	if onde == null:
		return
	var l := talvez_dourado(criar("lobo", onde))
	var ultimos := bichos.filter(func(a: Animal) -> bool: return a is Lobo and a.bando == _bandos and a != l)
	if ultimos.is_empty() or ultimos.size() >= MATILHA:
		_bandos += 1
		l.lider = true
	l.bando = _bandos
	l.casa = (onde as Vector3).lerp(pessoa, 0.5)  # ronda por aqui, sem saber onde a pessoa está
	l.quintal = RONDA

# De dia moram na mata e na serra: a matilha já está lá quando alguém chega, longe e fora da vista.
func _matilha_do_dia(dt: float) -> void:
	_matilha_em -= dt
	if _matilha_em > 0 or _lobos() > 0:
		return
	_matilha_em = 2.0
	var onde: Variant = _canto_de_lobo(_pessoa_para_nascer().corpo.position)
	if onde != null:
		_nascer_bando("lobo", onde)

# Longe de todo mundo, onde lobo anda e onde ninguém está olhando. Quem está dentro da terra não chama lobo.
func _canto_de_lobo(centro: Vector3) -> Variant:
	if _mundo.fundo(centro + Vector3.UP) > 3.0:
		return null
	return lugar(centro, LOBO_NASCE[0], LOBO_NASCE[1], 9.0, LOBO_NASCE[0], 12.0, terra_de_lobo)

# Alguém está vendo este lugar agora?
func a_vista(p: Vector3) -> bool:
	for pessoa in _gente():
		var falta := p - pessoa.corpo.position
		falta.y = 0.0
		if falta.length() > VE_ATE:
			continue
		var olhando := Vector3(sin(pessoa.boneco.rotation.y), 0, cos(pessoa.boneco.rotation.y))
		if pessoa is Jogador:
			olhando = pessoa.camera_rig.direcao(Vector2(0, -1))
		if olhando.angle_to(falta) < deg_to_rad(65.0) and Atencao.ve_daqui(_mundo, pessoa.corpo.position + Vector3.UP * 1.6, p + Vector3.UP):
			return true
	return false

func _ao_morrer(quem: Animal) -> void:
	bichos.erase(quem)
	if quem is Lobo and _lobos() == 0:
		_matilha_em = sorte.randf_range(ENTRE_MATILHAS[0], ENTRE_MATILHAS[1])
	if quem.lider:  # o bando segue outro
		for outro in bichos:
			if outro.bando == quem.bando:
				outro.lider = true
				break

# Onde lobo anda: em qualquer lugar de noite, e na mata e na serra sempre. Perto do ogro, nunca.
func terra_de_lobo(p: Vector3) -> bool:
	if Ilhas.mora("lobo", p) == 0:
		return false
	if Jogo.covil != null and Jogo.covil.perto(p, Covil.LONGE_DE_LOBO):
		return false
	return Relogio.e_noite() or _mundo.bioma(p) in [Terreno.Bioma.MATA, Terreno.Bioma.SERRA]

# Lobo da noite que passou do que cabe de dia.
func sobra(l: Lobo) -> bool:
	return not Relogio.e_noite() and bichos.filter(func(a: Animal) -> bool: return a is Lobo).find(l) >= maxi(MATILHA, Ilhas.mora("lobo", l.corpo.position))

# Dormiram a noite inteira: o lobo que já teria ido embora, foi.
func amanhecer() -> void:
	for a in bichos.duplicate():
		if a is Lobo and (sobra(a) or not terra_de_lobo(a.corpo.position)):
			sumir(a)

# Algum bicho encarando, brigando ou procurando gente por aqui?
func tem_atras(p: Vector3, metros: float, menos: Animal = null) -> bool:
	return bichos.any(func(a: Animal) -> bool:
		return a != menos and a.atencao != null and a.atencao.fase >= Atencao.Fase.ENCARA and _distancia(a.corpo.position, p) < metros)

# Larga a briga quem está por aqui: a pessoa acabou de acordar.
func sossegar(p: Vector3, metros: float) -> void:
	for a in bichos:
		if a.atencao != null and a.atencao.fase != Atencao.Fase.CALMO and _distancia(a.corpo.position, p) < metros:
			a._brabo = 0.0
			a.atencao.desistir()

func _lobos() -> int:
	return bichos.filter(func(a: Animal) -> bool: return a is Lobo).size()

# Os que entram no limite: nem lobo, nem quem é de tocaia, nem quem veio de visita.
func soltos() -> int:
	return bichos.filter(func(a: Animal) -> bool: return not a is Lobo and not Tocaias.de_tocaia(a) and not Visitas.de_visita(a) and not a is Mimico).size()

func sumir(a: Animal) -> void:
	bichos.erase(a)
	a.queue_free()

func _nascer_bando(especie: String, primeiro: Variant = null) -> void:
	if primeiro == null:
		primeiro = lugar(_pessoa_para_nascer().corpo.position, 10.0, 32.0, 5.0, 10.0)
	if primeiro == null:
		return
	_bandos += 1
	for i in 2 if especie == "javali" or especie == "lobo" and Relogio.dia() == 1 else sorte.randi_range(2, maxi(3, Ilhas.mora("lobo", primeiro)) if especie == "lobo" else 3):
		var onde: Variant = primeiro if i == 0 else lugar(primeiro, 1.4, 3.6, 5.0, 10.0, 4.0, terra_de_lobo if especie == "lobo" else Callable())
		if onde != null and soltos() < MAXIMO:
			var a := talvez_dourado(criar(especie, onde))
			a.bando = _bandos
			a.lider = i == 0
			if a is Lobo:
				a.casa = primeiro
				a._uiva_em = Jogo.tempo + sorte.randf_range(8.0, 40.0)

# Distribui os bandos sem aumentar o limite total de bichos.
func _pessoa_para_nascer() -> Pessoa:
	var validas := _gente()
	return validas[0] if validas.size() == 1 else validas[sorte.randi_range(0, validas.size() - 1)]

func _gente() -> Array[Pessoa]:
	var validas: Array[Pessoa] = []
	for pessoa: Pessoa in Jogo.sem_amigos():
		if is_instance_valid(pessoa) and not pessoa.is_queued_for_deletion() and pessoa.corpo != null:
			validas.append(pessoa)
	if validas.is_empty() and Jogo.mais_perto(Vector3.ZERO) != null:
		validas.append(Jogo.mais_perto(Vector3.ZERO))
	return validas

# Um canto livre em volta de `centro`, em terra e nunca em cima de telhado, longe de fogueira e onde ninguém está olhando; null se não achou.
# morro = quanto o chão pode ser mais alto ou mais baixo; serve = mais uma condição, de Vector3.
func lugar(centro: Vector3, de: float, ate: float, longe_do_fogo: float, longe_das_pessoas := 0.0, morro := 4.0, serve := Callable()) -> Variant:
	for tentativa in 24:
		var giro := sorte.randf() * TAU
		var p := centro + Vector3(cos(giro), 0, sin(giro)) * sorte.randf_range(de, ate)
		var c := Vector3i(floori(p.x), 0, floori(p.z))
		if not Mundo.dentro(c) or _mundo.bloco(Vector3i(c.x, Mundo.NIVEL_AGUA, c.z)) == Mundo.Bloco.AGUA:
			continue
		if serve.is_valid() and not serve.call(p):
			continue
		var chao := _mundo.altura(c.x, c.z)
		var livre := not _mundo.barra(Vector3i(c.x, chao, c.z)) and _mundo.agua(Vector3i(c.x, chao, c.z)) == 0 and absf(chao - centro.y) <= morro
		var nascimento := Vector3(c.x + 0.5, chao, c.z + 0.5)
		if longe_das_pessoas > 0 and Jogo.pessoas.size() > 1:
			var perto := Jogo.mais_perto(nascimento)
			if perto != null and _distancia(nascimento, perto.corpo.position) < longe_das_pessoas:
				continue
		if livre and not Formas.de_obra(_mundo.bloco(Vector3i(c.x, chao - 1, c.z))) and not _mundo.coberto(nascimento) and not _mundo.selado(Vector3i(nascimento)) and fogo_perto(Vector3(p.x, chao, p.z), longe_do_fogo) == null and not a_vista(nascimento):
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
