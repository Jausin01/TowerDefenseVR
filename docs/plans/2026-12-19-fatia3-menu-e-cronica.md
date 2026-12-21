# Fatia 3 — Menu, missões e visual Crônica — Plano de implementação

**Objetivo:** abrir num menu, escolher cidade e dificuldade, e jogar com o visual Crônica na janela e na mesa.

**Arquitetura:** o menu é uma `CanvasLayer` 2D criada por `Main`, que alterna entre menu e partida. A simulação
só ganha a dificuldade. O visual fica em `Ui`/`Look` e em imagens geradas por `tools/art/`.

**Design:** `docs/specs/2026-12-19-menu-e-visual-cronica-design.md`

Execução na mesma sessão, com teste antes do código. Os commits são feitos pelo dono do projeto.

## Restrições gerais

- Só apontar e clicar; botões com 72 ou mais de altura na tela de 1920 de largura.
- Textos só em `translations/texts.csv`, nos quatro idiomas, com os mesmos marcadores.
- Contraste de 4,5 para 1. Nenhum efeito calculado por quadro para as molduras.
- Penitência na Vila murada = o balanceamento já aprovado, sem mudança.
- A janela nunca pausa sozinha quando perde o foco.

## Interfaces

- `Ui.title(parent, text, size, color) -> Label` usa Grenze Gotisch. Variações do tema: `PrimaryButton`, `ListButton`,
  `PaperButton`, `PaperPanel`, `ChoiceButton`. `Ui.icon_button(parent, icon, min_size, action) -> Button`.
- `Hud.BAR_HEIGHT`, `Hud.bar_rect() -> Rect2`. Sinais novos: `menu_pressed`, `missions_pressed`, `next_pressed`.
- `Difficulty` (`sim/difficulty.gd`): `enum Level {PENANCE, TRIAL, MARTYRDOM}`, `NAMES`, `HEALTH`, `LIVES`.
- `Simulation.new(map, rng_seed, difficulty := Difficulty.Level.PENANCE)`; `sim.difficulty`; `SAVE_VERSION := 3`.
- `MissionDef` (`data/defs/mission_def.gd`): `id, title, story, map, art, spot`. `map == null` é cidade "em breve".
- `Campaign` (`app/campaign.gd`): `MISSIONS`, `index_of(map) -> int`, `is_open(index, progress) -> bool`,
  `next_open(index, progress) -> int` (-1 se não há).
- `Progress` (`app/progress.gd`): `Progress.new(path)`, `has_medal(id, level)`, `is_won(id)`, `award(id, level) -> bool`, `reset()`.
- `MatchSave`: `save(sim, path, target := &"")`, `save_target(target, path)`, `target(path) -> StringName`, `load_match(path)`.
  Destinos: `&"match"` abre direto na partida, `&"missions"` abre no mapa, `&""` abre no menu.
- `MenuMode` (`modes/menu/menu_mode.gd`): `setup(progress, saved, has_table)`, `show_screen(name)`;
  sinais `continue_pressed`, `mission_started(index, level, on_table)`, `progress_reset`, `quit_pressed`.

## Atenção especial

1. Arquivo de partida ou de progresso ilegível ou de versão antiga: abre o menu normalmente, sem "Continuar".
2. Trocar para a mesa falha: a partida começa na janela, sem se perder.
3. Fechar o jogo no meio da onda: "Continuar" volta nela.
4. Francês e espanhol têm textos mais longos: nada sai dos botões em nenhuma tela.
5. Tela 16:9 (PC) e 16:10 (Quest): tudo cabe nas duas.

## Tarefas

- [x] 1. **Arte e fontes.** `tools/art/` gera `assets/ui/*.png` (cidades, mapa, retratos, molduras). Ícones em SVG.
- [x] 2. **Visual da partida.** `Ui`, `Look`, `hud.gd`, enquadramento da câmera, placas da mesa.
      Testes: barra colada embaixo com altura `BAR_HEIGHT`; cidade inteira visível acima da barra; textos dentro
      dos botões nos quatro idiomas; fraquezas visíveis; pausa pela engrenagem.
- [x] 3. **Dados da campanha.** `Difficulty`, `MissionDef`, `Campaign`, `Progress`, `MatchSave`.
      Testes: vida e vidas por dificuldade; inimigo reerguido e partida retomada mantêm a dificuldade; medalha só
      uma vez; abrir a próxima cidade; arquivo estragado vira progresso vazio; destinos da partida guardada.
- [x] 4. **Menu.** Título, missões, heróis, opções, confirmação. `Main` alterna menu e partida e grava.
      Testes: abre no menu; começar uma missão; continuar; avisar antes de perder a guardada; vencer abre a
      próxima; voltar ao menu guarda; apagar progresso; telas cabem em 16:9 e 16:10 nos quatro idiomas.
- [x] 5. **Cidades novas.** Porto e Ponte: mapa, 10 ondas, cenário. Testes: mapa bem formado; sem defesa cai;
      time completo vence em Penitência nas três; Provação e Martírio vencíveis por quem joga bem, e mais duras.
- [x] 6. **Conferir.** Suíte completa, imagens de todas as telas, Quest, `docs/quest.md`.
