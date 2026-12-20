# Jogo no Quest

`./quest.ps1` gera o jogo, instala no Quest conectado pelo cabo, abre em painel e grava o log em `build/quest.log`.
Com `-SkipBuild`, só reinstala o último build.

## Preparar um computador novo

Estas pastas não vão para o Git:

- `addons/godotopenxrvendors/`: plugin Godot OpenXR Vendors 5.2.1-stable.
- `android/`: no editor, Projeto > Instalar Modelo de Compilação Android. Em `android/build/config.gradle`,
  usar `ndkVersion: '27.2.12479018'` ou instalar o NDK padrão da Godot.

No Windows o OpenXR fica desligado (`openxr/enabled.windows=false`), para o F5 abrir só a janela.

## Medições (2026-12-19, Quest 3, build de teste, renderizador Mobile)

- Painel de 1280x800.
- Partida inteira vencida por toques via adb, em 2x: mediana de 72 fps em todas as ondas, até 34 inimigos e 14 heróis.
- As pausas de 1 a 5 s no log coincidem com o óculos dormindo por estar fora da cabeça (`VrPowerManagerService`).

- Partida inteira do dono do projeto, com o óculos na cabeça: 72 fps em todos os segundos das ondas 2 a 10
  (até 33 inimigos). Ele fez os testes pedidos (gatilho, pinça, leitura e YouTube ao lado) e aprovou.
- Ele venceu com 20 vidas e 9 heróis no máximo, o que levou ao rebalanceamento da Cidade 1.
- Depois do rebalanceamento: 72 fps com 72 inimigos na tela (onda 9). A onda 10 nova só foi medida no PC.

A comparação Mobile x Compatibility não foi feita; com 72 fps estáveis no Mobile, não é urgente.
