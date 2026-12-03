# PROMPT PARA CODEX — Implementar RFC-NSS-001 v1.7 completa por incrementos verificáveis

Você está no contexto do `NSS-deployment` e dos cinco repositórios do NSS. O pacote `RFC_NSS_v1_7_Sistema_Completo` está descompactado no workspace. Trabalhe nos branches vigentes autorizados e **não faça push, merge, deploy, contato externo ou operação em produção sem aprovação explícita**.

## 1. Ler normas e confirmar estado

Leia integralmente `README.md`, `RFC_NSS_v1_7_Completo.md`, `marca/Manual_Marca_NSS_v1_2.md`, `ux/REQUISITOS_UXN_01_28.md`, `contratos/openapi-nss-v1.6-base.yaml`, `implementacao/PLANO_MULTIREPOSITORIO.md`, `testes/PLANO_TESTES_E2E_INTEGRACAO_UX.md` e as matrizes CSV/XLSX. Leia o protótipo de `prototipo/` como **referência de UX**, não como código pronto para produção. Consulte o código real para verificar se os fatos da auditoria histórica ainda valem.

A RFC v1.7 preserva decisões P-01..P-20, T-01..T-09, DT-02..DT-13, DEC-ESP-01..07, AUD-001..032, TST-AUD/ESP/PROT e acrescenta UXN-01..28/TST-UXN-01..28. Conflitos: este documento prevalece no comportamento de interface; requisitos de segurança/dados da v1.6 permanecem. Nenhum exemplo de protótipo altera contrato de API ou dados sem discussão de impacto.

## 2. Inventário antes de modificar

Identifique repositórios, branches/SHAs reais, alterações locais, testes e ferramentas disponíveis. Crie matriz `Requisito | Repo | Arquivos | Estado real | Teste | Evidência | Risco`. Compare OpenAPI com rotas Java; descubra conflitos de migrations no NSS-database. **Não execute SQL de referência**.

## 3. Processo e ferramentas

Se Vibe Coding Toolkit estiver instalado, leia `docs/tools/README.md`, `docs/prompts/12-existing-project-setup.md` e guias aplicáveis. Comprove se cada plugin/skill/MCP está instalado, carregado e funcional antes de prometer uso. Use Superpowers, Context7, Graphify, skill PostgreSQL, React best practices, revisão de segurança, browser e avaliação de harness conforme necessidade; não copie ferramentas não aplicáveis, não mude modelos/contas nem inicie benchmarks pagos. Delegate subagentes só com contexto e arquivos verdadeiramente isoláveis.

## 4. Entregas e dependências

Execute `implementacao/PLANO_MULTIREPOSITORIO.md` por etapas. Preserve código atual, idempotência, políticas LGPD e contratos. Não pare na elaboração de plano; avance no desenvolvimento dentro das permissões e ambiente. A cada etapa: testes antes/depois, diffs, auditoria de segurança proporcional, regressões, relatório claro de limites. Não exiba dados pessoais da planilha ESPORO e não publique números sintéticos.

### Regras inegociáveis

- Mapas humanos e animais nunca são públicos; grants distintos e backend autoritativo.
- ESPORO histórica e web: município de notificação apenas, sem bairro/distrito; `Data da Notificação`, idade NI e fontes separadas; CNES não é residência.
- 9 papéis + vínculos N:M, prevenção transacional de último Chefe Geral.
- Login/primeiro acesso/pedido em 2 etapas e notificação veterinária em 6 etapas com seleção de clínica.
- Página inicial tem ações visíveis; desktop sem scroll de menu; mobile usa único menu compacto, com Escape/fechar/backdrop, sem empurrar conteúdo; links e botões com semântica.
- Formulários preferem seletores onde o domínio é fechado, endereço por busca+seleção, validação por campo, revisão e prevenção de perda.
- Notícia e boletim têm estados editoriais reais; Sobre/equipe respeitam marca v1.2 e sigla institucional ainda a confirmar.
- Publicação de dados e CMS é versionada, observável e atômica; não apresentar sucesso de operações sem confirmação real.

## 5. Verificação e saída

Execute TST-AUD-001..022, TST-ESP-001..014, TST-PROT-001..012 e TST-UXN-01..28 nos ambientes apropriados, registrando PASS/FAIL/NOT RUN. Faça checagem WCAG 2.2 AA com ferramentas automáticas + verificação manual, teste de multi-role/escopo e dados 0/NO_DATA/UNAVAILABLE/PARTIAL. Nos testes que exigirem ambiente externo, descreva a limitação sem simular sucesso.

Ao concluir entregue: commits/arquivos por repo, matriz preenchida, saída dos comandos, divergências da RFC justificadas, riscos, homologações GOV-01..07, plano de rollback e instruções de deploy aguardando autorização. Não declare conclusão se a verificação relevante não foi executada.
