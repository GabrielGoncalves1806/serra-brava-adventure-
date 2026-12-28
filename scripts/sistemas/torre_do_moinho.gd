extends Estrutura
class_name TorreDoMoinho
# O moinho no mundo: a torre redonda, e o que se faz com ela com e sem uma pá na mão.

const FOLGA := 2.4  # m do meio dela até a parede: usar conta daí

func _visual() -> void:
	super()
	_malha.add_child(MoinhoVivo.new(self))

func moinho() -> Moinho:
	return Jogo.fabrica.peca(self) as Moinho if Jogo.fabrica != null else null

func forca() -> int:
	return moinho().pas if moinho() != null and moinho().trabalhando else 0

func pra_encostar() -> float:
	return FOLGA

# O pé e a varanda são mais largos que o corpo; nos cantos se passa.
func tapa(c: Vector3i) -> bool:
	var longe := Vector2(c.x - celula.x - 2, c.z - celula.z - 2).length()
	return longe < (2.3 if c.y - celula.y < 3 else 1.5)

func texto_acao() -> String:
	var tem := moinho().pas if moinho() != null else 0
	if Jogo.jogador != null and Jogo.jogador.mao() == Moinho.PA:
		return "Prender a pá (%d de %d)" % [tem + 1, Moinho.CABE] if tem < Moinho.CABE else "Já tem as oito pás"
	return "Tirar uma pá (tem %d)" % tem if tem > 0 else ""

func interagir(quem: Node = null) -> void:
	var j := quem as Jogador if quem != null else Jogo.jogador
	var problema := prender(j) if j.mao() == Moinho.PA else j.interacao.retirar(self, Moinho.PA, 1)
	if problema != "" and j == Jogo.jogador:
		Eventos.aviso.emit(problema)

# "" = prendeu.
func prender(j: Jogador) -> String:
	if moinho().pas >= Moinho.CABE:
		return "Já tem as oito pás"
	var problema := j.interacao.guardar(self, Moinho.PA, 1)
	if problema == "":
		Eventos.fez.emit("prendeu_pa", 1)
		if moinho().pas == Moinho.CABE:
			Eventos.fez.emit("oito_pas", 1)
	return problema
