# Menu, missões e visual "Crônica" — Documento de design

Data: 2026-12-19
Status: aprovado pelo dono em 2026-12-19
Complementa `2026-12-19-tower-defense-vr-design.md`.
"Decisão do dono" foi dita por ele. O resto é proposta do Claude e pode ser mudado.

## 1. Intenção

O jogo hoje abre direto na partida, com uma interface provisória. Ele passa a ter um **menu clássico, com várias
missões para escolher e começar** (decisão do dono), e uma interface com cara de jogo pronto.

O visual é a direção **A, Crônica** (decisão do dono): tinta, pergaminho e vermelho-sangue, no espírito de
Darkest Dungeon. As imagens aprovadas são a referência:

| Menu | Missões | Partida |
|---|---|---|
| ![](cronica/menu.png) | ![](cronica/missoes.png) | ![](cronica/partida.png) |

## 2. Objetivos

- Abrir no menu, escolher uma cidade no mapa e começar, na janela ou na mesa.
- Ter **três cidades jogáveis**, e não só uma, para a escolha significar alguma coisa.
- Guardar o progresso e a partida, mesmo fechando o aplicativo.
- Janela e mesa com o mesmo visual.
- Tudo com apontar e clicar, alvos grandes e quatro idiomas.

**Não-objetivos desta etapa**
- Modelos 3D finais, contorno de tinta no mapa, som e narração.
- Menu dentro da realidade virtual.
- Inimigos, heróis ou mecânicas novas.
- Desbloqueio de heróis e melhorias entre missões.

**Anti-objetivos**
- Interface bonita que esconde a informação: fraquezas dos inimigos, custo e motivo de recusa continuam visíveis.
- Texto que só se lê aproximando o rosto, ou tela escura demais ao lado do YouTube.
- Copiar desenhos, nomes ou telas de Darkest Dungeon, Deadlock ou Bloons.

## 3. Como o jogador usa

### 3.1 Menu
- **Continuar a campanha:** volta à partida guardada, em pausa, e mostra o nome da cidade.
  Sem partida guardada, este item some e o destaque vermelho passa para "Escolher missão".
- **Escolher missão:** abre o mapa.
- **Heróis:** os três retratos, com a função e as seis melhorias de cada um. É só consulta.
- **Opções:** idioma e "Apagar progresso", que pede confirmação.
- **Sair.** O idioma também fica no canto, para quem caiu na língua errada.

### 3.2 Missões
- Um mapa do condado com seis cidades ligadas por uma trilha. Tocar numa cidade abre a ficha dela no pergaminho:
  desenho, história em uma ou duas frases, inimigos que aparecem, dificuldade e os botões de começar.
- **Defender na janela** começa ali mesmo. **Defender na mesa** começa a partida e já troca para a realidade virtual.
  No PC este botão não aparece, como hoje.
- Começar uma missão com outra partida guardada avisa que a anterior será perdida.

| Cidade | Nesta etapa | Como abre |
|---|---|---|
| Vila murada | jogável, a atual | desde o início |
| Porto dos Afogados | jogável, nova | vencer a Vila murada |
| Ponte dos Corvos | jogável, nova | vencer o Porto |
| Mosteiro da Cinza, Minas de Prata, Catedral Negra | no mapa, com cadeado | "Em breve" |

As duas cidades novas usam os inimigos e heróis atuais. Cada uma tem caminho, áreas de construção e 10 ondas próprias:
- **Porto:** caminho longo com poucas áreas de construção. Mais necromantes e aparições.
- **Ponte:** caminho curto e reto no meio, que pede força concentrada. Mais demônios.

O cenário 3D delas reaproveita as casas e torres atuais, em outra disposição.

### 3.3 Dificuldade e medalhas
Da direção C vêm as **medalhas**: uma por dificuldade vencida, mostradas na cidade e na ficha.

| | Vida dos inimigos | Vidas da cidade |
|---|---|---|
| Penitência | a de hoje | 20 |
| Provação | +20% | 15 |
| Martírio | +30% | 10 |

As três ficam abertas desde o começo. Vencer em qualquer uma abre a cidade seguinte. Os números são ponto de partida:
os robôs de teste ajustam, e a Penitência da Vila murada continua igual à que foi aprovada.

### 3.4 Partida na janela
- **Em cima:** ouro, vidas e onda à esquerda; pausa, velocidade e engrenagem à direita.
- **Embaixo:** os três heróis com retrato e preço, o centro e um botão grande de iniciar a onda.
  - Sem herói escolhido, o centro mostra os inimigos da onda com fraquezas e resistências.
  - Com herói escolhido, mostra dados, coragem, as duas melhorias e "Vender".
