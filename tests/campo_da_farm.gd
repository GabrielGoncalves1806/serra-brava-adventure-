extends RefCounted
# Um campo liso no meio da ilha, pros testes da farm.

const Q := Vector3i(150, 50, 150)

var p: Principal
var m: Mundo

func abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	m = Jogo.mundo
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	p.objetos.terminar()
	for x in range(-2, 26):
		for z in range(-2, 26):
			for y in range(-6, 14):
				var c := Q + Vector3i(x, y, z)
				var o: ObjetoMundo = m.ocupados.get(c)
				if o != null:
					o.destruido.emit(o)
					o.arrancar()
				m.blocos[Mundo.indice(c)] = Mundo.Bloco.AR if y >= 0 else Mundo.Bloco.TERRA
	p.objetos._removidos.clear()
	p.jogador.corpo.position = Vector3(Q + Vector3i(22, 0, 22)) + Vector3(0.5, 0, 0.5)
	Jogo.tempo = 1000.0
	for i in 2:
		await Engine.get_main_loop().process_frame

func fechar() -> void:
	p.free()
	Jogo.tempo = 0.0

func objeto(tipo: String, c: Vector3i) -> ObjetoMundo:
	var o := ObjetoMundo.new()
	o.configurar(tipo, Q + c)
	o.fincar(m)
	p.add_child(o)
	return o

func bloco(c: Vector3i, id: int) -> void:
	m.blocos[Mundo.indice(Q + c)] = id

func construir(id: StringName, c: Vector3i, giro := 0) -> Estrutura:
	Jogo.construcao.colocar(id, Q + c, giro)
	return Jogo.construcao.em(Q + c)

# Uma peça da fábrica em cima de uma construção qualquer (baú, que não pede energia), ou no lugar da que já está ali.
func peca(b: RefCounted, c: Vector3i, no_lugar := false) -> void:
	if not no_lugar:
		construir(&"bau", c)
	Jogo.fabrica._pecas[Q + c] = b
	Jogo.fabrica._refazer = true

# Um gerador com lenha pra semanas, e um fio até uma esteira de cada linha.
func ligar_tudo() -> void:
	var g := construir(&"gerador", Vector3i(14, 0, 14))
	(Jogo.fabrica.peca(g) as Maquina).entrada[&"madeira"] = 100000
	for e: Estrutura in Jogo.construcao.todas():
		if e.tipo == "esteira":
			Jogo.fabrica.ligar(g, e)

func andar(b: Braco, segundos: float) -> void:
	for i in roundi(segundos * 20):
		b.processar(0.05, true)

func no_chao(id: StringName) -> int:
	var n := 0
	for d in Jogo.drops.lista():
		n += d.n if d.id == id else 0
	return n

static func certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print(partes)
	return false
