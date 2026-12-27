class_name Bolota
# A bola de fumaça e de vapor: umas poucas faces, claras em cima e escuras embaixo. Perto da câmera ela encolhe e some, pra nunca virar um disco na frente dos olhos.

static var _malha: ArrayMesh
static var _shader: Shader

# De raio 1. A da nuvem é a mesma.
static func malha() -> ArrayMesh:
	if _malha == null:
		var m := Malha.new()
		for t: Array in faces():
			m.triangulo(t[0], t[1], t[2], Color.WHITE)
		_malha = m.fechar()
	return _malha

# Um vinte faces torto, com o avesso pra dentro.
static func faces() -> Array:
	var f := (1.0 + sqrt(5.0)) / 2.0
	var p: Array[Vector3] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-f, f]:
			p.append_array([Vector3(a, b, 0), Vector3(0, a, b), Vector3(b, 0, a)])
	for k in p.size():
		p[k] = p[k].normalized() * [1.0, 0.88, 1.07, 0.94][k % 4]
	var saida := []
	for i in 12:
		for j in range(i + 1, 12):
			for k in range(j + 1, 12):
				if maxf(p[i].distance_to(p[j]), maxf(p[j].distance_to(p[k]), p[i].distance_to(p[k]))) < 1.3:  # aresta = 1,05
					var pra_fora := (p[k] - p[i]).cross(p[j] - p[i]).dot(p[i]) > 0.0
					saida.append([p[i], p[j], p[k]] if pra_fora else [p[i], p[k], p[j]])
	return saida

# perto = a quantos metros ela já está inteira; encolhe = de que tamanho fica quem está colado nela
static func material(perto: float, encolhe: float) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://scripts/sistemas/bolota.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("perto", perto)
	mat.set_shader_parameter("encolhe", encolhe)
	return mat
