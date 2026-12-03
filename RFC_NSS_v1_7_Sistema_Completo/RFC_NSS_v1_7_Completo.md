---
title: "RFC-NSS-001 — Plataforma Núcleo de Situação de Saúde"
subtitle: "Revisão 1.7 — especificação completa, experiência mobile-first e rastreabilidade UX"
author: "NSS / UENF — consolidação técnica para apreciação institucional"
date: "24 de novembro de 2026"
lang: pt-BR
---

> **Status documental:** proposta de consolidação v1.7 para desenvolvimento e apreciação. Mantém integralmente os requisitos da v1.6, acrescendo UXN-01..28 e o protótipo redesenhado como referência visual. Não atesta implementação, homologação institucional ou conformidade legal/acessibilidade em produção.



# Controle documental, validade e escopo

**Identificador:** `RFC-NSS-001` · **Versão de consolidação:** `1.7` · **Corte de base documental:** 22/11/2026; **revisão UX:** 24/11/2026; base da auditoria de código: 20/11/2026 · **Status:** especificação técnica consolidada, pronta para planejar e implementar; publicação institucional condicionada às aprovações identificadas na seção de governança. **Substitui, para implementação, as disposições incompatíveis da v1.5 e da v1.4.** Não se declara que funcionalidades futuras estão implementadas, nem que a Comunicação, a Epidemiologia Veterinária ou o Encarregado LGPD aprovaram este documento.

**Escopo funcional da V1 ampliada:** portal público de notícias/boletins e páginas institucionais; autenticação; nove papéis com múltiplos vínculos e dois grants de mapa independentes; dashboard humano nacional de notificações; visão veterinária de Campos com proveniência e cobertura explícitas; editor e aprovação de notícias/boletins; solicitações de acesso; clínicas e representantes; notificações veterinárias; recepção manual de arquivos municipais; histórico/auditoria; política de marca, e-mails, acessibilidade, proteção de dados, observabilidade e continuidade. A ingestão automática indiscriminada de planilhas municipais **não** integra a V1. O sistema não certifica dados epidemiológicos como diagnósticos clínicos.

**Convenção normativa:** `DEVE` = obrigatório; `NÃO DEVE` = proibido; `PODE` = opção delimitada. O **contrato de desenvolvimento** desta revisão prevalece sobre exemplos de DDL ou wireframes da v1.4. A aprovação de novas obrigações institucionais pertence às autoridades competentes, não ao autor técnico. Valores de quota, prazos e limites nesta revisão são **defaults de implementação**, alteráveis apenas por configuração versionada, segurança preservada e aprovação do responsável aplicável.

**Fontes verificadas:** RFC v1.4, RFC v1.5 integral, Manual de Marca v1.0 e v1.1, auditoria Gemini (32 achados), planilha histórica `banco_sivs_esporo_animal_campos_23_09_26.xlsx` (análise local agregada, sem divulgar dados pessoais), código do protótipo HTML/CSS/JS v1.5 e leitura remota de repositórios registrada no corte anterior. Branches/commits da auditoria histórica:

| Repositório | Branch / commit inspecionado | Papel no sistema |
|---|---|---|
| `Zadoque/NSS-pipeline` | `feat/national-coverage-validation` / `767c46e6ceb1` | SINAN, IBGE, CNES e publicação humana |
| `Zadoque/NSS-pipeline` | `main` / `daf0918b000c`; `feature/pipeline` / `d22171eee7a9` | Oráculo Gold e Load de ESPORO |
| `Zadoque/NSS-pipeline` | `work/nss-pipeline` / `257cc1d1b3aa` | Referência Alembic e publicação corrente |
| `Zadoque/NSS-front-end` | `feat/national-coverage-validation` / `93c889a1d2bf`; `feat/preview-portal-mock-2026` / `17b6689443dd` | Portal atual, autenticação, cache, ativo ilustrado |
| `Zadoque/Site-Sala-de-Situa-o-de-Saude-Java` | `feat/national-coverage-validation` / `815fdf2e66e5` | API e autenticação existentes |
| `Zadoque/NSS-deployment` | `feat/national-coverage-validation` / `8a7f99deb877` | Compose, Caddy e contratos existentes |
| `Zadoque/NSS-database` | `feat/national-coverage-validation` / `00300620f34a` | Esquema humano, legado animal e usuários |

**Limite da verificação:** houve inspeção remota de repositórios, branches, árvores, migrations, contratos e amostras de código no corte de 20/11, análise local da planilha histórica e execução dos 17 testes Node do protótipo em 22/11; **não** houve checkout local, execução de testes, acesso ao PostgreSQL de produção nem homologação clínica. Por isso, a situação de cada achado é classificada como evidência confirmada, parcial ou divergente, e não como certificação exaustiva de produção. Os links de origem e o registro AUD-001 a AUD-032 aparecem ao final.

## Diagnóstico corrigido da auditoria

A auditoria documental do Gemini é útil, mas não corresponde a uma auditoria executável. Há lacunas reais de novos módulos, mas pelo menos três generalizações precisam ser corrigidas:

1. **Revogação de sessão:** `JwtAuthenticationFilter` já consulta `UserDetails`, verifica `isEnabled` e compara a claim `accountRevision` com a versão da conta. O novo requisito **não** é criar do zero revogação imediata de contas, mas garantir aumento de versão também em toda mutação de `user_roles`, `user_grants`, vínculos e delegações, aplicando os direitos por recurso e transação. O Redis de sessão já é utilizado para geração de refresh; não será fonte única da autorização.
2. **Rate limit:** `AuthRateLimiter` já utiliza scripts Lua e HMAC e, diante de indisponibilidade do Redis, lança `AuthStoreUnavailableException`, ou seja, existe proteção **fail-closed** nas rotas de autenticação atuais. A V1 acrescentará regra para novas rotas, tentativas frustradas versus chamadas totais e concorrência das verificações de senha. Não declarar a proteção como inexistente.
3. **Data humana:** a Silver da pipeline nacional já usa `DT_NOTIFIC` para filtrar por ano e há fallback ISO por `DT_NOTIFIC` no tratamento de semana. A competência humana permanece `DT_NOTIFIC`, sem troca por `DT_SIN_PRI`. A dúvida de data nula pertence especialmente ao fluxo animal.

O `AccountType` do Java contém `ADMIN/USER`; há somente três Redis no Compose nacional; a Gold animal da `main` utiliza **cinco** colunas (`data_notificacao`, `especie_codigo`, `sexo_codigo`, `idade_faixa_codigo`, `castrado_codigo`); a `NSS-database` ainda define a tabela animal legada com textos. Essas faltas exigem implementação e migração; não podem ser classificadas como já concluídas.

# Decisões de arquitetura e invariantes globais

## AD-01 — Arquitetura e bancos

A V1 usa **monólito modular Java 21/Spring Boot** com módulos de domínio e uma pipeline Python independente. Haverá **um PostgreSQL 16 lógico** por ambiente, com isolamento por schemas e roles SQL: `public` (legado de usuários até migração), `identity`, `cms`, `bulletins`, `veterinary`, `municipal`, `messaging`, `institutional`, `audit`, `analytics`, `analytics_animal`, `operational`. Isso é uma **decisão técnica adotada neste RFC**; migração de dois bancos físicos, quando houver, exige ensaio e plano de corte. O Java lê `analytics*` via role de leitura; a pipeline escreve apenas nos analytics e lê uma visão veterinária sanitizada pelo role específico. O React nunca acessa PostgreSQL diretamente.

A cadeia `NSS-database` permanece **autoridade única para DDL de produção**. Migrações Alembic históricas da pipeline são referência de origem, não uma segunda cadeia concorrente de migração no deployment. Nunca recriar `analytics_animal.fato_esporo` sem verificar que está vazia ou sem migração preservadora comprovada. A migration de adaptação aborta se houver registros e não houver plano explícito de backfill. Prefixar novas migrations `0003` em diante com preflight, `information_schema`, idempotência controlada e rollback por release.

![Arquitetura lógica da plataforma NSS, conforme revisão 1.6.](figures/arquitetura.png){width=95%}

## AD-02 — Fonte da verdade, publicação e fronteiras

As tabelas operacionais são fontes de eventos de negócio e conteúdo editorial; a Gold é fonte da leitura epidemiológica. **Não consultar diretamente `veterinary.notifications` para compor mapas públicos/protegidos.** O Python consome visão normalizada somente de notificações clínicas elegíveis, reconcilia e publica Gold clínica versionada, **sem alterar o contrato da Gold histórica de Gabriel**. Cada indicador porta `sourceDataset`, `publicationFingerprint`, `publishedAt`, `geographicBasis`, `geographicLevel`, `coverage` e `definitionVersion`.

**DEC-ESP-01 — granularidade municipal exclusiva para toda ESPORO na V1.6.** As fontes `ESPORO_HISTORICAL_GABRIEL` e `VET_WEB_VERIFIED` somente podem publicar dados epidemiológicos **por município de notificação validado**. A granularidade de distrito e bairro está **indisponível**, mesmo que algum registro operacional venha a registrar um endereço. `notification_neighborhood_id`, `residence_neighborhood_id` e identificadores distritais nas projeções Gold históricas permanecem `NULL`; nenhuma tabela, mapa, CSV, boletim ou API pode expor agregação territorial veterinária inframunicipal na V1.6. **CNES não é substituto de residência do animal**; seu valor bruto é conservado exclusivamente como linhagem/proveniência, sujeito a validação, sem geocodificação para a Gold veterinária. Não usar o bairro da clínica, da unidade CNES ou do notificador como se fosse o bairro do caso.

**DEC-ESP-02 — competência temporal.** A coluna `Data da Notificação` da planilha histórica é a referência para `data_notificacao`, ano, mês e semana epidemiológica quando validamente parseável. `Data de envio` contém valor sentinela `1980-01-01` em todos os 258 registros e **não** é timestamp de notificação, ingestão ou envio confiável. Registro com data nula/inválida permanece em inventário de qualidade e no total reconciliável, mas não é alocado a competência mensal fictícia.

**DEC-ESP-03 — completude.** Idade ausente é a categoria explícita `NÃO INFORMADO` (código histórico `0`), sem imputação, arredondamento, substituição ou exclusão do total. Raça existe na fonte: `Raça='Outros'` deve ser resolvida contra `Raça [Outros]`; manter as raças válidas específicas e SRD de forma distinta. Normalizar categorias na Silver e preservar strings originais na Bronze. Métricas com poucos registros devem respeitar política de disclosure antes de eventual divulgação.

**DEC-ESP-04 — fontes independentes.** Não somar automaticamente a Gold histórica com a Gold clínica sem reconciliação interfonte homologada. O frontend deve exigir seleção explícita da fonte, apresentar rótulos e metadados de cobertura, distinguir `UNAVAILABLE`, `NO_DATA` e contagem real zero e nunca fabricar um polígono de bairro animal. A publicação municipal deve conter município e nível territorial de forma verificável.

![Separação das fontes de ESPORO: ambas municipais, sem soma automática.](figures/pipeline_veterinaria.png){width=88%}

## AD-03 — Consistência e segurança

Todas as operações de efeito externo usam **transação, idempotência, histórico e auditoria**. Nenhuma confirmação de e-mail, simples recebimento SMTP ou visualização de botão do React atribui direitos. Nunca usar autorização guardada exclusivamente em JWT, Redux, Redis ou IndexedDB. `401` significa ausência/sessão inválida; `403` significa sessão válida sem permissão; `409` significa conflito de estado/versão; `422` significa regra de negócio semanticamente inválida; `503` é indisponibilidade transitória dependente de serviço. A classe `500` não divulga detalhes internos.

A V1 utiliza um único namespace de API `/api/v1`, preservando as rotas humanas já publicadas e o alias operacional `/api/public` para conteúdos públicos; o OpenAPI versionado precisa representar ambos. Identificadores de recursos são UUID v4 ou IDs existentes com migração não destrutiva. Todos os timestamps são `timestamptz` UTC no banco e apresentados com fuso de `America/Sao_Paulo` quando apropriado. Competência é identificada por `YYYY-MM` e não é confundida com data de extração ou publicação.

![Autorização por estado atual e permissão, incluindo tratamento de indisponibilidade.](figures/autorizacao.png){width=82%}

# Requisitos funcionais consolidados P-01 a P-20

## P-01 — Portal público e mapas protegidos

Visitantes podem ler homepage, `/sobre`, notícias e boletins **publicados**, buscar publicações, iniciar login/recuperação e solicitar acesso. Dashboard humano, dashboard animal, exportações epidemiológicas, dados cartográficos enriquecidos por contagens e suas APIs são **protegidos**. GeoJSON puramente geográfico e sem métricas pode ser público, com créditos de origem. `prod-mock` e snapshots de desenvolvimento não podem ser expostos na build institucional. A autorização HTTP é sempre feita no Java, mesmo ao acessar URL diretamente.

## P-02 — Solicitação pública de acesso

