# Candidatos visuais REBORNS

O ensaio importa os três GLBs locais pelo Godot e registra revisão, número de triângulos e nós que faltam para os adaptadores atuais. Os modelos continuam externos ao repositório, como no fluxo da frota Next-Gen.

| Candidato | Perfil de destino | Triângulos do candidato | LOD0 atual |
| --- | --- | ---: | ---: |
| Monoposto 2012 R07 | C02 | 65.057 | 15.724 |
| Endurance R05 REV7 | E04 | 914.223 | 13.160 |
| GT REV2 | RC3 | 417.437 | 14.496 |

```sh
godot --headless --path . --script qa/reborn_visual/importar.gd -- "/pasta/dos/projetos-APEX" /tmp/apex-reborn-receipt.json
```

Use a mesma versão do Godot fixada pela CI. O manifesto identifica os GLBs pelos SHA-256 e guarda os créditos das bases. O teste aceita a importação isolada de cada malha e aponta a incompatibilidade com a cena de corrida. Os candidatos precisam dos quatro LODs e da ligação de montagem e movimento de cada perfil. O Monoposto também precisa de um nó de DRS compatível. A promoção segue a validação em jogo e o FAST do commit de integração.
