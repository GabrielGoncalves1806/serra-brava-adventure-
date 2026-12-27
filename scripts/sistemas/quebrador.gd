extends Braco
class_name Quebrador
# Quebra o que está na frente com a ferramenta que tem dentro, pela mesma régua da mão.

const SERVEM := ["axe", "pick", "hoe"]
# o que a ilha tem de terra e rocha; parede de ruína, de farol e de aldeia fica
const NATURAIS := [Mundo.Bloco.GRAMA, Mundo.Bloco.TERRA, Mundo.Bloco.PEDRA, Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO, Mundo.Bloco.NEVE, Mundo.Bloco.LAMA,
	Mundo.Bloco.CARVAO, Mundo.Bloco.GELO, Mundo.Bloco.BRASA, Mundo.Bloco.QUEIMADA, Mundo.Bloco.AREIA, Mundo.Bloco.TERRA_VERMELHA]

var ferramenta: StringName = &""
var _dano := 0.0  # do bloco da frente: 1 = quebrou

func aceita(id: StringName) -> bool:
	return ferramenta == &"" and Dados.item(id).get("tool", "") in SERVEM

func inserir(id: StringName, n: int) -> int:
	if n < 1 or not aceita(id):
		return n
	ferramenta = id
	_dano = 0.0
	return n - 1

func tirar(id: StringName, n: int) -> int:
	if n < 1 or id == &"" or id != ferramenta:
		return 0
	ferramenta = &""
	return 1

# A ferramenta não vai embora pela esteira.
func proximo() -> StringName:
	return &""

func conteudo() -> Dictionary:
	return {} if ferramenta == &"" else {ferramenta: 1}

func problema() -> String:
	var p := frente()
	var o: Variant = Jogo.mundo.ocupados.get(p)
	match Dados.item(ferramenta).get("tool", ""):
		"axe":
			return "" if o is ObjetoMundo and not o is Estrutura and o.dados().has("copa") and not _de_dungeon(p) else "Nenhuma árvore crescida na frente"
		"hoe":
			return "" if o is Estrutura and o.tipo == "canteiro" and o.crescimento() >= 1.0 else "Nada maduro na frente"
		"pick":
			return _da_pra_minerar(p, o)
	return "Falta a ferramenta: um machado, uma picareta ou uma enxada"

func _da_pra_minerar(p: Vector3i, o: Variant) -> String:
	var dureza := ""
	if o is ObjetoMundo:
		if not o is Estrutura and o.dados().get("ferramenta", "") == "pick" and not _de_dungeon(p):
			dureza = o.dados()["dureza"]
	elif _natural(p) and not _de_dungeon(p):
		if Jogo.mundo.tem_coisa(p + Vector3i.UP):
			return "Tem coisa em cima"
		dureza = Acoes.quebra(Jogo.mundo.bloco(p))[0]
	if dureza == "":
		return "Nem pedra nem minério na frente"
	return "" if Regua.golpes(dureza, ferramenta) > 0 else Regua.precisa(dureza)

# Nasceu com a ilha? Bloco que alguém pôs não está mais como veio.
func _natural(p: Vector3i) -> bool:
	return Jogo.mundo.bloco(p) in NATURAIS and not Jogo.mundo.diferencas.has(Mundo.indice(p))

func _agir() -> void:
	var o: Variant = Jogo.mundo.ocupados.get(frente())
	if o is Estrutura:
		(o as Estrutura).colher()
	elif o is ObjetoMundo:
		(o as ObjetoMundo).rumo = Vector3(dir)
		var arvore: bool = o.dados().has("copa")
		(o as ObjetoMundo).golpear(ferramenta)
		if arvore and o.vida <= 0:
			Eventos.automatizou.emit("derrubou_sozinho")
	else:
		_no_bloco(frente())

func _no_bloco(p: Vector3i) -> void:
	var mundo := Jogo.mundo
	var id := mundo.bloco(p)
	var dele := Acoes.quebra(id)
	var golpes := Regua.golpes(dele[0], ferramenta)
	_dano += 1.0 / golpes
	var quebrou := _dano > 0.999
	var meio := Vector3(p) + Vector3.ONE * 0.5
	Lascas.do_bloco(mundo, id, meio - Vector3(dir) * (0.35 if quebrou else 0.52), -Vector3(dir), quebrou)
	Sons.golpe(Acoes._som(id), meio, quebrou, golpes, _dano)
	if quebrou:
		_dano = 0.0
		mundo.definir_bloco(p, Mundo.Bloco.AR)
		if dele[2] > 0:
			Jogo.drops.soltar(dele[1], dele[2], Vector3(p) + Vector3(0.5, 0.3, 0.5))

func salvar() -> Dictionary:
	return {"ferramenta": ferramenta, "andou": andou}

func carregar(d: Dictionary) -> void:
	ferramenta = StringName(d.get("ferramenta", ""))
	andou = d.get("andou", 0.0)
