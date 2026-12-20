# Fatia 2 — Idiomas e modo mesa — Plano de implementação

Design: `docs/specs/2026-12-19-modo-mesa-design.md`, mais o pedido do dono de ter inglês, português do Brasil,
espanhol e francês, com textos coesos. Os commits são feitos pelo dono do projeto.

## Interfaces

- `Language` (`app/language.gd`): `LOCALES`, `best_for(os_locale) -> String`, `choose(locale)`, `load_saved()`.
- Textos em `translations/texts.csv`. Nos `.tres`, `display_name` é uma chave (`UNIT_PRIEST`), nunca um texto.
- `MatchSave` (`app/match_save.gd`): `to_dict(sim) -> Dictionary`, `from_dict(data) -> Simulation` (null se inválido).
- `modes/shared/`: `Look`, `MapView`, `SimView`, `UnitView`, `Crowd`, `Effects`, `PlacementGhost`, `Texts`.
- `modes/table/`: `TableMode` (raiz XR), `TableBoard` (posição, giro e tamanho), `Grabber` (mão ou controle),
  `PlacementDrag` (regras de pegar e encaixar, sem XR), `WorldPanel` (tela 2D no mundo).

## Tarefas

- [x] 1. Idiomas: CSV, escolha automática pelo sistema, botão de idioma, opção lembrada. Testes: nenhuma chave
      sem tradução, mesmos marcadores `%` nos 4 idiomas, textos cabem nos botões nos 4 idiomas.
- [x] 2. Salvar e retomar. Teste: salva no meio da onda, com corpos, pânico e melhorias; termina idêntica.
- [x] 3. Mover o que é comum para `modes/shared/` e mostrar a cidade na sala. Medir a onda 10 no Quest.
- [x] 4. Alça, duas mãos e "Trazer para perto". Testes da conta de mover, girar e escalar.
- [x] 5. Bandeja, pegar e encaixar. Testes: encaixa, recusa com motivo, cancela fora, sem dinheiro.
- [x] 6. Placas de estado, de herói e de fim. Toque com o dedo e apontar.
- [ ] 7. Quest: ida e volta da janela no meio da onda, partida completa, 72 fps.
