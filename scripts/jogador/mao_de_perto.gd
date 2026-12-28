extends Node3D
class_name MaoDePerto
# O braço direito e o que está na mão, na 1ª pessoa. Mora na câmera: x pro lado, y pra cima, -z pra frente.

const LUZ_QUENTE := Color("#ffd2a0")  # mais claras que a tocha e o lampião: a pele fica da mesma cor em toda luz
const LUZ_FRIA := Color("#dcdcf2")
const PERTO := 0.16    # encolhida e colada no olho: parece do mesmo tamanho e não entra na parede
const LENTE := 60.0   # campo de visão em que os lugares abaixo foram acertados
const LUGAR := Vector3(0.40, -0.30, -0.74)
const BRACO := Vector3(0.42, -0.62, 0.66)  # pra onde o antebraço vai, a partir da mão
const ONDE_O_PULSO := Vector3(.030, 0, .125)  # o osso do antebraço, na MaoViva
const CAMADA := 2     # a luz da tocha de verdade não pega aqui: colada na mão, ela estoura
const TROCA_S := 0.22
const POR_S := 0.24
const COMER_S := 0.75
# segura = altura do cabo que fica na mão; giro em graus. O cabo do modelo é +Y e a lâmina +X.
const JEITO := {
	"axe": {"segura": 0.17, "giro": Vector3(-16, 142, 10), "tam": 0.8},
	"pick": {"segura": 0.17, "giro": Vector3(-16, 142, 8), "tam": 0.8},
	"hoe": {"segura": 0.24, "giro": Vector3(-18, 142, 10), "tam": 0.74},
	"spear": {"segura": 0.14, "giro": Vector3(-64, 0, 14), "tam": 0.6},
	"sword": {"segura": 0.15, "giro": Vector3(-24, 150, 14), "tam": 0.72},
	"bow": {"segura": Corda.MEIO, "giro": Vector3(0, 78, -24), "tam": 0.56},
	"rod": {"segura": 0.16, "giro": Vector3(-34, 90, 7), "tam": 0.74},
	"boomerang": {"segura": 0.12, "giro": Vector3(-20, 150, 12), "tam": 0.8},
	"shield": {"segura": 0.32, "giro": Vector3(-8, 205, 0), "tam": 0.78},
	"tocha": {"segura": 0.24, "giro": Vector3(-14, 20, 8), "tam": 0.62},
	"fogo_de_dragao": {"segura": 0.24, "giro": Vector3(-14, 20, 8), "tam": 0.6},
	"lampiao": {"segura": 0.5, "giro": Vector3(0, 25, 0), "tam": 0.54, "sobe": 0.22},
}
const ERGUIDO := Vector3(0.36, -0.25, -0.72)  # o escudo
const NO_TIRO := Vector3(0.23, -0.17, -1.1)  # o arco, puxando: do lado da cruz, com a flecha embaixo dela
const ARCO_DEITA := -0.28  # rad: o arco um pouco deitado. O resto do giro é o que põe a flecha apontando pra onde se olha
const VAI_COM_O_DEDO := 0.5  # do tanto que a mira sai do meio da tela, no modo touch: o arco anda isto, e a flecha gira o resto
const NO_PUNHO := 0.05  # a flecha passa por cima do punho do arco, e não por dentro
const NO_RABO := Vector3(0.028, -0.07, 0.042)  # a mão pega a corda por baixo: a flecha fica à vista
const DE_BAIXO := [Vector3(0.1, -0.9, 0.12), Vector3(-0.2, -0.75, 0.35)]  # pra onde vai o antebraço do arco, e o da corda: nenhum passa em cima da flecha
const PALMA := 0.075     # meia palma: o que é mais largo que ela se segura pela beirada
const NA_PALMA := 0.27  # a maior medida do que não tem cabo
const MOSTRA := 0.45     # rad: o prato vira pra quem come, senão só se vê a cumbuca

static var _raios: Dictionary = {}  # item -> _grosso

