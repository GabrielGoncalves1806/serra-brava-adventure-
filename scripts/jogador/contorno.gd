extends MeshInstance3D
class_name Contorno
# Arestas em volta do que está na mira.

const ALTA := 2.0      # m
const CINTA := 0.5
const COLADO := 0.75   # m da lente até a cinta: mais perto, só se veriam riscos soltos

func _ready() -> void:
	var linhas := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.08, 0.08, 0.08)
	linhas.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for a in 8:
		for e in 3:
			if a & (1 << e) == 0:
				for canto: int in [a, a | (1 << e)]:
					linhas.surface_add_vertex(Vector3(canto & 1, (canto >> 1) & 1, (canto >> 2) & 1))
	linhas.surface_end()
	mesh = linhas
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func mostrar(alvo: Dictionary) -> void:
	visible = not alvo.is_empty()
	if not visible:
		return
	var caixa: AABB = alvo.get("caixa", AABB(Vector3(alvo["bloco"]), Vector3.ONE))
	if alvo.has("bicho"):
		visible = not alvo["bicho"].dados().has("chefe")  # em volta de um gigante, é só uma gaiola
		caixa = (alvo["bicho"] as Animal).caixa()
	elif alvo["objeto"] != null:
		caixa = (alvo["objeto"] as ObjetoMundo).caixa()
		if caixa.size.y > ALTA and not alvo["objeto"] is Estrutura:  # a árvore inteira não cabe na tela: uma cinta no tronco, onde se mira
			caixa.position.y = clampf(alvo["bloco"].y + (1.0 - CINTA) / 2.0, caixa.position.y, caixa.end.y - CINTA)
			caixa.size.y = CINTA
			visible = not _colado(caixa)
	caixa = caixa.grow(0.004)
	position = caixa.position
	scale = caixa.size

func _colado(caixa: AABB) -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return false
	var lente := camera.global_position
	return lente.distance_to(lente.clamp(caixa.position, caixa.end)) < COLADO
