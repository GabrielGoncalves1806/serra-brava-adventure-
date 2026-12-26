extends RefCounted
# As armas e ferramentas (tarefa L51): cada uma tem o seu desenho, o cabo passa onde a mão fecha, e o comprimento é o que as poses contam.

# item -> [comprimento, alturas em que a mão fecha: na 3ª pessoa e na 1ª]
const NA_MAO := {
	&"machado1": [0.87, .125, .17], &"machado2": [0.85, .125, .17], &"machado3": [0.87, .125, .17], &"machado4": [0.91, .125, .17],
	&"picareta1": [0.88, .125, .17], &"picareta2": [0.86, .125, .17], &"picareta3": [0.86, .125, .17], &"picareta4": [0.86, .125, .17],
	&"arco": [1.28, .64, .64], &"enxada": [0.95, .125, .24], &"lanca": [1.73, .45, .14], &"tocha": [0.98, .2, .24],
	&"espada_cobre": [0.84, .125, .15], &"espada_bronze": [0.97, .125, .15], &"espada_ferro": [1.13, .125, .15]}

func test_cada_uma_com_o_seu_desenho() -> bool:
	var ja := {}
	var certo := true
	for id: StringName in NA_MAO:
		var pontos := Modelos.item(id).get_faces()
		var forma := hash(pontos)
		if ja.has(forma):
			print(id, " tem a mesma forma de ", ja[forma])
			certo = false
		ja[forma] = id
	return certo

func test_a_mao_fecha_no_cabo() -> bool:
	var certo := true
	for id: StringName in NA_MAO:
		for k in [1, 2]:
			var corte := _corte(Modelos.malha("arco_puxado") if id == &"arco" else Modelos.item(id), NA_MAO[id][k])  # o arco, sem a corda
			var fora := corte.get_center().length()
			if fora > 0.012 or corte.size.x < 0.035 or maxf(corte.size.x, corte.size.y) > 0.09:
				print(id, " a ", NA_MAO[id][k], " m: cabo a ", fora, " do lugar, com ", corte.size)
				certo = false
	return certo

func test_comprimento_das_poses() -> bool:
	var certo := true
	for id: StringName in NA_MAO:
		var caixa := Modelos.item(id).get_aabb()
		if absf(caixa.position.y) > 0.02 or absf(caixa.end.y - NA_MAO[id][0]) > 0.03:
			print(id, " vai de ", caixa.position.y, " a ", caixa.end.y)
			certo = false
	return certo

# O contorno do modelo na altura y, visto de cima.
func _corte(malha: Mesh, y: float) -> Rect2:
	var f := malha.get_faces()
	var corte := Rect2()
	var primeiro := true
	for t in range(0, f.size(), 3):
		for k in 3:
			var a := f[t + k]
			var b := f[t + (k + 1) % 3]
			if (a.y - y) * (b.y - y) < 0.0:
				var p := a.lerp(b, (y - a.y) / (b.y - a.y))
				corte = Rect2(p.x, p.z, 0, 0) if primeiro else corte.expand(Vector2(p.x, p.z))
				primeiro = false
	return corte
