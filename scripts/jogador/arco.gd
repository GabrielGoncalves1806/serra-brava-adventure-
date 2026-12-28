extends RefCounted
class_name Arco
# Segura pra puxar, solta pra atirar. Quem voa é o Flechas; aqui se decide quando sai, com que força e pra que lado.

const PUXA_S := 1.0      # até a força toda
const MINIMO := 0.2      # soltou antes disto: a flecha fica
const ENTRE_S := 0.4    # depois de atirar, até poder puxar de novo
const LENTO := 0.45      # da velocidade de andar
const LONGE := 60.0      # m até onde a mira procura no que aponta
const AJUDA_DEDO := 5.0  # graus que a flecha entorta sozinha, no máximo; no mouse, nada
const AJUDA_CONTROLE := 4.0
const PROCURA := 1.6     # o bicho vale até tantas vezes a ajuda de distância da mira
const SEGUE_S := 0.35    # depois do tiro, o corpo ainda olha pra lá

var puxada := 0.0        # 0 a 1
var flecha: StringName = &""  # a que está na corda
var numero := 0          # muda a cada tiro
var solto := INF         # s desde o último
var _rumo := Vector3.FORWARD  # pra onde está apontando, ou apontou
var _travado := false    # largou a puxada: só puxa de novo quem soltar o botão
var _espera := 0.0
var _raio := {}          # a mira do último passo: no toque, quando o dedo solta, ela já voltou pro meio
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

static func e_arco(id: StringName) -> bool:
	return Dados.item(id).get("tool", "") == "bow"

# O que está na mão.
func qual() -> StringName:
	return _quem.mao() if _quem != null and e_arco(_quem.mao()) else &"arco"

func puxando() -> bool:
	return puxada > 0.0

# Está mirando ou acabou de atirar: o corpo fica virado pra lá.
func mirando() -> bool:
	return puxando() or solto < SEGUE_S

func rumo() -> Vector3:
	return _rumo

# A que vai: a primeira da mochila, na ordem dos lugares. &"" = não tem.
func proxima() -> StringName:
	for s: Variant in _quem.inventario.slots:
		if s != null and Dados.item(s["id"]).has("flecha"):
			return s["id"]
	return &""

func quantas() -> int:
	var n := 0
	for s: Variant in _quem.inventario.slots:
		n += int(s["n"]) if s != null and Dados.item(s["id"]).has("flecha") else 0
	return n

# Larga a puxada, sem gastar a flecha.
func parar() -> void:
	puxada = 0.0
	flecha = &""
	_travado = true

# Levou uma pancada: a flecha escapa da corda, e a puxada começa de novo.
func abalar() -> void:
	puxada = 0.0
	_espera = maxf(_espera, ENTRE_S)

# Um passo, com a mira já no lugar.
func passo(dt: float) -> void:
	solto += dt
	_espera = maxf(0.0, _espera - dt)
	var aperta := Input.is_action_pressed("quebrar")
	if not e_arco(_quem.mao()):
		if puxando():
			parar()
		_travado = aperta
		return
	if _quem.rolamento.ativo() or _quem.escudo.erguido or Input.is_action_pressed("colocar") or Input.is_action_pressed("defender"):
		parar()
		return
	if not aperta:
		if puxada >= MINIMO:
			_soltar()
		puxada = 0.0
		_travado = false
	elif puxando():
		puxada = minf(1.0, puxada + dt / (PUXA_S * _quem.acessorios.puxada()))
	elif not _travado and _espera <= 0:
		flecha = proxima()
		if flecha == &"":
			_travado = true
			Eventos.aviso.emit("Sem flecha: faça na mochila")
			return
		puxada = minf(1.0, dt / (PUXA_S * _quem.acessorios.puxada()))
		Sons.tocar("estica", _quem.corpo.position + Vector3.UP)
	if puxando():
		_raio = _quem.raio.duplicate()
		_rumo = pra_onde(_saida(_raio["dir"]), puxada)

func _soltar() -> void:
	var de := _saida(_raio["dir"])
	var pra := pra_onde(de, puxada, true)
	var problema := Pedidos.aplicar({"tipo": &"atirar", "item": _quem.mao(), "quem": _quem, "flecha": flecha, "de": de, "dir": pra, "forca": puxada}, _aplicar)
	if problema != "":
		Eventos.aviso.emit(problema)
		return
	_rumo = pra
	numero += 1
	Sons.tocar("solta_corda", _quem.corpo.position + Vector3.UP)
	solto = 0.0
	_espera = ENTRE_S
	_quem.golpe.tranco = maxf(_quem.golpe.tranco, 0.5 * puxada)

