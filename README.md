# APEX Motorsport Manager — Core 2 v0.7.3.1

Simulador de gerenciamento de equipes automobilísticas em **Godot 4.7.2**. O jogador administra pilotos, funcionários, estratégia, engenharia e operações; as corridas de 24 carros são simuladas pelo Core 2, com apresentação 2D/3D. Temporada histórica inicial: Fórmula 1 de 2012. O APEX 2 Next Engine continua experimental e separado.

**[⬇ DOWNLOAD — APEX v0.7.3.1 (ZIP do projeto)](https://github.com/Jugadru/APEX-Simulation/archive/e15efce341fb417a499a97a4d7eba77891f6f152.zip)** · [Releases PC](https://github.com/Jugadru/APEX-Simulation/releases)

## Estado atual

| Item | Versão / situação |
| --- | --- |
| Versão jogável oficial do código-fonte | **v0.7.3.1 — Braking Intelligence** |
| Motor esportivo padrão / novos replays | `047_braking_intelligence_v1` |
| Promoção oficial | [PR #206](https://github.com/Jugadru/APEX-Simulation/pull/206) · `9c7df064788960b56684433f74624feaebb618d2` |
| FAST pós-promoção | [PASS 46202405024](https://github.com/Jugadru/APEX-Simulation/actions/runs/46202405024) |
| Preparação de ultrapassagens | v0.7.3 / 046, incorporada ao padrão 047 |
| Side-by-Side Dynamics v0.7.4 | 048 experimental integrada ([PR #207](https://github.com/Jugadru/APEX-Simulation/pull/207)); não é o padrão |
| Switchback v0.7.4 | 049 em [PR #208](https://github.com/Jugadru/APEX-Simulation/pull/208); não faz parte da main enquanto a PR estiver aberta |
| Native Core / 042–045 | Experimentos isolados; não ativados por padrão |
| Base esportiva integrada verificada | [`9869ca5`](https://github.com/Jugadru/APEX-Simulation/commit/9869ca56399803bf062a5b19940d9968091e7535) · [FAST pós-merge 46273343071 PASS](https://github.com/Jugadru/APEX-Simulation/actions/runs/46273343071) |

A identificação de versão acompanha a última revisão **oficial**, não a numeração mais alta dos experimentos. Código-fonte integrado não equivale a uma release binária. Confira [GitHub Releases](https://github.com/Jugadru/APEX-Simulation/releases) para executáveis publicados; as releases históricas não contêm automaticamente a física atual.

## Evolução esportiva recente

- **v0.6.9 / 041:** [física longitudinal](docs/APEX_069_LONGITUDINAL_PHYSICS.md) com aceleração e frenagem finitas; incorporada à 047.
- **v0.7.0–0.7.2 / 042–045:** [câmbio](docs/APEX_070_POWERTRAIN.md), [massa/combustível](docs/APEX_0701_FUEL_MASS.md), [aderência](docs/APEX_071_TYRE_GRIP.md) e [dinâmica veicular](docs/APEX_072_VEHICLE_DYNAMICS.md) experimentais; não confundir com funcionalidades ativas.
- **v0.7.2.1–0.7.2.4:** [pesquisa](docs/APEX_0721_NATIVE_CORE_RESEARCH.md), [GDExtension](docs/APEX_0722_GDEXTENSION_EXPERIMENTAL.md), [benchmark](docs/APEX_0723_NATIVE_CORE_BENCHMARK.md) e [batch nativo](docs/APEX_0724_NATIVE_BATCH_EXPERIMENTAL.md); GDScript permanece oficial.
- **v0.7.3 / 046:** [Overtaking Preparation](docs/APEX_073_OVERTAKING_PREPARATION.md), observação de ritmo e oportunidade antes de comprometer ataque.
- **v0.7.3.1 / 047:** [Braking Intelligence](docs/APEX_0731_BRAKING_INTELLIGENCE.md), planejamento individual de frenagem com limites físicos preservados; aprovado e padrão.
- **v0.7.4 / 048:** [Side-by-Side](docs/APEX_074_SIDE_BY_SIDE.md) integrado experimentalmente; 049 permanece em homologação na PR #208. A v0.7.4 ainda não é uma versão oficial.

## Funcionalidades preservadas — v0.6.8

- Seeds automáticas na preparação e regeneração manual; preservação das seeds de temporada, cenários e replays.
- Contratos determinísticos centralizados de clima e erro, sequência legada preservada, API independente de eventos futuros (não ativa em novos incidentes).
- [Contrato técnico e homologação](docs/APEX_068_RANDOMNESS_INTEGRITY.md).

## Funcionalidades preservadas — v0.6.7

- Reserva exclusiva de destino de substituição, proteção de instalação manual, persistência e recuperação de ordens antigas com destino divergente. Sem novo schema ou mudança esportiva.
- Nova numeração curta: v0.6.7, v0.6.8, v0.6.9, v0.7.0 e seguintes. [Roadmap Unificado 3.0](docs/APEX_ROADMAP_UNIFICADO_3_0.md) conserva todas as funcionalidades e sua ordem; números de versões históricas permanecem imutáveis. A sequência histórica e o planejamento atualizado estão no roadmap.

## Funcionalidades preservadas — 9.23

- Onze incrementos integrados: scheduler, diagnóstico de qualidade, F8, HUD, rádio, perfis gráficos, observação esportiva, reaproveitamento de setup, geometria espacial, política de revisões e Endurance Laboratory.
- Revisão esportiva 040 e diretório estável de usuário preservados. O teste sintético observou 37,83x de throughput por tick; não comprova 32x sustentados no hardware real.
- [Plano e evidências dos 11 incrementos](docs/APEX_0923_ENGINEERING_PLAN.md). Homologação ampliada autorizada, pendente de execução manual e evidências.

## Funcionalidades preservadas — Race Engineer 4.0

- Diagnóstico contextual de erros do piloto, pneus, temperatura, clima, ar sujo e trânsito, com confiança qualitativa e acompanhamento.
- Engenheiros fictícios com estilos distintos, memória limitada, identidade/competência do STAFF e familiaridade persistente por dupla piloto/engenheiro no campeonato.
- Rádio contextual com fila compartilhada, prioridade, expiração e consultas pelo HUD; 179 traduções das frases originais Radio 3.0, legendas em português.
- Voz local opcional via TTS do sistema operacional, volume independente e fallback textual. Voz disponível depende do sistema; não há vozes gravadas/clonadas nem garantia de sotaque.
- Comunicação observacional: sem novas ordens esportivas, alteração de ritmo, RNG, KERS ou BOX V21. Revisão esportiva 040 preservada.

[Notas técnicas, evidências e limitações da 9.22](docs/APEX_RELEASE_v0.6.6.9.22_RACE_ENGINEER.md). FULL/endurance, GPU física, qualidade de áudio real e exportação da 9.22 não foram comprovados por estes testes.

## Baixar e jogar — v0.7.3.1 oficial

**[⬇ Baixar APEX v0.7.3.1 — ZIP completo para Godot 4.7.2](https://github.com/Jugadru/APEX-Simulation/archive/e15efce341fb417a499a97a4d7eba77891f6f152.zip)**

Snapshot imutável `e15efce341fb417a499a97a4d7eba77891f6f152`, com identificação interna v0.7.3.1 e revisão esportiva oficial 047. Não é um executável; extraia o ZIP completo e siga os passos abaixo.

**[Releases e pacotes PC (Linux/Windows)](https://github.com/Jugadru/APEX-Simulation/releases)** — confira a release v0.7.3.1 e seus anexos quando a exportação e publicação forem aprovadas. Não baixe releases 0.6.x esperando a física atual.

[ZIP da main para desenvolvimento](https://github.com/Jugadru/APEX-Simulation/archive/refs/heads/main.zip). A revisão 048 está integrada mas experimental; 049 e Real Track Geometry não fazem parte desta build oficial.

1. Extraia **todo** o ZIP em uma pasta nova; não copie somente `project.godot` nem misture arquivos de versões antigas.
2. Instale/abra Godot **4.7.2**, importe `project.godot` da pasta extraída, aguarde a importação e pressione **F5**.
3. No Linux Mint, também é possível executar `sh linux/run_apex.sh` ou `GODOT_BIN=/caminho/para/godot sh linux/run_apex.sh`. Para GPU sem Vulkan, utilize `sh linux/run_apex_compatibility.sh`.
4. Faça backup dos saves e replays antes da troca. O diretório de usuário continua `APEX_0650_SOUL_STAFF` (Linux: normalmente `~/.local/share/APEX_0650_SOUL_STAFF`; Windows: normalmente `%APPDATA%\\APEX_0650_SOUL_STAFF`, sujeito às variáveis de ambiente). Não apague os dados antigos.

Para atualização de um clone Git limpo, execute `git switch main` e `git pull --ff-only`, depois importe/execute no Godot. Não descarte alterações locais.

**Executáveis:** confira a [página de releases](https://github.com/Jugadru/APEX-Simulation/releases) e a versão indicada em cada pacote. A exportação da v0.7.3.1 está vinculada ao snapshot fixo acima; as releases antigas continuam históricas. Para outras builds, siga [exportação Linux e Windows via CI](docs/EXPORTACAO_PC_CI.md). Mantenha executável e `.pck` juntos após extrair. Uma exportação bem-sucedida não prova FPS, GPU ou funcionamento em todo hardware.

## Evolução recente

| Versão | Funcionalidade |
| --- | --- |
| 9.17–9.17.4 | [Largada 2.0](docs/APEX_RELEASE_v0.6.6.9.17_LARGADA_2.md), [interpolação](docs/APEX_RELEASE_v0.6.6.9.17.3_RACE_MOTION_REFINEMENT.md) e [trânsito competitivo](docs/APEX_RELEASE_v0.6.6.9.17.4_COMPETITIVE_TRAFFIC.md) |
| 9.17.5–9.17.9 | [HUD dos pilotos](docs/APEX_RELEASE_v0.6.6.9.17.5_DRIVER_HUD.md), [navegação](docs/APEX_RELEASE_v0.6.6.9.17.6_NAVIGATION.md), [trânsito](docs/APEX_RELEASE_v0.6.6.9.17.7_RACE_TRAFFIC.md), [menu](docs/APEX_RELEASE_v0.6.6.9.17.8_MAIN_MENU.md) e [temporada](docs/APEX_RELEASE_v0.6.6.9.17.9_SEASON_PREPARATION.md) |
| 9.17.10–9.17.12 | [Racing line](docs/APEX_RELEASE_v0.6.6.9.17.10_RACING_LINE.md), [vácuo e ar sujo](docs/APEX_RELEASE_v0.6.6.9.17.11_AERO_WAKE.md), [coordenação](docs/APEX_RELEASE_v0.6.6.9.17.12_COORDINATION.md) |
| 9.18 | [Wet Setups](docs/APEX_RELEASE_v0.6.6.9.18_WET_SETUPS.md) |
| 9.19 | [Corner Battle](docs/APEX_RELEASE_v0.6.6.9.19_CORNER_BATTLE.md) |
| 9.20 / 9.20.1 | [Driver Traffic](docs/APEX_RELEASE_v0.6.6.9.20_DRIVER_TRAFFIC.md) / [Traffic Mega](docs/APEX_RELEASE_v0.6.6.9.20.1_TRAFFIC_MEGA.md) |
| 9.21 | [Driver Error & Recovery](docs/APEX_RELEASE_v0.6.6.9.21_DRIVER_ERROR.md) |
| 9.22 | [Race Engineer 4.0](docs/APEX_RELEASE_v0.6.6.9.22_RACE_ENGINEER.md) |
| 9.23 | [Integrated Engineering Update](docs/APEX_0923_ENGINEERING_PLAN.md) |
| **0.6.7** | **[Living Factory — Integridade operacional](docs/APEX_0924_FACTORY_AUDIT.md)** |

As notas históricas preservam o estado e os testes de cada versão. Consulte [CHANGELOG.md](CHANGELOG.md), [arquivo documental](docs/arquivo/README.md) e [README histórico anterior à sincronização](https://github.com/Jugadru/APEX-Simulation/blob/b295e467fc73fdb54d724dc1ee042a771a267f7a/README.md) para resultados, links antigos e instruções de rollback.

## Política permanente: FAST + APEX Test Lab

Decisão de 23/11/2026: uma funcionalidade principal por versão. O workflow automático [APEX Core 2 — Godot 4.7.2 CI](.github/workflows/godot-setup.yml) importa o projeto, executa Test Lab (24 carros, seco/chuva, hashes determinísticos, CPU/memória), replay/double stack e regressões selecionadas pelo diff. Exigir PASS no SHA exato do PR antes de merge; skipped, NOT_RUN, BLOCKED ou INCONCLUSIVE não equivalem a aprovação.

FULL, matriz 20/180, endurance, comparador visual, benchmarks, exportação e Quality Gate histórico são manuais/opcionais, mediante solicitação. Mudanças de física, replay, save, clima ou circuito exigem regressões direcionadas proporcionais ao risco. CPU headless não comprova FPS/GPU real. Preserve BOX manual V21 e regras históricas de 2012.

```bash
godot --headless --single-threaded-scene --path . --import
godot --headless --single-threaded-scene --path . --script res://tests/apex_lab_track_smoke.gd
godot --headless --single-threaded-scene --path . --script res://tests/apex_lab_performance_probe.gd
```

[AGENTS.md](AGENTS.md) · [Guia FAST permanente](docs/APEX_CI_INTELIGENTE_TRES_NIVEIS.md). Pendências de desempenho/visual: [#74](https://github.com/Jugadru/APEX-Simulation/issues/74), [#77](https://github.com/Jugadru/APEX-Simulation/issues/77).

## Estrutura do projeto

| Pasta / arquivo | Finalidade |
| --- | --- |
| [project.godot](project.godot) | Configuração e identificação oficial da build |
| [scripts/](scripts/) e [scenes/](scenes/) | Código, simulação e apresentação |
| [assets/](assets/) e [data/](data/) | Recursos e dados |
| [tests/](tests/) e [tools/](tools/) | Testes e ferramentas |
| [docs/](docs/) | Documentação técnica |
| [docs/arquivo/](docs/arquivo/README.md) | Histórico preservado |
| [export_presets.cfg](export_presets.cfg) | Presets PC, Linux e Windows |

O motor esportivo é a fonte dos resultados; apresentação não altera resultados. Preserve saves, replays, determinismo e arquitetura modular.
