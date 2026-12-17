# Serra Brava (Godot)

Sobrevivência voxel com automação. O jogador caiu numa dimensão perdida no tempo e precisa construir a passagem de volta.

## Stack
- Godot 4.7.x, GDScript **tipado**. Sem plugins, sem C#, sem GDExtension.
- Alvo: PC (Windows, Linux, macOS). Celular não é prioridade.

## Regras (valem em toda sessão)
1. Faça **uma tarefa** por sessão: a que foi pedida, de `docs/tarefas/`.
2. Leia só: este arquivo, a tarefa, as seções de `docs/CONTRATOS.md` que ela cita e os arquivos que ela manda.
3. **Não** abra `referencia/poc.html` a menos que a tarefa mande, e então busque só a função citada. Números e receitas estão em `referencia/poc.json`.
4. Implemente só o pedido. Nada de função extra, refatoração, abstração "pro futuro" ou documentação nova.
5. Assinaturas de `docs/CONTRATOS.md` não mudam sozinhas. Se não der, pare e explique em até 5 linhas.
6. Dúvida que muda o resultado: **uma** pergunta e pare. Dúvida pequena: escolha o mais simples e anote no relatório.
7. Interface e textos em português brasileiro. Nomes do domínio em português; API do Godot como é.
8. Cenas `.tscn` mínimas; monte nós por código. Arquivo passando de ~200 linhas: pare e avise.
9. Antes de dizer que terminou, rode os testes. Falhou 2 vezes pelo mesmo motivo: pare e relate.

## Comandos
    godot --headless --import
    godot --headless res://tests/rodar_testes.tscn

## Ao terminar
Marque a tarefa em `docs/PROGRESSO.md`, faça 1 commit (`T1.2: gerador de terreno`) e responda só:
feito / como testar na mão / o que ficou pendente (máx. 5 linhas).
