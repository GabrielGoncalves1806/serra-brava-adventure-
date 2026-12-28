extends MovelDeMasmorra
class_name EntradaDaArvore
# A árvore oca em cima do chão: é por ela que se acha a dungeon de longe, e por dentro dela que se desce. Não se corta. `celula` é o meio do tronco, na altura em que se pisa lá fora.

const ALTO := 9              # células de casca que barram o corpo
const PORTA_ALTA := 4
const DE_LONGE := 75.0       # m: daí em diante, a versão com menos faces
const SOME_DE := 260.0

var _ao_longe := MeshInstance3D.new()

static func fincar_em(vivas: SalasVivas) -> void:
	var d := vivas.masmorra
	var e := EntradaDaArvore.new()
	e.masmorra = d
	e.sala = Planta.ENTRADA
	e.configurar("arvore_oca", d.no_mundo(d.planta.pe + Vector3i(0, d.desce + 1, 0)))
	Recheio.fincar(vivas, e)
	vivas.moveis.append(e)

# Com quem joga aqui nas salas de baixo ela não se desenha: é o que mais pesa na dungeon, e tem rocha no meio. O amigo não conta: isto é só o desenho desta tela.
static func esconder(vivas: SalasVivas) -> void:
	var j := Jogo.jogador
	var se_ve := j == null or j.corpo == null or not vivas.masmorra.no_fundo(j.corpo.position + Vector3.UP * 0.5)
	for m in vivas.moveis:
		if m is EntradaDaArvore:
			m.visible = se_ve

func _rumo() -> Vector3i:
	var r := Caracol.rumo(masmorra.desce)
	return Lote.girar(Vector3i(r.x, 0, r.y), masmorra.giro)

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Copa.arvore()
	var pra := _rumo()
	_corpo.rotation.y = atan2(pra.x, pra.z)
	_corpo.visibility_range_end = DE_LONGE
	add_child(_corpo)
	_ao_longe.mesh = Copa.arvore(true)
	_ao_longe.rotation.y = _corpo.rotation.y
	_ao_longe.visibility_range_begin = DE_LONGE
	_ao_longe.visibility_range_end = SOME_DE
	_ao_longe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # a luz da tocha não olha o alcance: de perto, ela riscaria a porta
	add_child(_ao_longe)
	var luz := OmniLight3D.new()  # a dos cogumelos lá dentro: é o que chama pela porta
	luz.light_color = Color("#8ff5dc")
	luz.light_energy = 1.6
	luz.omni_range = 9.0
	luz.position = Vector3(0, 2.0, -1.2)
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 40.0
	luz.distance_fade_length = 12.0
	_corpo.add_child(luz)

# A casca do tronco, menos a porta.
func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	var oco := {}
	for c in Alvenaria.celulas_do_tronco(masmorra.planta):
		oco[c] = true
	var pra := _rumo()
	for x in range(-8, 9):
		for z in range(-8, 9):
			if x * x + z * z > Caracol.RAIO * Caracol.RAIO or oco.has(Vector2i(x, z)):
				continue
			var na_porta := absi(x * pra.z) + absi(z * pra.x) <= 1 and x * pra.x + z * pra.z > 0
			for y in range(-2, ALTO):  # e um pouco pra baixo: o chão em volta pode descer um degrau
				if not na_porta or y >= PORTA_ALTA:
					lista.append(celula + Vector3i(x, y, z))
	return lista

func caixa() -> AABB:
	return AABB(position - Vector3(7, 0, 7), Vector3(14, 16, 14))

func ajustar_alcance() -> void:
	pass

func texto_acao() -> String:
	return ""

func golpear(_item: StringName, _quem: Jogador = null) -> String:
	Sons.golpe("arvore", position, false)
	return "Esta árvore é velha demais: machado nenhum entra"

func _tem_vida() -> bool:
	return true
