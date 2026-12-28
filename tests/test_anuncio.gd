extends RefCounted
# A ilha aberta aparece sozinha pra quem procura, e some quando fecha. Aqui o grito não sai desta máquina.

const BOA := {"jogo": "valbrava", "ilha": "Ilha 1", "quem": "Ana", "n": 1, "cabem": 4, "versao": "abc", "porta": 24570, "forte": true}

func _bytes(d: Variant) -> PackedByteArray:
	return JSON.stringify(d).to_utf8_buffer()

func test_quem_procura_acha_e_quem_fecha_some() -> bool:
	var porta := randi_range(20000, 60000)
	var grita := Anuncio.new()
	var escuta := Anuncio.new()
	var certo := [grita.so_aqui and escuta.so_aqui, escuta.escutar(porta) == OK]
	grita.gritar(func() -> Dictionary: return BOA, porta)
	var limite := Time.get_ticks_msec() + 5000
	while escuta.achadas.is_empty() and Time.get_ticks_msec() < limite:
		grita.passar()
		escuta.passar()
		OS.delay_msec(5)
	var dela: Dictionary = escuta.achadas.get("127.0.0.1", {})
	certo.append(dela.get("ilha") == "Ilha 1" and dela.get("quem") == "Ana" and dela.get("porta") == 24570 and dela.get("forte") == true)
	grita.parar()
	escuta.passar(Time.get_ticks_msec() + Anuncio.SOME_MS + 1)
	certo.append(escuta.achadas.is_empty())
	escuta.parar()
	if certo.has(false):
		print("anuncio: ", certo, dela)
	return not certo.has(false)

func test_so_entra_na_lista_o_que_e_uma_ilha() -> bool:
	var certo := [Anuncio.ler(_bytes(BOA)).get("quem") == "Ana"]
	for torto: Variant in [[], "oi", {}, BOA.merged({"jogo": "outro"}, true), BOA.merged({"jogo": 3}, true), BOA.merged({"ilha": 3}, true), BOA.merged({"porta": "24570"}, true),
			BOA.merged({"porta": 80}, true), BOA.merged({"versao": "x".repeat(60)}, true), BOA.merged({"quem": "x".repeat(900)}, true)]:
		certo.append(Anuncio.ler(_bytes(torto)).is_empty())
	certo.append(Anuncio.ler(PackedByteArray([255, 0, 12])).is_empty())
	certo.append(Anuncio.ler(_bytes(BOA.merged({"quem": "Ana\nMaria"}, true))).get("quem") == "Ana Maria")
	if certo.has(false):
		print("ler: ", certo)
	return not certo.has(false)

# Os endereços daqui são os de exemplo dos livros, e os privados mais comuns: não são de ninguém.
func test_grita_so_nas_redes_de_casa() -> bool:
	var pra := Anuncio.pra_todos(PackedStringArray(["127.0.0.1", "203.0.113.7", "10.1.2.3", "10.1.2.9", "172.20.0.5", "172.40.0.5", "fe80::1"]))
	return pra.size() == 3 and pra[0] == "255.255.255.255" and pra[1] == "10.1.2.255" and pra[2] == "172.20.0.255"

func test_o_grito_nao_leva_nada_do_aparelho() -> bool:
	var d: Dictionary = Junto._o_que_gritar()
	var chaves := d.keys()
	chaves.sort()
	return chaves == ["cabem", "forte", "ilha", "n", "porta", "quem", "versao"] and not JSON.stringify(d).contains(Junto.meu_numero())
