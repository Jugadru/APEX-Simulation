# Revisão em jogo do Monoposto moderno M01

A branch parte de `4d12b8d`, a última revisão local de QA que contém as prévias do GT RC3 e do Monoposto 2012 C02. A apresentação opcional mantém a grade e o estado esportivo originais na execução comum. O M01 usa o adaptador visual de DRS, rodas e pinturas do C02 com os seus próprios GLBs e pivôs.

```sh
qa/monoposto_moderno_m01/stage.sh /caminho/APEX-MODERNO-M01 /caminho/asset-factory/next_gen/godot
qa/gt_rc3/verify.sh /caminho/godot /novo/diretorio/de-evidencias m01
```

Para capturar o material UV2 em jogo, forneça o diretório de texturas como terceiro argumento de stage.sh e rode o verificador com `APEX_M01_PBR_REVIEW=1`. A câmera captura o carro em foco com o material original e com o atlas aplicado. O override é removido após as imagens. O modo de revisão utiliza uma base tangente derivada de UV2, enquanto o material original e as pinturas de todos os demais carros conservam seus UVs autorados. Os resultados esportivos são comparados nas duas modalidades.

As fontes e texturas ficam no arquivo experimental privado. Os GLBs, relatórios locais de testes e demais artefatos do Godot usados por esta branch são ignorados em Git.