O formulário tem **duas etapas**: preenchimento de nome, e-mail e justificativa e depois revisão explícita, consentimentos/ciência pertinentes e envio irrevogável por `Idempotency-Key`. Resposta genérica `202` para endereço novo ou existente, sem enumeração. Link de confirmação do e-mail em até **24h**; só após confirmação o pedido `PENDING_REVIEW` entra na fila de aprovação. Contas existentes não são duplicadas; uma conta ativa pode solicitar outro papel e um pedido para conta suspensa requer decisão humana, sem reativação automática. Reenvio de link cria token novo e invalida o anterior, sob quota.

O protocolo de acompanhamento usa segredo separado, validade **30 dias após a decisão final**, permite consulta do próprio status e nunca exibe usuários de terceiros. Recusa comunica o resultado e impõe intervalo de **72h** antes de novo pedido; solicitações não verificadas expiram em **24h** e não consomem quota de 3 pedidos confirmados/30 dias, embora continuem sujeitas à quota por IP. Dois aprovadores concorrentes: apenas o primeiro commit altera o pedido e cria/concede identidade, o segundo recebe `409 REQUEST_ALREADY_DECIDED`. Destinatários configurados precisam estar ativos; se nenhum, a notificação é direcionada a todos os Chefes Gerais ativos e o sistema gera alerta.

## P-03 — Nove papéis, multi-role e grants

Papéis: **CHEFE_GERAL, ADMINISTRADOR, AGENTE_EPIDEMIOLOGICO, ANALISTA_DADOS, ESCRITOR_CHEFE, ESCRITOR, REPRESENTANTE_CLINICA, REPRESENTANTE_MUNICIPAL, USUARIO_COMUM**. São nove papéis funcionais, **não** oito. `map.human.view` e `map.animal.view` são **permissões**, não papéis adicionais. Chefe Geral, Administrador, Agente Epidemiológico, Analista de Dados e Escritor-Chefe têm os dois mapas automaticamente. Escritor, Representante de Clínica e Usuário Comum só por grants individuais, independentes; o papel Representante Municipal isolado não concede mapa.

Somente Chefe Geral concede/revoga CHEFE_GERAL/ADMINISTRADOR; Administrador gerencia os demais papéis apenas de contas sem papel administrativo, respeitando escopo. A conta não pode ficar sem pelo menos um Chefe Geral ativo; alterações que possam remover o último obtêm lock da linha `identity.roles(code='CHEFE_GERAL') FOR UPDATE`, verificam cardinalidade sob a mesma transação e abortam `409 LAST_CHIEF_PROTECTED` se restaria zero. O acesso emergencial institucional (**break-glass**) exige solicitação formal da chefia, duas aprovações humanas quando possível, executor TI autorizado e evento de auditoria inviolável. O runbook é entregue com o sistema, nunca uma senha master no código.

## P-04 — Rastreabilidade e créditos editoriais

Publicações preservam ator, papel efetivo no momento, diff/checksum, data/hora, conteúdo da revisão e origem. Crédito público é uma opção por versão: NSS/UENF; autor; autor+revisor; autor+revisor+aprovador, somente com participação efetiva e autorização de exposição do nome. Revogar acesso não destrói o histórico; requerimento LGPD pode resultar em restrição, pseudonimização ou eliminação conforme parecer, sem confundir tombstone com anonimização irreversível.

## P-05 — Notícias e boletins

Escritor cria/edita apenas rascunhos próprios; Escritor-Chefe cria, edita, revisa, rejeita, solicita mudanças, publica e retira notícias de circulação, podendo exercer sozinho essas funções. Para cada notícia há **uma revisão editável ativa**; concorrência controlada por `version`/`If-Match`. As versões anteriores publicadas são imutáveis.

Boletins são gerados de publicações Gold elegíveis e por calendário/solicitação manual sem gerar uma minuta para cada um dos mais de 5,5 mil municípios. Escopos automáticos ficam em `bulletins.auto_scopes`, desabilitados por padrão para novos recortes; configuração inicial recomendada: Brasil e Estado do RJ para visão humana; Campos dos Goytacazes **somente em visão municipal animal**, conforme doenças efetivamente publicadas. Calendário mensal não gera boletim sem fonte publicada, não presume publicação editorial automática. Aprovação única e auditada por Chefe Geral ou Agente individualmente delegado. Mudança da fonte gera revisão; revisão pendente anterior vira `SUPERSEDED` sob lock. Despublicação não ressuscita versão histórica automaticamente.

## P-06 — Edição, revisão, correção e SEO

Ao corrigir uma notícia publicada cria-se nova revisão sem alterar bytes da revisão pública. Só a versão aprovada e publicada aparece. `slug` é único e **permanece reservado** mesmo após retirada. A URL pública de conteúdo ausente/não publicado responde `404`; redirecionamento de slug só via registro explícito. Criação e alteração de mídia registram fonte, licença, legenda, texto alternativo e propósito; URLs de mídia de revisão despublicada são bloqueadas quando não há outra referência pública válida.

## P-07 — Gestão de clínicas

Agente Epidemiológico ativo cadastra clínica com nome, CNPJ quando aplicável, CEP/endereço, município IBGE, situação, fonte dos dados e consentimento/legitimidade da publicação pertinente. A gestão é **N:M** em `veterinary.clinic_agents`. O criador torna-se gestor inicial; Chefe Geral pode designar outros gestores, recuperar clínica sem agente ativo e inativar clínica com justificativa, preservando histórico. Clínica inativa não recebe novos envios e suspende convites/novas submissões; notificações históricas e eventos de retificação continuam auditáveis.

## P-08 — Convites e representantes

Convite vinculado a **uma clínica específica** com e-mail normalizado, token hash de uso único, expiração **72h** e identidade existente reaproveitada. Somente gestores ativos da clínica e Chefe Geral podem convidar/revogar membros. O vínculo usa `id` substituto e índice parcial `UNIQUE(user_id,clinic_id) WHERE status='ACTIVE'` para permitir revogação e convite futuro sem apagar histórico. Aceite valida novamente conta, clínica, convite e escopo sob lock; convite expirado ou clínica inativa não cria vínculo. Agente só pode conceder/revogar `map.animal.view` a representante com vínculo ativo em suas clínicas; qualquer permissão mais ampla continua reservada à chefia/administração.

## P-09 — Multi-clínica e notificação

Uma conta pode representar múltiplas clínicas; ao abrir a notificação, escolhe explicitamente a clínica. `clinic_id` do body não é confiável: validar vínculo ativo no backend no início e na confirmação/commit da operação. A troca de clínica durante rascunho exige decisão de descarte ou cópia de campos permitidos; não transportar dados clínicos automaticamente entre clínicas. Agente Epidemiológico **não** recebe autorização para registrar como representante apenas por ser gestor: pode auxiliar e revisar, mas submete uma notificação clínica somente se possuir vínculo `REPRESENTANTE_CLINICA` ativo naquela clínica, regra que resolve a contradição dos stakeholders.

## P-10 — Recebimento de planilhas municipais

Representante Municipal pode pertencer a **N municípios** por vínculos administrados por Chefe Geral/Admin. O envio exige município vinculado, doença, competência/período, arquivo e declaração de origem; o representante vê apenas seus envios e municípios. O Analista vê fila completa, laudos, quarentena e download autorizado com auditoria. Arquivo corrigido gera novo registro com `supersedes_upload_id`, sem sobrescrever o original; hash igual dentro do mesmo município retorna `409 DUPLICATE_UPLOAD` com ID do registro existente visível ao próprio remetente.

## P-11 — Validação e cotas de arquivos

Aceitar **CSV, XLS, XLSX**; limite padrão **100 MiB** por arquivo, com configuração global versionada pelo Analista. O limite efetivo é fixado na admissão (`effective_limit_bytes`), preservado para upload em andamento, sem permitir contornar o teto máximo da borda. Transmissão via multipart streaming com timeout de **300s**; suporte a retomada em chunks fica fora da V1, devendo a UX informar repetição segura por mesma chave. Sempre validar tamanho por bytes reais, MIME por assinatura, extensão, encoding, estrutura, arquivo Excel como ZIP (máximo descompactado **500 MiB**, proporção máxima **10:1**, limite de entradas, profundidade e células), rejeitar macros e links externos, neutralizar fórmulas em exportações, verificar malware em serviço de inspeção quando disponível e não executar conteúdo. Erros de conteúdo malformado podem virar `QUARANTINED`; ameaça ativa é rejeitada/isolada e nunca oferecida no download comum. Temperários interrompidos são removidos por job com idade limite de 24h.

## P-12 — Retenção, reprocessamento e titularidade

Originais são imutáveis e armazenados fora do webroot, com checksum SHA-256 e trilha de aquisição. O Analista não edita diretamente o original; deriva uma cópia analisável. Retenção **não é indefinida por padrão sem base legal e tabela formal**: a política de temporalidade institucional deve definir classe, base legal, prazo, bloqueio, eliminação e guarda sob litígio. Antes da homologação da temporalidade, o sistema aplica quarentena institucional, restringe acessos e registra revisões; não executa limpeza irreversível arbitrária. Planilha municipal **não** entra automaticamente na Gold humana ou animal.

## P-13 — Catálogo de disponibilidade

Conservar `analytics.pipeline_metadata_current` e `analytics.pipeline_metadata_history` materializados na publicação Gold humana. `AVAILABLE/UNAVAILABLE/PARTIAL` diferenciam cobertura, ausência, nulidade e zero real. No SINAN humano, `municipality_only`, municípios sem distrito/bairro válido, territórios nominais `CNES_BAIRRO:*` e unidades sem correspondência são preservados em metadados com origem. Não gerar metadados de disponibilidade por scan de tabela fato em cada requisição.

Para ESPORO V1.6, publicar `geographicLevel=MUNICIPALITY` e `geographicBasis=NOTIFICATION_MUNICIPALITY`. Distritos e bairros são **dimensões não suportadas**, não buckets com total zero. A completude por idade, raça, espécie, sexo e qualidade temporal é descrita separadamente da cobertura municipal. Um município comprovadamente com 0 notificações em fonte e período disponíveis é diferente de uma série não carregada. Não reutilizar a nomenclatura de territorialização humana CNES em dashboards de ESPORO.

## P-14 — Publicação Gold e invalidação

A pipeline publica fatos, dimensão, metadados e ponteiro de lote **atomicamente**; cache de consulta precisa incorporar um `publicationFingerprint` derivado do ponteiro de snapshot corrente da consulta (não apenas revisão de aplicação). Java consulta a versão vigente autoritativa **antes de ler o Redis**; assim, novas publicações ficam visíveis sem depender do polling editorial. O frontend inclui fingerprint nas chaves do IndexedDB e descarta o anterior em mudança do endpoint `/metadata`, além das invalidações já existentes por usuário, logout e dia operacional. Boletins são gerados por polling idempotente do histórico de publicações, descrito em T-03. Ajuste territorial só altera o fingerprint se modificar indicadores publicados ou seus metadados. Mudança de bairro da fonte animal não é elegível na V1.6.

## P-15 — APIs epidemiológicas independentes

API humana: `/api/v1/epidemiology/*`, nacional, **município/unidade de notificação** com as granularidades verificadas já previstas para SINAN. API animal: `/api/v1/animal/epidemiology/*`, com granularidade **municipal exclusiva** na V1.6. `map.human.view` e `map.animal.view` são grants independentes, inclusive no mesmo JWT. A resposta animal distingue `ESPORO_HISTORICAL_GABRIEL` e `VET_WEB_VERIFIED` e proíbe agregado unificado sem reconciliação validada.

A API animal deve aceitar `sourceDataset` explícito e filtros temporais/específicos compatíveis com dados existentes. Os resultados têm `geographicLevel=MUNICIPALITY`, `geographicBasis=NOTIFICATION_MUNICIPALITY`, ID canônico de município, métricas e metadados de qualidade. O endpoint proposto na v1.5 `/api/v1/animal/epidemiology/neighborhoods` fica **retirado do contrato-alvo** e é substituído por `/api/v1/animal/epidemiology/municipalities`; se algum ambiente já tiver a rota antiga publicada, aplicar transição versionada com erro explícito `422 GEOGRAPHIC_LEVEL_UNAVAILABLE`, nunca retornar lista vazia interpretável como zero. Controle de permissão no backend e cache separado por fonte/fingerprint.

## P-16 — Idade, espécie, raça e temporalidade

A Silver histórica preserva categorias recebidas na planilha: `Espécie do animal` (Felino/Canino), `Sexo do animal`, `Castrado`, `Idade do Animal`, `Raça` e `Raça [Outros]`. Na revisão da planilha de 23/09/2026 há 258 registros; idade é vazia em 183, preenchida com faixa em 75. O valor vazio vira `NÃO INFORMADO`, código histórico `0`, sem estimativa ou remoção dos totais. Valores categóricos históricos já informados são mapeados diretamente para códigos sem tentar reconstruir idade numérica inexistente.

**Códigos de Gabriel preservados:** espécie `0 NI, 1 felino, 2 canino`; sexo `F,M,i`; castração `0 NI,1 não,2 sim`; idade `0 NI,1 <1 ano,2 1–3,3 4–6,4 7–10,5 >10`. Dados na categoria `Não informou`/nulos permanecem distintos de `Não` ou `0` clínico. O formulário web novo, quando registrar meses de idade, usa anos completos = `floor(meses/12)`: 0–11 meses→1, 12–47→2, 48–83→3, 84–131→4, ≥132→5. Entrada negativa, fracionária de meses ou inconsistente gera erro; idade ausente com justificativa vira código `0`.

