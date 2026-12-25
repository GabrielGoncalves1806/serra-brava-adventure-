extends RefCounted
# Cada bioma tem o que só existe nele (tarefa I2).

const SEMENTES := [1, 777, 12345, 99147]
const SO_EM := {
	"arvore_mata": Terreno.Bioma.MATA, "cogumelo": Terreno.Bioma.MATA, "tronco": Terreno.Bioma.MATA,
	"pinheiro_neve": Terreno.Bioma.SERRA, "pedra_neve": Terreno.Bioma.SERRA, Mundo.Bloco.FERRO: Terreno.Bioma.SERRA,
	"arvore_brejo": Terreno.Bioma.PANTANO, "flor_brejo": Terreno.Bioma.PANTANO,
}
const MINIMO := {"cogumelo": 40, "flor_brejo": 15, "tronco": 40, "pinheiro_neve": 40, "arvore_brejo": 100, "arvore_mata": 600}

func test_cada_coisa_no_seu_lugar() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var blocos := Gerador.gerar(semente)
		var conta := {}
		var arvores := {}
		for o: Dictionary in Gerador.objetos(semente, blocos):
			var i: int = o["pos"].x + o["pos"].z * Mundo.TAM.x
			var tipo: Variant = o["tipo"]
			conta[tipo] = conta.get(tipo, 0) + 1
			if SO_EM.has(tipo) and t.bioma[i] != SO_EM[tipo]:
				print("Semente ", semente, ": ", tipo, " no bioma ", t.bioma[i])
				certo = false
			var na_neve := blocos[i + t.topo[i] * Gerador.AREA] == Mundo.Bloco.NEVE
			if tipo is String:
				if (tipo in ["pinheiro_neve", "pedra_neve"]) != (na_neve and tipo in ["pinheiro_neve", "pedra_neve", "arvore", "pedra"]):
					print("Semente ", semente, ": ", tipo, " com neve=", na_neve)
					certo = false
				if ObjetoMundo.TIPOS[tipo].has("copa"):
					arvores[t.bioma[i]] = arvores.get(t.bioma[i], 0) + 1
		for tipo: String in MINIMO:
			if conta.get(tipo, 0) < MINIMO[tipo]:
				print("Semente ", semente, ": só ", conta.get(tipo, 0), " de ", tipo)
				certo = false
		var area := {}
		for b in t.bioma:
			area[b] = area.get(b, 0) + 1
		var mata: float = arvores[Terreno.Bioma.MATA] / float(area[Terreno.Bioma.MATA])
		var campo: float = arvores[Terreno.Bioma.CAMPO] / float(area[Terreno.Bioma.CAMPO])
		if mata < campo * 5.0:
			print("Semente ", semente, ": mata rala, ", mata, " contra ", campo)
			certo = false
	return certo

func test_todo_tipo_tem_modelo() -> bool:
	var certo := true
	for tipo: String in ObjetoMundo.TIPOS:
		for nome: String in ObjetoMundo.VARIANTES.get(tipo, [tipo]):
			if not ResourceLoader.exists("res://assets/modelos/%s.glb" % nome):
				print("sem modelo: ", nome)
				certo = false
	for id: StringName in [&"cogumelo", &"flor_brejo", &"remedio"]:
		certo = certo and Dados.icone(id) != null and Modelos.item(id) != null
	return certo

func _por(tipo: String, o: Objetos, p: Vector3i) -> int:
	var i := Mundo.indice(p)
	o._originais[i] = {"tipo": tipo, "pos": p}
	o._criar(i)
	return i

# Apanhar, e nascer de novo depois de 3 dias: a flor é rara, não pode acabar.
func test_apanha_e_volta_a_nascer() -> bool:
	var m := Mundo.new()
	for x in range(100, 120):
		for z in range(100, 120):
			m.blocos[Mundo.indice(Vector3i(x, 33, z))] = Mundo.Bloco.LAMA
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	Jogo.tempo = 100.0
	var o := Objetos.new()
	o._mundo = m
	var certo := true
	for tipo: String in ["cogumelo", "flor_brejo", "graveto"]:
		var p := Vector3i(110, 34, 110)
		var i := _por(tipo, o, p)
		o.em(p).interagir(null)
		certo = certo and Jogo.inventario.contar(StringName(tipo)) == 1 and o.em(p) == null
		Jogo.tempo += 3 * 240 + 1
		o.renascer()
		if (o.em(p) != null) != (tipo != "graveto"):
			print(tipo, " voltou=", o.em(p) != null)
			certo = false
		if o.em(p) != null:
			o.em(p).arrancar()
		o._originais.erase(i)
		o._removidos.erase(i)
		o._vivos.erase(i)
	o.free()
	Jogo.drops.free()
	m.free()
	Jogo.tempo = 0.0
	return certo

func test_remedio_cura() -> bool:
	var inv := Inventario.new()
	inv.adicionar(&"flor_brejo", 2)
	inv.adicionar(&"fruta", 2)
	var receita: Dictionary = Dados.receitas().filter(func(r: Dictionary) -> bool: return r["id"] == "remedio")[0]
	var certo := not Craft.fabricar(receita, inv, []) and Craft.fabricar(receita, inv, [&"fire"]) and inv.contar(&"remedio") == 1
	var s := Status.new()
	s.vida = 30.0
	s.fome = 80.0
	certo = certo and s.comer(&"remedio") == "" and s.vida >= 85.0
	s.vida = 50.0
	certo = certo and s.comer(&"cogumelo") == "" and s.fome > 85.0
	s.free()
	return certo
