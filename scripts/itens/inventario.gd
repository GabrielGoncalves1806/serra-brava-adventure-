extends RefCounted
class_name Inventario

const TAMANHO := 26  # do jogador: 0..7 são a barra rápida, e o resto a mochila
const BARRA := 8
const BAU := 24      # e do baú, que não tem barra
const BARRA_DE_ANTES := 6  # até 28/12/2026 a barra tinha seis e a lista do save, 24
const PILHA := 99
# Só o jogador tem estes, depois dos outros: o que está neles não conta como mochila.
const CASACO := 26
const SEGUNDA := 27  # a segunda mão
const CINTURA := 28  # o lampião
const ARMADURA := 29  # por cima do casaco
const ACESSORIOS: Array[int] = [30, 31, 32]  # qualquer acessório em qualquer um; dois iguais não somam
const VESTE := {"cintura": CINTURA, "armadura": ARMADURA, "acessorio1": 30, "acessorio2": 31, "acessorio3": 32}  # os que só aparecem no corpo; o nome vai no save de quem desmaiou

var slots: Array = []  # null ou {id: StringName, n: int}
var cabem := BAU       # quantos guardam coisa; depois deles vêm os do corpo
var preso: Variant = null  # {id, n} na ponta do mouse, com uma tela aberta

func _init() -> void:
	slots.resize(cabem)

static func do_jogador() -> Inventario:
	var inv := Inventario.new()
	inv.cabem = TAMANHO
	inv.slots.resize(ACESSORIOS.back() + 1)
	return inv

# Quantos deste item cabem no slot `i`, se ele estivesse vazio.
static func limite(i: int, id: StringName) -> int:
	if i == CASACO:
		return int(id == &"casaco")
	if i == CINTURA:
		return int(id in Lampiao.DA_CINTURA)
	if i == ARMADURA:
		return int(_e(id, "armor"))
	if i in ACESSORIOS:
		return int(Dados.item(id).has("acessorio"))
	if i == SEGUNDA and (id == ChamaViva.ITEM or not Dados.item(id).has("light") and not _e(id, "shield")):  # tocha, lampião ou escudo; o fogo da geleira não se guarda
		return 0
	return pilha(id)

static func _e(id: StringName, tool: String) -> bool:
	return Dados.item(id).get("tool", "") == tool

# O lugar do corpo que é deste item, ou -1. Tocha não tem: ela vai na mão que a pessoa quiser.
static func lugar_de(id: StringName) -> int:
	if _e(id, "armor"):
		return ARMADURA
	if Dados.item(id).has("acessorio"):
		return ACESSORIOS[0]
	return SEGUNDA if _e(id, "shield") else (CINTURA if id in Lampiao.DA_CINTURA else CASACO if id == &"casaco" else -1)

# O que os outros veem pendurado nela: {lugar: id}.
func veste() -> Dictionary:
	var tem := {}
	for lugar: String in VESTE:
		if no(VESTE[lugar]) != &"":
			tem[lugar] = no(VESTE[lugar])
	return tem

# Este acessório está vestido? Na mochila ele não faz nada.
func usa(id: StringName) -> bool:
	return ACESSORIOS.any(func(i: int) -> bool: return slots.size() > i and no(i) == id)

# O acessório que se calça na mão, ou &"".
func na_mao() -> StringName:
	for i in ACESSORIOS:
		if Dados.item(no(i)).get("acessorio", "") == "mao":
			return no(i)
	return &""

# Quanto de cada golpe de bicho fica na armadura vestida, e do que passa, no coração de pedra. De 0 a 1.
func defesa() -> float:
	return 1.0 - (1.0 - Dados.item(no(ARMADURA)).get("defende", 0.0)) * (1.0 - (Acessorios.CORACAO_SEGURA if usa(&"coracao_de_pedra") else 0.0))

# O id do que está no slot, ou &"".
func no(i: int) -> StringName:
	return &"" if slots[i] == null else slots[i]["id"]

static func pilha(id: StringName) -> int:
	return 1 if Dados.item(id).has("tool") or Dados.item(id).has("acessorio") else PILHA

