extends LugaresDoInventario
class_name Inventario
# O que a pessoa carrega, e o de dentro de um baú: pegar, largar, juntar, trocar e gravar. Os lugares e o corpo estão em LugaresDoInventario.

var preso: Variant = null  # {id, n} na ponta do mouse, com uma tela aberta

func _init() -> void:
	slots.resize(cabem)

static func do_jogador() -> Inventario:
	var inv := Inventario.new()
	inv.cabem = TAMANHO
	inv.slots.resize(BOLSO.back() + 1)
	return inv

# Mexe por `mexe`, que devolve "" ou o motivo. Se a mochila das costas saiu com coisa dentro, o que estava nela passa pro resto; não coube, tudo volta como era. `outro`: o inventário do outro lado, se há.
func _mexendo(mexe: Callable, outro: Inventario = null) -> String:
	if not (usa(DAS_COSTAS) and bolso_aberto()):
		return mexe.call()
	var antes := slots.duplicate(true)
	var na_mao: Variant = preso.duplicate() if preso != null else null
	var la: Array = outro.slots.duplicate(true) if outro != null and outro != self else []
	var problema: String = mexe.call()
	if usa(DAS_COSTAS) or _esvaziar_o_bolso():
		return problema
	slots.assign(antes)
	preso = na_mao
	if not la.is_empty():
		outro.slots.assign(la)
	Eventos.inventario_mudou.emit()
	return NAO_SAI

func _esvaziar_o_bolso() -> bool:
	var mudou := false
	for i in BOLSO:
		if slots[i] != null:
			var s: Dictionary = slots[i]
			slots[i] = null
			mudou = true
			if _encaixar(s["id"], s["n"], range(cabem), false) > 0:
				return false
	if mudou:
		Eventos.inventario_mudou.emit()
	return true

# Devolve o que NÃO coube. Completa pilha existente antes de abrir outra.
func adicionar(id: StringName, n: int) -> int:
	return _encaixar(id, n, guardam())

func _encaixar(id: StringName, n: int, onde: Array, avisa := true) -> int:
	var resto := n
	for i: int in onde:
		if slots[i] != null and slots[i]["id"] == id:
			var cabe_aqui := mini(resto, pilha(id) - slots[i]["n"])
			slots[i]["n"] += cabe_aqui
			resto -= cabe_aqui
	for i: int in onde:
		if resto > 0 and slots[i] == null:
			slots[i] = {"id": id, "n": mini(resto, pilha(id))}
			resto -= slots[i]["n"]
	if resto != n and avisa:
		Eventos.inventario_mudou.emit()
	return resto

# Um clique num slot, daqui ou de um baú. Esquerdo pega ou larga tudo; direito pega metade ou larga um. "" ou por que não deu.
func clicar(i: int, direito := false, onde: Inventario = self) -> String:
	if not onde._existe(i):
		return ""
	return _mexendo(_clicar.bind(i, direito, onde), onde)

func _clicar(i: int, direito: bool, onde: Inventario) -> String:
	var s: Variant = onde.slots[i]
	if preso == null:
		if s == null:
			return ""
		preso = {"id": s["id"], "n": ceili(s["n"] / 2.0) if direito else s["n"]}
		onde.gastar(i, preso["n"])
	elif s == null or s["id"] == preso["id"]:
		var vai := mini(1 if direito else preso["n"], limite(i, preso["id"]) - (0 if s == null else s["n"]))
		if vai <= 0:
			return ""
		onde.slots[i] = {"id": preso["id"], "n": vai + (0 if s == null else s["n"])}
		gastar_preso(vai)
	elif not direito and preso["n"] <= limite(i, preso["id"]):
		onde.slots[i] = preso
		preso = s
	Eventos.inventario_mudou.emit()
	return ""

func gastar(i: int, n: int) -> void:
	slots[i]["n"] -= n
	if slots[i]["n"] <= 0:
		slots[i] = null

