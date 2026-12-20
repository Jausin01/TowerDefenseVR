# Tower Defense VR (nome provisório) — Documento de design

Data: 2026-12-19
Status: rascunho para aprovação
Itens marcados como "proposta do Claude" são decisões do Claude, não do dono do projeto, e podem ser mudados.

## 1. Intenção

Um tower defense para **Meta Quest 3/3S standalone**, para **lançar na Horizon Store**.
O projeto também serve para **aprender os limites do Quest**.

A mecânica é de tower defense clássico, no estilo Bloons: caminho fixo, ondas, unidades posicionadas, dinheiro e upgrades.
O tema é sobrenatural/religioso sombrio, com visual e narrativa inspirados em Venator (Deadlock) e Darkest Dungeon.

O diferencial são **três modos de jogo no mesmo app**:

1. **Imersivo**: o jogador fica dentro do mapa, em escala real.
2. **Mesa**: o mapa aparece em miniatura e o jogador pega as unidades com a mão e encaixa, como peças de LEGO.
3. **Janela**: um painel 2D no Quest, jogado como um jogo de PC. Continua rodando enquanto o jogador usa outras janelas, como o YouTube.

## 2. Tema e conteúdo

- **Objetivo do jogador**: defender cidades de invasões.
- **Inimigos**: criaturas inimigas da fé desse mundo, como demônios, vampiros e todo tipo de monstro.
- **"Torres"**: classes de heróis que combatem o mal, por exemplo um padre armado até os dentes.
- **Dentro da partida**: as unidades são *classes*, no estilo Bloons. O jogador coloca quantas o dinheiro permitir, e cada classe tem caminhos de upgrade.
- **Entre partidas**: o clima Darkest Dungeon vem pela arte, pela narração e por uma campanha de cidades, com desbloqueios de classes e upgrades entre fases.
- **Fora do escopo inicial**: elenco de heróis com nome, permadeath e stress. Pode entrar no futuro.

## 3. Objetivos, não-objetivos e anti-objetivos

**Objetivos**
- Ser um tower defense divertido no núcleo antes de qualquer outra coisa.
- Rodar nos três modos com a mesma partida e as mesmas regras.
- Ter visual carismático, que não pareça básico.
- Ter desempenho estável no Quest 3/3S, com muitos inimigos na tela.

**Não-objetivos (por enquanto)**
- Multiplayer e online. O foco é single-player, mas a arquitetura não deve impedir co-op no futuro.
- Versão para PC. Ela vem depois, a partir do mesmo projeto.
- Suporte a outros óculos, como Pico.

**Anti-objetivos (o que tornaria o projeto um fracasso mesmo funcionando)**
- Modos que parecem três jogos diferentes, com regras ou balanceamento divergentes.
- Visual genérico, ou "arte de IA" inconsistente entre modelos.
- Modo janela que pausa quando o jogador olha outra janela.
- Desconforto em VR, como enjoo ou escala estranha.
- Cópia de personagens, visual ou nomes de Bloons, Darkest Dungeon ou Deadlock. As referências valem só como gênero e estilo.

## 4. Restrições

- **Plataforma**: Quest 3/3S standalone (Horizon OS, Android).
- **Engine**: Godot 4, com versão exata fixada no início do projeto. Usar a stable mais recente compatível com o plugin.
- **Linguagem**: GDScript. O suporte a C# no Android ainda é experimental.
- **XR**: plugin oficial Godot OpenXR Vendors, usando os **hybrid apps** (`switch_mode`) para alternar entre painel 2D e imersivo. A versão 5 ou superior simula a troca no desktop.
- **Arte**: modelos 3D via Meshy e 2D via PixelLab. O dono do projeto corrige modelos e texturas, mas não modela do zero.
- **Testes**: o Claude escreve o código e os scripts. Quem testa no Quest é o dono do projeto.

## 5. Abordagens consideradas

- **A) Um modo por vez, até o fim** (mesa completa, depois janela, depois imersivo). É simples de gerenciar, mas problemas de arquitetura entre os modos aparecem tarde.
- **B) Fatia vertical com os três modos rasos.** Valida tudo cedo, mas o imersivo é caro e atrasa ter algo divertido.
- **C) Simulação + janela primeiro, depois mesa, depois imersivo.** ✅ **Escolhida.**
  O modo janela roda no editor da Godot no PC sem o óculos, o que dá o ciclo mais rápido para deixar o jogo divertido.
  A mesa adiciona VR e mão. O imersivo, que é o mais trabalhoso por causa de locomoção, conforto e escala, fica por último.

