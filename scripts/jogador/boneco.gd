extends Node3D
class_name Boneco
# Medidas e fórmulas de makePlayer e animar, da POC. A frente do modelo é +Z.

const PELE := "#d9a57c"
const SOMBRA := "#c8936a"
const CAMISA := "#4f6f96"
const CAMISA2 := "#3b5573"
const CALCA := "#8d7450"
const CALCA2 := "#75603f"
const COURO := "#4a3524"
const CABELO := "#4d3424"
# O modelo da ferramenta fica em pé (cabo no +Y, lâmina no +X); na mão o cabo aponta pra frente e a lâmina pra baixo.
const PEGADA := Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))

var corpo: Node3D
var tronco: Node3D
var cabeca: Node3D
var bracos: Array[Node3D] = []    # esquerdo, direito
var cotovelos: Array[Node3D] = []
var pernas: Array[Node3D] = []
var joelhos: Array[Node3D] = []
var mao: Node3D
var ferramenta: MeshInstance3D
var na_esquerda: MeshInstance3D    # a segunda mão
var _tipo := ""                    # o `tool` do que está na direita
var _segunda_e_escudo := false
var _maos: Array[Node3D] = []      # esquerda, direita
var cinto := Cinto.new()            # o lampião, pendurado
var enfeites := Enfeites.new(self)  # os acessórios
var males := MalesNoCorpo.new()    # o fogo, o gelo e o veneno de quem levou
var acessorios: Acessorios        # o de quem é dono do boneco; null = só carrega
var _plana := 0.0
var _escala := 0.0
var agasalho := Node3D.new()       # o casaco: caixas por cima do tronco; as mangas vão nos braços
var _mangas: Array[Node3D] = []
var _so_sombra := false
var _relogio := 0.0
var _passo := 0.0
var _anda := 0.0
var _corre := 0.0
var _voa := 0.0
var luta: Golpe                   # o de luta de quem é dono do boneco; null = não luta
var _pose := PoseDeLuta.new(PoseDeLuta.CORPO)
var rola: Rolamento               # o de quem é dono do boneco; null = não rola
var cambalhota := PoseDeRolar.new()
var defende: Escudo               # o de quem é dono do boneco; null = só carrega
var defesa := PoseDeEscudo.new()
var arco: Arco                    # o de quem é dono do boneco; null = só carrega
var tiro := PoseDeArco.new()
var corda := Corda.new()          # o arco enquanto se puxa
var pesca: Pesca                  # a de quem é dono do boneco; null = só carrega
var vara := PoseDePesca.new()
var barco: Barco                  # o em que está sentado, ou null
var na_escada := Vector2.INF      # (altura do pé no mundo, m até ela) de quem está numa escada de corda
var deitado := false              # na cama, com as pernas embaixo da coberta
var _com_casaco := false
var _acessorios := []
var _levanta := false             # estava deitado até o último quadro
var vestes: Vestuario             # a armadura, e as malhas do corpo com ela e sem ela
const DAS_COSTAS := AABB(Vector3(-.26, .04, -.46), Vector3(.52, .68, .4))  # a mochila grande, no tronco: rolando, é ela que encosta no chão
var _tronco_limpo := AABB()
var caixas := {}                  # junta -> o tamanho do corpo ali, sem o que ele veste
var _partes := {}                 # junta -> as caixas dela