var _raiz := Node3D.new()
var _braco := Node3D.new()  # a mão e o braço
var _pulso := Node3D.new()  # o que ela segura gira mais que o braço
var _luz := OmniLight3D.new()
var _na_leve := 0.55 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0  # na pintura do celular a mesma luz clareia mais
var _item := MeshInstance3D.new()
var _olha_em := 0.0
var _perto_do_fogo := 0.0  # 0 a 1, a luz (fogo, cristal, cogumelo) que clareia a mão sem ela segurar uma
var _clareou := 0.0
var _mao := MaoViva.new(CAMADA)
var _chapa := MeshInstance3D.new()  # a braçadeira da armadura
var _sobe_parede := 0.0
var _asas: Array[Node3D] = []       # a capa aberta, nos cantos de cima da vista
var _plana := 0.0
var _com_casaco := false
var mao_vazia := false  # o bumerangue está no ar
var _id: StringName = &""
var _quer: StringName = &""
var _tipo := ""
var _da_luz := false
var _sobe := 0.0
var _troca := 0.0  # 1 = acabou de trocar; 0 = no lugar. Os outros também acabam em 0
var _pondo := 0.0
var _comendo := 0.0
var _passo := 0.0
var _anda := 0.0
var _relogio := 0.0
var _olhar := Vector2.ZERO
var _atraso := Vector2.ZERO
var na_cintura := false  # o lampião da cintura é quem alumia a mão
var embaixo := 0.0     # rolando: 1 = a mão some pra baixo
var luta: Golpe        # o de luta; null na segunda mão
var _pose := PoseDeLuta.new(PoseDeLuta.PERTO)
var _rastro := Rastro.new(CAMADA)
var defesa: PoseDeEscudo  # a do boneco, na mão do escudo
var _em_pe := Quaternion()  # como o item fica no pulso parado
var _deitado := Basis.looking_at(-BRACO).scaled(Vector3.ONE * 0.82)  # o antebraço, na câmera
var _torce := Quaternion.IDENTITY  # quanto a mão vira pra acompanhar o cabo deste item
var _grosso := 0.0       # o raio dele onde se segura; 0 = não tem cabo
var _pegou := false      # acabou de trocar: a mão já sobe em volta do item, com os dedos abertos
var tiro: PoseDeArco     # a do boneco
var do_arco: MaoDePerto  # só na segunda mão: a que segura o arco, com a corda que esta puxa
var _corda := Corda.new(CAMADA)
var vara: PoseDePesca    # a do boneco
var males := MalesNoCorpo.new()  # os mesmos do boneco, no antebraço
var na_beira := MalesNoCorpo.new()  # e na beira da tela: no celular os botões tapam o braço

func _init() -> void:
	add_child(_raiz)
	_raiz.add_child(_braco)
	_raiz.add_child(_rastro)
	_braco.add_child(_pulso)
	_mao.basis = _deitado
	_braco.add_child(_mao)
	_chapa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chapa.layers = CAMADA
	_chapa.transform = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), Vector3(.02, 0, .37) - ONDE_O_PULSO)  # o antebraço do boneco, deitado
	_mao.ante.add_child(_chapa)
	males.onde = MalesNoCorpo.Onde.BRACO
	na_beira.onde = MalesNoCorpo.Onde.BEIRA
	na_beira.scale = Vector3.ONE * PERTO
	add_child(na_beira)
	_mao.ante.add_child(males)
	_item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_item.layers = CAMADA
	_pulso.add_child(_item)
	_pulso.add_child(_corda)
	_luz.light_cull_mask = CAMADA
	_luz.position = Vector3(-0.08, 0.16, 0.02)
	_luz.omni_range = 1.5
	_luz.visible = false
	add_child(_luz)
	agasalhar(false)

func agasalhar(sim: bool) -> void:
	_com_casaco = sim
	var quais: Array[String] = ["manga"]
	if sim:
		quais.assign(["casaco"] if _chapa.mesh != null else ["casaco", "gola"])  # a gola some embaixo da braçadeira
	_mao.mangas(quais)

# A armadura (&"" = nenhuma): daqui só se vê a braçadeira.
func vestir(armadura: StringName) -> void:
	_chapa.mesh = Vestuario.pecas(armadura)["ante_d"]["malha"] if Dados.item(armadura).has("defende") else null
	agasalhar(_com_casaco)

