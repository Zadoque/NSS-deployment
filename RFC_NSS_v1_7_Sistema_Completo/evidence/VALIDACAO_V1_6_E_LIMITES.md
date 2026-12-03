# Evidências e limites do pacote RFC v1.6

**Corte documental:** 22/11/2026.

## Evidências executadas

- Original da planilha inspecionado localmente por leitura de célula com ferramenta para XLSX. 258 registros e 61 colunas. 183 idades vazias, 75 por faixa; 256 SRD, dois Outros com Shih Tzu e Dachshund; 252 felinos e seis caninos; 216 CEP=0 e 42 nulos; 256 CNES 6298109 e dois valores divergentes; município de notificação uniforme; `Data de envio=1980-01-01` em 258; `Data da Notificação` de 13/08/2025 a 22/09/2026. **Nenhum PII incluído neste artefato.**
- Protótipo original: 17 testes Node passaram em 22/11; JS syntax check passou.
- Protótipo atualizado v1.6: 19 testes Node passaram e sintaxe JavaScript passou.
- Playwright/Chromium: smoke de navegação/autorização simulada, upload municipal mock, seis etapas vet, vista animal, equipe, solicitação e primeiro acesso passou; 320/375/768/1440 sem overflow.
- Contrato OpenAPI 3.1 v1.6: parse YAML, sem rota animal neighborhoods, rota municipal, fonte obrigatória e schema territorial municipal.
- PDF/DOCX: conversão e inspeção visual de páginas no processo de entrega.

## Não executado e não comprovado

- Não foi instalado código nos cinco repositórios NSS; nenhum commit, deploy ou migração de produção realizado.
- Não executados testes Java/PostgreSQL/Redis/SMTP/integração Gold em banco real; nenhum SLO ou RTO/RPO homologado.
- Os 22 TST-AUD, 14 TST-ESP e 12 TST-PROT são **critérios de aceite**, não evidência de aprovação em produção.
- O mapa de protótipo é esquemático, números negativos sintéticos e autenticação simulada; não há dados epidemiológicos reais ou imagens de marca oficial autorizadas.
- Não houve certificação jurídica, de marca ou WCAG. Documento elaborado para orientar desenvolvimento e homologação.