**Raça histórica é existente, não totalmente ausente:** 256 registros têm `SRD (sem raça definida)` e dois têm `Raça=Outros`, qualificados por `Raça [Outros]` como **Shih Tzu** e **Dachshund**. A Bronze preserva a grafia e o valor original; a Silver normaliza `SRD`, `SHIH_TZU`, `DACHSHUND` e outros códigos versionados, sem trocar `Outros` por SRD. Os 252 felinos e 6 caninos permanecem contáveis. Qualquer agregação pública por raça deve preservar denominador, ausência e política de limiar de privacidade, sem inferência epidemiológica por subgrupo tão pequeno.

**Temporalidade:** derivar ano, mês e semana de `Data da Notificação` com parsing de datas, calendário e fuso declarados; a planilha consultada contém datas de 13/08/2025 a 22/09/2026. A coluna `Data de envio` é sentinela e não pode gerar competência. Registros sem data válida ficam na contabilidade de qualidade sem mês inventado. Na Gold humana, `DT_NOTIFIC` continua o campo de competência; `DT_SIN_PRI` não o substitui.

**Município:** `Municípío de Notificação` apresenta Campos dos Goytacazes nos 258 registros da fonte verificada; validar a normalização textual contra catálogo IBGE versionado antes da publicação. `CEP do Responsável pelo animal` tem 216 valores `0` e 42 vazios, **nenhum CEP válido**. O CNES tem 256 linhas com `6298109` e duas divergentes; manter valor bruto com flag de validação, sem exigir CNES válido para aceitar município presente e validado por fonte apropriada. A classificação territorial veterinária nesta V1.6 para bairro e distrito é sempre `NOT_AVAILABLE`, sem imputação. Manter município de residência como dado distinto quando registrado, sem substituí-lo pelo de notificação.

## P-17 — Autenticação e revalidação de permissões

Manter Argon2, e-mail/senha, access JWT **15 minutos**, refresh opaco rotativo em cookie `HttpOnly,Secure,SameSite=Strict`, normalmente **7 dias**, mesmo domínio Caddy. O filtro atual já valida `accountRevision` e a conta no banco. Extender o controle para `authorization_version` (ou unificar em `account_version` com incremento **obrigatório**) em qualquer alteração de conta, papel, grant, delegação ou vínculo que modifique autorização. Toda rota protegida compara a claim com o **estado atual autoritativo** (PostgreSQL) antes de autorizar; Redis pode acelerar sessão, não permitir token antigo caso a chave esteja defasada. Conflito de versão retorna 401 para token obsoleto; após refresh, permissão perdida retorna 403. Se a consulta autoritativa não puder ser feita, rota protegida falha com 503, não permite acesso por claim antiga.

Senhas novas têm pelo menos **12 caracteres**, limite máximo razoável ≥64, aceitam espaços e Unicode, são comparadas com lista de senhas comprometidas quando viável, sem rotação periódica automática. Reautenticação `step-up` mediante senha atual ou reautenticação recente de **5 min** é obrigatória para promover/rebaixar Chefes Gerais e Administradores, alterar credenciais críticas e acionar break-glass. O limite `10 falhas / 15 min / conta` se refere às falhas, ao lado de limites por IP/global em todas as tentativas. Reservas de tentativa feitas atomicamente por Lua impedem que rajadas concorrentes excedam 10 verificações efetivas; sucesso zera o contador de falhas sem zerar os limites anti-DoS de IP/global.

TTLs de fluxo: confirmação de e-mail **24h**; pedido/protocolo **30 dias após decisão**; convite de clínica **72h**; primeiro acesso aprovado **72h**; reset de senha **1h**; step-up **5 min**; token de sessão **15 min**; refresh **7 dias**. Tokens são aleatórios criptográficos, uso único, persistidos como hash com `purpose` e expiração; nunca armazenados em logs ou enviados por query de analytics.

## P-18 — Armazenamento, backup e continuidade

PostgreSQL em volume persistente, mídia em HD institucional segregado com caminho imutável + digest e nomes opacos, fora do webroot, permissões mínimas e cifra de backup. **Objetivos propostos para homologação TI:** RPO ≤24h e RTO ≤8h para incidente de perda total, com backup diário consistente, backup do manifesto de arquivos e cópia externa institucional **efetivamente testada**; não declarar cumprimento antes de teste. Backup não é apenas `pg_dump`: captura relação `asset_id → sha256 → object_key` e manifesto da mesma geração, arquivos write-once sincronizados e validação no restore. Alertas em 75%/85% e bloqueio de novos uploads em 95% de ocupação. Migrations destrutivas: preferir expand/migrate/contract e ensaio de rollback; `0003` animal deve abortar se houver dados legados não migrados.

## P-19 — Despublicação e URLs

Toda retirada exige justificativa, ator, versão e horário em transação; não apaga histórico. Notícias e boletins retirados deixam listagem/detalhe públicos e retornam `404`, mantendo slug reservado e impedindo restauração automática. Imagens e PDFs são servidos por rota controlada que verifica **referência atualmente publicada** a cada solicitação; `Cache-Control: no-store` em conteúdo sujeito a retirada. Mídia exclusiva fica inacessível; mídia compartilhada com outra publicação válida permanece acessível. O sistema não pode desfazer cópias já baixadas por terceiros.

## P-20 — Continuidade de direitos e delegações

Chefe Geral administra papéis altos e toda configuração institucional; Administrador atua somente dentro de limites; Agentes gerem clínicas e map animal dos seus representantes; Escritor-Chefe controla notícias; Analista controla ingestão manual. A Chefia pode acumular temporariamente papéis funcionais **mediante atribuição explícita, step-up e auditoria** para contingência, jamais pela concessão implícita do papel de chefia. Módulo `audit` preserva ação negada e concedida, origem e requestId. Permissões são verificadas no backend em cada requisição e, em decisões irreversíveis, **novamente dentro da transação**.

# Especificação técnica T-01 a T-09

## T-01 — Dados, schemas, governança de migrations e concorrência

O esquema físico de referência está no artefato `migrations/0003_0006_domains_REFERENCE_v1_5.sql`, complementado pela nota de dados `migrations/ESPORO_v1_6_CONTRATO_NAO_EXECUTAR.sql`. Ambos são **referências não executáveis**. O contrato de base v1.5 introduziu, em ordem, `identity` (papéis, grants e solicitações), `operational`/`messaging` (idempotência, cache namespace e outbox), `cms`/`bulletins`/`institutional` (revisões e conteúdo), `veterinary`/`municipal` (dados privados e arquivos), `audit` (eventos). Não substituir `public.users` por `identity.users` sem migração compatível dos IDs, senhas, first-access e sessões. `identity.users` na migração é **visão/compatibilidade ou evolução de `public.users`**, segundo inventário de FKs efetivo: o script SQL suplementar utiliza `public.users(id)` para minimizar risco. Toda criação de índices grandes usar estratégia adequada ao ambiente (DDL `CONCURRENTLY` fora de transação quando necessário).

**Roles SQL:** `nss_app_runtime` pode ler/escrever apenas schemas operacionais necessários, sem DDL e sem escrita nos analytics; `nss_analytics_reader` lê `analytics` e `analytics_animal`, sem `UPDATE`; `nss_analytics_writer` só escreve analytics; `nss_vet_extract_reader` só consulta `veterinary.v_ingestion_eligible` (dados minimizados), sem acesso a informações de tutor não necessárias; `nss_migrator` faz DDL em janela controlada; `nss_audit_reader` restrito. Senhas/roles em secrets, não em Git.

**Invariantes transacionais:** `user_roles` e `user_grants` com unicidade parcial de vínculos vigentes; mudanças de acesso incrementam `public.users.account_version` dentro da mesma transação; dupla atualização usa `WHERE version=?` e `409`; decisões de Chefe Geral serializadas por lock na linha `identity.roles`. Duas transações não devem completar retirando todos os Chefes Gerais. Novas tabelas com `created_at`, `updated_at`, `version`, motivo e ator quando apropriado. Usar `ON DELETE RESTRICT` em evidências históricas e IDs substitutos.

## T-02 — CMS de notícias e mídia

**Estados de revisão:** `DRAFT → IN_REVIEW → (CHANGES_REQUESTED | REJECTED | PUBLISHED)`; `CHANGES_REQUESTED → DRAFT` pelo autor; `REJECTED` é terminal **para aquela revisão**; `PUBLISHED` pode ser retirado (`UNPUBLISHED`) ou substituído por nova versão publicada (`SUPERSEDED`). `APPROVED` não é estado persistido separado na V1: a decisão de aprovação + publicação é **atômica**. `REJECTED` não significa apagar a pauta nem proibir novo post independente. Um único `current_draft_revision_id` por notícia; tentativas de duas revisões em aberto para mesmo post retornam 409. Writer edita somente revisão própria; chief pode revisar e editar qualquer uma. Para conteúdo público, `cms.posts.current_published_revision_id` é o único ponteiro visível.

Conteúdo JSONB Tiptap/ProseMirror validado contra `schemaVersion=1`, allowlist de nós/marcas, URLs HTTPS autorizadas, sanitização de HTML, proibição de script/iframe arbitrário. Na V1 rejeitar `schemaVersion != 1` com 422; migração futura será explícita. Imagens limitadas a **10 MiB** (JPEG/PNG/WebP conferidos por decodificação), avatar **5 MiB**, PDF de boletim **20 MiB**; não confiar em MIME enviado; SVG não renderizável arbitrariamente. Mídias têm `asset_id`, hash, size, width/height, alt, legenda, crédito/licença, tipo, referências. Uma mídia com referência pública remanescente continua pública, e a exclusão física de órfãos requer nenhuma referência ativa, nenhum hold jurídico e idade de pelo menos **30 dias**.

Paginação pública **20 itens/página**, `page=0`, `size` máximo 20, `totalElements`, `totalPages`, `hasNext`, ordenação estável `publishedAt DESC,id DESC`. Busca por PostgreSQL FTS `portuguese`, normalização de acentos, filtros com limites de data; sem SQL dinâmico a partir do usuário. Conflito de edição por `If-Match: "version"` retorna `409 VERSION_CONFLICT` com versão atual (sem vazar conteúdo alheio).

## T-03 — Boletins, eventos de publicação e calendário

A pipeline humana já mantém `analytics.pipeline_publications`, `analytics.pipeline_execution_metrics` e `analytics.pipeline_current_publication` para snapshots. **Não inventar `publication_id` serial que ainda não existe.** Worker Java lê via `analytics_reader` o histórico com identidade composta (`disease_codigo, ano, batch_id, geographic_scope_sha256`, com distinção de escopos), observa novo lote elegível e registra seu progresso **somente** em `bulletins.publication_checkpoints`, sem `UPDATE analytics`. Polling de **60 segundos** e reconciliação integral ao reiniciar; checkpoint é transacional com criação de boletim e fila de comunicação. A aplicação usa `SELECT ... FOR UPDATE SKIP LOCKED` nas próprias filas, deduplicação por `source_fingerprint`, `scope_id`, `competence` e `template_version`, impedindo duplicação sob workers paralelos.

`auto_scopes` registra doença, território (Brasil, UF, município), modelo, periodicidade e enabled. O cron mensal somente enfileira novos candidatos quando existe dado Gold para a competência, e não cria 5.571 boletins por acidente. O fingerprint inclui **valores e metadados materialmente exibidos** (fonte, lote, recorte, data, totais, cobertura e estratos). Comparar fonte nova à versão gerada mais recente; se igual, não gerar nova. Uma revisão `PENDING_REVIEW` anterior vira `SUPERSEDED`; a última versão efetivamente pública continua visível até nova aprovação. O aprovador tem direito vigente e individual (`bulletin.approve` delegado) revalidado sob lock; versões superadas rejeitam com `409 VERSION_SUPERSEDED`. Despublicar `v2` zera o ponteiro público, sem ressuscitar `v1`. Republicar uma anterior exige nova decisão explícita e fingerprint auditado.

Notificações veterinárias elegíveis entram no processo mediante visão privada sanitizada para a pipeline; a Gold histórica é preservada, a nova Gold clínica tem proveniência independente. Competência animal por `data_notificacao` validada, sem classificar nulos no mês. O boletim pode usar raça **apenas quando existente e validada na fonte selecionada**; a planilha histórica registra SRD e duas raças específicas. Nenhuma fonte ESPORO v1.6 permite detalhe por bairro ou distrito, e toda apresentação usa denominador, completude e proteção para pequenos grupos. PDFs e HTML de boletim incluem fonte, data de extração, cobertura, diferenças e aviso de notificações ≠ casos confirmados.

## T-04 — Clínicas, ficha veterinária e retificações

