# Changelog — APEX Motorsport Manager Core 2

## Experimental — 047 NVIDIA-SMI phase telemetry (not released)

- Read-only phase-bounded external GPU queries, raw evidence and conservative clock guards, exact physical replay trace contract. No production changes; CI and physical validation pending.

## Experimental — 047 fixed-tick replay renderer separation (not released)

- Shared stock setup, detached presentation trace and isolated renderer playback with frozen sporting state. Headless coverage and explicit physical entry point. No default gameplay changes; CI/physical pending.

## Experimental — 047 MangoHud sampled telemetry (not released)

- Optional operator-only external CSV capture, isolated configuration and raw SHA256, package-bound, separate overlay-enabled cohort. No runtime gameplay changes; CI and physical APEX validation pending.

## Unreleased — Staff Architecture Bridge 0.3 Professional Identity (candidate)

- Identidade persistente de instâncias legadas, registro no Garage existente, projeção somente leitura e retenção após rescisão/expiração. Sem novos efeitos, transferências ou avaliação histórica. [Contrato](docs/APEX_STAFF_IDENTITY_03.md).

## Experimental — 047 adaptive cache retention (not released)

- Default-off segmented LRU for compact tables only: eight contexts unchanged, at most four protected by repeated use, demotion by recency and eviction from probation. No timing-dependent decisions, new sporting state, arithmetic or search changes. Evict before allocating a new table. Native tests cover stable, scan-pressure and phase-change traces, exact plan bytes, bounded metadata, rollback and an additional adaptive-enabled dry Monza 640-tick parity run. Prior PR #226 CI 47524710855 PASS (223 checks): compact median 95817 vs 131657 us, numeric payload 214272 bytes, dry Monza 640 pairs of hashes equal and 11462 -> 6248 new states. No eviction in that prior race fixture, so retention is a pressure experiment, not an established real-race gain. Physical and full-distance gates pending.

## Experimental — 047 compact strategy state (not released)

- Separate default-off compact cross-lap memo with binary64 costs and int32 successor slots, preserving full search, exact arithmetic and epsilon/iteration order. Reconstruct only winning sequence; old dictionary recurrence remains reference/fallback. Eight contexts, 128 laps, theoretical dense payload ceiling 594432 bytes excluding all other overhead and caches. Same 23-plan, three-pair exact output and state-count comparison; LRU, mutation, oversized fallback and rollback tests; same-host dry Monza 640-tick A/B with four replay seeks. Candidate native validation and physical/full-distance gates pending. Prior PR #225 FAST 47522314007 PASS (160 checks), median 266856 to 117289 us and 9543 to 4041 states on paired instrumented headless fixture; no FPS claim.

## Experimental — 047 cross-lap dynamic programming (not released)

- Default-off separate exact suffix memo: same finish lap, ordered compounds, fresh-tyre cost parameters, regulatory mask and pit loss. Reuse original recurrence using absolute lap coordinates; first stint, arithmetic, tie order and output schema unchanged. Bounded to 8 contexts and 128 race laps, legacy fallback otherwise. Three alternating pairs of 23 plan queries compare exact serialized plans, state counts, input independence, eviction and rollback. Native test and physical full-race parity pending; no FPS claim. Prefix-only prior CI 47519282353 PASS, single 12-plan observation 110790/110471 us (no demonstrated material gain).

## Experimental — 047 exact tyre prefix cache (not released)

- Opt-in only, default false. Reuse zero-wear tyre cost prefixes for exactly identical delta, cliff and wear rate; longer prefixes serve shorter horizons without changing numeric operations. Current wear, suffix search, tie breaks, memo policy, sporting revision and replay formats unchanged. Maximum 64 curves of 129 numeric entries; detached returns, non-finite/oversize fallback and explicit clear. Existing FAST test extends exact prefix/plan, invalidation, eviction, isolation and rollback checks; single-pass timings diagnostic only. Native validation and physical benchmark pending.

## Experimental — 047 strategy cost attribution (not released)

