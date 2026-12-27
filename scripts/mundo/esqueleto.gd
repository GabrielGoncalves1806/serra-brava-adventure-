extends RefCounted
class_name Esqueleto
# Bicho de pele inteira: uma malha só, que os ossos dobram, desenhada de uma vez, seja qual for o número de juntas. Aqui fica o que serve pra qualquer um deles:
# carregar, girar osso, pôr um pé no lugar (perna de dois ossos), e a corrente que atrasa e balança (rabo, pescoço).
# Em repouso nenhum osso tem giro, só lugar: o giro de um osso é sempre contado da pose em que o modelo foi feito.
# Quem dobra a pele é o shader (ossos.gdshaderinc), e não o Skeleton3D: medido no OpenGL, o dele custa várias vezes mais por bicho. O GLB continua sendo um com esqueleto comum.
# Uso: girar, deslocar, por_o_pe... e no fim `vestir()`, uma vez por quadro.

const CABEM := 64            # ossos; o mesmo número, vezes três, está no shader

static var _prontos: Dictionary = {}   # nome -> {malha, nomes, pais, casas}

var pele := MeshInstance3D.new()
var _tinta: ShaderMaterial
var _feito: Dictionary
var _id: Dictionary = {}
var _giro: Array[Basis] = []
var _lugar := PackedVector3Array()     # de cada osso, contado do pai
var _mundo: Array[Transform3D] = []    # contado do pé do bicho, do último `vestir`
var _linhas := PackedVector4Array()
var _presos: Dictionary = {}           # Node3D -> osso
var _entregue := false                 # os ossos vieram prontos: quem sabe onde eles estão é `_mundo`

func _init(nome: String, em: Node3D) -> void:
	_feito = _pronto(nome)
	var nomes: Array = _feito["nomes"]
	for k in nomes.size():
		_id[nomes[k]] = k
		_giro.append(Basis.IDENTITY)
		_mundo.append(Transform3D(Basis.IDENTITY, _feito["casas"][k]))
	_lugar = _feito["lugares"].duplicate()
	_linhas.resize(CABEM * 3)
	_tinta = Malha.material_vivo().duplicate()
	pele.mesh = _feito["malha"]
	pele.material_override = _tinta
	pele.custom_aabb = pele.mesh.get_aabb().grow(3.0)
	em.add_child(pele)
	vestir()

