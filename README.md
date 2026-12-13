# MODO PILHA — NOVO MINIGAME

Novo modo de autômatos de pilha acessível pelo menu principal. Veja [MODO_PILHA.md](MODO_PILHA.md) para instruções de jogo, modelo formal, arquivos e testes.

# CHANGELOG LUCA (12 e 13/12/2026)
TEMOS UM INCÍVEL MENU NOVO, UMA LOGO, MÚSICAS E EFFEITOS SONOROS e algumas outras coisas legais

**-SONS EM QUASE TUDO**
Agora o jogo tem som de verdade.
- hover ao passar o mouse nos botões do menu, nos slots da barra e no botão de trocar aba (no menu também toca quando navega pelo teclado);
- click ao jogar e ao sair;
- som ao comprar upgrade (só toca quando a compra passa mesmo, não ao clicar no ícone);
- som ao colocar e ao mover máquina;
- som ao melhorar máquina (velocidade, multiplicador e virar refinadora);
- som ao montar esteira;
- som ao vender máquina (parece uma explosão, ficou bom).
Também ajustei o volume de todos e desliguei o loop dos efeitos.

**-MÁQUINA EM CIMA DE ESTEIRA**
Agora dá pra colocar uma máquina em cima de uma esteira e ela corta a esteira em duas e encaixa no meio. Pela barra só dá pros Inícios e as máquinas de 2º nível (diamante, estrela e robô), as que precisam do output de outra. O Fim não pode.
Os itens que estavam andando na esteira continuam fluindo pros dois lados.
(corrigi um bug que já existia: a célula da máquina ficava livre depois do corte e dava pra passar outra esteira por cima dela)

**-MOVER MÁQUINAS**
Nova opção "Mover" no balão da máquina. Aparece um fantasma seguindo o mouse, as esteiras ligadas são refeitas sozinhas e mostram o caminho antes de confirmar. Se alguma esteira não conseguir chegar no destino ele fica vermelho e não deixa mover, então nunca perde esteira à toa. Mover é de graça e mantém upgrades.
Aqui dá pra mover qualquer máquina (menos o Fim) em cima de uma esteira, mesmo as que não dá pra colocar assim pela barra.

**-SHIFT MANTÉM A AÇÃO**
- Segurando Shift ao colocar uma máquina, ela continua te seguindo pra colocar várias seguidas;
- Segurando Shift ao montar esteira, o foco passa pra máquina de destino, então dá pra encadear Início > Carvão > Diamante > Fim só clicando em sequência. Ligar no Fim encerra a cadeia.

**-SPRITES E TEXTOS NOVOS**
Mudei todos os sprites de itens do jogo pra ficar mais bonitinho, atualizei toda a interface, todos os botões e coisas apra ficar legal

# CHANGELOG RAFAEL(10/11/2026)

**-TEMOS UM MENU**
Tá simples e básico, mas fiz o mais bonitinho possível usando os sprites de Luca agora q deu pra mexer direito, adicionei um botão de voltar pro menu também quando estiver em jogo.

**-ZOOM OUT E ZOOM IN**
Agora luca não dependera de seu touchpad para dar zoom in e zoom out, os botões "i" e "o" fazem respectivamente essas funções. (já dá pra fazer um porte pra console)


**-CADA MINÉRIO TEM VALOR DIFERENTE CRU ( é importante para próxima mecânica)**

Círculo: Cru $1 →→ Refinado $3;

Triângulo: Cru $2 →→ Refinado $6;

Quadrado: Cru $4 →→ Refinado $12;

Octógono: Cru $7 →→ Refinado $20;

Estrela: Cru $14 →→ Refinado $40;

Losango: Cru $28 →→ Refinado $80.
(os valores são meio tirei do meu cu, mas qualquer coisa a gente muda.)

**-QUANDO UMA FORMA É "REJEITADA" A MÁQUINA "COSPE" ELA**
Eu pensei nisso pra deixar mais parecido com os AFN que o professor mostra nas aulas, honestamente foi mais um buff, pq a diferença real é que quando uma máquina cospe a forma pra o tile livre mais próximo (não tem uma máquina nem esteira) você ganha o dinheiro como se tivesse vendido a forma instantaneamente.
(ela também faz um efeitinho de aceitação e rejeição.)


**-ALTERAÇÕES NA MÁQUINA "INÍCIO"**
Eu pensei em nisso pra permitir mais cadeias possíveis, agora dá pra botar uma maquina "inicio" em uma esteira que já tem uma maquina que refina os minérios, oq ela faz de diferente é q quando um minério diferente passa pro ela, a máquina manda um minério não refinado aleatorio desbloqueado junto, isso permite cadeias tipo "todas as cadeias que começam com quadrado", por exemplo.

#**-UPGRADE NA MÁQUINA "FIM"**
Agora, pode-se melhor a máquina fim, que consta com um multiplicador de dinheiro, fazendo com que as cadeias que chegam no fim ganham o valor das formas dobrado/triplicado/quadruplicado ( isso foi pra dar mais recompensas pra quem fizer uma cadeia certa, vai estimular a criatividade creio eu)

#**-Barrinha pra drag (corrimão)**
Pra não precisar depender do scrool do mouse dnv, agora o menu de upgrades tem uma barrinha de puxar


# Factom-University-Project-
A game developed collaboratively using Godot to improve understanding of automata

