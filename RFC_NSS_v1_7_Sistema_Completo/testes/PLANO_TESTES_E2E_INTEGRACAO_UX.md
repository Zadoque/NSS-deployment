# Plano de verificação e rastreabilidade para aceite

**Ordem:** validar fonte/modelos → testes unitários → migrations PostgreSQL isolado → integrações Redis/PostgreSQL/SMTP simuladas → testes E2E navegacionais → segurança/acessibilidade → backup/restore → gate de produção.

**Base integral:** TST-AUD-001..022; TST-ESP-001..014; TST-PROT-001..012, já descritos na RFC v1.6. Os 120 critérios UX e 44 achados são rastreados por fontes CSV e XLSX; esta revisão adiciona UXN-01..28 e cenários TST-UXN-01..28.

## TST-UXN-01 — Entrada pública orientada a tarefas

- **Referência:** UXN-01; FT-001,FT-010,FT-019,FT-023,FT-034.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Acessar cada destino diretamente com teclado/toque; visitante não vê indicador epidemiológico protegido.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-02 — Navegação desktop inequívoca

- **Referência:** UXN-02; FT-012,FT-020,FT-032,FT-033,EXT-002.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** A 1440/1024 px, todos os destinos globais são acessíveis sem barra horizontal; item ativo é reconhecível.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-03 — Menu móvel contido e previsível

- **Referência:** UXN-03; FT-020,FT-034,FT-049,EXT-002,EXT-003.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** A 320/375 px, menu abre/fecha repetidamente sem duplicidade, sem perda de foco e sem colidir com gestos do SO.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-04 — Sem dependência de gestos ocultos

- **Referência:** UXN-04; FT-006,FT-020,FT-034.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Primeiro clique em ações essenciais sem descoberta acidental.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-05 — Semântica de link e botão

- **Referência:** UXN-05; FT-012,FT-019,FT-023,FT-024,FT-047.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Todos os comandos acionáveis por teclado e toque, com nome acessível.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-06 — Hierarquia e foco

- **Referência:** UXN-06; FT-002,FT-003,FT-010,FT-011,FT-012.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Teste de cinco segundos permite identificar tarefa principal; inspeção de títulos e landmarks.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-07 — Rotas, foco e histórico

- **Referência:** UXN-07; FT-034,FT-040,SW-033,EXT-002.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Teclado, browser back/forward, rota direta, 401 e 403 são navegáveis.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-08 — Controles dimensionados

- **Referência:** UXN-08; FT-020,EXT-004.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Inspeção por viewport, toque e zoom; não mascarar ação desabilitada.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-09 — Campos de escolha e texto livre

- **Referência:** UXN-09; FT-026,FT-027,FT-028,FT-029.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Formulários não aceitam valor fora da enumeração nem pedem digitação onde seleção resolveria.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-10 — Endereço pesquisado e selecionado

- **Referência:** UXN-10; FT-008,FT-027,FT-029,SW-020.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Testar digitar/selecionar, limpar, ArrowUp/Down, Enter, Escape, sem correspondência e erro externo.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-11 — Formulários mínimos e finalidade de dados

- **Referência:** UXN-11; FT-026,FT-030,SW-036.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Auditoria de campos por finalidade, privacidade e necessidade operacional.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-12 — Validação por campo recuperável

- **Referência:** UXN-12; FT-005,FT-029,FT-042,FT-043,EXT-005.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Erro com causa e correção; leitor de tela anuncia relação; reenvio não apaga preenchimento.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-13 — Fluxos progressivos e revisão

- **Referência:** UXN-13; FT-031,FT-034,FT-043,FT-044.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Cada etapa preserva dados e cada submissão tem idempotência real no servidor.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-14 — Não afirmar sucesso simulado

- **Referência:** UXN-14; FT-039,FT-040,SW-022.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Clicar Enviar no HTML não afirma dado recebido; em produção responder com protocolo real.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-15 — Estados de carregamento, vazio e erro