func gastar_preso(n: int) -> void:
	preso["n"] -= n
	if preso["n"] <= 0:
		preso = null

# Fechou a tela: volta pra mochila. Devolve o que não coube, ou {}.
func devolver_preso() -> Dictionary:
	if preso == null:
		return {}
	var era: Dictionary = preso
	preso = null
	era["n"] = adicionar(era["id"], era["n"])
	return era if era["n"] > 0 else {}

# Shift + clique: da barra pra mochila, e da mochila pra barra. O que tem lugar no corpo vai pra ele, e o do corpo volta pra mochila. Acessório com o lugar ocupado por outro troca com ele.
func trocar_de_fileira(i: int) -> String:
	return "" if not _existe(i) or slots[i] == null else _mexendo(_trocar_de_fileira.bind(i))

func _trocar_de_fileira(i: int) -> String:
	var guarda := i < cabem or i in BOLSO
	if guarda:
		var dele := lugares_de(no(i))
		var lugar := _livre_pra(no(i))
		if lugar < 0 and dele.size() == 1 and Dados.item(no(i)).has("acessorio") and not usa(no(i)):
			lugar = dele[0]
		if lugar >= 0:
			return _levar(i, self, lugar, PILHA)
	var s: Dictionary = slots[i]
	slots[i] = null
	var fora_da_barra: Array = guardam().slice(BARRA)
	var pra: Array = fora_da_barra if i < BARRA else range(BARRA)
	if not guarda:
		pra = fora_da_barra + range(BARRA)
	var sobra := _encaixar(s["id"], s["n"], pra)
	if sobra > 0:
		slots[i] = {"id": s["id"], "n": sobra}
	Eventos.inventario_mudou.emit()
	return ""

# O slot inteiro pra outro inventário; o que não couber fica.
func passar(i: int, pra: Inventario) -> void:
	if slots[i] != null:
		gastar(i, slots[i]["n"] - pra.adicionar(slots[i]["id"], slots[i]["n"]))
		Eventos.inventario_mudou.emit()

# Junta as pilhas e põe na ordem por tipo, do primeiro lugar em diante. Só o que guarda coisa: o corpo não entra.
func organizar() -> void:
	var tem := {}
	for i in cabem:
		if slots[i] != null:
			tem[slots[i]["id"]] = int(tem.get(slots[i]["id"], 0)) + int(slots[i]["n"])
	var ids := tem.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return Dados.ordem(a) < Dados.ordem(b))
	var novos: Array = []
	for id: StringName in ids:
		while tem[id] > 0:
			novos.append({"id": id, "n": mini(tem[id], pilha(id))})
			tem[id] -= novos[-1]["n"]
	if novos.size() > cabem:  # pilha maior que o limite, de um save antigo: melhor bagunçado que perdido
		return
	novos.resize(cabem)
	for i in cabem:
		slots[i] = novos[i]
	Eventos.inventario_mudou.emit()

# Tudo ou nada.
func remover(id: StringName, n: int) -> bool:
	if contar(id) < n:
		return false
	var resto := n
	var quais := guardam()
	quais.reverse()
	for i: int in quais:
		if slots[i] != null and slots[i]["id"] == id:
			var tira := mini(resto, slots[i]["n"])
			resto -= tira
			slots[i]["n"] -= tira
			if slots[i]["n"] == 0:
				slots[i] = null
	Eventos.inventario_mudou.emit()
	return true

func contar(id: StringName) -> int:
	var total := 0
	for i: int in guardam():
		if slots[i] != null and slots[i]["id"] == id:
			total += slots[i]["n"]
	return total

func cabe(id: StringName, n: int) -> bool:
	var espaco := 0
	for i: int in guardam():
		var s: Variant = slots[i]
		if s == null:
			espaco += pilha(id)
		elif s["id"] == id:
			espaco += pilha(id) - s["n"]
	return espaco >= n