# O acessório da mão: &"" = nenhum.
func calcar(id: StringName) -> void:
	_mao.calcar(id)

# Subindo parede: uma mão de cada vez vai buscar mais alto, e larga o que segurava.
func escalar(dt: float, sim: bool, fase: float) -> void:
	_sobe_parede = move_toward(_sobe_parede, float(sim), dt * 7.0)
	if _sobe_parede <= 0.0:
		return
	var q := smoothstep(0.0, 1.0, _sobe_parede)
	var s := sin(fase * PI + (0.0 if do_arco == null else PI))
	_braco.position = _braco.position.lerp(Vector3(0.24, -0.02 + s * 0.17, -0.72 - s * 0.05), q)
	_braco.quaternion = _braco.quaternion.slerp(Quaternion(BRACO.normalized(), Vector3(0.18, -1.0, 0.42).normalized()), q)
	_item.visible = _item.visible and q < 0.5

# Planando, a asa aparece nos cantos de cima, e treme no vento. A segunda mão não mostra: basta uma.
func planar(dt: float, sim: bool) -> void:
	_plana = move_toward(_plana, float(sim), dt * 5.0)
	if _plana > 0.0 and _asas.is_empty():
		var pecas := Modelos.partes("enfeite_capa_de_morcego")
		for lado: String in ["_e", "_d"]:
			var asa := Node3D.new()
			for nome: String in ["asa", "ponta"]:
				var m := MeshInstance3D.new()
				m.mesh = pecas[nome + lado]["malha"]
				m.position = pecas[nome + lado]["pivo"] - pecas["asa" + lado]["pivo"]
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.layers = CAMADA
				asa.add_child(m)
			_raiz.add_child(asa)
			_asas.append(asa)
	var q := smoothstep(0.0, 1.0, _plana)
	for i in _asas.size():
		var fora := 1.0 if i == 0 else -1.0
		_asas[i].visible = _plana > 0.0
		_asas[i].position = Vector3(fora * 0.24, 0.98 - 0.32 * q, -0.62)
		_asas[i].rotation = Vector3(0.75, fora * 0.25, fora * (-0.12 + sin(_relogio * 9.0) * 0.03))

# Só troca quando o gesto acaba: a última comida ainda vai até a boca.
func equipar(id: StringName) -> void:
	_quer = id

func pintar(brasa: Brasa) -> void:
	brasa.pintar(_item)

func por() -> void:
	if _comendo <= 0:
		_pondo = 1.0

func comer() -> void:
	_comendo = 1.0

func _trocar() -> void:
	_id = _quer
	_troca = 1.0
	_pegou = true
	_grosso = 0.0
	_mao.desvio = Vector3.ZERO
	var dados := Dados.item(_id)
	_tipo = dados.get("tool", "")
	_da_luz = dados.has("light")
	if _da_luz:
		_tipo = String(_id)
	_item.mesh = Modelos.item(_id) if _id != &"" else null
	var jeito: Dictionary = JEITO.get("lampiao" if _id in Lampiao.DA_CINTURA else _tipo, {})
	_sobe = jeito.get("sobe", 0.0)
	if _item.mesh == null:
		return
	if jeito.is_empty():
		var caixa := _item.mesh.get_aabb()
		var base := (Basis(Vector3.RIGHT, MOSTRA if Pratos.e_prato(_id) else 0.0) * Basis(Vector3.UP, 0.6)).scaled(Vector3.ONE * NA_PALMA / caixa.get_longest_axis_size())
		var meio := caixa.get_center()
		_item.transform = Transform3D(base, Vector3(-0.03, 0.06, -0.05) - base * Vector3(meio.x, caixa.position.y, meio.z))
		var em_volta: Vector3 = (_item.transform * caixa).size
		var sobra := minf(em_volta.x, em_volta.z) / 2.0 - PALMA
		if sobra > 0.0:  # peça larga: pelo meio, ela esconderia a mão; pega na beirada de cá
			_mao.desvio = _deitado.inverse() * Vector3(0.85, 0.0, 0.75) * sobra
		return
	var giro: Vector3 = jeito["giro"] * PI / 180.0
	var pose := (Basis(Vector3.BACK, giro.z) * Basis(Vector3.RIGHT, giro.x) * Basis(Vector3.UP, giro.y)).scaled(Vector3.ONE * jeito["tam"])
	if not _raios.has(_id):
		_raios[_id] = _raio_do_cabo(_item.mesh, PoseDeEscudo.PEGA.get(_id, jeito["segura"])) * jeito["tam"] / 0.82
	_grosso = _raios[_id]
	_torce = Quaternion(MaoViva.CABO.normalized(), (_deitado.orthonormalized().inverse() * pose.y).normalized())
	_item.transform = Transform3D(pose, -(pose * Vector3(0, PoseDeEscudo.PEGA.get(_id, jeito["segura"]), 0)))
	_em_pe = Quaternion(pose.orthonormalized())

