extends RefCounted
class_name Nado
# O mar aberto: longe da praia não dá pé. Boia-se, mas nadar é lento, gasta o fôlego, e sem ele a pessoa se afoga. Quem quer ir longe faz um barco.

const BOIA := Mundo.NIVEL_AGUA - 0.4  # y do pé de quem está boiando: a cabeça fica fora
const LENTO := 0.45
const CANSA := 1.3     # fôlego por segundo
const AFOGA := 8.0     # vida por segundo, sem fôlego

static func nadando(j: Jogador) -> bool:
	return j.barco == null and j.corpo.position.y < BOIA + 0.6 and j.corpo.mundo.mar_aberto(j.corpo.position)

# A cada passo. Devolve a velocidade que sobra.
static func passar(j: Jogador, velocidade: float, dt: float) -> float:
	if not nadando(j):
		return velocidade
	var tinha := j.estamina
	j.estamina = maxf(0.0, j.estamina - CANSA * j.acessorios.cansa_nadando() * dt)
	if tinha >= j.estamina_max * 0.98 and j.estamina < j.estamina_max * 0.98:
		Eventos.aviso.emit("Aqui não dá pé, e nadar cansa. Pro outro lado do mar, só de barco")
	if j.estamina <= 0.0:
		if tinha > 0.0:
			Eventos.aviso.emit("Você está se afogando! Volte pra praia")
		j.status.vida = maxf(0.0, j.status.vida - AFOGA * dt)
		if floori(j.status.vida / 12.0) != floori((j.status.vida + AFOGA * dt) / 12.0):
			Eventos.ferido.emit(AFOGA)
	return minf(velocidade, j.velocidade_andar) * LENTO * j.acessorios.nado()
