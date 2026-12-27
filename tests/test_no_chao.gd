extends RefCounted
# O item solto no chão (tarefa O6): do tamanho certo, deitado se é comprido, sem entrar no chão, e reluzindo só se é de metal e tem luz.

const DT := 1.0 / 60.0

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _solto(id: StringName) -> NoChao:
	var n := NoChao.new(Modelos.item(id))
	Engine.get_main_loop().root.add_child(n)
	n._falta = INF
	return n

# A caixa dele agora, contada do chão em que está.
func _caixa(n: NoChao) -> AABB:
	return n.transform * n._corpo.transform * n.peca.transform * n.peca.mesh.get_aabb()

func test_nenhum_item_entra_no_chao_nem_sai_do_tamanho() -> bool:
	for id: String in Dados.itens:
		var n := _solto(StringName(id))
		var menor := INF
		for k in 200:
			n.passar(DT, false)
			menor = minf(menor, _caixa(n).position.y)
		var tam := n.peca.transform.basis.get_scale().x * n.peca.mesh.get_aabb().get_longest_axis_size()
		n.free()
		if menor < 0.03 or menor > 0.3 or tam < NoChao.LARGO - 0.001 or tam > NoChao.COMPRIDO + 0.001:
			print("   ", id, " a ", menor, " do chão, com ", tam)
			return false
	return true

func test_comprido_deita_e_o_resto_fica_de_pe() -> bool:
	var certo := []
	for id: StringName in [&"espada_ferro", &"espada_cobre", &"machado1", &"picareta4", &"lanca", &"tocha", &"flecha"]:
		var n := _solto(id)
		certo.append(absf((n._corpo.transform * n.peca.transform).basis.y.normalized().y) < 0.4)
		n.free()
	for id: StringName in [&"bau", &"terra", &"armadura_ferro", &"lampiao", &"cristal"]:
		var n := _solto(id)
		certo.append((n._corpo.transform * n.peca.transform).basis.y.normalized().y > 0.99)
		n.free()
	return _certo(certo)

func test_cai_tomba_quica_e_para() -> bool:
	var n := _solto(&"madeira")
	for k in 20:
		n.passar(DT, true)
	var tombou := absf(n._tomba) > 1.0
	n.bater(7.0)
	var alto := 0.0
	var quiques := 0
	for k in 200:
		var antes := n._sobe
		n.passar(DT, false)
		alto = maxf(alto, n._alto)
		quiques += int(antes < 0.0 and n._sobe > 0.0)
	var certo := [tombou, alto > 0.15 and alto < 0.6, quiques >= 1, n._alto == 0.0, absf(n._tomba) < 0.01]
	n.free()
	return _certo(certo, [alto, quiques])

func test_so_o_metal_reluz_e_so_com_luz() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var j := Jogo.jogador
	for k: int in [Inventario.SEGUNDA, Inventario.CINTURA]:
		j.inventario.slots[k] = null
	var certo := []
	for caso: Array in [[&"lingote_ferro", 60.0, true], [&"espada_ferro", 60.0, true], [&"madeira", 60.0, false], [&"lingote_ferro", 430.0, false]]:
		Jogo.tempo = caso[1]
		var d := Jogo.drops.soltar(caso[0], 1, j.corpo.position + Vector3(0, 0.5, 2), 999.0)
		var viu := false
		for k in 500:
			d._visual.passar(DT, false)
			viu = viu or d._visual._reflexo != null and d._visual._reflexo.visible
		certo.append(viu == caso[2])
		d.free()
	p.free()
	return _certo(certo)

func test_flecha_fincada_fica_parada_e_volta_a_ser_item() -> bool:
	var d := Drop.new()
	d.configurar(&"flecha", 1, 0.0)
	d.fincar(Vector3.FORWARD, Vector3i.ZERO)
	var certo := [d._visual.peca.transform.basis.get_scale().is_equal_approx(Vector3.ONE), d._visual._corpo.transform == Transform3D.IDENTITY]
	d.soltar()
	certo.append_array([not d.fincado, d.find_children("*", "NoChao", true, false).size() <= 1, d._visual.peca.mesh != null and d._visual.get_parent() == d])
	d.free()
	return _certo(certo)