**Engines consideradas**
- **Unity**: não tem caminho oficial documentado para hybrid app no Quest.
- **Meta Spatial SDK**: tem hybrid oficial, mas não é uma engine de jogo completa.
- **WebXR**: desempenho limitado e relatos de o loop parar com o navegador escondido.
- **Godot**: escolhida.

## 6. Arquitetura (decidida)

### 6.1 Simulação separada da apresentação
- **Simulação**: mapa, caminho, ondas, inimigos, unidades, projéteis, dinheiro, vidas da cidade e upgrades.
  - Não conhece câmera, VR, mouse nem modo de jogo.
  - Não depende de nós visuais: pode rodar sem nada na tela, o que permite testes automáticos.
- **Modos**: cada modo é só uma **câmera + forma de controle + apresentação visual**. Lê o estado da simulação e envia comandos.

### 6.2 Passo fixo
- A simulação avança em ticks fixos (proposta: 30 por segundo), independentes da taxa de quadros (72/90/120 Hz).
- A apresentação interpola entre ticks.

### 6.3 Ações como comandos
- Toda ação do jogador vira um comando, por exemplo `PlaceUnit(classe, posição)`, `BuyUpgrade(unidade, caminho)`, `SellUnit`, `StartWave` e `SetSpeed`.
- A simulação só muda de estado pelos comandos e pelo próprio tick.
- **Benefícios**: replays, testes reprodutíveis e base para co-op futuro.

### 6.4 Grade fina de posicionamento (decidida)
- O mapa tem uma grade fina, e as unidades encaixam em casas.
- Isso combina com o "encaixar como LEGO" do modo mesa e facilita mirar com a mão ou com o ponteiro.
- **Regras contra bagunça visual**:
  - Cada classe ocupa uma área (*footprint*) de várias casas, por exemplo 2×2 ou 3×3, conforme o tamanho do herói.
  - Existe um espaço mínimo obrigatório entre unidades.
  - Só dá para construir em **áreas de posicionamento desenhadas no mapa** (praças, muralhas, telhados), não em qualquer lugar fora do caminho.
- Os valores exatos (tamanho da casa, footprints, espaçamento) são balanceamento, definidos pelo builder e ajustados jogando.

### 6.5 Regras de combate (decididas)
Estas regras são a identidade do jogo, ou seja, o que o diferencia de Bloons.

- **Tipos de dano e fraquezas**: cada ataque tem um tipo, e cada inimigo tem multiplicadores por tipo (fraqueza, normal, resistência, imunidade).
  - Tipos da primeira fatia: **físico, sagrado e fogo**.
  - **Prata** entra quando vierem vampiros e licantropos.
- **Coragem dos heróis** (inspiração Darkest Dungeon):
  - Cada unidade tem uma barra de coragem.
  - Inimigos aterrorizantes emitem uma **aura de terror** que drena a coragem dos heróis no raio.
  - Com a coragem zerada, o herói entra em **pânico** por um tempo: não ataca. Variações como errar ou fugir ficam para depois.
  - Depois do pânico, a coragem se recupera aos poucos.
  - Unidades de suporte restauram a coragem em área.
- **Corpos e necromancia**:
  - Inimigos mortos deixam um **corpo** no caminho, que some depois de um tempo.
  - Dano de **fogo** ou **sagrado** sobre um corpo o destrói (queima ou consagração).
  - O inimigo **Necromante** levanta os corpos próximos como novos inimigos, mais fracos.
- **Ideias para cidades futuras**, uma mecânica nova por cidade:
  - Corrupção do terreno: casas da grade corrompidas enfraquecem heróis e bloqueiam construção até serem purificadas.
  - Possessão: um herói possuído ataca os aliados até ser exorcizado.
  - Vampiro que se desfaz em morcegos ao morrer.

### 6.6 Dados em recursos
- Classes, upgrades, inimigos, ondas e mapas ficam definidos como **Resources da Godot** (`.tres`), não no código.
- Assim dá para balancear sem reprogramar.

## 7. Direção visual (decidida)

- **3D estilizado com traço de tinta**: contorno grosso, luz dura de poucas faixas, paleta dessaturada e contraste forte, puxando para Darkest Dungeon.
- **Shaders baratos para mobile**: contorno por casco invertido (*inverted hull*) e iluminação em faixas (*toon*), sem pós-processamento de tela cheia.
- **O shader unifica o estilo**: modelos do Meshy com texturas de estilos diferentes devem parecer do mesmo jogo.
- **PixelLab**: ícones das classes, retratos estilo Darkest Dungeon, HUD e menus.
- **Pipeline de modelos**: scripts do Blender (Python) em lote para reduzir polígonos, gerar LODs, limpar a malha, redimensionar texturas e exportar em glTF.
- **Desempenho**: muitos inimigos via MultiMesh/instancing e orçamento de polígonos e texturas por tipo de objeto (a definir no passo 3).
- **Cuidado no design dos monstros**: inimigos não humanoides são mais difíceis de rigar e animar automaticamente.

