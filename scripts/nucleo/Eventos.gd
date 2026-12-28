extends Node

signal bloco_mudou(p: Vector3i)
signal coisa_mudou(o: ObjetoMundo)  # apanhou, foi colhida, plantaram nela, abriu ou fechou. Nascer e sumir é com quem cuida dela
signal inventario_mudou()
signal aviso(texto: String)
signal item_fabricado(id: StringName)
signal construido(id: StringName, p: Vector3i)
signal dia_mudou(dia: int)
signal estacao_aberta(estacao: StringName)
signal ferido(dano: float)
signal acertou(bicho: Animal, dano: float, forca: float, cansado: bool)  # o golpe de quem joga nesta máquina
signal extraiu(id: StringName)
signal plantou(cultura: String)
signal objetivo_concluido(id: String)
signal jornada_mudou()
signal receitas_novas(ids: Array)
signal peca_aberta(e: Estrutura)
signal quadro_aberto(e: Estrutura)
signal portal_aberto(e: Estrutura, novo: bool)  # novo = acabou de ser posto, e ainda vai ganhar nome
signal pagina_lida(n: int)
signal qualidade_mudou()
signal teclas_mudaram()
signal automatizou(condicao: String)  # "serrou", "transportou"...
signal fez(condicao: String, quantos: int)  # o resto que a jornada conta: "matou:lobo", "dormiu", "chegou:farol"...
