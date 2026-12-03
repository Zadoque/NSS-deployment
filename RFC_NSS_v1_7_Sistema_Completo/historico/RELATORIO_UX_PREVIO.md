# Auditoria de UX — NSS v1.6, catálogo técnico de 120 recomendações

## Escopo, fontes e método

Fonte normativa desta análise: `Catálogo Técnico de Boas Práticas de UX, UI, Acessibilidade e Usabilidade Web.html` anexado pelo solicitante, contendo 60 recomendações FT (Fabrício Teixeira), 50 SW (SWEBOK V4 Cap. 3) e 10 EXT (complementos WCAG/WAI/CWV). As recomendações incluem tanto prescrições diretas quanto derivações e exemplos comerciais: **os exemplos dos livros não equivalem automaticamente a requisitos do NSS**.

Base auditada: `NSS_Prototipo_RFC_v1_6_Textos_Refatorados.zip`. Comparação de JS, CSS, navegação e testes em Chromium local. Valores epidemiológicos são negativos e sintéticos. HTML não comprova segurança de servidor, latência de rede, infraestrutura ou conformidade completa com WCAG.

A matriz completa, identificada por FT-001–060, SW-001–050 e EXT-001–010, está no Excel anexo `Matrizes_UX_NSS_v1_6.xlsx` e no CSV `Matriz_120_Recomendacoes_UX_NSS.csv`. Inclui escopo, prioridade original e ajustada, tratamento e achados ligados.

## Resultado

- **Condicional**: 5 recomendações
- **Desenvolvimento real**: 30 recomendações
- **Fora do escopo literal**: 3 recomendações
- **Processo e validação**: 16 recomendações
- **Protótipo e desenvolvimento**: 66 recomendações

- **Corrigido no protótipo**: 20 achados/limites
- **Depende de homologação institucional**: 1 achados/limites
- **Para Codex React/backend**: 4 achados/limites
- **Para homologação de acessibilidade**: 1 achados/limites
- **Para validação com usuários**: 1 achados/limites
- **Requer design e desenvolvimento React**: 1 achados/limites

## Correções efetivamente feitas no protótipo

- Gerenciamento de foco em navegação por hash e em mudanças de etapa; roteamento sem renderização duplicada.
- Menu móvel fecha por Escape e restaura foco; estado de abrir/fechar é anunciado corretamente.
- Senha exibir/ocultar possui `aria-pressed` e rótulos específicos.
- Erros de validação aparecem junto ao campo com `aria-invalid`, `aria-describedby` e mensagem corretiva.
- Solicitação de acesso usa passos semânticos com `aria-current="step"`.
- Formulário veterinário preserva preenchimento não enviado em memória ao voltar; revisão exibe rótulos e valores legíveis.
- Gráfico ilustrativo oferece tabela dos doze meses; mapa de exemplo possui papel/descrição acessíveis.
- Buscas de notícias e contas têm rótulos visíveis; notícias mostram quantidade de resultados e saída para busca vazia.
- Gerenciamento de usuários abre o painel (corrigido seletor que não encontrava o destino), foca o título e restaura o foco no fechamento.
- Botão de fechar aviso tem alvo mínimo de 44 px; cor de texto secundário foi escurecida para superar contraste baixo encontrado.
- Filtros de análise não afirmam modificar séries que são estáticas.

## O que fica para o Codex local (desenvolvimento real)

- Autorização efetiva e isolamento de dados por papel/grant no Java; estados de 401/403/409/422/429/503.
- Integração React com APIs/OpenAPI, dados de fontes Gold separadas, cobertura `UNAVAILABLE/PARTIAL/NO_DATA` e ESPORO somente municipal.
- Upload municipal com validação, progresso real, cancelamento/retry e idempotência; outbox SMTP, transações/concorrência e persistência.
- Estados reais de carregamento, ausência de dados, erro HTTP, sessão expirada, modo offline e reconexão.
- Desempenho: LCP, INP e CLS em laboratório e percentil 75 de usuários reais após publicar (sem coleta excessiva de dados pessoais).
- Acessibilidade: testes axe, teclado, zoom, NVDA/TalkBack e avaliação manual em todos os cenários.
- Revisão de diálogos críticos de confirmação/justificativa com componentes acessíveis do design system React.
- Pesquisa com usuários do núcleo, clínicas e representantes municipais; aplicar teste de tarefa e ajustes de linguagem.

## Recomendações de outro escopo

- **FT-025:** personalização de botões de *recompra* não se aplica; preservar apenas a regra geral de comunicar estado atual quando relevante.
- **FT-051:** *guest checkout* não é fluxo do NSS. O princípio de não exigir conta para notícias e boletins já se aplica e deve permanecer.
- **FT-009:** leitura de clipboard/sensores e antecipação invasiva de intenção não são funções previstas; não adicionar sem necessidade e consentimentos adequados.
- **FT-060:** experimentos A/B para conversão comercial não são meta do NSS; testes de usabilidade e pesquisa com usuários **são** aplicáveis.
- **FT-057:** exemplos históricos como CSS sprites/data-URI não são exigência tecnológica; desempenho moderno deve ser medido na aplicação final.
- **EXT-010/SW-024:** acessibilidade de movimento/contraste aplica-se, mas dark mode não está no escopo da versão 1 do NSS.

## Critérios de validação utilizados

1. `npm test`: 19 testes existentes (unidade e contratos de demonstração).
2. `npm run check`: sintaxe JavaScript.
3. `python tests/browser_smoke.py`: rotas, perfis, form de seis etapas, primeiro acesso e 320/375/768/1440 px.
4. `python tests/ux_accessibility_smoke.py`: menus via teclado, foco, validação inline, tabelas, pesquisa, cadastro e navegação.
5. `python tests/copy_smoke.py`: notícias e prévias dos e-mails.

**Limite:** verificações automatizadas e screenshots não substituem pesquisa com usuários, avaliação por leitores de tela ou homologação institucional. Não há avaliação real de performance em produção.
