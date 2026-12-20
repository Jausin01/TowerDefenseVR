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

Falta testar com o óculos na cabeça: gatilho do controle, pinça da mão, leitura dos textos e YouTube ao lado.
A comparação Mobile x Compatibility não foi feita.
