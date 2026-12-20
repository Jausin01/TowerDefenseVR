# Resultado da Task 0: hybrid app no Quest 3

Data: 2026-12-19. Projeto descartável em `spike/`. Log: `spike/build/quest.log`.

## Versões

- Godot 4.8.stable (Steam), renderizador Mobile
- Godot OpenXR Vendors 5.2.1-stable (a mesma versão citada no `config.gradle` da Godot 4.8)
- Android SDK 36, build-tools 36.1.0, JDK do Android Studio
- NDK 27.2.12479018 no `android/build/config.gradle` do spike (o padrão da Godot é 29.0.14206865)

## Critérios

| # | Critério | Resultado | Evidência |
|---|---|---|---|
| 1 | Abre como painel | Passou | `start immersive=false`, 90 fps na primeira abertura |
| 2 | Continua rodando com o foco em outra janela | Passou | Com o navegador em foco por 38 s e depois por 103 s, o app seguiu a ~72 fps, sem pausas |
| 3 | Painel → imersivo → painel | Passou | `switch target=0 ok=true`, depois `switch target=1 ok=true` |
| 4 | O contador sobrevive à troca | Passou | 32.3 → 32.3 e 36.0 → 36.0 |

O dono do projeto confirmou no óculos: o YouTube estava aberto no navegador ao lado, e o uso funcionou bem.

## O que isso muda no jogo

- **Apps imersivos pausam o painel.** Abrir o aplicativo YouTube VR (imersivo) suspendeu o teste por 13 s;
  ele voltou sozinho depois. Com o YouTube no navegador (janela), não há pausa.
- **Trocar de modo reinicia o app** (~2,5 s, processo novo). O que não for passado em `switch_mode` se perde,
  então a partida inteira precisa poder ser salva e restaurada antes do modo mesa.
- **A Godot não avisa a perda de foco entre painéis.** `NOTIFICATION_APPLICATION_FOCUS_OUT` só veio quando o app
  foi realmente pausado. Não usar esse evento para saber se o jogador está olhando outra janela.
- **Houve uma pausa de ~1,4 s logo antes da troca para VR** (causa não investigada).

## Configuração que funcionou

`project.godot`:

    [xr]
    openxr/enabled=true
    shaders/enabled=true
    hybrid_app/enabled=true
    hybrid_app/launch_mode=1        ; 1 = painel, 0 = imersivo, -1 = automático

`export_presets.cfg`: `gradle_build/use_gradle_build=true`, só `arm64-v8a`, `xr_features/xr_mode=1`,
`xr_features/enable_meta_plugin=true`, `meta_xr_features/quest_3_support=true`.

Nenhuma opção extra de "rodar sem foco" foi necessária.

## Não testado

- Pinça da mão (só o gatilho do controle está ligado à troca de modo).
- Comparação Mobile × Compatibility: um cubo não diz nada sobre desempenho. Fazer com muitos inimigos na tela.
