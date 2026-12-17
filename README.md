# 🏁 Racing Horizon

**Sunset Coast Tour** é um jogo arcade de corrida 3D desenvolvido em **Godot 4**. A identidade combina uma ilha costeira ao pôr do sol, carros esportivos estilizados, drift e nitro.

> **Status:** fundação jogável em evolução. Modelos externos GLB ainda são opcionais; o jogo utiliza veículos procedurais como fallback.

## O que já está implementado

### Corrida e cenário
- Circuito costeiro procedural com asfalto, zebras, guardrails e linha de largada.
- Mar, areia, vegetação tropical, prédios low-poly, placas de direção e cones.
- Câmera de perseguição com FOV dinâmico.
- Checkpoints, três voltas, cronômetro e recorde local.

### Veículos e pilotagem
- Suspensão independente por raycasts, ajuste de aderência, drift e nitro.
- Quatro perfis fictícios: Sport, Hyper, Track e Drift.
- Carroceria procedural com rodas, cubos, faróis, lanternas e retrovisores.
- Suporte para carregar modelos GLB pelo catálogo, mantendo o controlador e as colisões na Godot.
- Fumaça de pneu, marcas de derrapagem e chamas de nitro.
- Motor sintetizado em runtime, com camadas para turbo, pneus e troca de marcha.

### Interface
- Velocidade digital em km/h.
- Conta-giros e marcha estimada.
- Barra de nitro, volta, cronômetro e posição.
- Minimapa com jogador e adversários.
- Pontuação de drift, créditos e mensagens de corrida.

### Garagem e progressão
- Seleção de veículos e desbloqueio com créditos.
- Cinco pinturas selecionáveis.
- Melhorias de desempenho em cinco níveis.
- Progresso salvo localmente em `user://racing_horizon.cfg`.

### Modos
- Quick Race com três adversários controlados por IA.
- Time Trial sem adversários.
- Championship com três eventos e pontuação acumulada.
- Bônus de créditos baseado na posição e no drift.

## Como executar

1. Instale uma versão recente do [Godot 4](https://godotengine.org/download).
2. Clone este repositório.
3. Na Godot, importe `project.godot`.
4. Pressione **F6** para a cena atual ou **F5** para executar o projeto.

## Controles

| Ação | Teclado | Controle (layout Xbox) |
|---|---|---|
| Acelerar | W / ↑ | RT |
| Frear / ré | S / ↓ | LT |
| Virar | A, D / ←, → | Analógico esquerdo |
| Drift | Espaço | A |
| Nitro | Shift | B |
| Começar / avançar evento | Enter | — |
| Recuperar no checkpoint | C | — |
| Reiniciar corrida | R | — |
| Pausar / voltar | Esc | — |
| Veículo anterior / próximo | Q / E (garagem) | — |
| Trocar pintura | P (garagem) | — |
| Comprar upgrade | U (garagem) | — |
| Quick Race / Time Trial / Championship | 1 / 2 / 3 (garagem) | — |

## Estrutura

```text
project.godot
scenes/
  main.tscn
scripts/
  main.gd              # fluxo da corrida, garagem, progressão e modos
  car.gd               # física, visual, áudio e IA do veículo
  track_builder.gd     # ambiente, pista e elementos de cenário
  hud.gd               # HUD e minimapa
  vehicle_catalog.gd   # perfis e atributos dos carros
assets/
  vehicles/README.md   # instruções para importar os modelos
docs/
  ART_DIRECTION.md     # identidade visual
  ASSET_PIPELINE.md    # fluxo de modelos e texturas
  ASSET_CREDITS.md     # fontes, créditos e licenças
```

## Importar modelos 3D

Os modelos são carregados de `assets/vehicles/` pelos caminhos de `scripts/vehicle_catalog.gd`:

- `comet_gt.glb`
- `vortex_r.glb`
- `apex_s.glb`
- `driftline.glb`

Use glTF/GLB, orientação frontal local **-Z** e escala próxima de metros. Os modelos reais não estão incluídos nesta branch: enquanto não forem adicionados, o jogo cria carrocerias procedurais. Veja [docs/ASSET_PIPELINE.md](docs/ASSET_PIPELINE.md).

## Identidade e assets

A direção visual completa está em [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md). Fontes pesquisadas e licenças declaradas estão em [docs/ASSET_CREDITS.md](docs/ASSET_CREDITS.md). Os pacotes sugeridos são referências e ainda não estão empacotados no repositório.

## Próximos passos

- Importar e validar os modelos GLB de veículos.
- Integrar malhas de rodas dos modelos com os pivôs animados.
- Fazer playtest de física, checkpoints, colisões, IA e equilíbrio dos carros.
- Substituir efeitos de áudio sintetizados por gravações/samples licenciados, se desejado.
- Refinar menu, opções gráficas, acessibilidade e exportações Linux/Windows.

