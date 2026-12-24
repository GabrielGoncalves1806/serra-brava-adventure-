# Roadmap visual

**Direção de arte (decisão do dono, 23/12/2026):** o chão fica em blocos, estilo Minecraft, por enquanto. Todo o resto é **low poly**, de facetas, nunca de bloquinho. O boneco fica como está.

Modelo novo: GLB em `assets/modelos/<nome>.glb`, feito ou pego na galeria da Bigorna, com `"sombra": 0` (o jogo já faz a sombra dos cantos). A spec fica em `referencia/modelos/<nome>.json`. O jogo usa o arquivo no lugar das caixas de `modelos.gd`.
Uma tarefa por vez, nesta ordem. Os detalhes estão em `docs/tarefas/V.md`.

## Marco 1: Fechar os burrinhos
- [x] B8 a B15 (ver `ROADMAP-BURRINHOS.md`)

## Marco 2: Liso
- [x] V1 Câmera e boneco sem tremida
- [x] V2 Quebrar bloco sem tranco

## Marco 3: Chão, céu e água
- [x] V3 Textura do chão e minério com cara de minério
- [x] V3b Minério em 3D
- [x] V4 Céu, luz e sombra nos cantos
- [ ] V4b Conserto do céu: clarão de noite e linha no horizonte
- [x] V5 Água viva

## Marco 4: Low poly
- [x] V3c Minério low poly e carregador de GLB
- [x] V6 Natureza: árvore, pedra, arbusto, graveto, pedrinha e cipó
- [x] V6b Metade dos veios
- [x] V7 Cada planta da horta com sua cara
- [x] V8 Construções e fogo: fogueira, fornalha, oficina, cerca e canteiro
- [x] V8b Itens em 3D: no chão e na mão
- [x] V8c Ícones em 3D

## Marco 5: Resposta
- [x] V9 Golpe com impacto
- [x] V10 Barras de vida, fome e fôlego

## Marco 6: Volta pro roadmap grande
- [ ] T5.4 Animais e T5.5 Lobos (`docs/tarefas/M5.md`, ainda sem preparar)

Fechar cada uma: `./tools/checar.sh V1`, teste na mão, `[x]` aqui e commit. Só então a próxima.
