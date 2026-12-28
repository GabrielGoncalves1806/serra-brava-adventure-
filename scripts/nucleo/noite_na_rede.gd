extends Node
class_name NoiteNaRede
# Quem deitou em que cama, e a noite passando: quem decide é o Sono de quem hospeda, e o de quem visita escurece e clareia junto.
# Mora em Junto.noite: o mesmo lugar nos dois jogos.

# Hospedando: esta pessoa usou esta cama. É nela que acorda se desmaiar e, se der, dorme.
func deitar(quem: Amigo, cama: Vector3i, dorme: bool) -> void:
	if quem.id != 0:
		_deite.rpc_id(quem.id, cama, dorme)

# Os outros ficam sabendo que falta deitar.
func contar_que_deitou(quem: Pessoa) -> void:
	var nome: String = quem.nome if quem is Amigo else Junto.gente.get(1, {}).get("nome", "")
	for outro: Pessoa in Jogo.pessoas:
		if outro != quem and not outro.dormindo:
			Junto.conta.aviso(outro, "%s deitou. A noite passa quando todos deitarem" % nome)

# A noite mudou de fase, com `segundos` até a manhã.
func virou(fase: Sono.Fase, segundos: float) -> void:
	for id: int in Junto.corpos.amigos:
		contar_a(id, fase, segundos)

# Quem chega no meio dela a encontra andando.
func contar_a(id: int, fase: Sono.Fase, segundos: float) -> void:
	if id != 0:
		_virou.rpc_id(id, fase, Jogo.tempo, segundos)

@rpc("authority", "call_remote", "reliable", 0)
func _deite(cama: Vector3i, dorme: bool) -> void:
	var e: Estrutura = Jogo.construcao.em(cama) if Junto.corpos.palco != null else null
	if e == null:
		return
	Jogo.sono.cama = cama
	if dorme:
		Jogo.sono.deitar(Jogo.jogador, e)

@rpc("authority", "call_remote", "reliable", 0)
func _virou(fase: int, tempo: float, segundos: float) -> void:
	if Junto.corpos.palco != null and not Jogo.mando and fase in Sono.Fase.values() and is_finite(tempo) and is_finite(segundos):
		Jogo.sono.por_de_fora(fase, tempo, clampf(segundos, 0.0, Dados.const_("dia_segundos")))
