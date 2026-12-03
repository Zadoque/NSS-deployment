# Decisões de design — NSS v1.6

## Critério de revisão

A auditoria parte do **Catálogo Técnico** fornecido pelo usuário: 60 critérios FT, 50 SW e 10 EXT. Foram avaliados individualmente, separando três perguntas: (1) o princípio ajuda o usuário do NSS? (2) o design pode demonstrá-lo com honestidade? (3) a verificação precisa do produto real ou de usuários? A classificação de 120 itens está na planilha.

A página `sugestao_original_usuario.html` orientou a visibilidade das ações no desktop. Não copiamos a navegação horizontal rolável, a duplicação de menus nem o conteúdo apresentado como tempo real sem comprovação. O padrão móvel deriva de destinos expostos, menu acionável identificado e modal nativo, e não de cópia visual de um aplicativo social.

## Navegação (FT-001, 002, 010, 019, 020, 032–036; EXT-002/003/004/007)

- Desktop: cinco itens globais visíveis, sem scrollbar ou menu oculto; botão Entrar com contraste e área definida.
- Celular: único botão Menu **no cabeçalho**, distante da barra de gestos do telefone. Um `<dialog>` com 82vw no máximo e largura de 310 px, rótulos explícitos, foco confinado nativamente, Escape e toque fora para fechar. Não se cria menu superior horizontal rolável nem outro acordeão concorrente para operações privadas.
- Início: duas ações diretas prioritárias e quatro destinos com cartões integralmente acionáveis. Texto curto sinaliza que há notícias e mais conteúdos abaixo.
- Links editoriais permanecem links; ações de destaque e navegação apresentam superfície de botão. Não é correto transformar **todos** os hyperlinks de documentos em botões.

## Formulários (FT-026–031, 042–044; EXT-005)

- A intenção é minimizar digitação, **não eliminar texto livre quando ele é necessário**: nome, e-mail, número de protocolo, data e observações não são listas de escolhas fechadas. Enumerações usam `select`.
- 'Outra finalidade', 'Outra espécie' e 'Outra raça' revelam campo livre apenas após seleção explícita.
- Endereço: digitação serve à pesquisa; o endereço só é aceito após selecionar um item da lista fictícia. Teclas ArrowDown, ArrowUp, Enter e Escape estão implementadas. A implementação real necessitará serviço de busca e estado 'não encontrado' apropriado.
- Instruções visíveis continuam associadas ao campo quando um erro ocorre, por `aria-describedby`. O primeiro erro recebe foco.
- Fluxo veterinário: seis etapas com revisão, volta sem perda de dados, confirmação de troca de clínica e mensagens que não dizem que houve envio real.

## Conteúdo e dados (FT-038–040, 054–056; SW-012, 022, 034)

- Texto factual e dirigido à ação; sem promessas de 'tempo real', 'situação controlada' ou eficácia epidemiológica sem evidência.
- Os números são explicitamente **sintéticos**. Ausência de publicação é 'indisponível', não zero. Os mapas do protótipo são painéis/tabelas conceituais, sem falsa geografia oficial.
- ESPORO histórica: somente município de notificação. Bairro e distrito sempre indisponíveis. Data de notificação é a fonte temporal; idade não informada não é estimada. Histórico e origem clínica não são somados.
- Quaisquer permissões no protótipo são meramente visuais; no NSS real a autorização deve ser imposta no backend.

## Sobre, pessoas e marcas (FT-018; EXT-008)

- Todos os integrantes sem fotografia autorizada usam SVG neutro com alternativa textual, sem pessoa fictícia retratada como real.
- A ordem visual UENF → PROPPG/PROEX → CCTA/CCT/CBB → LSA/LCCOMP/laboratório a confirmar → NSS é mantida; cada uma possui espaço reservado por sigla, **não um logotipo falsificado**.
- Nomes, brasões, retratos, URLs sociais e dados de contato reais exigem homologação institucional.

## Acessibilidade e desempenho (FT-046–050, 057; EXT-001–010)

- HTML semântico, rótulos de campos, foco visível, CTA touch-friendly, apoio a prefers-reduced-motion e diálogos nativos.
- Reflow em seis larguras testado com Chromium. Isso não garante acessibilidade absoluta e não substitui TalkBack/NVDA, zoom, orientação, WCAG manual ou testes com usuários.
- Métricas reais LCP, INP e CLS são de produto publicado; o protótipo estático não deve fabricar dados de performance.

## Separação de escopos

A revisão **não** instala checkout, personalização de recompra, coleta automática de clipboard, React Native, Vercel ou modo escuro. Trata esses exemplos do catálogo como princípios contextuais, evitando alterar a RFC v1.6 para incorporar casos alheios ao NSS.

## Referências públicas

- https://www.nngroup.com/articles/menu-design/
- https://www.nngroup.com/articles/mobile-navigation-patterns/
- https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/
- https://developer.android.com/design/ui/mobile/guides/layout-and-content/layout-and-nav-patterns