Formulário **seis etapas** (não quatro): **1 Clínica e notificador; 2 Animal; 3 Agravo e diagnóstico; 4 Município de notificação e contexto de residência/exposição; 5 Evolução/anexos; 6 Revisão/confirmação**. Campos adicionais clínicos indicados na v1.4 são propostas **sujeitas à ficha homologada**; a implementação usa dicionário versionado com campos obrigatórios mínimos de proveniência, clínica, espécie, sexo, castração, idade categorizável, data ou motivo de ausência, e consentimentos/base legal aplicáveis; não impor diagnóstico ou tutor obrigatório sem homologação. Número da notificação e `source_event_id` são gerados no servidor.

Estados `DRAFT` (local ou servidor), `SUBMITTED`, `UNDER_REVIEW`, `VALIDATED`, `REJECTED`, `CANCELLED`, `SUPERSEDED`. Após envio, representante não altera linha original: **retificação** cria evento com `revision_of_id` e versionamento; **cancelamento** cria evento de cancelamento com motivo, actor, data. Apenas versões vigentes e validadas entram na visão de ingestão; pipeline que já publicou versão antiga produz nova publicação com correção (não faz DELETE silencioso de Gold auditada). Submissão requer `Idempotency-Key`, vínculo ativo e clínica ativa verificados sob lock. Para dados sensíveis de tutor, coletar o mínimo necessário conforme ficha e base legal confirmadas; **não** transmitir dados pessoais à Gold agregada.

**Integração com Gabriel:** preservar literalmente as cinco dimensões e códigos de `esporo/gold.py` e `esporo/load.py` da branch `main`; copiar com testes e migration segura. Um enriquecimento versionado da fonte histórica pode armazenar raça **como dimensão adicional**, sem sobrescrever fatos ou alterar somas antigas. Não adicionar bairro/distrito à Gold clínica ou histórica na V1.6. A inserção de nova dimensão requer versionamento, testes de reconciliação e aprovação de epidemiologia; não é migração destrutiva.

## T-05 — Perfil, CEP, auditoria e CSV

Perfil mantém foto autorizada e informações profissionais não sensíveis. `GET /api/v1/me/activity` exibe **somente próprios** eventos sanitizados; Chefe Geral tem leitura de auditoria global mediante finalidade explícita e log da consulta; Administrador tem auditoria operacional apenas de usuários não administrativos, nunca eventos de Chefes Gerais. Nunca expor hash/token/IP sem necessidade; logs de acesso são segregados dos de negócio e com política de retenção.

Proxy CEP: `GET /api/v1/addresses/postal-code/{cep}` com CEP de oito dígitos, disponível a Chefe Geral, Agente Epidemiológico gestor de clínica e Administrador se autorizado a cadastrar endereços; **30 requisições/min/usuário**, timeout total **3s**, cache PostgreSQL TTL **30 dias** em `veterinary.postal_code_cache`, sem reutilizar Redis de sessão. ViaCEP é sugestão de fornecedor externo, sujeito à disponibilidade e política; falha retorna `503 POSTAL_CODE_PROVIDER_UNAVAILABLE` e **permite entrada manual** de endereço sem autocompletar informação falsa.

Exportação autorizada do mapa: CSV **UTF-8 BOM** com cabeçalho semântico máquina (`metric,sourceDataset,publicationFingerprint,territoryCode,...`), arquivo de metadados `.json` associado ou cabeçalho comentado explícito, delimitador negociado e prevenção de CSV formula injection (prefixo apóstrofo nas células iniciadas em `= + - @`, após trim de caracteres de controle). Exportação exige grant do respectivo mapa e conta ativa; nunca exportar dados individuais sob disfarce de tabela agregada. Aviso "notificações não equivalem a casos confirmados" e cobertura são obrigatórios.

## T-06 — UX e acessibilidade

Navegação mobile-first a partir de **320 px**, fontes legíveis, alturas de toque adequadas, navegação por teclado, foco visível e não obscurecido, `aria-live` para erro/andamento, indicadores de progresso por seis etapas, confirmação antes de ações destrutivas, skeleton que não revela recursos antes da autorização. Rotas de dashboard preservam intenção após login; não renderizam dados em cache de outro usuário. Design tokens de erro, sucesso, aviso, foco e mapa estão em `Manual_Marca_NSS_v1_2.md`; modo escuro **não entra na V1**, portanto o teste de dark mode do manual antigo é removido do gate V1 e permanece como design futuro. O contraste e fluxos de acessibilidade V1 seguem **WCAG 2.2 AA** como alvo de engenharia e LBI aplicável.

Rascunhos clínicos sensíveis ficam **somente em memória do React** na V1; pode haver persistência no servidor via rascunho autenticado e escopado com TTL de **24h**, **nunca** dados clínicos em localStorage/IndexedDB não criptografado no computador compartilhado. Em `401`, reautenticação in-place mantém o estado da aba sem gravá-lo em disco; logout e troca de conta destroem dados de memória e limpam caches IndexedDB do antigo usuário. Arquivos interrompidos não são reabertos automaticamente; a tela oferece nova tentativa idempotente. Nenhuma interface promete continuar upload via chunks sem implementação.

## T-07 — Integração do código veterinário e compatibilidade nacional

Partir da branch nacional da pipeline e aplicar **somente** módulo ESPORO (`gold.py`, `load.py`, `run.py`, testes) com origem `main/feature/pipeline`, preservando a política nacional de SINAN/IBGE/CNES. Executar diff seletivo, testar Bronze→Silver→Gold→Load animal, validar as cinco dimensões antigas e os códigos, o mapeamento categórico de idade e raça (em extensão versionada), o município de notificação, competência pela `Data da Notificação`, e assegurar nenhum impacto nas consultas nacionais. A base atual da branch nacional executa apenas Bronze/Silver de ESPORO: não afirmar pipeline animal integrada antes da merge/teste. Implementar a migração da tabela animal com bloqueio de tabela não vazia, **sem `DROP` silencioso**. Atualizar a migração central com assinatura e rollback documentado.

## T-08 — Contratos HTTP, erros, idempotência e cache

Os contratos em `contracts/openapi-nss-v1.6.yaml` são o **contrato mínimo novo**. Erros usam `application/problem+json` (RFC 9457, sucessor do RFC 7807), campos `type,title,status,detail,instance,code,requestId,fieldErrors[],retryAfterSeconds?`, sem stacktrace ou dados pessoais. `X-Request-Id` é gerado/validado na borda, propagado Caddy→Java→logs/audit, com limite de caracteres, sem permitir log injection. `Idempotency-Key` obrigatório em operações críticas (`POST` submissão e uploads, aprovação/decisão/convites): UUID, escopo `(actorId,route,key)`, fingerprint do corpo e prazo de retenção **24h**; repetição equivalente retorna a resposta persistida; corpo divergente `409 IDEMPOTENCY_CONFLICT`; processamento em curso `409 IDEMPOTENCY_IN_PROGRESS` com `Retry-After`. Conflitos em operações que não foram comitadas não consumirão chave definitivamente.

Paginação com `page,size,totalElements,totalPages,hasNext`; `size` máximo 20 em conteúdo público. `GET /api/public/search?q=&type=&from=&to=&page=&size=` somente pesquisa conteúdo publicado. Upload streaming recebe limite por arquivo, por usuário e teto de proxy; 300s é timeout de operação, não garantia de recuperação. Todos os novos endpoints têm OpenAPI, schema de request/response, códigos de erro, segurança e teste contrato. Autorização nunca depende do frontend; nova API animal não reutiliza filtros de idade humana por similaridade de nome.

## T-09 — Critérios de release e homologação

`GO` apenas se: migrations verificadas em cópia e banco vazio; testes de autorização e concorrência; integração Gabriel sem regressão; reconciliação de Gold e cobertura por fonte; endpoints OpenAPI; cache epoch e publicação; backup e restore em host distinto; fila SMTP com reenvio; estudos de acessibilidade; comunicação da marca/logos e ficha clínica formalmente aprovadas; textos LGPD/políticas revisados por responsáveis competentes. Indicadores p95 e orçamentos de memória devem ser medidos em QA e aprovados como SLO, não apenas copiados como metas certificadas.

# Decisões transversais DT-02 a DT-13

## DT-02 — Duas permissões independentes

A matriz efetiva é `active_user AND (automatic_role_for_map OR explicit_grant_for_map)` e a autorização deve ser conferida no backend. Membro de município não recebe automaticamente mapa. Agente gestor só pode delegar visão animal a representantes de suas clínicas; grant humano requer chefia/admin. Remoção de papéis/grants aumenta a revisão da conta no mesmo commit.

## DT-03 — Rate limiting distribuído e modo de falha

**Redis existentes:** sessão (`redis`), rate limit (`redis-rate-limit`), analytics (`redis-analytics`). O quarto (`redis-public-cache`) é **novo e aprovado**. O Redis de rate limit atual já falha fechado nas rotas de autenticação. Política final: login, refresh, reset, confirmação, solicitação pública, convite e mutações sensíveis → **fail-closed 503** na indisponibilidade do rate-limit distribuído, sem mascarar como `429`; consultas públicas somente de leitura → limiter local conservador por instância (IP + global) e degradar para `503` caso não exista capacidade segura; APIs de mapa autenticadas → limiter local conservador e acesso apenas após autorização no banco; exportação/upload → fail-closed 503 quando não for possível aplicar quota distribuída. Métricas e alerta crítico por falha Redis. Nunca liberar força bruta por fallback `fail-open`.

Quotas iniciais complementares: login 10 falhas/15 min por conta + 60 tentativas/min/IP e global calibrável; solicitação pública 5/h/IP + 3 pedidos verificados/30d/e-mail; reenvio de confirmação 5/h/e-mail; proxy CEP 30/min/usuário; APIs de leitura por usuário e IP proporcionais ao custo; exportações com concorrência 1/usuário; uploads 1 simultâneo/conta por município; workers com cotas de fila. `Retry-After` em todo `429`. Contadores de e-mail usam `HMAC-SHA-256` após normalização validada, já praticado na autenticação existente.

## DT-04 — Normalização/anti-enumeração de e-mail

Validar comprimento/sintaxe antes de chavear quota Redis; normalizar sem reinterpretação insegura de provedores (não remover pontos/`+` arbitrariamente), hash HMAC do normalizado com segredo independente, tempo de resposta homogêneo nas rotas públicas e e-mails com instruções internas específicas. Nunca devolver "usuário existente" em respostas públicas.

## DT-05 — Reenvio após recusa

Reenvio permitido após 72h da decisão negativa, sujeito à quota de 3 pedidos verificados/30 dias e a limites anti-abuso por IP; nova solicitação é ID distinto e referencia a anterior para auditoria. Solicitações expiradas sem confirmação não se confundem com indeferidas.

## DT-06 — SMTP via outbox persistente

Eventos e template versionado são gravados no **mesmo commit** que cria o fato operacional, com payload mínimo e sem token em texto claro persistido. Worker usa `FOR UPDATE SKIP LOCKED`, lease, idempotencyKey e `attempt_count`; 6 tentativas com atrasos **1m, 5m, 15m, 1h, 4h, 12h**, adicionados após cada falha transitória; erro SMTP permanente 5xx de destinatário (por exemplo 550) pode ir imediatamente para `FAILED_PERMANENT`, registrando classe sem corpo completo. Após esgotamento, DLQ e alerta. Chefe Geral/Admin autorizado reenvia em UI criando novo evento auditado; reenvio de tokens revoga token anterior e emite um novo, nunca reutiliza link expirado. A semântica é **ao menos uma tentativa**, não garantia de entrega exata; deduplicação é por evento/template e orientação de cliente, sem alegar exactly-once no SMTP.

## DT-07 — Dupla conferência e idempotência

Etapa 1 coleta; Etapa 2 revisa e exige checkbox de ciência/precisão com botão final. Token CSRF em operações com cookie, `Idempotency-Key` preservada por retry de mesma tentativa. Servidor valida tudo novamente; desabilitar botão no React reduz duplo clique, mas não substitui trava transacional.

## DT-08 — Lei de Jakob e sistema de componentes

Componentes consistentes de formulário, revisão, erro, modais e tabela; uma experiência previsível não significa ocultar contexto técnico. Navegação responsiva preserva labels e semântica, inclui estados vazios e de parcialidade epidemiológica. Seis etapas da ficha veterinária e duas da solicitação pública são mandatórias nesta versão.

## DT-09 — Cache editorial público isolado

`redis-public-cache` cacheia somente conteúdo **público** já aprovado: notícias, boletins, equipe institucional e páginas legais publicadas, com TTL sugerido **120 s** para listas/detalhes e **600 s** para páginas institucionais. Versão de namespace autoritativa está em `operational.cache_epochs(namespace,epoch)`. Em cada requisição o Java obtém a epoch do PostgreSQL ou usa cache local de **até 1 segundo** apenas quando permitido pelo SLO de despublicação; por segurança, **detalhe de conteúdo retirável e mídia** confirma ponteiro publicado no banco antes de usar cache. Toda publicação, despublicação, alteração da equipe institucional ou documento legal incrementa epoch na **mesma transação** que muda conteúdo. Falha Redis: bypass no PostgreSQL sem armazenar conteúdo prévio. Chave de cache inclui epoch, filtros canônicos, página, locale e política de visibilidade; não usar `SCAN/DEL` para invalidação.