func montar() -> void:
	corpo = _junta(self, 0, 0)
	tronco = _junta(corpo, 0, .88, [[.42, .5, .24, 0, .33, 0, CAMISA], [.06, .36, .012, 0, .37, .122, CAMISA2],
		[.24, .05, .26, 0, .57, 0, CAMISA2], [.38, .1, .22, 0, .04, 0, CALCA], [.4, .06, .25, 0, .09, 0, "#3b2b1f"],
		[.08, .06, .02, 0, .09, .13, "#c9a24a"], [.12, .07, .12, 0, .61, 0, SOMBRA],
		[.34, .38, .15, 0, .33, -.195, "#7a5a34"], [.36, .11, .17, 0, .49, -.2, "#8e6b40"], [.44, .11, .13, 0, .61, -.19, "#5d7a45"]])
	var rosto := [[.34, .34, .32, 0, .17, 0, PELE], [.37, .1, .35, 0, .36, -.005, CABELO], [.37, .26, .07, 0, .2, -.15, CABELO],
		[.045, .065, .035, 0, .135, .175, SOMBRA], [.11, .022, .012, 0, .065, .163, "#8a5446"]]
	var aberto := []
	var fechado := []
	for k: int in [-1, 1]:
		rosto.append_array([[.03, .17, .2, k * .178, .25, -.05, CABELO], [.095, .022, .012, k * .08, .248, .166, "#3a2418"]])
		aberto.append_array([[.075, .048, .012, k * .08, .19, .162, "#f2ece2"], [.036, .048, .012, k * .072, .19, .169, "#2a1c14"]])
		fechado.append_array([[.08, .05, .012, k * .08, .192, .162, SOMBRA], [.08, .014, .012, k * .08, .172, .166, "#3a2418"]])
	cabeca = _junta(tronco, 0, .64, rosto + aberto)
	_partes[cabeca] = rosto
	for k: int in [1, -1]:  # a frente é +Z, então a esquerda dele é +X
		bracos.append(_junta(tronco, k * .285, .52, [[.14, .31, .16, 0, -.13, 0, CAMISA], [.155, .055, .175, 0, -.275, 0, CAMISA2]]))
		cotovelos.append(_junta(bracos[-1], 0, -.3, [[.11, .27, .125, 0, -.13, 0, PELE], [.12, .11, .135, 0, -.32, .005, SOMBRA]]))
		pernas.append(_junta(corpo, k * .11, .88, [[.17, .44, .19, 0, -.21, 0, CALCA], [.02, .13, .12, k * .09, -.2, 0, CALCA2]]))
		joelhos.append(_junta(pernas[-1], 0, -.43, [[.15, .33, .17, 0, -.16, 0, CALCA], [.18, .15, .2, 0, -.35, .005, COURO],
			[.18, .09, .11, 0, -.385, .125, COURO], [.19, .035, .32, 0, -.432, .04, "#231811"]]))
	for c in cotovelos:
		_maos.append(_junta(c, 0, -.32))
		_maos[-1].position.z = .02
		_maos[-1].add_child(MeshInstance3D.new())
	mao = _maos[1]
	na_esquerda = _maos[0].get_child(0)
	ferramenta = mao.get_child(0)
	mao.add_child(corda)
	_tronco_limpo = caixas[tronco]
	vestes = Vestuario.new(self, _partes, [aberto, fechado])
	add_child(males)
	_costurar()

const PELO := "#8a5a38"
const PELO2 := "#6f4529"
const GOLA := "#e8d3ae"

func _costurar() -> void:
	tronco.add_child(cinto)
	tronco.add_child(agasalho)
	agasalho.add_child(_peca([[.48, .56, .3, 0, .33, 0, PELO], [.5, .08, .33, 0, .05, 0, GOLA], [.4, .11, .34, 0, .6, .01, GOLA],
		[.07, .5, .02, 0, .33, .152, PELO2], [.035, .035, .02, .06, .44, .16, "#f2ece2"], [.035, .035, .02, .06, .3, .16, "#f2ece2"]]))
	for i in 2:
		for par: Array in [[bracos[i], [[.18, .33, .2, 0, -.13, 0, PELO]]], [cotovelos[i], [[.16, .22, .175, 0, -.1, 0, PELO], [.175, .06, .19, 0, -.22, 0, GOLA]]]]:
			var manga := _peca(par[1])
			(par[0] as Node3D).add_child(manga)
			_mangas.append(manga)
	agasalhar(false)

func _peca(partes: Array) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Malha.voxels(partes)
	return m

