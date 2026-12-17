# Asset Pipeline

## Formatos recomendados

Use **glTF 2.0 / GLB** para modelos 3D. O formato preserva malhas, materiais e hierarquia e é suportado pelo importador 3D da Godot. Prefira GLB para cada carro completo, com texturas embutidas.

## Estrutura esperada

```text
assets/
  vehicles/
    comet_gt.glb
    vortex_r.glb
    apex_s.glb
    driftline.glb
  textures/
  audio/
```

Os quatro caminhos são definidos em `scripts/vehicle_catalog.gd`. O controlador `scripts/car.gd` instancia o GLB quando o recurso está presente e mantém a carroceria procedural como fallback quando ele está ausente.

## Regras para os modelos de carro

- Orientação frontal: eixo local **-Z**, compatível com o controlador atual.
- Escala aproximada: carroceria com 1,8–2,1 m de largura e 3,6–4,3 m de comprimento.
- Origem do modelo próxima ao centro do chassi, sem deslocamento arbitrário na raiz.
- Exportar rodas e carroceria como objetos separados na hierarquia, mesmo que o modelo seja instanciado como uma cena única.
- Se o modelo já incluir rodas, não duplicar rodas no arquivo GLB; desative/remova as rodas procedurais na próxima etapa de integração.
- Manter malhas de colisão fora do modelo visual. A colisão e a suspensão continuam sob responsabilidade do controlador Godot.
- Aplicar transforms e verificar materiais/texturas no importador antes de ajustar `model_scale` no catálogo.

## Pacotes pesquisados

- **Kenney Car Kit:** modelos de veículos em licença CC0. Página: https://kenney.nl/assets/car-kit
- **Kenney Racing Kit:** elementos de pista e corrida em licença CC0. Página: https://kenney.nl/assets/racing-kit
- **Poly Haven:** texturas PBR CC0, incluindo asfalto. Página: https://polyhaven.com/a/asphalt_floor
- **Kenney UI Audio:** sons de interface CC0. Página: https://kenney.nl/assets/interface-sounds

Verifique a licença e o conteúdo do arquivo baixado antes de adicionar qualquer recurso ao repositório. Registre cada arquivo efetivamente usado em `docs/ASSET_CREDITS.md`. Os pacotes acima são referências/recomendações e **não estão distribuídos junto com o projeto nesta branch**.

## Próxima integração de assets

1. Baixar os modelos escolhidos e conferir a licença do pacote.
2. Colocar os quatro GLBs em `assets/vehicles/` com os nomes do catálogo ou atualizar os caminhos.
3. Abrir o projeto na Godot e verificar escala, orientação -Z e materiais.
4. Integrar as rodas do modelo com os pivôs animados do controlador.
5. Fazer uma volta completa, incluindo colisões com guardrails, drift e nitro.
6. Adicionar o autor, a URL, a licença e as alterações em `docs/ASSET_CREDITS.md`.
