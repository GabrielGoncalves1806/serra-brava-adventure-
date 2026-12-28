extends RefCounted
class_name Rede
# Tudo que está ligado junto, por fio ou por esteira: quanto se gera, quanto se usa, e a que passo isso deixa andar.

var gera := 0
var usa := 0
var dentro: Array[Estrutura] = []

# 0 = sem energia, 1 = na velocidade cheia. Faltou força, todo mundo divide o que há.
func passo() -> float:
	if gera <= 0:
		return 0.0
	return 1.0 if usa <= gera else gera / float(usa)

func por_cento() -> int:
	return floori(passo() * 100.0)

func falta() -> bool:
	return gera > 0 and usa > gera

func conta() -> String:
	return "Rede: gera %d, usa %d" % [gera, usa]

func texto() -> String:
	return conta() + (". Falta força: tudo anda a %d%%" % por_cento() if falta() else "")
