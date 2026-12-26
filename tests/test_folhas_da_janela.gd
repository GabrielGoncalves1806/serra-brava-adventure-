extends RefCounted
# W9: a folha da janela encosta em parede. Sem parede do lado, não tem folha; na mão, ela é presa no caixilho.

func _janela(direita: int, esquerda: int) -> AABB:
	var v := PackedByteArray()
	v.resize(27)
	v[13] = Formas.JANELA + 2  # a rua é +z, e a parede vai no x
	v[14] = direita
	v[12] = esquerda
	return _tamanho(Formas.molde(v))

func _tamanho(m: Molde) -> AABB:
	var a := AABB(m.pontos[0], Vector3.ZERO)
	for p in m.pontos:
		a = a.expand(p)
	return a

func test_so_onde_tem_parede() -> bool:
	var certo := true
	for caso: Array in [[Mundo.Bloco.TABUA, Mundo.Bloco.TIJOLO, true, true], [Mundo.Bloco.AR, Mundo.Bloco.TABUA, false, true], [Mundo.Bloco.TRONCO, Mundo.Bloco.AR, true, false], [Mundo.Bloco.AR, Mundo.Bloco.AR, false, false], [Formas.PILAR, Mundo.Bloco.BARRO, false, true], [Formas.VIDRO, Mundo.Bloco.TABUA, false, true]]:
		var a := _janela(caso[0], caso[1])
		if (a.end.x > 1.3) != caso[2] or (a.position.x < -0.3) != caso[3]:
			print("   ", caso, " vai de ", a.position.x, " a ", a.end.x)
			certo = false
	return certo

# Fina como uma janela, e sem um pedaço longe do outro: cada fatia da largura tem madeira.
func test_na_mao_e_uma_peca_so() -> bool:
	var m := Amostra.molde(&"janela")
	var a := _tamanho(m)
	if a.size.z > 0.25 or a.size.x < 1.5:
		print("   tamanho ", a.size)
		return false
	for k in range(-94, 95, 2):
		var x := k / 100.0
		var tem := false
		for i in range(0, m.pontos.size(), 3):
			var xs := [m.pontos[i].x, m.pontos[i + 1].x, m.pontos[i + 2].x]
			if xs.min() <= x and xs.max() >= x and xs.max() - xs.min() > 0.02:
				tem = true
				break
		if not tem:
			print("   nada em x = ", x)
			return false
	return true
