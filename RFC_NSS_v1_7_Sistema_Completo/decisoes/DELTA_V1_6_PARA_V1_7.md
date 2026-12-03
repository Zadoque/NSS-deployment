# Registro das mudanças — RFC v1.6 → v1.7

**Regra:** esta revisão é consolidação técnica de design e experiência, **não é homologação clínica, jurídica, de marca ou de produção**. Não altera o conjunto de funcionalidades da RFC v1.6 sem regra explícita abaixo.

| ID | Estado na v1.6 | Definição v1.7 | Efeito |
|---|---|---|---|
| DELTA-01 | Protótipo v1.6 era referência inicial para React | O redesign mobile-first sistemático anexado passa a ser **referência preferencial de interface** | Substituir menções visuais ao protótipo antigo, preservar regras de negócio |
| DELTA-02 | Início/menu responsivos genéricos | Página inicial com ações visíveis, menu desktop sem rolagem e um único modal móvel contido | UXN-01..08/23 |
| DELTA-03 | Formulários e CEP com regras técnicas | Seleção como padrão para domínios fechados, endereço por pesquisa+escolha, erros com foco e vínculo | UXN-09..13 |
| DELTA-04 | Estados genéricos de interface | Matriz observável por recurso, `NO_DATA` ≠ `UNAVAILABLE` ≠ `PARTIAL` ≠ zero | UXN-14..19 |
| DELTA-05 | Sobre com campos configuráveis e marca v1.2 | Avatar neutro quando falta foto autorizada, marcas apenas quando licenciadas, sigla LRB/LBR em GOV-02 | UXN-20/28 |
| DELTA-06 | WCAG e responsividade como meta geral | Critérios de interação, testes por largura, teclado, foco, zoom, leitor de tela e reduced-motion | UXN-21..25 |
| DELTA-07 | Testes de UX v1.6 (12 TST-PROT) | Acrescenta 28 testes TST-UXN e rastreia catálogo 120/44 achados | Gestão de aceite |
| DELTA-08 | Fonte histórica ESPORO municipal | **Sem mudança:** município apenas, `Data da Notificação`, idade NI, sem CNES→bairro | Preservação invariantes epidemiológicos |
| DELTA-09 | OpenAPI e SQL de referência da v1.6 | Baseline documental preservado **sem modificações de rota/esquema sem verificação em código** | Evita contrato inventado |
| DELTA-10 | Protótipo HTML não prova backend | A versão mobile-first também não prova autenticação, API, performance nem WCAG completa | Honestidade de evidência |

## Ordem de precedência

1. Esta RFC v1.7 para requisitos UXN e sua matriz de estados.
2. Regras funcionais, segurança, dados, API e operação herdadas integralmente da RFC v1.6 quando não contraditas expressamente.
3. Manual Marca v1.2 para identidade e hierarquia institucional; aprovação institucional prevalece sobre qualquer exemplo visual.
4. OpenAPI v1.6 como contrato-alvo inicial sujeito a conciliação com APIs existentes; SQL somente referência.
5. Último protótipo sistemático como demonstração de interação, não fonte de verdade operacional.
6. Matriz catálogo 120/44 para rastreabilidade e aceite; não há presunção de cumprimento total.

Se um requisito de UX criar conflito com acesso, LGPD, correção de dados, arquitetura ou portabilidade, interromper a transposição literal e registrar proposta de resolução, não reduzir segurança para aproximar uma maquete.
