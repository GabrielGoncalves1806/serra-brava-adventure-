# A – M7 (Automatizar)

Água vira energia, energia vira produção. **A energia anda por fio esticado de poste em poste** (decisão do dono, 24/12/2026, no estilo do Immersive Engineering). Substitui o `M7.md`.

**Regra do co-op:** a conta (energia, máquina, esteira) mora em classes sem nó, tocadas só pela `Fabrica`. O desenho lê a conta e nunca decide nada.
**Visual:** low poly de facetas, como o resto. Modelo novo em `assets/modelos/`, spec em `referencia/modelos/`.

## A1 Rio
Ler: CONTRATOS §Mundo, §Gerador.
Teste: `tests/test_rio.gd`, `tests/test_c1_gerador.gd`
Pode mexer: `scripts/mundo/gerador.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/agua.gdshader`
Fazer:
- Toda ilha tem um rio de uns 3 blocos de largura: nasce num poço, passa a uns 15 m do centro e deságua no mar. Mesma semente, mesmo rio.
- Margem plana de 3 blocos, um tico acima da água, e daí sobe 1 por vez: dá pra entrar, sair e construir do lado.
- `Mundo.correnteza(p)` diz pra onde a água anda. Mar, poço e água represada = zero.
- A água do rio corre na tela, no sentido da correnteza.
Na mão: siga o rio do poço até o mar, entre e saia dele.
Não fazer: cachoeira, rio que arrasta gente ou item.

## A1b Beira do rio
Pode mexer: `scripts/mundo/relva.gd`, `scripts/mundo/relva.gdshader`, `scripts/mundo/agua.gdshader`, `referencia/modelos/junco.json`, `referencia/modelos/nenufar.json`, `assets/modelos/junco.glb`, `assets/modelos/junco.glb.import`, `assets/modelos/nenufar.glb`, `assets/modelos/nenufar.glb.import`
Fazer: touceira de junco na margem e nenúfar na água parada do poço. Só enfeite, como a grama.
Na mão: olhe a nascente de perto.
Não fazer: colher.

## A2 Construção grande
Ler: CONTRATOS §Construcao.
Teste: `tests/test_construcao_grande.gd`
Pode mexer: `scripts/sistemas/construcao.gd`, `scripts/sistemas/estrutura.gd`, `scripts/jogador/acoes.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/objeto_mundo.gd`
Fazer: a linha de `ESTRUTURAS` ganha `base` (células em x, y, z com giro 0) e `na_agua`; o modelo montado e em escala sai de `Obras.obra(id)`. Construção grande ocupa tudo ou não entra, cresce pro lado oposto de quem coloca, e quebrar qualquer pedaço tira ela inteira.
- `na_agua` = só entra na água corrente e se vira sozinha pra correnteza.
Pronto quando: serraria 2×2×2 e roda d'água 3×3×1 entram, giram, salvam e saem sem deixar célula presa.
Não fazer: energia.

