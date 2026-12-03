# Contratos NSS

A RFC NSS v1.7 em `../RFC_NSS_v1_7_Sistema_Completo/RFC_NSS_v1_7_Completo.md` é o oráculo funcional. O único contrato HTTP consolidado vigente é [`openapi-nss-v1.7.yaml`](openapi-nss-v1.7.yaml); a versão do documento é 1.7 e o namespace HTTP continua `/api/v1`.

O documento v1.7 preserva a base OpenAPI herdada da RFC v1.6 e aplica os ajustes expressos pela v1.7 e pelo plano de prontidão aprovado. A cópia [histórica v1.6](historical/openapi-nss-v1.6-rfc.yaml) é imutável como referência. O [inventário do backend Java](comparison/openapi-nss-v1.7-backend-inventory.yaml) é um snapshot comparativo mantido manualmente; não é fonte normativa, não comprova paridade de DTOs ou comportamento e não substitui a verificação do OpenAPI gerado pelo Java e dos testes de integração.

## Documentos por domínio e tags OpenAPI

| Tag OpenAPI | Documento explicativo |
|---|---|
| Autenticação | [user/authentication.md](user/authentication.md) |
| Identidade | [user/authentication.md](user/authentication.md) |
| Solicitações | [user/authentication.md](user/authentication.md) |
| Clínicas | [veterinary/api.md](veterinary/api.md) |
| Veterinária | [veterinary/api.md](veterinary/api.md) |
| Epidemiologia animal | [veterinary/api.md](veterinary/api.md) |
| Epidemiologia humana | [epidemiology/human-serving.md](epidemiology/human-serving.md) |
| Municípios | [municipal/api.md](municipal/api.md) |
| Endereços | [municipal/api.md](municipal/api.md) |
| Editorial | [editorial/api.md](editorial/api.md) |
| Boletins | [editorial/api.md](editorial/api.md) |
| Institucional | [institutional/api.md](institutional/api.md) |
| Portal público | [institutional/api.md](institutional/api.md) |
| Auditoria | [shared/api-conventions.md](shared/api-conventions.md) |

Regras HTTP transversais ficam em [shared/api-conventions.md](shared/api-conventions.md); serving, publicação e reconciliação ficam em [shared/data-serving.md](shared/data-serving.md). Cada documento de domínio registra os `operationId`s cobertos. A CI valida os links locais, impede tags sem domínio, confere a lista de `operationId`s por documento e compara operações com o inventário Java.
# Compatibilidade da API

O conteúdo institucional da página Sobre é estático no React. A equipe pública
continua dinâmica em `/api/public/team`, administrada por
`/api/v1/institutional/team`. Por isso, a API v1.7 removeu somente
`GET /api/public/about` e `PUT /api/v1/institutional/about`, rotas da base v1.6
que não têm consumidores na implementação atual. O gate contratual mantém essa
lista exata e continua falhando para qualquer outra remoção histórica.
Os endpoints de equipe pública e sua administração (`GET /api/public/team`,
`GET` e `PUT /api/v1/institutional/team`) são as operações dinâmicas novas da
v1.7 que substituem a edição do conteúdo estático da página Sobre.
