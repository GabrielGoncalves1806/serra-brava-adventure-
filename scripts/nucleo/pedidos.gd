extends RefCounted
class_name Pedidos

const SO_PASSEIO := "Isto ainda não dá pra fazer na ilha do amigo"
const FOLGA := 1.0  # m a mais pro amigo: quem hospeda o vê 0,15 s atrás de onde ele já está

static var viaja: Array[StringName] = [&"arrumar", &"levar", &"comer", &"quebrar", &"colocar", &"largar", &"golpear", &"peca", &"interagir", &"arar", &"semear", &"fabricar", &"resgatar", &"marcador", &"desmaiar"]  # os que já valem na ilha do amigo. Abre um a cada tarefa da rede
const NA_HORA := [&"arrumar", &"levar", &"quebrar", &"colocar", &"largar", &"golpear", &"peca", &"desmaiar"]  # quem visita faz a mesma conta aqui, sem esperar a resposta. O que quebra, cai ou se ergue é a exceção: espera quem hospeda

# Este pedido já vale na ilha do amigo? Do `levar`, por enquanto, só da mochila pra ela mesma ou pro chão; bicho, dungeon, máquina e baú, ainda não.
static func vale_la(pedido: Dictionary) -> bool:
	match pedido.get("tipo"):
		&"levar":
			return &"levar" in viaja and pedido.has("de") and pedido.has("pra") and pedido["de"].has("slot") and (pedido["pra"].has("slot") or pedido["pra"].has("chao"))
		&"golpear", &"interagir", &"semear":
			return pedido["tipo"] in viaja and _coisa_vale(pedido["tipo"], pedido.get("alvo", {}))
	return pedido.get("tipo") in viaja

static func _coisa_vale(tipo: StringName, alvo: Dictionary) -> bool:
	var no: Variant = alvo.get("objeto")
	if not is_instance_valid(no):  # pela rede ele pode ter sumido entre a mira e o aperto
		return false
	if tipo == &"interagir" and no is Caido:
		return true
	if alvo.has("bicho") or not no is ObjetoMundo or no is MovelDeMasmorra:
		return false
	if tipo != &"interagir" or not no is Estrutura:
		return true
	var e := no as Estrutura
	return e.tipo in ["canteiro", "parede_porta", "cama"] or e is Porta or e.dados().has("parede")

# Sozinho e hospedando, o pedido é atendido na hora. A validação fica no mesmo lugar.
static func aplicar(pedido: Dictionary, executar: Callable) -> String:
	if not Jogo.mando:  # a ilha é de outro: quem atende é quem hospeda
		return Junto.pedidos.mandar(pedido, executar) if vale_la(pedido) else SO_PASSEIO
	return atender(pedido, executar)

