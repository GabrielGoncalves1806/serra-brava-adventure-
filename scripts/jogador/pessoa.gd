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
	var m := corpo.largura / 2.0
	var caixa := AABB(corpo.position - Vector3(m, 0, m), Vector3(corpo.largura, corpo.altura, corpo.largura))
	return caixa.intersects(AABB(Vector3(p), Vector3.ONE))

# Muda de lugar de uma vez, sem deslizar até lá.
func _pular_pra(p: Vector3) -> void:
	corpo.position = p
	corpo.velocidade_y = 0.0
	_de = p
	boneco.position = p

# No começo de um rolamento nada acerta.
func intocavel() -> bool:
	return false

# De quantos metros um bicho ouve o que ela faz com as mãos. O passo ele ouve sozinho (Atencao).
func barulho() -> float:
	return 0.0

func ferir(dano: float) -> void:
	if intocavel():
		return
	status.vida = maxf(0.0, status.vida - dano)
	if self == Jogo.jogador:
		Eventos.ferido.emit(dano)

# O golpe de um bicho, vindo de `de`. Devolve no que deu: quem tem escudo pode segurar ou aparar.
func receber(golpe_dele: Dictionary, _de_onde: Vector3) -> Escudo.Defesa:
	ferir(golpe_dele["dano"])
	return Escudo.Defesa.PASSOU
