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
const CINTURA := 28  # o primeiro do cinto
const ARMADURA := 29  # por cima do casaco. É o colete: até a armadura virar três peças, ela vai inteira aqui
const BOTA := 30     # a especial; a comum vem com a calça
const COSTAS := 31
const PESCOCO := 32
const CABECA := 33
const LUVA := 34
const ANEL := 35     # nada vai aqui ainda
const CINTO: Array[int] = [CINTURA, 36, 37]
const CALCA := 38    # nem aqui: vem com a armadura
const ACESSORIOS: Array[int] = [BOTA, COSTAS, PESCOCO, CABECA, LUVA, ANEL, CINTURA, 36, 37]  # onde se veste acessório; dois iguais não somam
const DE_ANTES: Array[int] = [BOTA, COSTAS, PESCOCO]  # até 28/12/2026 eram só estes, e qualquer acessório ia em qualquer um
const DO_CANTO := {"pe": [BOTA], "costas": [COSTAS], "pescoco": [PESCOCO], "cabeca": [CABECA], "mao": [LUVA], "anel": [ANEL], "cinto": CINTO, "peito": CINTO, "mochila": CINTO}  # o canto do corpo em que o acessório aparece -> os lugares dele

var slots: Array = []  # null ou {id: StringName, n: int}
var cabem := BAU       # quantos guardam coisa; depois deles vêm os do corpo
var preso: Variant = null  # {id, n} na ponta do mouse, com uma tela aberta

func _init() -> void:
	slots.resize(cabem)

static func do_jogador() -> Inventario:
	var inv := Inventario.new()
	inv.cabem = TAMANHO
	inv.slots.resize(CALCA + 1)
	return inv

# Quantos deste item cabem no slot `i`, se ele estivesse vazio.
static func limite(i: int, id: StringName) -> int:
	if i == SEGUNDA:  # tocha, lampião ou escudo; o fogo da geleira não se guarda
		return pilha(id) if _e(id, "shield") or Dados.item(id).has("light") and id != ChamaViva.ITEM else 0
	return int(i in lugares_de(id)) if i >= CASACO else pilha(id)

static func _e(id: StringName, tool: String) -> bool:
	return Dados.item(id).get("tool", "") == tool

# Os lugares do corpo que são deste item. Tocha não tem: ela vai na mão que a pessoa quiser.
static func lugares_de(id: StringName) -> Array:
	if Dados.item(id).has("acessorio"):
		return DO_CANTO.get(Dados.item(id)["acessorio"], [])
	if id in Lampiao.DA_CINTURA:
		return CINTO
	if _e(id, "armor"):
		return [ARMADURA]
	return [SEGUNDA] if _e(id, "shield") else ([CASACO] if id == &"casaco" else [])

# O primeiro deles, ou -1.
static func lugar_de(id: StringName) -> int:
	return -1 if lugares_de(id).is_empty() else lugares_de(id)[0]

# O lugar do corpo em que ela veste isto agora, ou -1. Acessório igual ao que já usa, ou uma segunda luz no cinto, não.
func _livre_pra(id: StringName) -> int:
	if usa(id) or id in Lampiao.DA_CINTURA and luz_da_cintura() != &"":
		return -1
	for i: int in lugares_de(id):
		if slots.size() > i and slots[i] == null:
			return i
	return -1

# O que os outros veem nela, além do casaco: {"cintura": a luz, "armadura": id, "acessorio1": id, ...}. Vai assim no save de quem desmaiou.
func veste() -> Dictionary:
	var tem := {}
	if luz_da_cintura() != &"":
		tem["cintura"] = luz_da_cintura()
	if no(ARMADURA) != &"":
		tem["armadura"] = no(ARMADURA)
	for id in acessorios():
		tem["acessorio%d" % (tem.size() - int(tem.has("cintura")) - int(tem.has("armadura")) + 1)] = id
	return tem