# Devolve o que NÃO coube. Completa pilha existente antes de abrir outra.
func adicionar(id: StringName, n: int) -> int:
	return _encaixar(id, n, range(cabem))

func _encaixar(id: StringName, n: int, onde: Array) -> int:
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
	if resto != n:
		Eventos.inventario_mudou.emit()
	return resto

# Um clique num slot, daqui ou de um baú. Esquerdo pega ou larga tudo; direito pega metade ou larga um.
func clicar(i: int, direito := false, onde: Inventario = self) -> void:
	var s: Variant = onde.slots[i]
	if preso == null:
		if s == null:
			return
		preso = {"id": s["id"], "n": ceili(s["n"] / 2.0) if direito else s["n"]}
		onde.gastar(i, preso["n"])
	elif s == null or s["id"] == preso["id"]:
		var vai := mini(1 if direito else preso["n"], limite(i, preso["id"]) - (0 if s == null else s["n"]))
		if vai <= 0:
			return
		onde.slots[i] = {"id": preso["id"], "n": vai + (0 if s == null else s["n"])}
		gastar_preso(vai)
	elif not direito and preso["n"] <= limite(i, preso["id"]):
		onde.slots[i] = preso
		preso = s
	Eventos.inventario_mudou.emit()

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

# Shift + clique: da barra pra mochila, e da mochila pra barra. O que tem lugar no corpo vai pra ele, e o do corpo volta pra mochila.
func trocar_de_fileira(i: int) -> void:
	if slots[i] == null:
		return
	var lugar := lugar_de(no(i))
	if lugar in ACESSORIOS:  # o primeiro livre; se já veste um igual, nenhum
		var livres := ACESSORIOS.filter(func(k: int) -> bool: return slots.size() > k and slots[k] == null)
		lugar = -1 if usa(no(i)) or livres.is_empty() else livres[0]
	if i < cabem and lugar >= 0 and slots.size() > lugar and slots[lugar] == null:
		mover(i, lugar)
		return
	var s: Dictionary = slots[i]
	slots[i] = null
	var pra := range(BARRA, cabem) if i < BARRA else range(BARRA)
	if i >= cabem:
		pra = range(BARRA, cabem) + range(BARRA)
	var sobra := _encaixar(s["id"], s["n"], pra)
	if sobra > 0:
		slots[i] = {"id": s["id"], "n": sobra}
	Eventos.inventario_mudou.emit()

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
	for i in range(cabem - 1, -1, -1):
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
	for s: Variant in slots.slice(0, cabem):
		if s != null and s["id"] == id:
			total += s["n"]
	return total

func cabe(id: StringName, n: int) -> bool:
	var espaco := 0
	for s: Variant in slots.slice(0, cabem):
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

static func _gravar(lista: Array) -> Array:
	return lista.map(func(s: Variant) -> Variant: return null if s == null else [String(s["id"]), s["n"]])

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
		var sobra := adicionar(id, int(lista[cabem][1]))
		if sobra > 0:  # mochila cheia: continua na mão, e cai no pé dela quando fechar uma tela
			preso = {"id": id, "n": sobra}
	Eventos.inventario_mudou.emit()

# O que está no corpo vai à parte: a lista de cima não muda de forma, e save velho abre. Lugar novo entra no fim: no save velho vem vazio, e vazio nem se grava.
func salvar_corpo() -> Array:
	var lista := slots.slice(cabem).map(func(s: Variant) -> Variant: return null if s == null else [String(s["id"]), s["n"]])
	while lista.size() > SEGUNDA - CASACO + 1 and lista.back() == null:
		lista.pop_back()
	return lista

# null = partida de antes destes slots: veste o casaco que estiver na mochila.
func carregar_corpo(lista: Variant) -> void:
	for i in range(cabem, slots.size()):
		var s: Variant = lista[i - cabem] if lista != null and i - cabem < lista.size() else null
		slots[i] = null if s == null else {"id": StringName(s[0]), "n": int(s[1])}
	for i in cabem:
		if lista == null and slots[CASACO] == null and no(i) == &"casaco":
			mover(i, CASACO)
	Eventos.inventario_mudou.emit()

func _existe(i: int) -> bool:
	return i >= 0 and i < slots.size()