- Diagnostic only: subdivide existing inclusive strategy scope into forecast, director and refinement; dry stint optimizer reports prefix preparation, exact memo lookup, search, total optimizer cost and memo hit/miss/eviction/new-state counters when existing Perf is enabled. No per-recursion instrumentation, cache key or policy changes, no sporting changes or additional state. Existing performance regression checks byte-exact cold/warm/profiler-off plans, unchanged inputs and actual memo counters. Native validation pending; profiler remains disabled by default.

## Experimental — 047 audit-preserving seek prefix (not released)

- Optional lazy viewer-only prefix cache, restricted to revision 047 and enabled Racecraft Audit. A successful long seek from a permanent reset origin may retain its intermediate checkpoint plus complete audit snapshot at origin+300. Reuse only when the normal algorithm would restore that same permanent origin, never replacing normal hot or current state paths. Maximum two entries / 4 MiB serialized payload including audit; verified SHA on lookup, cleared on source transition. No eager warmup, no changes to archive, recorder, normal retention, physics or hashes. Initial seek can incur encoding cost; repeat workload and native audit equivalence require validation. Default-off rollback. Tests compare full state, audit snapshot, normal hot cache, archive and actual cache hit on a synthetic retention gap using the existing wet replay fixture.

## Experimental — 047 export segment decode reuse (not released)

- Optional operation-local cache of verified segment raw bytes during replay export only; maximum 8 MiB raw plus compressed payload and 128 entries. Cache hit requires identical compressed bytes and raw size, all checkpoint bounds remain enforced, fresh typed rows are decoded for every reference. Zero/exhausted budget falls back to normal verification. Default-off; no archive format, seek, physics or retention changes. Native tests pending; rollback by leaving the flag false.

## Experimental — 047 hot seek encoding (not released)

- Opt-in per playback controller: synchronous borrowed checkpoint encoding for the hot seek cache only. Existing cache budgets, audit, archive, sporting rules and default path unchanged. Tests exercise exact compressed state, eviction, reuse, and legacy/canonical replay compatibility. Native validation pending; rollback by leaving the flag false.

## v0.7.4 — desenvolvimento experimental (não publicada)

- 048 Side-by-Side Dynamics integrada pela PR #207 (`9869ca5`), FAST pós-merge 46273343071 PASS; 047 continua oficial. 049 Switchback permanece na PR #208, pendente de homologação. [Contrato](docs/APEX_074_SIDE_BY_SIDE.md).

## v0.7.3.1 — Braking Intelligence (047 oficial)

- Promoção pela PR #206, merge `9c7df064788960b56684433f74624feaebb618d2`, FAST pós-merge 46202405024 PASS; matriz específica 27/27 no candidato. Identificação do projeto e documentação sincronizadas com a revisão oficial; sem mudança de física, diretório de saves ou schema. Não implica exportação binária. [Contrato](docs/APEX_0731_BRAKING_INTELLIGENCE.md).

## v0.7.3 — Overtaking Preparation (046 oficial, sucedida por 047)

- Promoção PR #203, merge `c6c58c4b77721c078d63a2d40b9ca7064f44c7db`, FAST pós-merge 46170161143 PASS; preparação de ataque integrada à física 041, sem ativar 042–045. [Contrato](docs/APEX_073_OVERTAKING_PREPARATION.md).

## Unreleased — v0.7.2.4 Native Batch Optimization Experimental

- Scratch-only two-barrier coast/powered phase batches; original physics and solver authority preserved. Three-arm A/B/C comparison with exact sporting traces, counters and prior 0723 coverage. No runtime activation or claim before CI. [Scope](docs/APEX_0724_NATIVE_BATCH_EXPERIMENTAL.md).

## Unreleased — v0.7.2.3 Native Core Benchmark (bounded candidate)

- Reuse 0722 native workflow; measure original GDScript, scalar bridge, batches 1/24/48/240 and standalone C++, plus exact-source disposable 045/legacy race A/B with per-tick hashes/RNG/events. No activation, no performance claim before measurements. [Protocol and scope](docs/APEX_0723_NATIVE_CORE_BENCHMARK.md).