- **Referência:** UXN-15; FT-038,FT-039,FT-040,FT-041,SW-025.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Matriz de estados coberta com fixtures e respostas 401/403/409/422/429/503.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-16 — Proteção contra destruição acidental

- **Referência:** UXN-16; FT-021,FT-024,FT-044.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Ação destrutiva não dispara por toque acidental e mantém consistência transacional.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-17 — Permissões e escopo legíveis

- **Referência:** UXN-17; SW-031,SW-039,FT-040.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** E2E revalida acesso direto à rota/API após retirada de grant e mudança de conta.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-18 — Semântica de mapa e dados

- **Referência:** UXN-18; FT-037,FT-038,SW-033,EXT-006.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Usuário distingue zero real, sem registros, indisponível, parcial e dado sintético.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-19 — ESPORO só por município

- **Referência:** UXN-19; FT-040,SW-022,EXT-008.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Nunca exibir ponto/bairro do animal, nunca somar as duas Gold sem reconciliação.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-20 — Sobre institucional e equipe

- **Referência:** UXN-20; FT-018,FT-048,SW-036.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Sem imagem quebrada; sem logo falsificado, sem perfil público privado por default.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-21 — Conteúdo textual e microcopy

- **Referência:** UXN-21; FT-024,FT-054,FT-055,FT-056.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Revisão editorial com usuários; nenhuma informação clínica falsa.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-22 — Acessibilidade verificável

- **Referência:** UXN-22; FT-046,FT-047,FT-048,FT-049,EXT-001,EXT-002,EXT-003,EXT-004.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Verificar axe+NVDA/TalkBack, 320–1440 px, 200%/400% e usuários com deficiência.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-23 — Mobile-first sem excesso de interface

- **Referência:** UXN-23; FT-002,FT-033,FT-049,FT-050.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Reflow limpo em 320/375/768/1024/1440; sem scroll horizontal global.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-24 — Desempenho medido no sistema real

- **Referência:** UXN-24; FT-057,SW-042,SW-043,EXT-009.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Métricas coletadas em ambiente de homologação, não inferidas do HTML offline.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-25 — Pesquisa com públicos reais

- **Referência:** UXN-25; FT-001,FT-032,FT-053,SW-038.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Protocolo de testes, evidência de conclusão e correções priorizadas.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-26 — Integridade de formulários e estado

- **Referência:** UXN-26; FT-022,FT-040,SW-025,SW-031.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Refresh/sessão expirada não expõe rascunho entre contas; retry não gera duplicata.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-27 — Lista, tabela e filtros escaláveis

- **Referência:** UXN-27; FT-035,FT-037,FT-038,SW-041.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** 45 notícias em 3 páginas, busca com acentos; listas vazias com ajuda e próxima ação.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## TST-UXN-28 — Identidade e governança institucional

- **Referência:** UXN-28; FT-018,SW-036,EXT-008.
- **Preparação:** abrir tela/estado de teste com fixture segura e usar conta de perfil apropriado quando necessário.
- **Verificação:** Verificar manual v1.2, governança GOV-02 e conteúdo institucional antes de publicar.
- **Resultado:** registrar PASS/FAIL/NOT RUN, ambiente, commit e evidência; teste local do HTML não valida Java/React.

## Testes que não se encerram no HTML

- Requisições com JWT revogado e em múltiplas instâncias do Java.
- Idempotência e concorrência de envio, edição, publicação, uploads e mudanças de papéis.
- Novo fingerprint de publicação invalida cache de mapa e IndexedDB.
- PDF de boletins utiliza fonte, período e disclaimers reais.
- Acessibilidade com usuários e tecnologias assistivas, não apenas scanner automatizado.
- Métricas reais (LCP, INP, CLS, latência API) e recuperação de falhas sob rede adversa.
- PostgreSQL e objetos restaurados em host independente com manifesto/hash e RPO/RTO medidos.