func agasalhar(sim: bool) -> void:
	_com_casaco = sim
	cinto.pendurar(sim, vestes.id)
	enfeites.por(_acessorios, sim, vestes.id)
	agasalho.visible = sim
	for m in _mangas:
		m.visible = sim

# O que aparece no corpo além do casaco (Inventario.veste): {lugar: id}.
func vestir(veste: Dictionary) -> void:
	cinto.por(veste.get("cintura", &""))
	vestes.por(veste.get("armadura", &""))
	cinto.pendurar(_com_casaco, vestes.id)
	_acessorios = veste.keys().filter(func(lugar: String) -> bool: return lugar.begins_with("acessorio")).map(func(lugar: String) -> StringName: return StringName(veste[lugar]))
	enfeites.por(_acessorios, _com_casaco, vestes.id)
	var grande := Inventario.DAS_COSTAS in _acessorios
	vestes.tirar_mochilinha(grande)
	males.com_mochila = grande
	caixas[tronco] = _tronco_limpo.merge(DAS_COSTAS) if grande else _tronco_limpo

func fechar_olhos(sim: bool) -> void:
	vestes.fechar_olhos(sim)

# golpe: 1 no começo, 0 quando terminou.
func animar(dt: float, andando: bool, correndo: bool, golpe: float, no_ar := false) -> void:
	_relogio += dt
	if cambalhota.ativa():
		corpo.transform = Transform3D.IDENTITY
	if _levanta and not deitado:
		PoseDeDormir.tirar(self, _com_casaco)
	_levanta = deitado
	cambalhota.passar(dt, rola)
	if andando and not cambalhota.ativa():
		_passo += dt * (13.0 if correndo else 9.0)
	var k := minf(1.0, dt * 9.0)
	_anda = lerpf(_anda, 1.0 if andando else 0.0, k)
	_corre = lerpf(_corre, 1.0 if correndo else 0.0, k)
	var q := 1.0 - _anda
	var s := sin(_passo)
	var c := cos(_passo)
	var ar := sin(_relogio * 2.0)
	var braco := _anda * lerpf(.5, 1.0, _corre)
	var cotovelo := lerpf(-.14, lerpf(-.38, -1.45, _corre), _anda)
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		# o y também: golpe e escudo torcem o membro em volta dele mesmo
		pernas[i].rotation = Vector3(lado * s * _anda * lerpf(.55, .95, _corre), 0, 0)
		joelhos[i].rotation.x = _anda * (.05 + maxf(0, -lado * c) * lerpf(.95, 1.7, _corre))
		bracos[i].rotation = Vector3(lado * (-s * braco + q * sin(_relogio * 1.3) * .045), 0, lado * (.07 + q * ar * .018))
		cotovelos[i].rotation.x = cotovelo - _anda * maxf(0, lado * s) * .35
	tronco.position.y = .88 + q * ar * .009
	tronco.rotation = Vector3(_anda * lerpf(.05, .27, _corre), _anda * s * lerpf(.08, .15, _corre), 0)
	cabeca.rotation = Vector3(-tronco.rotation.x * .6 + q * ar * .015, -tronco.rotation.y, 0)
	corpo.position.y = _anda * absf(c) * lerpf(.045, .1, _corre)
	# no ar: uma perna na frente e a outra atrás, braços abertos
	_voa = lerpf(_voa, 1.0 if no_ar else 0.0, minf(1.0, dt * 12.0))
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		pernas[i].rotation.x = lerpf(pernas[i].rotation.x, -0.75 if i == 0 else 0.35, _voa)
		joelhos[i].rotation.x = lerpf(joelhos[i].rotation.x, 0.95 if i == 0 else 0.55, _voa)
		bracos[i].rotation.x = lerpf(bracos[i].rotation.x, -0.35, _voa)
		bracos[i].rotation.z = lerpf(bracos[i].rotation.z, lado * 0.55, _voa)
	for i in 2:
		if (_maos[i].get_child(0) as MeshInstance3D).mesh != null:
			bracos[i].rotation.x = bracos[i].rotation.x * .5 - .2
			cotovelos[i].rotation.x = minf(cotovelos[i].rotation.x, -.6)
	if golpe > 0:
		bracos[1].rotation.x = -2.0 * sin(golpe * 2.6) - .2
		cotovelos[1].rotation.x = -.2 - sin(golpe * PI) * 1.05
		tronco.rotation.y += (golpe - .5) * .35
	for i in 2:
		_maos[i].rotation = Vector3(-cotovelos[i].rotation.x * .7, 0, 0)
	if golpe <= 0:
		PoseDeDescanso.vestir(self, _tipo, q * (1.0 - _voa))
	_plana = move_toward(_plana, float(acessorios != null and acessorios.planando()), dt * 6.0)
	_escala = move_toward(_escala, float(acessorios != null and acessorios.agarrado()), dt * 8.0)
	if _plana > 0:
		PoseDeAcessorio.planar(self, smoothstep(0.0, 1.0, _plana), _relogio)
	if _escala > 0:
		PoseDeAcessorio.escalar(self, smoothstep(0.0, 1.0, _escala), acessorios.fase)
	_pose.passar(dt, luta)
	if _pose.peso > 0:
		_lutar(smoothstep(0.0, 1.0, _pose.peso))
	tiro.passar(dt, arco)
	if tiro.peso > 0:
		_atirar(tiro.quanto())
	vara.passar(dt, pesca)
	if _tipo == "rod":
		vara.vestir(self)
	defesa.passar(dt, defende)
	if defesa.peso() > 0:
		_defender(defesa.peso())
	if cambalhota.ativa() and is_visible_in_tree():
		cambalhota.vestir(self)
	for m in [ferramenta, na_esquerda]:  # as mãos estão nos remos
		m.visible = barco == null and not deitado and _escala < .5
	ferramenta.visible = ferramenta.visible and not mao_vazia
	_vergar()
	if deitado:
		PoseDeDormir.vestir(self)
	if na_escada != Vector2.INF:
		PoseDeEscada.vestir(self, na_escada.x, na_escada.y)
	if barco != null:
		PoseDeRemar.vestir(self, barco)
	vestes.seguir()
	if is_inside_tree():
		males.passar(dt, {"tronco": tronco, "ante_d": cotovelos[1], "braco_e": bracos[0], "coxa_e": pernas[0], "canela_e": joelhos[0], "canela_d": joelhos[1]})
	if not deitado:
		var prumo := (corpo.basis * tronco.basis).inverse() * Vector3.DOWN
		var bola := cambalhota.encolhe if cambalhota.ativa() else 0.0
		cinto.balancar(dt, _passo, _anda, prumo, bola, tronco.transform.affine_inverse() * pernas[0].transform)
		enfeites.animar(dt, _passo, _anda, _corre, _plana, prumo, bola, tronco.transform.affine_inverse() * pernas[1].transform)

