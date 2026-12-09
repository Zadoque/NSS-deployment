# ADR: Preservação do baseline pré-acesso público

- Data: 2026-12-09
- Repositório: `Zadoque/NSS-deployment`
- Commit de `main` efetivamente associado ao deployment consultado: `8670fb6d74707f08756d259a762e487bf190853e`
- Manifesto ativo: `releases.yaml`
- Cópia preservada, sem alteração de conteúdo: `releases/baselines/pre-public-access-2026-12-09.yml`
- Workflow: `Deploy NSS`, run 6 (`48297962915`), concluído com sucesso no commit acima.
- Commit do registro: manifesto baseline em `8356e9a4d56e66ad356f7c14b1e8734803a3e614` nesta branch.

## SHAs e referências versionadas

| Componente | Repositório | Branch registrada | SHA |
|---|---|---|---|
| NSS-deployment | `Zadoque/NSS-deployment` | `main` | `8670fb6d74707f08756d259a762e487bf190853e` |
| Front-end | `Zadoque/NSS-front-end` | `feat/national-coverage-validation` | `0c17b28acf0b92f78900cf400f475c8d017dd21c` |
| Back-end Java | `Zadoque/Site-Sala-de-Situa-o-de-Saude-Java` | `feat/national-coverage-validation` | `b52e75fa72e58b2fff6afc8745d982083b1a0a90` |
| Pipeline | `Zadoque/NSS-pipeline` | `feat/national-coverage-validation` | `928d91f570c79671e606b7c2a933573184b92e33` |
| Banco | `Zadoque/NSS-database` | `feat/national-coverage-validation` | `5540d8e0a706561e8b9c65389e6d41a82af58990` |

Schema app `003`; schema analytics `001`. Catálogo IBGE `ibge-dtb-2025`, ano `2025`, URL DTB 2025 constante do manifesto, SHA-256 `d077a0e48c36cf18bcc96268b4a436200c014c6b8522c1a62d894acaf39dad27`. CNES: 8 workers, checkpoint `cnes-national-ibge-2025.json`.

## Correspondência com deployment

O workflow associado ao commit `8670fb6d74707f08756d259a762e487bf190853e` informa sucesso. O `releases.yaml` de `origin/main` nesse commit contém os SHAs acima. Não foi encontrada diferença entre o manifesto e o último deployment bem-sucedido consultado.

O checkout local estava na branch `codex/password-reset-release` em `32ca887a`, e continha `main` local em `4b94a72`, divergente do remoto. Esse `main` local referia front-end `5355112e99bbf38b7ea9b4d8fee57b3668b260be` e Java `b2c2fa194bd9270de41258cdde1e8ae13d0ad9d1`; nenhum run de deployment bem-sucedido foi atribuído a essa revisão durante esta verificação. Os estados locais foram preservados. A cópia e o commit remoto `8670fb6…` preservam o baseline associado ao deploy verificado.

## Proteção do deployment

O workflow de produção escuta push em `main` para caminhos operacionais especificados, incluindo `releases.yaml`; `releases/baselines/**` não está entre eles. Esta preservação foi publicada em branch de baseline, sem modificar `releases.yaml` nem executar `workflow_dispatch`. Não houve deployment.

## Rollback e escopo

Para reverter futuramente a variante pública, restaure os SHAs front-end, Java, pipeline e banco desta baseline no manifesto ativo após revisão operacional. Não atualize o manifesto ativo ou faça deployment sem autorização expressa.

Este registro cobre apenas a preservação do baseline. A revisão de privacidade, implementação, testes, branches de implementação e workflows permanecem pendentes. A implementação técnica do acesso público não constitui homologação epidemiológica, jurídica ou institucional dos dados.