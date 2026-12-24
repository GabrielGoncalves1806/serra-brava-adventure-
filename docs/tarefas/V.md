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

## V6 Natureza: árvore, pedra e arbusto
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/mundo/objeto_mundo.gd`
Fazer: mais detalhe em cada modelo e variação de tamanho e tom pela célula (sempre igual no mesmo lugar).
Na mão: a mata não parece carimbo, e o contorno da mira ainda bate com o objeto.
Não fazer: mudar `caixa`, `altura` ou o que cada um solta.

## V7 Cada planta com sua cara
Hoje: cenoura, batata e milho são o mesmo modelo com um cubo de cor diferente.
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/sistemas/estrutura.gd`
Fazer: modelo próprio pra cada cultura, em 3 estágios (broto, meio, pronta).
Pronto quando: `tests/test_plantacao.gd` continua passando.
Na mão: dá pra saber o que é e se está pronta sem mirar.
Não fazer: mudar tempo de crescer ou colheita.

## V8 Fogo de verdade
Pode mexer: `scripts/mundo/modelos.gd`, `scripts/sistemas/estrutura.gd`
Fazer: a fogueira troca o cubo laranja por chamas, com faísca e fumaça leve. A boca da fornalha brilha.
Na mão: bonito de dia e de noite; a luz continua tremendo.
Não fazer: som, combustível.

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
