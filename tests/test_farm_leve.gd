extends RefCounted
# O peso das máquinas novas (tarefa A20): quem faz sombra é pouco, e o miúdo some de longe.

const Campo := preload("res://tests/campo_da_farm.gd")
const COM_SOMBRA := {"quebrador": 3, "colocador": 3, "funil": 2, "filtro": 3}  # corpo, braço e ferramenta; corpo, lança e coisa; corpo e fole; corpo, porta e o que passa em cima

func test_so_o_grande_faz_sombra_e_o_miudo_some_de_longe() -> bool:
	var campo := Campo.new()
	await campo.abrir()
	var certo := []
	var x := 1
	for id: String in COM_SOMBRA:
		var e := campo.construir(StringName(id), Vector3i(x, 0, 5))
		x += 3
		var peca: RefCounted = Jogo.fabrica.peca(e)
		if peca is Quebrador:
			peca.inserir(&"machado4", 1)
		elif peca is Colocador:
			peca.inserir(&"muda_arvore", 20)
		elif peca is Filtro:
			peca.escolhido = &"madeira"
			peca.inserir(&"madeira", 1)
		for i in 20:
			await Engine.get_main_loop().process_frame
		var fazem := 0
		for m: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null or m.get_parent().get_parent() is Engenho or m.get_parent() is Engenho:  # o mastro do fio é de todas
				continue
			if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				fazem += 1
			elif m.visibility_range_end <= 0.0 or m.visibility_range_end > 40.0:
				certo.append(false)
		if fazem > COM_SOMBRA[id]:
			print(id, " tem ", fazem, " peças com sombra")
		certo.append(fazem <= COM_SOMBRA[id])
	campo.fechar()
	return Campo.certo(certo)

# Oito quebradores postos juntos não batem no mesmo quadro.
func test_cada_maquina_no_seu_compasso() -> bool:
	var comecos := {}
	for x in 8:
		comecos[Quebrador.new(Vector3i(100 + x * 3, 40, 100), 0)._olha_em] = true
	return Campo.certo([comecos.size() >= 4, comecos.keys().all(func(s: float) -> bool: return s >= 0.0 and s < Braco.OLHA_S)])