## DT-10 — Identidade visual

A marca ilustrada `public/logo.jpg` da branch `feat/preview-portal-mock-2026` é **candidata**; hash do blob Git `4b94b0068e2e0f14d33910914bdb74664614e7fc` declarado no Manual v1.0, sujeito à conferência de bytes, direitos e aprovação da Comunicação UENF. Até lá, usar marca **tipográfica NSS** já existente na `HomePage.tsx` e nome textual por extenso. Design tokens completos, proporções, variantes de imagem, regras de contraste, mapas e e-mail estão em `Manual_Marca_NSS_v1_1.md`. Logo institucional nunca é apropriado como obra do núcleo sem licença.

## DT-11 — Sobre e hierarquia institucional

A página Sobre é predominantemente estática no frontend: missão, descrição, história, instituições, logos, hierarquia, metodologia, fontes, referências e links não são gerenciados pelo backend. Somente **Chefe Geral** administra e publica os integrantes da equipe; não há etapa editorial delegada ao Escritor-Chefe. A equipe sem conta técnica é permitida. Cada integrante possui identificador estável, nome de exibição, cargo, descrição, fotografia opcional, redes sociais e visibilidade; a ordem é a posição no array JSONB `team` de `institutional.about_revisions.content_json`, sem campo separado. `GET /api/public/team` exclui integralmente integrantes ocultos; `GET` e `PUT /api/v1/institutional/team` são exclusivos do Chefe Geral e usam `If-Match`, auditoria e epoch `institutional`. Fotografias reutilizam o armazenamento CMS e só são públicas quando referenciadas por membro visível. A coleta de órfãos preserva fotos referenciadas pela equipe publicada. A hierarquia e os nomes institucionais estáticos da página mantêm: **UENF → PROPPG/PROEX → CCTA/CCT/CBB → LSA/LCCOMP/LRB → NSS**. Grupos são pares, sem subordinação interna. `LRB` depende de confirmação de nome/logo; não inventar logomarca nem substituir marca oficial. Fotos, cargos, redes sociais e descrições públicas só após base/autorização correspondente.

## DT-12 — E-mails transacionais e nove eventos

Layout NSS/UENF responsivo, `max-width:600px`, logo aprovada ou fallback tipográfico, texto puro, HTTPS, CTA para sessão autenticada, rodapé e privacidade. Templates: `INVITATION`, `PASSWORD_RESET`, `VERIFY_EMAIL`, `ACCESS_REQUEST_RECEIVED`, `ACCESS_REQUEST_REVIEW`, `ACCESS_APPROVED`, `ACCESS_DENIED`, `BULLETIN_PENDING_REVIEW`, `FILE_RECEIVED`, `VET_NOTIFICATION_RECEIPT`. **Observação de contagem:** o RFC v1.4 dizia nove *eventos* contando `ACCESS_APPROVED/DENIED` como um grupo; ao separar as duas chaves, existem **10 chaves de templates** e **9 categorias de evento**. O Manual v1.0 tinha oito grupos; a revisão 1.1 resolve a diferença. Recibo veterinário vai ao **representante autor da submissão**, com protocolo/clínica/estado, sem dados identificáveis de tutor/animal; gestores recebem aviso operacional somente se configuração permitir, também sem dados pessoais.

## DT-13 — LGPD, Marco Civil, acessibilidade e transparência

Implementar inventário de tratamento e base legal por finalidade, medidas de minimização, controle de acesso, logs necessários, canal para titulares, procedimento de incidentes, contato e revisão humana da retenção. O direito de eliminação **não** equivale a apagar toda evidência compulsoriamente: registrar decisão caso a caso, retenção legal e restrições. Tombstone com `user_id` recuperável é **pseudonimização**, não anonimização nos termos da LGPD; removidos nomes/e-mails de projeções públicas, isoladas associações pessoais quando guarda for necessária. Planilhas brutas com dados pessoais exigem política institucional de temporalidade antes de produção.

Marco Civil da Internet art. 15 (registros por seis meses) **não se aplica automaticamente a toda plataforma universitária**: a regra tem condições específicas de enquadramento e a decisão de base/prazo cabe ao jurídico institucional. Não tratar CDC/arrependimento/checkout como obrigação de portal sem comércio. A acessibilidade digital é requisito aplicável à instituição e segue meta WCAG 2.2 AA. O site fornece páginas `/privacidade`, `/termos`, `/acessibilidade`, `/contato`, aviso sobre cookies/terceiros, dados institucionais oficiais e canal LGPD. Cookies estritamente necessários não justificam banner coercitivo; embeds opcionais só carregam depois de ação/consentimento quando aplicável. A frase "Todos os direitos reservados: Núcleo de Situação de Saúde – UENF" não aparece até confirmação de titularidade e redação com a Comunicação/Jurídico, respeitando dados e softwares abertos.

# Contrato de modelos relacionais e índices

O arquivo `migrations/0003_0006_domains.sql` contém o **DDL de referência implementável** com guardas, enums/checks e índices parciais. As relações centrais são:

| Schema / tabela | PK e restrição principal | Propriedade relevante |
|---|---|---|
| `public.users` existente | `id`, e-mail normalizado único | `account_version` ampliada para permissões |
| `identity.roles`, `identity.user_roles` | code único; vínculo por ID com índice ativo parcial | multi-role e último Chefe Geral |
| `identity.user_grants`, `identity.access_requests`, `identity.one_time_tokens` | IDs, version, token_hash único | grants mapa, anti-enumeração e TTL |
| `veterinary.clinics`, `clinic_agents`, `clinic_memberships` | IDs + índices parciais ativos | gestor N:M, re-convite e sucessão |
| `veterinary.notifications`, `notification_events` | ID + evento imutável | submissão e retificação/cancelamento |
| `municipal.municipality_memberships`, `municipal.uploads`, `upload_validations` | ID, município + sha256 | vínculo N:M, reenvio, quarentena |
| `cms.posts`, `cms.post_revisions`, `cms.assets`, `cms.asset_references` | ponteiros/revisões e digest | publicação/retirada/SEO |
| `bulletins.auto_scopes`, `bulletins.issues`, `bulletins.revisions`, `bulletins.publication_checkpoints` | fingerprint único no escopo | worker idempotente e aprovação |
| `messaging.outbox`, `messaging.email_template_versions` | idempotency key e tentativas | entrega SMTP durável e templates |
| `operational.idempotency_records`, `operational.cache_epochs`, `audit.user_activity_events` | chave composta e epoch | repetição, invalidação e auditoria |
| `institutional.about_revisions` (JSONB `team`) | revisão, autoria e versão da equipe | apenas equipe dinâmica da página Sobre |
| `veterinary.postal_code_cache` | CEP único | TTL 30 dias |

**Invariantes extras:** flags `status='ACTIVE'` não se tornam únicas por `UNIQUE(user_id, clinic_id)` **sem predicate**; convites expirados nunca criam vínculos; `REJECTED` de revisão nunca produz ponteiro público; não quebrar FK ao pseudonimizar; JSONB de conteúdo inclui schemaVersion; qualquer `asset` público está ligado a revisão publicada; hashes e paths são opacos; anexos pessoais não saem do schema operacional; `sourceFingerprint` mantém representatividade dos dados expostos.

# Contrato HTTP e exemplos normativos

O contrato OpenAPI v1.6 suplementar enumera rotas, parâmetros, papéis e erros. Exemplos de payloads obrigatórios:

**Erro HTTP 409** (`application/problem+json`):

```json
{"type":"https://nss.uenf.br/problems/version-conflict","title":"Conflito de versão","status":409,"detail":"O recurso foi alterado. Atualize antes de prosseguir.","code":"VERSION_CONFLICT","requestId":"b06d0b4b-e6f6-4307-90d4-711d953a33bb","fieldErrors":[]}
```

**Página pública de notícia:**

```json
{"items":[{"id":"4dfb4b2c-8d83-4665-aa8b-2c74d8f749fa","slug":"boletim-novembro","title":"Boletim de novembro","publishedAt":"2026-11-20T19:00:00Z"}],"page":0,"size":20,"totalElements":1,"totalPages":1,"hasNext":false}
```

**Mapa animal MUNICIPAL — exemplo contratual de resposta (dados ilustrativos):**

```json
{"metric":"notifications","disease":"ESPORO","sourceDataset":"ESPORO_HISTORICAL_GABRIEL","publicationFingerprint":"sha256:exemplo-ilustrativo","geographicBasis":"NOTIFICATION_MUNICIPALITY","geographicLevel":"MUNICIPALITY","definitionVersion":"1.6","coverage":{"status":"PARTIAL","eligibleRecords":10,"mappedRecords":10,"unknownTerritoryRecords":0,"unknownAgeRecords":7,"unavailableDimensions":["NEIGHBORHOOD","DISTRICT"]},"items":[{"territoryCode":"MUNICIPIO_IBGE_VALIDADO","notificationsTotal":10}],"disclaimer":"Exemplo ilustrativo. Apenas município de notificação; bairro e distrito indisponíveis. Fontes históricas e clínicas não são somadas."}
```

**Publicação humana:** mantém compatibilidade das rotas e semântica do `NSS-deployment/contracts/api-v1.md`; a V1.5 acrescenta os campos de proveniência/fingerprint opcionalmente por evolução aditiva, sem quebrar clientes atuais.

# Catálogo de estados, falhas e políticas operacionais

| Domínio | Estados e transição final | Concorrência e política |
|---|---|---|
| Solicitação | `AWAITING_EMAIL→PENDING_REVIEW→APPROVED/REJECTED`; `EXPIRED` | lock por pedido/e-mail; 1 decisão |
| Convite | `PENDING→ACCEPTED/EXPIRED/REVOKED` | lock de vínculo/clínica; vínculo ativo único |
| Clínica | `ACTIVE→INACTIVE`; eventual reativação aprovada | gerentes N:M; nenhuma submissão em inativa |
| Notificação | `SUBMITTED→UNDER_REVIEW→VALIDATED/REJECTED`; retificação gera evento novo | idempotência; origem imutável |
| Upload | `RECEIVING→VALIDATING→VALID/QUARANTINED/REJECTED`; `SUPERSEDED` lógico | limite admissão, digest e temporário |
| Notícia | `DRAFT→IN_REVIEW→PUBLISHED/REJECTED/CHANGES_REQUESTED`; retirada `UNPUBLISHED` | version otimista, ponteiro único |
| Boletim | `PENDING_REVIEW→PUBLISHED/REJECTED/SUPERSEDED`; retirada `UNPUBLISHED` | checkpoint, lock e fingerprint |
| SMTP | `PENDING→LEASED→SENT` ou `FAILED_PERMANENT`; retry | `SKIP LOCKED`; at-least-once |
| Cache | epoch crescente em banco | não servir versão despublicada |

**Requisição concorrente à revogação:** o commit da revogação é o limite de visibilidade: uma requisição já autorizada antes do commit pode terminar (não há revogação retroativa de bytes enviados), mas toda nova autorização após o commit observa versão atual. Ações mutantes exigem segunda validação sob lock para evitar commit após revogação. **Risco de concorrência não deve ser "resolvido" apenas com polling no Redis**.

# Plano de implementação por dependência

**Entrega 0 — preservação, ESPORO municipal e migração:** congelar SHAs e fixtures de referência, integrar Gabriel com município de notificação, idade NI, data válida e raça histórica sem regressão humana, revisão de `0003` abortando com dados legados, harmonizar migrações e roles, aumentar `account_version`/autorização e criar tabelas mínimas `identity`, `audit`, `operational`. Não alterar fatos históricos nacionais por convenience.

**Entrega 1 — segurança e identidade:** matriz nove papéis; step-up; último chefe transacional; solicitações; convites/TTL; outbox; rate-limit de falhas, HMAC, continuidade; testes de corrida e autenticação.

**Entrega 2 — conteúdo público e marca:** editor JSONB, revisão, mídia controlada, cache público versionado, busca/paginação, página Sobre estática no frontend e equipe dinâmica, template de e-mails, marcas oficiais após aprovação.

**Entrega 3 — dados operacionais:** municípios e upload seguro; clínicas e representantes N:M; ficha veterinária de seis etapas; retificação/cancelamento; ponte de extração minimizada pipeline→Gold clínica; sem misturar histórico com web.

**Entrega 4 — boletins e QA:** polling de publicação, calendário elegível, fingerprints, aprovação, PDF com cobertura, invalidação de mapa/IndexedDB; acessibilidade e fluxos E2E; restore em host externo; homologação clínica/comunicação/jurídico e abertura para produção.

Cada entrega cria PR com migration, OpenAPI, testes positivos/negativos, documentação, métricas e plano de rollback. A publicação só ocorre após aprovação dos responsáveis; **"pronto para desenvolvimento" não equivale a "homologado para produção"**.

# Plano de testes de aceitação — TST-AUD-001 a TST-AUD-022

Os 22 cenários do relatório do Gemini são incorporados como requisitos verificáveis, com distinções de código real:

