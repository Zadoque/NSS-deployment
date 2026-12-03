# Convenções HTTP e segurança compartilhadas

A RFC NSS v1.7 é a autoridade funcional. O contrato HTTP completo fica em [`../openapi-nss-v1.7.yaml`](../openapi-nss-v1.7.yaml); a CI confere integridade, tags e diferenças de cobertura em relação ao inventário Java.

- A API permanece no prefixo `/api/v1`; 1.7 é versão documental da release.
- Erros usam `application/problem+json` e não expõem stack traces nem dados pessoais.
- Autorização é validada no backend e falha fechada; o frontend não é autoridade.
- Operações críticas usam `Idempotency-Key` conforme a RFC. Repetição equivalente retorna a operação persistida; corpo divergente conflita.
- Paginação usa `page`, `size`, `totalElements`, `totalPages` e `hasNext`; conteúdo público limita `size` a 20.
- Exportação agregada aplica as regras da RFC para grant, cobertura, metadados e proteção contra CSV formula injection.

A tag `Auditoria` cobre a atividade da própria conta: somente eventos sanitizados do principal autenticado. A RFC proíbe expor hashes, tokens ou IPs sem necessidade; a leitura de auditoria global é sujeita a finalidade explícita e registro.
<!-- openapi-operationIds: GET_api_v1_audit_events, GET_api_v1_me_activity -->
