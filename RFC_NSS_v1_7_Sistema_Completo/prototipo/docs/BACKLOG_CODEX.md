# Backlog objetivo de implementação — React / Java / PostgreSQL / pipeline

Este documento descreve responsabilidades da implementação real; **não** são falhas de HTML por si só. A matriz `MATRIZES_UX_SISTEMATICAS.xlsx` traz rastreabilidade para os 120 critérios.

1. **Navegação React:** usar as mesmas rotas e affordances do protótipo, mas routing real, mudança de foco controlada, diálogos acessíveis e histórico correto. Testar com TalkBack, NVDA e leitor de tela nativo.
2. **Autorização:** proteger rotas e operações no backend Java com papéis, grants independentes, vínculos e escopo. Não confiar na ocultação visual de itens de menu.
3. **Formulários:** validar regras tanto no frontend quanto no backend; gerar e recuperar erros de `application/problem+json`, destacar campos, preservar preenchimento e evitar envio duplo com idempotência no servidor.
4. **Endereços:** implementar busca de endereço autorizada com seleção por resultado, loading, erro, zero resultados, paginação e confirmação antes do uso. Não inferir residência do animal pelo endereço da clínica.
5. **Saúde animal:** Gold histórica e Gold clínica independentes; município de notificação como agregação histórica; bairro/distrito `NULL`; `Data da Notificação`; idade ausente como desconhecida; nunca interpretar indisponível como zero. Preservar proveniência e versionamento.
6. **Estado e disponibilidade:** desenhar e testar loading, erro de rede, 401/403/409/422/429/503, vazio, indisponível, fonte parcial e sessão expirada.
7. **Arquivos municipais:** upload real com limite, tipo, progresso, interrupção, hashing, armazenamento seguro e quarentena; feedback verdadeiro e retry idempotente.
8. **Editorial e boletins:** estados reais de rascunho/revisão/publicação/despublicação, mídia segura, autorização e invalidação de cache.
9. **Painel e dados:** filtros ligados a API, estados de fonte, metadados de cobertura, tabela acessível e mapas oficiais quando autorizados, sem falsa precisão espacial.
10. **Performance:** aferir LCP, INP, CLS e tempos de API em dispositivos móveis e rede adversa; não extrapolar a simulação estática.
11. **Acessibilidade:** axe automatizado no CI mais revisão manual WCAG 2.2 AA, zoom de 400%, navegação teclado, alto contraste do SO, leitor de tela e testes com pessoas.
12. **Conteúdo institucional:** homologação da marca UENF/órgãos/laboratórios, retratos, descrição de funcionários, privacidade e termos.
13. **Observabilidade:** medir abandonos e erros de validação com mínimos dados pessoais; documentar base/finalidade LGPD antes de coletar telemetria.
14. **Pesquisa UCD:** priorizar card sorting de menu, testes de primeiro clique e conclusão de tarefa com cidadãos, operadores epidemiológicos, clínicas e municípios.

## Critério de entrega

Para cada item, registrar requisitos FT/SW/EXT, branch/commit, teste executado, evidência, risco residual e verificação de regressão. Não declarar cobertura WCAG integral baseada apenas em axe nem idempotência baseada apenas em botão desabilitado.
