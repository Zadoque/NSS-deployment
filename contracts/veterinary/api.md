# Veterinária e clínicas

A RFC NSS v1.7 é normativa. O contrato consolidado está em [`../openapi-nss-v1.7.yaml`](../openapi-nss-v1.7.yaml); este documento resume as regras de domínio.

## Consulta animal

As fontes são consultadas separadamente. Não somar `ESPORO_HISTORICAL_GABRIEL` e `VET_WEB_VERIFIED`. Ambas publicam somente por município de notificação validado, com competência derivada de `Data da Notificação`. Bairro e distrito são indisponíveis, não agregações com zero; não inferir município por CEP, CNES ou clínica. Idade ausente permanece no total como não informada.

As respostas incluem fonte, fingerprint, base e nível geográfico e metadados de cobertura/qualidade. Falta de cobertura não pode ser apresentada como total observado igual a zero. Detalhes de Gold e reconciliação estão em [`../shared/data-serving.md`](../shared/data-serving.md).

Nas consultas e no CSV, selecione `sourceDataset` e, quando necessário, `competence` (`YYYY` ou `YYYY-MM`) e `speciesCode`. A exportação exige `If-Match` com o `publicationFingerprint` da consulta; uma publicação alterada retorna `409` e requer nova consulta. CHEFE_GERAL, ADMINISTRADOR, AGENTE_EPIDEMIOLOGICO, ANALISTA_DADOS e ESCRITOR_CHEFE têm acesso inerente; os demais papéis dependem do grant `map.animal.view` ativo e do escopo aplicável.

## Clínicas e notificações

A ficha segue seis etapas conforme a RFC: clínica/notificador; animal; agravo/diagnóstico; município de notificação e contexto de residência/exposição; evolução/anexos; revisão/confirmação. `notificationMunicipalityIbge` representa o município de notificação e não substitui município de residência/exposição. O contrato não deriva residência a partir da clínica.

Notificações enviadas são corrigidas por retificação versionada ou cancelamento auditado; não se sobrescreve silenciosamente a linha original. A RFC v1.7 define vínculo e clínica ativos, idempotência de submissão e ingestão somente de versões vigentes e validadas.

A revisão exige `Idempotency-Key`, `expectedVersion`, decisão `VALIDATE` ou `REJECT` e justificativa. O chefe geral pode revisar; o agente epidemiológico precisa de vínculo ativo com a clínica. Idade é um inteiro de 0 a 40 anos ou 0 a 480 meses; para idade desconhecida, informe `UNKNOWN`, valor nulo e justificativa de até 80 caracteres.
<!-- openapi-operationIds: DELETE_api_v1_clinics_clinicId_agents_userId, DELETE_api_v1_clinics_clinicId_members_userId, GET_api_v1_animal_epidemiology_export, GET_api_v1_animal_epidemiology_metadata, GET_api_v1_animal_epidemiology_municipalities, GET_api_v1_animal_epidemiology_summary, GET_api_v1_animal_notifications, GET_api_v1_clinics, GET_api_v1_clinics_clinicId, POST_api_v1_animal_notifications, POST_api_v1_animal_notifications_notificationId_corrections, POST_api_v1_animal_notifications_notificationId_review, POST_api_v1_clinics, POST_api_v1_clinics_clinicId_agents, POST_api_v1_clinics_clinicId_invitations, POST_api_v1_clinics_clinicId_status, POST_api_v1_clinics_invitations_accept -->
