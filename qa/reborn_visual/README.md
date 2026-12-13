# Frota REBORN

O ensaio importa os três GLBs locais pelo Godot e registra a revisão, o número de triângulos e os nós que faltam para os adaptadores anteriores. Os modelos seguem o fluxo local da frota Next-Gen.

| Candidato | Perfil de destino | Triângulos do candidato | LOD0 atual |
| --- | --- | ---: | ---: |
| Monoposto 2012 R07 | C02 | 65.057 | 15.724 |
| Endurance R05 REV7 | E04 | 914.223 | 13.160 |
| GT REV2 | RC3 | 417.437 | 14.496 |

```sh
godot --headless --path . --script qa/reborn_visual/importar.gd -- "/pasta/dos/projetos-APEX" /tmp/apex-reborn-receipt.json
```

## Instalação e seleção em corrida

Extraia o pacote da frota na raiz do checkout do APEX para instalar os modelos em `assets/next_gen_preview/`. O manifesto identifica as fontes por SHA-256 e guarda seus créditos. O Monoposto usa a aba, a alavanca e o acionador já presentes na R07. Os apoios do acionador ficam fixos enquanto a junta central acompanha a aba.

```sh
godot --headless --path . --import
godot --path . -- --vehicle=monoposto-2012
```

Os outros modelos usam `--vehicle=endurance` e `--vehicle=gt`. A seleção vale para a grade visual da sessão. Cada carro tem quatro LODs e um relatório de geração ao lado das cenas.

Para reproduzir o pacote a partir dos três arquivos registrados no manifesto, use Blender 4.5.3 e a versão do Godot fixada pela CI.

```sh
bash qa/reborn_visual/preparar.sh "/pasta/dos/projetos-APEX" /caminho/blender
python3 qa/reborn_visual/pacote.py /tmp/APEX-REBORN-R07-REV7-REV2.zip
```

Use o verificador de corrida para testar a grade de 24 carros, os níveis de detalhe, o esterço, a troca de rodas e o replay. O modo `original` permite comparar a mesma simulação sem a prévia.

```sh
mkdir -p /tmp/apex-reborn/reports
godot --headless --path . --script qa/gt_rc3/in_game.gd -- \
    /tmp/apex-reborn GBR reborn-2012 --vehicle=monoposto-2012
```