const BRACO := [.3, .33]
const PERNA := [.43, .45]

# Por cima da pose de andar ou de ficar parado: quanto = 1, só o golpe.
func _lutar(quanto: float) -> void:
	var l := _pose.lugares
	tronco.rotation = tronco.rotation.lerp(l[0], quanto)
	cabeca.rotation = cabeca.rotation.lerp(Vector3(-l[0].x * .7, -l[0].y * .85, -l[0].z), quanto)  # o olho fica no bicho
	corpo.position = corpo.position.lerp(l[1], quanto)
	var no_tronco := (corpo.transform * tronco.transform).affine_inverse()
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		PoseDeLuta.alcancar(bracos[i], cotovelos[i], BRACO[0], BRACO[1], no_tronco * (l[3 - i] as Vector3), no_tronco.basis * Vector3(fora * .7, -.6, -.4), -1.0, quanto)
		# andando, a perna é do passo
		PoseDeLuta.alcancar(pernas[i], joelhos[i], PERNA[0], PERNA[1], (l[5 - i] as Vector3) - corpo.position, Vector3(fora * .15, 0, 1), 1.0, quanto * (1.0 - _anda) * (1.0 - _voa))
	corpo.position.z *= 1.0 - _anda
	var no_pulso := (corpo.transform * tronco.transform * bracos[1].transform * cotovelos[1].transform).basis.orthonormalized().inverse()
	mao.quaternion = mao.quaternion.slerp(Quaternion(no_pulso * Basis(_pose.lamina) * PEGADA.inverse()), quanto)

