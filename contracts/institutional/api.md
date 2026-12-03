# Portal público e conteúdo institucional

A RFC NSS v1.7 é normativa; as rotas e schemas estão no [OpenAPI contratual](../openapi-nss-v1.7.yaml).

A página Sobre é predominantemente estática e servida pelo frontend: missão, descrição, história, instituições, logos, hierarquia, metodologia, fontes, referências e links não possuem endpoint ou armazenamento administrativo no backend.

A única informação institucional dinâmica desta página é a equipe. `GET /api/public/team` retorna somente integrantes visíveis; `GET /api/v1/institutional/team` e `PUT /api/v1/institutional/team` são exclusivos de `CHEFE_GERAL`. A equipe usa revisões versionadas no JSONB existente `institutional.about_revisions.content_json`; a ordem é a ordem do array `team`. Atualizações exigem `If-Match`, registram autor e revisão, e incrementam a epoch `institutional`. Não há tabela nova nem migration para essa mudança.

Cada integrante tem identificador estável, nome de exibição, cargo, descrição opcional, fotografia opcional por `photoAssetId`, redes sociais, visibilidade e posição implícita no array. A resposta pública exclui integralmente membros ocultos. Fotografias usam o armazenamento CMS existente: fotos associadas a membros visíveis são servidas em `/api/public/media/{assetId}`; fotos da equipe, inclusive ocultas, podem ser consultadas privadamente pelo Chefe Geral. O Garbage Collector considera as referências da equipe publicada antes de remover assets.

A busca pública não revela conteúdo privado ou não publicado. A versão da API permanece `/api/v1`; dados institucionais e de marca não alteram o contrato de serving epidemiológico.

<!-- openapi-operationIds: GET_api_public_brand, GET_api_public_brand_assets_assetId, GET_api_public_bulletins, GET_api_public_bulletins_bulletinId, GET_api_public_cache_epochs, GET_api_public_legal_documentSlug, GET_api_public_media_assetId, GET_api_public_posts, GET_api_public_posts_slug, GET_api_public_search, GET_api_public_team, GET_api_v1_institutional_team, PUT_api_v1_institutional_legal_documentSlug, PUT_api_v1_institutional_team -->
