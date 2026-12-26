extends RefCounted
# O jogo mudou de nome, mas as partidas de quem já jogava ficam onde sempre estiveram.

func test_o_nome_novo() -> bool:
	return ProjectSettings.get_setting("application/config/name") == "Valbrava" and ProjectSettings.get_setting("display/window/title") == "Valbrava"

func test_as_partidas_na_pasta_de_sempre() -> bool:
	return OS.get_user_data_dir().ends_with("/app_userdata/Serra Brava")

func test_no_celular_continua_o_mesmo_app() -> bool:
	var f := ConfigFile.new()
	return f.load("res://export_presets.cfg") == OK and f.get_value("preset.0.options", "package/unique_name") == "com.serrabrava.jogo" and f.get_value("preset.0.options", "package/name") == "Valbrava"
