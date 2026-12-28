extends Estrutura
class_name Porta
# A porta que vai num vão de parede de bloco: uma célula de largo, duas de alto. Bicho não abre. Duas lado a lado abrem uma pra cada canto.

const ABERTA := 1.75  # quanto a folha gira
const LARGA := 0.94

var aberta := false
var avessa := false  # a dobradiça está do outro lado
var _folha := MeshInstance3D.new()

func _visual() -> void:
	add_to_group("construcao")
	_malha.mesh = Carpintaria.batente()
	_malha.rotation.y = giro * PI / 2.0
	add_child(_malha)
	_folha.mesh = Carpintaria.malha_da_folha()
	_malha.add_child(_folha)
	set_process(false)
	virar(avessa)

# De que lado ela prende.
func virar(outro: bool) -> void:
	avessa = outro
	var lado := -1.0 if avessa else 1.0
	_folha.position = Vector3(-LARGA / 2.0 * lado, 0.0, 0.0)
	_folha.scale = Vector3(LARGA * lado, 0.96, 1.0)
	_folha.rotation.y = _vai()

func _vai() -> float:
	return (ABERTA if avessa else -ABERTA) if aberta else 0.0

func tapa(_c: Vector3i) -> bool:
	return not aberta

func texto_acao() -> String:
	return "Fechar a porta" if aberta else "Abrir a porta"

func interagir(_quem: Node = null) -> void:
	for pessoa: Pessoa in Jogo.pessoas:  # não fecha em cima de ninguém
		if aberta and is_instance_valid(pessoa) and (pessoa.ocupa(celula) or pessoa.ocupa(celula + Vector3i.UP)):
			return
	_mover(not aberta)
	Sons.tocar("colocar", position + Vector3.UP)
	var pra := Vector3i((Basis(Vector3.UP, giro * PI / 2.0) * Vector3.RIGHT).round()) * (-1 if avessa else 1)
	var par := _mundo.ocupados.get(celula + pra) as Porta
	if par != null and par.avessa != avessa and par.giro == giro:  # a de duas folhas abre inteira
		par._mover(aberta)

func _mover(abre: bool) -> void:
	aberta = abre
	set_process(true)
	Eventos.coisa_mudou.emit(self)

func _process(dt: float) -> void:
	super(dt)
	_folha.rotation.y = move_toward(_folha.rotation.y, _vai(), dt * 7.0)
	if _folha.rotation.y == _vai():
		set_process(false)

func caixa() -> AABB:
	var fina := Vector3(1, 2, 0.2)
	var c := position
	if aberta:
		fina = Vector3(0.2, 2, 1)
		c += Basis(Vector3.UP, giro * PI / 2.0) * Vector3(0.45 if avessa else -0.45, 0, 0)
	if giro % 2 == 1:
		fina = Vector3(fina.z, fina.y, fina.x)
	return AABB(c - Vector3(fina.x / 2.0, 0, fina.z / 2.0), fina)