## A3 Energia
Ler: CONTRATOS §Energia, §Fabrica.
Teste: `tests/test_energia.gd`
Pode mexer: `scripts/sistemas/energia.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `data/itens.json`, `referencia/modelos/poste.json`, `assets/modelos/poste.glb`, `assets/modelos/poste.glb.import`
Fazer: fonte → fio → máquina. Poste, roda e máquina têm ponta de fio; um rolo liga duas pontas a até 12 m, sem chão no meio.
Pronto quando: ligar, quebrar o poste do meio (desliga) e religar. Quebrar devolve o fio. Salva e volta igual.
Não fazer: watts, sobrecarga, perda na distância.

## A4 Esticar o fio
Ler: CONTRATOS §Pedidos.
Teste: `tests/test_fio_na_mao.gd`
Pode mexer: `scripts/jogador/fiacao.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/pedidos.gd`, `scripts/sistemas/fios.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/mundo/modelos.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/fio.gdshader`, `referencia/modelos/isolador.json`, `referencia/modelos/roda_apoio.json`, `assets/icones/poste.png`, `assets/icones/poste.png.import`, `assets/modelos/isolador.glb`, `assets/modelos/isolador.glb.import`, `assets/modelos/roda_apoio.glb`, `assets/modelos/roda_apoio.glb.import`
Fazer: com o fio na mão, clique direito numa ponta e depois na outra. O fio acompanha a mão até o segundo clique, verde ou vermelho, com o motivo. Repetir numa ligação que já existe solta o fio e devolve o rolo. O fio pende com barriga. A roda gira na correnteza.
Na mão: leve energia da roda até longe do rio com 3 postes.
Não fazer: choque, tirar fio com ferramenta.

## A5 Serraria
Ler: CONTRATOS §Maquina, §Pedidos.
Teste: `tests/test_maquina.gd`
Pode mexer: `scripts/sistemas/maquina.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/slot.gd`, `scripts/jogador/interacao.gd`, `scripts/sistemas/engenho.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/Eventos.gd`, `scripts/mundo/modelos.gd`, `scripts/ui/mochila.gd`, `scripts/ui/jornada.gd`, `scripts/itens/craft.gd`, `data/receitas.json`, `referencia/modelos/mastro.json`, `assets/modelos/mastro.glb`, `assets/modelos/mastro.glb.import`
Fazer: 3 madeiras viram 5 tábuas em 2,5 s, com energia. E abre a tela: o que entra, o que sai, a mochila, e uma linha dizendo por que está parada.
Pronto quando: sem energia não processa; saída cheia não perde item; quebrar solta o que tinha dentro.
Na mão: encha de madeira, feche e veja o disco girar.
Não fazer: fila de receitas.

## A6 Fornalha automática
Teste: `tests/test_fornalha_automatica.gd`
Pode mexer: `scripts/sistemas/maquina.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/fogo.gd`, `scripts/ui/tela_maquina.gd`
Fazer: com energia, a fornalha funde sozinha o que tiver dentro (as receitas dela, 4 s cada, madeira é o combustível). Sem energia continua à mão, como sempre. O conector só aparece quando tem fio nela ou na mão.
Não fazer: fornalha nova.

## A7 Baú e esteira
Ler: CONTRATOS §Bau, §Esteira.
Teste: `tests/test_esteira.gd`
Pode mexer: `scripts/sistemas/bau.gd`, `scripts/sistemas/esteira.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/carga.gd`, `scripts/ui/tela_maquina.gd`, `scripts/mundo/modelos.gd`, `data/itens.json`, `data/receitas.json`, `assets/icones/bau.png`, `assets/icones/bau.png.import`, `referencia/modelos/bau.json`, `referencia/modelos/esteira_curva.json`, `referencia/modelos/esteira_curva_esp.json`, `assets/modelos/bau.glb`, `assets/modelos/bau.glb.import`, `assets/modelos/esteira_curva.glb`, `assets/modelos/esteira_curva.glb.import`, `assets/modelos/esteira_curva_esp.glb`, `assets/modelos/esteira_curva_esp.glb.import`
Fazer:
- Um item por segmento. A que **sai** da máquina ou do baú leva o que tem lá; a que **chega** entrega. Sem lugar na frente, segura o item.
- Item largado em cima da esteira anda com ela.
- E pega o item que está em cima dela.
- Esteira encostada em esteira ou em máquina ligada recebe a energia dela: um fio basta pra linha inteira.
Pronto quando: linha de 5 com curva leva tábua da serraria ao baú sem perder nem duplicar item.
Não fazer: esteira que sobe, divisor, filtro.

## A8 Bomba e calha
Teste: `tests/test_irrigacao.gd`
Pode mexer: `scripts/sistemas/energia.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/emendas.gd`, `scripts/sistemas/engenho.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/obras.gd`, `data/itens.json`, `data/receitas.json`, `assets/icones/bomba.png`, `assets/icones/bomba.png.import`, `assets/icones/calha.png`, `assets/icones/calha.png.import`, `referencia/modelos/bomba.json`, `referencia/modelos/calha_meio.json`, `referencia/modelos/calha_braco.json`, `referencia/modelos/calha_tampa.json`, `assets/modelos/bomba.glb`, `assets/modelos/bomba.glb.import`, `assets/modelos/calha_meio.glb`, `assets/modelos/calha_meio.glb.import`, `assets/modelos/calha_braco.glb`, `assets/modelos/calha_braco.glb.import`, `assets/modelos/calha_tampa.glb`, `assets/modelos/calha_tampa.glb.import`
Fazer: bomba encostada na água e com energia enche as calhas ligadas nela. A água sobe e desce um degrau por vez, com cascatinha. Canteiro encostado em calha com água cresce 1,8× mais rápido, e a terra escurece.
Não fazer: secar, encher balde.

## A9 Gerador
Teste: `tests/test_gerador_de_energia.gd`
Pode mexer: `scripts/sistemas/maquina.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/fogo.gd`, `scripts/mundo/obras.gd`, `scripts/ui/tela_maquina.gd`
Fazer: queima madeira e dá energia em qualquer lugar da ilha, longe do rio. Aceita madeira por esteira.
Não fazer: outros combustíveis.

## A10 Jornada da automação
Teste: `tests/test_paridade.gd`, `tests/test_progressao.gd`, `tests/test_automacao_na_jornada.gd`
Pode mexer: `data/objetivos.json`, `data/receitas.json`, `scripts/sistemas/progressao.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/maquina.gd`, `scripts/nucleo/Eventos.gd`
Fazer: os objetivos 8, 9 e 10 deixam de ser "em breve" e contam ação de verdade. O fio e o poste liberam junto da roda. O minério de uma ilha dá pra linha inteira com folga: uma de cada coisa gasta até 2/3 dele (com os números da POC, uma linha só levava todo o cobre).
Não fazer: objetivo novo.

## A11 Som das máquinas
Teste: `tests/test_som_de_tudo.gd`
Pode mexer: `referencia/sons/gerar.py`, `scripts/sistemas/sons.gd`, `scripts/sistemas/engenho.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/fiacao.gd`, `assets/sons/serra.ogg`, `assets/sons/serra.ogg.import`, `assets/sons/roda.ogg`, `assets/sons/roda.ogg.import`, `assets/sons/motor.ogg`, `assets/sons/motor.ogg.import`, `assets/sons/fio_1.wav`, `assets/sons/fio_1.wav.import`
Fazer: roda rangendo na água, serra, motor do gerador e da bomba, e o estalo de prender o fio. Só soa trabalhando. Bater em construção nova soa pelo material dela (hoje dá erro).
Na mão: de fone, ande em volta da linha de produção.

## A12 As regras do quebrador
Pedido do dono (D200): uma máquina que derruba, minera e colhe com a ferramenta que tem dentro. Aqui só a conta; a construção, a tela e o desenho vêm depois que ele escolher a forma.
Ler: CONTRATOS §Maquina, §Fabrica, §ObjetoMundo, §Régua da ferramenta.
Teste: `tests/test_quebrador.gd`
Pode mexer: `scripts/sistemas/braco.gd`, `scripts/sistemas/quebrador.gd`, `scripts/sistemas/estrutura.gd`, `scripts/mundo/objeto_mundo.gd`
Fazer:
- `Braco`: o que age na célula da frente, no seu ritmo, e diz por que está parado. `Quebrador` é um. Os dois falam a língua das máquinas.
- Guarda uma ferramenta só: machado, picareta ou enxada. Ela não gasta. A esteira não leva a ferramenta embora.
- Machado: árvore crescida, plantada ou da ilha. Picareta: pedra solta, veio e bloco que nasceu com a ilha, se o nível dela dá conta. Enxada: canteiro maduro, e a terra fica pronta.
- Os golpes são os da régua, um a cada 1,2 s: ferramenta melhor acaba antes.
- Nunca toca em muda, árvore nova, arbusto, canteiro verde, bloco que alguém pôs, construção de qualquer tipo, nem em nada de dungeon, com o chefe vivo ou não.
Não fazer: arar terra crua, juntar do chão.

## A13 As regras do colocador
Ler: CONTRATOS §Maquina, §Pomar, §Construcao.
Teste: `tests/test_colocador.gd`
Pode mexer: `scripts/sistemas/colocador.gd`, `scripts/sistemas/braco.gd`
Fazer:
- Põe na célula da frente o primeiro item de dentro que couber ali: muda na terra, semente no canteiro vazio, bloco inteiro no ar. Um a cada 1,5 s.
- As perguntas são as de quem joga (`Pomar.pode_plantar`, `Mundo.selado`), e nunca em cima de gente nem de bicho.
- Cabe pouco: 20 de cada, e até 4 coisas diferentes. Passou de 4 iguais, o resto está à disposição da esteira que sai dele: um colocador enche e alimenta o próximo.
Não fazer: telha, janela, viga, porta, construção.

## A14 Funil, filtro e a farm que anda
Ler: CONTRATOS §Fabrica, §Maquina, §Braco.
Teste: `tests/test_funil_e_filtro.gd`, `tests/test_farm_sozinha.gd`
Pode mexer: `scripts/sistemas/funil.gd`, `scripts/sistemas/filtro.gd`, `scripts/sistemas/transporte.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/esteira.gd`
Fazer:
- `Funil`: a cada meio segundo junta o que está solto a até 3 blocos dele e entrega, um por um, ao que estiver atrás: esteira (de lado também), baú ou máquina. Cheio ou sem ter pra quem dar, deixa no chão.
- `Filtro`: esteira em que se escolhe um item. Ele segue em frente, e o resto sai pro lado que tiver quem receba. Sem escolha, é uma esteira comum. O que não tem pra onde ir espera: nunca vai pelo caminho errado.
- A `Fabrica` anda o quebrador, o colocador e o funil junto com o resto. O que leva as coisas de um lugar pro outro sai dela pra `Transporte`, porque ela passou de 200 linhas.
- A farm de árvores e a horta se sustentam por 12 dias, sem ninguém por perto, no passo do quadro e no passo grande de quem dorme.
Não fazer: funil que puxa de baú, filtro com lista.

## A15 A farm não morre por azar
A árvore solta 0, 1 ou 2 mudas. Uma farm pequena, cedo ou tarde, tira zeros demais seguidos e para pra sempre, sem ninguém ter errado nada.
Teste: `tests/test_quebrador.gd`
Pode mexer: `scripts/mundo/objeto_mundo.gd`
Fazer: árvore derrubada por máquina solta pelo menos uma muda. Na mão, o sorteio é o de sempre.

## A16 Um colocador alimenta o outro
A A13 prometeu que o que passa de 4 segue adiante, e só a conta solta estava provada.
Teste: `tests/test_farm_sozinha.gd`
Pode mexer: `tests/test_farm_sozinha.gd`
Fazer: dois colocadores em fila, ligados por esteira, com as mudas chegando só no primeiro: os dois plantam, e nenhuma muda some nem dobra.

## A17 O quebrador no jogo
O dono escolheu a forma: o cavalete (concept A), com mais corpo e contraste, pra não sumir no mato.
Ler: CONTRATOS §Construcao, §Fabrica, §Braco.
Teste: `tests/test_quebrador_no_jogo.gd`, `tests/test_paridade.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`, `tests/test_arrumacao.gd`
Pode mexer: `scripts/sistemas/estrutura.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/quebrador.gd`, `scripts/sistemas/quebrador_vivo.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/painel_dentro.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, `referencia/modelos/quebrador.json`, `assets/modelos/quebrador.glb`, `assets/icones/quebrador.png`
Fazer:
- Construção de uma célula, com frente, que se gira como a esteira. Pede energia, por fio ou por esteira encostada.
- A tela tem um lugar só, o da ferramenta, e diz por que ele está parado.
- O braço sobe devagar e desce de uma vez, e o golpe cai no instante em que a conta bate. A ferramenta de dentro é a que se vê nele. As três engrenagens giram e a lâmpada acende enquanto trabalha.
- Receita na oficina, com bronze e engrenagem. Quest na Tecnologia: colocar um e deixar que ele derrube uma árvore.
Não fazer: colocador, funil e filtro, que vêm nas próximas.

