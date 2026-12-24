# V – Visual e fluidez

Não muda regra de jogo, save nem as cores de `_cor_bloco` (têm teste). Medidas de 23/12/2026, num M4 com tela de 100 Hz.

## V1 Câmera e boneco sem tremida
Hoje: a física anda a 60 Hz e a câmera copia a posição crua, então numa tela de 100 Hz ela anda 0, 7, 0, 7, 7, 0 cm por quadro.
Pode mexer: `scripts/jogador/jogador.gd`
Fazer: guardar a posição do corpo antes de cada passo da física; em `_process`, câmera e boneco usam o ponto entre ela e a atual (`Engine.get_physics_interpolation_fraction()`). Renascer e carregar não deslizam.
Pronto quando: andando reto, nenhum quadro fica parado.
Na mão: ande olhando uma árvore de perto; ela passa lisa. Morra ou aperte F6: aparece direto no lugar.
Não fazer: mudar velocidade, sensibilidade ou `corpo_voxel.gd`.

## V2 Quebrar bloco sem tranco
Hoje: refazer 1 chunk leva de 8 a 16 ms, e um quadro inteiro tem 10 ms.
Pode mexer: `scripts/mundo/malha_chunk.gd`
Fazer: não percorrer bloco enterrado nem camada só de ar.
Pronto quando: menos de 4 ms por chunk, com a mesma malha de antes.
Na mão: quebre vários blocos andando; não engasga.
Não fazer: thread, juntar faces.

## V3 Textura do chão e minério com cara de minério
Pode mexer: `scripts/mundo/malha_chunk.gd`, `scripts/mundo/chao.gdshader`
Fazer: textura pixelada (16 por bloco) calculada no shader pela posição, por cima da cor atual. Grama escorre na borda de cima da terra. Minério vira pedra com pepitas da cor dele, no lugar do quadrado liso laranja ou branco.
Pronto quando: a V2 continua abaixo de 4 ms.
Na mão: grama, terra, pedra e os 3 minérios se distinguem de perto e de longe, sem chiado ao andar.
Não fazer: arquivo de imagem, mexer no gerador.

## V3b Minério em 3D
Decisão do dono: minério é modelo 3D no mapa, como a pedra, e não quadrado no chão. A textura de minério da V3 fica pras cavernas (M8).
Teste: `tests/test_veios.gd`
Pode mexer: `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/visao_mundo.gd`
Fazer: o chão nasce sem minério; cada veio de `Gerador.objetos` vira um `ObjetoMundo` em cima dele. Vida, picareta exigida e o que solta iguais aos de `Acoes.BLOCOS`. Não renasce.
Na mão: os 3 se distinguem de longe; picareta fraca avisa qual precisa; minerar solta 3.
Não fazer: mudar quantidade ou lugar dos veios, apagar os blocos de minério do enum.

## V4 Céu, luz e sombra nos cantos
Pode mexer: `scripts/nucleo/principal.gd`, `scripts/nucleo/ceu.gdshader`
Fazer: céu em degradê com sol, laranja no amanhecer e no entardecer, estrelas à noite; sombra nos cantos (SSAO); brilho leve no fogo (glow).
Na mão: passe um dia inteiro. A neblina combina com o céu e de noite ainda se enxerga o chão.
Não fazer: nuvem, chuva, mudar a duração do dia.

## V4b Conserto do céu
Pode mexer: `scripts/nucleo/principal.gd`, `scripts/nucleo/ceu.gdshader`
Fazer: de noite o sol escondido não reflete mais no mar; no amanhecer e no entardecer, o céu encosta na neblina sem linha dura.
Na mão: olhe o mar de noite e o horizonte no pôr do sol.
Não fazer: mexer nas cores do dia.

## V5 Água viva
Pode mexer: `scripts/mundo/visao_mundo.gd`, `scripts/mundo/agua.gdshader`
Fazer: ondinha leve, transparência no raso, espuma na margem. O mar de fora usa o mesmo material, sem emenda aparente.
Na mão: olhe a praia nas duas câmeras, de dia e de noite.
Não fazer: nadar, reflexo em tempo real.

