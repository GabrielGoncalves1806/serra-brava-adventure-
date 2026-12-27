extends Node3D
class_name Horizonte
# As ilhas vistas de longe: uma silhueta barata de cada uma, que aparece além de onde a neblina fecha. É o que chama pra atravessar o mar, e o que mostra o caminho de volta.

const PASSO := {"farol": 2, "partida": 3, "grande": 11, "canion": 4, "outono": 4}      # m entre um ponto e outro; o resto usa PASSO_COMUM
const PASSO_COMUM := 8
const SAI_DE_CASA := [112.0, 150.0]  # m do meio: sem a vista encurtada, a ilha de casa só se vê de longe por quem saiu dela
const CORES := {Terreno.Bioma.CAMPO: Color("#6f9a4e"), Terreno.Bioma.MATA: Color("#3f6b45"), Terreno.Bioma.SERRA: Color("#8f949c"), Terreno.Bioma.PANTANO: Color("#6b6b45"), Terreno.Bioma.CANION: Color("#c4683f"), Terreno.Bioma.OUTONO: Color("#a8913f")}
const NEVE := Color("#e6eef6")
const PEDRA := Color("#83868d")
const LUZ := Color(0.80, 0.93, 1.0, 0.0)  # sem alfa = brilha
const TAMANHO_DA_LUZ := 1.4  # m: maior que o cristal, pra ser um ponto na tela do celular
const AR := 0.55           # ver fecha()
const ESTICA := 1.4       # a serra de longe é mais alta que a de verdade: senão a neve se perde no céu
const COPA := {Terreno.Bioma.MATA: 3.5, Terreno.Bioma.CAMPO: 0.6}  # m: as árvores também fazem a silhueta

var _nos: Dictionary = {}        # id -> MeshInstance3D
var _tarefa := -1
var _malhas: Dictionary = {}     # id -> Malha
static var _shader: Shader

func montar(semente: int) -> void:
	var de_casa := Terreno.da(semente)
	var topo := de_casa.topo
	var bioma := de_casa.bioma
	var outras := Ilhas.lista(semente).duplicate()
	var conta := func() -> void:
		var casa := _desenhar(256, PASSO_COMUM, func(x: int, z: int) -> int:
			var i := x + z * 256
			return topo[i] + bioma[i] * 256 if topo[i] > 0 else -1)
		var prontas := {"casa": casa}
		for info: Dictionary in outras:
			var ilha := Ilha.new(info, semente)
			if info["id"] == "canion":
				prontas["canion"] = _em_mesas(info["lado"], PASSO["canion"], ilha)
				continue
			prontas[info["id"]] = _desenhar(info["lado"], PASSO.get(info["id"], PASSO_COMUM), ilha.ponto)
			if info["id"] == "outono":
				Outono.de_longe(prontas["outono"], ilha)
			if ilha.farol() != Vector3.INF:
				_acender(prontas[info["id"]], ilha.farol())
		_malhas = prontas
	if DisplayServer.get_name() == "headless":
		return
	_tarefa = WorkerThreadPool.add_task(conta)

func _exit_tree() -> void:
	if _tarefa != -1:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1

