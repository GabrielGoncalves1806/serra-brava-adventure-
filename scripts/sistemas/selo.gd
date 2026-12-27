extends MultiMeshInstance3D
class_name Selo
# O que se vê da pedra selada: a runa acesa em cima de cada vão, a que brilha onde se bate, e a onda que corre as paredes quando o selo cai.

const AVISO := "Pedra selada. Só solta quando o chefe daqui cair"
const PRA_SEMPRE := "A sala do chefe não se quebra nunca"
const DURA_S := 0.75
const RUNAS := 260          # na queda do selo
const CORRE := 13.0         # m/s da onda
const ESPERA_S := 0.35      # entre uma fala e outra: quem segura o botão não vira metralhadora

static var _tinta: ShaderMaterial
static var _falou_em := -1.0

var _t := 0.0
var _ate := 0.0

# runas: [{onde, face, em (s), dura, sobe}]; dura negativa = não apaga
func _init(runas: Array[Dictionary]) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.94
	multimesh.mesh = q
	multimesh.instance_count = runas.size()
	for i in runas.size():
		var r := runas[i]
		var face := Vector3(r["face"])
		multimesh.set_instance_transform(i, Transform3D(_de_pe(face), r["onde"] + face * 0.02))
		multimesh.set_instance_custom_data(i, Color(r["em"], r["dura"], r["sobe"], 0))
		_ate = maxf(_ate, r["em"] + r["dura"]) if r["dura"] > 0 else INF
	if _tinta == null:
		_tinta = ShaderMaterial.new()
		_tinta.shader = load("res://scripts/sistemas/selo.gdshader")
	material_override = _tinta.duplicate()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = 1 | Mundo.SEM_SOL

# Uma de cada lado de todo vão: enquanto estiverem acesas, a pedra não cede.
static func dos_vaos(da: Masmorra) -> Selo:
	var runas: Array[Dictionary] = []
	for v in da.planta.portas:
		var alto: float = Alvenaria.VAO.get(v.liga, Alvenaria.VAO_COMUM).y + 0.75
		for lado: int in [-1, 1]:
			var face := Lote.girar(Vector3i(v.lado.x, 0, v.lado.y) * lado, da.giro)
			var onde := Vector3(da.no_mundo(Alvenaria.centro_do_vao(v))) + Vector3(0.5, alto, 0.5) + Vector3(face) * 1.5
			runas.append({"onde": onde, "face": face, "em": 0.0, "dura": -1.0, "sobe": 0.0})
	return Selo.new(runas)

static func _de_pe(face: Vector3) -> Basis:
	var cima := Vector3.UP if absf(face.y) < 0.5 else Vector3.FORWARD
	return Basis(cima.cross(face), cima, face)

func _process(dt: float) -> void:
	_t += dt
	(material_override as ShaderMaterial).set_shader_parameter("agora", _t)
	if _t > _ate:
		queue_free()

# Tentaram quebrar, pôr ou molhar aqui. Devolve o que dizer. p = a célula, face = o lado que se vê.
static func negar(mundo: Mundo, p: Vector3i, face: Vector3i) -> String:
	var m: Masmorra = Jogo.masmorras.em(p) if Jogo.masmorras != null else null
	if Jogo.tempo - _falou_em >= ESPERA_S or Jogo.tempo < _falou_em:
		_falou_em = Jogo.tempo
		var onde := Vector3(p) + Vector3.ONE * 0.5 + Vector3(face) * 0.5
		if mundo.is_inside_tree():
			mundo.add_child(Selo.new([{"onde": onde, "face": face if face != Vector3i.ZERO else Vector3i.UP, "em": 0.0, "dura": DURA_S, "sobe": 0.0}] as Array[Dictionary]))
		Sons.tocar("selo", onde)
	return PRA_SEMPRE if m != null and not m.estado.selada() else AVISO

# O chefe caiu: a onda sai de `de` e vai acendendo as paredes das salas em volta, e cada runa se solta da pedra e some.
static func cair(da: Masmorra, de: Vector3) -> void:
	Sons.tocar("selo_cai", de)
	var sorte := RandomNumberGenerator.new()
	var runas: Array[Dictionary] = []
	var perto: Array[int] = [Planta.CHEFE, Planta.CHEFE, Planta.CHEFE, Planta.CENTRO]
	for tentativa in RUNAS * 8:
		if runas.size() >= RUNAS:
			break
		var m := da.miolo(perto[tentativa % 4])
		var c := Vector3i((m.position + Vector3(sorte.randf(), sorte.randf(), sorte.randf()) * m.size).floor())
		var face: Vector3i = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.UP][sorte.randi() % 5]
		var eixo := face.abs().max_axis_index()
		if da.planta.livre and da._mundo.solido(c):  # na sala redonda, o canto da caixa é pedra
			continue
		while da._mundo.bloco(c) == Mundo.Bloco.AR and m.grow(1.0).has_point(Vector3(c) + Vector3.ONE * 0.5):  # até a parede daquele lado
			c -= face
		if not da._mundo.solido(c) or absf(Vector3(c)[eixo] - m.get_center()[eixo]) > m.size[eixo] / 2.0 + 1.5:
			continue
		var onde := Vector3(c) + Vector3.ONE * 0.5 + Vector3(face) * 0.5
		runas.append({"onde": onde, "face": face, "em": de.distance_to(onde) / CORRE, "dura": sorte.randf_range(1.6, 2.4), "sobe": sorte.randf_range(0.5, 1.4)})
	if da.is_inside_tree():
		da.add_child(Selo.new(runas))
