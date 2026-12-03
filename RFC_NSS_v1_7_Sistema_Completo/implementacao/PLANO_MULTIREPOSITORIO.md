# Plano executável de implementação por dependências

O plano amplia o sequenciamento Entrega 0–4 da RFC v1.6 e introduz critérios de UX v1.7 **sem ampliar indevidamente o escopo clínico, cartográfico ou comercial**. Cada avanço depende de branches atuais, testes e evidências dos cinco repositórios no ambiente autorizado.

| Fase | Repositórios principais | Entregáveis | Gates mínimos |
|---|---|---|---|
| 0 — Integridade e fontes | pipeline, database, deployment | Baseline reprodutível; Gold ESPORO exclusivamente municipal; linhagem; migrations isoladas | TST-ESP, reconciliação e regressão SINAN |
| 1 — Identidade e regras | Java, database, frontend | Nove papéis, grants independentes, sessão, convites, solicitações, auditoria, step-up | TST-AUD-001..010, 019 e 020 |
| 2 — Portal público e UX | frontend, Java, database | Navegação mobile-first, login/2 etapas, notícias, boletins, marca, Sobre, equipe | UXN-01..12, 15, 20..23, 25 e 28; teste de leitores de tela |
| 3 — Operação municipal/veterinária | Java, database, pipeline, frontend | Gestão N:M, notificações 6 etapas, uploads e Gold clínica segregada | TST-ESP, TST-PROT, UXN-09..19/26/27, recuperação de erro |
| 4 — Publicação, observabilidade e release | todos | Outbox, PDF boletins, cache, fingerprint, backup/restore, performance, segurança | TST-AUD-011..022, release gates GOV-01..07 |

## Padrão exigido de PR

Contrato/regra da RFC → design proporcional → teste falhando → implementação mínima → teste verde local → revisão independente por risco → E2E integração → evidência → documentação → aprovação para merge/deploy conforme permissão. Nunca apresentar protótipo validado como prova de transação, armazenamento ou proteção de API.

## Ferramentas de engenharia quando disponíveis

- Superpowers (brainstorming, planejamento, TDD, depuração e verificação antes de concluir).
- Context7 para documentação compatível com versões reais.
- Graphify para análise de impacto e limites de módulos, excluindo PII/segredos.
- Skills React/Vercel para UI React e acessibilidade, sem migrar para Next.js.
- Skill de PostgreSQL para schemas/índices/transações mesmo sem Supabase.
- Revisão diferencial de segurança independente nos diffs sensíveis.
- Playwright/Chromium e axe, além de revisão manual assistiva.
- RTK/Ponytail/Caveman e Harness2 inspirado apenas quando instalados/aplicáveis; verificar ativação, não alegar integração pelo nome da ferramenta.

## Definição de pronto por requisito

Implementado em repositório atual; versionado; migration segura, reversível quando possível; API consistente; teste positivo, negativo e de concorrência; feedback/estado UI; observabilidade; evidência de acessibilidade proporcional; sem dados sintéticos em produção; revisão e aprovação de release quando pertinente. Fase concluída documentalmente não significa produção homologada.
