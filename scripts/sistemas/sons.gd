extends Node3D
class_name Sons
# Toca os efeitos e o ambiente. Quem faz barulho chama Sons.tocar ou Sons.golpe; sem cena montada (teste), não faz nada.

# quantas variações, volume (dB), quanto o tom varia, até onde se ouve (m)
const LISTA := {
	"passo_grama": [3, -8, 0.12, 20], "passo_pedra": [3, -9, 0.10, 20], "passo_agua": [3, -6, 0.12, 20], "passo_areia": [3, -9, 0.12, 20], "passo_folha": [3, -10, 0.14, 20], "range_corda": [3, -10, 0.10, 18],
	"golpe_madeira": [3, 0, 0.07, 40], "golpe_pedra": [3, -2, 0.07, 40], "golpe_metal": [2, -2, 0.06, 40],
	"golpe_terra": [2, -1, 0.09, 30], "golpe_folha": [2, -2, 0.09, 30], "racha": [2, -3, 0.06, 35], "resvala": [2, -4, 0.06, 35], "golpe_bicho": [2, -1, 0.09, 30],
	"quebra_madeira": [1, 2, 0.08, 45], "quebra_pedra": [1, 1, 0.08, 45], "quebra_terra": [1, -1, 0.10, 30], "quebra_folha": [1, 0, 0.09, 30],
	"arvore_cai": [1, -4, 0.06, 50], "arvore_bate": [1, 2, 0.06, 60],
	"rolar": [2, -5, 0.07, 20], "vento": [3, -9, 0.08, 20], "lamina": [2, -4, 0.07, 35],
	"segura_madeira": [2, 1, 0.08, 35], "segura_ferro": [2, 0, 0.06, 40], "apara": [1, 1, 0.04, 45], "abre_guarda": [1, 1, 0.05, 40],
	"joga_bumerangue": [2, -5, 0.06, 25], "bumerangue": [3, -9, 0.04, 22], "bumerangue_bate": [2, -5, 0.06, 28], "pega_bumerangue": [1, -5, 0.05, 20],
	"joga_linha": [2, -4, 0.06, 25], "boia_cai": [2, -3, 0.06, 30], "belisca": [3, -3, 0.06, 30], "fisga": [1, 3, 0.03, 40], "peixe_sai": [2, 0, 0.05, 40],
	"sopro": [2, -5, 0.05, 24], "degrau": [3, -9, 0.10, 18],
	"estica": [1, -9, 0.06, 15], "solta_corda": [2, -3, 0.06, 35], "crava": [2, -2, 0.07, 35],
	"mordida": [1, 0, 0.10, 30], "rosna": [2, 1, 0.07, 40], "bufa": [2, 1, 0.07, 40], "ameaca": [2, -2, 0.06, 40], "ronca": [1, -3, 0.09, 30], "uivo": [1, -6, 0.08, 120], "lobo": [1, -4, 0.10, 40], "javali": [1, -1, 0.10, 40],
	"coelho": [1, -10, 0.12, 30], "cervo": [1, -3, 0.08, 40],
	"ogro": [2, -1, 0.08, 40], "resmunga": [2, -1, 0.06, 45], "ergue": [1, 2, 0.05, 45], "gira": [1, 2, 0.05, 45], "dispara": [1, 2, 0.05, 50], "urro": [1, 3, 0.05, 90],
	"porretada": [1, 3, 0.05, 60], "passo_ogro": [2, -3, 0.08, 40], "ronco": [1, -5, 0.05, 30],
	"goblin": [2, -1, 0.10, 40], "risada": [2, -3, 0.12, 40], "atica": [2, -1, 0.10, 40], "pavor": [1, 0, 0.08, 45],
	"aranha": [2, -2, 0.10, 40], "chia": [2, 0, 0.08, 40], "farfalha": [2, 1, 0.08, 35],
	"morcego": [2, -1, 0.10, 40], "guincha": [2, 0, 0.08, 45], "asas": [2, -9, 0.10, 16],
	"golem": [2, -1, 0.08, 45], "raspa": [2, 0, 0.06, 45], "ressona": [2, -7, 0.06, 14], "pedra_acorda": [1, 2, 0.04, 55],
	"sapo": [2, -1, 0.10, 40], "coaxa": [2, -1, 0.08, 60], "incha": [1, 2, 0.06, 45], "estala": [1, 1, 0.07, 35],
	"mola": [1, -3, 0.06, 30],
	"slime": [2, -1, 0.10, 40], "ploft": [2, -7, 0.12, 22], "borbulha": [2, -2, 0.08, 35], "gosma_aperta": [1, 1, 0.07, 40], "mimico": [2, 0, 0.08, 40], "mimico_abre": [1, 2, 0.05, 45], "mimico_fecha": [1, -1, 0.08, 35], "mimico_range": [1, -9, 0.12, 12], "raposa": [2, -3, 0.10, 45], "cabra": [2, -1, 0.08, 45], "berra": [2, -5, 0.10, 60], "cabra_raspa": [1, 1, 0.07, 40],
	"slime_rei": [2, 0, 0.08, 45], "slime_rei_ronca": [1, 0, 0.06, 50], "slime_rei_aperta": [1, 3, 0.05, 60], "slime_rei_urra": [1, 3, 0.04, 90], "slime_rei_cai": [1, 4, 0.05, 80], "trampolim": [1, 0, 0.05, 40],
	"cavaleiro": [2, 0, 0.06, 45], "cavaleiro_chama": [1, 1, 0.05, 55], "cavaleiro_ergue": [1, 1, 0.05, 50], "cavaleiro_ombro": [1, 2, 0.05, 50], "cavaleiro_rende": [1, 0, 0.0, 50],
	"pegar": [1, -9, 0.10, 20], "colocar": [1, -2, 0.08, 25], "comer": [1, -4, 0.08, 20], "ferido": [1, -4, 0.06, 20],
	"fabricar": [1, -4, 0.04, 20], "fio": [1, -4, 0.08, 25], "pa_encaixa": [1, 1, 0.06, 35], "sino": [1, -3, 0.03, 34], "objetivo": [1, -4, 0.0, 20], "raro": [1, -2, 0.0, 30], "dourado": [1, -3, 0.05, 32],
	"alavanca": [1, 0, 0.05, 35], "travessia": [1, -4, 0.0, 60], "arca": [1, -2, 0.03, 30], "trancada": [1, -2, 0.05, 30], "destranca": [1, -1, 0.03, 35], "porta_sobe": [1, 0, 0.04, 40], "porta_grande": [1, 2, 0.0, 70],
	"grade_desce": [1, 1, 0.04, 45], "grade_sobe": [1, -2, 0.04, 40], "sala_feita": [1, -3, 0.0, 30], "chave": [1, -2, 0.0, 30],
	"selo": [2, -1, 0.04, 30], "selo_cai": [1, 2, 0.0, 80], "olho_abre": [1, 3, 0.0, 60], "olho_fecha": [1, -2, 0.04, 40], "altar_chama": [1, 2, 0.0, 60],
	"vagonete": [1, 0, 0.05, 40], "batida_de_ferro": [1, 1, 0.05, 50], "acende_lanterna": [1, -2, 0.05, 30], "apaga_lanterna": [1, -3, 0.05, 30],
	"rei_ri": [1, 2, 0.04, 70], "rei_da_mina": [2, 0, 0.06, 45], "rei_apita": [1, 3, 0.03, 70], "pavio": [1, -4, 0.06, 35], "estouro": [1, 4, 0.05, 80],
	"dragao": [2, 1, 0.06, 70], "dragao_rosna": [1, 2, 0.05, 60], "dragao_puxa": [1, 3, 0.03, 60], "dragao_fogo": [1, 3, 0.04, 80], "dragao_ruge": [1, 5, 0.03, 120], "dragao_asas": [1, 3, 0.04, 70], "gelo_racha": [1, 2, 0.05, 60], "gelo_cai": [1, 4, 0.05, 90], "vento_chega": [1, 1, 0.05, 45],
	"aranha_rainha": [2, 1, 0.06, 65], "rainha_chia": [1, 4, 0.04, 90], "rainha_cospe": [1, 2, 0.05, 60], "rainha_cai": [1, 4, 0.04, 90], "rainha_passo": [1, -7, 0.10, 30], "rainha_morre": [1, 4, 0.0, 100], "teia_arrebenta": [1, 3, 0.05, 80], "teia_gruda": [1, 0, 0.08, 50],
}
const MATERIAL := {
	"arvore_outono": "madeira", "bordo": "madeira", "meia_dourada": "madeira", "meia_bordo": "madeira", "palmeira": "madeira", "cacto": "folha", "arbusto_seco": "folha", "pedra_vermelha": "pedra", "veio_turquesa": "metal", "pote": "pedra", "arvore_mata": "madeira", "pinheiro_neve": "madeira", "arvore_brejo": "madeira", "tronco": "madeira", "pedra_neve": "pedra",
	"meia_arvore": "madeira", "meia_mata": "madeira", "meia_pinheiro": "madeira", "meia_brejo": "madeira", "meia_arbusto": "folha",
	"arbusto": "folha", "arvore": "madeira", "cerca": "madeira", "oficina": "madeira", "fornalha": "pedra", "fornalha_eletrica": "pedra", "fogueira": "pedra", "canteiro": "terra",
	"roda_agua": "madeira", "poste": "madeira", "serraria": "madeira", "bau": "madeira", "cama": "madeira", "calha": "madeira",
	"mesa_pedreiro": "madeira", "fundacao": "pedra", "piso": "madeira", "piso_escada": "madeira", "parede": "madeira", "parede_porta": "madeira", "porta": "madeira", "parede_janela": "madeira", "telhado": "madeira",
	"quebrador": "madeira", "colocador": "madeira", "funil": "madeira", "composteira": "madeira", "triturador": "metal", "portal": "metal", "filtro": "metal", "moinho": "madeira", "quadro_forca": "metal", "gerador": "metal", "bomba": "metal", "esteira": "metal",
	"veio_cobre": "metal", "veio_estanho": "metal", "veio_ferro": "metal", "veio_carvao": "pedra",
	"tocha": "madeira", "escada_corda": "madeira", "lampiao": "metal", "pote_vagalume": "metal", "pote_borboleta": "metal", "cristal_luz": "metal",
	"trofeu_ogro": "madeira", "trofeu_rei_da_mina": "madeira", "trofeu_aranha_rainha": "madeira", "trofeu_dragao": "madeira", "trofeu_coelho": "madeira", "trofeu_cervo": "madeira",
	"trofeu_javali": "madeira", "trofeu_lobo": "madeira", "trofeu_goblin": "madeira", "trofeu_golem": "madeira", "trofeu_aranha": "madeira", "trofeu_sapo": "madeira",
	"trofeu_morcego": "madeira", "trofeu_slime_rei": "madeira", "trofeu_raposa": "madeira", "trofeu_cabra": "madeira", "trofeu_mimico": "madeira", "trofeu_slime": "madeira",
	"peixe_lua": "madeira", "peixe_dourado": "madeira", "peixe_pirarucu": "madeira", "peixe_lanterna": "madeira",
	"veio_cobre_pobre": "metal", "veio_cobre_rico": "metal", "veio_estanho_pobre": "metal", "veio_estanho_rico": "metal", "veio_ferro_pobre": "metal", "veio_ferro_rico": "metal",
	"coelho": "bicho", "cervo": "bicho", "javali": "bicho", "lobo": "bicho", "ogro": "bicho", "goblin": "bicho", "aranha": "bicho", "sapo": "bicho", "slime": "bicho", "mimico": "bicho", "raposa": "bicho", "cabra": "bicho", "slime_rei": "bicho", "cavaleiro": "bicho", "trampolim": "madeira", "morcego": "bicho", "golem": "pedra", "rei_da_mina": "bicho", "dragao": "bicho", "aranha_rainha": "bicho",
}
const PESADO := 0.78      # o tom do golpe em coisa que aguenta muito; a que cai em dois tem o tom normal
const MUITO := 12.0       # e quantos golpes é muito
const ESPERA := {"uivo": 25.0}  # segundos até poder tocar de novo
const VOZES := 14
const VOZES_SEM_LUGAR := 4
const MARGEM := 13        # até quantos metros a água se ouve
const MAR_DB := -2.0
const NOITE_DB := -13.0
const CAVERNA_DB := -7.0
const CANION_DB := -15.0  # em cima da mesa; lá embaixo, entre os paredões, o vento assobia mais
const NO_FUNDO_DB := -9.0
const OUTONO_DB := -17.0  # vento manso na copa e folha seca
const MUDO := -70.0