## V3c Minério low poly e carregador de GLB
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/mundo/malha.gd`, `project.godot`, `assets/modelos/veio_cobre.glb`, `assets/modelos/veio_cobre.glb.import`, `referencia/modelos/veio_cobre.json`, `assets/modelos/veio_estanho.glb`, `assets/modelos/veio_estanho.glb.import`, `referencia/modelos/veio_estanho.json`, `assets/modelos/veio_ferro.glb`, `assets/modelos/veio_ferro.glb.import`, `referencia/modelos/veio_ferro.json`
Fazer: `Modelos.malha(nome)` usa `assets/modelos/<nome>.glb` se existir, junto numa malha só com a cor no vértice. Parte polida (rugosidade abaixo de 0.6) ganha brilho. Os três veios saem das caixas.
Pronto quando: `tests/test_veios.gd` continua passando e cada veio tem menos de 600 triângulos.
Na mão: cada minério se reconhece pela forma: pepitas, cristais ou lajes.
Não fazer: mexer em vida, caixa ou quantidade.

## V6 Natureza: árvore, pedra, arbusto, graveto, pedrinha e cipó
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/mundo/objeto_mundo.gd`, `assets/modelos/arvore.glb`, `assets/modelos/arvore.glb.import`, `referencia/modelos/arvore.json`, `assets/modelos/arvore_2.glb`, `assets/modelos/arvore_2.glb.import`, `referencia/modelos/arvore_2.json`, `assets/modelos/pedra.glb`, `assets/modelos/pedra.glb.import`, `referencia/modelos/pedra.json`, `assets/modelos/pedra_2.glb`, `assets/modelos/pedra_2.glb.import`, `referencia/modelos/pedra_2.json`, `assets/modelos/arbusto.glb`, `assets/modelos/arbusto.glb.import`, `referencia/modelos/arbusto.json`, `assets/modelos/frutas.glb`, `assets/modelos/frutas.glb.import`, `referencia/modelos/frutas.json`, `assets/modelos/graveto.glb`, `assets/modelos/graveto.glb.import`, `referencia/modelos/graveto.json`, `assets/modelos/pedrinha.glb`, `assets/modelos/pedrinha.glb.import`, `referencia/modelos/pedrinha.json`, `assets/modelos/cipo.glb`, `assets/modelos/cipo.glb.import`, `referencia/modelos/cipo.json`
Fazer: os GLB no lugar das caixas. Giro, tamanho e variante pela célula (sempre igual no mesmo lugar).
Na mão: a mata não parece carimbo, e o contorno da mira ainda bate com o objeto.
Não fazer: mudar `caixa`, `altura` ou o que cada um solta.

## V6b Metade dos veios
Teste: `tests/test_veios.gd`
Pode mexer: `scripts/mundo/gerador.gd`, `scripts/mundo/objetos.gd`
Fazer: nasce metade dos veios; os que ficam continuam no mesmo lugar. Save com veio minerado que não existe mais abre normal.
Pronto quando: toda ilha ainda tem os três minérios.
Não fazer: veio pobre ou rico (está em `docs/IDEIAS.md`), mexer nos outros objetos.