# golpe: 1 no começo, 0 quando terminou. olhar: giro e inclinação da câmera.
func animar(dt: float, andando: bool, correndo: bool, golpe: float, olhar: Vector2, lente: float) -> void:
	_pondo = maxf(0.0, _pondo - dt / POR_S)
	_comendo = maxf(0.0, _comendo - dt / COMER_S)
	if is_visible_in_tree():
		males.passar(dt, {"ante": _mao.ante})
		var tela := get_viewport().get_visible_rect().size
		na_beira.meia_tela = Vector2(tela.x / tela.y, 1.0) * tan(deg_to_rad(lente) / 2.0)
		na_beira.passar(dt, {})
	_troca = maxf(0.0, _troca - dt / TROCA_S)
	if _quer != _id and _comendo <= 0 and _pondo <= 0:
		_trocar()
	_luz.visible = _da_luz or na_cintura
	if not _luz.visible:
		_do_fogo_de_perto(dt)
	else:
		var fria := _tipo == "lampiao" or not _da_luz
		_luz.light_color = LUZ_FRIA if fria else LUZ_QUENTE
		_luz.light_energy = (0.3 if fria else 0.45) * _na_leve
	var abre := tan(deg_to_rad(lente) / 2.0) / tan(deg_to_rad(LENTE) / 2.0)
	_raiz.scale = Vector3(PERTO * abre, PERTO * abre, PERTO)
	_relogio += dt
	_passo += dt * (13.0 if correndo else 9.0) * float(andando)
	_anda = lerpf(_anda, (1.7 if correndo else 1.0) if andando else 0.0, minf(1.0, dt * 9.0))
	var virou := Vector2(wrapf(olhar.x - _olhar.x, -PI, PI), olhar.y - _olhar.y)
	_olhar = olhar
	_atraso = ((_atraso + virou) * exp(-11.0 * dt)).limit_length(0.3)
	_raiz.rotation = Vector3(-_atraso.y, -_atraso.x, 0) * 0.35
	var lugar := LUGAR + Vector3(0, _sobe, 0)
	lugar += Vector3(sin(_passo) * 0.018, -absf(cos(_passo)) * 0.022, 0) * _anda
	lugar.y += sin(_relogio * 1.8) * 0.004 - _troca * _troca * 0.45
	lugar += Vector3(0.1, -0.5, 0.12) * embaixo
	_braco.position = lugar
	_braco.rotation = Vector3.ZERO
	_pulso.rotation = Vector3.ZERO
	_bater(1.0 - golpe)
	var poe := sin(_pondo * PI)
	_braco.position += Vector3(-0.1, 0.05, -0.16) * poe
	_pulso.rotation.x -= poe * 0.4
	if _comendo > 0:
		var leva := smoothstep(0.0, 0.25, _comendo) * smoothstep(0.0, 0.25, 1.0 - _comendo)
		_braco.position = _braco.position.lerp(Vector3(0.06, -0.24 + sin(_comendo * 34.0) * 0.022, -0.5), leva)
		_pulso.rotation.x += leva * 0.3

	if _tipo == "shield" and defesa != null:
		_defender()
	_item.visible = not mao_vazia
	_corda.visible = false
	if tiro != null and tiro.peso > 0:
		_atirar(tiro.quanto())
	if vara != null and _tipo == "rod":
		vara.de_perto(self)
	_pose.passar(dt, luta)
	if _pose.peso > 0:
		_lutar(smoothstep(0.0, 1.0, _pose.peso))
	_rastro.passar(dt, _item, luta != null and luta.riscando())
	_fechar(dt)