# Lê o GLB uma vez: a malha com os ossos e os pesos em CUSTOM0, e a árvore dos ossos.
static func _pronto(nome: String) -> Dictionary:
	if _prontos.has(nome):
		return _prontos[nome]
	var cena: Node = load("res://assets/modelos/%s.glb" % nome).instantiate()
	var e: Skeleton3D = cena.find_children("*", "Skeleton3D", true, false)[0]
	var m: MeshInstance3D = e.find_children("*", "MeshInstance3D", true, false)[0]
	var tudo := m.mesh.surface_get_arrays(0)
	var de: PackedInt32Array = tudo[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = tudo[Mesh.ARRAY_WEIGHTS]
	var osso_de := PackedInt32Array()
	for k in m.skin.get_bind_count():
		osso_de.append(e.find_bone(m.skin.get_bind_name(k)) if m.skin.get_bind_name(k) != &"" else m.skin.get_bind_bone(k))
	var dela := PackedFloat32Array()   # osso e peso num número só: ver ossos.gdshaderinc
	dela.resize(de.size())
	for k in de.size():
		dela[k] = osso_de[de[k]] + pesos[k] * 0.998
	tudo[Mesh.ARRAY_BONES] = null
	tudo[Mesh.ARRAY_WEIGHTS] = null
	tudo[Mesh.ARRAY_TANGENT] = null
	if tudo[Mesh.ARRAY_NORMAL] == null:
		tudo[Mesh.ARRAY_NORMAL] = _normais(tudo[Mesh.ARRAY_VERTEX], tudo[Mesh.ARRAY_INDEX])
	tudo[Mesh.ARRAY_CUSTOM0] = dela
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tudo, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var feito := {"malha": malha, "nomes": [], "pais": PackedInt32Array(), "casas": PackedVector3Array(), "lugares": PackedVector3Array()}
	assert(e.get_bone_count() <= CABEM)
	for k in e.get_bone_count():
		assert(e.get_bone_parent(k) < k)  # o pai vem antes: é a ordem da conta
		feito["nomes"].append(String(e.get_bone_name(k)))
		feito["pais"].append(e.get_bone_parent(k))
		feito["casas"].append(e.get_bone_global_rest(k).origin)
		feito["lugares"].append(e.get_bone_rest(k).origin)
	cena.free()
	_prontos[nome] = feito
	return feito

# Só o que é destes ossos, como coisa solta, com o pivô do primeiro na origem: a dinamite que sai da mão. O que brilha sozinho vai no material aceso.
static func peca(nome: String, ossos: Array) -> ArrayMesh:
	var chave := "%s %s" % [nome, ossos]
	if _prontos.has(chave):
		return _prontos[chave]
	var feito := _pronto(nome)
	var tudo: Array = (feito["malha"] as ArrayMesh).surface_get_arrays(0)
	var pontos: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = tudo[Mesh.ARRAY_COLOR]
	var brilho: PackedVector2Array = tudo[Mesh.ARRAY_TEX_UV]
	var de: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var faces: PackedInt32Array = tudo[Mesh.ARRAY_INDEX]
	var quais := ossos.map(func(o: String) -> int: return feito["nomes"].find(o))
	var pivo: Vector3 = feito["casas"][quais[0]]
	var saida := ArrayMesh.new()
	for acesa: bool in [false, true]:
		var m := Malha.new()
		for t in range(0, faces.size(), 3):
			if range(3).all(func(k: int) -> bool: return int(de[faces[t + k] * 4]) in quais) and (brilho[faces[t]].x >= 1.0) == acesa:
				m.triangulo(pontos[faces[t]] - pivo, pontos[faces[t + 1]] - pivo, pontos[faces[t + 2]] - pivo, cores[faces[t]])
		m.fechar(saida, Malha.material_aceso() if acesa else Malha.material())
	_prontos[chave] = saida
	return saida

# O GLB pode vir sem a normal, e pesa um terço menos: ela é a de cada face, reta. O Godot embaralha a ordem dos pontos, então quem diz quais são os três de uma face é o índice.
static func _normais(pontos: PackedVector3Array, faces: PackedInt32Array) -> PackedVector3Array:
	assert(faces.size() == pontos.size())  # cada face com três pontos só dela: ponto dividido teria duas normais
	var n := PackedVector3Array()
	n.resize(pontos.size())
	for t in range(0, faces.size(), 3):
		var a := pontos[faces[t]]
		var reta := (pontos[faces[t + 2]] - a).cross(pontos[faces[t + 1]] - a).normalized()
		for k in 3:
			n[faces[t + k]] = reta
	return n

func nomes() -> Array:
	return _feito["nomes"]

func pais() -> PackedInt32Array:
	return _feito["pais"]

func casas() -> PackedVector3Array:
	return _feito["casas"]

func casa(osso: String) -> Vector3:
	return _feito["casas"][_id[osso]]

func girar(osso: String, giro: Quaternion) -> void:
	_giro[_id[osso]] = Basis(giro)

func girar_em(osso: String, v: Vector3) -> void:
	_giro[_id[osso]] = Basis.from_euler(v)

# Incha a pele deste osso, sem mexer nos que saem dele: só em osso de ponta.
func escalar(osso: String, quanto: Vector3) -> void:
	_giro[_id[osso]] = Basis.from_scale(quanto)

func deslocar(osso: String, quanto: Vector3) -> void:
	_lugar[_id[osso]] = _feito["lugares"][_id[osso]] + quanto

# Onde o osso está com os giros de agora, contado do pé do bicho.
func agora(osso: String) -> Transform3D:
	return _mundo[_id[osso]] if _entregue else _achar(_id[osso])

func _achar(k: int) -> Transform3D:
	var t := Transform3D(_giro[k], _lugar[k])
	k = _feito["pais"][k]
	while k >= 0:
		t = Transform3D(_giro[k], _lugar[k]) * t
		k = _feito["pais"][k]
	return t

# Um lugar preso a um osso, em que se pendura coisa.
func prender(osso: String) -> Node3D:
	var no := Node3D.new()
	pele.add_child(no)
	_presos[no] = _id[osso]
	no.transform = _mundo[_id[osso]]
	return no

func pintar(campo: StringName, valor: Variant) -> void:
	_tinta.set_shader_parameter(campo, valor)

# Manda a pose pra pele.
func vestir() -> void:
	var pais_deles: PackedInt32Array = _feito["pais"]
	_entregue = false
	for k in pais_deles.size():
		var t := Transform3D(_giro[k], _lugar[k])
		_mundo[k] = t if pais_deles[k] < 0 else _mundo[pais_deles[k]] * t
	_mandar()

# O mesmo, com cada osso já calculado, contado do pé do bicho, na ordem de `nomes`. Até o próximo `vestir`, girar, virar e pôr o pé não valem.
func vestir_pronto(ossos: Array[Transform3D]) -> void:
	_entregue = true
	_mundo.assign(ossos)
	_mandar()

func _mandar() -> void:
	var onde: PackedVector3Array = _feito["casas"]
	var linhas := _linhas
	var i := 0
	for k in onde.size():
		var osso := _mundo[k]
		var o := osso * -onde[k]
		var deitado := Projection(Transform3D(osso.basis.transposed(), Vector3.ZERO))  # as linhas da matriz, prontas em Vector4: montar uma a uma custa o dobro
		deitado.x.w = o.x
		deitado.y.w = o.y
		deitado.z.w = o.z
		linhas[i] = deitado.x
		linhas[i + 1] = deitado.y
		linhas[i + 2] = deitado.z
		i += 3
	_linhas = linhas
	if _tinta.shader != Malha.material_vivo().shader:  # mudaram a qualidade
		_tinta.shader = Malha.material_vivo().shader
	_tinta.set_shader_parameter(&"ossos", _linhas)
	for no: Node3D in _presos:
		no.transform = _mundo[_presos[no]]

# Onde uma reta encosta na pele como ela está dobrada agora: [osso, ponto], contados do pé do bicho, ou [] se passa ao largo.
# Desfaz a dobra de cada osso na reta, e só vale a face que é mais dele que dos outros. Umas dezenas de contas: pra uma flecha, não pra todo quadro.
func encostar(de: Vector3, dir: Vector3) -> Array:
	var onde: PackedVector3Array = _feito["casas"]
	var donos := _donos()
	var formas: TriangleMesh = pele.mesh.generate_triangle_mesh()
	var melhor := []
	var perto := INF
	for k in onde.size():
		if not donos.has(k):
			continue
		var volta := (_mundo[k] * Transform3D(Basis.IDENTITY, -onde[k])).affine_inverse()
		var rumo := (volta.basis * dir).normalized()
		var ponto := volta * de
		for tentativa in 8:  # na frente pode ter face de outro osso, que neste repouso não vale
			var bateu := formas.intersect_ray(ponto, rumo)
			if bateu.is_empty():
				break
			if donos[k].has(bateu["face_index"]):
				var ali := volta.affine_inverse() * (bateu["position"] as Vector3)
				if de.distance_to(ali) < perto:
					perto = de.distance_to(ali)
					melhor = [_feito["nomes"][k], ali]
				break
			ponto = bateu["position"] + rumo * 0.001
	return melhor

# osso -> {face: true} das que pesam mais nele.
func _donos() -> Dictionary:
	if _feito.has("donos"):
		return _feito["donos"]
	var tudo := pele.mesh.surface_get_arrays(0)
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var em_ordem: Variant = tudo[Mesh.ARRAY_INDEX]
	var faces: int = (em_ordem.size() if em_ordem != null else tudo[Mesh.ARRAY_VERTEX].size()) / 3
	var donos := {}
	for f in faces:
		var soma := {}
		for j in 3:
			var i: int = em_ordem[f * 3 + j] if em_ordem != null else f * 3 + j
			for k in range(i * 4, i * 4 + 4):
				soma[int(dela[k])] = soma.get(int(dela[k]), 0.0) + fposmod(dela[k], 1.0)
		var dono: int = soma.keys()[0]
		for osso: int in soma:
			if soma[osso] > soma[dono]:
				dono = osso
		donos.get_or_add(dono, {})[f] = true
	_feito["donos"] = donos
	return donos

# Gira o osso pra que fique, contado do pé do bicho, com este giro.
func virar(osso: String, giro: Quaternion) -> void:
	var pai: int = _feito["pais"][_id[osso]]
	_giro[_id[osso]] = (_achar(pai).basis.inverse() if pai >= 0 else Basis.IDENTITY) * Basis(giro)

# Giro que leva uma direção (e o lado dela) da pose de repouso pra outra.
static func quadro(dir: Vector3, lado: Vector3) -> Basis:
	var d := dir.normalized()
	var l := (lado - d * lado.dot(d)).normalized()
	return Basis(d, l, d.cross(l))

static func leva(de: Vector3, lado_de: Vector3, ate: Vector3, lado_ate: Vector3) -> Quaternion:
	return (quadro(ate, lado_ate) * quadro(de, lado_de).inverse()).get_rotation_quaternion()

# A perna: cima e baixo são os dois ossos, ponta é o de baixo deles (o pulso, o jarrete); alvo = onde a ponta vai, contado do pé do bicho; dobra = pra que lado o meio aponta.
# O pé fica com o giro `pisa`. Não estica além do que os ossos têm.
func por_o_pe(cima: String, baixo: String, ponta: String, alvo: Vector3, dobra: Vector3, pisa: Quaternion) -> void:
	var a := agora(cima).origin
	var a0 := casa(cima)
	var b0 := casa(baixo)
	var c0 := casa(ponta)
	var l1 := a0.distance_to(b0)
	var l2 := b0.distance_to(c0)
	var falta := alvo - a
	var d := clampf(falta.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.01)
	var eixo := falta.normalized()
	var sai := (dobra - eixo * dobra.dot(eixo)).normalized()
	var m := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var meio := a + eixo * m + sai * sqrt(maxf(0.0, l1 * l1 - m * m))
	var fim := a + eixo * d
	var eixo0 := (c0 - a0).normalized()
	var sai0 := (b0 - a0) - eixo0 * (b0 - a0).dot(eixo0)
	var normal0 := eixo0.cross(sai0).normalized()
	var normal := eixo.cross(sai).normalized()
	virar(cima, leva(b0 - a0, normal0, meio - a, normal))
	virar(baixo, leva(c0 - b0, normal0, fim - meio, normal))
	virar(ponta, pisa)

# ---------- a corrente que atrasa: cada gomo persegue o giro dele como uma mola, mais mole quanto mais longe
class Corrente:
	var gomos: Array[String]
	var x := PackedVector2Array()   # de cada um: pra cima e pra baixo, pros lados (rad)
	var _v := PackedVector2Array()
	var _dura := PackedFloat32Array()

	func _init(nomes_dela: Array[String], da_raiz: float, da_ponta: float) -> void:
		gomos = nomes_dela
		x.resize(gomos.size())
		_v.resize(gomos.size())
		for k in gomos.size():
			_dura.append(lerpf(da_raiz, da_ponta, k / maxf(gomos.size() - 1.0, 1.0)))

	# alvo = o giro de cada gomo; arrasto = quanto o corpo virou neste passo (pra cima, pros lados): a corrente fica pra trás; firme > 1 = obedece mais depressa
	func passar(alvo: PackedVector2Array, arrasto: Vector2, firme: float, dt: float) -> void:
		var partes := ceili(dt / 0.012)
		for vez in partes:
			var h := dt / partes
			for k in gomos.size():
				var dura := _dura[k] * firme
				_v[k] += ((alvo[k] - x[k]) * dura - _v[k] * 1.15 * sqrt(dura)) * h
				x[k] += _v[k] * h
		for k in gomos.size():
			x[k] = (x[k] - arrasto / gomos.size() * 0.9).clampf(-0.95, 0.95)

	func saltar(alvo: PackedVector2Array) -> void:
		x = alvo.duplicate()
		_v.fill(Vector2.ZERO)
