# GT RC3 · validação no jogo

Prévia da revisão RC3 no renderer 3D do jogo de 2012. O seletor usa quatro GLBs do pacote RC3, importados com os LODs automáticos desativados. O argumento de linha de comando habilita a prévia para toda a grade da sessão QA. O caminho normal continua instanciando os monopostos procedurais.

```sh
./qa/gt_rc3/stage.sh /caminho/APEX-GT-RC3
./qa/gt_rc3/verify.sh "$(command -v godot)" /caminho/evidencias
```

O staging confere o hash dos quatro GLBs, da pintura Ember e do preset. Os binários são locais, ignorados pelo Git. A validação precisa de Godot 4.7.2, Python 3, ripgrep e sessão gráfica. Usa perfis temporários dentro do diretório de evidências. A prévia pode ser iniciada manualmente após importar os assets, passando `-- --gt-rc3-preview` ao Godot em um perfil de QA.

O adaptador conserva escala, posição, foco, etiquetas e interface visual do Track3D. O raio do RC3 determina o giro, o esterço age no eixo dianteiro e o curso da suspensão é visual. A troca de pneus oculta as partes removíveis. O GT tem asa fixa. A simulação de 2012 continua processando suas próprias regras de DRS, KERS e categorias.

A matriz usa a cena principal, seed 660 e 24 carros, em Silverstone, Monza, Spa e Singapura. Compara hashes esportivos por tick com o caminho normal, verifica replays, mede os estados dos LODs e produz capturas na câmera 3D do jogo. A amostra de GPU usa o cockpit de gerenciamento com o jogo parado e uma câmera aproximada em Silverstone. A homologação artística requer aprovação da revisão exata registrada em rc3-assets.sha256.