# No escuro, com as mãos sem luz: a tocha da parede está atrás do que se segura, e sem isto a mão e a ferramenta viram um vulto preto.
func _do_fogo_de_perto(dt: float) -> void:
	_olha_em -= dt
	if _olha_em <= 0.0 and is_inside_tree():
		_olha_em = 0.2
		_perto_do_fogo = 0.0
		if Jogo.mundo != null and (Relogio.e_noite() or Jogo.mundo.camada(global_position) == Mundo.SEM_SOL):
			for luz: OmniLight3D in get_tree().get_nodes_in_group("clareia"):
				var chega := Fogo.clareia(luz, global_position)
				if chega > _perto_do_fogo:
					_perto_do_fogo = chega
					_luz.light_color = LUZ_FRIA if luz.light_color.b > luz.light_color.r else LUZ_QUENTE
	_clareou = move_toward(_clareou, _perto_do_fogo, dt * 2.0)
	_luz.visible = _clareou > 0.02
	_luz.light_energy = 0.32 * _clareou * _na_leve

# A mão se fecha no que segura, e vira com ele.
func _fechar(dt: float) -> void:
	var com_cabo := _grosso > 0.0
	var pose := "solta" if _id == &"" else ("fechada" if com_cabo else ("aberta" if _mao.desvio == Vector3.ZERO else "beirada"))
	if mao_vazia:
		pose = "aberta"
	elif com_cabo and _troca > 0.5:  # vindo de baixo, ainda abrindo a mão
		pose = "abre"
	if _sobe_parede > 0.0:
		pose = "parede"
	elif do_arco != null and tiro != null and tiro.peso > 0.3:
		pose = "puxa"
	elif luta != null and luta.ativo() and luta.jeito == Golpe.Jeito.SOCO:
		pose = "soco"
	var vira := Quaternion.IDENTITY
	if pose in ["fechada", "abre"]:
		var deitado := _deitado.orthonormalized().get_rotation_quaternion()
		vira = deitado.inverse() * _pulso.quaternion * deitado * _torce
	if _pegou and _id != &"":
		_mao.saltar(pose, vira)
	_pegou = false
	_mao.passar(dt, pose, vira, _grosso)

# Meia grossura do modelo, um palmo em volta de onde a mão pega.
static func _raio_do_cabo(malha: Mesh, altura: float) -> float:
	var soma := 0.0
	var n := 0
	for p in malha.get_faces():
		if absf(p.y - altura) < 0.09:
			soma += Vector2(p.x, p.z).length()
			n += 1
	return clampf(soma / n, 0.01, 0.06) if n > 0 else 0.03

# Sobe pro lado da mira, sem tapar. A pancada traz ele pra perto; aberto, cai pro canto. (Na segunda mão, x é pra esquerda.)
func _defender() -> void:
	var quanto := smoothstep(0.0, 1.0, defesa.sobe)
	_braco.position += Vector3(0.06, -0.14, 0) * (1.0 - quanto)
	_braco.position = _braco.position.lerp(ERGUIDO, quanto) + Vector3(0, 0.03, -0.16) * defesa.balanco()
	_pulso.rotation += Vector3(0.1, -0.42, 0.0) * quanto + Vector3(-0.3, 0, 0) * defesa.balanco()
	_braco.position += Vector3(0.3, -0.12, 0.1) * defesa.abre
	_pulso.rotation += Vector3(-0.5, 0.6, -0.7) * defesa.abre

