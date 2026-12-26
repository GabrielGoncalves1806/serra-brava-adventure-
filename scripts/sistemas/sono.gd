extends Node
class_name Sono
# Passar a noite dormindo. O que conta por Jogo.tempo (planta, muda, ogro, bando) já anda junto;
# o que conta por passo entra no grupo "passa_junto" e tem adiantar(dt).

const PASSO := 1.0 / (2.0 * Esteira.VELOCIDADE)  # s: meia esteira. Passo maior perderia tempo em cada uma

# O mundo inteiro anda isto agora.
func adiantar(segundos: float) -> void:
	while segundos > 0.0:
		var dt := minf(PASSO, segundos)
		segundos -= dt
		Jogo.tempo += dt
		get_tree().call_group("passa_junto", "adiantar", dt)