# coluna(x, z) = o mesmo de Ilha.ponto. Só faz conta.
static func _desenhar(lado: int, passo: int, coluna: Callable) -> Malha:
	var malha := Malha.new()
	var n := lado / passo
	var altos := PackedFloat32Array()
	var cores := PackedColorArray()
	for z in n + 1:
		for x in n + 1:
			var tem: int = coluna.call(mini(x * passo, lado - 1), mini(z * passo, lado - 1)) if x > 0 and z > 0 and x < n and z < n else -1
			if tem < 0:
				altos.append(Mundo.NIVEL_AGUA - 1.0)
				cores.append(CORES[Terreno.Bioma.CAMPO])
				continue
			var y := tem & 255
			var bioma := tem >> 8 & 15
			var capa := tem >> 12
			var cor: Color = CORES[bioma]
			if capa != 0:
				cor = PEDRA
			elif bioma == Terreno.Bioma.SERRA and y - Mundo.NIVEL_AGUA >= Gerador.NEVE_DE:
				cor = NEVE
			if bioma == Terreno.Bioma.SERRA and lado > 256:
				altos.append(Mundo.NIVEL_AGUA + (y - Mundo.NIVEL_AGUA) * ESTICA)
				cores.append(cor)
				continue
			altos.append(y + 1.0 + (0.0 if capa != 0 else COPA.get(bioma, 0.0) * (0.6 + 0.8 * Gerador._hash(3, x, z))))
			cores.append(cor)
	for z in n:
		for x in n:
			var i := x + z * (n + 1)
			var p: Array[Vector3] = []
			var alto := 0.0
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var y := altos[i + d.x + d.y * (n + 1)]
				alto = maxf(alto, y)
				p.append(Vector3((x + d.x) * passo, y, (z + d.y) * passo))
			if alto < Mundo.NIVEL_AGUA:
				continue
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var normal := (p[t[2]] - p[t[0]]).cross(p[t[1]] - p[t[0]]).normalized()
				var luz := 0.80 + 0.28 * normal.dot(Vector3(-0.55, 0.6, -0.58))  # um lado mais escuro, pra morro parecer morro
				var cor := cores[i + (t[1] % 2) + (1 if t[1] > 1 else 0) * (n + 1)]
				malha.triangulo(p[t[0]], p[t[1]], p[t[2]], Color(cor.r * luz, cor.g * luz, cor.b * luz, 1.0))
	return malha

# A ilha do cânion: topo reto e parede em pé, com a cor de cada camada da terra, e o arco vazado.
static func _em_mesas(lado: int, passo: int, ilha: Ilha) -> Malha:
	var malha := Malha.new()
	var n := lado / passo
	var mar := Mundo.NIVEL_AGUA + 1
	var altos := PackedInt32Array()
	var furos := PackedInt32Array()
	var areia := PackedByteArray()
	for z in n:
		for x in n:
			var c := Vector2i(x, z) * passo + Vector2i.ONE * (passo / 2)
			var tem := ilha.ponto(c.x, c.y)
			altos.append(maxi((tem & 255) + 1, mar) if tem > 0 else mar)
			areia.append(1 if tem >> 12 == Mundo.Bloco.AREIA else 0)
			var furo := int(Canion.furo(ilha.de_frente(c).x, ilha.de_frente(c).y))
			furos.append(mar + furo if furo > 0 and altos[-1] > mar + furo else 0)
	var olha := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	for z in range(1, n - 1):
		for x in range(1, n - 1):
			var i := x + z * n
			var alto := altos[i]
			if alto == mar:
				continue
			var p := Vector3(x, 0, z) * passo
			var de := furos[i] if furos[i] > 0 else mar
			var cor: Color = FolhasDoMapa.CHAO[Mundo.Bloco.AREIA] if areia[i] == 1 else Canion.EM_CIMA
			_chapa(malha, [p + Vector3(0, alto, 0), p + Vector3(passo, alto, 0), p + Vector3(passo, alto, passo), p + Vector3(0, alto, passo)], cor)
			if furos[i] > 0:  # embaixo do arco, a areia da ponta
				_chapa(malha, [p + Vector3(0, mar + 2, 0), p + Vector3(passo, mar + 2, 0), p + Vector3(passo, mar + 2, passo), p + Vector3(0, mar + 2, passo)], FolhasDoMapa.CHAO[Mundo.Bloco.AREIA])
			for k in 4:
				var d: Vector2i = olha[k]
				var j := i + d.x + d.y * n
				var y := de if furos[j] > 0 else maxi(de, altos[j])
				var meio := p + Vector3(passo, 0, passo) / 2.0 + Vector3(d.x, 0, d.y) * passo / 2.0
				var lateral := Vector3(d.y, 0, -d.x) * passo / 2.0
				var luz := [0.78, 0.92, 1.06, 1.0][k] as float
				while y < alto:  # um pedaço por cor
					var ate := y + 1
					while ate < alto and Canion.faixa(ate) == Canion.faixa(y):
						ate += 1
					var c: Color = FolhasDoMapa.CHAO[Mundo.Bloco.AREIA] if areia[i] == 1 else Canion.faixa(y)
					_chapa(malha, [meio - lateral + Vector3.UP * y, meio + lateral + Vector3.UP * y, meio + lateral + Vector3.UP * ate, meio - lateral + Vector3.UP * ate], Color(c.r * luz, c.g * luz, c.b * luz))
					y = ate
	var vao := ilha.vao_da_ponte()  # o fio da ponte de corda, entre as duas mesas
	var a := ilha.pra_local(Canion.PONTE_U, vao.x)
	var b := ilha.pra_local(Canion.PONTE_U, vao.y)
	var antes := Vector3.INF
	for ponto in Torno.barriga(Vector3(a.x, mar + Canion.PONTE_H, a.y), Vector3(b.x, mar + Canion.PONTE_H, b.y), Canion.PONTE_CAI, 6):
		if antes != Vector3.INF:
			_chapa(malha, [antes, ponto, ponto + Vector3.UP * 0.8, antes + Vector3.UP * 0.8], Color("#7a5a3c"))
		antes = ponto
	return malha

