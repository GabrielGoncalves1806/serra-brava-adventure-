extends MovelDeMasmorra
class_name FarolDaGeleira
# O enigma dos espelhos. O farol (letra `l`) manda um fio de luz reto até o primeiro espelho alinhado com ele; cada EspelhoDeGelo dobra a luz, ou segura. O gelo que prende a chave (letra `t`, GeloDaChave) derrete com ela em cima.

const VAI_A := 40            # células, no máximo, entre uma dobra e outra
const DERRETE_S := 3.0

var _pra := Vector3i.ZERO
var _espelhos := {}          # célula -> EspelhoDeGelo
var _alvo: GeloDaChave
var _fio := MeshInstance3D.new()
var _era := []               # por onde a luz passava, pra só refazer quando muda

func _visual() -> void:
	super()
	_corpo.mesh = Ferragem.braseiro()
	_fogo = Fogo.de_braseiro()
	_fogo.position.y = Ferragem.BRASA
	add_child(_fogo)
	_fio.top_level = true
	_fio.material_override = Malha.material_aceso()
	_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fio)

func texto_acao() -> String:
	return ""

func _tem_vida() -> bool:
	return true

func alumiar(sim: bool) -> void:
	_fogo.alumiar(sim)

# Com tudo no lugar: quem são os espelhos, pra que lado ele olha, e como cada um nasce virado. Nunca nasce resolvido.
func ligar() -> void:
	for m: MovelDeMasmorra in masmorra.vivas.moveis:
		if m.sala == sala and m is EspelhoDeGelo:
			_espelhos[m.celula] = m
		elif m.sala == sala and m is GeloDaChave:
			_alvo = m
	var perto := INF
	for d in Trilha.LADOS:
		for k in range(1, VAI_A):
			if _espelhos.has(celula + d * k):
				if k < perto:
					perto = k
					_pra = d
				break
			if _mundo.solido(celula + d * k):
				break
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash([Jogo.semente, masmorra.planta.id, sala])
	for e: EspelhoDeGelo in _espelhos.values():
		e.volta = sorte.randi_range(0, 3)
	for vez in 4:
		if not caminho()["chega"]:
			break
		(_espelhos.values()[0] as EspelhoDeGelo).volta = (vez + 1) % 4
	passar(0.0)

# Por onde a luz passa agora: {pontos: as células em que ela dobra ou para, chega: pegou no gelo da chave}
func caminho() -> Dictionary:
	var pontos: Array[Vector3i] = [celula]
	var aqui := celula
	var d := _pra
	for dobra in 12:
		var parou := aqui
		for k in range(1, VAI_A):
			var c := aqui + d * k
			if _mundo.solido(c) or _mundo.solido(c + Vector3i.UP):
				break
			parou = c
			if _espelhos.has(c) or _alvo != null and is_instance_valid(_alvo) and c == _alvo.celula:
				break
		pontos.append(parou)
		if _alvo != null and is_instance_valid(_alvo) and parou == _alvo.celula:
			return {"pontos": pontos, "chega": true}
		if not _espelhos.has(parou) or parou == aqui:
			return {"pontos": pontos, "chega": false}
		d = (_espelhos[parou] as EspelhoDeGelo).reflete(d)
		if d == Vector3i.ZERO:
			return {"pontos": pontos, "chega": false}
		aqui = parou
	return {"pontos": pontos, "chega": false}

func _process(dt: float) -> void:
	super(dt)
	passar(dt)

func passar(dt: float) -> void:
	if _pra == Vector3i.ZERO:
		return
	var agora := caminho()
	if agora["pontos"] != _era:
		_era = agora["pontos"]
		_fio.mesh = _desenhar(_era)
	if _alvo != null and is_instance_valid(_alvo):
		_alvo.esquentar(dt / DERRETE_S if agora["chega"] else -dt / DERRETE_S * 1.5)

static func _desenhar(pontos: Array) -> ArrayMesh:
	var m := Molde.new()
	for k in pontos.size() - 1:
		var de := Trilha.meio(pontos[k]) + Vector3.UP * EspelhoDeGelo.ALTO
		var ate := Trilha.meio(pontos[k + 1]) + Vector3.UP * EspelhoDeGelo.ALTO
		if de.distance_to(ate) < 0.1:
			continue
		m.viga(de, ate, 0.07, 0.07, Color("#fff0b8"))
		for giro in 2:
			m.caixa(ate, Vector3.ONE * 0.17, Color("#fffbe6"), Basis(Vector3(1, 1, 0).normalized(), 0.8 * giro))
	return m.malha()