## 8. Primeira fatia (escopo deste design)

### Passo 1 — Teste descartável no Quest

Um projeto Godot mínimo, que não será aproveitado: uma cena 3D animada, por exemplo um cubo girando com contador, e um botão "Entrar em VR".

**Critérios de sucesso**, todos testados no Quest 3:
1. O app abre como **janela (painel)**.
2. Com o YouTube aberto ao lado, tocando vídeo, **a animação do jogo continua** mesmo com o foco na outra janela.
3. O botão troca para **imersivo**, e um botão em VR volta para **painel**.
4. O estado (por exemplo, o valor do contador) sobrevive à troca de modo.

**Se o critério 2 falhar**: investigar as configurações de foco e ciclo de vida do app. Se não houver solução, levar ao dono do projeto antes de seguir, porque muda a proposta do modo janela.

### Passo 2 — Simulação + modo janela

Uma partida completa e jogável no modo janela, no PC (editor) e no Quest (painel).

**Conteúdo mínimo**
- 1 mapa (1 cidade) com 1 caminho.
- 3 classes de heróis. Proposta do Claude (nomes e detalhes provisórios):
  - **Padre armado**: alvo único à distância, dano físico. Um caminho de upgrade troca a munição para sagrada.
  - **Zelote incendiário**: dano de fogo em área a curta distância. Queima corpos.
  - **Capelão do sino**: suporte. Restaura coragem em área e causa lentidão leve. Dano baixo ou nenhum.
- 4 tipos de inimigo. Proposta do Claude:
  - **Carniçal**: rápido e frágil, morto-vivo, fraco a fogo.
  - **Demônio encouraçado**: lento e resistente, resiste a físico, fraco a sagrado.
  - **Necromante**: levanta corpos próximos.
  - **Aparição**: aura de terror que drena coragem.
- Cerca de 10 ondas.
- Dinheiro (por abate e por fim de onda), vidas da cidade e derrota/vitória.
- Upgrades: 2 caminhos por classe, com 3 níveis cada.
- Vender unidade, iniciar onda e velocidade 1x/2x.

**Controles do modo janela**
- No Quest, a entrada no painel é o ponteiro do controle ou a pinça da mão, que chega como clique/toque.
- A interface deve funcionar **só com apontar e clicar**: alvos grandes e nada que dependa de teclado ou botão direito.
- No PC, o mouse faz o mesmo papel.

**Câmera do modo janela**: vista de cima/isométrica do mesmo mapa 3D, com zoom e pan simples.

**Visual nesta fase**: placeholders são aceitáveis (primitivas ou rascunhos do Meshy). O shader de tinta e os modelos finais entram no passo 3.

**Testes**: testes automáticos da simulação rodando sem tela, usando os comandos. Exemplos:
- "onda X com unidades Y em posições Z termina com N vidas";
- multiplicadores de dano por tipo;
- pânico quando a coragem zera e recuperação depois;
- corpo destruído por fogo ou sagrado e não levantado pelo Necromante;
- posicionamento recusado fora das áreas, sobreposto ou sem o espaço mínimo.

### Passos seguintes (direção, com planejamento próprio depois)

- **Passo 3 — Modo mesa**: a mesma partida em VR, com o mapa em miniatura e as unidades pegas com a mão a partir de uma "bandeja". Aqui entram o shader de tinta, o primeiro lote de modelos finais e o orçamento de desempenho.
- **Passo 4 — Modo imersivo**: escala real, locomoção confortável (teleporte e/ou movimento suave com opções de conforto) e posicionamento de unidades à distância.
- **Depois**: campanha de cidades, desbloqueios, salvamento, menus, narração, requisitos da Horizon Store e versão PC.

## 9. Deixado para quem implementa

- Estrutura de pastas e nomes de scripts e cenas.
- Algoritmo de alvo das unidades (primeiro, mais forte, mais perto), começando por "primeiro no caminho".
- Formato exato dos comandos e da interpolação.
- Valores de balanceamento iniciais.
- Framework de testes. Proposta: GUT ou gdUnit4, escolhido na versão da Godot fixada.

## 10. Em aberto (decidir depois, não bloqueia a fatia)

- Nome do jogo, mundo, religião e história.
- Lista final de classes e inimigos.
- Quantidade de cidades na campanha.
- Modelo de venda e preço na loja.
- Orçamentos exatos de desempenho (definidos com medições no passo 3).
