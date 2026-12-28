extends RefCounted
class_name Encosto
# Onde uma reta encosta no desenho de um objeto. A caixa dele, mais larga, é pra mira de quem colhe e bate; a flecha crava no que se vê.

const MADEIRA := ["tronco", "raiz", "galho", "marca", "caule", "torrao", "coco"]  # o começo do nome das peças: na árvore só isto segura, e pela folha se passa
const MIOLO := 0.16      # m do meio da copa
const MIOLO_ATE := 0.85  # da altura dela
const METADE := 0.4      # m da flecha que entram na folha
const RECUA := 2.0       # m: a flecha anda aos pulos, e já pode estar dentro da copa; a folha se mede de fora

# Peça da casa conta por célula. Móvel de masmorra é alvo de flecha, e fica com a folga da caixa.
static func serve(o: ObjetoMundo) -> bool:
	return not o is Peca and not o is MovelDeMasmorra

# {} ou {longe, mexe}: a quantos metros, e se a peça é das que giram.
static func em(o: ObjetoMundo, de: Vector3, dir: Vector3) -> Dictionary:
	if o is Estrutura:
		return _nas_pecas(o, o, o.transform, de, dir, {})
	var onde := o.transform * o._corpo.transform
	var longe := _na_malha(Modelos.so_com(o.modelo, MADEIRA), onde, de, dir) if _e_pe(o) else _na_malha(o._corpo.mesh, onde, de, dir)
	if _e_pe(o):
		longe = minf(longe, _no_miolo(o, onde, de, dir))
	return {"longe": longe, "mexe": false} if longe < INF else {}

static func _e_pe(o: ObjetoMundo) -> bool:
	return o.dados().has("copa") or not o.tipo.ends_with("arbusto") and (o.tipo.begins_with("meia_") or o.tipo.begins_with("muda_"))

# Na árvore comum e no pinheiro o tronco desenhado acaba onde a copa começa. Quem mira no meio da copa acerta o que estaria ali dentro, e a flecha para com metade de fora.
static func _no_miolo(o: ObjetoMundo, onde: Transform3D, de: Vector3, dir: Vector3) -> float:
	var volta := onde.affine_inverse()
	var ponto := volta * de
	var rumo := volta.basis * dir  # sem normalizar: a conta sai em metros do mundo
	var plano := Vector2(rumo.x, rumo.z)
	if plano.length() < 0.01:
		return INF
	var longe := -Vector2(ponto.x, ponto.z).dot(plano) / plano.length_squared()
	var ali := ponto + rumo * longe
	if longe < 0.0 or Vector2(ali.x, ali.z).length() > MIOLO or ali.y < Modelos.so_com(o.modelo, MADEIRA).get_aabb().end.y or ali.y > o._corpo.mesh.get_aabb().end.y * MIOLO_ATE:
		return INF
	return clampf(_na_malha(o._corpo.mesh, onde, de - dir * RECUA, dir) - RECUA + METADE, 0.0, longe)

static func _nas_pecas(o: Estrutura, no: Node, onde: Transform3D, de: Vector3, dir: Vector3, melhor: Dictionary) -> Dictionary:
	for filho in no.get_children():
		if not filho is Node3D or not filho.visible or filho is Fogo or filho is Carga or filho == o._agua or filho == o._planta:
			continue
		var ali: Transform3D = onde * filho.transform
		var m := filho as MeshInstance3D
		if m != null and m.mesh != null and m.material_override == null:
			var longe := _na_malha(m.mesh, ali, de, dir)
			if longe < melhor.get("longe", INF):
				melhor = {"longe": longe, "mexe": no != o and not o is Porta}
		melhor = _nas_pecas(o, filho, ali, de, dir, melhor)
	return melhor

static func _na_malha(malha: Mesh, onde: Transform3D, de: Vector3, dir: Vector3) -> float:
	var formas := malha.generate_triangle_mesh() if malha != null else null
	if formas == null:
		return INF
	var volta := onde.affine_inverse()
	var bateu := formas.intersect_ray(volta * de, (volta.basis * dir).normalized())
	return de.distance_to(onde * (bateu["position"] as Vector3)) if not bateu.is_empty() else INF
