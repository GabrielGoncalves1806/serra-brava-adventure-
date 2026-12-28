extends RefCounted
# O portal de pé (tarefa A28): as engrenagens giram pela conta dos dentes, o pistão segue a manivela, a tampa abre com a força que chega, a alavanca desce, e na Leve ele é magro.

const Campo := preload("res://tests/campo_da_farm.gd")

var campo := Campo.new()

func _vivo(e: Estrutura) -> PortalVivo:
	return e.find_children("*", "PortalVivo", true, false)[0]

# Dois portais, e um gerador que dá conta só do primeiro (4 de 6).
func _montar() -> Array[Estrutura]:
	await campo.abrir()
	var a := campo.construir(&"portal", Vector3i(2, 0, 2))
	var b := campo.construir(&"portal", Vector3i(12, 0, 2))
	Portais.de(a).nome = "Um"
	Portais.de(b).nome = "Outro"
	Jogo.fabrica.set_physics_process(false)
	campo.p.jogador._pular_pra(a.position + Vector3(0, 0, 4))
	campo.p.jogador.camera_rig._yaw = 0.0
	campo.p.jogador.camera_rig.seguir(a.position + Vector3(0, 1.6, 4), 1.0)
	campo.p.jogador.set_process(false)
	return [a, b]

func _gerador(e: Estrutura, x: int) -> void:
	var g := campo.construir(&"gerador", Vector3i(x, 0, 6))
	(Jogo.fabrica.peca(g) as Maquina).inserir(&"madeira", 50)
	Jogo.fabrica.ligar(g, e)

func _passar(v: PortalVivo, segundos: float) -> void:
	for k in int(segundos * 30.0):
		Jogo.fabrica.passo(1.0 / 30.0)
		v._process(1.0 / 30.0)

func test_gira_encaixado_e_abre() -> bool:
	var dois: Array[Estrutura] = await _montar()
	var v := _vivo(dois[0])
	var p := Portais.de(dois[0])
	var certo := []
	_passar(v, 1.0)
	certo.append_array([v.girou == 0.0, not v.boca.visible, not v.luz.visible, v.placa.text == "SEM DESTINO"])
	_gerador(dois[0], 6)
	_passar(v, 3.0)  # com energia e sem ter pra onde ir: roda de tampa fechada
	certo.append_array([v.girou > 0.1, p.aberto == 0.0, v.luz.visible, not p.trabalhando])
	p.destino = dois[1].celula
	_passar(v, 1.5)
	var meio := p.aberto
	certo.append_array([meio > 0.3 and meio < 0.6, v.boca.visible, v.placa.text == "OUTRO"])  # 4 de 6: abre a dois terços do passo
	_passar(v, 6.0)
	certo.append(p.aberto == 1.0)
	# dente com dente: a conta de cada uma sai do que andou a gigante
	var igual := func(a: float, b: float) -> bool: return absf(angle_difference(a, b)) < 0.002
	certo.append_array([igual.call(v.gigante.rotation.z, v.girou), igual.call(v.anel.rotation.z, -1.25 * v.girou), igual.call(v.manivela.rotation.z, -40.0 / 9.0 * v.girou),
		igual.call(PortalVivo.pequena_em(3, v.girou).basis.get_euler().z, 10.0 * v.girou)])
	# a biela tem sempre o mesmo comprimento, e o pistão só sobe e desce
	for k in 40:
		var t := PortalVivo.pistao(k * 0.3)
		certo.append(is_equal_approx((t["pino"] as Vector3).distance_to(t["cruzeta"]), PortalVivo.BIELA) and t["cruzeta"].x == PortalVivo.CRUZETA.x and t["cruzeta"].y > 1.5 and t["cruzeta"].y < 2.35)
	# a tampa fechada cobre o meio, e aberta fica na beirada
	for k in PortalVivo.FOLHAS:
		var perto := func(quanto: float) -> float: return (PortalVivo.folha_em(k, quanto) * Vector3.ZERO).distance_to(PortalVivo.MEIO)
		certo.append(perto.call(0.0) < 0.01 and perto.call(1.0) > 0.75)
	# alavanca pra baixo: para, fecha e apaga
	var de_pe := v.alavanca.rotation.x
	Jogo.fabrica.desligar(dois[0], true)
	_passar(v, 5.0)
	var parou := v.girou
	_passar(v, 1.0)
	certo.append_array([p.aberto == 0.0, not v.boca.visible, not v.luz.visible, de_pe < -2.0, absf(v.alavanca.rotation.x) < 0.01, absf(v.girou - parou) < 0.01])
	campo.fechar()
	return Campo.certo(certo)

static func _triangulos(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_index_len(i) / 3
	return n

# Quantos ele desenha, contando as oito de cada, e a caixa do corpo com a gigante.
func _peso() -> Array:
	var n := _triangulos(Obras.fixa(&"portal"))
	for comeco: String in Obras.VIVAS["portal"]:
		var m := Obras.viva(&"portal", comeco, Vector3.ZERO)
		if m.get_surface_count() == 0:
			print("peça viva vazia: ", comeco)
			return [99999, AABB()]
		n += _triangulos(m) * int({"pequena_": 8, "quente_": 8, "folha_a_": 4, "folha_b_": 4}.get(comeco, 1))
	return [n, Obras.fixa(&"portal").get_aabb().merge(Obras.viva(&"portal", "gigante_", Vector3.ZERO).get_aabb())]

func test_magro_na_leve_e_do_mesmo_tamanho() -> bool:
	await campo.abrir()
	var antes := Qualidade.nivel()
	Opcoes.mudar("qualidade", Qualidade.ALTA)
	var cheio := _peso()
	Opcoes.mudar("qualidade", Qualidade.LEVE)
	var magro := _peso()
	Opcoes.mudar("qualidade", antes)
	print("   portal: ", cheio[0], " e ", magro[0], " triângulos")
	var certo := [cheio[0] < 11200, magro[0] < 2700, (cheio[1].position - magro[1].position).length() < 0.08, (cheio[1].end - magro[1].end).length() < 0.08]
	certo.append(cheio[1].position.y > -0.001 and cheio[1].size.x < 3.02 and cheio[1].size.z < 1.06)
	# os eixos do código são os do modelo: a pequena e a manivela nascem em volta do próprio meio
	for par: Array in [["pequena_", PortalVivo.PEQUENA], ["gigante_", PortalVivo.MEIO], ["anel_", PortalVivo.MEIO], ["boca_", PortalVivo.MEIO], ["quente_", PortalVivo.PEQUENA]]:
		var meio := Obras.viva(&"portal", par[0], par[1]).get_aabb().get_center()
		certo.append(Vector2(meio.x, meio.y).length() < 0.02)
	campo.fechar()
	return Campo.certo(certo)

# A alavanca é a chave do quadro de força: a mesma conta, e vai no save.
func test_usa_seis_so_ligado() -> bool:
	var dois: Array[Estrutura] = await _montar()
	_gerador(dois[0], 6)
	for k in 3:  # o gerador ainda vai acender
		Jogo.fabrica.passo(0.05)
	var r := Jogo.fabrica.energia.rede(dois[0])
	var certo := [r.gera == 4, r.usa == 6, is_equal_approx(r.passo(), 4.0 / 6.0)]
	Jogo.fabrica.desligar(dois[0], true)
	Jogo.fabrica.passo(0.05)
	certo.append(Jogo.fabrica.energia.rede(dois[0]).usa == 0)
	certo.append(Jogo.fabrica.salvar()["desligadas"].size() == 1)
	campo.fechar()
	return Campo.certo(certo)
