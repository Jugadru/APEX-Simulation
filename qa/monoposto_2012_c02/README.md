# Monoposto 2012 C02 · homologação no jogo

Prévia do C02 na cena principal do APEX de 2012. O staging exige os SHA‑256 do manifesto, dos quatro GLBs, da pintura alternativa, do contrato histórico e do preset de importação. Os binários são locais e ignorados pelo Git.

```sh
./qa/monoposto_2012_c02/stage.sh /caminho/APEX-2012-C02
./qa/gt_rc3/verify.sh "$(command -v godot)" /caminho/evidencias c02
```

A prévia usa a opção `-- --monoposto-2012-c02-preview` no Godot 4.7.2. Na execução comum, a grade original continua ativa. Se os GLBs faltarem ou as duas prévias forem selecionadas juntas, o Track3D usa a grade padrão. Cada perfil de teste é isolado.

O adaptador mantém marcações do HUD, pose das rodas e mangas de eixo, troca visual de pneus e DRS em todos os LODs. Os braços de suspensão mantêm a geometria de repouso. A lógica esportiva continua no motor de 2012.

O runner compara hashes por tick em Silverstone, Monza, Spa e Singapura, verifica replay, GdUnit4, migração de save, estratégia, racecraft e pit stop e registra ambas as rotas gráficas do jogo. O teste de DRS envia uma cópia dos estados visuais de reta e box pela entrada de corrida do Track3D. O replay e a simulação permanecem isolados dessa injeção. A aprovação artística continua vinculada ao manifesto do C02.
