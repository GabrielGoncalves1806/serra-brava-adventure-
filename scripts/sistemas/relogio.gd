extends Node
class_name Relogio
# Lê o dia e a noite a partir de Jogo.tempo e avisa quando amanhece.

const SALTO := 5.0  # mais que isto num quadro só é save carregado, não o tempo passando

var _antes := -1.0

# 0 = manhã, 1 = manhã do outro dia.
static func fracao() -> float:
	return fmod(Jogo.tempo, Dados.const_("dia_segundos")) / Dados.const_("dia_segundos")

static func dia() -> int:
	return int(Jogo.tempo / Dados.const_("dia_segundos")) + 1

static func e_noite() -> bool:
	return fracao() >= Dados.const_("noite_de") and fracao() < Dados.const_("noite_ate")

static func periodo() -> String:
	if e_noite():
		return "Noite"
	var f := fracao()
	if f < 0.06 or f >= Dados.const_("noite_ate"):
		return "Amanhecer"
	return "De dia" if f < 0.54 else "Entardecer"

func _process(_dt: float) -> void:
	var passou := Jogo.tempo - _antes
	var virou := int(_antes / Dados.const_("dia_segundos")) + 1 != dia()
	if _antes >= 0 and passou > 0 and passou < SALTO and virou:
		Eventos.dia_mudou.emit(dia())
		Eventos.aviso.emit("Amanheceu. Dia %d" % dia())
	_antes = Jogo.tempo
