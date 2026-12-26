extends RefCounted
# Joga a dungeon de prova no mundo: só anda por onde dá pra andar, só mexe no que está do lado, e abre as portas na ordem que o sorteio mandar.

var t: RefCounted  # dungeon_de_teste
var d: Masmorra
var feitos := 0

func _init(de: RefCounted) -> void:
	t = de
	d = de.d

# "" = chegou na sala do chefe; senão, por que parou. ate = quantas coisas faz antes de largar no meio.
func jogar(semente: int, ate := 999) -> String:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	for volta in 60:
		if feitos >= ate:
			return "largou no meio"
		var chao: Dictionary = t.chao()
		var salas: Dictionary = t.salas_de(chao)
		if salas.has(Planta.CHEFE):
			return "" if d.estado.tem_mestra() else "entrou na sala do chefe sem a chave mestra"
		if d.estado.chaves() < 0:
			return "gastou chave que não tinha"
		if not _cuidar_das_salas(chao, salas) and not _abrir_porta(chao, sorte):
			return "ficou preso: salas %s, estado %s" % [salas.keys(), d.estado.salvar()]
		feitos += 1
	return "andou em círculo"

func _cuidar_das_salas(chao: Dictionary, salas: Dictionary) -> bool:
	for k: int in salas:
		var s: Planta.Sala = d.planta.salas[k]
		var viva: SalasVivas.Viva = d.vivas.salas[k]
		if viva.chave != null:
			if chao.has(viva.chave.celula):
				t.ir(viva.chave.celula)
				return viva.chave == null
		if d.estado.feitas.has(k):
			continue
		if s.tipo == "luta":
			t.ir(salas[k])
			if viva.bichos.is_empty():
				t.olhar()
			if t.salas_de(t.chao()).size() != 1:
				return false  # não trancou
			t.matar(k)
			return d.estado.feitas.has(k)
		if s.tipo == "enigma":
			for m: MovelDeMasmorra in d.vivas.moveis:
				var onde: Variant = t.do_lado(chao, m.celula) if m.sala == k and m.tipo == "alavanca" and not m.usado() else null
				if onde != null:
					t.ir(onde)
					m.interagir(t.j)
					return m.usado()
	return false

func _abrir_porta(chao: Dictionary, sorte: RandomNumberGenerator) -> bool:
	var numeros: Array = d.vivas.portas.keys()
	while not numeros.is_empty():
		var p: PortaDeMasmorra = d.vivas.portas[numeros.pop_at(sorte.randi() % numeros.size())]
		var onde: Variant = t.do_lado(chao, p.celula) if p.fechada() else null
		if onde == null:
			continue
		t.ir(onde)
		p.interagir(t.j)
		if not p.fechada():
			return true
	return false
