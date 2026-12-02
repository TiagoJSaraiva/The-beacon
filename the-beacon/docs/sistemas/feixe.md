# Feixe do farol e casa de máquinas

## Propósito
Luz giratória que protege os barcos no nevoeiro, e a máquina que a gira (GDD 1.2.7, 1.2.18; decisão 0017).

## Componentes
- `machine_house/machine_house.tscn` (`MachineHouse`, carcaça no térreo (centro) e câmara da lâmpada na cabine, regra `FailureState`): carcaça (modelo `machinery_device`), que zumbe com o farol operando; tubulação vertical até o telhado; câmara da lâmpada com portinha. Quebrada: luz vermelha, alarme e ponto de conserto (frente, mãos livres). A carcaça (`Housing`) está escalada 2,5× na cena (4 × 1,9 × 1,9 m de colisão); o ponto de conserto (`RepairPoint`) é filho dela e fica rente à face da frente, por fora da colisão, para acompanhar qualquer escala: dentro dela, o raio bateria na parede antes de chegar ao ponto. Lâmpada queimada: luz laranja na câmara e ponto de troca na portinha (mãos livres).
- A carcaça da casa de máquinas tem o mesmo telhado invisível do gerador de emergência (`SlipperyRoof`, `energia-e-combustivel.md`).
- `beam/lighthouse_lamp.tscn` (`LighthouseLamp`, regra `FailureState`): cabeça acima do telhado, na vertical da casa de máquinas. Gira com o farol operando; spot e facho só com o feixe aceso. O spot alcança 110 m, além da faixa de nevoeiro no mar (~70 m), e ilumina o nevoeiro volumétrico. O facho (`Shaft`) é um cone de 90 m com `beam/beam_shaft.gdshader`: somado à imagem, mais forte perto da lente e apagando até a ponta, com as bordas suaves, fundido com a geometria que o corta e apagado perto da câmera. As câmeras do mar ficam abaixo da cabeça (`exterior-e-cameras.md`): o facho cruza o céu da imagem.
- `beam/beam_control.tscn` (`BeamControl`): alavanca num poste na cabine, com luz indicadora. `toggle()` inverte a alavanca (o jogador pelo `SwitchPoint`, o painel de debug direto).
- `beam/beam_state.gd` (`BeamState`, no `Lighthouse`): junta alavanca, energia, lâmpada, casa de máquinas e nevoeiro.

## Regras
- **Operando** = alavanca ligada + energia + lâmpada inteira + casa de máquinas inteira. **Aceso** = operando + nevoeiro sem bloquear (`fog_blocking`, só no estágio `BEAM`; ver `nevoeiro.md`).
- Indicador da alavanca: verde = aceso; vermelho = ligada mas sem feixe; apagado = desligada.
- Lâmpada (evento `lamp_burnout`) e casa de máquinas (evento `machine_breakdown`) quebram ao acaso. Depois do conserto, cada uma só volta a quebrar passado o seu intervalo (`RepairConfig.lamp_burnout_cooldown_seconds`, `machine_breakdown_cooldown_seconds`).
- Troca da lâmpada: `lamp_replace_seconds` na portinha da câmara. Reposições infinitas. Conserto da casa de máquinas: `machine_repair_seconds`.
- Início de cada noite: alavanca desligada, lâmpada e casa de máquinas inteiras.

## Sinais
- `BeamControl.switched(on)`, `MachineHouse.broken_changed(broken)`, `MachineHouse.lamp_replaced`, `LighthouseLamp.burned_changed(burned)`, `Generator.power_changed` → `Lighthouse`, que recalcula o farol.
- `Lighthouse.beam_operational_changed(operational)` → `FogSystem`; `Lighthouse.beam_lit_changed(lit)` → `BoatDirector.set_beam_lit`; `FogSystem.stage_changed` → `Lighthouse.set_fog_stage`.

## Testes
- `test/unit/beam_state_test.gd`, `failure_state_test.gd`.
- `test/scenes/machine_house_test.gd`: quebrada, a casa de máquinas é alcançada pelo raio de interação real de frente para a carcaça; inteira, nada fica em foco.