# A conferência e a execução, nesta máquina.
static func atender(pedido: Dictionary, executar: Callable) -> String:
	var quem: Variant = pedido.get("quem")
	if not is_instance_valid(quem) or not quem is Jogador or quem.corpo == null:
		return "Jogador inválido"
	var tipo: StringName = pedido.get("tipo", &"")
	if tipo not in [&"quebrar", &"colocar", &"golpear", &"interagir", &"arar", &"semear", &"largar", &"ligar", &"guardar", &"retirar", &"bau", &"marcador", &"peca", &"melhorar", &"escolher", &"desligar", &"barco", &"atirar", &"pescar", &"portal", &"fabricar", &"abrir", &"levar", &"organizar", &"guardar_perto", &"arrumar", &"comer", &"resgatar", &"desmaiar"]:
		return "Pedido inválido"
	if tipo == &"arrumar":  # dentro da própria mochila: não depende do que está na mão
		return _conferir_arrumacao(pedido, quem, executar)
	if tipo == &"desmaiar":  # quem sabe da vida de cada um é o aparelho dele
		return String(executar.call(pedido))
	if tipo == &"resgatar":
		return String(executar.call(pedido)) if pedido.get("que") is String else "Pedido inválido"
	if typeof(pedido.get("item")) != TYPE_STRING_NAME or pedido["item"] != quem.mao():
		return "Item errado"
	if tipo == &"comer":
		return String(executar.call(pedido)) if Dados.item(pedido["item"]).has("food") else "Isso não é comida"
	if tipo in [&"largar", &"barco", &"guardar_perto"]:  # os baús quem acha é a Despensa, perto de quem pede; onde o barco cai quem escolhe é o Barcos, pertinho de quem pede
		return String(executar.call(pedido))
	if tipo == &"fabricar":  # só o que ele conhece; a mesa e os baús quem vê é a Despensa, perto dele
		if typeof(pedido.get("receita")) != TYPE_STRING or not Jogo.receitas.has(pedido["receita"]):
			return "Pedido inválido"
		return String(executar.call(pedido))
	if tipo == &"levar":
		return _conferir_carreto(pedido, quem, executar)
	if tipo in [&"abrir", &"organizar"]:  # um baú
		var bau: Estrutura = Jogo.construcao.em(pedido["celula"]) if typeof(pedido.get("celula")) == TYPE_VECTOR3I else null
		if bau == null or not Jogo.fabrica.peca(bau) is Bau:
			return "Pedido inválido"
		if bau.position.distance_to(quem.corpo.position) > Interacao.ALCANCE + 1.0 + _folga(quem) + bau.pra_encostar():
			return "Longe demais"
		return String(executar.call(pedido))
	if tipo == &"atirar":
		var de: Variant = pedido.get("de")
		if not Arco.e_arco(pedido["item"]) or typeof(de) != TYPE_VECTOR3 or not de.is_finite() or de.distance_to(quem.corpo.position) > 4.0 + _folga(quem) \
				or not Dados.item(pedido.get("flecha", &"")).has("flecha") or pedido.get("forca", 0.0) <= 0.0 or pedido["forca"] > 1.0:
			return "Pedido inválido"
		return String(executar.call(pedido))
	if tipo == &"pescar":
		var onde: Variant = pedido.get("onde")
		if not Pesca.e_vara(pedido["item"]) or typeof(onde) != TYPE_VECTOR3 or not onde.is_finite() or not (Peixes.PEIXES.has(pedido.get("presa")) or Peixes.DIZ.has(pedido.get("presa"))):
			return "Pedido inválido"
		if onde.distance_to(quem.corpo.position) > Pesca.LONGE + 1.0 + _folga(quem):
			return "Longe demais"
		return String(executar.call(pedido))
	if tipo == &"marcador":
		return _conferir_marcador(pedido, executar)
	if tipo == &"ligar":
		return _conferir_fio(pedido, quem, executar)
	if tipo == &"peca":
		if typeof(pedido.get("celula")) != TYPE_VECTOR3I or not Peca.e_peca(pedido["item"]):
			return "Pedido inválido"
		if (Vector3(pedido["celula"]) + Vector3.ONE * 1.5).distance_to(quem.corpo.position) > Encaixe.ALCANCE + 3.0 + _folga(quem):
			return "Longe demais"
		return String(executar.call(pedido))
	if tipo == &"desligar":
		var quadro: Estrutura = Jogo.construcao.em(pedido["celula"]) if typeof(pedido.get("celula")) == TYPE_VECTOR3I else null
		if quadro == null or quadro.tipo != "quadro_forca" or not Rede.tem_chave(pedido.get("que", "")) or typeof(pedido.get("sim")) != TYPE_BOOL:
			return "Pedido inválido"
		return String(executar.call(pedido)) if quadro.position.distance_to(quem.corpo.position) <= Interacao.ALCANCE + 1.0 + _folga(quem) else "Longe demais"
	if tipo == &"portal":
		return _conferir_portal(pedido, quem, executar)
	if tipo in [&"guardar", &"retirar", &"bau", &"melhorar", &"escolher"]:
		var e: Estrutura = Jogo.construcao.em(pedido["celula"]) if typeof(pedido.get("celula")) == TYPE_VECTOR3I else null
		if e == null or Jogo.fabrica.peca(e) == null:
			return "Pedido inválido"
		if tipo == &"bau":
			if not Jogo.fabrica.peca(e) is Bau or not int(pedido.get("slot", -1)) in (quem.inventario.guardam() if pedido.get("como") == &"pro_bau" else range(Inventario.BAU)):
				return "Pedido inválido"
		elif tipo == &"escolher":
			if not Jogo.fabrica.peca(e) is Filtro or typeof(pedido.get("que")) != TYPE_STRING_NAME:
				return "Pedido inválido"
		elif tipo != &"melhorar" and (typeof(pedido.get("que")) != TYPE_STRING_NAME or int(pedido.get("n", 0)) < 1 or pedido.get("onde") not in [&"", &"entra", &"fogo", &"sai"]):
			return "Pedido inválido"
		var ate := Moinho.LONGE + _folga(quem) if tipo == &"guardar" and e is TorreDoMoinho else Interacao.ALCANCE + 1.0 + _folga(quem) + e.pra_encostar()
		if e.position.distance_to(quem.corpo.position) > ate:
			return "Longe demais"
		return String(executar.call(pedido))
	var alvo: Dictionary = pedido.get("alvo", {})
	var celula: Variant = pedido.get("celula")
	var face: Variant = pedido.get("face")
	if tipo in [&"quebrar", &"colocar", &"arar"]:
		if typeof(celula) != TYPE_VECTOR3I or typeof(face) != TYPE_VECTOR3I:
			return "Pedido inválido"
		if absi(face.x) + absi(face.y) + absi(face.z) != 1:
			return "Pedido inválido"
		if tipo == &"arar" and face != Vector3i.UP:
			return "Só dá pra plantar na terra"
		if not Mundo.dentro(celula):
			return "Pedido inválido"
		if tipo == &"colocar" and (typeof(pedido.get("giro", 0)) != TYPE_INT or pedido.get("giro", 0) < 0 or pedido.get("giro", 0) > 255):  # vira número de bloco
			return "Pedido inválido"
		if tipo == &"colocar" and not Mundo.dentro(celula + face):
			return "Longe demais"
		if (Vector3(celula) + Vector3.ONE * 0.5).distance_to(quem.corpo.position + Vector3.UP) > Jogador.ALCANCE + _folga(quem):
			return "Longe demais"
	elif tipo == &"golpear" and alvo.has("bicho"):
		var bicho: Animal = alvo["bicho"]
		if not is_instance_valid(bicho) or bicho.is_queued_for_deletion():
			return "Pedido inválido"
		var falta: Vector3 = bicho.corpo.position - quem.corpo.position
		if Vector2(falta.x, falta.z).length() - bicho.corpo.largura / 2.0 > Acoes.alcance_em_bicho(pedido["item"]) + _folga(quem):
			return "Longe demais"
	elif tipo in [&"golpear", &"semear"]:
		if not is_instance_valid(alvo.get("objeto")) or typeof(celula) != TYPE_VECTOR3I or not Mundo.dentro(celula):
			return "Pedido inválido"
		if (Vector3(celula) + Vector3.ONE * 0.5).distance_to(quem.corpo.position + Vector3.UP) > Jogador.ALCANCE + _folga(quem):
			return "Longe demais"
	else:
		var objeto: Node3D = alvo.get("objeto")
		if not is_instance_valid(objeto) or objeto.is_queued_for_deletion():
			return "Pedido inválido"
		var alcanca: bool = Barcos.alcanca(quem, objeto) if objeto is Barco else Caidos.alcanca(quem, objeto) if objeto is Caido \
			else objeto.position.distance_to(quem.corpo.position) < Interacao.ALCANCE + _folga(quem)
		if not alcanca:
			return "Longe demais"
	return String(executar.call(pedido))