# Mesmo item junta (até a pilha), item diferente troca de lugar.
func mover(de: int, para: int) -> void:
	levar(de, self, para, PILHA)

# Até `n` do slot `i` pro slot `k` de `pra`, de uma vez só: vazio recebe, igual junta, diferente troca (só a pilha inteira). O que não cabe nem sai do lugar. "" ou o motivo.
func levar(i: int, pra: Inventario, k: int, n: int) -> String:
	if not _existe(i) or not pra._existe(k) or slots[i] == null or n < 1 or pra == self and i == k:
		return "Isso já não está aí"
	return pra._mexendo(_levar.bind(i, pra, k, n), self) if pra != self and pra.slots.size() > BOLSO[0] else _mexendo(_levar.bind(i, pra, k, n), pra)

# Tira `n` do slot `i`, pra jogar no chão. "" ou o motivo.
func tirar(i: int, n: int) -> String:
	return _mexendo(func() -> String:
		gastar(i, n)
		return "")

func _levar(i: int, pra: Inventario, k: int, n: int) -> String:
	var a: Dictionary = slots[i]
	var b: Variant = pra.slots[k]
	if b == null or b["id"] == a["id"]:
		var tem: int = 0 if b == null else b["n"]
		var vai := mini(mini(n, a["n"]), limite(k, a["id"]) - tem)
		if vai <= 0:
			return "Já está cheio" if tem > 0 else "Isso não vai aí"
		pra.slots[k] = {"id": a["id"], "n": tem + vai}
		gastar(i, vai)
	elif n < a["n"]:
		return "Uma parte só vai pra lugar vazio, ou com o mesmo item"
	elif a["n"] > limite(k, a["id"]) or b["n"] > limite(i, b["id"]):
		return "Esses dois não trocam de lugar"
	else:
		slots[i] = b
		pra.slots[k] = a
	Eventos.inventario_mudou.emit()
	return ""

# O que está no mouse vai no fim da lista: fechar o jogo com a tela aberta não perde nada.
# Do jogador, a lista segue com a forma de quando a barra tinha seis, e o 7º e o 8º vão em `salvar_barra`: a versão de antes ainda abre a partida.
func salvar() -> Array:
	var lista := slots.slice(0, cabem)
	if cabem == TAMANHO:
		lista = lista.slice(0, BARRA_DE_ANTES) + lista.slice(BARRA)
	return _gravar(lista + ([] if preso == null else [preso]))

func salvar_barra() -> Array:
	return _gravar(slots.slice(BARRA_DE_ANTES, BARRA))

# barra: o que `salvar_barra` gravou; vazia = partida de antes, e os dois lugares novos abrem vazios.
func carregar(lista: Array, barra: Array = []) -> void:
	if cabem == TAMANHO:
		barra = barra.slice(0, BARRA - BARRA_DE_ANTES)
		barra.resize(BARRA - BARRA_DE_ANTES)
		lista = lista.duplicate()
		lista.resize(maxi(lista.size(), BAU))
		lista = lista.slice(0, BARRA_DE_ANTES) + barra + lista.slice(BARRA_DE_ANTES)
	for i in cabem:
		var s: Variant = lista[i] if i < lista.size() else null
		slots[i] = null if s == null else {"id": StringName(s[0]), "n": int(s[1])}
	preso = null
	if lista.size() > cabem:
		var id := StringName(lista[cabem][0])
		var sobra := _encaixar(id, int(lista[cabem][1]), range(cabem))
		if sobra > 0:  # mochila cheia: continua na mão, e cai no pé dela quando fechar uma tela
			preso = {"id": id, "n": sobra}
	Eventos.inventario_mudou.emit()

# O lugar existe agora? Os da mochila das costas, só com ela.
func _existe(i: int) -> bool:
	return i >= 0 and i < slots.size() and (i < BOLSO[0] or bolso_aberto())
