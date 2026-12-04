# APEX — Roadmap Unificado 3.0 / numeração simplificada

Decisão do responsável: encerrar a sequência longa v0.6.6.9.* e usar v0.6.7, v0.6.8, v0.6.9, v0.7.0 e seguintes. Somente os números do planejamento futuro mudam; não há remoção, reordenação de funcionalidades ou reescrita de versões históricas. A nova numeração é uma convenção de desenvolvimento, não certificação de maturidade ou promessa de release. O Plano Mestre Unificado 2.0 continua como arquitetura e escopo. Este documento consolida a sequência de 45 atualizações numeradas (40 anteriores + 4 etapas Native Core + Fuel Consumption & Mass Dynamics) aprovada no planejamento, incluindo as quatro atualizações 9.36–9.39. A ordem histórica de 9.17.5/9.17.6 é reproduzida conforme o roadmap informado, não como auditoria dos títulos reais de releases; consultar changelog para histórico efetivo.

## Fase 1 — Estabilização e refinamento
| Referência anterior | Versão | Funcionalidade | Estado |
|---|---|---|---|
| 9.17.3 | v0.6.6.9.17.3 | Race Motion Refinement | Histórico do roadmap |
| 9.17.4 | v0.6.6.9.17.4 | Largada competitiva — múltiplas sementes | Histórico do roadmap |
| 9.17.5 | v0.6.6.9.17.5 | Navigation Hotfix | Histórico do roadmap |
| 9.17.6 | v0.6.6.9.17.6 | Driver HUD Restoration | Histórico do roadmap |
| 9.17.7 | v0.6.6.9.17.7 | Race Traffic Hotfix | Histórico do roadmap |
| 9.17.8 | v0.6.6.9.17.8 | Main Menu Rework | Histórico do roadmap |
| 9.17.9 | v0.6.6.9.17.9 | Season Preparation Rework | Histórico do roadmap |
| 9.17.10 | v0.6.6.9.17.10 | Racing Line Intelligence 1.0 | Histórico do roadmap |
| 9.17.11 | v0.6.6.9.17.11 | Slipstream & Dirty Air 1.0 | Histórico do roadmap |
| 9.17.12 | v0.6.6.9.17.12 | Coordenação entre trajetória, ataque e defesa | Histórico do roadmap |

