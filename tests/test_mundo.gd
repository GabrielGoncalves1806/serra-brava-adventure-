extends RefCounted

const AR := 0
const GRAMA := 1
const TERRA := 2
const PEDRA := 3

func _mundo() -> Mundo:
	var m := Mundo.new()
	m._ready()
	return m

func test_definir_bloco_ida_volta() -> bool:
	var m := _mundo()
	var p := Vector3i(10, 30, 10)
	m.definir_bloco(p, GRAMA)
	return m.bloco(p) == GRAMA

func test_limites_mapa() -> bool:
	var m := _mundo()
	if m.bloco(Vector3i(Mundo.DE - 1, 0, 0)) != AR:
		return false
	if m.bloco(Vector3i(Mundo.ATE, 0, 0)) != AR:
		return false
	if m.bloco(Vector3i(0, 0, Mundo.DE - 1)) != AR:
		return false
	if m.bloco(Vector3i(0, 0, Mundo.ATE)) != AR:
		return false
	if m.bloco(Vector3i(0, -1, 0)) != PEDRA:
		return false
	return true

func test_altura() -> bool:
	var m := _mundo()
	m.definir_bloco(Vector3i(0, 30, 0), GRAMA)
	m.definir_bloco(Vector3i(0, 29, 0), PEDRA)
	var h := m.altura(0, 0)
	return h == 31  # primeiro ar acima da grama em y=30

func test_altura_vazio() -> bool:
	var m := _mundo()
	var h := m.altura(0, 0)
	return h == 0  # so rocha abaixo do mapa; ar comeca em y=0

func test_salvar_carregar_diferencas() -> bool:
	var m := _mundo()
	m.definir_bloco(Vector3i(5, 5, 5), GRAMA)
	var salvo := m.salvar()
	var m2 := _mundo()
	m2.carregar(salvo)
	return m2.bloco(Vector3i(5, 5, 5)) == GRAMA

func test_carregar_nao_traz_inexistente() -> bool:
	var m := _mundo()
	var salvo := m.salvar()
	var m2 := _mundo()
	m2.carregar(salvo)
	return m2.bloco(Vector3i(9, 9, 9)) == AR  # AR, nada definido
