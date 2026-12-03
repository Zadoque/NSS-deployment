# PROMPT PARA CODEX — Auditoria de aderência à RFC-NSS-001 v1.7

Execute uma **auditoria read-only** nos cinco repositórios, comparando código, contratos e testes reais com a RFC. Não edite, não crie commits, não execute migrações de produção e não leia dados pessoais desnecessários.

1. Verifique P-01..P-20, T-01..T-09, DT-02..DT-13, DEC-ESP-01..07 e UXN-01..28.
2. Verifique os 32 achados AUD, os TST-AUD/ESP/PROT/UXN e os 44 achados de UX da matriz.
3. Trace rotas HTTP reais, middleware RBAC, migrations PostgreSQL, pipeline animal/humano, front e infra.
4. Separe: comprovadamente atendido, parcialmente atendido, não atendido, não verificável e não aplicável.
5. Para cada achado registre fonte normativa, arquivo/linha/commit, reprodução, impacto, severidade, teste e remediação mínima.
6. Avalie efeitos de fronteira (senha, grants, último Chefe, cache, dados pessoais, fonte Gold, upload, publicação/despublicação, sessões e e-mails).
7. Registre testes realmente executados e falhas de permissão/acesso. Não alegue que auditoria estática prova produção segura.
8. Entregue matriz ordenada por severidade e dependência, com plano por PR e gates GOV-01..07.