## Fase 2 — Inteligência esportiva
| Referência anterior | Versão | Funcionalidade | Estado |
|---|---|---|---|
| 9.18 | v0.6.6.9.18 | Wet Weather Setups | Histórico do roadmap |
| 9.19 | v0.6.6.9.19 | Corner Battle Intelligence | Histórico do roadmap |
| 9.20 | v0.6.6.9.20 | Driver Traffic Intelligence | Histórico do roadmap |
| 9.21 | v0.6.6.9.21 | Driver Error & Recovery | Histórico do roadmap |
| 9.22 | v0.6.6.9.22 | Race Engineer | Histórico do roadmap |
| 9.23 | v0.6.6.9.23 | Race Quality & Performance | Histórico do roadmap |
| 9.23.1 (PR #166 provisoriamente 9.24) | v0.6.7 | Living Factory — Integridade operacional | Código integrado, FAST PASS |
| 9.24 | v0.6.8 | Race Randomness & Simulation Integrity 1.0 | Integrada #169, FAST PASS |

## Fase 3 — Física e dinâmica veicular
| Referência anterior | Versão | Funcionalidade | Estado |
|---|---|---|---|
| 9.25 | v0.6.9 | Braking & Acceleration Physics 1.0 | Integrada #172, FAST PASS |
| 9.26 | v0.7.0 | Gearbox, Torque & Power Delivery | Integrada #174, 042 experimental, FAST PASS |
| Nova | v0.7.0.1 | Fuel Consumption & Mass Dynamics | Integrada #175, 043 experimental, FAST PASS |
| 9.27 | v0.7.1 | Tyre Grip & Load Transfer | Integrada #176, 044 experimental, FAST PASS |
| 9.28 | v0.7.2 | Vehicle Dynamics Integration | Candidato 045 experimental: forças, trabalho e integração unificada |

## Fase 3A — Native Core (Godot + C++), aprovada pelo responsável em 26/11/2026

| Referência adicional | Versão | Funcionalidade | Estado |
|---|---|---|---|
| Nova | v0.7.2.1 | Native Core Research — auditoria, contratos, perfil e baseline | Integrada #193 |
| Nova | v0.7.2.2 | GDExtension Experimental — protótipo isolado C++ | Integrada #194 |
| Nova | v0.7.2.3 | Native Core Benchmark — equivalência e desempenho GDScript × C++ | Integrada #195 |
| Nova | v0.7.2.4 | Native Batch Optimization Experimental — dois lotes ordenados | Integrada #196; sem ativação C++ |

Ciclo experimental concluído: PR #196 merge f47472b7d8a20f1218204cc8d57536662e264464; FAST pós-merge 46078942400 PASS. Native 46076500066 PASS Linux/Windows; equivalência esportiva demonstrada na bateria limitada, mas ganho macro inferior à meta de 10% e alguns P99 acima do limite. Candidatos escalar e batch rejeitados para ativação. GDScript permanece oficial; preservar pesquisa. [Relatório](APEX_0724_NATIVE_BATCH_EXPERIMENTAL.md).

Godot permanece como plataforma; GDScript, Core 2, HUD, carreira, fábrica, estratégia, IA, saves e replays são preservados. Não reescrever o jogo nem migrar para outra engine gráfica. Apenas gargalos medidos serão candidatos a C++, com chamadas em lote, contratos explícitos, mesmos workloads, hashes/revisão esportiva, testes Linux/Windows e rollback. Não introduzir paralelismo esportivo até comprovar equivalência; preferir ordem estável, controle de ponto flutuante e RNG autoritativo. Se o desempenho/equivalência não forem demonstrados, manter backend GDScript. O experimento nativo não deslocou as fases seguintes; a reorganização independente da Fase 4 está registrada abaixo.

### Referência histórica: Next Engine

Release [NEXT_ENGINE 1.3 RACECRAFT](https://github.com/Jugadru/APEX-Simulation/releases/tag/NEXT_ENGINE), tag em `a49f21de3bf99606f980d58a305dc64c3d848bc9`, contém ZIP experimental separado. O repositório atual ainda preserva `experimental/apex2/`, `tests/apex2/` e [relatório 1.0](arquivo/relatorios/APEX2_RELATORIO_TECNICO_1.0.md). Reutilizar conceitos de kernel, fila, adaptador, checkpoint e testes; não importar ZIP inteiro, integrador simplificado ou duplicar autoridades. O relatório 1.0 documenta benchmark com cobertura desigual de regras, portanto não prova superioridade. O ZIP 1.3 não foi extraído/auditado nesta alteração; verificar diferenças e licença antes de qualquer reutilização.

## Fase 4 — Inteligência competitiva avançada
| Referência anterior | Versão | Funcionalidade | Estado |
|---|---|---|---|
| 9.29 | v0.7.3 | Overtaking Preparation | Homologada; 046 sucedida por 047 |
| 9.30 (antes v0.7.4) | v0.7.3.1 | Braking Intelligence | Homologada; 047 oficial |
| 9.31 (antes v0.7.5) | v0.7.4 | Side-by-Side Dynamics | 048 integrada experimentalmente; 049 em homologação |
| 9.32 (antes v0.7.6) | v0.7.4.1 | Defensive Intelligence | Planejada |
| 9.33 (antes v0.7.7) | v0.7.5 | Driver Mistakes & Recovery 2.0 | Planejada |
| 9.34 (antes v0.7.8) | v0.7.6 | Tyre Thermal Dynamics | Planejada |
| 9.35 (antes v0.7.9) | v0.7.7 | Racecraft Quality | Planejada |

### Famílias de implementação — decisão do responsável
- **v0.7.3.x — Overtaking Intelligence:** 0.7.3 prepara o ataque (ritmo, vácuo, posicionamento e oportunidade); 0.7.3.1 acrescenta pontos individuais de frenagem, frenagem tardia, avaliação de risco, habilidade e agressividade.
- **v0.7.4.x — Battle Intelligence:** 0.7.4 trata disputas prolongadas lado a lado, ocupação física do espaço e trajetórias alternativas sem sobreposição artificial; 0.7.4.1 acrescenta defesa inteligente, proteção da trajetória interna, antecipação de ataques e decisão de ceder posição.
- **v0.7.5 — Driver Mistakes & Recovery 2.0:** travamento de pneus, perda do ápice, erros de frenagem, escapadas e recuperação progressiva do controle.
- **v0.7.6 — Tyre Thermal Dynamics:** temperatura dos pneus, janela ideal, aquecimento, resfriamento, superaquecimento, graining e blistering.
- **v0.7.7 — Racecraft Quality:** consolidar as mecânicas competitivas, balanceamento, estabilidade, desempenho e testes com múltiplas sementes.

Agrupar por família não significa implementar todos os sistemas na mesma PR. Manter sete entregas independentes, na mesma ordem, uma funcionalidade principal por versão/subversão, FAST e regressões dirigidas, determinismo e compatibilidade de saves/replays. Reservar v0.7.8 e v0.7.9 sem escopo novo atribuído; a Fase 5 continua em v0.8.0, sem alterações nas fases seguintes. A numeração de roadmap não é revisão esportiva.

## Fase 5 — Realismo mecânico, esportivo e estrutural
| Referência anterior | Versão | Funcionalidade | Estado |
|---|---|---|---|
| 9.36 | v0.8.0 | Mechanical Reliability & Damage | Planejada |
| 9.37 | v0.8.1 | Race Control Intelligence | Planejada |
| 9.38 | v0.8.2 | Sporting Regulations | Planejada |
| 9.39 | v0.8.3 | Engineering & Factory Evolution | Planejada |

## Fase 6 — Engenharia profunda e fábrica inteligente
| Referência anterior | Versão | Funcionalidade | Estado |
|---|---|---|---|
| 9.40 | v0.8.4 | Individual Component Engineering | Planejada |
| 9.41 | v0.8.5 | Manufacturing & Production Planning | Planejada |
| 9.42 | v0.8.6 | Engineering Prototypes | Planejada |
| 9.43 | v0.8.7 | Component Testing & Validation | Planejada |
| 9.44 | v0.8.8 | Factory-to-Track Correlation | Planejada |
| 9.45 | v0.8.9 | Quality Control & Reliability Management | Planejada |
| 9.46 | v0.9.0 | Technical Staff Intelligence | Planejada |

## Escopo preservado

- Integridade probabilística: RNG controlado, causalidade, incerteza e hashes/replay.
- Realismo mecânico: V8/câmbio, temperatura de motor/freios, hidráulica/elétrica, KERS/DRS, danos de asas/suspensão/assoalho/pneus, perda de ritmo, abandono, reparos e histórico.
- Race Control: bandeiras amarela/azul/vermelha, Safety Car, neutralização, relargada, investigação e segurança; estratégia condicionada aos eventos reais.
- Regulamentos: limites de pista, vantagem indevida, colisões/defesa, bandeiras, pit lane, drive-through, stop-and-go, grid, pneus, parque fechado, classificação e desclassificação; regras de 2012, sem VSC moderno.
- Engenharia: componentes individuais, produção com capacidade/filas/custos/recursos, protótipos com riscos, testes, instalação e correlação com pista, controle de qualidade, desgaste e inteligência do staff técnico. Evoluir Living Factory e Soul Staff, sem substituí-los.
- Escopo futuro sem numeração ainda: Soul Driver, Soul Staff, mercado de pilotos, academia, contratos/expectativas, patrocínios, finanças e economia, gestão dos rivais, Career Desk, Simulation Mode (Manual/Assistido/Automático quando aplicável), carreira multitemporada, Hall da Fama. Preservar também as demais metas e dependências do Plano Mestre Unificado 2.0.

## Regras de continuidade

- Versão integrada mais recente de gameplay: v0.6.8, PR #169, merge 8e9046a0e2ab38af53e4898782e3458d8ae1149d, FAST 45905916295 PASS. Complemento 0.6.7 #170 integrado. Nome de fixtures e revisão esportiva 040 não mudam.
- v0.6.9 integrada #172; v0.7.0 integrada #174 em `381b2a7ed3e082f05367ff56fd5c629206f51074`, FAST 45913526730 PASS (57 testes, 83.441 checks de transmissão), revisão 042 experimental; 041 default. v0.7.0.1 integrada #175 em `1aabd4e2f5139487c05ec1f8332182d939e91786`, FAST 45916527432 PASS (59 testes, 64.045 checks combustível, 042 BOX V21). v0.7.1 integrada #176 em `5de188d3b9f25b5940a663df009ad837672c6f7a`, FAST 45918829858 PASS (61 testes, 46.768 checks, 044 BOX V21 tick 12084). v0.7.2 — Vehicle Dynamics Integration candidata 045; 041 permanece default; ativação depende de homologação específica. [Contrato técnico 041](APEX_069_LONGITUDINAL_PHYSICS.md); [contrato anterior e homologação](APEX_068_RANDOMNESS_INTEGRITY.md).
- Uma funcionalidade por versão, PR própria, FAST exato e regressões direcionadas, preservar saves/replays/determinismo/2012. FULL e runner pessoal não são automáticos; seguir AGENTS.md.
- Nenhum novo binário, tag ou release publicado pela mudança de identificação. Histórico e arquivos de referência do Plano Mestre permanecem intactos.

---

# Detalhamento de escopo, dependências e critérios de aceitação

Complemento documental de 26/11/2026. As tabelas de numeração, estados,
escopo preservado e regras de continuidade acima permanecem como referência.
Os detalhes abaixo são especificações de planejamento, não afirmações de que
todas as funcionalidades históricas foram entregues. Para o histórico efetivo,
consultar CHANGELOG e PRs correspondentes. Para versões futuras, critérios
quantitativos devem ser fixados com baseline real antes da implementação, sem
ajustá-los para obter aprovação. Nenhuma versão é renumerada ou removida.

## Fase 1 — Estabilização e refinamento (referências históricas)

| Versão histórica | Objetivo e escopo de referência | Evidência esperada |
|---|---|---|
| v0.6.6.9.17.3 — Race Motion Refinement | Refinar deslocamento, interpolação, transições de ritmo e representação da corrida. Separar correção visual de mudança esportiva; não disfarçar travamentos com aumento artificial de velocidade. | Trajetórias contínuas em 2D/3D, sem saltos ou regressão de posições; hashes preservados se a mudança for apenas visual. |
| v0.6.6.9.17.4 — Largada competitiva | Reação, aderência, atributos e risco individual; validar largadas com múltiplas sementes em seco e chuva. | 24 carros, ordem de classificação coerente, diversidade entre sementes e repetibilidade dentro da mesma seed. |
| v0.6.6.9.17.5 — Navigation Hotfix | Retornos entre telas, rotas de menu, estado da sessão, seleção de equipe e continuidade do jogador. | Ida e volta em todas as rotas afetadas sem duplicação de telas ou perda indevida de dados. |
| v0.6.6.9.17.6 — Driver HUD Restoration | Retratos, nomes, equipes, cores e identidade dos pilotos; restaurar assets existentes com licença e fallback. | Identidade correta dos 24 pilotos, HUD e perfil consistentes, assets ausentes tratados sem crash. |
| v0.6.6.9.17.7 — Race Traffic Hotfix | Investigar congestionamentos, carros parando em curvas e bloqueios físicos; diagnosticar causa real e resolver impasses de forma coerente. | Casos de pista afetados, inclusive curvas apertadas; ausência de deadlock, sobreposição e teletransporte. |
| v0.6.6.9.17.8 — Main Menu Rework | Menu organizado, identidade visual, acesso a carreira, corrida rápida, configurações e carregamento. | Navegação completa, acessibilidade básica e preservação dos saves. |
| v0.6.6.9.17.9 — Season Preparation Rework | Preparação de temporada, equipe, pilotos, configurações e validação das condições iniciais. | Início de carreira coerente com as escolhas e sem duplicar registros. |
| v0.6.6.9.17.10 — Racing Line Intelligence 1.0 | Linha de referência, aproximação, ápice e saída; separar trajetória desejada e realizada; compromisso de linha e prevenção de zigue-zague. | Espaço físico respeitado, mudanças de linha estáveis e comportamento verificável nas curvas. |
| v0.6.6.9.17.11 — Slipstream & Dirty Air 1.0 | Redução de arrasto no vácuo e perda aerodinâmica em ar turbulento, segundo distância, alinhamento e contexto. Separar efeito aerodinâmico de decisão lateral. | Efeitos limitados, transições suaves e ausência de oscilação provocada pelo vácuo. |
| v0.6.6.9.17.12 — Coordenação entre trajetória, ataque e defesa | Coordenar intenções competitivas com ocupação do espaço e linha de corrida; evitar múltiplos sistemas comandando a direção. | Ataques e defesas sem trocas artificiais de posição, bloqueios permanentes ou zigue-zague. |

## Fase 2 — Finalização da inteligência esportiva

| Versão | Objetivo e escopo | Evidência esperada |
|---|---|---|
| v0.6.6.9.18 — Wet Weather Setups | Acertos de chuva com compromissos de equilíbrio, aderência e comportamento em condições variáveis. | Diferenças explicáveis entre setups, sem benefício universal; preservar a lógica de pneus e clima. |
| v0.6.6.9.19 — Corner Battle Intelligence | Escolha de linha interna/externa, disputa de ápice, entradas e saídas de curva, avaliação do risco. | Disputas plausíveis e respeito ao espaço; regressão de trajetória. |
| v0.6.6.9.20 — Driver Traffic Intelligence | Leitura de ritmo relativo, grupos, retardatários e oportunidade de ultrapassar; gestão de perda de tempo. | Tráfego realista, sem bloqueios artificiais; comportamentos de aproximação e espera verificáveis. |
| v0.6.6.9.21 — Driver Error & Recovery | Erros individuais condicionados às circunstâncias, habilidade e pressão; recuperação de ritmo com consequência esportiva. | Erros reproduzíveis, diferenças estatísticas coerentes e ausência de punição arbitrária ao jogador. |
| v0.6.6.9.22 — Race Engineer | Comunicação baseada em telemetria, pneus, ritmo, tráfego e estratégia; recomendações, pedidos de pilotos e ordens autorizadas. | Rádio contextual sem informação futura, spam ou alteração indevida de ordens manuais. |
| v0.6.6.9.23 — Race Quality & Performance | Consolidar qualidade esportiva, estabilidade, movimentação e desempenho com medições. | Regressões direcionadas; comparar CPU, memória e hashes com baseline apropriado; não confundir headless com FPS real. |
| v0.6.7 — Living Factory: Integridade operacional | Oficina, ordens de serviço, inventário, componentes persistentes e continuidade dos dados. Código integrado na PR #166; numeração sincronizada pela PR #167. | Registro histórico informado: FAST PASS, 28 testes selecionados e 23/23 verificações da funcionalidade; oficina, inventário, migração e replay. Não implica homologação FULL ou publicação. |
| v0.6.8 — Race Randomness & Simulation Integrity 1.0 | Seeds automáticas internas para carreira e corrida rápida; reprodução de cenário pelo Test Lab; avaliar subfluxos RNG independentes por domínio e entidade; probabilidades condicionadas ao estado real e não roteiro de eventos; serializar estado RNG e versão do algoritmo. | Mesma revisão, seed, estado inicial e comandos produzem resultado igual; seeds diferentes geram diversidade calibrada; alterar rádio/visual ou desativar replay não afeta resultado esportivo; save/load e replay legado funcionam com revisão apropriada. |

### v0.6.8 — limites de implementação

Auditar consumidores de RNG existentes, formatos de seed, estados persistidos
e revisão esportiva antes de alterar o código. Derivar substreams de forma
estável, com IDs de domínio explícitos, sem depender de ordem de iteração,
clock ou hash instável. Geração automática de seed ocorre na criação da
sessão, não durante a simulação. Separar RNG cosmético do esportivo.
Não introduzir falhas mecânicas, novo modelo de pneus ou física longitudinal
nesta versão. Não prometer hashes iguais entre revisões esportivas diferentes:
preservar leitores/migração e testar continuidade dentro de cada revisão.
Usar probabilidades por evento ou intervalo coerente, evitando a multiplicação
inadvertida de chances por tick ou velocidade de apresentação.

## Fase 3 — Física e dinâmica veicular

| Versão | Objetivo, entregáveis e dependência | Evidência esperada |
|---|---|---|
| v0.6.9 — Braking & Acceleration Physics 1.0 | Auditar discrepância entre velocidade esportiva e representação visual; perfil de velocidade por distância, curvatura e aderência, frenagem antecipada, ápice e aceleração progressiva; integração longitudinal com passo fixo e unidades consistentes. O tempo de volta deve emergir do movimento, não impor uma velocidade artificial para alcançar um tempo. Base: trajetória e v0.6.8. | Telemetria velocidade/distância, aceleração e frenagem; curvas lentas/rápidas, seco/chuva, massa e pneus; ausência de saltos e tempo de volta coerente com distância percorrida. |
| v0.7.0 — Gearbox, Torque & Power Delivery | Evoluir a aceleração com motor V8, curvas de torque/potência, relações de marcha, rotações, troca de marcha, arrasto e KERS conforme 2012; DRS respeita elegibilidade. Base: v0.6.9. | Aceleração e velocidade máxima plausíveis; efeitos distintos de marchas, potência, arrasto e KERS; sem energia ou velocidade instantânea fictícia. |
| v0.7.0.1 — Fuel Consumption & Mass Dynamics | Consumo de combustível e massa variável durante a corrida; integrar com transmissão e dinâmica longitudinal, sem substituir os contratos anteriores. | Conforme registro da main: integrada #175, revisão 043 experimental, FAST PASS. Auditar IDEA-005 antes de novo trabalho. |
| v0.7.1 — Tyre Grip & Load Transfer | Aderência longitudinal/lateral combinada, sensibilidade à carga, transferência longitudinal e lateral, desgaste e molhado; modelo reduzido calibrável para manager. Base: v0.6.9–0.7.0. | Limites coerentes ao frear e virar simultaneamente; variação de carga e aderência sem instabilidade numérica; testes de seco/chuva e pneus gastos. |
| v0.7.2 — Vehicle Dynamics Integration | Integrar propulsão, frenagem, pneus, carga, aerodinâmica, trajetória e estratégia em uma única fonte de estado esportivo; remover dupla contagem de bônus. | Voltas completas, 24 carros, 2D/3D representando o mesmo estado, replay e save/load; orçamento de CPU medido. |

Os modelos físicos devem ser proporcionais a um simulador gerencial de 24
carros; não exigir CFD ou simulação integral de pneus. A camada visual pode
interpolar snapshots, mas não inventar resultados. A versão 0.6.9 trata
capacidade física de frear/acelerar; a 0.7.4 trata escolha do piloto, evitando
a duplicação das responsabilidades. Perfis de velocidade e referências de
tempo podem auxiliar calibração e previsão, não substituir o cálculo esportivo.

## Fase 3A — Pesquisa e avaliação do núcleo nativo (0.7.2.1–0.7.2.4)

Inserção aprovada no planejamento de 26/11/2026: quatro etapas entre
Vehicle Dynamics Integration (0.7.2) e Overtaking Preparation (0.7.3).
Nenhuma versão existente é removida, renumerada ou reordenada. O objetivo
é investigar se uma extensão C++ beneficia gargalos reais da simulação,
mantendo GDScript como implementação de referência e alternativa funcional.
A existência de um protótipo não autoriza a integração.

| Versão | Objetivo, entregáveis e dependência | Evidência esperada |
|---|---|---|
| v0.7.2.1 — Native Core Research | Após estabilizar 0.7.2, perfilar ticks e memória; localizar gargalos computacionais; estudar GDExtension, godot-cpp, compatibilidade com Godot 4.7.2, compilação Linux/Windows, licença, custo de manutenção e fronteira de API. Selecionar um candidato pequeno, de preferência cálculo puro em lote, sem UI, RNG próprio ou acesso à árvore de cenas. | Relatório com baseline exato, hotspot medido, alternativas GDScript e C++, riscos, plano de equivalência e critérios de benchmark definidos antes da medição. Sem alteração no motor de produção. |
| v0.7.2.2 — GDExtension Experimental | Construir protótipo C++ isolado em ambiente/branch de pesquisa; interface de dados mínima, passagem em lote, unidades e ordem de operações documentadas. Não substituir o motor; manter o jogo executável sem biblioteca experimental. | Testes de entradas/saídas contra implementação GDScript, limites, erros, estabilidade, repetição determinística e prova de compilação/carregamento nas plataformas testadas; reportar plataformas não verificadas. |
| v0.7.2.3 — Native Core Benchmark | Comparar GDScript e C++ equivalentes, com SHAs, hardware, build, sementes e workloads fixados; medir função isolada e simulação integrada de 24 carros, incluindo custo de conversão de dados e chamada à extensão. Aquecimento, repetições e dispersão; CPU por tick, tempo total, memória e estabilidade, em velocidades de simulação relevantes. | Relatório reproduzível com todos os resultados, equivalência esportiva e ganho global além do ruído e do custo de integração. Critérios de aprovação definidos antes dos testes; resultado negativo ou inconclusivo é legítimo. Não inferir FPS/GPU de headless. |
| v0.7.2.4 — Native Core Integration | Somente após aprovação explícita do responsável e evidências suficientes de 0.7.2.3: integrar apenas módulos aprovados mediante adaptador, seleção de backend e fallback GDScript; empacotamento Linux/Windows, versionamento da ABI e testes de compatibilidade. Não reescrever o motor inteiro nem migrar UI/gestão por conveniência. | FAST no SHA exato, Test Lab, regressões direcionadas, equivalência entre backends conforme contrato, determinismo por revisão, saves/replays, execução sem extensão e rollback testado. Verificar binários antes de distribuição. Sem ganho comprovado ou com regressão essencial, não integrar; manter GDScript e seguir para 0.7.3. |

### Contrato de integridade e decisão

- Fixar o escopo e a referência GDScript da 0.7.2; não introduzir nova física
  junto à tradução de código. Não usar C++ para mascarar um algoritmo ruim.
- Preservar passo fixo, unidades, ordem estável, RNG esportivo e semântica de
  comandos. Auditar precisão numérica, arredondamento, compilador e flags;
  evitar otimizações que invalidem os contratos de determinismo.
- Exigir equivalência dos resultados esportivos conforme o contrato da revisão;
  qualquer tolerância numérica intermediária deve ser definida previamente e
  não pode ocultar divergências em decisões, eventos ou classificação.
  Não prometer igualdade binária de ponto flutuante entre plataformas sem prova.
- Manter uma fonte de estado esportivo. O backend nativo calcula; não deve criar
  estado paralelo incoerente, consumir RNG cosmético ou alterar save/replay
  silenciosamente. Se a revisão exigir migração, documentar e testar antes.
- Comparar primeiro otimizações algorítmicas em GDScript. O custo de manutenção,
  compilação, depuração e distribuição da extensão entra na decisão.
- FAST + APEX Test Lab e regressões direcionadas permanecem obrigatórios.
  Benchmark pesado, FULL e runner pessoal seguem AGENTS.md e exigem
  autorização quando aplicável; não executá-los automaticamente.
- A etapa 0.7.2.4 pode terminar como não integrada, com justificativa registrada.
  A continuidade de 0.7.3–0.9.0 não depende da adoção de C++.

## Fase 4 — Inteligência competitiva avançada

| Versão | Objetivo, entregáveis e dependência | Evidência esperada |
|---|---|---|
| v0.7.3 — Overtaking Preparation | Preparar ataque ao longo de várias curvas: saída anterior, diferença de ritmo, vácuo, posicionamento, disponibilidade legal de KERS/DRS e janela de oportunidade. Base: v0.7.2. | Intenção persistente e desistência quando a oportunidade desaparece; ultrapassagem por progresso real, não por sorteio de posição. |
| v0.7.4 — Braking Intelligence | Escolha de ponto e intensidade de frenagem conforme habilidade, agressividade, confiança, pneus, visibilidade e tráfego; atacar, defender ou poupar. Base: física v0.6.9 e preparação v0.7.3. | Pilotos com perfis distinguíveis, frenagem limitada pela aderência, riscos proporcionais; sem ganho obrigatório por frear tarde. |
| v0.7.5 — Side-by-Side Dynamics | Disputas persistentes lado a lado, envelopes físicos, linhas alternativas, espaço negociado, compromisso de trajetória e saída de curva. | Sem atravessar carros ou trocar posições artificialmente; resoluções de disputa em curvas estreitas e rápidas. |
| v0.7.6 — Defensive Intelligence | Defender linha interna, antecipar ataque, escolher custo/benefício, ceder quando necessário; respeito às regras aplicáveis. | Defesas coerentes sem zigue-zague, bloqueios indefinidos ou perda de tempo artificial; interação com v0.7.3–0.7.5. |
| v0.7.7 — Driver Mistakes & Recovery 2.0 | Evoluir v9.21 com erros de frenagem, perda de ápice, travamento, escapada e recuperação gradual; consequências dependentes da física e do risco. | Frequências calibradas em múltiplas seeds, diferenças entre atributos, recuperação não instantânea e determinismo. |
| v0.7.8 — Tyre Thermal Dynamics | Estado térmico de pneus, aquecimento, resfriamento, janela de funcionamento, efeitos de pilotagem, clima e pit; avaliar graining e blistering em modelo calibrado. | Temperaturas limitadas, evolução temporal coerente, aderência/desgaste acoplados sem dupla penalização; persistência e desempenho. |
| v0.7.9 — Racecraft Quality | Consolidar as seis versões anteriores, ajustar interações e balancear risco e ritmo; proteger estratégia, ordens manuais e desempenho. | Corridas representativas com múltiplas seeds, testes de batalha e tráfego, dados de CPU/memória e inspeção visual quando disponível. |

## Fase 5 — Realismo mecânico, esportivo e estrutural

| Versão | Objetivo, entregáveis e dependência | Evidência esperada |
|---|---|---|
| v0.8.0 — Mechanical Reliability & Damage | Componentes com identidade, desgaste, temperatura, quilometragem e confiabilidade; motor V8, câmbio, elétrica/hidráulica, freios, KERS/DRS, asas, assoalho, suspensão e pneus; falha gradual, dano, reparo, abandono e histórico. Base: RNG v0.6.8, dinâmica v0.7.2 e fábrica v0.6.7. | Falhas condicionadas a causas reais, sem roteiro arbitrário; deterioração e reparos consistentes; inventário e histórico persistentes; casos de abandono e corrida sem falhas. |
| v0.8.1 — Race Control Intelligence | Máquina de estados da direção de prova: amarelas, azuis, vermelhas, Safety Car, neutralização e relargada; detecção de perigo e incidentes; comunicação e coordenação estratégica. Base: incidentes e falhas v0.8.0. | Transições legais, restrição de ultrapassagens, retomada consistente, fila de SC sem deadlock e estratégias reagindo aos eventos reais; sem VSC na temporada de 2012. |
| v0.8.2 — Sporting Regulations | Evoluir regras de 2012 verificadas em documentação histórica: limites de pista e vantagem, colisões/defesa, bandeiras, pit lane, penalidades, grid, pneus, parque fechado, classificação e desclassificação. Base: v0.8.1. | Casos positivos/negativos por regra, eventos auditáveis, penalidades sem duplicação, resultado final consistente; não transportar regulamento moderno para 2012. |
| v0.8.3 — Engineering & Factory Evolution | Integrar departamentos de engenharia, projetos, custos, prazos, fabricação, instalação e feedback de pista; usar componentes persistentes da Living Factory, telemetria e confiabilidade reais. Base: v0.6.7, v0.7.2 e v0.8.0. | Ciclo projeto–produção–instalação–pista–feedback funcional, orçamento/estoque coerentes, sem upgrades instantâneos abstratos ou duplicação de sistemas. |

## Fase 6 — Engenharia profunda e fábrica inteligente

| Versão | Objetivo, entregáveis e dependência | Evidência esperada |
|---|---|---|
| v0.8.4 — Individual Component Engineering | Componentes e revisões individuais: geometria/parâmetros técnicos simplificados, metas, compromissos de desempenho/confiabilidade/custo, compatibilidade e rastreabilidade. Evoluir modelos existentes, não substituir catálogo sem necessidade. | Duas revisões da mesma peça têm identidades e efeitos distintos; instalação compatível, efeitos físicos rastreáveis, saves antigos preservados. |
| v0.8.5 — Manufacturing & Production Planning | Ordens de produção, capacidade por oficina, materiais, mão de obra, prioridades, filas, prazos, custo e estoque; reservas e impedimentos reais. | Conservação de recursos, capacidade respeitada, conclusão/cancelamento sem duplicar itens ou despesas; simulação diária reproduzível. |
| v0.8.6 — Engineering Prototypes | Protótipos versionados, hipóteses de projeto, incerteza técnica, iteração, falha e custo de oportunidade; decisões de aprovar, revisar ou abandonar. | Protótipo não instalado não altera desempenho; resultado rastreável e reproduzível; prazo/custo e consumo de recursos corretos. |
| v0.8.7 — Component Testing & Validation | Ensaios virtuais e testes de pista permitidos pelo período: protocolos, dados, comparação, limites, aprovação e rejeição de peças. | Métricas, condições e revisões registradas; testes capazes de detectar regressões conhecidas; ausência de aprovação automática sem evidência. |
| v0.8.8 — Factory-to-Track Correlation | Correlacionar previsões de engenharia, medições e feedback dos pilotos com desempenho observado; incerteza do modelo e aprendizado técnico. | Comparação em condições equivalentes, erro de previsão registrado, melhoria de conhecimento sem ganho físico gratuito; evitar feedback circular e informação futura. |
| v0.8.9 — Quality Control & Reliability Management | Inspeção de fabricação, lotes, tolerâncias, defeitos, retrabalho, desgaste, manutenção e rastreabilidade de componentes; integrar v0.8.0 e v0.8.5. | Peça rejeitada não é instalada como aprovada; custos e recursos contabilizados; confiabilidade condicionada à qualidade e uso; histórico persistente. |
| v0.9.0 — Technical Staff Intelligence | Competências e personalidade dos responsáveis por engenharia, aero, mecânica, produção e qualidade; autonomia configurável, alocação de trabalho, decisões justificadas e colaboração com Soul Staff. | Staff afeta decisões, prazos e qualidade de forma causal e limitada; autoridade manual preservada; equipes rivais usam regras equivalentes; resultados registrados. |

As sete versões da Fase 6 são uma decomposição progressiva da engenharia:
projeto individual → capacidade produtiva → protótipo → ensaio → correlação
com pista → qualidade/confiabilidade → inteligência técnica. Preservar a
possibilidade de revisar ou abandonar um projeto, nunca transformar a fábrica
em simples compra de pontos de melhoria.

## Escopo posterior, sem numeração aprovada

Manter no planejamento Soul Driver (personalidade, relações, confiança e
feedback), Soul Staff (competências, autonomia, contratos e relações),
mercado de pilotos e funcionários, academia, patrocínios, finanças, economia,
gestão autônoma de rivais, Career Desk, carreira multitemporada, Simulation
Mode manual/assistido/automático e Hall da Fama. Preservar também HUD, mapa
2D, corrida 3D, Diretor TV, telemetria, acessibilidade, performance e
distribuição PC conforme Plano Mestre Unificado 2.0. Não atribuir versões a
esses itens nesta revisão.

## Expansão Motorsport Universe — estudo PitWall Racing (02/12/2026)

Escopo documental complementar: preservar as 45 versões numeradas, 120 IDEA, 198 REF e Hyper independente. Não interromper homologações esportivas. IDs MU são blocos de planejamento, não releases nem novos IDs Foundation.

### Integração nas versões existentes

| Versão | Complemento sem duplicação | Gate |
|---|---|---|
| v0.8.3 | Instalações especializadas e custos de projetos; integrar Living Factory | Capacidade e custos reais, sem bônus arbitrários |
| v0.8.5 | Planejamento de capacidade, reservas, pessoal, materiais e dependências | Sem sobrealocação ou duplicação; auditar factory_slot_reservations_0924_test.gd |
| v0.8.6–0.8.7 | Protótipos versionados e instalações de ensaio | Protótipo não instalado não altera desempenho |
| v0.8.8 | Correlação de testes: previsão, observação, realidade e incerteza | RMSE, viés e condições equivalentes; sem informação futura |
| v0.8.9 | Controle de qualidade, lotes, rejeição e retrabalho | Peça rejeitada não instalada |
| v0.9.0 | Autonomia técnica e alocação com Soul Staff | Autoridade manual preservada |

Desenvolvimento do próximo carro depende de transição multitemporada. Auditoria financeira avançada depende do livro contábil; manter adaptador do orçamento legado até sua integração.

### Sequência futura por dependências (sem numeração de release)

| ID | Entrega | Dependências e aceitação |
|---|---|---|
| MU-01 | Auditoria ant duplicação dos seis repositórios | Inventário com SHA, módulos, fontes oficiais, estados EXISTING/PARTIAL/EXPERIMENTAL/MISSING/UNKNOWN |
| MU-02 | Identidades estáveis, comandos e eventos | MU-01; Foundation; IDs únicos, eventos ordenados e idempotentes |
| MU-03 | Calendário, scheduler e persistência | MU-02; championship_2012 e migração existente; save/load e rollback |
| MU-04 | Livro financeiro compartilhado | MU-03; orçamento legado; lançamentos reconciliados e únicos |
| MU-05 | Modo observador | MU-03; race_team_autonomy; 24 carros sem comandos humanos, observação não altera resultado |
| MU-06 | Autonomia administrativa rival | MU-04/05; rival_development; mesmas restrições de recursos |
| MU-07 | Transição persistente entre temporadas | MU-06; continuidade de pessoas, peças, contratos e caixa |
| MU-08 | Campeonatos genéricos e pirâmide automobilística | MU-07; IDEA-091/103; GP2/GP3 e regras coerentes com 2012 |
| MU-09 | Simulação multinível e de décadas | MU-08; IDEA-119; L3 headless equivalente ao visual, níveis reduzidos calibrados |
| MU-10 | Geração de novos talentos | MU-08; IDEA-092; população sustentável, scouting imperfeito |
| MU-11 | Progressão entre categorias | MU-10; IDEA-093/094; elegibilidade, vagas e contratos |
| MU-12 | Aposentadorias contextualizadas | MU-11; IDEA-095; idade, motivação, oportunidades, histórico |
| MU-13 | Mercado global compartilhado | MU-04/10; staff_market_0648 e staff_contracts; pessoas únicas |
| MU-14 | Empresários de pilotos | MU-13; representação e interesses contratuais rastreáveis |
| MU-15 | Ofertas simultâneas | MU-14; reservas de vagas e recursos, resolução determinística |
| MU-16 | Pré-contratos | MU-15; assinatura separada da vigência, sem conflitos |
| MU-17 | Cláusulas contratuais | MU-16; condições tipadas e verificáveis |
| MU-18 | Comissões de negociação | MU-14/17/04; pagamentos idempotentes |
| MU-19 | Mercado autônomo de STAFF | MU-17/18; Soul Staff; orçamento, retenção e necessidades reais |
| MU-20 | Desenvolvimento do próximo carro | MU-07; v0.8.3–0.9.0; capacidade compartilhada e regras por temporada |
| MU-21 | Auditoria financeira de projetos | MU-04/20; orçado x realizado e reconciliação |
| MU-22 | Proprietários e acionistas | MU-04; participações somam 100%, empresa distinta da equipe |
| MU-23 | Dívidas e investimentos | MU-22; juros, aportes, passivos e caixa reconciliados |
| MU-24 | Valorização de escuderias | MU-23; risco, patrimônio e fluxos estimados |
| MU-25 | Compra e venda de equipes | MU-24; IDEA-098/099; aquisição atômica, histórico preservado |
| MU-26 | Falência e recuperação | MU-23/25; IDEA-097; reestruturação e consequências persistentes |
| MU-27 | Entrada de novas equipes | MU-08/26; IDEA-096; grid variável auditado, 24 carros em 2012 preservados |
| MU-28 | Notícias baseadas em eventos | MU-02; projeções de fatos confirmados |
| MU-29 | Redes sociais fictícias | MU-28; perfis representativos offline, sem efeito físico direto |
| MU-30 | Rivalidades persistentes | MU-02; Soul Driver/Staff, IDEA-061/068; memória causal sem velocidade artificial |
| MU-31 | Histórico automobilístico | MU-03/07; IDEA-104/105; índices e arquivo separado de replays |
| MU-32 | Editor de temporadas | MU-08; Foundation IDEA-106–111; regras e referências validadas |
| MU-33 | Pacotes de conteúdo | MU-32; apex_content_registry/apex_modding; manifestos, hashes, licenças e importação segura |
| MU-34 | Homologação integrada | MU-09–33; carreiras contínuas de 1/5/10/20/50 temporadas com nível declarado; 100 opcional |

Blocos independentes podem avançar quando suas dependências estiverem prontas (notícias, rivalidades, histórico, editor), sem esperar toda a gestão empresarial. Uma funcionalidade principal por PR; decompor blocos compostos conforme auditoria. Não renumerar versões existentes.

### Arquitetura, otimização e testes

APEX-Simulation controla estado jogável; Core 2 é autoridade esportiva; Hyper experimental independente; Foundation mantém schemas, conteúdo, proveniência e contratos de persistência; Engineering Lab pesquisa e calibra; Asset Factory fornece recursos homologados; Lab Hub orquestra evidências sem dependência obrigatória no jogo offline. Não criar novos repositórios. Comandos validados, transações atômicas, snapshots e diário de eventos; UI e notícias são projeções. Uma fonte oficial por pessoa, equipe, contrato, peça, projeto e dinheiro.

Scheduler por eventos/dias/sessões, filas de prioridade, índices por ID, dirty flags, cache limitado, histórico sob demanda, snapshots incrementais. Paralelismo somente em tarefas independentes com seeds por sessão e consolidação estável após equivalência. L0 agregado, L1 sessão, L2 volta, L3 motor oficial; renderização independente. Metas exploratórias: 2.000 pilotos, 5.000 staff, 30 campeonatos, 200 equipes, 100.000 componentes históricos; medir antes de fixar limites CPU/RAM/save.

Preservar AGENTS.md: FAST + APEX Test Lab + regressões direcionadas; FULL e stress pesado apenas por solicitação explícita. Testar IDs, contratos, contabilidade, capacidade, componentes, grid, migração, determinismo, notícias e conteúdo. career_0667_20_season_data_stress.gd cobre campeonatos administrativos isolados, não carreira contínua nem 400 GPs completos. Registrar SHA, seeds, nível esportivo, tempo, memória e PASS/FAIL/NOT_RUN/INCONCLUSIVE/BLOCKED. Nenhuma implementação ou benchmark nesta revisão documental.

## APEX Hybrid Simulation Engine — auditoria e trilha experimental (03/12/2026)

Auditoria estática de main: árvores Git APEX-Simulation 0c282db61ce011596bde132d030dcaea9b89547a, Hyper d1c853c07a1c8b55c9c204c144bbc846a083d12e, Engineering Lab b4e2aa8ef50ee37fb7d7e97f9722e1dfbe6f0aa4 (identificadores de árvore, não commits). Nenhuma execução nova, promoção ou alteração de motor. Evidências históricas não são benchmark atual.

### Evidência e riscos

- Core 2: scripts/core/race_replay_0660.gd (blob auditado via main), STEP=0.20, comandos ordenados por tick/sequence antes de race.step(STEP), hash por tick no caminho de gravação/verificação; replay valida STEP e runtime. scripts/race_engine.gd L696–706 aceita até 4s por chamada, subdivide em até 0.20s, admite residual: auditar todos os chamadores e não confundir chamadas diretas com sessão fixa de 5 Hz. L708–754 clima, snapshot congelado e cópia superficial; preservar contrato de não mutação de membros aninhados. main.gd L765–827 interpola ticks adjacentes, orçamento interativo 12ms e limite 16 ticks; backlog limitado reduz aceleração efetiva, não salta ticks esportivos. Auditar contadores ligados a 0.2s, RNG, ordem de comandos, pit e eventos antes de alterar frequência.
- race_space_0655.gd L104–108,197–207: laços aninhados/iterativos candidatos a perfil; L272–300 já evita ordenação redundante e cacheia limites por tick. Não reimplementar otimizações existentes.
- qa/profiler_0657/benchmarks_summary.json: histórico v0.6.5.7, i5-7500, 24 carros, 3 voltas, seed 6557, headless. Medianas base seco 6.398326s e chuva 7.120829s; hashes iguais dentro de cada clima entre base/off/on. Repetição 0 profiler ON: overtaking 2668.673/3111.570ms, snapshot 1533.159/1567.719ms, pace/thermal/DRS/KERS 1101.081/1180.370ms (seco/chuva). Escopos inclusivos podem sobrepor; não somar como tempo exclusivo. Priorizar novo perfil de racecraft, snapshot, hash/replay, alocações e fronteira nativa.
- Hyper: game/experimental/apex2/simulation_kernel.gd STEP_MS=200, clock_ms=tick*STEP_MS, progresso inteiro com resto, IDs ordenados, comandos antes de movimento. Integrador v1 explicitamente cinemático, não física competitiva. hyper/kernel.gd herda passo, estratégia por intervalo padrão 50 ticks (10s), cursor meteorológico; hyper2/kernel.gd amostra erros por seed/car/tick/canal e ordena tráfego. indexed_queue.gd já indexa comandos; avaliar reaproveitamento, não duplicar. Investigar contato/TOI e substeps existentes antes de prototipar. Inteiros não provam determinismo integral (há operações float).
- Engineering Lab: simulation_foundation.py valida tick_ms 1–1000, até 10000 ticks e workload limitado; simulation_runner.py integra carros longitudinais sintéticos independentes e compara replay racional; simulation_events.py cursor causal por tick, não DES que salta tempo; simulation_competition.py limita comparação a 240 ticks. Não equivalem ao motor oficial.
- Native Core: docs/APEX_0723_NATIVE_CORE_BENCHMARK.md registra head histórico dfa5f01: scalar micro Linux/Windows 0.868x/0.869x; batch24 5.290x/4.431x; batch240 5.920x/4.837x. Macro Linux scalar sem divergência nos sete cenários, redução negativa 0.19–1.01%; Windows macro NOT_RUN. Batch não integrado/medido no motor. Manter gates existentes: micro >=2x incluindo fronteira, macro mediana >=10% redução, P99 <=1.05x, RSS <=1.10x, equivalência exata. Não promover scalar.

### Trilha H — destinos existentes, sem novas versões numeradas

| ID | Escopo incremental | Destino/dependência |
|---|---|---|
| H01 | Inventário de chamadores, relógios, timers, RNG, replay e contratos | Native Core research v0.7.2.1 como referência histórica; MU-01/02; não reabrir versão |
| H02 | Perfil atualizado por fase, alocação, hash e CPU; baseline 5Hz | Native Core benchmark v0.7.2.3 como referência; FAST/Test Lab |
| H03 | Contrato de relógio inteiro por tick e ordem de fases; adaptador legado | MU-02/03; H01; preservar STEP e formato legado |
| H04 | Multi-Rate experimental: manter física 5Hz, testar cadências de IA lenta e invalidação por evento | Hyper isolado; H02/03 |
| H05 | Inteligência esportiva acionada por eventos (chuva, pit, bandeiras, ordens) | H04; preservar reação no tick correto e regras de 2012 |
| H06 | Índice espacial circular, vizinhos e broad phase com desempate por ID | H02; race_space existente; comparar com busca exaustiva |
| H07 | SoA/buffers tipados e reutilização de snapshots | H02/06; preservar fronteira de save/replay |
| H08 | Substeps determinísticos 2/4/8 dentro de 200ms, TOI e convergência | Hyper/Engineering Lab; H03/06; auditar contact_toi e kernels existentes |
| H09 | C++ em lote somente para gargalo medido | Native Core v0.7.2.2–4 como contratos existentes, H07; fallback GDScript |
| H10 | Jobs independentes com snapshot imutável, redução ordenada e RNG por canal | H07/09; sem paralelizar mutação compartilhada |
| H11 | DES administrativo, fila por (tempo, prioridade, sequência, ID), cancelamento idempotente | MU-03/04; um scheduler, não criar outro |
| H12 | L0 agregado/L1 sessão/L2 volta/L3 oficial | MU-09; calibrar estatisticamente níveis reduzidos, fixar nível antes da sessão |
| H13 | Benchmark híbrido e validação de convergência | H04–12 conforme dependências; evidência por candidato |
| H14 | Integração seletiva e rollback | H13; autorização explícita e gates Native Core/AGENTS.md |

H01/H02 podem iniciar como auditoria sem interromper homologações. H11/H12 são trabalho compartilhado MU, não entregas duplicadas. H09 não cria uma segunda iniciativa Native Core. Hyper permanece independente e nenhuma promoção é automática.

### Protocolo experimental

Comparar baseline 5Hz com 10/20/40Hz internos (2/4/8 substeps), sem multiplicar comandos, RNG, desgaste, combustível ou eventos por número de substeps. Frequências de IA candidatas 1/2.5/5Hz, reação imediata a eventos no tick autoritativo. Usar tempos físicos em vez de contadores implicitamente dependentes de frequência somente em revisão experimental. Substeps sincronizados para carros interagentes; detecção de cruzamento/TOI, conservação, convergência contra referência refinada. Não usar FPS ou wall-clock para escolher passo esportivo. Preservar RNG legado; novos canais determinísticos apenas em revisão explícita. Ordem: comandos, ambiente, snapshot, propostas, resolução conjunta, commit, eventos/hash; confirmar ordem real antes de refatorar.

Matriz proposta: Monza/Silverstone/Spa/Singapura/Mônaco, seco/chuva/transição, múltiplas seeds, largada, disputas, retardatários, BOX V21, double stack, replay seek, save/load, 1x/4x/16x/32x/64x e headless. Medir mediana/P95/P99 por tick, CPU, RSS, alocações, velocidade efetiva, custo de hash, primeira divergência e eventos ordenados. Otimizações semanticamente equivalentes exigem hash exato; mudanças físicas exigem nova revisão, replay legado intacto, convergência e critérios esportivos pré-fixados, não igualdade artificial com física antiga. Não confundir 64x solicitado com atingido. FAST + Test Lab + regressões direcionadas; FULL e stress pesado apenas por solicitação explícita. Nenhum benchmark novo executado: NOT_RUN. Gargalos atuais ainda não medidos; candidatos não homologados.

## Protocolo de entrega e validação aplicável a cada versão

1. Conferir a main, AGENTS.md, o código real e a implementação anterior; o
   roadmap não substitui auditoria do repositório.
2. Definir o problema, a fronteira da versão, dependências, invariantes e
   critérios mensuráveis antes de escrever código. Uma funcionalidade principal
   por versão; não duplicar sistemas existentes.
3. Trabalhar em PR própria. Preservar saves, revisões de replay, determinismo,
   ordens manuais (incluindo BOX V21), arquitetura modular e regras de 2012.
4. Exigir FAST + APEX Test Lab + regressões direcionadas no SHA exato,
   conforme AGENTS.md (política vigente de 23/11/2026 e complementos).
   Usar casos reais e múltiplas sementes quando necessários; selecionar
   cenários e comparações de desempenho proporcionais ao risco.
5. FULL, matriz 20/180, endurance, benchmarks pesados e runner pessoal
   NÃO são condições universais de merge e não serão acionados automaticamente.
   Homologação ampliada somente por solicitação explícita do responsável;
   sem evidência essencial, não integrar.
6. Registrar resultados PASS/FAIL/NOT_RUN/INCONCLUSIVE/BLOCKED, limites e
   riscos. Não confundir logs, presença de ferramentas, skip ou benchmark
   headless com prova de jogabilidade, FPS/GPU ou release.
7. Atualizar changelog/documentação, preservar rollback e separar merge de
   código de publicação de binários. Não publicar sem autorização e validação.

O detalhamento anterior foi preservado como escopo de referência, não como status atualizado de implementação. A tabela inicial da main tem precedência para estados. Esta atualização documental não modifica AGENTS.md, versão do jogo, código esportivo, RNG, fixtures, assets, saves ou replays e não cria releases.

## Integração com Foundation — 198 referências e 120 possibilidades

A [matriz completa](APEX_ROADMAP_FOUNDATION_198_120.md) vincula cada IDEA ao destino primário e preserva as 198 REF com estados e vínculos originais. Core 2 e Hyper continuam linhas distintas. A lista abaixo integra o catálogo ao planejamento existente: itens históricos/integrados são pontos de auditoria, não promessa de reimplementação; itens futuros sem número são reservas de escopo. Nenhuma das 45 versões numeradas é removida ou renumerada.

| Destino | IDs e escopo de auditoria/planejamento |
|---|---|
| 0.7.0 | IDEA-001 Curva de torque do motor; IDEA-002 Curva de potência; IDEA-003 Relações de marcha; IDEA-004 Troca de marchas e perda de aceleração; IDEA-010 Arrasto aerodinâmico |
| 0.7.0.1 | IDEA-005 Massa do combustível |
| 0.7.1 | IDEA-006 Centro de gravidade; IDEA-007 Distribuição de peso; IDEA-008 Transferência de carga longitudinal; IDEA-009 Transferência de carga lateral; IDEA-015 Limites de aderência combinada; IDEA-020 Variação de aderência por setor |
| 0.7.2 | IDEA-011 Carga aerodinâmica; IDEA-012 Sensibilidade à altura do carro |
| 0.8.0 | IDEA-013 Desgaste térmico dos freios; IDEA-019 Perda de desempenho por danos; IDEA-084 Ordens de reparo; IDEA-085 Histórico individual de componentes; IDEA-086 Desgaste acumulado |
| 0.7.7 | IDEA-014 Bloqueio de rodas; IDEA-034 Retorno seguro à trajetória; IDEA-036 Erros de frenagem; IDEA-037 Erros de aceleração; IDEA-038 Escapadas e recuperação |
| 0.7.8 | IDEA-016 Pressão e temperatura dos pneus; IDEA-017 Degradação por composto; IDEA-018 Graining e blistering |
| 0.7.3 | IDEA-021 Trajetória ideal contínua; IDEA-023 Ápice antecipado ou tardio; IDEA-024 Escolha inteligente de corredor; IDEA-027 Contra-ataque na saída; IDEA-032 Gerenciamento de trens de DRS |
| 0.7.4 | IDEA-022 Pontos individuais de frenagem |
| 0.7.5 | IDEA-025 Ultrapassagem por dentro; IDEA-026 Ultrapassagem por fora; IDEA-030 Disputas entre três carros; IDEA-033 Avaliação de espaço físico; IDEA-040 Risco de contato contextual |
| 0.7.6 | IDEA-028 Defesa antecipada; IDEA-029 Defesa sem mudanças excessivas |
| 0.8.1 | IDEA-031 Reconhecimento de retardatários; IDEA-052 Reação estratégica ao Safety Car; IDEA-053 Reação às bandeiras vermelhas |
| Futuro — Soul Driver / Soul Staff | IDEA-035 Pressão psicológica durante duelos; IDEA-056 Confiança dos pilotos; IDEA-057 Motivação; IDEA-058 Moral; IDEA-059 Fadiga; IDEA-060 Relacionamento com engenheiros; IDEA-061 Rivalidades internas; IDEA-062 Preferências de acerto; IDEA-063 Percepção imperfeita dos pneus; IDEA-064 Iniciativa para pedir pit stop; IDEA-065 Pedidos de ultrapassagem ao companheiro; IDEA-066 Discordâncias estratégicas; IDEA-068 Memória de acontecimentos; IDEA-069 Treinamento especializado; IDEA-070 Lealdade contratual |
| 0.6.6.9.17.4 | IDEA-039 Largadas individuais |
| Futuro — Virtual Strategy Engineer / Pit Wall | IDEA-041 Simulação de estratégias alternativas; IDEA-042 Projeção de undercut; IDEA-043 Projeção de overcut; IDEA-044 Tráfego previsto na saída dos boxes; IDEA-045 Janelas de pit stop; IDEA-046 Probabilidade de chuva; IDEA-047 Precisão meteorológica variável; IDEA-048 Planejamento de stints; IDEA-049 Coordenação de double stack; IDEA-050 Análise de vida útil dos pneus; IDEA-051 Recomendação de conservação; IDEA-054 Memória de decisões estratégicas; IDEA-055 Relatório de erro do estrategista |
| 0.6.6.9.22 | IDEA-067 Comunicação dos engenheiros |
| 0.8.4 | IDEA-071 Projetos individualizados de componentes; IDEA-072 Desenho técnico |
| 0.8.6 | IDEA-073 Prototipagem; IDEA-074 Simulação de engenharia |
| 0.8.7 | IDEA-075 Túnel de vento abstraído; IDEA-076 Testes de bancada; IDEA-077 Testes em pista; IDEA-090 Homologação por regulamento |
| 0.8.8 | IDEA-078 Correlação de resultados |
| 0.8.5 | IDEA-079 Aquisição de matérias-primas; IDEA-080 Máquinas de fabricação; IDEA-081 Capacidade de produção |
| 0.8.9 | IDEA-082 Controle de qualidade; IDEA-083 Peças rejeitadas |
| Futuro — Logística e fornecedores | IDEA-087 Fornecedores externos; IDEA-088 Logística entre fábrica e circuito; IDEA-089 Contratos de fornecimento; IDEA-100 Fornecedores de motores |
| Futuro — Academia e mercado de pilotos | IDEA-091 Categorias de formação; IDEA-092 Academia de pilotos; IDEA-093 Empréstimos de pilotos; IDEA-094 Pilotos reservas; IDEA-095 Aposentadorias |
| Futuro — Universo e carreira multitemporada | IDEA-096 Entrada de novas equipes; IDEA-097 Falência de equipes; IDEA-098 Compra de escuderias; IDEA-099 Mudança de identidade; IDEA-102 Reputação internacional; IDEA-103 Mudanças de regulamento; IDEA-104 Histórico de recordes; IDEA-105 Hall da Fama |
| Futuro — Finanças e patrocínios | IDEA-101 Contratos de patrocínio |
| Futuro — Editores e modding | IDEA-106 Editor de circuitos; IDEA-107 Editor de regulamentos; IDEA-108 Editor de equipes; IDEA-109 Editor de pinturas |
| Futuro — Dados e validação de conteúdo | IDEA-110 Banco de dados versionado; IDEA-111 Validação de conteúdo |
| Futuro — Persistência e recuperação | IDEA-112 Compressão de saves; IDEA-120 Recuperação de saves corrompidos |
| 0.6.8 | IDEA-113 Replay determinístico |
| 0.7.9 | IDEA-114 Simulação headless; IDEA-115 Testes de regressão |
| 0.7.2.3 | IDEA-116 Benchmark automatizado |
| Futuro — Apresentação 2D/3D e pipeline de assets | IDEA-117 Visualização 3D independente; IDEA-118 LOD e perfis gráficos |
| Futuro — Simulation Mode e temporada rápida | IDEA-119 Simulação rápida de temporadas |

As propostas não são 120 versões novas. O escopo definitivo de cada versão depende de auditoria, dependências, complexidade e uma funcionalidade principal por incremento. Os catálogos são preservados na Foundation. Fontes e licenças ainda não revalidadas; nenhuma implementação ou homologação funcional foi realizada nesta PR documental.
