extends Jogador
class_name Amigo
# Quem joga em outro aparelho, visto daqui. Não lê tecla nem tem câmera na cena: faz o que chegou pela rede, um pouco atrasado, pra andar liso entre dois pontos conhecidos.
# É Jogador porque a pose, o escudo, a mochila e os pedidos falam com um.

const ATRASO_MS := 150       # quanto atrás do outro aparelho ele se desenha: cobre um pacote perdido com a rede irregular
const GUARDA := 32           # pacotes
const RELOGIO := 0.02        # ms por pacote que o acerto dos relógios pode subir: dois aparelhos não contam o segundo igual
const PULO := 22.0           # m/s: andou mais que isto num quadro, a rede falhou
const ANDA_ATE := Vector2(12.0, 30.0)  # m/s, no plano e caindo: mais depressa que isto ninguém vai
const ATRASA_ATE := 1.0      # s sem notícia dele que ainda se dá de desconto
const LONGE := 6.0           # m: e daqui pra cima foi portal, desmaio ou barco, e aparece lá de uma vez
const ASSENTA := 8.0         # por segundo, quanto do tranco some
const QUEBRA_S := 0.35       # o golpe de quebrar, como em Jogador._agir

enum { ANDA = 1, CORRE = 2, NO_AR = 4, ESCUDO = 8, PLANA = 16, AGARRA = 32, DORME = 64, LAMPIAO = 128, ESCADA = 256, FOGO = 512, LENTO = 1024, VENENO = 2048 }

var id := 0
var verdadeira := false      # em quem hospeda: a mochila dele é a de verdade, e o que ele veste sai dela
var _com_fogo := false       # leva o fogo da geleira na segunda mão
var _pacotes: Array[Dictionary] = []
var _soube_em := 0           # quando chegou o último
var _acerto := 0.0           # o relógio daqui menos o de lá
var _alvo := Vector3.INF     # onde a rede diz que ele está
var _tranco := Vector3.ZERO  # e quanto ainda falta desmanchar da última falha
var _agora := {}             # o pacote que está valendo
var _quebras := -1
var _passadas_dele := 0

func _montar_tela() -> void:
	status.local = false
	add_child(rachadura)
	for no: Node in [contorno, sombra, fiacao, de_perto, esquerda]:
		no.queue_free()

# A câmera dele nunca entra na cena: só guarda pra onde ele olha, que a fauna, o que se larga e o barco perguntam.
func _notification(o: int) -> void:
	if o == NOTIFICATION_PREDELETE and is_instance_valid(camera_rig):
		camera_rig.free()

# O golpe chega nele no aparelho dele, e não neste boneco. Até a R15b, bicho nenhum o machuca.
func ferir(_dano: float) -> void:
	pass

func receber(_golpe_dele: Dictionary, _de_onde: Vector3) -> Escudo.Defesa:
	return Escudo.Defesa.PASSOU

func arrastar(_quanto: Vector3) -> bool:
	return false

func intocavel() -> bool:
	return true

func tirar_da_mao() -> bool:
	if inventario.slots[selecionado] == null:
		return false
	inventario.gastar(selecionado, 1)
	inventario.avisar()
	return true

# ---- o que vai pela rede