static func _folga(quem: Jogador) -> float:
	return FOLGA if quem is Amigo else 0.0

# Hospedando: quem executa o pedido que veio pela rede. Inválido = este ainda não vale.
static func quem_faz(pedido: Dictionary, quem: Jogador) -> Callable:
	var tipo: StringName = pedido["tipo"]
	if not vale_la(pedido):
		return Callable()
	if tipo in [&"arrumar", &"comer", &"levar", &"fabricar", &"resgatar"]:
		return {&"resgatar": quem.interacao._resgatar, &"arrumar": quem.interacao._arrumar, &"comer": quem.interacao._comer, &"levar": Carreto.levar, &"fabricar": Despensa.fabricar}[tipo]
	if tipo == &"desmaiar":
		return quem._cair
	if tipo == &"marcador":
		return Jogo.mapa._aplicar_pedido
	if tipo in [&"quebrar", &"colocar", &"golpear", &"peca"]:
		return quem.acoes._aplicar_pedido
	return quem.interacao._aplicar_pedido if tipo in [&"interagir", &"largar", &"arar", &"semear"] else Callable()

static func _conferir_arrumacao(pedido: Dictionary, quem: Jogador, executar: Callable) -> String:
	var ate := quem.inventario.slots.size()
	for onde: Variant in [pedido.get("slot"), pedido.get("pra")]:
		if typeof(onde) != TYPE_INT or onde < 0 or onde >= ate:
			return "Pedido inválido"
	if pedido.get("como") not in [&"clique", &"direito", &"fileira", &"mover", &"devolver", &"guardar_o_preso"]:
		return "Pedido inválido"
	return String(executar.call(pedido))

