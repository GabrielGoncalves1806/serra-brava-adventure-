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
