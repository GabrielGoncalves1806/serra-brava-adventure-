extends Braco
class_name Colocador
# Põe na célula da frente o que tem dentro: muda na terra, semente no canteiro, bloco no ar.

const POE_S := 1.5
const CABE := 20   # de cada
const TIPOS := 4   # coisas diferentes
const GUARDA := 4  # de cada: o que passa disto segue pela esteira que sai dele

var tem: Dictionary = {}  # StringName -> int, na ordem em que chegaram

func _init(onde: Vector3i, giro: int) -> void:
	super(onde, giro)
	ritmo = POE_S

static func serve(id: StringName) -> bool:
	return Pomar.MUDAS.has(id) or Dados.item(id).has("seed") or Acoes.SOLTOS.has(id) and Acoes.SOLTOS[id] < Formas.DE

func aceita(id: StringName) -> bool:
	return serve(id) and (tem[id] < CABE if tem.has(id) else tem.size() < TIPOS)

func inserir(id: StringName, n: int) -> int:
	if n < 1 or not aceita(id):
		return n
	var vai := mini(n, CABE - int(tem.get(id, 0)))
	tem[id] = int(tem.get(id, 0)) + vai
	return n - vai

func tirar(id: StringName, n: int) -> int:
	var vai := clampi(n, 0, tem.get(id, 0))
	if vai > 0:
		tem[id] -= vai
		if tem[id] == 0:
			tem.erase(id)
	return vai

func proximo() -> StringName:
	for id: StringName in tem:
		if tem[id] > GUARDA:
			return id
	return &""

func conteudo() -> Dictionary:
	return tem.duplicate()

func problema() -> String:
	if tem.is_empty():
		return "Falta o que pôr: muda, semente ou bloco"
	var por_que := ""
	for id: StringName in tem:
		var este := _cabe(id)
		if este == "":
			return ""
		por_que = este if por_que == "" else por_que
	return por_que

func _cabe(id: StringName) -> String:
	var p := frente()
	if _de_dungeon(p):
		return Selo.AVISO
	if Dados.item(id).has("seed"):
		var e := Jogo.mundo.ocupados.get(p) as Estrutura
		return "" if e != null and e.tipo == "canteiro" and e.cultura == "" else "Semente vai em canteiro vazio"
	if _tem_alguem(p):
		return "Tem alguém na frente"
	if Pomar.MUDAS.has(id):
		return Jogo.pomar.pode_plantar(id, p)
	return "" if Mundo.dentro(p) and not Jogo.mundo.solido(p) and not Jogo.mundo.tem_coisa(p) else "Não cabe nada na frente"

func _tem_alguem(p: Vector3i) -> bool:
	var corpos: Array = []  # sem tipo: entra gente e bicho
	corpos.append_array(Jogo.pessoas.filter(func(x: Variant) -> bool: return is_instance_valid(x)))
	if is_instance_valid(Jogo.jogador):
		corpos.append(Jogo.jogador)
	if is_instance_valid(Jogo.fauna):
		corpos.append_array(Jogo.fauna.bichos)
	return corpos.any(func(x: Node) -> bool: return x.corpo != null and x.corpo.ocupa(p))

func _agir() -> void:
	for id: StringName in tem:
		if _cabe(id) == "":
			tirar(id, 1)
			_por(id, frente())
			return

func _por(id: StringName, p: Vector3i) -> void:
	if Dados.item(id).has("seed"):
		(Jogo.mundo.ocupados[p] as Estrutura).plantar(Dados.item(id)["seed"], Jogo.tempo)
		Sons.tocar("golpe_terra", Vector3(p) + Vector3(0.5, 0, 0.5))
	elif Pomar.MUDAS.has(id):
		Jogo.pomar.plantar(id, p)
	else:
		Jogo.mundo.definir_bloco(p, Acoes.SOLTOS[id])
		Sons.tocar("colocar", Vector3(p) + Vector3.ONE * 0.5)

func salvar() -> Dictionary:
	return {"tem": tem, "andou": andou}

func carregar(d: Dictionary) -> void:
	tem.clear()
	for id: String in d.get("tem", {}):
		tem[StringName(id)] = int(d["tem"][id])
	andou = d.get("andou", 0.0)