func _aplicar(pedido: Dictionary) -> String:
	if not _quem.inventario.remover(pedido["flecha"], 1):
		return "Sem flecha: faça na mochila"
	var f := Jogo.flechas.atirar(_quem, pedido["flecha"], pedido["de"], pedido["dir"], pedido["forca"])
	if _quem.camera_rig.modo == CameraRig.Modo.PRIMEIRA:
		f.do_arco = _quem.de_perto.de_onde_sai(_quem.camera_rig.position.distance_to(f.position)) - f.position
		f.apontar()
	return ""

# Pra onde se mira, visto da lente: o meio da tela ou, no modo touch, o dedo.
func na_lente() -> Vector3:
	if not Toque.direto() or _raio.is_empty():
		return Vector3.FORWARD
	return (_quem.camera_rig.camera.global_basis.inverse() * (_raio["dir"] as Vector3)).normalized()

# Um palmo na frente do olho, a não ser que tenha parede ali.
func _saida(dir: Vector3) -> Vector3:
	var olho := _quem.corpo.position + Jogador.OLHOS + Vector3.DOWN * 0.12
	return olho + dir * 0.6 if _quem._mira.raio(olho, dir, 0.8).is_empty() else olho

# Pra que lado a flecha sai: reta pro que está na mira. No dedo e no controle, entorta uns graus pra ajudar.
# soltando = pela conta fina, a mesma da flecha: uma vez por tiro. Enquanto se puxa é só a pose, e a caixa basta.
func pra_onde(de: Vector3, forca: float, soltando := false) -> Vector3:
	var origem: Vector3 = _raio["origem"]
	var dir: Vector3 = (_raio["dir"] as Vector3).normalized()
	var ponto := _apontado(origem, dir, soltando)
	var reta := (ponto - de).normalized() if (ponto - de).dot(dir) > 1.0 else dir
	var ajuda := deg_to_rad(ajuda_de_agora())
	if ajuda > 0.0:
		var bicho := _perto_da_mira(origem, dir, ajuda * PROCURA)
		if bicho != null:
			ponto = _onde_vai_estar(bicho, de, forca)
	else:
		return reta
	var certa := Flechas.mirar(de, ponto, maxf(forca, MINIMO))
	var torta := reta.angle_to(certa)
	return certa if torta <= ajuda else reta.slerp(certa, ajuda / torta).normalized()

# Com o arco na mão, onde se aponta agora tem bicho, ou quase? No modo touch, é o que faz o dedo puxar sem esperar.
func tem_bicho_na_mira() -> bool:
	if not e_arco(_quem.mao()):
		return false
	var agora := _quem.camera_rig.raio_mira()
	return _perto_da_mira(agora["origem"], agora["dir"], deg_to_rad(AJUDA_DEDO * PROCURA)) != null

static func ajuda_de_agora() -> float:
	return AJUDA_DEDO if Toque.usando else AJUDA_CONTROLE if Controle.usando else 0.0

# A primeira coisa no caminho da mira, bicho ou não; ou bem longe.
func _apontado(origem: Vector3, dir: Vector3, no_desenho := true) -> Vector3:
	var alvo := _quem._mira.raio(origem, dir, LONGE, no_desenho)
	var longe := Flechas._ponto(alvo, origem, dir) if not alvo.is_empty() else LONGE
	var visto := Jogo.fauna.no_raio(origem, dir, longe) if Jogo.fauna != null else {}
	return origem + dir * (visto["distancia"] if not visto.is_empty() else longe)

func _perto_da_mira(origem: Vector3, dir: Vector3, angulo: float) -> Animal:
	var melhor: Animal = null
	for a in Jogo.fauna.bichos if Jogo.fauna != null else []:
		var falta := a.caixa().get_center() - origem
		if falta.length() > LONGE or dir.angle_to(falta) > angulo or a.vida <= 0:
			continue
		if Atencao.ve_daqui(_quem.corpo.mundo, _quem.corpo.position + Jogador.OLHOS, a.caixa().get_center()):
			angulo = dir.angle_to(falta)
			melhor = a
	return melhor

# Bicho que corre: um pouco na frente dele, o que ele anda até a flecha chegar.
func _onde_vai_estar(a: Animal, de: Vector3, forca: float) -> Vector3:
	var meio := a.caixa().get_center()
	var anda := (a.corpo.position - a._de) * Engine.physics_ticks_per_second * Vector3(1, 0, 1)
	return meio + anda * (de.distance_to(meio) / Flechas.velocidade(maxf(forca, MINIMO)))
