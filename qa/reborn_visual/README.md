# Candidatos visuais REBORNS

O ensaio importa os três GLBs locais pelo Godot e registra a revisão, o número de triângulos e os nós que faltam para os adaptadores anteriores. Os modelos seguem o fluxo local da frota Next-Gen.

| Candidato | Perfil de destino | Triângulos do candidato | LOD0 atual |
| --- | --- | ---: | ---: |
| Monoposto 2012 R07 | C02 | 65.057 | 15.724 |
| Endurance R05 REV7 | E04 | 914.223 | 13.160 |
| GT REV2 | RC3 | 417.437 | 14.496 |

```sh
godot --headless --path . --script qa/reborn_visual/importar.gd -- "/pasta/dos/projetos-APEX" /tmp/apex-reborn-receipt.json
```

## Prévia em corrida

O manifesto identifica as fontes por SHA-256 e guarda seus créditos. A preparação gera quatro níveis a partir de cada revisão, registra os totais de triângulos e aplica os pivôs em corrida. O Monoposto usa a aba da asa traseira e os pinos já presentes na malha da R07. A revisão conserva o acionador original em pose estática.

```sh
bash qa/reborn_visual/preparar.sh "/pasta/dos/projetos-APEX" /caminho/blender
godot --headless --path . --import
godot --path . -- --vehicle-preview=reborn-2012
```

As outras opções são `reborn-endurance` e `reborn-gt`. A preparação usa Blender 4.5.3 e o jogo usa a versão do Godot fixada pela CI. O relatório `geracao-lods.json` de cada carro fica ao lado de suas quatro cenas em `assets/next_gen_preview/`.

Use o verificador de corrida para testar a grade de 24 carros, os níveis de detalhe, o esterço, a troca de rodas e o replay. O modo `original` permite comparar a mesma simulação sem a prévia.

```sh
mkdir -p /tmp/apex-reborn/reports
godot --headless --path . --script qa/gt_rc3/in_game.gd -- \
    /tmp/apex-reborn GBR reborn-2012 --vehicle-preview=reborn-2012
```

A aprovação para a grade padrão depende do orçamento de renderização, da revisão visual dos níveis gerados, da verificação em pista e do FAST do commit de integração.
