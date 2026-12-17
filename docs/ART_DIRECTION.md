# Racing Horizon — Art Direction

## Identidade

**Racing Horizon: Sunset Coast Tour** é um arcade de corrida 3D com clima de férias, velocidade e competição. A primeira região é uma ilha costeira no fim da tarde: mar azul profundo, pista de asfalto escuro, areia dourada, vegetação tropical e carros esportivos com pinturas saturadas.

A intenção é ter leitura visual imediata e personalidade própria, sem copiar logotipos, carros licenciados ou interface de uma franquia existente.

## Pilares visuais

1. **Coastal sunset:** horizonte quente, céu azul-marinho que transita para coral, mar turquesa e areia dourada.
2. **Arcade readability:** silhuetas limpas, cores fortes, placas de curva legíveis e contraste entre pista, zebra e área de escape.
3. **Stylized low-poly:** formas 3D simples, materiais limpos e detalhes concentrados nos elementos que comunicam velocidade.
4. **Motorsport energy:** guardrails, zebras, linha de largada, placas direcionais e partículas de drift.
5. **Digital cockpit:** painéis escuros translúcidos, tipografia clara e acentos ciano e âmbar.

## Paleta

| Token | Hex | Aplicação |
|---|---|---|
| Horizon Navy | `#172944` | céu, painéis e fundos |
| Asphalt | `#252B35` | pista |
| Ocean Teal | `#167A91` | mar |
| Sunset Coral | `#FF9C70` | horizonte e luz |
| Racing Orange | `#FF6B35` | carro principal e destaque |
| Nitro Cyan | `#29C7D8` | nitro, minimapa e indicadores |
| Trophy Gold | `#F3C76A` | resultados e classificação |
| Palm Green | `#3C8157` | ilha e vegetação |
| Sand | `#D6B77B` | praias e áreas costeiras |

## Direção de câmera e interface

- Câmera de perseguição em terceira pessoa, com FOV aumentando suavemente com a velocidade.
- HUD sempre legível em 1280×720: velocidade em destaque, RPM e nitro em barras, marcha e volta em texto, minimapa no canto superior direito.
- Evitar cobrir o centro da pista; mensagens de início e resultado ficam centralizadas e desaparecem durante a pilotagem.
- Efeitos de drift são contidos: fumaça baixa, marcas escuras no asfalto e sem partículas que escondam o carro.

## Linguagem de marca

- Nome de região: **Sunset Coast**.
- Evento/playlist: **Sunset Coast Tour**.
- Classes fictícias: Sport, Hyper, Track e Drift.
- Modelos fictícios: Comet GT, Vortex R, Apex S e Driftline.
- Vocabulário de UI: QUICK RACE, TIME TRIAL, CHAMPIONSHIP, POSITION, DRIFT SCORE, NITRO.

## Estado da implementação

A identidade acima está aplicada à pista procedural, aos materiais, ao céu, à iluminação, ao carro de fallback e ao HUD. Os quatro nomes de modelos já possuem caminhos configurados no catálogo; os arquivos GLB reais não são incluídos nesta mudança. O jogo utiliza a carroceria procedural até que os modelos sejam importados.