## A18 Funil e filtro no jogo
O dono viu o concept e não pediu mudança: valem como estão, puxados pra família do cavalete (madeira e engrenagem à mostra).
Ler: CONTRATOS §Construcao, §Fabrica, §Energia, §Braco.
Teste: `tests/test_funil_no_jogo.gd`, `tests/test_paridade.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`, `tests/test_arrumacao.gd`
Pode mexer: `scripts/sistemas/estrutura.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/emendas.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/funil_vivo.gd`, `scripts/sistemas/filtro_vivo.gd`, `scripts/sistemas/carga.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/painel_dentro.gd`, `scripts/jogador/interacao.gd`, `scripts/nucleo/pedidos.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, modelos e ícones dos dois
Fazer:
- Funil: a boca olha pra frente do giro, e a bica entrega atrás. O fole respira enquanto junta. A tela mostra o que tem dentro; só se tira.
- Filtro: vale como esteira pra tudo (energia por contato, emenda, item que passa por cima). A tela tem um lugar: o item que segue em frente. Escolher não gasta o item; clicar de mão vazia limpa. O escolhido aparece no visor, dos dois lados, e a portinhola vira conforme o que passa.
- Receitas na oficina, com engrenagem. Quests na Tecnologia: o funil, o filtro, e a farm que se sustenta.
Não fazer: colocador, que espera o dono escolher a forma.

## A19 O colocador no jogo: a gruazinha
O dono escolheu a forma: a gruazinha (concept C).
Ler: CONTRATOS §Construcao, §Fabrica, §Braco.
Teste: `tests/test_colocador_no_jogo.gd`, `tests/test_paridade.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`, `tests/test_arrumacao.gd`
Pode mexer: `scripts/sistemas/estrutura.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/colocador.gd`, `scripts/sistemas/colocador_vivo.gd`, `scripts/sistemas/emendas.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/ui/painel_dentro.gd`, `scripts/ui/dicas.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, modelo e ícone
Fazer:
- Uma célula no chão, duas de altura, com frente. Pede energia, e a lanterna acende só com ela.
- A lança desce, a corda desenrola, a pinça abre e solta, e volta vazia. Parada, a lança fica quase em pé e nada dela passa da própria célula: a árvore cresce ali na frente.
- Na pinça vai a próxima coisa a ser posta; o caixote mostra o resto do que tem dentro, e esvazia junto.
- A tela tem quatro lugares. Receita na oficina, com bronze, engrenagem e cipó. Quests: colocar um e ver plantar, e a floresta sem fim, que junta funil, filtro e dez replantadas sozinhas. As duas da A18 entram nela: a aba tem lugar pra 6 por 3.
- Dica com a primeira máquina de frente na mão: pra onde ela olha, e como girar.

