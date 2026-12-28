extends Node3D
class_name Pessoa

var nome := ""
var corpo: CorpoVoxel
var boneco: Boneco
var status := Status.new()
var dormindo := false            # deitada: quem cuida é o Sono
var leito := Transform3D.IDENTITY  # a cama em que deitou
var _de := Vector3.ZERO  # onde o corpo estava antes do último passo da física

func montar(mundo: Mundo) -> void:
	corpo = CorpoVoxel.new()
	corpo.mundo = mundo
	corpo.position = mundo.comeco()
	_de = corpo.position
	boneco = Boneco.new()
	boneco.montar()
	boneco.position = corpo.position
	for no: Node in [corpo, boneco, status]:
		add_child(no)

func ocupa(p: Vector3i) -> bool:
	return corpo.ocupa(p)

# Muda de lugar de uma vez, sem deslizar até lá.
func _pular_pra(p: Vector3) -> void:
	corpo.position = p
	corpo.velocidade_y = 0.0
	_de = p
	boneco.position = p

# No começo de um rolamento nada acerta.
func intocavel() -> bool:
	return false

# Carrega uma luz acesa?
func alumia() -> bool:
	return false

# De quantos metros um bicho ouve o que ela faz com as mãos. O passo ele ouve sozinho (Atencao).
func barulho() -> float:
	return 0.0

# Alguma coisa a arrasta: anda isto, sem atravessar nada. false = não saiu do lugar.
func arrastar(quanto: Vector3) -> bool:
	if dormindo:
		return false
	var era := corpo.position
	corpo._andar(Vector3(quanto.x, 0, 0))
	corpo._andar(Vector3(0, 0, quanto.z))
	return corpo.position.distance_to(era) > quanto.length() * 0.2

func ferir(dano: float) -> void:
	if intocavel():
		return
	status.vida = maxf(0.0, status.vida - dano)
	if self == Jogo.jogador:
		Eventos.ferido.emit(dano)

# O golpe de um bicho, vindo de `de`. Devolve no que deu: quem tem escudo pode segurar ou aparar.
func receber(golpe_dele: Dictionary, _de_onde: Vector3) -> Escudo.Defesa:
	ferir(golpe_dele["dano"])
	_marcar(golpe_dele)
	return Escudo.Defesa.PASSOU

# O que o golpe deixa em quem levou, se ele deixa alguma coisa (Males).
func _marcar(golpe_dele: Dictionary) -> void:
	if golpe_dele.has("mal"):
		pegar_mal(StringName(golpe_dele["mal"]))

# Fogo, lentidão ou veneno, venha do golpe ou do chão: a armadura segura a parte dela.
func pegar_mal(qual: StringName) -> void:
	status.males.pegar(qual, segura_mal(Males.geral(qual)))

# De 0 a 1.
func segura_mal(_qual: StringName) -> float:
	return 0.0