## Unreleased — v0.7.2.2 GDExtension Experimental (isolated)

- C++ phase prototype, scalar/batch API, isolated build and original GDScript oracle; targeted hosted Linux/Windows checks and fallback without binary. No sporting/runtime activation, benchmark gain or release. Candidate tests pending; local preflight BLOCKED. [Contract](docs/APEX_0722_GDEXTENSION_EXPERIMENTAL.md).

## Unreleased — v0.7.2.1 Native Core Research (documental)

- Auditoria estática de 045, contrato de fase pura, dependência candidata godot-cpp fixada, protocolo de equivalência e benchmark. Sem alterações de runtime, C++ ou CI. FAST da candidata pendente; preflight local BLOCKED, perfil 045 e compilação NOT_RUN. [Pesquisa e contrato](docs/APEX_0721_NATIVE_CORE_RESEARCH.md).

## Unreleased — v0.7.2 Vehicle Dynamics Integration (045 experimental)

- Contrato único de proposta, movimento autorizado e contabilidade de energia: envelope compartilhado 044, motor/câmbio/KERS, freios, pneus, massa, arrasto em tração/corte/frenagem, estratégia e trajetória. Trabalho estimado limitado por oferta, distância efetiva e demanda; combustível e KERS mantêm seus proprietários. Sem novo RNG ou mudança das revisões anteriores. FAST pendente. [Contrato](docs/APEX_072_VEHICLE_DYNAMICS.md).

## Unreleased — v0.7.1 Tyre Grip & Load Transfer

- Revisão experimental 044 acrescenta quatro cargas normais, transferência longitudinal/lateral, sensibilidade à carga, limite combinado de aderência, cap lateral em curvas e preview, influência de temperatura/desgaste/clima e downforce aproximado do wake/DRS. A física anterior, boxes, RNG e solver continuam proprietários dos respectivos sistemas. FAST pendente. [Contrato](docs/APEX_071_TYRE_GRIP.md).

## v0.7.0.1 — Fuel Consumption & Mass Dynamics (043 experimental)

- PR #175 integrada em 1aabd4e2f5139487c05ec1f8332182d939e91786; FAST 45916527432 PASS (59 testes, 64.045 checks de combustível, BOX V21 042 real). Massa e combustível em kg, trabalho estimado em kJ, DNF, ritmo, preservação de 042 e anteriores. Sem ativação como padrão ou release de binários. [Contrato](docs/APEX_0701_FUEL_MASS.md).

## v0.7.0 — Gearbox, Torque & Power Delivery (042 experimental)

- PR #174 integrada em 381b2a7ed3e082f05367ff56fd5c629206f51074; FAST 45913526730 PASS (57 testes, 83.441 checks de transmissão). V8, sete marchas, torque, KERS, DRS e arrasto. 041 permanece padrão. [Contrato](docs/APEX_070_POWERTRAIN.md).

## Unreleased — v0.6.9 Braking & Acceleration Physics 1.0

- Revisão esportiva 041: integração longitudinal de velocidade e distância em SI, com aceleração/frenagem finitas, carga local de curva e preview, aderência condicionada a clima/pneus/desgaste. Movimento submetido ao solver existente; largada, pit-lane, estratégia e RNG preservados.
- Replays 040 e anteriores conservam seu contrato; novos dados de velocidade apenas por carro em 041, sem schema novo. Testes de oráculos físicos, 24 carros em seco e chuva, reprodução/seek 040/041, gravação ON/OFF e BOX V21. Coeficientes experimentais; FAST pendente. [Contrato técnico](docs/APEX_069_LONGITUDINAL_PHYSICS.md).

## v0.6.8 — Race Randomness & Simulation Integrity 1.0