static var _vivo: Sons

var _vozes: Array[AudioStreamPlayer3D] = []
var _planas: Array[AudioStreamPlayer] = []  # sem lugar no mundo; tocam mesmo com o jogo pausado
var _vez := 0
var _vez_plana := 0
var _ouvido := AudioListener3D.new()
var _agua := laco("agua", MUDO, MARGEM * 2.0)
var _noite := AudioStreamPlayer.new()
var _caverna := AudioStreamPlayer.new()
var _canion := AudioStreamPlayer.new()
var _outono := AudioStreamPlayer.new()
var _fundo := 0.0  # metros de rocha acima de quem ouve
var _tem_agua := false
var _procura_em := 0.0
var _degrau := 0
var _passadas := 0
var _no_ar := 0.0  # segundos sem pisar
var _ultimo: Dictionary = {}

func _enter_tree() -> void:
	_vivo = self

func _exit_tree() -> void:
	if _vivo == self:
		_vivo = null

func _ready() -> void:
	for i in VOZES:
		_vozes.append(AudioStreamPlayer3D.new())
		_vozes[i].bus = &"Efeitos"
		add_child(_vozes[i])
	for i in VOZES_SEM_LUGAR:
		_planas.append(AudioStreamPlayer.new())
		_planas[i].bus = &"Efeitos"
		_planas[i].process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_planas[i])
	for par: Array in [[_noite, "noite"], [_caverna, "caverna"], [_canion, "canion"], [_outono, "outono"]]:
		par[0].stream = _continuo(par[1])
		par[0].bus = &"Efeitos"
		par[0].volume_db = MUDO
		add_child(par[0])
	add_child(_agua)
	add_child(_ouvido)
	_ouvido.make_current()
	Eventos.ferido.connect(func(_dano: float) -> void: tocar("ferido"))
	Eventos.item_fabricado.connect(func(_id: StringName) -> void:
		if Junto.conta.atendendo == null:  # o que o amigo fabrica soa pra ele
			tocar("fabricar"))
	Eventos.objetivo_concluido.connect(func(_id: String) -> void: tocar("objetivo"))
	Eventos.construido.connect(func(id: StringName, p: Vector3i) -> void:
		tocar("golpe_terra" if id == &"canteiro" else "colocar", Vector3(p) + Vector3.ONE * 0.5))