# De quem joga aqui, pra os outros. Cabe em pouco mais de cem bytes.
static func retratar(j: Jogador) -> Dictionary:
	var b := 0
	for par: Array in [[ANDA, j._dir != Vector3.ZERO], [CORRE, j._correndo], [NO_AR, not j.corpo.no_chao and j.barco == null], [ESCUDO, j.escudo.erguido], [PLANA, j.acessorios.planando()],
			[AGARRA, j.acessorios.agarrado()], [DORME, j.dormindo], [LAMPIAO, j.lampiao.aceso], [ESCADA, j.corpo.escada != null],
			[FOGO, j.status.males.tem(&"fogo")], [LENTO, j.status.males.tem(&"lento")], [VENENO, j.status.males.tem(&"veneno")]]:
		b |= par[0] if par[1] else 0
	var onde := j.leito.origin if j.dormindo else j.corpo.position
	var d := {"t": Time.get_ticks_msec(), "p": onde, "g": j.leito.basis.get_euler().y if j.dormindo else j.boneco.rotation.y, "b": b, "v": roundi(j.status.vida), "m": Vector2(j.camera_rig._yaw, j.camera_rig._pitch)}
	if j.barco != null and Jogo.barcos != null:
		d["barco"] = Jogo.barcos.lista.find(j.barco)
	d["q"] = j.quebras
	if j.acoes.rachado() > 0.0:
		d["racha"] = [j.acoes.rachando(), j.acoes.rachado()]
	if j.golpe.ativo():
		d["golpe"] = [j.golpe.numero, String(j.golpe.item), j.golpe.jeito, j.golpe.dura]
	if j.rolamento.ativo():
		d["rola"] = [j.rolamento.numero, j.rolamento.de_costas]
	if j.arco.mirando():
		d["arco"] = [j.arco.numero, j.arco.puxada, String(j.arco.flecha), j.arco.rumo()]
	if j.escudo.numero > 0:
		d["defesa"] = [j.escudo.numero, j.escudo.defesa]
	if b & LENTO:
		d["veio"] = String(j.status.males.veio)
	return d

# O que ele veste e segura: vai só quando muda.
static func vestido_de(j: Jogador) -> Dictionary:
	var veste := {}
	var tem := j.inventario.veste()
	for lugar: String in tem:
		veste[lugar] = String(tem[lugar])
	return {"mao": String(j.mao()), "segunda": String(j.segunda()), "casaco": j.vestido(), "veste": veste, "sel": j.selecionado}

# ---- o que chega

# Um pacote de lá. Torto ou atrasado, fica de fora.
func chegou(d: Dictionary, agora := Time.get_ticks_msec()) -> void:
	if not (d.get("t") is int and d.get("p") is Vector3 and d.get("g") is float and d.get("b") is int and d.get("v") is int and d.get("q") is int and d.get("m") is Vector2) \
			or not (d["p"] as Vector3).is_finite() or not is_finite(d["g"]) or not (d["m"] as Vector2).is_finite():
		return
	if not _pacotes.is_empty() and d["t"] <= _pacotes[-1]["t"]:
		return
	if _pacotes.is_empty():  # antes disto ele não está em lugar nenhum
		corpo.position = d["p"]
	_soube_em = agora
	var falta := float(agora - int(d["t"]))
	_acerto = falta if _pacotes.is_empty() else minf(falta, _acerto + RELOGIO)
	_pacotes.append(d)
	if _pacotes.size() > GUARDA:
		_pacotes.pop_front()

func vestir_como(d: Dictionary) -> void:
	if not (d.get("mao") is String and d.get("segunda") is String and d.get("casaco") is bool and d.get("veste") is Dictionary):
		return
	if verdadeira:  # da rede só vem o que ele escolheu; o resto quem sabe é a mochila
		_com_fogo = d["segunda"] == String(ChamaViva.ITEM)
		if d.get("sel") is int:
			selecionado = clampi(d["sel"], 0, Inventario.BARRA - 1)
		revestir()
		return
	inventario.slots.fill(null)
	inventario.slots[0] = _um(d["mao"])
	selecionado = 0
	inventario.slots[Inventario.SEGUNDA] = _um(d["segunda"])
	var veste := {}
	for lugar: Variant in d["veste"]:
		if lugar is String and d["veste"][lugar] is String and not Dados.item(StringName(d["veste"][lugar])).is_empty():
			veste[lugar] = StringName(d["veste"][lugar])
	if veste.has("cintura"):
		inventario.slots[Inventario.CINTURA] = _um(veste["cintura"])
	boneco.equipar(mao(), segunda())
	boneco.agasalhar(d["casaco"])
	boneco.vestir(veste)
	lampiao.acender(lampiao.aceso)

func segunda() -> StringName:
	return ChamaViva.ITEM if _com_fogo else inventario.no(Inventario.SEGUNDA)