## A20 Máquina que não pesa
Vinte máquinas novas somavam uns 500 desenhos por quadro no modo do celular: cada engrenagem, corda e muda do caixote fazia sombra e se desenhava de qualquer distância.
Teste: `tests/test_farm_leve.gd`
Pode mexer: `scripts/mundo/obras.gd`, `scripts/sistemas/quebrador_vivo.gd`, `scripts/sistemas/colocador_vivo.gd`, `scripts/sistemas/funil_vivo.gd`, `scripts/sistemas/filtro_vivo.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/braco.gd`, `scripts/mundo/lascas.gd`
Fazer: cada máquina começa num compasso próprio, senão todas batem no mesmo quadro; e lasca a mais de 40 m de quem joga não se cria. Peça miúda não faz sombra e some a 30 m, ou a 14 na qualidade Leve. O isolador do fio, em qualquer máquina, também não faz. O corpo, o braço, a ferramenta, a lança e o que ela carrega continuam com sombra.

## A21 A farm no celular
Uma máquina de 3,6 mil triângulos é muito pro celular: dez quebradores e dez gruas passavam de 70 mil, e lá a cena cheia inteira tem uns 230 mil.
Teste: `tests/test_farm_leve.gd`
Pode mexer: `scripts/mundo/obras.gd`, `scripts/sistemas/maquina_viva.gd`, `scripts/sistemas/quebrador_vivo.gd`, `scripts/sistemas/colocador_vivo.gd`, `scripts/sistemas/funil_vivo.gd`, `scripts/sistemas/filtro_vivo.gd`, os quatro modelos `_leve`
Fazer:
- Na qualidade Leve, cada máquina usa o seu modelo `_leve`: até 1,5 mil triângulos, com a mesma silhueta e as mesmas peças vivas.
- `MaquinaViva`: o desenho só anda com ela à vista e a menos de 45 m da câmera. Quando volta a ser vista, já está no lugar certo da conta, sem repetir o que perdeu.

