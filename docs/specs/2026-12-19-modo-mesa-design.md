# Modo mesa — Documento de design

Data: 2026-12-19
Status: aprovado e implementado; falta o teste com o óculos na cabeça do dono do projeto
Complementa `2026-12-19-tower-defense-vr-design.md` (passo 3).
"Decisão do dono" foi dita por ele. "Proposta do Claude" pode ser mudada.

## 1. Intenção

Jogar a mesma partida em VR, com a cidade em miniatura na frente do jogador. Os heróis são pegos com a mão
e encaixados no mapa, como peças de LEGO. A sensação buscada é a de um brinquedo físico vivo.

## 2. Objetivos

- A cidade aparece na sala real, vista pelas câmeras do óculos, em qualquer lugar em que a pessoa queira jogar
  (decisão do dono).
- Um ambiente virtual também será possível, como opção, numa etapa posterior (decisão do dono).
- Passar da janela para a mesa, e voltar, sem perder a partida.
- Jogar tudo só com as mãos ou só com os controles, sentado ou em pé.
- 72 quadros por segundo com a onda 10 na tela.

**Não-objetivos desta etapa**
- Ambiente virtual, modelos finais, contorno de tinta e som.
- Detectar a mesa real ou lembrar a posição entre sessões.
- Retomar a partida depois de fechar o aplicativo.
- Modo imersivo em escala real.

**Anti-objetivos**
- Regras ou números diferentes dos da janela.
- Peças que escapam da mão ou encaixam no lugar errado.
- Texto que só se lê aproximando o rosto.
- Precisar mapear o quarto antes de jogar.

## 3. Como o jogador usa

1. **Entrar:** na janela, o botão "Jogar na mesa" salva a partida e troca de modo (cerca de 2,5 s).
   A partida volta **pausada**, no mesmo ponto da onda. No PC o botão não aparece.
2. **Posicionar:** a cidade surge à frente e um pouco abaixo dos olhos, com cerca de 1 m de largura.
   - Uma alça na borda move e gira a cidade, que fica sempre nivelada.
   - Segurar com as duas mãos muda o tamanho, de 0,6 m a 2 m.
   - Um botão "Trazer para perto" a recoloca na frente do jogador.
3. **Colocar herói:** uma bandeja presa à borda mais próxima tem os três heróis, com nome e preço.
   - A pessoa pega a peça com a pinça ou o gatilho. Uma cópia fantasma mostra no mapa a casa e o alcance,
     em verde ou vermelho, com a grade visível.
   - Soltar no verde compra e encaixa. Soltar no vermelho devolve a peça e mostra o motivo.
     Soltar fora da cidade só cancela.
   - Sem dinheiro, a peça fica apagada e não sai da bandeja.
4. **Melhorar ou vender:** pinçar um herói do mapa abre uma placa ao lado dele, virada para o jogador,
   com as duas melhorias e "Vender". Um herói já colocado não pode ser arrastado, como na janela.
5. **Acompanhar:** uma placa atrás da cidade mostra ouro, vidas, onda e inimigos com suas fraquezas, com os botões
   iniciar onda, pausar, velocidade e "Voltar à janela".
6. **Fim:** a placa mostra vitória ou derrota, com "Reiniciar".

Os botões das placas funcionam tocando com o dedo ou apontando e pinçando. Os controles vibram ao encaixar.

## 4. Abordagens

**Como levar a partida de um modo para o outro**
- **A) Guardar o estado completo** (inimigos, heróis, corpos, onda, sorteio). ✅ **Proposta do Claude.**
  Retoma na hora, e serve depois para "continuar partida".
- **B) Guardar os comandos e refazer a partida desde o início.** Menos dados, mas a espera cresce com a partida,
  e mudar um número do jogo invalida o que foi salvo.
- **C) Só deixar trocar entre ondas.** Mais simples, mas prende o jogador na hora em que ele quer trocar.

**Como colocar a cidade na sala**
- **A) À frente do jogador, com alça para ajustar.** ✅ **Proposta do Claude.** Funciona em qualquer lugar, sem preparo.
- **B) Detectar a mesa real.** Encaixa sozinha, mas exige mapear o cômodo e dar permissão. Pode vir depois.

**Como mostrar as placas**
- **A) Telas 2D dentro do mundo, com o visual da janela.** ✅ **Proposta do Claude.** Reaproveita textos e estilo.
- **B) Botões 3D modelados.** Mais "brinquedo", mas é trabalho de arte. Fica para a etapa visual.

## 5. Restrições técnicas

- Trocar de modo reinicia o processo. O que não for salvo se perde.
- O carregamento recusa dados de outra versão do formato e começa uma partida nova, sem travar.
- Mapa, heróis, inimigos e efeitos usam o mesmo código da janela, em escala reduzida. Hoje `MapView`, `SimView` e
  `PlacementGhost` estão em `modes/window/`; o que for comum sai de lá.
- A escolha de casa e o motivo de recusa continuam na simulação (`PlacementGrid`).
- As regras de pegar, encaixar e cancelar ficam testáveis no PC, sem óculos.
- A sala real não pode ser obrigatória no código: o ambiente virtual entra depois como outra opção de fundo.

## 6. Ordem de construção e testes

1. **Salvar e retomar.** Teste principal: uma partida salva no meio de uma onda, com corpos, pânico e melhorias,
   e depois retomada, termina idêntica à que nunca parou.
2. **Ver a cidade na sala**, sem interação, com a onda 10 rodando. **Medir aqui:** desenhar para os dois olhos custa
   mais que o painel. Se não chegar a 72, reduzir sombras e detalhes antes de seguir.
3. **Mover, girar e mudar o tamanho.**
4. **Pegar e encaixar heróis**, com mãos e controles.
5. **Placas**, melhorias, venda e controle das ondas.
6. **Partida completa no Quest** pelo dono do projeto, indo e voltando da janela no meio de uma onda.

## 7. Deixado para quem implementa

- Formato do salvamento, distâncias de pinça e suavização do movimento.
- Posição e tamanho exatos das placas e da bandeja, ajustados no óculos.
- Ajustes de desempenho.
