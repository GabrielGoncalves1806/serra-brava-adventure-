extends MeshInstance3D
class_name Nuvens
# As nuvens: bolotas juntas, num desenho só, em roda de quem olha. Giram bem devagar, e a serra e as ilhas de longe passam na frente.

const QUANTAS := 9
const VOLTA := 2600.0  # s pra dar a volta no céu
const BASE := 0.30     # quanto a barriga da nuvem é achatada

func _init() -> void:
	var malha := Malha.new()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	for n in QUANTAS:
		var rumo := (n + sorte.randf_range(-0.3, 0.3)) * TAU / QUANTAS
		var longe := sorte.randf_range(230.0, 330.0)
		var meio := Vector3(cos(rumo) * longe, sorte.randf_range(75.0, 170.0), sin(rumo) * longe)
		var lado := Vector3(-sin(rumo), 0, cos(rumo))
		var tamanho := sorte.randf_range(15.0, 27.0)
		var bolas := sorte.randi_range(2, 4)
		for b in bolas * 2 - 1:  # uma fileira embaixo, e outra mais curta em cima dos vãos
			var em_cima := b >= bolas
			var x := (b - (bolas - 1) * 0.5 if not em_cima else b - bolas - (bolas - 2) * 0.5) * tamanho * 0.95 + sorte.randf_range(-0.15, 0.15) * tamanho
			var r := tamanho * sorte.randf_range(0.72, 1.0) * (0.92 if em_cima else 1.0 - 0.16 * absf(b - (bolas - 1) * 0.5))
			var onde := meio + lado * x + Vector3(0, tamanho * (0.5 if em_cima else 0.0), 0)
			var giro := Basis(Vector3.UP, sorte.randf() * TAU)
			for t: Array in Bolota.faces():
				var p := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
				for k in 3:
					var v: Vector3 = giro * t[k] * r
					p[k] = onde + Vector3(v.x, v.y * (0.85 if v.y > 0.0 else BASE), v.z)
				malha.triangulo(p[0], p[1], p[2], Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/mundo/nuvens.gdshader")
	mesh = malha.fechar(null, mat)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0  # a câmera do celular acaba antes delas

# A cada quadro. nevoa = até onde se vê neste lugar; fim = até onde a câmera desenha; sol = pra onde ele está.
func mostrar(neblina: Color, claro: float, poente: float, sol: Vector3, nevoa: float, fim: float, de: Vector3) -> void:
	position = de
	rotation.y = Jogo.tempo * TAU / VOLTA
	var m := mesh.surface_get_material(0) as ShaderMaterial
	m.set_shader_parameter("neblina", neblina)
	m.set_shader_parameter("claro", claro)
	m.set_shader_parameter("poente", poente)
	m.set_shader_parameter("sol", sol)
	m.set_shader_parameter("ar", lerpf(0.90, 0.10, smoothstep(75.0, 180.0, nevoa)))  # na mata e na nevasca mal se veem
	m.set_shader_parameter("fim", fim)