- A câmera enquadra a cidade na área livre acima da barra. Os botões de zoom ficam no canto dessa área.
- **Engrenagem:** pausa e oferece continuar, jogar na mesa, reiniciar, idioma e voltar ao menu.
  Voltar ao menu guarda a partida.
- **Fim:** vitória ou derrota, com a medalha ganha e os botões "Próxima cidade" (se houver), "Jogar de novo" e "Missões".

### 3.5 Partida na mesa
Mesmos controles e posições que o dono já aprovou. Mudam só fonte, cores, molduras e botões das placas.
No fim, além de "Jogar de novo", há "Missões", que volta para a janela já no mapa.

## 4. Visual

- **Cores:** preto-tinta no fundo, osso no texto, pergaminho na ficha e ouro nos preços. Vermelho-sangue só para
  a ação principal, a seleção e o perigo.
- **Letras:** Grenze Gotisch em títulos e botões, Grenze no resto. As duas têm licença livre (OFL), cobrem os quatro
  idiomas e entram no projeto com o arquivo da licença.
- **Molduras:** bordas irregulares de tinta e papel rasgado, feitas como imagem esticável. Nada de efeito calculado
  a cada quadro, que custaria desempenho no Quest.
- **Tamanho:** nenhum texto menor do que os que o dono já leu bem no óculos; botões com pelo menos 72 pontos de altura.
- **Contraste:** pelo menos 4,5 para 1 nos textos. O fundo da partida fica mais claro que no estudo se, no painel
  do Quest, sumir ao lado de outra janela.
- **Desenhos:** as cidades e o mapa saem do gerador feito para o estudo; os retratos são os atuais, tratados.
  São arquivos de imagem, então podem ser trocados por arte final sem mexer no código.
- **Movimento:** trocas de tela curtas e destaque ao apontar. Nada que atrase o clique.
- **Nome:** "Vigília" aparece como título provisório e fica em um lugar só, fácil de trocar.

## 5. Abordagens

- **A) Menu como telas 2D dentro do aplicativo atual.** ✅ **Proposta.** Funciona igual no PC e no painel do Quest
  e aproveita a interface que já existe. Na mesa, é preciso voltar à janela para trocar de missão.
- **B) Menu também em realidade virtual.** Evita essa volta, que leva uns 2,5 segundos, mas dobra as telas a fazer e
  testar. Pode vir junto com o modo imersivo.
- **C) Só trocar o visual e deixar cinco cidades trancadas.** Mais rápido, mas a escolha de missão seria de enfeite.

## 6. O que muda por dentro

- `app/main.gd` passa a alternar entre menu e partida. A partida continua sem saber de menu.
- Uma lista de missões em dados (`data/missions/`): cidade, textos, desenho, posição no mapa e se está disponível.
- A dificuldade entra na criação da `Simulation` como dado (multiplicador de vida e vidas iniciais). As regras são
  as mesmas em todos os modos.
- A partida guardada inclui a dificuldade, o que invalida as guardadas por versões anteriores. Ela é gravada ao
  começar cada onda, ao voltar ao menu, ao trocar de modo e quando o sistema suspende o aplicativo, e apagada no fim.
- A partida guardada marca se houve troca de modo: nesse caso o jogo abre direto nela; senão, abre no menu.
- O progresso (cidades vencidas e medalhas) fica em arquivo separado. Arquivo ilegível conta como progresso vazio,
  sem travar o jogo.
- `modes/shared/ui.gd` e `look.gd` concentram o novo visual, para janela e mesa mudarem juntas.

## 7. Testes

- Automáticos: abrir cidades e medalhas; guardar e continuar; começar cada missão; dificuldade; textos cabendo nos
  quatro idiomas; as três cidades vencíveis pelos robôs em Penitência.
- Imagens de todas as telas, comparadas com as aprovadas.
- No Quest: troca de modo, e 72 quadros por segundo na onda 10 das três cidades.
- O dono joga e decide sobre leitura, contraste e dificuldade.

## 8. Ordem de construção

1. Visual novo na partida, janela e mesa.
2. Menu, mapa de missões, heróis, opções e progresso, com a Vila murada jogável.
3. Dificuldades e medalhas.
4. Porto dos Afogados e Ponte dos Corvos.

Cada parte termina jogável, para o dono testar antes da seguinte, se quiser.

## 9. Em aberto

- Nome do jogo, nomes e histórias definitivos das cidades.
- O que abre as outras três cidades, e que mecânica nova cada uma traz.
