extends RefCounted
# A ilha pronta guardada no aparelho (L60): volta igual, e arquivo estragado ou de outra versão nunca vira ilha errada.

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

func _info(id: String, semente := 777) -> Dictionary:
	return Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == id)[0]

func _retrato(i: Ilha) -> Array:
	var cavernas := i.janelas.map(func(j: Dictionary) -> Array: return [j["de"], j["semente"], str(j["salas"]), str(j["bocas"]), hash(str(j["enfeites"]))])
	return [hash(i.trecho.blocos), hash(i.trecho.topo), hash(i.trecho.bioma), hash(str(i.trecho.rio)), hash(str(i.objetos)), hash(str(i.por_chunk)), str(i.baus), str(i.ruinas), str(i.terreiros), i.mirante, cavernas]

func _limpar() -> void:
	for f in DirAccess.get_files_at(Ilha.PASTA) if DirAccess.dir_exists_absolute(Ilha.PASTA) else PackedStringArray():
		DirAccess.remove_absolute(Ilha.PASTA + "/" + f)

func test_volta_do_disco_igual() -> bool:
	_limpar()
	var certo := []
	for id: String in ["farol", "grande"]:
		var feita := Ilha.new(_info(id), 777).trazer("v1")
		var arquivo := Ilha.new(_info(id), 777).arquivo("v1")
		certo.append(FileAccess.file_exists(arquivo))
		var lida := Ilha.new(_info(id), 777)
		certo.append(lida.ler("v1") and _retrato(lida) == _retrato(feita))
		certo.append(FileAccess.get_file_as_bytes(arquivo).size() < 3000000)
	_limpar()
	return _certo(certo)

func test_outra_versao_outra_semente_ou_sem_carimbo_nao_vale() -> bool:
	_limpar()
	var feita := Ilha.new(_info("farol"), 777).trazer("v1")
	var certo := [not Ilha.new(_info("farol"), 777).ler("v2"), not Ilha.new(_info("farol", 778), 778).ler("v1")]
	Ilha.new(_info("farol"), 777).trazer("")  # no projeto não tem carimbo
	certo.append(DirAccess.get_files_at(Ilha.PASTA).size() == 1 and not Ilha.new(_info("farol"), 777).ler(""))
	certo.append(_retrato(Ilha.new(_info("farol"), 777).trazer("v2")) == _retrato(feita))
	_limpar()
	return _certo(certo)

func test_arquivo_estragado_levanta_de_novo() -> bool:
	_limpar()
	var feita := _retrato(Ilha.new(_info("farol"), 777).trazer("v1"))
	var arquivo := Ilha.new(_info("farol"), 777).arquivo("v1")
	var bom := FileAccess.get_file_as_bytes(arquivo)
	var certo := []
	var torto := bom.duplicate()
	torto[bom.size() / 2] = (torto[bom.size() / 2] + 77) % 256
	for ruim: PackedByteArray in [PackedByteArray(), bom.slice(0, 9), bom.slice(0, bom.size() / 2), torto, "isto não é uma ilha".to_utf8_buffer()]:
		var f := FileAccess.open(arquivo, FileAccess.WRITE)
		f.store_buffer(ruim)
		f.close()
		certo.append(not Ilha.new(_info("farol"), 777).ler("v1"))
		certo.append(_retrato(Ilha.new(_info("farol"), 777).trazer("v1")) == feita)
		certo.append(FileAccess.get_file_as_bytes(arquivo) == bom)  # e conserta o arquivo
	_limpar()
	return _certo(certo)

func test_a_pasta_nao_cresce_pra_sempre() -> bool:
	_limpar()
	for semente in range(1, 10):
		Ilha.new(_info("farol", semente), semente).trazer("v1")
	var certo := [DirAccess.get_files_at(Ilha.PASTA).size() == Ilha.GUARDA, Ilha.new(_info("farol", 9), 9).ler("v1")]
	_limpar()
	return _certo(certo)