## A22 Energia que tem conta
Uma fonte sozinha tocava quantas máquinas houvesse. Agora cada fonte dá um tanto, e cada máquina usa um tanto.
Ler: CONTRATOS §Fabrica, §Energia, §Maquina.
Teste: `tests/test_forca.gd`, `tests/test_gerador_de_energia.gd`, `tests/test_fornalha.gd`
Pode mexer: `scripts/sistemas/rede.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/maquina.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/transporte.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/linha_da_rede.gd`, `scripts/ui/barra.gd`, `data/receitas.json`
Fazer:
- Quem dá: roda d'água 6, gerador 4. Quem usa: serraria 3, fornalha elétrica 2; quebrador, colocador, filtro e bomba, 1. Esteira usa 0, mas só anda com energia.
- `Rede`: tudo que está ligado junto, com `gera`, `usa` e `passo()`. Sobrou ou deu certinho, tudo anda cheio. Faltou, tudo na rede anda mais devagar, na proporção, e nada desliga.
- A conta é pelo que está ligado, trabalhando ou não: o número não fica pulando.
- `Estrutura.desligada`: a máquina para e não conta, mas o fio continua passando por ela. Vai no save, na `Fabrica`. Ninguém mexe nela ainda: é do quadro de força e da alavanca do portal.
- Uma madeira dura um dia inteiro no gerador (eram 20 segundos): a árvore de uma farm pequena paga a energia dela, e sobra.
- A tela da máquina diz quanto ela usa ou dá, e a conta da rede. Mirando em poste, fonte ou máquina, uma linha com a mesma conta. O que gira, gira na velocidade que a força deixa.
Não fazer: moinho, quadro de força, máquina que gasta só enquanto trabalha.

## A23 O moinho de vento
O dono aprovou o desenho ("moinho top top"): torre de tábua com pé de pedra, e pás de couro que se prendem uma a uma.
Ler: CONTRATOS §Construcao, §Fabrica, §Energia, §Qualidade.
Teste: `tests/test_moinho.gd`, `tests/test_paridade.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`, `tests/test_arrumacao.gd`, `tests/test_arvore_na_tela.gd`, `tests/test_caminhos.gd`
Pode mexer: `scripts/sistemas/moinho.gd`, `scripts/sistemas/moinho_vivo.gd`, `scripts/sistemas/torre_do_moinho.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/pecas.gd`, `scripts/sistemas/rede.gd`, `scripts/ui/tela_maquina.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/interacao.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/pedidos.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `scripts/ui/dicas.gd`, `scripts/ui/linha_da_rede.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, os modelos, os ícones e o som
Fazer:
- Torre de 5 x 5 no chão e 10 de altura, com frente. Anda-se rente a ela: só o redondo dela barra. Sem pá, não dá energia nenhuma.
- A pá é item à parte, de couro (`pele`) e tábua. Com ela na mão, mira-se no eixo ou na torre e ela encaixa: desliza até o lugar, faz som, e o moinho já gira um pouco melhor. Cabem 8, e cada uma dá 1 de força: com as oito, passa a roda d'água. De mão vazia, usar tira a última e devolve.
- As pás entram uma em frente da outra. Número ímpar gira torto: cai depressa e sobe devagar.
- Pega vento em qualquer lugar com céu aberto e espaço pras pás. Um moinho não gira dentro do outro. Tapou depois, ele para, e diz por quê; destapou, volta sozinho.
- Quebrou, caem a torre e as pás. As pás vão no save.
- Leve: moinho inteiro, com oito pás, em até 4,5 mil triângulos e duas peças de desenho, com a mesma silhueta (o rascunho tinha 28 mil).
- Quest na Tecnologia, e dica com a primeira pá na mão.
Não fazer: vento que muda de força, quadro de força.