## V7 Cada planta da horta com sua cara
Hoje: cenoura, batata e milho são o mesmo modelo com um cubo de cor diferente.
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/sistemas/estrutura.gd`, `assets/modelos/broto.glb`, `assets/modelos/broto.glb.import`, `referencia/modelos/broto.json`, `assets/modelos/cenoura_2.glb`, `assets/modelos/cenoura_2.glb.import`, `referencia/modelos/cenoura_2.json`, `assets/modelos/cenoura_3.glb`, `assets/modelos/cenoura_3.glb.import`, `referencia/modelos/cenoura_3.json`, `assets/modelos/batata_2.glb`, `assets/modelos/batata_2.glb.import`, `referencia/modelos/batata_2.json`, `assets/modelos/batata_3.glb`, `assets/modelos/batata_3.glb.import`, `referencia/modelos/batata_3.json`, `assets/modelos/milho_2.glb`, `assets/modelos/milho_2.glb.import`, `referencia/modelos/milho_2.json`, `assets/modelos/milho_3.glb`, `assets/modelos/milho_3.glb.import`, `referencia/modelos/milho_3.json`
Fazer: 3 estágios (broto até 40%, meio, pronta). O GLB é um pé só; o jogo planta as 3 fileiras, com giro e tamanho variados.
Pronto quando: `tests/test_plantacao.gd` continua passando.
Na mão: dá pra saber o que é e se está pronta sem mirar.
Não fazer: mudar tempo de crescer ou colheita.

## V8 Construções e fogo
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/mundo/malha.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/fogo.gdshader`, `assets/modelos/fogueira.glb`, `assets/modelos/fogueira.glb.import`, `referencia/modelos/fogueira.json`, `assets/modelos/chama.glb`, `assets/modelos/chama.glb.import`, `referencia/modelos/chama.json`, `assets/modelos/fornalha.glb`, `assets/modelos/fornalha.glb.import`, `referencia/modelos/fornalha.json`, `assets/modelos/oficina.glb`, `assets/modelos/oficina.glb.import`, `referencia/modelos/oficina.json`, `assets/modelos/cerca.glb`, `assets/modelos/cerca.glb.import`, `referencia/modelos/cerca.json`, `assets/modelos/cerca_trave.glb`, `assets/modelos/cerca_trave.glb.import`, `referencia/modelos/cerca_trave.json`, `assets/modelos/canteiro.glb`, `assets/modelos/canteiro.glb.import`, `referencia/modelos/canteiro.json`
Fazer: fogueira com chama, faísca e fumaça leve; fornalha com a boca acesa; oficina, cerca e canteiro em low poly. As caixas de `modelos.gd` acabam.
Pronto quando: `tests/test_construcao.gd` continua passando.
Na mão: bonito de dia e de noite; a luz continua tremendo; a cerca ainda emenda na vizinha.
Não fazer: som, combustível, mudar `caixa`, vida ou alcance.

