extends CorpoDeSlime
class_name CorpoDoSlimeRei
# O mesmo corpo do slime, com a coroa no lugar do enfeite, e o pulão: sobe alto, para um instante lá em cima, e despenca.

const SOBE := 3.4           # do tamanho dele, que é uns três do slime

func _init() -> void:
	enfeite = "coroa"

func modelo() -> String:
	return "slime_rei"

func enfeites() -> Array:
	return ["coroa"]

# Bravo: incha e balança de um lado pro outro, com a boca aberta.
func _urro(_r: float) -> void:
	alvo = {"alt": 1.22 + 0.08 * sin(_t * 26.0), "largo": 1.08, "boca": 1.1, "bravo": 1.0, "olho": 1.1, "pende": Vector2(sin(_t * 11.0) * 0.10, 0.0)}
	pressa = 14.0

func _pulao(fase: int, p: float) -> void:
	match fase:
		Ataque.Fase.AVISA:
			var s := smoothstep(0.0, 0.5, p)
			var prende := smoothstep(0.68, 0.9, p)
			alvo = {"alt": lerpf(1.0, 0.55, s) - 0.15 * prende, "largo": 1.0 + 0.05 * s, "bravo": 1.0, "olho": 0.8, "boca": 0.3 * s, "pende": Vector2(sin(_t * 36.0) * 0.035 * s, 0.0)}
			pressa = 13.0
		Ataque.Fase.BATE:
			alvo = {"alt": lerpf(1.45, 1.15, p), "bravo": 1.0, "boca": 1.0, "olho": 1.2, "sobe": altura(p), "inclina": lerpf(-0.22, 0.12, p)}
			pressa = 30.0
		_:
			_esborracha(fase, p)
			if p < 0.72:   # espalhado, tentando se juntar: é a hora de bater
				alvo["alt"] = 0.52 + 0.05 * sin(_t * 9.0)
				alvo["largo"] = 1.06
				alvo["olho"] = 0.35
	_ha_golpe = fase

# Do chão ao alto em 55% do tempo, e cai de uma vez.
static func altura(p: float) -> float:
	return SOBE * (1.0 - pow(1.0 - p / 0.55, 2.0) if p < 0.55 else 1.0 - pow((p - 0.55) / 0.45, 2.0)) / 3.0
