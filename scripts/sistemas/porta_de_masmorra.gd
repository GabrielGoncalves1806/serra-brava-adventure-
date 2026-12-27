extends MovelDeMasmorra
class_name PortaDeMasmorra
# A pedra que tapa um vão da dungeon e sobe pro teto. Quatro jeitos: a trancada, que gasta uma chave; a grande, da chave mestra; a do atalho, que só abre por dentro;
# e a grade, que desce em qualquer vão de uma sala que tranca, enquanto a briga dura.

const SOBE := 2.6         # m/s
const DESCE := 9.0

var vao: Planta.Vao
var presa := false        # a grade desceu
var _folha: MeshInstance3D  # null = vão aberto
var _fechos: Array[MeshInstance3D] = []   # um por chave que ela pede, se pede mais de uma
var _grade: MeshInstance3D  # null = nenhuma das duas salas tranca
var _tam := Vector2i.ZERO # metade da largura, e a altura
var _no_x := false        # o vão atravessa no x

func por(da: Masmorra, qual: int, com_grade: bool) -> void:
	masmorra = da
	numero = qual
	vao = da.planta.portas[qual]
	_tam = Alvenaria.VAO.get(vao.liga, Alvenaria.VAO_COMUM)
	var de_lado := Lote.girar(Vector3i(vao.lado.x, 0, vao.lado.y), da.giro)
	_no_x = de_lado.z != 0
	configurar("porta", da.no_mundo(Alvenaria.centro_do_vao(vao)))
	solido = true
	var frente := atan2(de_lado.x, de_lado.z)
	if vao.liga != Planta.Liga.ABERTA:
		_folha = _parte(Ferragem.porta(vao.liga) if vao.custa < 2 else Ferragem.de_fechos(vao.custa), frente, 0.0 if not aberta() else float(_tam.y))
		for k in vao.custa if vao.custa > 1 else 0:
			var f := MeshInstance3D.new()
			f.mesh = Ferragem.fecho_aceso()
			f.position = Ferragem.onde_o_fecho(k, vao.custa)
			f.visible = false
			_folha.add_child(f)
			_fechos.append(f)
	if com_grade:
		_grade = _parte(Ferragem.grade(_tam), frente, float(_tam.y))
		_grade.position += Vector3(de_lado) * (0.0 if _folha == null else 0.42)

func _visual() -> void:
	pass

func _parte(malha: ArrayMesh, frente: float, alto: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.rotation.y = frente
	m.position.y = alto
	add_child(m)
	return m

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for k in range(-_tam.x, _tam.x + 1):
		for y in _tam.y:
			lista.append(celula + (Vector3i(k, y, 0) if _no_x else Vector3i(0, y, k)))
	return lista

func aberta() -> bool:
	return masmorra.estado.aberta(numero)

func fechada() -> bool:
	return presa or not aberta()

func tapa(_c: Vector3i) -> bool:
	return fechada()

func caixa() -> AABB:
	if not fechada():
		return AABB(position + Vector3.UP * 60.0, Vector3.ZERO)
	var t := Vector3(_tam.x * 2 + 1, _tam.y, 0.4) if _no_x else Vector3(0.4, _tam.y, _tam.x * 2 + 1)
	return AABB(position - Vector3(t.x / 2.0, 0, t.z / 2.0), t)

# Quantos fechos já têm a chave na mão de alguém.
func fechos_acesos() -> int:
	return vao.custa if aberta() else mini(masmorra.estado.chaves(), vao.custa)

# De que sala se está olhando pra ela.
func _do_lado(p: Vector3) -> int:
	var pra := Lote.girar(Vector3i(vao.lado.x, 0, vao.lado.y), masmorra.giro)
	return vao.ate if (p - position).dot(Vector3(pra)) > 0 else vao.de

func texto_acao() -> String:
	if presa or aberta() or Jogo.jogador == null:
		return ""
	if masmorra.estado.motivo(numero, _do_lado(Jogo.jogador.corpo.position)) != "":
		return "Porta grande" if vao.liga == Planta.Liga.MESTRA else "Porta trancada"
	return {Planta.Liga.CHAVE: "Abrir com a chave", Planta.Liga.MESTRA: "Abrir com a chave mestra"}.get(vao.liga, "Abrir a passagem")

func interagir(quem: Node = null) -> void:
	var autor: Jogador = quem as Jogador if quem != null else Jogo.jogador
	if aberta() or autor == null:
		return
	var problema := masmorra.estado.abrir(numero, _do_lado(autor.corpo.position))
	if problema != "":
		Sons.tocar("trancada", position + Vector3.UP)
		if autor == Jogo.jogador:
			Eventos.aviso.emit(problema)
		return
	Sons.tocar("destranca", position + Vector3.UP)
	if vao.liga == Planta.Liga.MESTRA and autor == Jogo.jogador:
		Eventos.fez.emit("porta_grande:" + masmorra.planta.id, 1)
	soltar()

# Já não segura ninguém: a pedra sobe.
func soltar() -> void:
	Sons.tocar("porta_grande" if vao.liga == Planta.Liga.MESTRA else "porta_sobe", position + Vector3.UP)
	set_process(true)

# A grade desce, ou sobe. Com alguém embaixo, espera: devolve false.
func prender(sim: bool) -> bool:
	if _grade == null or presa == sim:
		return true
	if sim and _tem_alguem():
		return false
	presa = sim
	Sons.tocar("grade_desce" if sim else "grade_sobe", position + Vector3.UP)
	set_process(true)
	return true

# O corpo inteiro: com o ombro no vão, a grade prendia a pessoa, e o corpo se soltava subindo pela rocha até a rua.
func _tem_alguem() -> bool:
	var dela := celulas()
	for quem: Node3D in Jogo.pessoas + (Jogo.fauna.bichos if Jogo.fauna != null else []):
		if is_instance_valid(quem) and dela.any(quem.corpo.ocupa):
			return true
	return false

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	if _folha != null:
		_folha.position.y = move_toward(_folha.position.y, float(_tam.y) if aberta() else 0.0, dt * SOBE)
		_folha.visible = _folha.position.y < _tam.y - 0.01
		for k in _fechos.size():
			_fechos[k].visible = k < fechos_acesos()
	if _grade != null:
		_grade.position.y = move_toward(_grade.position.y, 0.0 if presa else float(_tam.y), dt * (DESCE if presa else SOBE))
		_grade.visible = _grade.position.y < _tam.y - 0.01
