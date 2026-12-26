extends RefCounted
class_name Ilhas
# O mar entre as ilhas: quanto ele tem de fundo.

const FUNDO := 6           # blocos de água, no máximo
const COMECA_A_DESCER := 128.0  # m do meio da ilha de casa: até aí é a beirada de mar dela, que tem 1 bloco
const DESCE_A_CADA := 4.0

# Blocos de água nesta coluna, fora da ilha de casa.
static func fundura(x: int, z: int) -> int:
	var dx := x + 0.5 - Mundo.MEIO
	var dz := z + 0.5 - Mundo.MEIO
	return clampi(1 + int((sqrt(dx * dx + dz * dz) - COMECA_A_DESCER) / DESCE_A_CADA), 1, FUNDO)
