extends Node
class_name Progressao
# A jornada: anota o que já foi feito e, por aí, quais objetivos acabaram. Feito uma vez, continua feito.

var _feitos: Dictionary = {}  # condição ("fabricou:machado1") -> true

func _enter_tree() -> void:
	add_to_group("persistente")
	Eventos.item_fabricado.connect(func(id: StringName) -> void: marcar("fabricou:" + id))
	Eventos.construido.connect(func(id: StringName, _p: Vector3i) -> void: marcar("construiu:" + id))
	Eventos.extraiu.connect(func(id: StringName) -> void: marcar("extraiu:" + id))
	Eventos.plantou.connect(func(_cultura: String) -> void: marcar("plantou"))
	Eventos.automatizou.connect(marcar)
	_recontar()

func marcar(condicao: String) -> void:
	if _feitos.has(condicao):
		return
	_feitos[condicao] = true
	var antes := Jogo.concluidos
	_recontar()
	for id: String in Jogo.concluidos:
		if not antes.has(id):
			Eventos.objetivo_concluido.emit(id)

func feito(condicao: String) -> bool:
	return Array(condicao.split("|")).any(func(c: String) -> bool: return _feitos.has(c))

func passo_feito(obj_id: String, n: int) -> bool:
	for o: Dictionary in Dados.objetivos():
		if o["id"] == obj_id:
			return feito(o["condicoes"][n])
	return false

# O primeiro por fazer. {} = acabou tudo o que já existe no jogo.
func atual() -> Dictionary:
	for o: Dictionary in Dados.objetivos():
		if not o.get("em_breve", false) and not Jogo.concluidos.has(o["id"]):
			return o
	return {}

static func libera(obj_id: String) -> Array:
	return Dados.receitas().filter(func(r: Dictionary) -> bool: return r["requer_objetivo"] == obj_id) \
		.map(func(r: Dictionary) -> String: return r["id"])

func _recontar() -> void:
	Jogo.concluidos = Dados.objetivos().filter(func(o: Dictionary) -> bool: return o["condicoes"].all(feito)) \
		.map(func(o: Dictionary) -> String: return o["id"])
	Eventos.jornada_mudou.emit()

func id_save() -> StringName:
	return &"progressao"

func salvar() -> Dictionary:
	return {"feitos": _feitos.keys()}

func carregar(d: Dictionary) -> void:
	_feitos.clear()
	for c: String in d.get("feitos", []):
		_feitos[c] = true
	if not d.has("feitos"):
		_deduzir()
	_recontar()

# Save de antes da jornada existir: quem tem uma coisa já passou por tudo que ela exige.
func _deduzir() -> void:
	var tem := {}
	for s: Variant in Jogo.inventario.slots:
		if s != null:
			tem[String(s["id"])] = true
			_feitos["fabricou:" + s["id"]] = true
			_feitos["extraiu:" + s["id"]] = true
	for e: Estrutura in Jogo.construcao.todas():
		tem[e.tipo] = true
		_feitos["fabricou:" + e.tipo] = true
		_feitos["construiu:" + e.tipo] = true
	var ate := -1
	var ids := Dados.objetivos().map(func(o: Dictionary) -> String: return o["id"])
	for r: Dictionary in Dados.receitas():
		if tem.has(r["saida"]):
			ate = maxi(ate, ids.find(r["requer_objetivo"]))
	for i in ate + 1:
		for c: String in Dados.objetivos()[i]["condicoes"]:
			_feitos[c.get_slice("|", 0)] = true
