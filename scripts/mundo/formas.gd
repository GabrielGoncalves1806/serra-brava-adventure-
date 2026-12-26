extends RefCounted
class_name Formas
# O que se sabe dos blocos que a pessoa põe.

# Só existe porque alguém pôs?
static func de_obra(id: int) -> bool:
	return id >= Mundo.Bloco.TABUA and id != Mundo.Bloco.CARVAO

# A camada do desenho do chão em cada face de um bloco que a pessoa põe.
static func pele(id: int, de_lado: bool) -> int:
	if id == Mundo.Bloco.TABUA:
		return 17 if de_lado else id
	return Mundo.Bloco.TABUA if id == Mundo.Bloco.LISA else id