# De lado, o arco na frente e a corda no queixo. Andando, a perna é do passo.
func _atirar(quanto: float) -> void:
	tronco.quaternion = tronco.quaternion.slerp(Quaternion(Basis(Vector3.RIGHT, -tiro.sobe * .3) * Basis(Vector3.UP, PoseDeArco.TRONCO)), quanto)
	cabeca.quaternion = cabeca.quaternion.slerp(Quaternion(tronco.basis.inverse() * Basis(Vector3.RIGHT, -tiro.sobe * .8) * Basis(Vector3.UP, .12)), quanto)
	var no_tronco := (corpo.transform * tronco.transform).affine_inverse()
	var maos := [tiro.mao_da_corda(), tiro.mao_do_arco()]
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		PoseDeLuta.alcancar(bracos[i], cotovelos[i], BRACO[0], BRACO[1], no_tronco * (maos[i] as Vector3), no_tronco.basis * (Vector3(.75, .1, -.65) if i == 0 else Vector3(-.7, -.7, 0)), -1.0, quanto)
		PoseDeLuta.alcancar(pernas[i], joelhos[i], PERNA[0], PERNA[1], PoseDeArco.PES[i] - corpo.position, Vector3(fora * .3, 0, 1), 1.0, quanto * (1.0 - _anda) * (1.0 - _voa))
	var no_pulso := (corpo.transform * tronco.transform * bracos[1].transform * cotovelos[1].transform).basis.orthonormalized().inverse()
	mao.quaternion = mao.quaternion.slerp(Quaternion(no_pulso * tiro.lamina() * PEGADA.inverse()), quanto)
	# o escudo fica por fora do braço da corda, deitado nele
	var braco := (corpo.transform * tronco.transform * bracos[0].transform * cotovelos[0].transform).basis.orthonormalized()
	var frente := (Vector3.UP.cross(-braco.y).normalized() - braco.y * .35).normalized()  # um pouco aberto, pra braçadeira ficar atrás dele
	var alto := (Vector3.UP - frente * frente.y).normalized()
	_maos[0].quaternion = _maos[0].quaternion.slerp(Quaternion(braco.inverse() * Basis(alto.cross(frente), alto, frente) * NO_BRACO.inverse()), quanto)

# Puxando, o arco parado dá lugar ao que verga, e a tocha some da mão da corda.
func _vergar() -> void:
	corda.visible = false
	if _tipo == "bow" and tiro.peso > 0 and ferramenta.visible:
		corda.transform = ferramenta.transform
		corda.mostrar(tiro.puxada, tiro.flecha, tiro.qual)
		ferramenta.visible = false
		na_esquerda.visible = na_esquerda.visible and (_segunda_e_escudo or tiro.peso < 0.3)

