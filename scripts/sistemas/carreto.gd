extends RefCounted
class_name Carreto
# O pedido `levar`, atendido: tantos de um lugar pra outro, de uma vez só. O que não cabe nem sai de onde estava.
# Um lugar é {"slot": i} da mochila ou do corpo, {"bau": i}, {"maquina": onde} (o `onde` de Maquina.lugar, ou &""; com "sai", dali só se tira) ou {"chao": true}.

const CHEIO := "Isso não vai aí, ou já está cheio"

static func existe(lugar: Dictionary, mochila: Inventario, peca: RefCounted, destino: bool) -> bool:
	if lugar.has("slot"):
		return typeof(lugar["slot"]) == TYPE_INT and mochila._existe(lugar["slot"])
	if lugar.has("bau"):
		return peca is Bau and typeof(lugar["bau"]) == TYPE_INT and lugar["bau"] >= 0 and lugar["bau"] < (peca as Bau).slots.slots.size()
	if lugar.has("maquina"):  # do filtro nada se tira: ele só mostra o que se escolheu
		return peca != null and not peca is Bau and lugar["maquina"] in [&"", &"entra", &"fogo", &"sai"] and (destino or not peca is Filtro)
	return destino and lugar.has("chao")

static func levar(pedido: Dictionary) -> String:
	var quem: Jogador = pedido["quem"]
	var peca: RefCounted = Jogo.fabrica.peca(Jogo.construcao.em(pedido["celula"])) if pedido.has("celula") else null
	var de: Dictionary = pedido["de"]
	var pra: Dictionary = pedido["pra"]
	var problema: String
	if de.has("maquina"):
		problema = _da_maquina(peca, de, pra, pedido["que"], pedido["n"], quem.inventario)
	else:
		problema = _da_grade(_grade(de, quem, peca), _qual(de), pra, pedido, peca)
	Eventos.inventario_mudou.emit()
	return problema

static func _grade(lugar: Dictionary, quem: Jogador, peca: RefCounted) -> Inventario:
	return (peca as Bau).slots if lugar.has("bau") else quem.inventario

static func _qual(lugar: Dictionary) -> int:
	return lugar.get("slot", lugar.get("bau", -1))

static func _da_grade(grade: Inventario, i: int, pra: Dictionary, pedido: Dictionary, peca: RefCounted) -> String:
	var id: StringName = pedido["que"]
	if grade.no(i) != id or id == &"":
		return "Isso já não está aí"
	var tem: int = grade.slots[i]["n"]
	var n: int = tem if pedido["n"] == 0 else mini(pedido["n"], tem)
	if _qual(pra) >= 0:
		return grade.levar(i, _grade(pra, pedido["quem"], peca), _qual(pra), n)
	if pra.has("chao"):
		var problema := grade.tirar(i, n)
		if problema == "":
			Interacao.jogar_na_frente(pedido["quem"], id, n)
		return problema
	if peca is Filtro:  # só se escolhe: o item fica com a pessoa
		(peca as Filtro).escolhido = id
		return ""
	if pra.get("sai", false) or pra["maquina"] == &"sai":
		return "Aqui sai o que ficou pronto"
	var foi := n - _inserir(peca, id, n, pra["maquina"])
	if foi > 0:
		grade.gastar(i, foi)
		return ""
	return "" if peca is Quebrador and _trocar_ferramenta(peca, grade, i) else CHEIO

static func _inserir(peca: RefCounted, id: StringName, n: int, onde: StringName) -> int:
	return (peca as Maquina).inserir(id, n, onde) if peca is Maquina else peca.inserir(id, n)

static func _trocar_ferramenta(peca: Quebrador, grade: Inventario, i: int) -> bool:
	var id := grade.no(i)
	var velha := peca.ferramenta
	if velha == &"" or grade.slots[i]["n"] != 1 or not Dados.item(id).get("tool", "") in Quebrador.SERVEM or Inventario.limite(i, velha) < 1:
		return false
	peca.tirar(velha, 1)
	peca.inserir(id, 1)
	grade.slots[i] = {"id": velha, "n": 1}
	return true

static func _da_maquina(peca: RefCounted, de: Dictionary, pra: Dictionary, id: StringName, pedidos: int, mochila: Inventario) -> String:
	var onde: StringName = de["maquina"]
	var m := peca as Maquina
	var tem: int = (m.lugar(onde) if m != null else peca.conteudo()).get(id, 0)
	var n := tem if pedidos == 0 else mini(pedidos, tem)
	if n < 1:
		return "Isso já não está aí"
	if pra.has("maquina"):
		return _dentro_dela(m, onde, pra["maquina"], id, n)
	if not pra.has("slot"):
		return CHEIO
	var i: int = pra["slot"]
	if mochila.slots[i] == null or mochila.no(i) == id:
		n = mini(n, Inventario.limite(i, id) - (0 if mochila.slots[i] == null else int(mochila.slots[i]["n"])))
		if n < 1:
			return "Isso não vai aí" if mochila.slots[i] == null else "Já está cheio"
		var ja: int = 0 if mochila.slots[i] == null else mochila.slots[i]["n"]
		mochila.slots[i] = {"id": id, "n": ja + _tirar(peca, id, n, onde)}
		return ""
	while n > 0 and not mochila.cabe(id, n):  # lugar ocupado por outra coisa: vai pro primeiro em que couber
		n -= 1
	if n > 0:
		mochila.adicionar(id, _tirar(peca, id, n, onde))
	return "" if n > 0 else "Mochila cheia"

static func _tirar(peca: RefCounted, id: StringName, n: int, onde: StringName) -> int:
	return (peca as Maquina).tirar(id, n, onde) if peca is Maquina else peca.tirar(id, n)

# Da fornalha pra ela mesma: a madeira que está em Fundir vai pro Fogo.
static func _dentro_dela(m: Maquina, onde: StringName, pra: StringName, id: StringName, n: int) -> String:
	if pra == &"sai":
		return "Aqui sai o que ficou pronto"
	if m == null or onde == &"" or pra == &"" or pra == onde:
		return CHEIO
	var sobra := m.inserir(id, n, pra)
	if sobra == n:
		return CHEIO
	m.tirar(id, n - sobra, onde)
	return ""