# Os que ela veste, na ordem dos lugares.
func acessorios() -> Array[StringName]:
	var tem: Array[StringName] = []
	for i in ACESSORIOS:
		if slots.size() > i and Dados.item(no(i)).has("acessorio"):
			tem.append(no(i))
	return tem

# A que vai pendurada no cinto, em qualquer dos três, ou &"".
func luz_da_cintura() -> StringName:
	for i in CINTO:
		if slots.size() > i and no(i) in Lampiao.DA_CINTURA:
			return no(i)
	return &""

# Este acessório está vestido? Na mochila ele não faz nada.
func usa(id: StringName) -> bool:
	return id in acessorios()

# O acessório que se calça na mão, ou &"".
func na_mao() -> StringName:
	for id in acessorios():
		if Dados.item(id)["acessorio"] == "mao":
			return id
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

# Shift + clique: da barra pra mochila, e da mochila pra barra. O que tem lugar no corpo vai pra ele, e o do corpo volta pra mochila. Acessório com o lugar ocupado por outro troca com ele.
func trocar_de_fileira(i: int) -> void:
	if slots[i] == null:
		return
	if i < cabem:
		var dele := lugares_de(no(i))
		var lugar := _livre_pra(no(i))
		if lugar < 0 and dele.size() == 1 and Dados.item(no(i)).has("acessorio") and not usa(no(i)):
			lugar = dele[0]
		if lugar >= 0:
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
func salvar_lugares() -> Array:
	return _sem_o_fim(slots.slice(cabem))

# O mesmo, como a versão de antes entende: casaco, 2ª mão, luz, armadura e três acessórios quaisquer. O que não cabe nela só vai em `salvar_lugares`.
func salvar_corpo() -> Array:
	var lista := slots.slice(cabem, DE_ANTES.back() + 1)
	lista[CINTURA - cabem] = null
	var outros := []
	for i in ACESSORIOS:
		if slots[i] != null and no(i) in Lampiao.DA_CINTURA:
			if lista[CINTURA - cabem] == null:
				lista[CINTURA - cabem] = slots[i]
		elif slots[i] != null and not i in DE_ANTES:
			outros.append(slots[i])
	for i in DE_ANTES:
		if lista[i - cabem] == null and not outros.is_empty():
			lista[i - cabem] = outros.pop_front()
	return _sem_o_fim(lista)

static func _sem_o_fim(lista: Array) -> Array:
	var nova := _gravar(lista)
	while nova.size() > SEGUNDA - CASACO + 1 and nova.back() == null:
		nova.pop_back()
	return nova

# O que `salvar_lugares` gravou, ou o `corpo` de antes; null = partida de antes destes slots: veste o casaco que estiver na mochila.
# Acessório que não está num lugar dele vai pro certo; sem lugar, pra mochila, e com ela cheia fica onde couber até ter. Devolve os que foram pra mochila.
func carregar_corpo(lista: Variant) -> Array[StringName]:
	for i in range(cabem, slots.size()):
		var s: Variant = lista[i - cabem] if lista != null and i - cabem < lista.size() else null
		slots[i] = null if s == null else {"id": StringName(s[0]), "n": int(s[1])}
	var perdidos: Array[Dictionary] = []
	for i in ACESSORIOS:
		if slots[i] != null and limite(i, no(i)) < 1:
			perdidos.append(slots[i])
			slots[i] = null
	var sem_lugar: Array[Dictionary] = []
	for s in perdidos:
		if _livre_pra(s["id"]) >= 0:
			slots[_livre_pra(s["id"])] = s
		else:
			sem_lugar.append(s)
	var sairam: Array[StringName] = []
	for s in sem_lugar:
		if adicionar(s["id"], s["n"]) == 0:
			sairam.append(s["id"])
		else:
			slots[ACESSORIOS.filter(func(i: int) -> bool: return slots[i] == null)[0]] = s
	for i in cabem:
		if lista == null and slots[CASACO] == null and no(i) == &"casaco":
			mover(i, CASACO)
	Eventos.inventario_mudou.emit()
	return sairam

func _existe(i: int) -> bool:
	return i >= 0 and i < slots.size()
