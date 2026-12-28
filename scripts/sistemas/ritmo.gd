extends RefCounted
class_name Ritmo
# O que faz um chefe não se decorar: qual é o próximo golpe, se ele segura um pouco antes de bater, e quantos emenda. Quem bate continua sendo o Ataque.
# `ritmo`, em Animal.ESPECIES: segura = os golpes que às vezes seguram; combo = [menos, mais] golpes que ele emenda na fúria; sozinho = os que não entram em combo nem saem dois seguidos.

const CHANCE := 0.33            # de segurar
const SEGURA_S := [0.4, 0.75]
const EMENDA_S := 0.3           # de descanso entre dois golpes do combo
const EMENDA_FOLGA := 0.12
const NO_FIM := 1.4             # e por quanto o descanso do último se multiplica

var _regra: Dictionary
var _sorte := RandomNumberGenerator.new()
var _saco: Array = []
var _da_vez := ""
var _foram: Array[String] = []  # os dois últimos
var _faltam := 0                # deste combo

func _init(regra: Dictionary, semente: int) -> void:
	_regra = regra
	_sorte.seed = semente

# Luta nova, ou fase nova. com = o golpe que abre; "" = qualquer um.
func comecar(com := "") -> void:
	_saco.clear()
	_foram.clear()
	_da_vez = com
	_faltam = 0

# Olhar não gasta: quem gasta é `dar`.
func proximo(ordem: Array) -> String:
	if _da_vez == "":
		_da_vez = _tirar(ordem)
	return _da_vez

# Os golpes da ordem, duas vezes cada, embaralhados: as porções ficam, a ordem não.
func _tirar(ordem: Array) -> String:
	for vez in 2:
		for k in _saco.size():
			if _pode(_saco[k]):
				return _saco.pop_at(k)
		var novo := ordem + ordem
		for k in range(novo.size() - 1, 0, -1):
			var com := _sorte.randi_range(0, k)
			var era: String = novo[k]
			novo[k] = novo[com]
			novo[com] = era
		_saco.append_array(novo)
	return _saco.pop_front()

func _pode(qual: String) -> bool:
	if qual in _regra.get("sozinho", []) and not _foram.is_empty() and _foram[-1] == qual:
		return false
	return _foram.size() < 2 or _foram[0] != qual or _foram[1] != qual

# Ele vai bater este. Muda os tempos do golpe, que tem que ser uma cópia.
func dar(golpe: Dictionary, qual: String, furia: bool) -> void:
	_da_vez = ""
	_foram.append(qual)
	if _foram.size() > 2:
		_foram.pop_front()
	if qual in _regra.get("segura", []) and _sorte.randf() < CHANCE:
		golpe["segura"] = _sorte.randf_range(SEGURA_S[0], SEGURA_S[1])
	if not furia or not _regra.has("combo") or qual in _regra.get("sozinho", []):
		_faltam = 0
		return
	if _faltam <= 0:
		_faltam = _sorte.randi_range(_regra["combo"][0], _regra["combo"][1])
	_faltam -= 1
	if _faltam > 0:
		golpe["emenda"] = true
		golpe["descansa"] = EMENDA_S
		golpe["folga"] = EMENDA_FOLGA
	else:
		golpe["descansa"] *= NO_FIM

# Perdeu o combo: bateu na pedra, ou derrubaram ele.
func parar() -> void:
	_faltam = 0
