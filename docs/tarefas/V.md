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

## V8b Boneco e ferramentas
Falta preparar: `Pode mexer` sai quando os GLB estiverem escolhidos.
Fazer: boneco e ferramentas da mão em low poly, com as mesmas juntas e animações.
Na mão: andar, correr e bater continuam naturais em 3ª pessoa.
Não fazer: roupa trocável.

## V9 Golpe com impacto
Pode mexer: `scripts/mundo/objeto_mundo.gd`, `scripts/jogador/acoes.gd`
Fazer: o objeto treme ao apanhar e voam lascas da cor do que foi atingido, no bloco também.
Na mão: bater em árvore, pedra e chão dá sensação de acerto.
Não fazer: som, mudar dano ou tempo entre golpes.

## V10 Barras de vida, fome e fôlego
Hoje: a cor sai lavada, porque pinta por cima do cinza padrão.
Pode mexer: `scripts/ui/barra.gd`
Fazer: fundo escuro e cor cheia, no estilo dos quadradinhos da barra de itens, com um ícone simples em cada uma.
Na mão: dá pra ler as três de relance, de dia e de noite.
Não fazer: número, mexer na mochila.