static func _chapa(malha: Malha, p: Array, cor: Color) -> void:
	cor.a = 1.0
	malha.triangulo(p[0], p[1], p[2], cor)
	malha.triangulo(p[0], p[2], p[3], cor)

static func _acender(malha: Malha, onde: Vector3) -> void:
	var pontas := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for k in 4:
		for y: Vector3 in [Vector3.UP * 1.4, Vector3.DOWN]:
			malha.triangulo(onde + y * TAMANHO_DA_LUZ, onde + pontas[k] * TAMANHO_DA_LUZ, onde + pontas[(k + 1) % 4] * TAMANHO_DA_LUZ, LUZ)

static func tinta() -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/mundo/horizonte.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	return mat

func _por(id: String, malha: Malha, info: Dictionary) -> void:
	var mat := tinta()
	var no := MeshInstance3D.new()
	no.mesh = malha.fechar(null, mat)
	no.position = Vector3(info["origem"].x, 0, info["origem"].y)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.extra_cull_margin = 16384.0  # a câmera do celular acaba antes dela
	no.set_meta("centro", info["centro"])
	add_child(no)
	_nos[id] = no

# Quanto a neblina fecha onde a vista (da qualidade) é mais curta que o ar do lugar (ate): só até o tom da silhueta que está logo atrás. Fechando toda, o que é de perto vira um fantasma branco na frente do que é de longe.
static func fecha(vista: float, ate: float) -> float:
	return lerpf(1.0, AR, smoothstep(vista, vista * 1.2, ate))

# Quanto aparece a silhueta da ilha de casa. De dentro dela, só onde a vista é curta: a serra que passa da vista tem que estar lá, na frente das ilhas de longe.
static func da_de_casa(de: Vector3, fecha_em: float) -> float:
	var fora := smoothstep(SAI_DE_CASA[0], SAI_DE_CASA[1], Vector2(de.x, de.z).distance_to(Vector2(Ilhas.CASA["centro"])))
	return maxf(fora, inverse_lerp(1.0, AR, fecha_em))

# A cada quadro. vista = onde a neblina fecha; fim = até onde a câmera desenha.
func mostrar(neblina: Color, claro: float, vista: float, fim: float, de: Vector3, fecha_em := 1.0) -> void:
	if _tarefa != -1 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		_por("casa", _malhas["casa"], Ilhas.CASA)
		for info in Ilhas.lista(Jogo.semente):
			_por(info["id"], _malhas[info["id"]], info)
		_malhas.clear()
	for id: String in _nos:
		var no: MeshInstance3D = _nos[id]
		var m: ShaderMaterial = no.mesh.surface_get_material(0)
		var aparece := 1.0
		if id == "casa":
			aparece = da_de_casa(de, fecha_em)
		no.visible = aparece > 0.0
		m.set_shader_parameter("neblina", neblina)
		m.set_shader_parameter("claro", claro)
		m.set_shader_parameter("vista", vista)
		m.set_shader_parameter("fim", fim)
		m.set_shader_parameter("fecha", fecha_em)
		m.set_shader_parameter("aparece", aparece)
