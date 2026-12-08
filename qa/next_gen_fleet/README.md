# Prévia da frota Next-Gen homologada

O seletor é aplicado ao iniciar uma sessão do jogo. Cada opção usa um modelo visual para toda a grade e mantém o motor esportivo, os saves e o replay. A execução comum usa a grade histórica.

| Veículo | Argumento depois de `--` |
| --- | --- |
| GT RC3 | `--vehicle-preview=rc3` |
| Monoposto 2012 C02 | `--vehicle-preview=c02` |
| Monoposto moderno M01 | `--vehicle-preview=m01` |
| Endurance E04 | `--vehicle-preview=e04` |

As quatro opções anteriores continuam disponíveis. Seleções de veículos diferentes na mesma chamada e IDs desconhecidos retornam à grade histórica.

```sh
qa/next_gen_fleet/stage.sh /caminho/dos/pacotes-extraidos /caminho/asset-factory/next_gen/godot
godot --path . -- --vehicle-preview=e04
qa/next_gen_fleet/verify.sh /caminho/godot /novo/diretorio/de-evidencias
```

O staging verifica os quatro manifestos e os hashes dos GLBs, copia 16 níveis para diretórios locais ignorados em Git e aplica o perfil de importação homologado. O verificador exercita os quatro circuitos e as quatro seleções, os argumentos anteriores e os casos de conflito e ID desconhecido. As capturas usam a sessão 3D real do jogo.
