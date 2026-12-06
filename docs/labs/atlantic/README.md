# Atlantic UI Lab — 0.3.4 R1 (referência experimental)

Este diretório preserva o protótipo de interface e sua arquitetura candidata para discussão e futura integração nativa. A numeração do laboratório é independente da versão do jogo oficial.

## Uso

Abra `index.html` em um navegador desktop. Não depende do Godot e não é uma build jogável do simulador de corridas. A versão distribuível substitui os 24 retratos históricos incorporados por uma ilustração genérica original; as imagens privadas e o pacote original não são distribuídos aqui. Os identificadores do arquivo histórico permanecem.

## Conteúdo

- `index.html`: referência interativa com as duas paletas, central, perfis, DNA, filosofia, comunicação, fila documental, capacidade, histórico de entregas e estrutura organizacional.
- `staff_dna_registry.json`: catálogo candidato das quatro profissões iniciais.
- `organization_registry.json`: três vagas planejadas, duas novas profissões, cinco famílias compartilhadas e oito especializadas por profissão. Os dois engenheiros de corrida compartilham o catálogo profissional. Nenhum parâmetro está autorizado para o motor.

## Contrato para a próxima integração nativa

O jogo já dispõe de Soul Staff, mercado, contratos, relações profissionais e engenheiros. Não substituir essas implementações pelo estado fictício do HTML. Antes de portar, auditar responsabilidades e identificadores existentes, mapear cada candidato do catálogo para mecanismos existentes ou propostos, revisar redundâncias e preservar a autoridade da camada de carreira. A estrutura proposta não contrata pessoas automaticamente, não altera orçamento, configuração do carro, física, RNG ou decisões de corrida.

Sequência proposta: adaptar somente a estrutura e os vínculos de cargos reais do jogo; criar testes de paridade para save/load, contratos, orçamento e autoridade; depois portar os componentes visuais em pequenas revisões. A decisão de integrar candidatos do catálogo ao motor depende de auditoria e calibração. O laboratório não é fonte de notas individuais nem de comportamento calibrado.

## Evidências e limites

- Protótipo privado de origem: 1.187/1.187 verificações direcionadas históricas. Este total **não** constitui teste do arquivo distribuível nem do jogo nativo.
- Derivado distribuível: 18/18 verificações em Chromium executadas nesta revisão (duas paletas, retrato genérico e verificações de interface). Uma execução inicial falhou porque o teste consultava texto oculto na apresentação compacta; o seletor foi corrigido e a bateria foi repetida.
- SHA-256 do HTML distribuível: `17d26772173152df81ed4cef7a1127d21c8dd4bd8674b95bee3019572a8f64b9`.
- Git blob do HTML: `360a85da533c04c08779961bfb8822a1ef593f28`.
- Git blob do registro de estrutura: `f2103599832756c0a1aa6eee430b0be315f70e50`.
- Git blob do registro original de DNA: `641c75808f3d82d9dd6262b1bfcad556764f6826`.

A integração nativa, preflight do jogo, FAST do commit integrado, persistência, calibração e avaliação humana não foram realizados nesta etapa. Nenhum resultado do HTML comprova aprovação em Godot. A PR deve permanecer experimental e sem merge até revisão e validação aplicáveis conforme AGENTS.md.