- Centraliza os contratos legados de amostragem de erros e seed meteorológica, preservando operações, canais, resultados e RNG sequencial. API de eventos futuros por seed/ator/tick/domínio/canal, sem estado e com todos os 64 bits da seed. Não ativada para novas falhas nesta versão.
- Seeds automáticas geradas na preparação de nova temporada ou GP avulso, com edição manual e botão de regeneração; presets e seeds de campeonato/replay preservados. Entropia apenas na preparação, nunca no tick esportivo.
- Testes diferenciais de fórmulas antigas, isolamento de consultas, sequência de boxes, restauração e replays seco/chuva; reprodução de erro natural via checkpoint e teste real do menu. Corrige teste histórico de identidade para aceitar a numeração curta sem retirar validação de nome/descrição. Sem mudança de revisão esportiva, schema ou probabilidades existentes. FAST [45905916295](https://github.com/Jugadru/APEX-Simulation/actions/runs/45905916295) PASS no SHA 0ad6fc9c1b1c6cfdd19332cd68404b2b0f88860a (40 testes, 3344/3344 checks), Driver Error 45905916460 e Race Engineer 45905916364 PASS. PR #169 integrada em 8e9046a0e2ab38af53e4898782e3458d8ae1149d. Sem FULL, exportação ou benchmark nativo.

## v0.6.7 — Living Factory: reserva de destino

- Complemento #170: ordens bloqueadas sem consumo de trabalho, razão visível e reembolso preservado. FAST 45904821800 PASS (36 verificações), merge f3b9406a4d9d01aaf1649bf5a9851dd726a068c8.

- Auditoria da fábrica existente: inventário individual, oficina calendarizada, P&D ainda compartilhado por categoria. Corrige reserva de destino de substituição mesmo em slot vazio; instalações manuais respeitam a reserva e substituições antigas com destino alterado não deslocam outra peça silenciosamente.
- Sem novo schema, peças fabricadas artificialmente, alteração esportiva ou alteração dos saves de corrida. FAST [45896250747](https://github.com/Jugadru/APEX-Simulation/actions/runs/45896250747) PASS no candidato d7a85d7972345f18fdd2ac7b425a12b524c01103; 28 testes selecionados, 23/23 verificações de fábrica, oficina, inventário, replay e migração de saves PASS. PR #166 integrada em 2abe40cfdd86f161ef2dbe64fb2f12f8fd6f7822. Sem FULL ou benchmark nativo desta versão.
- Por decisão do responsável, a correção antes identificada como 9.24 provisória e 9.23.1 no roadmap passa a ser v0.6.7. Próxima versão v0.6.8 (antiga 9.24 Race Randomness). Nenhuma funcionalidade renumerada retroativamente; identificadores de fixtures e revisões internas preservados. [Roadmap 3.0](docs/APEX_ROADMAP_UNIFICADO_3_0.md).

## 9.23 — Endurance Laboratory 1.0 (bounded FAST)

- Reutiliza FAST e os contratos existentes de replay/telemetria: fixture LAB sintética de 320 ticks, saturação do rádio e cache de busca, checkpoint comprimido, fork, recuperação do arquivo principal com temporário interrompido e rejeição de checksum inválido.
- Relata amostras de memória, contagens, percentis reais por tick e throughput headless informativo; não limita telemetria histórica nem altera runtime, RNG, revisão ou saves.
- FAST PASS no SHA c8bcd35ac2cd20b6fdadf917cbda60cfff2a3edd ([45891658057](https://github.com/Jugadru/APEX-Simulation/actions/runs/45891658057)): 1.322/1.322, 320 ticks, 160 anotações retidas, replay e migração de saves PASS. PR #164 integrada em 841cf72b3aa6efb882b3c086706b60c4d5634f45; FAST pós-merge [45892271212](https://github.com/Jugadru/APEX-Simulation/actions/runs/45892271212) PASS. FULL e benchmark nativo agora autorizados, ainda NOT_RUN nesta evidência. Sem comprovação de 32x sustentados no hardware real.

## 9.23 Advanced Architecture (revision capability policy)

- Centraliza as 18 regras de compatibilidade esportiva 023–040 em módulo puro, com máscara derivada de identificadores exatos; revisões desconhecidas não habilitam regras novas.
- Mantém exceção de largada 024/025, flags individuais e aliases públicos do motor; preserva a cadeia de dependências e o caso de sessão não anexada.
- Teste diferencial contra as listas literais pré-refatoração, revisões inválidas, flags e hash; FAST PASS (45889067854, 606 checks); hosted replay PASS 5/5 (45889072674), seis workflows esportivos PASS. PR #163 integrada em 5e71ad8620d23f869cd189355c0c8f9466d42ab0. Sem mudança esportiva, cache persistente, threads ou C++.


## 9.23 Spatial Context Cache (local lane geometry)

- Prepara uma vez por chamada de RaceSpace.plan a largura-base e os setores ordenados em Float64; reutiliza as referências somente de leitura do perfil para as cinco amostras de largura por carro.
- Preserva a função direta lane_limit como referência, intervalos semiabertos, wrap, ordem e precisão; não compartilha progresso resolvido, pares, decisões nem cache entre ticks.
- Regressão diferencial exata nos 20 circuitos, perfil ausente, setores sobrepostos, limites e offsets, mais testes esportivos existentes. FAST PASS no SHA 64c477fbd4fc4edb845f6d9a9986a29e5913ca29 (45887386446), 90.670 comparações exatas nos 20 circuitos e um sintético, Simulation Lab PASS (45887389075), seis workflows esportivos PASS. PR #162 integrada em df376c718472d7323da560fcf4935ecaf62900b3. Sem alegação de ganho de FPS ou retomada da REV2 inconclusiva.


## 9.23 Race Performance Engine 2.0 (same-tick setup reuse)

- Compartilha a avaliação de acerto de asa/freio/suspensão entre o cálculo de ritmo e o modelo de erros do piloto, com a mesma entrada congelada do carro e clima do tick.
- Sem cache entre carros/ticks, sem novos campos esportivos, sem alteração de fórmula, RNG, passo fixo ou revisão 040. APIs independentes conservam avaliação própria.
- Contador opcional no profiler para avaliações redundantes evitadas em curva; regressão compara bytes exatos nos caminhos direto e compartilhado, clima/acertos válidos e inválidos/fases. FAST PASS no SHA 93dd094efd3dd64b8f940e94e7aad5d4d81cdfb4 (45885487059), 15 comparações de ritmo e 60 de fases, seis workflows esportivos PASS, Simulation Lab PASS (45885489574). PR #161 integrada em 6cbf2a250cff207b18a760c893cdd7fd3dd2a1eb. Redução de chamadas não é ganho medido de FPS.


## 9.23 Race Behaviour Polish (diagnostic increment)

- Distingue sinais de ultrapassagem emitidos pelo rádio/eventos do incremento real de combat_passes no motor, sem modificar os contadores antigos.
- Mede segmentos consecutivos de bloqueio observados, por piloto, duração máxima em ticks e lacunas; não estima tempo perdido nem impõe uma regra de ultrapassagem.
- Mantém relatório separado, exportado no JSON de qualidade F8 sob demanda; preserva os diagnósticos em hot seek. Sem alterações esportivas, revisão 040 e saves/replays preservados.
- Testes de injeção, observação, cobertura, identidade de hashes e paridade de replay; cenário hospedado curto Monza seco/Silverstone chuva. FAST PASS no SHA 68cc6cb7a5e52fc7e438eea36fef0c06f17df89f (45883905530), 232/232 Quality, 27/27 F8, Simulation Lab PASS (45883909083), seis workflows esportivos adicionais PASS. PR #160 integrada em 4c315c8ce70c641f55702c6b2edaa6d980c83502. Nenhuma correção de física alegada.

## 9.23 Smart Graphics (runtime profiles)

- Perfis gráficos 3D no Controle da Corrida: Padrão, GTX 1650 e Econômico. Padrão e GTX preservam as configurações anteriores, inclusive APEX_GRAPHICS_PROFILE=gtx1650; Econômico reduz MSAA/TAA e alcance de sombras, sem SSAO.
- Perfil escolhido manualmente, válido durante a execução do jogo; não troca câmera, modo 2D/3D ou geometria, não reconstrói modelos e não modifica física. TAA somente Forward+; SSAO depende do renderizador.
- Regressão direcionada FAST na cena real, configurações e retorno ao padrão, seleção na HUD, alternância 2D/3D, hash esportivo e capturas Xvfb. FAST PASS 66/66 no SHA bed0659d90c03f711b4f6545d43e1667b2e5402a (45882028944), 24 modelos no tick zero; Graphics Lab PASS (45882029558), Race Engineer PASS. PR #159 integrada em b6a09c9ae68690da6ad3f8b22b1e65d687221f98. Sem ganho de FPS comprovado, teste nativo ou revisão visual humana.

## 9.23 Radio Polish (local speech queue)

- Limpa mensagens vencidas por relógio real e tempo esportivo antes de admitir/consumir fala; fila de oito preservada, prioridades maiores podem substituir a pior mensagem e empates mantêm a ordem anterior.
- Em 10x+ elimina mensagens comuns pendentes e interrompe fala não urgente; idioma indisponível não interrompe mensagens válidas. Seleção estável por ID de voz, normalização de locale e tentativa explícita após indisponibilidade.
- Reconstrução do histórico ao entrar, buscar ou sair do replay permanece textual, sem reproduzir mensagens arquivadas; falas futuras e consultas continuam usando a infraestrutura da 9.22.
- Teste direcionado com backend de fala controlado, sem fingir reprodução sonora. A escuta real, efeitos de rádio e sincronização fonética permanecem não verificados. FAST PASS (22/22) no SHA 3c9b09bc6626b2e8d86847cbba5f31c7ba6b8b1f, run 45880337210; Race Engineer 13/13, run 45880337108; PR #158 integrada em 23bec7d48a25aa56a553f7fd4845658e84695f70.

## 9.23 HUD Optimization (demand-driven proximity)

- Calcula a proximidade física O(N²) somente quando DIST. PISTA está selecionado; limpa o resultado ao sair do indicador, recalcula imediatamente na seleção e conserva textos/tooltips originais.
- Reutiliza a classificação já obtida no mesmo ciclo do apresentador, evitando uma ordenação redundante; callbacks independentes mantêm consulta própria. Nenhum cache esportivo ou alteração de frequência da HUD.
- Regressão ampliada no teste existente de Race Gaps: sete métricas sem projeção em 1/16/32x, paridade dos 24 textos e tooltips, seleção pausada, limpeza e hash esportivo. FAST PASS no SHA 55ba69441db20737e239c14f93eda1c450d068ca (run 45879382566), 105/105 Race Gaps, 13/13 jobs Race Engineer (45879382552); PR #157 integrada em bce1fe830e3a3d66a014012a53d705718ee82200. Redução de trabalho demonstrável por contagem, não ganho de FPS medido.

## 9.23 Race Quality Center (F8)

- Evolui o painel F8 original com abas Desempenho e Integridade esportiva; mantém controles e exportação CPU compatíveis.
- Mostra contadores, amostras, cobertura, lacunas e contexto do observador existente; distingue sem sessão, sem observações, desativado e cobertura parcial. Não inventa notas ou interpreta zero como certificação.
- Exibe velocidade solicitada e última medição válida, demanda acumulada e limite do backlog; invalida amostra na mudança de velocidade ou sessão. Não apresenta aceleração ativa quando pausado/finalizado.
- Exportação JSON de qualidade separada da original; atualização limitada à aba visível, sem novo observador por frame.
- Fixture gráfica direcionada no FAST existente: 26/26 PASS em Xvfb no SHA 3c3ee9a8cd1c09f25311c0abc433a332278bc658 (run 45878241985), incluindo duas capturas. PR #156 integrada em 626f8906965d5e78cbcb0e0d4ccf15e6c4a99667. Sem alegação de GPU nativa ou ganho de FPS.

## 9.23 Race Quality Analyzer (integrity observations)

- Evolui o RacecraftAudit existente com observações limitadas: identidade/classificação, tamanho do grid, estado numérico não finito, desgaste fora de faixa, tempos de pit/gaps negativos e recuo em pista entre ticks consecutivos.
- Registro de até 64 ocorrências recentes, contadores completos, seed/circuito, cobertura e ticks não observados. Sem nota artificial, reparo automático, mudanças esportivas ou alteração do formato de replay.
- Preserva dados diagnósticos em hot seek RAM e reinicia a cobertura após checkpoint; exclui pit e carros finalizados da comparação de recuo.
- Novo teste direcionado FAST: 214/214 PASS no candidato 4ee2045bb30f007c839e6470e2c9558fb27dda6d (run 45874861005); /lab simulation PASS (45874864587). PR #155 integrada em 3a767267c24305e1c6f9df5c3a4b48a0c4c84270.

## 9.23 Adaptive Scheduler (speed transitions)

- Ao reduzir explicitamente a velocidade interativa, descarta apenas a demanda de tempo de parede ainda não simulada em ticks inteiros; preserva a fase fracionária, o tick esportivo, comandos, RNG e hashes.
- Não altera orçamento de 12 ms, backlog 6/8/12, limite de 16 ticks por quadro, reprodução de arquivos, nem o contrato de advance() sem orçamento. Aumentar/reselecionar velocidade não altera o backlog; pausa continua sem avanço.
- Regressão no replay existente: transição real pelo controlador, saturação determinística, mudança pausada, paridade do próximo tick, preservação de comandos e fronteira de passo.
- Revisão esportiva 040 e versão registrada 9.22 mantidas enquanto a 9.23 está em desenvolvimento. FAST + APEX Test Lab e /lab replay PASS no candidato f5ecc0cd4e5da98b45f580f8dd5d42cf53d61e9d; PR #154 integrada em 6fe26c6557f47568f8998dc663467bf6ad8b4749. Não constitui ganho de throughput ou nova release.

## Unreleased — Performance Recovery 3.3 (Race Space Leader Resolution)

- Reutiliza limites laterais e longitudinais dos líderes já resolvidos, em cache Float64 local à chamada, mantendo a ordem original de inserção e as desigualdades estritas dos corredores.
- Preserva a propagação de restrições entre seguidores, o limite mínimo de posição inicial, os estados esportivos e a resolução física iterativa posterior.
- Acrescenta testes diferenciais em 96 grids determinísticos, incluindo empates, carros separados por volta, limites laterais, cadeia de três carros, vazio e carro isolado.
- Revisão esportiva 040, saves/replays e otimizações anteriores preservados por escopo. FAST e Lab A/B pendentes; nenhum ganho medido nesta etapa.

## Unreleased — Performance Recovery 3.2 (Race Space Physical Finalization)

- Cache local de posições iniciais, faixas, limites de corredores, elegibilidade passiva e referências de estados durante a resolução longitudinal iterativa.
- Mantém a ordem dos pares, posições resolvidas vivas, limites de iterações, critérios de prioridade, tolerâncias e aritmética de separação; nenhuma alteração na física pretendida.
- Teste diferencial com o solver anterior em 96 grids determinísticos e casos explícitos de propagação entre iterações, vazio e carro isolado.
- Preserva revisão esportiva 040, formatos de save/replay e otimizações 1.0, 2.0 e 3.1. FAST e Lab A/B pendentes; nenhum ganho medido nesta etapa.

## Unreleased — Performance Recovery 3.1 (Race Space Tactical Optimization)

- Compartilha a observação congelada de separações circulares entre following e racecraft independente, evitando repetir a mesma busca de adversários quando ambos estão ativos.
- Preserva critérios distintos de prioridade, tolerância, desempate, ordem dos candidatos de vácuo, limites e percurso legado sem racecraft independente.
- Acrescenta testes diferenciais das duas buscas originais, incluindo fronteira da volta, posições iguais, distância limite e grids determinísticos.
- Revisão esportiva 040, saves/replays, Traffic Pack e Pass Completion preservados. FAST e A/B pendentes; nenhum ganho medido ou release publicada.

## Unreleased — Performance Recovery 2.0 (Pass Completion)

- Cache dos estados escalares de cada carro por chamada; elimina o mapa live não utilizado e evita avaliar a distância atual de pares que não podem iniciar confirmação nem possuem confirmação pendente.
- Preserva ordem original, regras de cruzamento, largura, folga, tempo de confirmação, cancelamento, exclusão por boxes/abandono e revisão esportiva 040.
- Teste diferencial contra a implementação anterior: 120 grids determinísticos, estados completos, contagens, continuação e imutabilidade da entrada histórica.
- FAST e comparação A/B no Development Lab pendentes; nenhuma melhoria medida ou release publicada até a homologação.

## Unreleased — Performance Recovery 1.0 (Traffic Pack)

- Preserva revisão esportiva 040, formatos de save/replay e regras do Traffic Pack.
- Adia dados exclusivos do líder para depois da ordenação por distância/ID; conserva DRS e duelos de todos os candidatos, fallback de ritmo, retardatários, boxes e ordem determinística.
- Reaproveita valores invariantes do observador dentro da mesma chamada. Não altera a busca quadrática nem a geometria.
- Acrescenta regressões direcionadas ao teste Traffic Mega já integrado ao FAST.
- Ganhos de desempenho e equivalência entre commits: pendentes de execução do Development Lab e FAST no SHA exato. Não constitui release homologada.

## v0.6.6.9.22 — Race Engineer 4.0

Integrada na PR #133, merge `b295e467fc73fdb54d724dc1ee042a771a267f7a`.

- Rádio contextual, diagnóstico e acompanhamento de erros e condições da corrida.
- Identidade e familiaridade piloto/engenheiro persistentes no campeonato, sem bônus esportivo.
- Fila de comunicação compartilhada, legendas PT, TTS local opcional e volume independente.
- Revisão esportiva 040 preservada; comunicação consultiva sem alterar BOX V21.
- FAST no merge aprovado; [validação específica final](https://github.com/Jugadru/APEX-Simulation/actions/runs/45643712708): 13/13 jobs. FULL, exportação 9.22 e GPU/áudio real não comprovados.
- Sincronização de metadados: README, project.godot, identificação da janela/prévia, documentação Linux e exportação reutilizável. Sem nova versão esportiva ou migração de saves. Testes desta sincronização dependem do CI do novo SHA.

[Relatório 9.22](docs/APEX_RELEASE_v0.6.6.9.22_RACE_ENGINEER.md).

## Versões anteriores

- [9.21 — Driver Error & Recovery](docs/APEX_RELEASE_v0.6.6.9.21_DRIVER_ERROR.md)
- [9.20.1 — Traffic Mega](docs/APEX_RELEASE_v0.6.6.9.20.1_TRAFFIC_MEGA.md)
- [9.20 — Driver Traffic](docs/APEX_RELEASE_v0.6.6.9.20_DRIVER_TRAFFIC.md)
- [9.19 — Corner Battle](docs/APEX_RELEASE_v0.6.6.9.19_CORNER_BATTLE.md)
- [9.18 — Wet Setups](docs/APEX_RELEASE_v0.6.6.9.18_WET_SETUPS.md)
- [9.17.12 — Coordination](docs/APEX_RELEASE_v0.6.6.9.17.12_COORDINATION.md)
- [Demais notas de versão](docs/) · [changelogs e relatórios históricos](docs/arquivo/README.md) · [README histórico](https://github.com/Jugadru/APEX-Simulation/blob/b295e467fc73fdb54d724dc1ee042a771a267f7a/README.md).