# Agachado atrás do escudo, com o ombro dele na frente. Andando, a perna é do passo.
func _defender(quanto: float) -> void:
	var giro := defesa.tronco()
	tronco.rotation = tronco.rotation.lerp(giro, quanto)
	cabeca.rotation = cabeca.rotation.lerp(Vector3(-giro.x * .6, -giro.y * .9, 0), quanto)
	corpo.position.y -= PoseDeEscudo.AGACHA * quanto
	var no_tronco := (corpo.transform * tronco.transform).affine_inverse()
	var maos := [defesa.mao(), PoseDeEscudo.ARMA]
	for i in 2:
		var fora := 1.0 if i == 0 else -1.0
		PoseDeLuta.alcancar(bracos[i], cotovelos[i], BRACO[0], BRACO[1], no_tronco * (maos[i] as Vector3), no_tronco.basis * Vector3(fora * .7, -.6, -.4), -1.0, quanto)
		PoseDeLuta.alcancar(pernas[i], joelhos[i], PERNA[0], PERNA[1], PoseDeEscudo.PES[i] - corpo.position, Vector3(fora * .15, 0, 1), 1.0, quanto * (1.0 - _anda) * (1.0 - _voa))
	var no_pulso := (corpo.transform * tronco.transform * bracos[0].transform * cotovelos[0].transform).basis.orthonormalized().inverse()
	_maos[0].quaternion = _maos[0].quaternion.slerp(Quaternion(no_pulso * defesa.virado() * NO_BRACO.inverse()), quanto)
	no_pulso = (corpo.transform * tronco.transform * bracos[1].transform * cotovelos[1].transform).basis.orthonormalized().inverse()
	mao.quaternion = mao.quaternion.slerp(Quaternion(no_pulso * Basis(PoseDeLuta._giro(PoseDeEscudo.LAMINA)) * PEGADA.inverse()), quanto)

# No braço, a frente dele aponta pra fora.
const NO_BRACO := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))

# Some da câmera e continua fazendo a sombra do sol (a lente está colada nele), ou volta ao que era. A da tocha some junto: num quarto, seria um vulto na parede sem ninguém na tela.
# Roda todo quadro enquanto some: o que ele veste ou pega no meio também some.
func so_sombra(sim: bool) -> void:
	if not sim and not _so_sombra:
		return
	_so_sombra = sim
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if sim:
			if not g.has_meta("sombra"):
				g.set_meta("sombra", g.cast_shadow)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if g.layers not in [0, Mundo.SO_DO_SOL]:
				g.set_meta("camada_dela", g.layers)
			# no fundo da rocha não tem sol, e o que nunca fez sombra (fio, linha) segue sem fazer
			g.layers = Mundo.SO_DO_SOL if g.get_meta("camada_dela") != Mundo.SEM_SOL and g.get_meta("sombra") != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		elif g.has_meta("sombra"):
			g.cast_shadow = g.get_meta("sombra")
			g.remove_meta("sombra")
			g.layers = g.get_meta("camada_dela")

var mao_vazia := false  # o bumerangue está no ar

func equipar(id: StringName, segunda: StringName = &"") -> void:
	_tipo = _tipo_na_mao(id)
	_por_na_mao(ferramenta, id)
	_por_na_mao(na_esquerda, segunda)
	_segunda_e_escudo = _tipo_na_mao(segunda) == "shield"

# Armadura guardada na barra não se segura como ferramenta.
static func _tipo_na_mao(id: StringName) -> String:
	return String(Dados.item(id).get("tool", "")).replace("armor", "")

func _por_na_mao(o: MeshInstance3D, id: StringName) -> void:
	var tipo := _tipo_na_mao(id)
	var tocha := Dados.item(id).has("light")
	o.mesh = Modelos.item(id) if tipo != "" or tocha else null
	o.transform = Transform3D(PEGADA, Vector3(0, 0, -{"spear": 0.45, "bow": Corda.MEIO}.get(tipo, 0.125)))
	if id in Lampiao.DA_CINTURA:  # pendurado pela alça
		o.transform = Transform3D(Basis(), Vector3(0, -0.5, 0.05))
	elif tipo == "shield" and o == na_esquerda:
		o.transform = Transform3D(NO_BRACO, Vector3(.09, .04 - PoseDeEscudo.PEGA.get(id, .32), 0))
	elif tocha:  # em pé, um pouco inclinada pra frente
		o.transform = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, -0.2, -0.06))

func _junta(pai: Node3D, x: float, y: float, partes := []) -> Node3D:
	var no := Node3D.new()
	no.position = Vector3(x, y, 0)
	if not partes.is_empty():
		var m := MeshInstance3D.new()
		m.mesh = Malha.voxels(partes)
		no.add_child(m)
		_partes[no] = partes
		caixas[no] = m.mesh.get_aabb()
	pai.add_child(no)
	return no
