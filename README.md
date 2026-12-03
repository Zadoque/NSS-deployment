# NSS Deployment

Este repositório é o ponto de entrada operacional da NSS. Ele coordena
PostgreSQL, Redis, Java, frontend, observabilidade e as operações sob demanda
da Pipeline. O código de negócio continua nos repositórios independentes.

## Fonte de verdade operacional

Toda operação de servidor deve ser feita pelo [`scripts/nss-deploy.sh`](scripts/nss-deploy.sh).
O README explica o fluxo; não duplica comandos manuais de Docker, Git,
migration ou Pipeline. O script é responsável por pré-voo, ordem, checkpoints,
barra de progresso, diagnóstico e mensagens de erro.

```mermaid
flowchart LR
  Operator[Operador TTY] --> Deploy[nss-deploy.sh]
  Deploy --> Preflight[Pré-voo]
  Preflight --> Build[Imagens]
  Build --> Infra[PostgreSQL + roles + Redis]
  Infra --> Schema[Migration central NSS-database]
  Schema --> Java[Java / Spring Boot]
  Java --> Web[Caddy + frontend]
  Deploy --> Jobs[Pipeline sob demanda]
  Jobs --> IBGE[IBGE catalog]
  Jobs --> CNES[CNES batch]
  Jobs --> SINAN[Parquet SINAN]
  Jobs --> Gold[Gold Serving]
  Jobs --> Esporo[ESPORO histórica]
  Gold --> PG[(PostgreSQL analytics)]
  Java --> PG
  Java --> R1[(Redis sessions)]
  Java --> R2[(Redis rate limit)]
  Java --> R3[(Redis analytics cache)]
  Prom[Prometheus] --> Push[Pushgateway]
  Grafana[Grafana] --> Prom
```

## Evidência integrada mais recente

A execução da stack descartável, reconciliação SINAN/ESPORO com a API Java,
versões fixadas, gates observados e pendências estão no
[relatório integrado de 2026-12-02](docs/RELATORIO_VALIDACAO_INTEGRADA_2026-12-02.md).
O relatório distingue testes concluídos de checks ainda aguardando resultado;
ele não autoriza promoção em produção.

## Repositórios e referência de código

O script espera estes repositórios lado a lado, salvo quando os caminhos forem
alterados por `NSS_*_REPO`:

```text
NSS-deployment/
NSS-database/
Site-Sala-de-Situa-o-de-Saude-Java/
NSS-front-end/
NSS-pipeline/
```

O bootstrap não troca branches nem atualiza repositórios. O manifesto
[`releases.yaml`](releases.yaml) fixa a branch e o commit de cada componente e
exige app `002` e analytics `001`. O pré-voo verifica os commits e a limpeza
dos arquivos rastreados; aceita checkout detached somente no SHA fixado. A
inicialização aplica as migrations e valida tabelas, versões e grants antes de
iniciar o Java. `nss-release.sh sync` é um comando explícito separado.

## Secrets e ambiente

O único modelo de ambiente do deploy integrado é
[`NSS-deployment/.env.example`](.env.example). Os `.env.example` dos demais
repositórios servem somente para execução isolada.

No servidor, o arquivo efetivo fica fora do Git em `/etc/nss/deployment.env`.
Ele deve conter valores reais, ser legível somente pelo usuário de deploy e
conter credenciais distintas por função. O caminho pode ser substituído por
`NSS_ENV_FILE`. Para teste local, use `.env.local.test` com credenciais
descartáveis e aponte o script explicitamente para a cópia local.

O ambiente de produção configura PostgreSQL, JWT, Redis, CORS, imagens, Grafana
e SMTP. Para Gmail, use uma conta Google com autenticação de dois fatores ativa
e uma senha de app; o endereço vai em `MAIL_USERNAME`/`MAIL_FROM` e a senha de
app em `MAIL_PASSWORD`. O perfil local usa Mailpit e não envia e-mail real.

## Máquina de estados

```mermaid
stateDiagram-v2
  [*] --> Preflight
  Preflight --> Images: requisitos válidos
  Images --> Database: imagens construídas
  Database --> Java: PostgreSQL/roles auditados
  Java --> Web: Redis/migration/health OK
  Web --> Ready: smoke HTTP OK
  Ready --> [*]
  Preflight --> Failed: erro de ambiente/caminho/Compose
  Images --> Failed: erro de build
  Database --> Failed: erro de banco/grant
  Java --> Failed: erro de Redis/migration/health
  Web --> Failed: erro de Caddy/frontend
  Failed --> Preflight: resume após correção
```

Os estados de infraestrutura são persistidos em `.nss-deploy-state`, ignorado
pelo Git. `resume` retoma etapas concluídas sem reconstruí-las; checkpoints de
CNES e manifestos de Parquet são independentes e ficam no volume `pipeline_data`.
`reset-state` deve ser usado somente quando a infraestrutura ou as imagens forem
deliberadamente recriadas.

Cada etapa mostra uma barra de atividade com tempo decorrido. Downloads e
processamentos cujo total não é conhecido não recebem percentual inventado: a
barra fecha em 100% somente após validação, checkpoint e promoção concluírem.

## Etapas do script

### Pré-voo

