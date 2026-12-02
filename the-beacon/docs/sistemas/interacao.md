# Interação

## Propósito
Uso dos objetos do cenário com a ação `interact` (E, Y no controle). A HUD só mostra a hotkey ao mirar e a barra de progresso (GDD 1.2.21).

## Componentes
- `components/interactable.gd` (`Interactable`, `Area3D` na camada `interactable`): declara modo, duração e restrições. Não conhece o efeito; o dono escuta os sinais.
- `player/interaction_ray.gd` (`InteractionRay`, `RayCast3D` na câmera): encontra o alvo e traduz a tecla.
- `components/hold_progress.gd` (`HoldProgress`): regra pura do progresso.
- `components/outline_highlight.gd` (`OutlineHighlight`): contorno do objeto em foco (decisão 0038). Escuta `Interactable.focus_changed` e, em foco, liga cópias das malhas do `target` e de todas as abaixo dele (`MeshInstance3D`; formas CSG raiz viram malha por `bake_static_mesh`) na camada de render `highlight_mask`, e entra no grupo `highlight_active`. Cada objeto interativo leva o seu, porque o `Interactable` é só um volume de mira: alavanca (painel e cabo), rádio (modelo), galão (modelo), prateleira do slot, monitor (caixa), painel e trinco do alçapão, casa de máquinas (modelo) e a portinha da lâmpada, cadeira (modelo) e gerador de emergência (modelo, para a boca de combustível). Malhas sem corpo sólido (facho, vidro) ficam fora do alvo.
- `components/highlight_renderer.gd` + `.tscn` (`HighlightRenderer`, filho da câmera do jogador): enquanto o grupo `highlight_active` tem alguém, uma câmera auxiliar num `SubViewport` do tamanho do buffer 3D desenha só a camada `highlight_mask` (`components/highlight_mask.gdshader`: R cobertura, G distância à câmera) e um quad de tela cheia (`components/highlight_composite.gdshader`) alarga a silhueta e traça o contorno em volta dela, liso, de largura constante na tela e escondido atrás de outros objetos. Sem foco, a máscara não é desenhada. `@export`: `outline_color`, `outline_px` (3 px numa tela de 1080 de altura; escala com a altura do buffer) e `fill_color` (interior; alfa zero, o padrão, deixa só o contorno). O contorno mostra só a silhueta, sem as linhas internas da malha.
- `components/highlight_rules.gd` (`HighlightRules`): largura do traço em pixels, tamanho do buffer 3D (janela × resolução 3D) e as constantes da camada e do grupo.
- `ui/hud/hud.tscn` (`Hud`): `show_prompt(visible)` (a tecla de `interact` atual, do último dispositivo usado), `show_hold_progress(ratio, active)`; ligado pelo `Game`. A tecla tem um traço preto em volta: o `Prompt` fica num `CanvasGroup` (`PromptGroup`) com `ui/hud/prompt_stroke.gdshader`, que pinta o traço onde o texto está a até `prompt_stroke_px` pixels (3) e esmaece a borda de fora ao longo de `prompt_stroke_blur_px` (1). Os dois são `@export` do `Hud` e mudam ao vivo por `Hud.set_prompt_stroke` (aba Ajustes do painel de debug, `debug.md`), que também alarga a margem do `CanvasGroup` para o traço caber.

## Regras
- Modos: `PRESS` (toque) e `HOLD` (segurar até completar `hold_seconds`; soltar ou trocar de alvo zera).
- Depois de completar, só aceita outra interação ao soltar a tecla. Segurar E enquanto vira para outro objeto não dispara o novo.
- O raio colide com `world` e `barriers`: paredes bloqueiam a mira. Um `Interactable` que não pode ser usado agora não bloqueia: o raio segue até o próximo (ex.: o ponto de devolução do slot envolve o galão).
- Com `input_enabled` desligado (pausa, telas), nada fica em foco e a hotkey some.
- `hands_rule`: `ANY`, `FREE` ou `CARRYING` (só com o galão), conforme `InteractionRay.hands_busy`. Com o galão na mão, um alvo `FREE` continua em foco, mas a interação só solta o galão (`InteractionRay.drop_requested`); a seguinte o usa.
- `usable_check`: checagem opcional do dono, recebe o corpo de quem interage (ex.: alçapão só por cima).

- Foco: o contorno acende na mesma condição da hotkey (o alvo em foco, inclusive o de mãos livres com o galão na mão, que só pede para soltá-lo). `InteractionRay` chama `Interactable.set_focused` no alvo que sai e no que entra.

## Sinais
- `Interactable.interacted`, `hold_completed`, `focus_changed(focused)` → `OutlineHighlight`.
- `InteractionRay.focus_changed(focused)`, `hold_progress_changed(ratio, active)` → `Hud`.

## Testes
- `test/unit/hold_progress_test.gd`, `test/unit/highlight_rules_test.gd`.
- `test/scenes/hud_test.gd`: a tecla aparece e some, e o traço recebe a grossura e o desfoque pedidos (negativo vale 0), com margem que cabe os dois. O traço em si só se confere vendo.
- `test/scenes/interaction_test.gd`: soltar antes do fim zera; segurar até o fim completa; o contorno acende com o foco (cópia da malha na camada da máscara e nó no grupo `highlight_active`) e some quando o alvo deixa de poder ser usado. O traço em si só se confere jogando.
