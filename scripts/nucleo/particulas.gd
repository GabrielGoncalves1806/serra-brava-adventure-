extends RefCounted
class_name Particulas
# O que só enfeita: fumaça, faísca, lasca, poeira, floco, folha e respingo. Com "Reduzidos" nas opções vem menos, nunca nada.
# O que avisa ou machuca (sopro, marca no chão, ponto fraco, a parede que sopra, a coluna que se vê de longe) não passa por aqui.

const CHAVE := "fogo_reduzido"
const RESTA := 0.35   # quanto sobra
const MINIMO := 4     # menos que isto a lasca já não diz que o golpe pegou
const GRUPO := &"enfeite"

static func reduzidos() -> bool:
	return Opcoes.pegar(CHAVE)

static func quantos(cheio: int) -> int:
	return maxi(mini(cheio, MINIMO), roundi(cheio * RESTA)) if reduzidos() else cheio

# Um gerador que fica no mundo: obedece já, a cada troca, e ao voltar pra cena.
static func cuidar(p: CPUParticles3D) -> void:
	p.set_meta(&"cheio", p.amount)
	p.add_to_group(GRUPO)
	p.tree_entered.connect(_ajustar.bind(p))
	_ajustar(p)

# A opção mudou: quem está no mundo acerta na hora. Quem não é gerador de partícula responde a `enfeitar()`.
static func aplicar() -> void:
	Fogo.acalmar_chama()
	for no in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GRUPO):
		if no is CPUParticles3D:
			_ajustar(no)
		else:
			no.enfeitar()

static func _ajustar(p: CPUParticles3D) -> void:
	var n := quantos(p.get_meta(&"cheio"))
	if p.amount != n:  # trocar o número recomeça o gerador
		p.amount = n
