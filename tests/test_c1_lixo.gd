extends RefCounted

const APAGAR: Array[String] = [
	"res://scripts/jogador/boneco.gd",
	"res://scripts/mundo/menu_mundo.gd",
	"res://scripts/teste_botao.gd.uid",
	"res://scripts/teste_botao2.gd.uid",
	"res://scripts/teste_direto.gd.uid",
	"res://scripts/teste_inspecionar.gd.uid",
	"res://scripts/teste_montar.gd.uid",
]

func test_lixo_apagado() -> bool:
	var tudo_apagado := true
	for caminho in APAGAR:
		if FileAccess.file_exists(caminho):
			print("Ainda existe: ", caminho)
			tudo_apagado = false
	return tudo_apagado