| Teste | Resultado objetivo esperado |
|---|---|
| `TST-AUD-001` | Dois Chefes Gerais se rebaixam simultaneamente: exatamente uma operação efetiva; remanescente ≥1; erro 409 |
| `TST-AUD-002` | Role/grant removido: o mesmo JWT não autoriza **nova** requisição após commit; refresh também sem grant |
| `TST-AUD-003` | Promoção administrativa sem step-up: `403 STEP_UP_REQUIRED` |
| `TST-AUD-004` | 20 logins paralelos inválidos: Lua limita reservas; ≤10 verificações de senha por janela/conta |
| `TST-AUD-005` | Redis de rate limit fora: login/reset 503; leitura degrada apenas no limiter seguro; alerta |
| `TST-AUD-006` | E-mail existente na solicitação não altera resposta pública, não cria conta duplicada |
| `TST-AUD-007` | Tokens de verificação/convite/reset/protocolo/primeiro acesso expiram na fronteira de relógio |
| `TST-AUD-008` | Representante revogado pode ser convidado de novo; histórico da revogação permanece |
| `TST-AUD-009` | Clínica sem gestor recebe novo agente via Chefe Geral; terceiro não gestor recebe 403 |
| `TST-AUD-010` | POST de notificação duplicado com mesma chave+body devolve mesmo ID; body diferente 409 |
| `TST-AUD-011` | CSV igual→409, correção com hash novo→registro encadeado, XLSX malicioso→isolado |
| `TST-AUD-012` | Upload admitido com teto 100 MiB não falha se configuração muda a 50 MiB; novos obedecem novo teto |
| `TST-AUD-013` | Novo snapshot humano ou animal municipal altera `publicationFingerprint` no backend e IndexedDB após `/metadata` |
| `TST-AUD-014` | Lote novo marca revisão pendente anterior como SUPERSEDED; aprovação obsoleta 409 |
| `TST-AUD-015` | Despublicar boletim v2 não restaura v1; detalhes/listagens 404 ou omitem entrada |
| `TST-AUD-016` | Idades web 0m/11m/12m/3a11m/10a11m/11a0m, nulos e faixas históricas geram códigos corretos; data histórica usa Data da Notificação |
| `TST-AUD-017` | Imagem exclusiva de post retirado retorna 404; compartilhada por post público continua 200 |
| `TST-AUD-018` | 45 notícias → 3 páginas com totais; busca acentuada; equipe pública atualiza ao publicar |
| `TST-AUD-019` | Admin não recebe evento de Chefe Geral; usuário comum não consulta proxy de CEP |
| `TST-AUD-020` | Sessão expira durante formulário: reautenticação in-place mantém apenas memória da aba; outro operador não lê rascunho |
| `TST-AUD-021` | SMTP 550→DLQ e alerta; retry/manual não duplica operação e token reemitido é novo |
| `TST-AUD-022` | Restore PostgreSQL+arquivos valida manifesto SHA-256 dentro de RTO **medido**; migração 0003 aborta com tabela animal não vazia |

**Testes complementares acrescidos pela revisão:** retorno de evento veterinário retificado após Gold; não dupla contagem de origem histórica+web; invalidação após falha parcial do Redis público; acesso à mídia por URL antes/depois do commit de despublicação; validação de permission_version no PostgreSQL mesmo com Redis antigo; ataque por fórmulas CSV e macro XLSX; mudança de clínica durante rascunho; mapa com 0 vs UNAVAILABLE, nível municipal único, e CNES inválido não usado para bairro; garantia de não divulgação de token em log/email; exibição textual de LBR/LRB com homologação pendente, sem logo não autorizado; timestamp de publicação e competência fora do fuso local; `Idempotency-Key` em duas instâncias do Java.

# Decisões adicionais da revisão 1.6 — ESPORO e protótipo

## DEC-ESP-05 — Inventário verificável da fonte histórica

Fonte: planilha local `banco_sivs_esporo_animal_campos_23_09_26.xlsx`, 258 linhas de dados e 61 colunas, revista em 22/11/2026. O arquivo bruto contém dados pessoais e **não deve** ser distribuído no pacote nem versionado em repositório. O quadro documenta apenas contagens agregadas e esquema de campos; a implementação reexecuta o perfilamento a partir do arquivo custodiado, com checksum versionado e validação da origem.

| Aspecto | Evidência observada na fonte | Tratamento normativo |
|---|---:|---|
| Registros | 258 | Preservar cardinalidade de ingestão e reconciliação por lote |
| Município de notificação | Campos dos Goytacazes em 258 | Normalizar por catálogo IBGE e registrar evidência da resolução |
| CEP do responsável | 216 zeros; 42 nulos | 0 e nulo são CEP inválido; não geocodificar bairro |
| CNES | 6298109 em 256; duas divergências | Preservar bruto/validade; não geocodificar ou condicionar bairro |
| Data de envio | 1980-01-01 em 258 | Marcador não confiável, ignorar como competência |
| Data da Notificação | 13/08/2025–22/09/2026 | Campo temporal primário, com parsing rigoroso |
| Idade do Animal | 183 vazios; 75 por faixa | Vazios → código 0 (`NÃO INFORMADO`) |
| Espécie | 252 Felinos; 6 Caninos | Normalização categórica sem imputação |
| Raça | 256 SRD; 2 Outros | Resolver `Raça [Outros]`: Shih Tzu e Dachshund |
| Zona de moradia | 207 Urbana; 44 Peri urbana; 7 Rural | Preservar categoria separadamente de bairro |

**Interpretação:** contagem de linhas brutas não equivale automaticamente a casos epidemiológicos elegíveis ou confirmados. A Gold somente agrega registros que passam pelas regras versionadas de elegibilidade; a auditoria de descartes e suspeitas conserva o inventário e explica `total_original = elegíveis + excluídos_por_regra`, sem perder a identificação de eventos equivalentes/duplicatas.

## DEC-ESP-06 — Pipeline Bronze → Silver → Gold → Load

1. **Bronze:** armazenar planilha original em área restrita com hash SHA-256, batch ID e proveniência; não expor nomes de tutores, e-mails, telefones, IDs de resposta ou observações clínicas em logs ou tabelas analíticas.
2. **Silver:** normalizar colunas e dicionários; converter data exclusivamente de `Data da Notificação`; preservar `raw_cnes` e `cnes_validation_status`; construir município de notificação por normalização validada e manter residência como dimensão distinta. `idade_faixa_codigo=0` se nulo; raça pela coluna auxiliar `Raça [Outros]` com vocabulário versionado. Registro inválido vai à qualidade com motivo, não some silenciosamente.
3. **Gold histórica:** preservar tabela/agregações legadas de cinco dimensões e compatibilidade; versão enriquecida **não destrutiva** poderá prover `raca_codigo` e indicadores de completude se aprovada. Adotar somente município como unidade territorial; guardar bairro/distrito `NULL` ou não oferecer essas colunas. Agrupar por período, fonte, município, espécie, sexo, castração, faixa etária e raça validada quando exigida, preservando totais ao omitir dimensões.
4. **Load/publicação:** executar transação atômica para lote, metadados, cursor de publicação, fingerprint e evidências de qualidade, sem misturar fontes históricas e clínicas. `sourceDataset` obrigatório; `geographicLevel=MUNICIPALITY` invariável.
5. **Gold clínica web:** manter pipeline, schema e fingerprint independentes; usar município de notificação validado, nunca bairro, distrito ou localização automática da clínica. Revisões/cancelamentos seguem eventos vigentes e processo de republicação auditado.
6. **Consumidores:** Java seleciona fonte explicitamente, faz autorização e cache por fingerprint; frontend e PDF mostram município e disponibilidade; filtros de bairro/distrito não existem para animal. SINAN humano e seus mecanismos CNES **não são modificados**.

A ingestão histórica deve ser idempotente por lote/registro de origem com política explícita para correções e duplicidade. Não assumir que `ID da resposta` é globalmente único fora da fonte. O cálculo dos totais publicados é reproduzível, com diferenças e motivos registradas.

## DEC-ESP-07 — Semântica de idade e disponibilidade

- `NÃO INFORMADO` conta dentro do denominador de notificações elegíveis e tem bucket/linha visível na tabela de idades; o usuário **não** vê porcentagens normalizadas excluindo 183 desconhecidos sem indicação do denominador.
- Idade `0` = desconhecida, **não** animal de zero anos; `<1 ano` tem código diferente.
- `NO_DATA` = consulta válida à fonte publicada sem registros elegíveis naquele período; `UNAVAILABLE` = fonte não publicada, inacessível ou metadados insuficientes; `PARTIAL` = cobertura comprometida ou incompletude material identificada. Ausência de bairros/distritos é **dimensão não suportada**, não ausência de casos.
- Município de residência, município da notificação, unidade notificadora e local de exposição são conceitos distintos, jamais copiados entre si sem regra de proveniência.
- Percentuais de completude devem indicar numerador e denominador, e projeções por faixa e por raça devem somar ao total elegível quando suas categorias NI estiverem presentes. Não aplicar inferência de concentração territorial à localização do CNES.

## DEC-PROT-01 — Papel e limites do protótipo anexo

O arquivo de referência `nss-portal-prototipo-rfc-v1-5.zip` é **uma simulação estática**, auditada como experiência de usuário e atualizado neste pacote para `prototipo/nss-prototipo-rfc-v1-6/`. Sua existência estabelece referência de navegação, conteúdo visual, composição e fluxos, mas **não comprova** autorização Java, senha segura, JWT, persistência, SQL, SMTP, upload, Gold, LGPD ou homologação de marcas. As contas e o mapa de demonstração são fixtures, e os números negativos não podem entrar em ambiente epidemiológico real.

**Diretriz de integração:** adaptar os componentes e fluxos à stack React/TypeScript existente, sem copiar `js/app.js` monolítico para produção nem substituir arquitetura ou design system sem revisão. Contratos de autorização e validação residem no backend. Desabilitar padrões de demo, senha compartilhada, token de teste e acesso a contas sintéticas em build de produção.

## DEC-PROT-02 — Inventário de telas e responsabilidade real

| Grupo | Rotas/fluxos simulados | Critério de implementação |
|---|---|---|
| Público | `#/`, notícias, boletins, Sobre, contato, privacidade, termos, acessibilidade | Rotas públicas reais sem vazamento de dados protegidos, CMS e conteúdo homologado |
| Identidade | Entrar, primeiro acesso, recuperar senha, solicitar acesso (2 etapas), acompanhamento de pedido | API e transações de identidade reais, tokens hash/TTL/anti-enumeração |
| Protegido | Painel, mapa humano, mapa animal | Backend valida grants; cache não mistura conta/fonte; ESPORO municipal |
| Editorial | Redação, revisão de boletins | Revisão, aprovação, concorrência, publicação e despublicação transacionais |
| Veterinária | Clínicas, notificações em 6 etapas | Vínculos N:M, seleção de clínica, município de notificação, sem bairro animal V1.6 |
| Municípios | Arquivos CSV/XLS/XLSX | Validação server-side, streaming, quotas, quarentena e histórico |
| Administração | Usuários, auditoria, equipe | Nove papéis cumulativos, 2 grants, último Chefe, equipe administrável pelo Chefe Geral; demais conteúdos da página Sobre estáticos no frontend |
| E-mails | `emails.html` | 10 templates técnicos/9 categorias, HTML+texto, outbox e SMTP |

**Navegação simulada:** uma conta de teste por papel e cinco trincas de papéis; o protótipo contém 14 contas de ensaio. `VET_WEB_VERIFIED` e `ESPORO_HISTORICAL_GABRIEL` são selecionáveis e não são somadas. No painel animal, qualquer indicador inframunicipal e formulário de bairro foram removidos da **prévia v1.6**. O mapa esquemático não substitui a malha oficial municipal.

## DEC-PROT-03 — Identidade, acessibilidade e divergência de sigla

Usar Swiss Design, Minimalism e Bento Grid como **orientação visual descritiva** de tema claro, coerente com os tokens do Manual v1.2. Estados de ausência, erro, indisponibilidade, progresso e permissão precisam de texto, foco e acessibilidade. A hierarquia institucional de cinco grupos é preservada. O protótipo identifica o último laboratório como **LBR**, enquanto o texto da RFC v1.5 registrou **LRB** ainda não homologado. **Nenhuma sigla/arte deve ser declarada homologada**; a confirmação factual e o uso de marcas pertencem a `GOV-02`. A implementação deve deixar nome, sigla, URL e ativo configuráveis e evitar arte de origem desconhecida.

## DEC-PROT-04 — Regras de revisão visual e entrega

- Testar as larguras 320, 375, 768 e 1440 px e orientação variável; evitar scroll horizontal não intencional.
- Rotas e foco de teclado com semântica nativa; 6 passos da clínica, 2 da solicitação, feedback de erros, reconfirmação e perda segura de sessão.
- Não confiar em testes de protótipo para provar backend: exigir Playwright/Cypress contra servidor Java real e Testcontainers na integração.
- Para ESPORO no frontend: nível município em headline, chip e tabela; esconder seletor de bairro/distrito, apresentar idade `NÃO INFORMADO`, período de notificação, metadados de completude; duas fontes independentes e sem soma.
- A lista de e-mails deve corresponder a eventos reais, sem uso de token fixo de primeiro acesso.
- A página Sobre deve preservar a hierarquia e depender de governança documental, sem redesenhar logos de terceiros.


