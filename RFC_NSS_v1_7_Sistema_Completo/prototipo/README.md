# NSS — protótipo de UX mobile-first (RFC v1.6)

Projeto estático e navegável, desenvolvido para avaliação de UX e design do Núcleo de Situação de Saúde. **Não transmite dados, não autentica pessoas nem consulta o backend**. A sinalização de prévia é intencional.

## Abrir

Descompacte e abra `index.html` no navegador. Não há instalação de dependências. O HTML carrega `css/styles.css` e `js/app.bundle.js`, pré-compilado a partir dos módulos em `js/`.

Para desenvolvimento modular (Node.js disponível):

```sh
node build.mjs
node --test tests/static.test.mjs
python tests/browser_smoke.py
python tests/ux_deep_smoke.py
```

Os scripts de navegador requerem Playwright para Python e Chromium; o teste estático exige apenas Node.js. O pacote contém os resultados de testes executados nesta entrega, que não substituem validação independente.

## Navegação

No desktop: barra superior com **Início, Notícias, Boletins, Sobre e Entrar/Meu painel**. Nas telas autenticadas da simulação há também a navegação funcional por domínio, na lateral.

No celular: botão **Menu** no cabeçalho. Abre um `<dialog>` nativo com páginas e, quando houver conta simulada, suas ferramentas autorizadas. O fundo é bloqueado, o menu não expande a página, fecha por Fechar, fundo ou Escape, e restaura o foco.

O início oferece ações diretas sem depender do menu. A indicação de conteúdo abaixo da primeira dobra é explícita.

## Recursos de demonstração

- Portal público: notícias com busca e resultado vazio, boletins, leitura de artigos, páginas institucionais e equipe com foto substituta.
- Acesso: login ilustrativo, recuperação, primeiro acesso, pedido em duas etapas, acompanhamento ilustrativo e 14 perfis combinados de ensaio.
- Área protegida: painel, saúde humana, saúde animal, redação, revisão, clínicas, notificações, arquivos municipais, usuários, auditoria e equipe conforme os papéis.
- Formulários: `<select>` para opções fechadas, datas e números especializados, campos livres apenas quando necessários. Opções 'Outra' revelam entrada adicional. Endereço de clínica usa pesquisa e seleção de endereços fictícios, inclusive por teclado.
- Saúde animal: ESPORO histórica somente municipal, bairro e distrito indisponíveis, fontes histórica/clínica separadas, idade não informada preservada. Números exibidos no painel são sintéticos.
- E-mails: dez modelos ilustrativos em `emails.html` e na rota do protótipo.

## Evidências e decisões

| Arquivo | Conteúdo |
|---|---|
| `docs/MATRIZES_UX_SISTEMATICAS.xlsx` | 120 recomendações, 44 achados, plano React/backend e síntese |
| `docs/MATRIZ_CATALOGO_120.csv` | Auditoria individual, decisão e limitação de cada recomendação |
| `docs/MATRIZ_ACHADOS_UX.csv` | Matriz das correções com severidade e evidências |
| `docs/DECISOES_DE_DESIGN.md` | Motivos e limites das decisões visuais e de UX |
| `docs/BACKLOG_CODEX.md` | O que deve ser implementado no sistema real |
| `docs/GUIA_DE_TESTES_COM_USUARIOS.md` | Roteiro para validação com usuários humanos |
| `docs/QA.md` | Verificações realizadas e seus limites |
| `docs/catalogo_original.html` | Cópia exata do catálogo enviado pelo usuário |
| `docs/sugestao_original_usuario.html` | Referência de página enviada pelo usuário |

## Limites importantes

O protótipo não é evidência de conformidade integral WCAG 2.2 AA. Acessibilidade requer avaliação com leitores de tela e pessoas reais. Não há política de dados homologada, envio de e-mail, persistência, API real, autenticação, idempotência ou publicação oficial. Logotipos e fotografias de integrantes necessitam de autorização institucional antes da publicação. Não utilize resultados ou números da prévia para decisões epidemiológicas.
