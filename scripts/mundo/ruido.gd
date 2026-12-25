extends RefCounted
class_name Ruido
# Ruído suave pro mapa inteiro de uma vez: sorteia um valor a cada `passo` metros e interpola entre eles.

# lado × lado valores de 0 a 1, na ordem x + z * lado.
static func mapa(semente: int, passo: float, lado: int) -> PackedFloat32Array:
	var nos := int(lado / passo) + 2
	var grade := PackedFloat32Array()
	grade.resize(nos * nos)
	for j in nos:
		for i in nos:
			grade[i + j * nos] = Gerador._hash(semente, i, j)
	# onde cada coluna cai na grade, e quanto pesa o nó da direita
	var em := PackedInt32Array()
	var peso := PackedFloat32Array()
	em.resize(lado)
	peso.resize(lado)
	for k in lado:
		em[k] = int(k / passo)
		peso[k] = smoothstep(0.0, 1.0, k / passo - em[k])
	var saida := PackedFloat32Array()
	saida.resize(lado * lado)
	var linha := PackedFloat32Array()
	linha.resize(nos)
	var o := 0
	for z in lado:
		var de := em[z] * nos
		var v := peso[z]
		for i in nos:
			linha[i] = grade[de + i] + (grade[de + nos + i] - grade[de + i]) * v
		for x in lado:
			var a := linha[em[x]]
			saida[o] = a + (linha[em[x] + 1] - a) * peso[x]
			o += 1
	return saida