# A direita leva o arco pro lado da cruz; a esquerda larga o que segurava e vai na corda.
func _atirar(quanto: float) -> void:
	if do_arco != null:
		var na_corda := do_arco.no_da_corda()
		_item.visible = quanto < 0.3
		_braco.position = _braco.position.lerp(Vector3(-na_corda.x, na_corda.y, na_corda.z), quanto)
		_braco.quaternion = _braco.quaternion.slerp(Quaternion(BRACO.normalized(), DE_BAIXO[1].normalized()), quanto)
	elif _tipo == "bow":
		var tranco := sin(tiro.solta * PI) * float(tiro.flecha == &"")
		var pra := tiro.na_lente
		var vira := Quaternion(Vector3.FORWARD, Vector3(minf(pra.x, 0.0), pra.y, pra.z).normalized())  # pra direita ele fica: iria pra frente do alvo
		_braco.position = _braco.position.lerp(Quaternion.IDENTITY.slerp(vira, VAI_COM_O_DEDO) * NO_TIRO + Vector3(0, 0.02, 0.06) * tranco, quanto)
		var giro := Basis(Vector3.BACK, ARCO_DEITA) * Basis(Vector3.UP, PI / 2.0)
		giro = Basis(Quaternion(giro * Corda.rumo(tiro.puxada if tiro.flecha != &"" else tiro.puxou), tiro.na_lente)) * giro
		var braco := Quaternion(BRACO.normalized(), DE_BAIXO[0].normalized())
		_braco.quaternion = _braco.quaternion.slerp(braco, quanto)
		_pulso.quaternion = _pulso.quaternion.slerp(braco.inverse() * Quaternion(giro) * _em_pe.inverse(), quanto)
		_item.visible = false
		_corda.transform = _item.transform
		_corda.position += (_braco.quaternion * _pulso.quaternion).inverse() * Vector3.UP * NO_PUNHO
		_corda.mostrar(tiro.puxada, tiro.flecha, tiro.qual)

# Onde a flecha no ar tem que aparecer pra sair do arco, e não do meio da tela: na linha do olho com a ponta que estava na mão, a `longe` m dele.
func de_onde_sai(longe: float) -> Vector3:
	var olho := global_position
	return olho + (_corda.ponta() - olho).normalized() * longe

# Onde a mão da corda está, no espaço da câmera.
func no_da_corda() -> Vector3:
	return _braco.transform * _pulso.transform * _corda.transform * Corda.no(tiro.puxou) + NO_RABO

# O antebraço sai sempre do mesmo cotovelo, fora da tela; a lâmina vai aonde o golpe manda.
func _lutar(quanto: float) -> void:
	_braco.position = _braco.position.lerp(_pose.lugares[0], quanto)
	var pro_cotovelo := LUGAR + BRACO - _braco.position
	_braco.quaternion = _braco.quaternion.slerp(Quaternion(BRACO.normalized(), pro_cotovelo.normalized()), quanto)
	if luta.jeito != Golpe.Jeito.SOCO:
		_pulso.quaternion = _pulso.quaternion.slerp(_braco.quaternion.inverse() * _pose.lamina * _em_pe.inverse(), quanto)

# p vai de 0 a 1. Desce depressa e volta devagar.
func _bater(p: float) -> void:
	var bate := sin(sqrt(p) * PI)
	var arma := sin(sqrt(p) * TAU)
	match _tipo:
		"spear":
			_mover(bate, Vector3(-0.2 * bate, 0.08 * bate, -0.4 * bate), Vector3(0.05, 0.12, 0), Vector3(-0.2, 0, 0))
		"axe":
			_mover(bate, Vector3(-0.3 * bate, 0.12 * arma, -0.1 * bate), Vector3(-0.12, 0.25, 0.1), Vector3(-0.75, 0, 0.8))
		"pick", "hoe":
			_mover(bate, Vector3(-0.24 * bate, 0.18 * arma, -0.12 * bate), Vector3(-0.2, 0.15, 0.05), Vector3(-1.2, 0, 0.3))
		_:
			_mover(bate, Vector3(-0.26 * bate, 0.12 * arma, -0.24 * bate), Vector3(-0.2, 0.3, 0.1), Vector3(-0.3, 0, 0.1))

func _mover(quanto: float, anda: Vector3, gira_braco: Vector3, gira_pulso: Vector3) -> void:
	_braco.position += anda
	_braco.rotation += gira_braco * quanto
	_pulso.rotation += gira_pulso * quanto