## A24 O quadro de força
O dono aprovou o desenho ("Tá ótimo, faz assim"): o móvel de latão com ponteiro e três luzes, uma barra só em cima, e uma lista só que rola.
Ler: CONTRATOS §Fabrica, §Energia, §Construcao, §Tamanhos, §Qualidade.
Teste: `tests/test_quadro.gd`, `tests/test_paridade.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`
Pode mexer: `scripts/ui/tela_quadro.gd`, `scripts/ui/linha_do_quadro.gd`, `scripts/ui/barra_de_forca.gd`, `scripts/ui/linha_da_rede.gd`, `scripts/sistemas/quadro_vivo.gd`, `scripts/sistemas/rede.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/interacao.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/Eventos.gd`, `scripts/nucleo/controle.gd`, `scripts/nucleo/principal.gd`, `data/itens.json`, `data/receitas.json`, `referencia/modelos/quadro_forca.json`, `referencia/modelos/quadro_forca_leve.json`, `assets/modelos/quadro_forca.glb`, `assets/modelos/quadro_forca_leve.glb`, `assets/icones/quadro_forca.png`
Fazer:
- Construção de uma célula, duas de altura, encostada atrás. Prende no fio como um poste, não gasta nada, e é barata. O ponteiro grande e as três luzes se leem de longe: verde com folga, amarelo a partir de 85% de uso, vermelho faltando. Sem energia nenhuma, tudo apagado.
- Usar abre a tela. Em cima, uma barra só: a moldura é o que se gera, o uso enche por dentro, e o que falta sai pra fora em vermelho. Embaixo, uma lista só: quem dá, quem usa, do maior pro menor, e o desligado no fim, por tipo, com quantos são. Esteira não entra: não gasta.
- A chave desliga o grupo inteiro (`Fabrica.desligar`). Só em quem usa e no gerador: desligar vento e água não economiza nada. Ligar e desligar não troca ninguém de lugar com a tela aberta.
- A lista rola com o dedo e com a roda. No controle, o direcional leva o cursor de chave em chave, e a lista vai atrás.
- Quadro sem fio diz o que falta.
Não fazer: ligar e desligar máquina por máquina, gráfico no tempo.

## A25 De onde vem isto?
Pedido do dono, em 27/12/2026: "eu preciso saber de que dropa o jogo mostra? Não me diz quem". O Diário vai do bicho pro item, e só depois de vencido; isto é o caminho de volta. Ele gosta de descobrir: antes de vencer é uma pista, nunca o nome.
Ler: CONTRATOS §Raros, §Ficha, §Tamanhos.
Teste: `tests/test_origem.gd`, `tests/test_ficha.gd`, `tests/test_mochila_no_dedo.gd`
Pode mexer: `scripts/itens/origem.gd`, `scripts/ui/ficha_do_item.gd`, `scripts/ui/cartao_receita.gd`, `scripts/ui/ficha_do_no.gd`, `scripts/sistemas/animal.gd`, `data/masmorras.json`, `docs/CONTRATOS.md`
Fazer:
- Cada bicho ganha `pista` na linha dele em `ESPECIES`, e cada dungeon a do baú dela em `data/masmorras.json`: uma frase curta que diz o lugar ou o jeito, e nunca o nome.
- `Origem` lê as tabelas que já existem (carne, pele, `solta`, `sorteia`, `raros`, `so_dele`, o minério do golem, o que o chefe de dungeon solta, o raro do altar, o baú) e responde de quem vem cada item. Nada se escreve duas vezes.
- Na ficha do item: quem a pessoa já venceu, com a chance escrita como no Diário, até três; e a pista de um que ela ainda não venceu.
- No cartão da receita e na quest, sem apontar pra nada: uma linha pra cada ingrediente que falta e que só se ganha lutando. Pedra e cobre um bicho também solta, mas não é lá que se busca, e ali não aparece.
Pronto quando: tudo que bicho, mini chefe e dungeon dão responde; nenhuma pista entrega nome; cabe na ficha do celular.
Não fazer: peixe e vaga-lume (já têm caderno), troféu (a cabeça já diz de quem é), marcar no mapa onde o bicho mora.