# O último lugar que chegou, sem o atraso do desenho.
func onde_esta() -> Vector3:
	return _pacotes[-1]["p"] if not _pacotes.is_empty() else corpo.position

# Daqui do que se sabe dele, ele pode estar neste lugar agora? Conta o que se anda desde a última notícia, e um pouco mais.
func pode_estar(onde: Vector3, agora := Time.get_ticks_msec()) -> bool:
	var ha := clampf((agora - _soube_em) / 1000.0, 0.0, ATRASA_ATE) + ATRASO_MS / 1000.0
	var falta := onde - onde_esta()
	return Vector2(falta.x, falta.z).length() <= Pedidos.FOLGA + ANDA_ATE.x * ha and absf(falta.y) <= Pedidos.FOLGA + ANDA_ATE.y * ha

# O corpo veste o que a mochila de verdade diz.
func revestir() -> void:
	boneco.equipar(mao(), segunda())
	boneco.agasalhar(vestido())
	boneco.vestir(inventario.veste())
	lampiao.acender(lampiao.aceso)

static func _um(de_quem: String) -> Variant:
	return {"id": StringName(de_quem), "n": 1} if not Dados.item(StringName(de_quem)).is_empty() else null

# Onde ele está agora, no meio de dois pacotes: {p, g, d}. d = o pacote de trás, com o que ele fazia. {} = nada chegou ainda.
func lugar(agora: int) -> Dictionary:
	if _pacotes.is_empty():
		return {}
	var quando := agora - _acerto - ATRASO_MS
	for i in range(_pacotes.size() - 1, -1, -1):
		var a := _pacotes[i]
		if a["t"] > quando and i > 0:
			continue
		if i == _pacotes.size() - 1 or a["t"] > quando:  # nada mais novo: segura, não adivinha
			return {"p": a["p"], "g": a["g"], "d": a}
		var b := _pacotes[i + 1]
		if (a["p"] as Vector3).distance_to(b["p"]) > LONGE:
			return {"p": a["p"], "g": a["g"], "d": a}
		var u := clampf((quando - a["t"]) / float(b["t"] - a["t"]), 0.0, 1.0)
		return {"p": (a["p"] as Vector3).lerp(b["p"], u), "g": lerp_angle(a["g"], b["g"], u), "d": a}
	return {}

# ---- na tela

func _unhandled_input(_event: InputEvent) -> void:
	pass

func _physics_process(_dt: float) -> void:
	pass

func _process(dt: float) -> void:
	passar(dt, Time.get_ticks_msec())

func passar(dt: float, agora: int) -> void:
	var l := lugar(agora)
	visible = not l.is_empty()
	if not visible:
		return
	var onde := _alisar(l["p"], dt)
	_de = corpo.position
	corpo.position = onde
	_fazer(l["d"], dt)
	boneco.position = onde
	boneco.rotation.y = l["g"]
	corpo.mundo.sombrear(boneco, onde)
	boneco.deitado = dormindo
	if dormindo:
		boneco.transform = Transform3D(Basis(Vector3.UP, l["g"]), onde)
	var b: int = _agora["b"]
	boneco.na_escada = Vector2(onde.y, EscadaDeCorda.NA_PAREDE) if b & ESCADA else Vector2.INF
	boneco.animar(dt, b & ANDA != 0 and barco == null, b & CORRE != 0, _golpe, b & NO_AR != 0)
	lampiao.alumiar(_tocha, onde, l["g"])
	_rastro.passar(dt, boneco.ferramenta, golpe.riscando())
	_pisar()

# A rede falhou e ele teria dado um salto: sai de onde estava, e o que falta se desmancha depressa.
func _alisar(p: Vector3, dt: float) -> Vector3:
	if _alvo == Vector3.INF or _alvo.distance_to(p) > LONGE:
		_tranco = Vector3.ZERO
	elif _alvo.distance_to(p) > PULO * dt:
		_tranco += _alvo - p
	_alvo = p
	_tranco *= exp(-ASSENTA * dt)
	return p + _tranco

