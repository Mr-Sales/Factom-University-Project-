# FACTOM — Modo Pilha (Godot 3.5)

No menu principal, escolha **MODO PILHA**. O modo original continua acessível pelo botão Jogar.

## Como jogar

1. Observe as 2 ou 3 sequências de entrada no canto superior esquerdo. Cada uma tem 1 a 3 minérios, lidos da esquerda para a direita.
2. Clique nas máquinas intermediárias para percorrer os seis tipos: Carvão → Prisma → Quadrado → Diamante → Estrela → Robô → Carvão. Início e Fim não são editáveis.
3. Pressione PLAY. O Início empilha os símbolos da sequência atual; portanto, o último símbolo lido fica no topo. As máquinas são visitadas na ordem da esteira, mesmo nas curvas.
4. Cada máquina pode retirar **um** símbolo do topo, somente se seu tipo corresponder ao minério. Se o topo for diferente ou a pilha estiver vazia, a máquina deixa a carga passar sem retirar nada. O minério retirado é exibido refinado e continua viajando com o lote.
5. O Fim aceita apenas com a pilha vazia. Todas as sequências são executadas uma vez, independentemente do resultado das anteriores. Se todas forem aceitas, outra fase é criada automaticamente; caso contrário, use RESET para tentar de novo.
6. RESET pode ser utilizado durante a execução ou após uma tentativa. Ele cancela o tráfego, limpa pilha e resultados e desbloqueia as máquinas, **preservando os tipos selecionados** para que o jogador possa corrigir sua tentativa. Não sorteia outra fase.

## Relação com autômatos de pilha

O desafio é um modelo de autômato de pilha determinístico em uma sequência de estados, com entrada limitada a 1–3 símbolos por palavra para fins didáticos. Não é um editor de APs arbitrários. O programa usa uma pilha LIFO (`append`, `back`, `pop_back`) independente da animação, e uma pilha nova para cada palavra.

- Alfabeto de entrada Σ: os seis minérios. Alfabeto de pilha Γ: os mesmos seis símbolos.
- Estados: Início (leitura), uma posição por máquina, Fim (aceitação/rejeição). Pode-se modelar a passagem da leitura para a primeira máquina com um marcador de fim de entrada ou uma transição epsilon habilitada somente quando toda a palavra foi lida.
- Leitura: para cada símbolo a, empilha a sobre o topo atual. O último lido fica no topo.
- Máquina de tipo a: transição epsilon que retira a se ele for o topo; para qualquer outro topo, a transição epsilon preserva a pilha e avança. Na pilha vazia, também avança.
- Fim: aceita somente se a entrada terminou e a pilha está vazia. Em uma formalização que exige símbolo de fundo, usa-se Z₀ como marcador e considera-se a pilha lógica vazia quando resta somente Z₀.

Exemplo: entrada Carvão, Prisma. A leitura coloca Prisma sobre Carvão. Uma máquina de Prisma, seguida em algum ponto por uma de Carvão, retira ambos nessa ordem. A ordem inversa das máquinas não aceita essa palavra, se não houver outra máquina de Carvão depois.

## Geração procedural

Cada fase usa 4 ou 5 máquinas intermediárias. Uma configuração-solução é sorteada primeiro, e as palavras são construídas como inversos de subsequências dessa configuração, garantindo a existência de solução. As duas primeiras palavras cobrem todos os tipos da solução. Uma terceira palavra, quando presente, é distinta. A configuração inicial é sorteada e, se já aceitar tudo, é substituída por uma configuração incorreta. As posições e esteiras são sorteadas em três linhas, com pelo menos duas mudanças de altura e sem cruzamentos entre trechos consecutivos.

## Arquivos novos

- `scenes/StackMode.tscn`: cena do minigame.
- `scripts/StackMode.gd`: interface, geração de caminhos, botões, animação e execução.
- `scripts/StackPuzzle.gd`: modelo da pilha, aceitação e gerador de palavras.
- `tests/StackPuzzleTest.gd`: testes do modelo, incluindo 2.000 desafios procedurais.

O menu foi alterado apenas para inserir o novo botão e ajustar o espaçamento. Os scripts de gameplay do modo original não foram alterados. O WAV `click.wav`, ausente como arquivo-fonte no ZIP original, foi reconstruído a partir da amostra PCM em `.import`.

## Validação

O projeto foi revisado estaticamente e a lógica de geração e os caminhos foram conferidos em 10.000 desafios de uma implementação equivalente em Python. A Godot 3.5 não estava disponível no ambiente de edição, portanto não houve execução do GDScript, teste visual no editor ou teste de integração do jogo. Os testes em `tests/StackPuzzleTest.gd` podem ser executados localmente após a importação com:

```bash
godot --path . -s res://tests/StackPuzzleTest.gd
```

A pasta `.import` (cache de importação) não é necessária na distribuição e é recriada pelo editor. Abra `project.godot` na Godot 3.5 e pressione F5.