## A26 O triturador, que às vezes dobra o minério
Pedido do dono, em 27/12/2026: uma invenção cara, com chance de duplicar o minério. Ele escolheu o desenho (os dois rolos dentados que se encaixam, o elevador de canecas, a roleta com a fatia "x2" e o sino que toca no dobro), o preço, a força e a chance.
Ler: CONTRATOS §Fabrica, §Energia, §Maquina, §Quadro de força, §Origem.
Teste: `tests/test_triturador.gd`, `tests/test_triturador_no_jogo.gd`, `tests/test_farm_leve.gd`, `tests/test_forca.gd`, `tests/test_caminhos.gd`, `tests/test_paridade.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`, `tests/test_arrumacao.gd`
Pode mexer: `scripts/sistemas/triturador.gd`, `scripts/sistemas/triturador_vivo.gd`, `scripts/ui/roleta.gd`, `scripts/sistemas/maquina.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/pecas.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/lascas.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/linha_da_rede.gd`, `scripts/ui/dicas.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, os modelos `triturador`, `triturador_leve` e `minerio_moido`, os ícones da máquina e dos três triturados, os sons `triturador` e `sino`, `docs/CONTRATOS.md`
Fazer:
- Entra minério de cobre, estanho ou ferro, um por vez; sai o triturado, que é item novo, funde igual ao minério (dois por lingote, nas duas fornalhas) e não entra de novo no triturador.
- A chance vem do que sobra na rede, já descontado ele: 1 em 4 com sobra zero, subindo por igual até 1 em 2 com 4 ou mais. Faltou força, anda devagar como as outras, com 1 em 4. Usa 4.
- O ponteiro é o sorteio: a cada minério ele gira e para num ponto da volta. A fatia "x2" é do tamanho da chance; parou nela, saiu em dobro, toca o sino e saem faíscas. O sorteio do minério de agora vai no save: fechar e abrir não troca a sorte.
- A chance vai escrita na tela da máquina, do lado da mesma roleta, com o que falta sobrar pra ela subir; e na linha de quem mira.
- Linha inteira sozinha: esteira, triturador, fornalha elétrica, baú. Quadro de força, chave e save são os de toda máquina.
- Save de antes: a fornalha que estava no meio de um lingote continua nele.
- Preço: 6 lingotes de ferro, 4 engrenagens, 2 motores e 1 coração de golem, na oficina. Quest na Tecnologia, que está cheia: a do gerador e a da fornalha elétrica viram uma só, e o lugar fica pra ela, no fim da corrente.
- Desenho: rolos, pinhão, canecas, ponteiro e sino andam só com a conta e só à vista. Na Leve, até 1.500 triângulos, contando as doze canecas.
Pronto quando: em mil minérios, em cada ponta da chance, a sobra bate com ela; a linha inteira anda sozinha; os testes passam.
Não fazer: triturar outra coisa, melhoria da máquina, chance que muda com ferramenta ou acessório.

## A27 De um canto do mundo ao outro, de uma vez
O portal (A28) leva quem joga pra outra ilha. Pular longe já acontecia ao desmaiar, e o chão brotava com a pessoa olhando.
Ler: CONTRATOS §Ilhas, §O que se monta em volta de quem joga, §Carregando.
Teste: `tests/test_travessia.gd`, `tests/test_travessia_grande.gd`, `tests/test_travessia_ar.gd`, `tests/test_abrir_em_passos.gd`, `tests/test_clima.gd`
Pode mexer: `scripts/sistemas/travessia.gd`, `scripts/ui/redemoinho.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/Jogo.gd`, `scripts/sistemas/clima.gd`, `docs/CONTRATOS.md`
Fazer:
- Um redemoinho cobre a tela, com o mundo parado. Coberta, a ilha de lá se levanta, a pessoa muda de lugar e tudo o que se vê de lá se monta. Só então ele abre.
- A névoa, a luz e a cor do chão já são as de lá. Quem atravessa larga o que estava fazendo, não apanha no caminho e nenhum aperto vale.
Pronto quando: pras cinco ilhas, sem nenhuma levantada antes, chão, árvore e mato estão de pé no primeiro quadro em que a tela abre, a luz de cada coluna é a de lá, e ninguém cai.
Não fazer: mudar onde acorda quem desmaia.

## A28 O portal
Pedido do dono, em 27/12/2026. Ele escolheu o desenho (a engrenagem gigante, com pistão, vapor, a tampa que abre e o painel da alavanca) e o preço.
Ler: CONTRATOS §Fabrica, §Energia, §Construcao, §Travessia.
Teste: `tests/test_portal_modelo.gd`, `tests/test_portal.gd`, `tests/test_forca.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/sistemas/portal.gd`, `scripts/sistemas/portais.gd`, `scripts/sistemas/portal_vivo.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/pecas.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/Eventos.gd`, `data/itens.json`, `data/receitas.json`, os modelos `portal` e `portal_leve`, o ícone, `docs/CONTRATOS.md`
Fazer:
- Construção de 3 x 3 x 1. Cada um: 12 lingotes de ferro, 10 engrenagens, 2 motores e 8 cristais, na oficina.
- Ligado usa 6. Pra ir de um a outro, os dois ligados e força em pelo menos um. Com pouca força funciona igual, e a tampa abre mais devagar.
- As engrenagens giram encaixadas, pela conta dos dentes; a manivela leva o pistão; a tampa abre como uma lente; a alavanca, o ponteiro e a plaquinha dizem o que há.
- Sai-se na frente do outro, em pé. Tapado, do lado; tudo tapado, não se vai, e ele diz por quê. Dentro de dungeon não se põe.
- Na Leve, até 2.700 triângulos com tudo aberto.
Não fazer: texto que sugira o final do jogo; ir andando pra dentro dele.

## A29 O nome e a lista
Ler: CONTRATOS §Portal, §Tamanhos, §Pedidos.
Teste: `tests/test_portal_na_tela.gd`, `tests/test_portal_viagem.gd`, `tests/test_mochila_no_dedo.gd`
Pode mexer: `scripts/ui/tela_portal.gd`, `scripts/ui/nome_do_portal.gd`, `scripts/ui/linha_do_portal.gd`, `scripts/jogador/acoes.gd`, `scripts/nucleo/principal.gd`
Fazer:
- Colocou, pede o nome, já com um pelo lugar e oito prontos: no controle e no dedo ninguém digita se não quiser. Dá pra trocar depois.
- Usar abre a lista dos outros: nome, ilha, distância e se dá pra ir. O da plaquinha vem primeiro. Apertar atravessa. A alavanca fica ali.
Pronto quando: ida e volta entre casa, duas ilhas e uma caverna, com save no meio, nos quatro jeitos.
Não fazer: apagar portal pela lista.

## A30 O portal na jornada, no mapa e no ouvido
Ler: CONTRATOS §Mapa, §Caminhos, §Portal.
Teste: `tests/test_portal_no_mapa.gd`, `tests/test_minimapa.gd`, `tests/test_tela_mapa.gd`, `tests/test_arrumacao.gd`, `tests/test_arvore_na_tela.gd`, `tests/test_caminhos.gd`, `tests/test_partida_antiga_na_arvore.gd`
Pode mexer: `scripts/sistemas/portais.gd`, `scripts/sistemas/portal_vivo.gd`, `scripts/sistemas/travessia.gd`, `scripts/sistemas/sons.gd`, `scripts/ui/desenho_mapa.gd`, `scripts/ui/tela_mapa.gd`, `scripts/ui/minimapa.gd`, `scripts/ui/linha_da_rede.gd`, `scripts/ui/dicas.gd`, `data/objetivos.json`, os sons `portal` e `travessia`, `docs/CONTRATOS.md`
Fazer:
- Quest na aba Ilhas, depois da baía: quem já remou até duas ilhas sabe o que o portal poupa. Pede um portal posto e uma travessia, que só se faz com dois: contar os postos valeria o mesmo, quebrado e posto de novo. Dica com ele na mão, até a primeira travessia.
- No mapa, a engrenagem com o nome; no minimapa, só de perto. Desligado aparece apagado. Não é marcador de ninguém.
- Som da máquina girando, e o da travessia.
Não fazer: facho de luz no mundo.

## A31 O portal diz quem tem energia, e o destino guardado sai em dois apertos
Ler: CONTRATOS §Portal, §Quadro de força.
Teste: `tests/test_portal_na_tela.gd`
Pode mexer: `scripts/ui/tela_portal.gd`
Fazer:
- Sem força em nenhum dos dois lados, a tela diz isso, e pra onde levar o fio. Só do lado de lá, diz que dá pra ir.
- No controle, a lista abre com o cursor no destino da plaquinha, que é o primeiro: usar, A, e foi.
Não fazer: atravessar sem abrir a lista.

## A32 O minimapa anda numa cena sem portais
A trava achou: `test_planta_na_tela` monta um minimapa sem a partida, e ele chamava os portais que não existem. Na partida de verdade eles nascem antes do mapa e saem depois.
Ler: CONTRATOS §Portal.
Teste: `tests/test_portal_e_minimapa.gd`, `tests/test_planta_na_tela.gd`
Pode mexer: `scripts/sistemas/portais.gd`, `scripts/ui/minimapa.gd`, `scripts/ui/tela_mapa.gd`, `docs/CONTRATOS.md`
Fazer: quem desenha mapa pergunta por um lugar só, que responde vazio se não há portais.
Não fazer: mudar a ordem em que a partida se monta.
