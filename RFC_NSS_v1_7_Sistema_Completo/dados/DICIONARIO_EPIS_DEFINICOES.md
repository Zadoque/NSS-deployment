# Dicionário semântico e contrato de indicadores

## Definições que não podem ser confundidas

| Termo | Semântica obrigatória | Observação de implementação |
|---|---|---|
| Município de notificação | Município identificado e validado a partir da fonte de notificação | Base para ESPORO V1.6/V1.7 |
| Município de residência | Município declarado como residência, se disponível | Não substituir automaticamente pelo de notificação |
| Bairro de residência do animal | Indisponível na fonte histórica | Não publicar bairro ou distrito veterinário |
| Unidade CNES | Estabelecimento/notificador | Metadado de origem; não é residência do animal |
| Data de notificação animal | Coluna `Data da Notificação` da planilha | Competência/ano/mês/semana quando válida |
| Data de envio histórica | Sentinela 1980-01-01 na fonte verificada | Não utilizar como competência nem timestamp confiável |
| Data de notificação humana | `DT_NOTIFIC` do SINAN | Preserva pipeline nacional |
| Idade animal NI | Desconhecida; código 0 no contrato legado | Não representa 0 anos e não é excluída dos denominadores |
| Raça histórica | SRD ou valor específico informado | `Raça [Outros]` qualifica as duas exceções observadas |
| `UNAVAILABLE` | Fonte/dimensão não publicada, não autorizada ou indisponível | Não é zero |
| `NO_DATA` | Consulta válida à fonte publicada, sem registros elegíveis | Não necessariamente ausência de doença |
| `PARTIAL` | Cobertura incompleta ou problema material sinalizado | Expor cobertura, denominadores e aviso |
| `0` real | Resultado elegível e calculado com valor nulo | Apenas após consulta válida/autoridade de publicação |

## Evidência agregada do arquivo ESPORO de 23/09/2026

O perfilamento original da RFC v1.6 registra: 258 linhas/61 colunas; 183 idades sem informação, 75 preenchidas; 256 SRD e 2 especificações (Shih Tzu, Dachshund); 252 felinos e 6 caninos; CEP 216 zeros e 42 ausentes; 256 CNES iguais a 6298109 e 2 divergências; município declarado para as 258 linhas. **Isto é inventário da fonte, não quantidade certificada de casos publicados.** A planilha original pode conter dados pessoais e não integra o pacote.

## Agregação e preservação

- `sourceDataset` obrigatório na consulta animal; `ESPORO_HISTORICAL_GABRIEL` versus `VET_WEB_VERIFIED`.
- `geographicLevel=MUNICIPALITY` e `geographicBasis=NOTIFICATION_MUNICIPALITY` nas respostas veterinárias.
- Nenhum endpoint veterinário apresenta agregação por bairro/distrito; se um cliente antigo solicitar, retornar erro explícito conforme plano de compatibilidade.
- Série temporal deriva somente da data epidemiológica da fonte correspondente; nulos não são fabricados em mês arbitário.
- Idade histórica categórica não é retrocalculada para meses; idade web em meses é mapeada conforme códigos preservados do contrato.
- `NI` permanece na soma das faixas quando a dimensão é publicada; publicar percentuais com numerador/denominador.
- Raça e subgrupos pequenos exigem avaliação de risco de identificação antes de exibir dados.
- Não publicar antes de reconciliar `lido = elegível + excluído/duplicado` com razões e lote/auditoria.

## Governança e qualidade

A Bronze preserva origem e hash sob armazenamento restrito; Silver preserva valores brutos para rastreabilidade e dicionário normalizado; Gold só inclui projeções minimizadas para análise; Load deve publicar fatos, metadados e ponteiro em transação. Schemas, colunas e migrations reais dependem da inspeção e dos testes no repositório NSS-database, não da execução automática do SQL ilustrativo.