# INF = sem lugar: soa igual dos dois lados.
static func tocar(nome: String, onde := Vector3.INF, tom := 1.0) -> void:
	if _vivo != null:
		_vivo._tocar(nome, onde, tom)
	if Jogo.em_rede and Jogo.mando and onde != Vector3.INF:
		Junto.conta.som(nome, onde, tom)

# Quanto mais golpes a coisa aguenta, mais grave soa cada um. 0 = não se sabe.
static func peso(golpes: int) -> float:
	return remap(clampf(golpes, 2.0, MUITO), 2.0, MUITO, 1.0, PESADO)

# O golpe que deixa a coisa por um fio também estala: o ouvido avisa que o próximo leva.
static func estala(golpes: int, ja_foi: float) -> bool:
	return golpes >= 3 and ja_foi < 0.999 and ja_foi + 1.0 / golpes > 0.999

# tipo de objeto, bicho ou material
# golpes = quantos ela aguenta inteira; ja_foi = quanto já se tirou, de 0 a 1.
static func golpe(tipo: String, onde: Vector3, quebrou: bool, golpes := 0, ja_foi := 0.0) -> void:
	var material: String = MATERIAL.get(tipo, tipo)
	if material == "bicho":
		tocar("golpe_bicho", onde)
		tocar(tipo, onde)
	elif quebrou:
		tocar("quebra_" + ("pedra" if material == "metal" else material), onde)
	else:
		tocar("golpe_" + material, onde, peso(golpes))
		if estala(golpes, ja_foi) and material in ["pedra", "metal", "madeira"]:
			tocar("racha", onde)

