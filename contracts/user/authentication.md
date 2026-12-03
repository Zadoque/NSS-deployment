# Contrato de autenticação — NSS API v1

Status: documentação de domínio. A RFC NSS v1.7 é a autoridade funcional; o contrato HTTP consolidado está em [`../openapi-nss-v1.7.yaml`](../openapi-nss-v1.7.yaml). O inventário Java está em [`../comparison/openapi-nss-v1.7-backend-inventory.yaml`](../comparison/openapi-nss-v1.7-backend-inventory.yaml) e serve somente para comparação.

## Objetivo

Proteger o dashboard epidemiológico com sessão web baseada em e-mail/senha, access token JWT curto e refresh token revogável. A Home pode permanecer pública.

## Estado inicial do backend

O backend Java implementa Spring Security, login por e-mail/senha, Argon2, JWT Bearer, refresh rotativo e autorização por papel/grant. As rotas e códigos normativos constam no OpenAPI contratual; o inventário Java é comparativo, e divergências precisam ser revisadas conforme a RFC v1.7.

## Requisitos normativos de segurança

- Toda alteração que afete papel, grant ou vínculo incrementa `authorization_version`; uma permissão revogada não pode continuar valendo por claim antiga.
- Rotas protegidas validam a autorização corrente no PostgreSQL; falha ao consultar esse estado deve falhar fechada.
- Senhas novas têm ao menos 12 caracteres, aceitam espaços/Unicode e têm limite máximo razoável de pelo menos 64 caracteres.
- Operações críticas exigem step-up recente; a RFC estabelece janela de 5 minutos para as ações indicadas.

Esses requisitos vêm da RFC v1.7 e prevalecem sobre texto de implementação. A conformidade por operação ainda deve ser verificada nos testes do backend.

## Access token

- formato: JWT;
- transporte: `Authorization: Bearer <token>`;
- duração alvo bootstrap: 15 minutos, configurável;
- armazenamento no frontend: memória da aplicação, não persistência permanente;
- somente claims necessários à autenticação/autorização.

## Refresh token

- token opaco aleatório, não JWT;
- duração alvo bootstrap: 7 dias, configurável;
- persistência do servidor: somente hash criptográfico do token;
- associação a usuário, criação, expiração e revogação;
- rotação obrigatória a cada refresh bem-sucedido;
- token anterior revogado quando novo é emitido.

Cookie:

```text
HttpOnly
Secure
SameSite=Strict
Path=/api/v1/auth
```

O valor do refresh token nunca é exposto a JavaScript.

## Endpoints

### Login - `POST /api/v1/auth/login`

Valida e-mail/senha, emite access, cria refresh, grava hash e envia cookie. Credenciais inválidas retornam `401` sem revelar se o e-mail existe.

### Refresh - `POST /api/v1/auth/refresh`

Lê cookie, rejeita token ausente/expirado/revogado, rotaciona refresh em transação, emite novo access e atualiza cookie.

### Logout - `POST /api/v1/auth/logout`

Revoga refresh quando presente, remove cookie e retorna `204` de forma idempotente.

## Cadastro e usuários

- auto-registro público **desabilitado**;
- usuários iniciais provisionados administrativamente por mecanismo controlado;
- `/users/**` não pode ficar genericamente disponível a qualquer usuário autenticado;
- painel administrativo completo fica fora do escopo imediato.

`cargo` de negócio não deve ser aceito como autoridade de autenticação sem validação administrativa. Em evolução posterior, separar explicitamente cargo/atributo de domínio de role/authority.

## Mesma origem

Caddy apresenta Frontend e `/api/*` sob a mesma origem. Isso evita dependência de cookies cross-site e reduz configuração CORS.

## Segredos

Nunca versionar `JWT_SECRET`, senhas PostgreSQL, token ngrok, credenciais Grafana ou refresh tokens reais.

## Testes mínimos

1. login válido retorna access e cookie refresh;
2. login inválido retorna 401;
3. endpoint protegido rejeita request sem Bearer;
4. access válido permite endpoint protegido;
5. refresh válido rotaciona token;
6. refresh antigo falha após rotação;
7. logout revoga refresh;
8. dashboard não restaura sessão após logout;
9. registro público está bloqueado;
10. usuário comum não possui CRUD irrestrito sobre outros usuários.

Os testes de CI do backend aplicam o baseline oficial de `NSS-database` antes de verificar o mapeamento JPA e as rotas protegidas.
<!-- openapi-operationIds: DELETE_api_v1_users_userId_grants_permission, DELETE_api_v1_users_userId_roles_role, GET_api_public_access_requests_status, GET_api_v1_access_requests, GET_api_v1_admin_users, GET_api_v1_admin_users_invitations, GET_api_v1_auth_csrf, GET_api_v1_auth_first_access, GET_api_v1_users_me, PATCH_api_v1_admin_users_id_activation, POST_api_public_access_requests, POST_api_public_access_requests_resend, POST_api_public_access_requests_verify, POST_api_v1_access_requests_requestId_decision, POST_api_v1_admin_users, POST_api_v1_admin_users_id_password_reset, POST_api_v1_admin_users_invitations_id_cancel, POST_api_v1_admin_users_invitations_id_renew, POST_api_v1_auth_first_access, POST_api_v1_auth_login, POST_api_v1_auth_logout, POST_api_v1_auth_password_reset_complete, POST_api_v1_auth_password_reset_request, POST_api_v1_auth_refresh, POST_api_v1_auth_step_up, POST_api_v1_users_userId_grants, POST_api_v1_users_userId_roles -->