## Figura 3 — Prévia visual da saúde animal municipal (protótipo v1.6)

A captura seguinte foi obtida da aplicação estática com usuário fictício e **quantidades sintéticas negativas**, deliberadamente impossíveis como contagens reais. Serve apenas para validar a organização visual, separação de fontes e ausência de bairros. Os mapas oficiais e métricas reais são responsabilidade da aplicação React integrada à API.

![Prévia da saúde animal municipal, com fontes distintas e metadados de origem.](figures/prototipo_esporo_municipal_v1_6.png){width=92%}

## DEC-PROT-05 — Critérios de equivalência entre protótipo e produção

Não há exigência de reproduzir linha por linha o HTML/JS. Há exigência de equivalência de **fluxos observáveis**, textos metodológicos, estados, requisitos de acessibilidade, hierarquia institucional e decisões de papel. O frontend React pode reorganizar componentes mantendo compatibilidade com o Manual e dados reais. Se houver diferença visual deliberada, documentar decisão, screenshot comparativo, acessibilidade e aprovação da área responsável. Nunca copiar senha/fixtures/números negativos do protótipo.

# Plano adicional de testes — TST-ESP e TST-PROT

Os 22 `TST-AUD-*` permanecem **obrigatórios**, e os seguintes cenários são adicionados para V1.6:

| Identificador | Cenário | Resultado objetivo |
|---|---|---|
| `TST-ESP-001` | Fonte histórica com 258 registros e sem CEP válido | Municípios preservados; bairros e distritos ausentes; nenhum CNES é geocodificado |
| `TST-ESP-002` | `Data da Notificação` 2025 e 2026, `Data de envio` sentinela | Competência de cada linha vem da primeira; nenhum registro vai para 1980 |
| `TST-ESP-003` | Idade histórica 183 nulos | 183 códigos NI; totais por idade conciliam com elegíveis |
| `TST-ESP-004` | Raça Outros com campo auxiliar | Shih Tzu e Dachshund preservados, sem imputação SRD |
| `TST-ESP-005` | CNES irregular em 2 registros | Flag de qualidade; não descartar automaticamente município válido nem inferir bairro |
| `TST-ESP-006` | Município de notificação textual | Resolução determinística ao IBGE ou quarentena motivada; proveniência recuperável |
| `TST-ESP-007` | Agrupar por fonte, data e município | Igualdade dos totais reconciliados ao omitir dimensões NI |
| `TST-ESP-008` | Solicitar bairro/distrito animal via API antiga | Erro explícito de dimensão indisponível, nunca 200 com zero |
| `TST-ESP-009` | Alternar fonte histórica/clínica | Nunca somar ou mesclar automaticamente os dois conjuntos |
| `TST-ESP-010` | Data ou idade inválida | Registrar motivo; não inventar período nem idade |
| `TST-ESP-011` | Snapshot Gold e cache por fonte | Fingerprint diferente invalida Java/IndexedDB; sem vazamento entre fontes |
| `TST-ESP-012` | Evento clínico corrigido/cancelado | Série clínica republicada; histórico não sofre deleção silenciosa |
| `TST-ESP-013` | Dataset indisponível versus zero | `UNAVAILABLE`, `NO_DATA` e 0 têm respostas/estados distintos |
| `TST-ESP-014` | Exportação/boletim animal | Município único, `geographicBasis`, fonte, idade NI e metadados; sem bairro |
| `TST-PROT-001` | Usuário por nove papéis e cinco trincas | Menus coerentes e autorização real conferida no backend |
| `TST-PROT-002` | Visitante em rota de mapa | Não expõe dados protegidos via HTML, API ou cache |
| `TST-PROT-003` | Solicitação de acesso em 2 etapas | Revisão, confirmação e anti-enumeração no servidor |
| `TST-PROT-004` | Login, primeiro acesso, recuperação | Tokens reais e TTL; sem senhas de teste em produção |
| `TST-PROT-005` | Fluxo veterinário de 6 etapas | Município e data de notificação, idade NI, sem pedido de bairro na V1.6 |
| `TST-PROT-006` | Mapa ESPORO | Somente município, fontes distintas, sem filtros de bairro/distrito |
| `TST-PROT-007` | Upload municipal | CSV/XLS/XLSX com inspeção efetiva do backend |
| `TST-PROT-008` | Edição/publicação/despublicação | Versionamento e cache/epoch consistentes |
| `TST-PROT-009` | Página Sobre e logomarcas | Hierarquia configurável, ausência de arte não homologada |
| `TST-PROT-010` | Dez e-mails | HTML e texto com dados corretos e sem dados clínicos pessoais |
| `TST-PROT-011` | 320/375/768/1440, teclado e foco | Navegação sem scroll excessivo e critérios WCAG 2.2 AA |
| `TST-PROT-012` | Logout/troca de conta | Limpeza de rascunho e cache privado; autorização novamente aferida |

**Critério de homologação:** protótipo v1.6 ajuda a avaliar UX; software só é elegível a go-live quando implementações reais, 22 TST-AUD, 14 TST-ESP, 12 TST-PROT, regressões e gates institucionais tiverem evidência. Testes sobre planilha privada devem operar em fixture sanitizada no CI, não em XLSX com dados pessoais.

# Homologações institucionais e release gates

| Gate | Decisão técnica adotada para desenvolvimento | Verificação obrigatória antes do go-live |
|---|---|---|
| `GOV-01` veterinária | Seis etapas; fontes animais segregadas; apenas município; raça e idade com completude | Aprovar ficha, campos, base municipal de notificação e divulgação de completude |
| `GOV-02` marca | Fallback tipográfico; candidata `logo.jpg`; ordem cinco grupos | Comunicação aprovar direitos, assets oficiais, LRB e tagline |
| `GOV-03` LGPD | Contas/tombstones, retenção por classe, minimização e canal de titulares | Encarregado/Jurídico validar inventário, bases, temporalidade e políticas |
| `GOV-04` Marco Civil/rodapé | Sem afirmação automática de seis meses nem autoria exclusiva | Jurídico definir enquadramento, prazos, wording do rodapé |
| `GOV-05` TI/banco | Um banco/schemas; RPO/RTO como objetivos; backup externo | TI certificar storage, teste restore, secrets, rede, hostname, limites e SLO |
| `GOV-06` conteúdo | Escritor-Chefe publica notícias; Chefes/Agentes delegados aprovam boletins | Coordenação homologar lista inicial de auto_scopes e modelos |
| `GOV-07` dados | Humano nacional; Gold Gabriel preservada e municipal; fonte veterinária web segregada e municipal | Engenharia/Epidemiologia aprovar reconciliação, indicadores e divulgação de cobertura |

A ausência de homologação não deve ser disfarçada como implementação "pendente" no software: o comportamento técnico está fechado; **o lançamento daquela funcionalidade institucional fica bloqueado por gate explícito**. Não divulgar dados, logos ou textos que a instituição ainda não autorizou.

# Registro de rastreabilidade dos 32 achados

Classificação: **C** = confirmação documental com evidência de código compatível; **P** = parcialmente verdadeiro, pois existe mecanismo anterior; **D** = diagnóstico amplo/divergente com código, corrigido no texto. Não significa que a nova funcionalidade já exista.

| Achado | Situação no corte | Decisão de fechamento nesta revisão |
|---|---|---|
| AUD-001 | C | Fonte animal histórica preservada; ambas as Gold animais municipais; raça/idade com completude explícita e sem soma |
| AUD-002 | P | Já há `accountRevision`/consulta de usuário; ampliar a roles, grants, vínculo e autorização por recurso |
| AUD-003 | C | Lock `identity.roles` + guarda do último Chefe Geral + break-glass |
| AUD-004 | P | Primeiro acesso existente já tem expiração; tabela única de TTLs para novos fluxos |
| AUD-005 | C | Gestão N:M de clínicas, sucessão e inativação |
| AUD-006 | C | Modelos municipais, validação/quarentena, reenvio e hashing |
| AUD-007 | C | Políticas LGPD, distinção anonimização/pseudonimização e gate institucional |
| AUD-008 | P | Publicações Gold já registradas; definir polling/read-only e checkpoint no schema boletins |
| AUD-009 | P | Autenticação já falha fechada; estender matriz de falhas às novas rotas |
| AUD-010 | P | IndexedDB já invalida por usuário/dia; acrescentar epoch de publicação |
| AUD-011 | C | Bulletin SUPERSEDED, sem retorno automático de versões antigas e auto_scopes |
| AUD-012 | C | CMS com estados fechados e revisão ativa única |
| AUD-013 | C | Mídia servida por rota com verificação pública e GC |
| AUD-014 | C | `operational.cache_epochs`, institucional e documentos legais, bypass seguro |
| AUD-015 | P | Lua/HMAC já existem; passo reforçado, regra de senha e semântica de falhas ampliadas |
| AUD-016 | P | `DT_NOTIFIC` humano já implementado; ESPORO usa `Data da Notificação`; idades históricas nulas tornam-se NI |
| AUD-017 | C | RPO/RTO propostos, manifesto de mídia e teste de restore |
| AUD-018 | C | Problem JSON, OpenAPI, busca, paginação e upload streaming |
| AUD-019 | C | Agente gestor não é automaticamente notificador; vínculo clínico exigido |
| AUD-020 | C | Rascunho clínico apenas em memória na V1; tokens semânticos e light mode |
| AUD-021 | C | Outbox retry/DLQ e catálogo de 10 chaves/9 grupos incluindo recibo veterinário |
| AUD-022 | C | CEP autorizado, cache PostgreSQL, limite e fallback manual |
| AUD-023 | C | PK substituta e índice único parcial de memberships |
| AUD-024 | C | Nove papéis, grants não são papéis; mapa humano/animal independentes |
| AUD-025 | C | Formulário veterinário 6 etapas, solicitação 2 etapas, paginação com totalPages |
| AUD-026 | C | Sobre apenas por Chefe Geral; versão documental atualizada |
| AUD-027 | C | Fallback de destinatários, limite de admissão e multi-role explícito de contingência |
| AUD-028 | C | 404 e slug reservado, auditoria por escopo e CSV com proveniência |
| AUD-029 | P | CNES humano não mapeado já tratado; ESPORO não infere bairro por CNES e mantém cobertura municipal explícita |
| AUD-030 | C | Gates institucionais isolados da prontidão técnica; um DB/schemas aprovado como baseline de projeto |
| AUD-031 | C | `schemaVersion=1` bloqueia versões desconhecidas; evolução futura via migração |
| AUD-032 | C | `X-Request-Id` transversal e logs stdout estruturados incluídos na V1 |

# Revisão 1.7 — integração obrigatória da experiência mobile-first e dos 120 critérios

Esta seção integra o resultado da revisão de UX posterior à v1.6 e define a **nova referência de protótipo**. É um aditivo de interface, mantendo inalteradas as invariantes de dados/segurança da versão anterior; não valida serviços implementados. Consulte `decisoes/DELTA_V1_6_PARA_V1_7.md` para a precedência e `ux/MATRIZ_CATALOGO_120.csv` para avaliação individual da fundamentação. O catálogo traz recomendações derivadas dos livros (FT/SW) e complementos externos (EXT) que não devem ser atribuídos indevidamente às obras originais.

## Inventário de fontes do redesign e do controle

- Protótipo **preferencial** `prototipo/`: última reconstrução sistemática mobile-first recebida nesta conversa, incluindo HTML, CSS, JavaScript, testes e guia de design; substitui o protótipo de V1.6 apenas **para referência visual e de interação**.
- `ux/MATRIZ_CATALOGO_120.csv`: 60 critérios FT, 50 SW e 10 EXT; dos 120, 48 foram marcados como HTML validado, 30 parcial, 26 dependente da aplicação real, 10 pesquisa, 3 condicional, 2 homologação e 1 exemplo comercial não aplicável literalmente no relatório de origem.
- `ux/MATRIZ_44_ACHADOS.csv`: 44 achados/limitações (37 relatados como corrigidos no protótipo, 3 parciais e 4 para backlog), mantidos com seus limites de evidência; **não equivale** a validação do React atual.
- `ux/REQUISITOS_UXN_01_28.md`: requisitos normativos detalhados de comportamento e aceite, cada qual com referências FT/SW/EXT.
- `ux/ESTADOS_UI_E_ERROS.md`: estados e feedback que o design deve demonstrar, e o sistema real confirmar.

## DEC-UX-01 — Navegação e página inicial

A primeira tela apresenta destinos e ações imediatamente identificáveis, sem depender de rolar ou explorar um menu para encontrar a tarefa principal. No desktop, links principais ficam visíveis, com semântica e área de clique suficiente; não há barra de navegação superior com rolagem horizontal. No celular, um **único menu modal compacto**, aberto pelo cabeçalho, não altera o fluxo do documento, é fechado por destino, botão Fechar, Escape e backdrop, com contenção/restauração de foco e respeito às áreas reservadas aos gestos do sistema. O frontend React pode empregar componentes equivalentes que comprovem os mesmos resultados. Diferenciar botões de comando e links de navegação; ações com aparência de botão devem ser efetivamente acionáveis.

