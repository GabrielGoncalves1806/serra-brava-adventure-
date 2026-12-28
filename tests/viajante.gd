extends RefCounted
# Abre uma partida, leva a pessoa de uma vez pra longe e olha se o chão de lá está de pé quando a tela abre. Pros testes da travessia e do portal.

const SEMENTE := 777
const VISTA := 68.0

var p: Principal
var j: Jogador

func abrir() -> void:
	Jogo.semente = SEMENTE
	Jogo.tempo = 60.0
	p = Principal.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	Jogo.tempo = 60.0
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	p.visao.ver_ate(VISTA)
	p.objetos.montar_ate(VISTA)

func fechar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func diz(certo: Array) -> bool:
	if certo.has(false):
		print("   ", certo)
	return not certo.has(false)

func quadros(n: int) -> void:
	for k in n:
		await Engine.get_main_loop().physics_frame

# Um lugar de ficar em pé no meio dela, sem levantar a do jogo.
func pe_em(id: String) -> Vector3:
	var info: Dictionary = Ilhas.lista(SEMENTE).filter(func(i: Dictionary) -> bool: return i["id"] == id)[0]
	var ilha := Ilha.new(info, SEMENTE).levantar()
	var cheias := {}
	for o: Dictionary in ilha.objetos.values() if ilha.objetos is Dictionary else ilha.objetos:
		cheias[Vector2i(o["pos"].x, o["pos"].z)] = true
	var t := ilha.trecho
	for r in range(0, 60):
		for lado: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var c: Vector2i = Vector2i(info["centro"]) + lado * (r + 12)
			var y := t.topo[(c.x - t.origem.x) + (c.y - t.origem.y) * t.lado.x]
			var livre := y > Mundo.NIVEL_AGUA + 1 and y < 60
			for x in range(-1, 2):
				for z in range(-1, 2):
					livre = livre and not cheias.has(c + Vector2i(x, z))
			for k in 3:
				livre = livre and t.blocos[t.indice(Vector3i(c.x, y + 1 + k, c.y))] == Mundo.Bloco.AR
			if livre and t.blocos[t.indice(Vector3i(c.x, y, c.y))] != Mundo.Bloco.AR:
				return Vector3(c.x + 0.5, y + 1, c.y + 0.5)
	return Vector3.INF

# Tudo que está de pé em volta dele, e o que os shaders leem de cada coluna: altura, água e cor da grama.
func chao_certo() -> Array:
	var aqui := j.corpo.position
	var luz := p.visao.luz
	var tem := 0
	var errados := 0
	var meio := Mundo.pedaco(floori(aqui.x), floori(aqui.z))
	for x in range(meio.x - 3, meio.x + 4):
		for z in range(meio.y - 3, meio.y + 4):
			var c := Vector2i(x, z)
			if not p.visao._chao.has(Vector3i(x, 0, z)):
				errados += int(PertoPrimeiro.longe(c, PertoPrimeiro.de_onde()) < VISTA and not Jogo.mundo.so_mar(c))
				continue
			tem += 1
			errados += int(not luz._manda(c))
			for k in 4:
				var q := c * Mundo.CHUNK + Vector2i(k * 5, 15 - k * 5)
				errados += int(luz.alturas.get_pixel(posmod(q.x, 512), posmod(q.y, 512)).r8 != Jogo.mundo.topo_da_luz(q.x, q.y))
	return [tem > 8, errados == 0]

# Vai, e olha a cada quadro. Devolve o que tem que ser verdade.
func ir(onde: Vector3, olhar := 0.7) -> Array:
	var certo := [onde != Vector3.INF]
	var t := Jogo.travessia
	var vida := j.status.vida
	var de := j.corpo.position
	t.levar(j, onde, olhar)
	certo.append(t.ativa() and Jogo.pausado and j.intocavel())
	var as_claras := 0
	var ate := Time.get_ticks_msec() + 90000
	while t.ativa() and Time.get_ticks_msec() < ate:
		await Engine.get_main_loop().process_frame
		if t.fase == Travessia.Fase.FECHA:
			as_claras += int(j.corpo.position != de)
		elif t.fase == Travessia.Fase.MONTA:
			as_claras += int(t.fechado() < 1.0 or t._redemoinho._fechado < 1.0)
		elif t.fase == Travessia.Fase.ABRE:  # começou a abrir: já tem que estar tudo lá
			as_claras += int(not p.visao.montado() or not p.objetos.montado() or not p.relva.montado())
			as_claras += int(j.corpo.position.y < onde.y - 0.6)
	certo.append_array([not t.ativa(), as_claras == 0, not Jogo.pausado, not Engine.get_main_loop().paused])
	certo.append_array(chao_certo())
	await quadros(40)
	certo.append_array([j.corpo.position.distance_to(onde) < 0.6, j.corpo.no_chao, not j.intocavel(), j.status.vida == vida, absf(angle_difference(j.camera_rig._yaw, olhar if j.camera_rig.modo == CameraRig.Modo.PRIMEIRA else olhar + PI)) < 0.01])
	certo.append(not Jogo.mundo.barra(Vector3i((j.corpo.position + Vector3.UP * 0.2).floor())) and not Jogo.mundo.barra(Vector3i((j.corpo.position + Vector3.UP * 1.2).floor())))
	return certo