# O que ele fazia naquele pacote, posto nos mesmos objetos que a pose lê. Aqui nada tem efeito: é só o desenho.
func _fazer(d: Dictionary, dt: float) -> void:
	golpe.p = minf(1.0, golpe.p + dt / maxf(golpe.dura, 0.05))
	rolamento.p = minf(1.0, rolamento.p + dt / Rolamento.DURA)
	arco.solto += dt
	_golpe = maxf(0.0, _golpe - dt / QUEBRA_S)
	if d == _agora:
		return
	_agora = d
	var b: int = d["b"]
	camera_rig._yaw = d["m"].x
	camera_rig._pitch = d["m"].y
	status.vida = clampf(d["v"], 0.0, 100.0)
	corpo.no_chao = b & NO_AR == 0
	dormindo = b & DORME != 0
	leito.origin = d["p"]
	escudo.erguido = b & ESCUDO != 0
	acessorios._planando = b & PLANA != 0
	acessorios._agarrado = b & AGARRA != 0
	if lampiao.aceso != (b & LAMPIAO != 0):
		lampiao.acender(not lampiao.aceso)
	_por_males(b, d)
	if d["q"] != _quebras:
		_golpe = 1.0 if _quebras >= 0 else 0.0
		_quebras = d["q"]
	var g: Variant = d.get("golpe")
	if g is Array and g.size() == 4 and g[0] is int and g[1] is String and g[2] is int and g[3] is float and g[0] != golpe.numero and g[2] in Golpe.Jeito.values():
		golpe.numero = g[0]
		golpe.item = StringName(g[1])
		golpe.jeito = g[2]
		golpe.dura = clampf(g[3], 0.1, 3.0)
		golpe.p = 0.0
		Sons.tocar("vento", corpo.position + Vector3.UP)
	var r: Variant = d.get("rola")
	if r is Array and r.size() == 2 and r[0] is int and r[1] is bool and r[0] != rolamento.numero:
		rolamento.numero = r[0]
		rolamento.de_costas = r[1]
		rolamento.p = 0.0
	var a: Variant = d.get("arco")
	arco.puxada = 0.0
	if a is Array and a.size() == 4 and a[0] is int and a[1] is float and a[2] is String and a[3] is Vector3:
		arco.puxada = clampf(a[1], 0.0, 1.0)
		arco.flecha = StringName(a[2])
		arco._rumo = a[3]
		arco.solto = 0.0
		arco.numero = a[0]
	var e: Variant = d.get("defesa")
	if e is Array and e.size() == 2 and e[0] is int and e[1] is int and e[1] in Escudo.Defesa.values():
		escudo.defesa = e[1]
		escudo.numero = e[0]
	var f: Variant = d.get("racha")
	if f is Array and f.size() == 2 and f[0] is Vector3i and f[1] is float and Mundo.dentro(f[0]):
		rachadura.mostrar(corpo.mundo, f[0], f[1])
	else:
		rachadura.visible = false
	_no_barco(d.get("barco"))

func _por_males(b: int, d: Dictionary) -> void:
	for par: Array in [[FOGO, &"fogo"], [LENTO, &"lento"], [VENENO, &"veneno"]]:
		if b & int(par[0]) == 0:
			status.males.tirar(par[1])
		else:
			status.males.resta[par[1]] = Males.MALES[par[1]]["dura"]
	if d.get("veio") is String:
		status.males.veio = StringName(d["veio"])

func _no_barco(qual: Variant) -> void:
	var em: Barco = Jogo.barcos.lista[qual] if qual is int and Jogo.barcos != null and qual >= 0 and qual < Jogo.barcos.lista.size() else null
	if em != barco:
		if barco != null:
			boneco.corpo.transform = Transform3D.IDENTITY
		barco = em
		boneco.barco = em

# Como em Sons._pisar: o pé encosta no chão quando a perna está mais aberta.
func _pisar() -> void:
	var passadas := floori(boneco._passo / PI - 0.5)
	if passadas != _passadas_dele:
		_passadas_dele = passadas
		if corpo.no_chao and barco == null:
			Sons._som_do_pe(self)