## V8b Itens em 3D
Decisão do dono: o boneco fica como está; todo item vira low poly 3D.
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/itens/drop.gd`, `scripts/jogador/boneco.gd`, `assets/modelos/machado_pedra.glb`, `assets/modelos/machado_pedra.glb.import`, `referencia/modelos/machado_pedra.json`, `assets/modelos/machado_metal.glb`, `assets/modelos/machado_metal.glb.import`, `referencia/modelos/machado_metal.json`, `assets/modelos/picareta_pedra.glb`, `assets/modelos/picareta_pedra.glb.import`, `referencia/modelos/picareta_pedra.json`, `assets/modelos/picareta_metal.glb`, `assets/modelos/picareta_metal.glb.import`, `referencia/modelos/picareta_metal.json`, `assets/modelos/enxada.glb`, `assets/modelos/enxada.glb.import`, `referencia/modelos/enxada.json`, `assets/modelos/lanca.glb`, `assets/modelos/lanca.glb.import`, `referencia/modelos/lanca.json`, `assets/modelos/madeira.glb`, `assets/modelos/madeira.glb.import`, `referencia/modelos/madeira.json`, `assets/modelos/tabua.glb`, `assets/modelos/tabua.glb.import`, `referencia/modelos/tabua.json`, `assets/modelos/terra.glb`, `assets/modelos/terra.glb.import`, `referencia/modelos/terra.json`, `assets/modelos/minerio.glb`, `assets/modelos/minerio.glb.import`, `referencia/modelos/minerio.json`, `assets/modelos/minerio_cristal.glb`, `assets/modelos/minerio_cristal.glb.import`, `referencia/modelos/minerio_cristal.json`, `assets/modelos/lingote.glb`, `assets/modelos/lingote.glb.import`, `referencia/modelos/lingote.json`, `assets/modelos/semente.glb`, `assets/modelos/semente.glb.import`, `referencia/modelos/semente.json`, `assets/modelos/fruta.glb`, `assets/modelos/fruta.glb.import`, `referencia/modelos/fruta.json`, `assets/modelos/cenoura.glb`, `assets/modelos/cenoura.glb.import`, `referencia/modelos/cenoura.json`, `assets/modelos/batata.glb`, `assets/modelos/batata.glb.import`, `referencia/modelos/batata.json`, `assets/modelos/milho.glb`, `assets/modelos/milho.glb.import`, `referencia/modelos/milho.json`, `assets/modelos/carne.glb`, `assets/modelos/carne.glb.import`, `referencia/modelos/carne.json`, `assets/modelos/eixo.glb`, `assets/modelos/eixo.glb.import`, `referencia/modelos/eixo.json`, `assets/modelos/engrenagem.glb`, `assets/modelos/engrenagem.glb.import`, `referencia/modelos/engrenagem.json`, `assets/modelos/correia.glb`, `assets/modelos/correia.glb.import`, `referencia/modelos/correia.json`, `assets/modelos/fio_cobre.glb`, `assets/modelos/fio_cobre.glb.import`, `referencia/modelos/fio_cobre.json`, `assets/modelos/motor.glb`, `assets/modelos/motor.glb.import`, `referencia/modelos/motor.json`, `assets/modelos/roda_agua.glb`, `assets/modelos/roda_agua.glb.import`, `referencia/modelos/roda_agua.json`, `assets/modelos/serraria.glb`, `assets/modelos/serraria.glb.import`, `referencia/modelos/serraria.json`, `assets/modelos/gerador.glb`, `assets/modelos/gerador.glb.import`, `referencia/modelos/gerador.json`, `assets/modelos/esteira.glb`, `assets/modelos/esteira.glb.import`, `referencia/modelos/esteira.json`
Fazer: `Modelos.item(id)` dá a malha de qualquer item; forma repetida (lingote, semente, minério, machado, picareta) é um GLB só, com outras cores. Item no chão flutua e gira devagar. A ferramenta na mão do boneco é o mesmo modelo.
Pronto quando: os 45 itens de `data/itens.json` têm modelo.
Na mão: largue vários itens com Q e pegue de volta; bata com cada ferramenta em 3ª pessoa.
Não fazer: mudar ímã, coleta, animação ou o corpo do boneco.

## V8c Ícones em 3D
Pode mexer: `scripts/mundo/modelos.gd`, `tools/icones.gd`, `tools/icones.tscn`, `scripts/ui/slot.gd`, `scripts/ui/cartao_receita.gd`, `assets/icones/assada.png`, `assets/icones/assada.png.import`, `assets/icones/batata.png`, `assets/icones/batata.png.import`, `assets/icones/bronze.png`, `assets/icones/bronze.png.import`, `assets/icones/carne.png`, `assets/icones/carne.png.import`, `assets/icones/cenoura.png`, `assets/icones/cenoura.png.import`, `assets/icones/cerca.png`, `assets/icones/cerca.png.import`, `assets/icones/cipo.png`, `assets/icones/cipo.png.import`, `assets/icones/cobre.png`, `assets/icones/cobre.png.import`, `assets/icones/correia.png`, `assets/icones/correia.png.import`, `assets/icones/eixo.png`, `assets/icones/eixo.png.import`, `assets/icones/engrenagem.png`, `assets/icones/engrenagem.png.import`, `assets/icones/enxada.png`, `assets/icones/enxada.png.import`, `assets/icones/estanho.png`, `assets/icones/estanho.png.import`, `assets/icones/esteira.png`, `assets/icones/esteira.png.import`, `assets/icones/ferro.png`, `assets/icones/ferro.png.import`, `assets/icones/fio_cobre.png`, `assets/icones/fio_cobre.png.import`, `assets/icones/fogueira.png`, `assets/icones/fogueira.png.import`, `assets/icones/fornalha.png`, `assets/icones/fornalha.png.import`, `assets/icones/fruta.png`, `assets/icones/fruta.png.import`, `assets/icones/gerador.png`, `assets/icones/gerador.png.import`, `assets/icones/graveto.png`, `assets/icones/graveto.png.import`, `assets/icones/lanca.png`, `assets/icones/lanca.png.import`, `assets/icones/lingote_cobre.png`, `assets/icones/lingote_cobre.png.import`, `assets/icones/lingote_estanho.png`, `assets/icones/lingote_estanho.png.import`, `assets/icones/lingote_ferro.png`, `assets/icones/lingote_ferro.png.import`, `assets/icones/machado1.png`, `assets/icones/machado1.png.import`, `assets/icones/machado2.png`, `assets/icones/machado2.png.import`, `assets/icones/machado3.png`, `assets/icones/machado3.png.import`, `assets/icones/machado4.png`, `assets/icones/machado4.png.import`, `assets/icones/madeira.png`, `assets/icones/madeira.png.import`, `assets/icones/milho.png`, `assets/icones/milho.png.import`, `assets/icones/motor.png`, `assets/icones/motor.png.import`, `assets/icones/oficina.png`, `assets/icones/oficina.png.import`, `assets/icones/pedra.png`, `assets/icones/pedra.png.import`, `assets/icones/picareta1.png`, `assets/icones/picareta1.png.import`, `assets/icones/picareta2.png`, `assets/icones/picareta2.png.import`, `assets/icones/picareta3.png`, `assets/icones/picareta3.png.import`, `assets/icones/picareta4.png`, `assets/icones/picareta4.png.import`, `assets/icones/roda_agua.png`, `assets/icones/roda_agua.png.import`, `assets/icones/semente_batata.png`, `assets/icones/semente_batata.png.import`, `assets/icones/semente_cenoura.png`, `assets/icones/semente_cenoura.png.import`, `assets/icones/semente_milho.png`, `assets/icones/semente_milho.png.import`, `assets/icones/serraria.png`, `assets/icones/serraria.png.import`, `assets/icones/tabua.png`, `assets/icones/tabua.png.import`, `assets/icones/terra.png`, `assets/icones/terra.png.import`
Fazer: `godot --path . res://tools/icones.tscn` fotografa o modelo de cada item e regrava `assets/icones/<id>.png` (128×128, fundo transparente). Os desenhos antigos continuam em `referencia/icones/`.
Na mão: barra, mochila e receitas mostram os itens em 3D, nítidos no tamanho grande e no pequeno.
Não fazer: 3D ao vivo na tela, mudar o layout.