O script mostra um menu antes de alterar qualquer estado e valida, nesta ordem:

1. Docker Compose instalado;
2. caminhos dos quatro repositórios;
3. arquivo de ambiente completo, legível e sem placeholders;
4. configuração efetiva do Compose;
5. confirmação do operador para continuar.

Falhas informam o caminho ou variável exata. Nenhum container é iniciado antes
do pré-voo terminar.

### Bootstrap da aplicação

Depois da confirmação, o script constrói as imagens, sobe PostgreSQL, espera
`pg_isready`, provisiona e audita as roles, sobe os três Redis, aplica a
migration central do `NSS-database`, executa `schema-contract-test.sh`, inicia Java, aguarda seu healthcheck, sobe
frontend/Caddy/Prometheus/Grafana e executa o smoke test HTTP.

O runner `pipeline-clinical` é acionado pelo item 21 do menu ou por
`docker compose --profile clinical run --rm pipeline-clinical`; ele lê somente
a view clínica sanitizada e publica o snapshot atual como `VET_WEB_VERIFIED`.
A carga SINAN Serving
permanece no item 13. A auditoria funcional do frontend fica para a sessão
posterior; aqui valida-se somente build, inicialização e healthcheck.

A carga histórica municipal de ESPORO é separada da clínica e executada pelo
item 22 do menu. A fonte planilhada fica versionada na imagem da Pipeline; o
runner publica `ESPORO_HISTORICAL_GABRIEL` e não usa CNES para inferir bairro.

Para validar o contrato materializado após uma publicação, execute:

```bash
NSS_ENV_FILE=/etc/nss/deployment.env ./scripts/nss-deploy.sh contract-test
```

Essa etapa autentica, testa metadata humana RAIV, doenças, consulta humana RAIV
e metadata/mapa da ESPORO histórica, valida o JSON com `jq` e registra p95 por
operação. `NSS_CONTRACT_BASE_URL` permite repetir o mesmo teste via
ngrok; `NSS_CONTRACT_SAMPLES` controla o número de amostras. HTTP diferente de
200 é reportado como erro de aplicação, código 28 como timeout e falha de
conexão como erro de transporte. Ao certificar a carga planejada, metadata RAIV
deve incluir 2023–2026; 2026 pode conter apenas os meses disponíveis na fonte.

O Java usa PostgreSQL operacional e analytics, Redis de sessões, Redis de rate
limit e Redis de cache. O frontend acessa somente Caddy; não acessa banco ou
Parquet.

### Pipeline sob demanda

O menu oferece as operações abaixo, executadas no serviço Compose da Pipeline:

| Etapa | Operação | Regra de segurança |
|---:|---|---|
| 1 | Preflight da Pipeline | imagem e contratos válidos |
| 2 | Verificar IBGE ativo | release validada e cobertura nacional |
| 3 | Atualizar IBGE | DTB, SHA-256 e promoção atômica |
| 4 | Verificar CNES | mostra lotes, status, linhas e municípios |
| 5 | Baixar/atualizar CNES | checkpoint; `PARTIAL` não serve Gold |
| 6 | Verificar manifesto Parquet | preserva estado atual |
| 7 | Verificar/baixar Parquet SINAN | atualização incremental por doença/ano |
| 8 | Gold Serving | exige batch CNES `COMPLETED` e confirmação `SIM` |
| 9 | ESPORO histórica | publicação da fonte versionada `ESPORO_HISTORICAL_GABRIEL` |

O atualizador SINAN compara o manifesto e baixa somente fontes necessárias. Em
caso de erro, o manifesto anterior é preservado. A Gold publica no PostgreSQL
somente após validação territorial, CNES e contrato de serving.

O snapshot clínico veterinário é uma operação separada. A opção 21 do menu lê
somente `veterinary.v_ingestion_eligible` com o papel analytics reader, agrega
os registros validados e publica fatos e metadata numa transação no banco
analytics. O Java lê apenas o `batch_id` apontado pela metadata corrente.

## Diagnóstico e recuperação

O script oferece status, diagnóstico, logs recentes, portas, recursos,
resolução interna Java→Redis e smoke HTTP. Após corrigir a causa de uma falha,
use `resume`. O script não executa rollback automático: rollback de release,
restauração de backup e troca de imagem são operações controladas pelo runbook
de produção.

## Limites explícitos

- não instala Docker nem configura o sistema operacional;
- não altera branches nem atualiza repositórios;
- não cria secrets nem pergunta valores reais de credenciais;
- não executa carga nacional sem confirmação;
- não publica PostgreSQL, Java ou observabilidade diretamente na Internet;
- não substitui ensaio de carga e rollback em pré-produção.

## Documentos relacionados

- [`scripts/README.md`](scripts/README.md): referência detalhada do script;
- [`compose.yaml`](compose.yaml): topologia efetiva dos serviços;
- [`contracts/`](contracts/README.md): OpenAPI v1.7 consolidado e documentos explicativos por domínio;
- [`runbooks/`](runbooks/): procedimentos de operação e recuperação;
- [`docs/VALIDACAO_PLANO_LOCAL.md`](docs/VALIDACAO_PLANO_LOCAL.md): evidências,
  testes e limitações da validação local.
