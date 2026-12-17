# 🏎️ Racing Horizon

Jogo de corrida arcade 3D feito com **Godot 4**. O nome é provisório.

> **Status:** protótipo inicial, ainda em teste. Carro e pista usam formas simples.

## Funcionalidades

- Direção arcade com suspensão por raycasts
- Drift e nitro com recarga
- Circuito fechado com checkpoints e 3 voltas
- Câmera em terceira pessoa
- HUD com velocidade, marcha/RPM simulados, nitro, tempo e recorde local
- Pausa, reinício e tela de resultado

## Como executar

1. Instale a [Godot 4](https://godotengine.org/download).
2. Clone ou baixe este repositório.
3. Na Godot, clique em **Importar** e selecione o arquivo `project.godot`.
4. Pressione **F5**.

## Controles

| Ação | Teclado | Controle (layout Xbox) |
|---|---|---|
| Acelerar | W / ↑ | RT |
| Frear / ré | S / ↓ | LT |
| Virar | A, D / ←, → | Analógico esquerdo |
| Drift | Espaço | A |
| Nitro | Shift | B |
| Começar | Enter | — |
| Voltar ao checkpoint | C | — |
| Reiniciar | R | — |
| Pausar | Esc | — |

## Estrutura

```
project.godot
scenes/main.tscn          Cena principal
scripts/main.gd           Pista, corrida, câmera e HUD
scripts/car.gd            Física e controles do carro
docs/ASSET_CREDITS.md     Créditos e licenças dos assets
```

## Próximos passos

- [ ] Ajustar a física após os testes
- [ ] Importar modelos de carro e pista
- [ ] Adicionar áudio, fumaça e marcas de pneu
- [ ] Criar menu completo
- [ ] Separar carro, pista, corrida e HUD em cenas próprias
- [ ] Exportar builds para Windows e Linux

## Créditos

Os assets de terceiros devem ser registrados em [`docs/ASSET_CREDITS.md`](docs/ASSET_CREDITS.md), com autor, URL e licença.