# Som contínuo pra pendurar num nó. Cada um começa num ponto, senão duas fogueiras soam como uma.
static func laco(nome: String, volume: float, alcance: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _continuo(nome)
	p.bus = &"Efeitos"
	_volume(p, volume, alcance)
	p.ready.connect(func() -> void: p.play(randf() * p.stream.get_length()))
	return p

static func _continuo(nome: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://assets/sons/%s.ogg" % nome)
	s.loop = true
	return s

# max_db igual ao volume: colado no ouvido não passa do combinado.
static func _volume(p: AudioStreamPlayer3D, volume: float, alcance: float) -> void:
	p.volume_db = volume
	p.max_db = volume
	p.unit_size = alcance / 8.0
	p.max_distance = alcance

func _tocar(nome: String, onde: Vector3, peso_dele := 1.0) -> void:
	if ESPERA.has(nome) and Jogo.tempo - _ultimo.get(nome, -INF) < ESPERA[nome]:
		return
	_ultimo[nome] = Jogo.tempo
	var como: Array = LISTA[nome]
	var arquivo: AudioStream = load("res://assets/sons/%s_%d.wav" % [nome, randi_range(1, como[0])])
	var tom := randf_range(1.0 - como[2], 1.0 + como[2]) * peso_dele
	if onde == Vector3.INF:
		_vez_plana = (_vez_plana + 1) % VOZES_SEM_LUGAR
		var plana := _planas[_vez_plana]
		plana.stream = arquivo
		plana.volume_db = como[1]
		plana.pitch_scale = tom
		plana.play()
		return
	_vez = (_vez + 1) % VOZES
	var voz := _vozes[_vez]
	voz.stream = arquivo
	_volume(voz, como[1], como[3])
	voz.pitch_scale = tom
	voz.position = onde
	voz.play()

func _process(dt: float) -> void:
	var j := Jogo.jogador
	if j == null:
		return
	# quem ouve é o boneco, virado pra onde a câmera olha
	_ouvido.transform = Transform3D(Basis(Vector3.UP, j.camera_rig._yaw), j.corpo.position + Jogador.OLHOS)
	_pisar(j)
	_procura_em -= dt
	if _procura_em <= 0:
		_procura_em = 0.5
		_achar_agua(j.corpo.position)
		_fundo = Jogo.mundo.fundo(j.corpo.position + Vector3.UP)
	_agua.volume_db = move_toward(_agua.volume_db, MAR_DB if _tem_agua else MUDO, dt * 40.0)
	_agua.max_db = _agua.volume_db
	_continuar(_noite, NOITE_DB if Relogio.e_noite() and _fundo < 3.0 else MUDO, dt * (12.0 if _fundo < 3.0 else 40.0))
	var sopra := Ilhas.ar(j.corpo.position) == Terreno.Bioma.CANION and _fundo < 3.0
	_continuar(_canion, (NO_FUNDO_DB if j.corpo.position.y < Mundo.NIVEL_AGUA + 7.0 else CANION_DB) if sopra else MUDO, dt * 14.0)
	_continuar(_outono, OUTONO_DB if Ilhas.ar(j.corpo.position) == Terreno.Bioma.OUTONO and _fundo < 3.0 else MUDO, dt * 14.0)
	_continuar(_caverna, CAVERNA_DB if _fundo > 4.0 else MUDO, dt * 30.0)

func _continuar(p: AudioStreamPlayer, volume: float, passo: float) -> void:
	p.volume_db = move_toward(p.volume_db, volume, passo)
	if p.playing != (p.volume_db > MUDO):
		p.playing = not p.playing

# O pé encosta no chão quando a perna está mais aberta (ver Boneco.animar).
func _pisar(j: Jogador) -> void:
	if j.corpo.escada != null:
		var degrau := floori(j.corpo.position.y / PoseDeEscada.VAO)
		if degrau != _degrau:
			_degrau = degrau
			tocar("degrau", j.corpo.position + Vector3.UP)
		_no_ar = 0.0
		return
	if _no_ar > 0.25 and j.corpo.no_chao:
		_som_do_pe(j)  # caiu
	_no_ar = 0.0 if j.corpo.no_chao else _no_ar + get_process_delta_time()
	var passadas := floori(j.boneco._passo / PI - 0.5)
	if passadas == _passadas:
		return
	_passadas = passadas
	if j.corpo.no_chao:
		_som_do_pe(j)

static func _som_do_pe(j: Jogador) -> void:
	var pe := Vector3i((j.corpo.position + Vector3(0, 0.1, 0)).floor())
	var chao := "pedra" if Formas.de_obra(Jogo.mundo.bloco(pe)) or Jogo.mundo.bloco(pe + Vector3i.DOWN) in [Mundo.Bloco.PEDRA, Mundo.Bloco.TABUA, Mundo.Bloco.LISA, Mundo.Bloco.TRONCO, Mundo.Bloco.TIJOLO, Mundo.Bloco.BARRO, Mundo.Bloco.GELO, Mundo.Bloco.BRASA, Mundo.Bloco.QUEIMADA] or Jogo.mundo.ocupados.get(pe + Vector3i.DOWN) is Peca else "grama"
	if Jogo.mundo.bloco(pe + Vector3i.DOWN) == Mundo.Bloco.AREIA and Jogo.mundo.bloco(pe) == Mundo.Bloco.AR:
		chao = "areia"
	elif chao == "grama" and Jogo.mundo.bioma(j.corpo.position) == Terreno.Bioma.OUTONO:
		chao = "folha"
	tocar("passo_" + ("agua" if Jogo.mundo.bloco(pe) == Mundo.Bloco.AGUA else chao), j.corpo.position)

# O barulho da água vem do pedaço de rio, mar ou corrente mais perto. O rio não se ouve de dentro da terra; a corrente, sim.
func _achar_agua(de: Vector3) -> void:
	var c := Vector3i(floori(de.x), Mundo.NIVEL_AGUA, floori(de.z))
	var perto := INF
	var onde := Vector3.ZERO
	for x in range(-MARGEM, MARGEM + 1) if de.y > Mundo.NIVEL_AGUA - 3 else []:
		for z in range(-MARGEM, MARGEM + 1):
			var d := float(x * x + z * z)
			if d < perto and Jogo.mundo.bloco(c + Vector3i(x, 0, z)) == Mundo.Bloco.AGUA:
				perto = d
				onde = Vector3(c + Vector3i(x, 0, z)) + Vector3.ONE * 0.5
	for i: int in Jogo.mundo.corrente:
		var p := Vector3(Mundo.lugar(i)) + Vector3.ONE * 0.5
		if p.distance_squared_to(de) < perto:
			perto = p.distance_squared_to(de)
			onde = p
	_tem_agua = perto <= MARGEM * MARGEM
	if _tem_agua:
		_agua.position = onde if _agua.volume_db <= MUDO else _agua.position.lerp(onde, 0.5)
