# Arquitetura integral e limites dos módulos

## Repositórios e propriedade das mudanças

| Componente | Repositório de referência | Responsabilidade | Invariante |
|---|---|---|---|
| Frontend React/TypeScript | NSS-front-end | Portal, formulários, visualizações, estado e cache IndexedDB | UI não concede permissões; mapas exigem API protegida |
| API Java/Spring | Site-Sala-de-Situa-o-de-Saude-Java | Autenticação, RBAC/grants, CMS, clínicas, boletins, emails, uploads e APIs | Fonte autoritativa da autorização atual, validação do servidor |
| Pipeline Python | NSS-pipeline | SINAN nacional, CNES, IBGE, ESPORO e Bronze→Silver→Gold→Load | Fontes e proveniência versionadas; fontes animais separadas |
| PostgreSQL/migrations | NSS-database | Contrato de schemas, DDL, índices, migrations e dados persistidos | Um proprietário de migrations; não executar SQL de referência |
| Deployment | NSS-deployment | Compose/segredos por ambiente, TLS, Redis, backups, observabilidade, integração | Não alterar produção sem gate explícito |

## Domínios lógicos

- **Identidade e autorização:** users existentes, roles, grants humano/animal, vínculos de clínica/município, versionamento e revogação.
- **Editorial e institucional:** posts/revisões JSONB, assets, boletins, sobre/equipe, publicação e epoch cache.
- **Epidemiologia humana:** SINAN nacional e dados de notificação conforme `DT_NOTIFIC`; CNES e geometrias só quando sustentados pela fonte humana.
- **Epidemiologia veterinária:** ESPORO histórica e clínica separadas, Campos dos Goytacazes, somente município; `Data da Notificação` na fonte histórica; idade NI sem imputação.
- **Operacional:** notificações, clínicas N:M, uploads municipais controlados, outbox, idempotência, audit trail, processamento seguro de arquivos.

## Fronteiras e consistência

1. PostgreSQL é autoritativo para identidade, permissões, estado editorial e publicação corrente; Redis não decide sozinho acesso.
2. Redis sessão, rate limit, analytics e cache público têm responsabilidades e políticas distintas. Falha em Redis de limite não autoriza autenticação sem quota.
3. API mantém `/api/v1` e aliases comprovados sem ruptura silenciosa; o OpenAPI v1.6 do pacote é **baseline proposto**, não prova de implementação.
4. Dados sintéticos do protótipo não são publicados em banco ou cache reais.
5. Auditoria, persistência de evento e outbox ocorrem no commit da operação sempre que o requisito exigir atomicidade.
6. Cache editorial é invalidado por epoch; analytics por fingerprint de snapshot publicado e escopo de usuário/fonte.
7. Geometria geográfica não é métrica epidemiológica: controles e legendas devem identificar a granularidade e proveniência dos fatos.

## Fluxo de autorização

`Requisição → validação de sessão e accountVersion → consulta de vínculo, papel/grant e escopo atual → regra do recurso → resposta/efeito auditado`.

Um frontend ocultar botão não constitui autorização. Revogação de papéis/grants/vínculos deve aumentar revisão autoritativa no mesmo commit; a nova requisição não pode reutilizar direitos antigos do JWT/cache.

## Fluxo de publicação de dados

`Fonte → Bronze imutável/restrita → Silver normalizada e rastreável → Gold segregada por fonte → Load/ponteiro atômico → metadados/fingerprint → API autorizada → frontend/table/mapa com estados de cobertura`.

O Java não soma Gold histórica e clínica por conveniência; só uma decisão aprovada de reconciliação interfonte poderia alterar a semântica. Um erro de ingestão não pode produzir uma publicação parcialmente visível.
