extends RefCounted
# Desmaiar com um amigo na ilha: não para o outro, o corpo diz de quem é, e o outro pode levar as coisas. Nada some nem dobra.

const Dois := preload("res://tests/dois_jogos.gd")
const Coisas := preload("res://tests/test_coisas_na_rede.gd")
const TUDO := [&"madeira", &"cobre", &"pedra", &"machado2"]

var t := Coisas.new()

func _tem(inv: Inventario) -> Dictionary:
	var d := {}
	for id: StringName in TUDO:
		d[String(id)] = inv.contar(id)
	return d

func _no_corpo(c: Caido) -> Dictionary:
	var d := {}
	for s: Dictionary in c.tem:
		d[String(s["id"])] = s["n"]
	return d

func test_o_corpo_de_cada_um() -> bool:
	var p := t._abrir()
	var j := Jogo.jogador
	j.set_physics_process(false)
	Jogo.tempo = 60.0
	var b := Vector3i(150, Jogo.mundo.altura(150, 128), 128)
	t._terreiro(b)
	for i: int in j.inventario.guardam():
		j.inventario.slots[i] = null
	j.inventario.adicionar(&"cobre", 20)
	j._pular_pra(Vector3(b) + Vector3(-3.5, 0, 0.5))
	var avisos := []
	var ouve := func(texto: String) -> void: avisos.append(texto)
	Eventos.aviso.connect(ouve)
	var dois := Dois.new()
	Opcoes.mudar("nome_junto", "Beto")
	var certo := [dois.hospedar()]
	Opcoes.mudar("nome_junto", "")
	dois.abrir("visita_e_desmaia", {"nome": "Ana", "numero": "ana", "onde_cai": t._texto(b + Vector3i(3, 0, 0))})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("desmaio: ", certo)
		Eventos.aviso.disconnect(ouve)
		dois.fechar()
		t._fechar(p)
		return false
	var a: Amigo = Junto.corpos.amigos.values()[0]
	var m := Junto.mochilas.de(a.id)
	for par: Array in [[&"machado2", 1], [&"madeira", 10], [&"pedra", 1]]:
		m.adicionar(par[0], par[1])
	# ela desmaia com a mochila aberta e um item no mouse
	certo.append(await dois.ate(func() -> bool: return Jogo.caidos.lista.size() == 1))
	var c: Caido = Jogo.caidos.lista[0]
	certo.append(_no_corpo(c) == {"madeira": 5} and _tem(m) == {"madeira": 5, "cobre": 0, "pedra": 1, "machado2": 1} and m.preso == null)
	certo.append(c.position.distance_to(Vector3(b) + Vector3(3.5, 0, 0.5)) < 3.0 and c.texto_acao() == "Pegar as coisas de Ana")
	certo.append(avisos.has("Ana desmaiou") and Jogo.caidos.marcas()[0]["nome"] == "Coisas de Ana" and Jogo.caidos.minhas().is_empty())
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(Jogo.caidos.salvar()))
	certo.append(not Visita.retrato("ana")["sistemas"].has("caidos"))  # no retrato o corpo iria com o número dela
	certo.append(await dois.ate(func() -> bool: return dois.pronto()))
	# eu pego as dela, e desmaio: ela pega as minhas
	j._pular_pra(c.position + Vector3(1.0, 0, 0))
	Pedidos.aplicar({"tipo": &"interagir", "alvo": {"objeto": c}, "item": j.mao(), "quem": j}, j.interacao._aplicar_pedido)
	certo.append(j.inventario.contar(&"madeira") == 5 and Jogo.caidos.lista.is_empty() and avisos.has("Você pegou as coisas de Ana"))
	j._pular_pra(Vector3(b) + Vector3(0.5, 0, 3.5))
	j.renascer()
	certo.append(Jogo.caidos.lista.size() == 1 and _no_corpo(Jogo.caidos.lista[0]) == {"madeira": 2, "cobre": 10} and Jogo.caidos.minhas().size() == 1)
	certo.append(await dois.ate(func() -> bool: return Jogo.caidos.lista.is_empty()))
	await dois.passar(0.3)
	certo.append(avisos.has("Ana pegou suas coisas") and _tem(m) == {"madeira": 7, "cobre": 10, "pedra": 1, "machado2": 1} and _tem(j.inventario) == {"madeira": 3, "cobre": 10, "pedra": 0, "machado2": 0})
	m.adicionar(&"carvao_pedra", 1)
	var dele: Dictionary = await dois.contou()
	certo.append(dele.get("acordou_longe") == true and dele.get("vida") == 100.0 and dele.get("fechou") == true and dele.get("andava") == true)
	certo.append(dele.get("meu") == "Pegar suas coisas" and dele.get("dele") == "Pegar as coisas de Beto" and dele.get("sumiu") == true)
	certo.append(dele.get("tem") == JSON.parse_string(JSON.stringify(_tem(m))))
	certo.append(dele.get("avisos", []).any(func(s: String) -> bool: return s.contains("Suas coisas ficaram a")) and dele.get("avisos", []).has("Beto pegou suas coisas") and dele.get("avisos", []).has("Beto desmaiou"))
	# o corpo dela, guardado na partida, continua sendo dela
	Jogo.caidos.carregar(salvo)
	certo.append(Jogo.caidos.lista[0].de == "Ana" and Jogo.caidos.pra("ana")[0][1] == "" and Jogo.caidos.pra("outro")[0][1] == "Ana")
	Eventos.aviso.disconnect(ouve)
	if certo.has(false):
		print("desmaio: ", certo, avisos, _tem(m), _tem(j.inventario), " lá ", dele)
	dois.fechar()
	t._fechar(p)
	return not certo.has(false)