## V9 Golpe com impacto
Pode mexer: `scripts/mundo/lascas.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/jogador/acoes.gd`
Fazer: o objeto balança pro lado contrário da pancada e voam lascas low poly da cor dele; no bloco, saem da face atingida. Quebrou, a explosão é maior. Ferramenta errada: balança pouco e não solta lasca.
Na mão: bater em árvore, pedra e chão dá sensação de acerto, e dá pra sentir quando a ferramenta é errada.
Não fazer: som, mudar dano ou tempo entre golpes, árvore tombando.

## V10 Barras de vida, fome e fôlego
Hoje: a cor sai lavada, porque pinta por cima do cinza padrão.
Pode mexer: `scripts/ui/medidor.gd`, `scripts/ui/barra.gd`, `tools/icones.gd`, `assets/modelos/ui_vida.glb`, `assets/modelos/ui_vida.glb.import`, `referencia/modelos/ui_vida.json`, `assets/modelos/ui_folego.glb`, `assets/modelos/ui_folego.glb.import`, `referencia/modelos/ui_folego.json`, `assets/icones/ui_vida.png`, `assets/icones/ui_vida.png.import`, `assets/icones/ui_folego.png`, `assets/icones/ui_folego.png.import`
Fazer: fundo escuro e cor cheia, no estilo dos quadradinhos da barra de itens, com um ícone 3D em cada uma (coração, carne e raio). Abaixo de 25% a barra pulsa. A barrinha de vida do bloco segue o mesmo estilo.
Na mão: dá pra ler as três de relance, de dia e de noite.
Não fazer: número, mexer na mochila.