# Dentro da mochila de quem pede não há o que alcançar; baú e máquina têm que existir e estar perto.
static func _conferir_carreto(pedido: Dictionary, quem: Jogador, executar: Callable) -> String:
	if typeof(pedido.get("que")) != TYPE_STRING_NAME or typeof(pedido.get("n")) != TYPE_INT or pedido["n"] < 0:
		return "Pedido inválido"
	var e: Estrutura = Jogo.construcao.em(pedido["celula"]) if typeof(pedido.get("celula")) == TYPE_VECTOR3I else null
	var peca: RefCounted = Jogo.fabrica.peca(e) if e != null else null
	for ponta: String in ["de", "pra"]:
		var lugar: Variant = pedido.get(ponta)
		if typeof(lugar) != TYPE_DICTIONARY or not Carreto.existe(lugar, quem.inventario, peca, ponta == "pra"):
			return "Pedido inválido"
	if peca != null and e.position.distance_to(quem.corpo.position) > Interacao.ALCANCE + 1.0 + _folga(quem) + e.pra_encostar():
		return "Longe demais"
	return String(executar.call(pedido))

# O mapa é um papel: marca de qualquer distância, mas só dentro dele.
static func _conferir_marcador(pedido: Dictionary, executar: Callable) -> String:
	const TEM := {"lugar": TYPE_VECTOR3, "nome": TYPE_STRING, "cor": TYPE_INT, "a_vista": TYPE_BOOL}
	var dados: Dictionary = pedido["dados"]
	if pedido["como"] not in [&"criar", &"mudar", &"apagar"] or dados.keys().any(func(k: Variant) -> bool: return not TEM.has(k) or typeof(dados[k]) != TEM[k]) or dados.has("lugar") != (pedido["como"] == &"criar"):
		return "Pedido inválido"
	if pedido["como"] == &"criar":
		var lugar: Variant = dados.get("lugar")
		if typeof(lugar) != TYPE_VECTOR3 or not lugar.is_finite() or not Mundo.dentro(Vector3i(floori(lugar.x), 0, floori(lugar.z))):
			return "Fora do mapa"
	if (pedido["como"] == &"criar" or dados.has("nome")) and String(dados.get("nome", "")).strip_edges() == "":
		return "Falta o nome"
	if dados.has("cor") and (dados["cor"] < 0 or dados["cor"] >= Mapa.CORES.size()):
		return "Pedido inválido"
	return String(executar.call(pedido))

# celula e ate são as duas pontas. Só a segunda precisa estar perto: a primeira ficou presa lá atrás.
static func _conferir_fio(pedido: Dictionary, quem: Jogador, executar: Callable) -> String:
	for chave: String in ["celula", "ate"]:
		if typeof(pedido.get(chave)) != TYPE_VECTOR3I or Jogo.construcao.em(pedido[chave]) == null:
			return "Pedido inválido"
	if pedido["item"] != Fiacao.FIO:
		return "Item errado"
	if Jogo.construcao.em(pedido["ate"]).position.distance_to(quem.corpo.position) > Jogador.ALCANCE + 1.0 + _folga(quem):
		return "Longe demais"
	return String(executar.call(pedido))

static func _conferir_portal(pedido: Dictionary, quem: Jogador, executar: Callable) -> String:
	var e: Estrutura = Jogo.construcao.em(pedido["celula"]) if typeof(pedido.get("celula")) == TYPE_VECTOR3I else null
	if not Portais.e_portal(e):
		return "Pedido inválido"
	if pedido.get("como") == &"ir":
		var pra: Estrutura = Jogo.construcao.no_canto(pedido["pra"]) if typeof(pedido.get("pra")) == TYPE_VECTOR3I else null
		if not Portais.e_portal(pra) or pra == e:
			return "Esse portal não existe mais"
	elif pedido.get("como") == &"nome":
		if String(pedido.get("nome", "")) == "":
			return "Falta o nome"
	elif pedido.get("como") != &"chave" or typeof(pedido.get("ligar")) != TYPE_BOOL:
		return "Pedido inválido"
	if e.position.distance_to(quem.corpo.position) > Interacao.ALCANCE + 1.0 + _folga(quem) + e.pra_encostar():
		return "Longe demais"
	return String(executar.call(pedido))
