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

## Modo mesa

Na ficha da missão ("Defender na mesa") ou na engrenagem da partida, o jogo guarda a partida em `user://match.save`, reabre o app em VR e a retoma em pausa.
"Voltar à janela" faz o caminho inverso. No PC, `godot --path . -- --table` abre a mesa sem óculos, só para olhar.

Medições no Quest 3 (2026-12-19, óculos fora da cabeça, sala real ao fundo):

- Troca da janela para a mesa no meio da onda 1: mesma onda, ouro, herói e instante. Cerca de 2,5 s.
- Onda 10 com 84 inimigos e 9 heróis, partida em pausa: 72 fps.
- Antes de o óculos saber onde está, a Godot informa a cabeça em (0, 1,5, 0) já como rastreada.
  Por isso `TableMode.is_head_tracked()` ignora esse valor.

Ainda não testado em mão e controle de verdade: pegar, colocar, mover a cidade, tocar botões e voltar à janela.

### Primeiro teste do dono do projeto no modo mesa (2026-12-19)

- Funcionou com a mão; "Voltar à janela" devolveu a partida no mesmo instante; 72 fps; tudo legível.
- Com a cidade grande, o tremor da mão atrapalhava colocar peças. Resposta: `PlacementAim` (mira firme, ímã de
  2,2 casas, vale a casa de 0,11 s antes de soltar) e raio para alcançar o fundo com a peça na mão.
- Difícil demais: perdeu 5 vidas para um demônio na onda 3. Resposta: demônio e necromante tiram 2 vidas, ondas 4 e
  8 a 10 menores, 700 de ouro inicial e venda com devolução total antes de a onda começar.
  Jogador aprendiz simulado: de 2 vitórias em 12 para 12 em 12.
- Pedido para depois: melhorar o visual da interface.

## Menu, missões e visual Crônica (2026-12-19)

- Toques simulados via adb, óculos fora da cabeça: menu, mapa e partida a 72 fps; missão aberta pelo mapa; ida à
  mesa no mesmo instante (tick 562); aplicativo encerrado e partida retomada por "Continuar a campanha".
- O log do build de teste mostra `menu=<tela>` enquanto não há partida.
- Falta testar com o óculos na cabeça: leitura das letras novas, menu com a mão e as duas cidades novas.