## DEC-UX-02 — Formulários, buscas e prevenção de erro

Em opções finitas e conhecidas, controles de seleção acessíveis são o padrão; texto livre só quando a informação exigida não pode ser escolhida de um conjunto apropriado. Campos de identidade, justificativa, dados específicos e observações continuam textuais quando necessário. Busca de endereço requer **seleção de uma opção identificada**: a prévia apresenta sugestões fictícias, mas a produção exige busca confiável, verificação de endereço e estados erro/vazio/selecionado. Erros aparecem ligados aos campos, com instruções visíveis, foco no primeiro erro e preservação de preenchimento. O pedido de acesso mantém duas etapas e a notificação veterinária mantém seis, com revisão final e idempotência do servidor.

## DEC-UX-03 — Conteúdo institucional e dados

A página Sobre exibe avatares neutros quando não existir fotografia aprovada; não inventa integrantes, retratos ou marcas oficiais. Preserva UENF → PROPPG/PROEX → CCTA/CCT/CBB → LSA/LCCOMP/LRB → NSS, com sigla final sujeita a GOV-02. A página inicial informa o que é público e o que exige autorização. Visualizações de saúde animal permanecem **somente municipais**, distinguindo as fontes e os estados `NO_DATA`, `UNAVAILABLE`, `PARTIAL` e zero calculado. Não publicar dados de demonstração ou afirmações sem proveniência.

## DEC-UX-04 — Critérios de qualidade verificáveis

Auditoria por teclado, fechamento/restauração de foco do modal, interação sem hover, leitores de tela, zoom e reflow, rótulos, contrastes, mensagens de erro e dados tabulares é mandatória. Medidas de LCP/INP/CLS, disponibilidade, idempotência e autorização só podem ser verificadas no React/API/infra real. Testes com usuários completam a evidência, não são substituídos por screenshots ou scanners.

## Matriz dos requisitos UXN-01 a UXN-28

| Requisito | Tema | Origem | Fase |
| --- | --- | --- | --- |
| UXN-01 | Entrada pública orientada a tarefas | FT-001,FT-010,FT-019,FT-023,FT-034 | Público; protótipo+React |
| UXN-02 | Navegação desktop inequívoca | FT-012,FT-020,FT-032,FT-033,EXT-002 | Protótipo+React |
| UXN-03 | Menu móvel contido e previsível | FT-020,FT-034,FT-049,EXT-002,EXT-003 | Protótipo+React |
| UXN-04 | Sem dependência de gestos ocultos | FT-006,FT-020,FT-034 | Protótipo+React |
| UXN-05 | Semântica de link e botão | FT-012,FT-019,FT-023,FT-024,FT-047 | Protótipo+React |
| UXN-06 | Hierarquia e foco | FT-002,FT-003,FT-010,FT-011,FT-012 | Protótipo+React |
| UXN-07 | Rotas, foco e histórico | FT-034,FT-040,SW-033,EXT-002 | Protótipo+React |
| UXN-08 | Controles dimensionados | FT-020,EXT-004 | Protótipo+React |
| UXN-09 | Campos de escolha e texto livre | FT-026,FT-027,FT-028,FT-029 | Protótipo+React |
| UXN-10 | Endereço pesquisado e selecionado | FT-008,FT-027,FT-029,SW-020 | Protótipo+React/API |
| UXN-11 | Formulários mínimos e finalidade de dados | FT-026,FT-030,SW-036 | Protótipo+React/backend |
| UXN-12 | Validação por campo recuperável | FT-005,FT-029,FT-042,FT-043,EXT-005 | Protótipo+React/backend |
| UXN-13 | Fluxos progressivos e revisão | FT-031,FT-034,FT-043,FT-044 | Protótipo+React/backend |
| UXN-14 | Não afirmar sucesso simulado | FT-039,FT-040,SW-022 | Protótipo+React/backend |
| UXN-15 | Estados de carregamento, vazio e erro | FT-038,FT-039,FT-040,FT-041,SW-025 | Protótipo+React/backend |
| UXN-16 | Proteção contra destruição acidental | FT-021,FT-024,FT-044 | Protótipo+React/backend |
| UXN-17 | Permissões e escopo legíveis | SW-031,SW-039,FT-040 | Protótipo+React/backend |
| UXN-18 | Semântica de mapa e dados | FT-037,FT-038,SW-033,EXT-006 | Protótipo+React/backend |
| UXN-19 | ESPORO só por município | FT-040,SW-022,EXT-008 | Protótipo+React/backend/pipeline |
| UXN-20 | Sobre institucional e equipe | FT-018,FT-048,SW-036 | Protótipo+React/CMS |
| UXN-21 | Conteúdo textual e microcopy | FT-024,FT-054,FT-055,FT-056 | Protótipo+React/CMS |
| UXN-22 | Acessibilidade verificável | FT-046,FT-047,FT-048,FT-049,EXT-001,EXT-002,EXT-003,EXT-004 | Protótipo+React/QA |
| UXN-23 | Mobile-first sem excesso de interface | FT-002,FT-033,FT-049,FT-050 | Protótipo+React |
| UXN-24 | Desempenho medido no sistema real | FT-057,SW-042,SW-043,EXT-009 | Produção/QA |
| UXN-25 | Pesquisa com públicos reais | FT-001,FT-032,FT-053,SW-038 | Pesquisa/homologação |
| UXN-26 | Integridade de formulários e estado | FT-022,FT-040,SW-025,SW-031 | React/backend |
| UXN-27 | Lista, tabela e filtros escaláveis | FT-035,FT-037,FT-038,SW-041 | Protótipo+React/backend |
| UXN-28 | Identidade e governança institucional | FT-018,SW-036,EXT-008 | Protótipo+React/CMS |

Os critérios e textos completos de cada requisito constam do anexo `ux/REQUISITOS_UXN_01_28.md`; os respectivos testes `TST-UXN-01..28` constam em `testes/PLANO_TESTES_E2E_INTEGRACAO_UX.md`. A aprovação destas verificações requer logs/evidências reais; o design estático apenas demonstra um subconjunto.

## Gate de integração e estratégia de rollout

A sequência da v1.6 Entrega 0–4 continua válida. Antes de integrar componentes do protótipo ao React, inspecionar a arquitetura atual e adaptá-los sem copiar código HTML de demo como se fosse serviço funcional. Repetir regressões de segurança, grants, Gold, cache e identidade. A UX não muda a API para simular comportamento: qualquer alteração de rotas ou dados exige contrato versionado e teste de compatibilidade. Mudanças institucionais dependem GOV-01..07.

---

# Fontes e responsabilidade de validação

1. **Fontes de código primárias:** branches/commits documentados no Controle Documental, com arquivos `app/pipeline/esporo/{gold,load,run}.py`, `src/main/java/.../JwtAuthenticationFilter.java`, `.../AuthRateLimiter.java`, `.../AccountType.java`, `src/features/dashboard/cache/dailyCache.ts`, `NSS-deployment/contracts/{api-v1,auth-v1}.md`, `NSS-database/migrations/0001/{app,analytics}.sql`.
2. **Documentos originais:** RFC da Plataforma NSS v1.4 (20/11/2026), Manual de Marca NSS v1.0 (20/11/2026), Auditoria Integral Gemini (32 achados). São evidências históricas, não normas que prevalecem em caso de conflito.
3. **Normas consultadas:** Lei 13.709/2018 (LGPD, artigos aplicáveis); Lei 12.965/2014 (Marco Civil); Lei 13.146/2015 (LBI, art. 63); WCAG 2.2/W3C. Aplicação concreta e prazos sujeitos à classificação do controlador institucional.
4. **Implementação:** o material suplementar SQL e OpenAPI é um **contrato de engenharia de referência**, deve ser revisado e testado pelos responsáveis dos respectivos repositórios antes de commit/migration. Não constitui evidência de CI verde nem execução de migração.


# Anexo A — Prompt executivo normativo para ESPORO (Codex)

# PROMPT CODEX — IMPLEMENTAÇÃO DA GOLD ESPORO V1.6

Trabalhe nos repositórios `NSS-pipeline`, `NSS-database`, backend Java, frontend React e deployment. Leia a RFC-NSS-001 v1.6 inteira; trate `DEC-ESP-01` a `DEC-ESP-07` como normas de implementação, não como sugestões. Compare HEAD e branches atuais com as evidências do corte de 20/11. Preserve o SINAN nacional, a Gold histórica de cinco dimensões, registros existentes e migrations históricas. Inspecione o schema e a planilha custodiada somente em ambiente autorizado; não exporte dados pessoais ao Git, logs ou relatórios.

Implemente: Bronze imutável, Silver validada, município de notificação, data de `Data da Notificação`, 183 idades ausentes como código NI em fixture de referência, 256 SRD + duas exceções preservadas, 2 CNES irregulares como flags, CEP inválido não usado e Gold unicamente municipal. Mantenha `ESPORO_HISTORICAL_GABRIEL` e `VET_WEB_VERIFIED` segregadas; jamais some sem deduplicação homologada. Registre métricas de completude, qualidade, snapshot e `publicationFingerprint` por fonte. Atualize API OpenAPI v1.6 e frontend: sem bairros/distritos animais, sem zeros artificiais, sem inferência por CNES ou clínica.

Use Superpowers/TDD, Context7, Graphify, skills PostgreSQL e revisão diferencial quando efetivamente disponíveis. Prepare migrations seguras, teste em PostgreSQL isolado e fixtures sanitizadas, valide Bronze→Silver→Gold→Load, preservação de contagens, concorrência, idempotência, API e UI. Execute `TST-ESP-001` a `TST-ESP-014` e teste regressão do SINAN. Gere matriz rastreável com arquivo/commit/teste/evidência. Não faça push nem deploy ou migração em produção sem autorização. Não declare sucesso por testes estáticos.

# Anexo B — Prompt executivo normativo para interface (Codex)

# PROMPT CODEX — INTEGRAÇÃO DO PROTÓTIPO NSS V1.6 AO REACT

Leia integralmente `RFC_NSS_v1_6_consolidado.md`, `Manual_Marca_NSS_v1_2.md` e `prototipo/nss-prototipo-rfc-v1-6/README.md`, examine os assets e a rastreabilidade. Identifique no frontend React a organização atual, rotas, autenticação, componentes, estilos, dados, telas e testes. Converta o protótipo em guia de experiência de usuário, **não copie o simulador monolítico para produção**; reutilize componentes existentes sempre que equivalentes. Mantenha o tema claro, responsividade mobile-first, Swiss/Minimal/Bento como linguagem visual, nove papéis, cinco trincas como fixtures de QA, grants independentes, formulários públicos (duas etapas) e veterinários (seis etapas), publicação de notícias, boletins, Sobre, equipe, uploads e dez e-mails.

Corrija a saúde animal para **nível municipal exclusivo** nas duas fontes e deixe bairro/distrito indisponíveis. Exiba idade `Não informado` e data de notificação com metadados de origem; não use localização CNES como residência. Identifique a divergência LBR/LRB no cadastro institucional e exija homologação antes da publicação de marcas. Remova de builds reais os números negativos de demonstração, contas de teste, senha e token fixos. Conecte APIs reais com validação no backend, teste sessão, permissão, cache e mensagens de indisponibilidade. Teste 320/375/768/1440, teclado, WCAG 2.2 AA, Playwright e `TST-PROT-001` a `TST-PROT-012`. Registre diferenças deliberadas em comparação com a prévia, capturas, acessibilidade e evidências. Não faça push/deploy em produção sem autorização.

# Anexo C — Controle de compatibilidade e fonte da verdade

1. A revisão 1.6 substitui todos os trechos da 1.5 que permitiam mapa animal por bairro, inferência via CNES ou tratavam raça como ausente em toda a série histórica.
2. O Manual de Marca NSS v1.2 conserva integralmente as regras técnicas v1.1 e acrescenta o uso do protótipo e a semântica de ESPORO municipal; não constitui homologação de logo/sigla.
3. O OpenAPI v1.6 substitui o endpoint proposto `/animal/epidemiology/neighborhoods` por `/animal/epidemiology/municipalities`, sem remover APIs humanas existentes. Se houver clientes antigos já implantados, elaborar plano de transição com erro explícito e teste de compatibilidade.
4. As migrations SQL continuam propostas não executáveis de referência. O `NSS-database` deve gerar migrations de produção incrementais e ensaiadas, não aplicar o SQL do pacote.
5. A planilha bruta com dados pessoais **não integra** o pacote; contagens agregadas e scripts de fixture substituem a necessidade de distribuir PII.
6. O protótipo adaptado v1.6 e seus testes são evidência de comportamento visual simulado, não implementação dos cinco repositórios.
7. A antiga sigla LRB e a sigla LBR do protótipo permanecem como conflito documental sob GOV-02 até aprovação institucional. Não afirmar equivalência jurídica ou homologação.
