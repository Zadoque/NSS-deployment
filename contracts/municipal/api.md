# Municípios e endereços

A RFC NSS v1.7 é normativa; rotas, parâmetros e respostas estão no [OpenAPI contratual](../openapi-nss-v1.7.yaml).

Uploads municipais exigem validação no servidor, limites, quarentena e histórico. O município é identificado pelo código IBGE validado; lote incompleto não representa cobertura nacional. O lookup de CEP é apenas sugestão: a RFC prevê limite por usuário, timeout e cache; falha do provedor retorna indisponibilidade e permite digitação manual. Nunca inferir localização clínica ou animal a partir do CEP.
<!-- openapi-operationIds: GET_api_v1_addresses_postal_code_postalCode, GET_api_v1_municipal_uploads, GET_api_v1_municipal_uploads_uploadId, GET_api_v1_municipal_uploads_uploadId_download, POST_api_v1_municipal_uploads, POST_api_v1_municipal_uploads_uploadId_validation -->
