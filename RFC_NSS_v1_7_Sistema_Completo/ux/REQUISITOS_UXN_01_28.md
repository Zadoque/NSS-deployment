# Requisitos de experiência e interface — revisão NSS 1.7

**Natureza:** aditivo normativo de UX à RFC v1.6, sujeito à mesma governança institucional. Os IDs `UXN-01..28` não substituem os requisitos P/T/DT nem constituem declaração de conformidade WCAG.

**Fontes:** catálogo anexado pelo usuário (FT-001..060, SW-001..050, EXT-001..010); matriz dos 44 achados; protótipo de redesign sistemático mobile-first. A classificação do catálogo preserva 48 itens HTML validados no ambiente de testes anterior, 30 parciais, 26 dependentes da implementação, 10 de pesquisa, 3 condicionais, 2 de homologação e 1 exemplo comercial não aplicável literalmente.

## UXN-01 — Entrada pública orientada a tarefas

**Requisito:** A primeira tela DEVE mostrar ao menos uma ação principal com superfície clicável, junto de caminhos diretos e reconhecíveis para Notícias, Boletins, Entrar/Solicitar acesso e Sobre. O usuário não precisa rolar para encontrar a primeira ação; os mapas permanecem protegidos.

**Fundamentação:** FT-001,FT-010,FT-019,FT-023,FT-034. **Escopo:** Público; protótipo+React.

**Aceite verificável:** Acessar cada destino diretamente com teclado/toque; visitante não vê indicador epidemiológico protegido.

## UXN-02 — Navegação desktop inequívoca

**Requisito:** Menu global DEVE ter rótulos compreensíveis, estado ativo e destinos clicáveis; NÃO DEVE exigir rolagem horizontal no cabeçalho nem expor duas navegações redundantes.

**Fundamentação:** FT-012,FT-020,FT-032,FT-033,EXT-002. **Escopo:** Protótipo+React.

**Aceite verificável:** A 1440/1024 px, todos os destinos globais são acessíveis sem barra horizontal; item ativo é reconhecível.

## UXN-03 — Menu móvel contido e previsível

**Requisito:** Em dispositivos móveis, Menu abre superfície modal/drawer compacto acionável no cabeçalho, sem empurrar conteúdo, respeitando safe areas. DEVE fechar por Fechar, destino, Escape e clique no backdrop; bloquear interação ao fundo e restituir foco.

**Fundamentação:** FT-020,FT-034,FT-049,EXT-002,EXT-003. **Escopo:** Protótipo+React.

**Aceite verificável:** A 320/375 px, menu abre/fecha repetidamente sem duplicidade, sem perda de foco e sem colidir com gestos do SO.

## UXN-04 — Sem dependência de gestos ocultos

**Requisito:** A navegação DEVE ter controles explícitos, independentemente de swipe, hover ou rolagem lateral; cada tela tem próxima ação e saída.

**Fundamentação:** FT-006,FT-020,FT-034. **Escopo:** Protótipo+React.

**Aceite verificável:** Primeiro clique em ações essenciais sem descoberta acidental.

## UXN-05 — Semântica de link e botão

**Requisito:** Usar <a> para navegar e <button> para executar comandos. Ações primárias devem possuir superfície distinta; links editoriais podem continuar links reconhecíveis. Proibidos componentes decorativos que parecem comandos inertes.

**Fundamentação:** FT-012,FT-019,FT-023,FT-024,FT-047. **Escopo:** Protótipo+React.

**Aceite verificável:** Todos os comandos acionáveis por teclado e toque, com nome acessível.

## UXN-06 — Hierarquia e foco

**Requisito:** Cada tela DEVE apresentar título único, uma ação primária dominante quando houver e agrupamento por função; sem banners competidores nem jargão de implementação como rótulo principal.

**Fundamentação:** FT-002,FT-003,FT-010,FT-011,FT-012. **Escopo:** Protótipo+React.

**Aceite verificável:** Teste de cinco segundos permite identificar tarefa principal; inspeção de títulos e landmarks.

## UXN-07 — Rotas, foco e histórico

**Requisito:** Transição entre rotas move o foco ao título/conteúdo de destino quando apropriado, preserva comportamento Voltar e anuncia contexto sem surpresa.

**Fundamentação:** FT-034,FT-040,SW-033,EXT-002. **Escopo:** Protótipo+React.

**Aceite verificável:** Teclado, browser back/forward, rota direta, 401 e 403 são navegáveis.

## UXN-08 — Controles dimensionados

**Requisito:** Alvos de toque DEVERÃO ter área confortável de aproximadamente 44×44 CSS px, admitindo critérios WCAG 2.2 AA e exceções normativas verificadas; espaçamento evita toque acidental.

**Fundamentação:** FT-020,EXT-004. **Escopo:** Protótipo+React.

**Aceite verificável:** Inspeção por viewport, toque e zoom; não mascarar ação desabilitada.

## UXN-09 — Campos de escolha e texto livre

**Requisito:** Sempre que o universo for fechado e administrável, priorizar seleção acessível; texto livre permanece para nome, e-mail, justificativa, observações e busca. Opção Outra revela campo condicionado.

**Fundamentação:** FT-026,FT-027,FT-028,FT-029. **Escopo:** Protótipo+React.

**Aceite verificável:** Formulários não aceitam valor fora da enumeração nem pedem digitação onde seleção resolveria.

## UXN-10 — Endereço pesquisado e selecionado

**Requisito:** Endereço usa pesquisa com sugestões e seleção inequívoca, acesso por teclado e estado vazio; digitação isolada NÃO DEVE equivaler a endereço validado. Protótipo usa endereços fictícios; produção exige serviço autorizado e confirmação.

**Fundamentação:** FT-008,FT-027,FT-029,SW-020. **Escopo:** Protótipo+React/API.

**Aceite verificável:** Testar digitar/selecionar, limpar, ArrowUp/Down, Enter, Escape, sem correspondência e erro externo.

## UXN-11 — Formulários mínimos e finalidade de dados

**Requisito:** Solicitar apenas informações necessárias; campos pessoais não óbvios indicam finalidade e regra de uso. Não criar coleta obrigatória sem justificativa.

**Fundamentação:** FT-026,FT-030,SW-036. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** Auditoria de campos por finalidade, privacidade e necessidade operacional.

## UXN-12 — Validação por campo recuperável

**Requisito:** Apresentar restrições antes do envio, erro específico no campo, foco no primeiro erro e descrição vinculada por aria-describedby/aria-invalid; manter os valores já informados.

**Fundamentação:** FT-005,FT-029,FT-042,FT-043,EXT-005. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** Erro com causa e correção; leitor de tela anuncia relação; reenvio não apaga preenchimento.

## UXN-13 — Fluxos progressivos e revisão

**Requisito:** Solicitação pública em duas etapas; notificação veterinária em seis etapas; indicador de passo, voltar sem perda, revisão e confirmação antes de envio irreversível.

**Fundamentação:** FT-031,FT-034,FT-043,FT-044. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** Cada etapa preserva dados e cada submissão tem idempotência real no servidor.

## UXN-14 — Não afirmar sucesso simulado

**Requisito:** HTML estático DEVE identificar simulação de envio, filtro, autenticação e publicação. Produção só informa êxito após confirmação da API/commit correspondente.

**Fundamentação:** FT-039,FT-040,SW-022. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** Clicar Enviar no HTML não afirma dado recebido; em produção responder com protocolo real.

## UXN-15 — Estados de carregamento, vazio e erro

**Requisito:** Telas e controles DEVERÃO representar loading, vazio, erro recuperável, sem acesso, sessão expirada, indisponível, parcial, salvo e conflito de edição.

**Fundamentação:** FT-038,FT-039,FT-040,FT-041,SW-025. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** Matriz de estados coberta com fixtures e respostas 401/403/409/422/429/503.

## UXN-16 — Proteção contra destruição acidental

**Requisito:** Excluir/revogar/despublicar exigem confirmação acessível e consequência clara; quando possível disponibilizar desfazer, respeitando trilha de auditoria.

**Fundamentação:** FT-021,FT-024,FT-044. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** Ação destrutiva não dispara por toque acidental e mantém consistência transacional.

## UXN-17 — Permissões e escopo legíveis

**Requisito:** Menu exibido depende de papéis/grants, mas autorização real SEMPRE acontece no Java. Mapa humano e animal são grants independentes; solicitações de acesso continuam disponíveis sem login.

**Fundamentação:** SW-031,SW-039,FT-040. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** E2E revalida acesso direto à rota/API após retirada de grant e mudança de conta.

## UXN-18 — Semântica de mapa e dados

**Requisito:** Mapas, tabelas, filtros, legendas e tooltips DEVERÃO mostrar fonte, granularidade, período de notificação, atualização, abrangência e disponibilidade; fornecer alternativa tabular acessível.

**Fundamentação:** FT-037,FT-038,SW-033,EXT-006. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** Usuário distingue zero real, sem registros, indisponível, parcial e dado sintético.

## UXN-19 — ESPORO só por município

**Requisito:** Ambas as fontes animais limitadas ao município de notificação; não há controle de bairro/distrito, nem geocodificação por CNES. Mostrar idade NI e fonte histórica/clínica separada.

**Fundamentação:** FT-040,SW-022,EXT-008. **Escopo:** Protótipo+React/backend/pipeline.

**Aceite verificável:** Nunca exibir ponto/bairro do animal, nunca somar as duas Gold sem reconciliação.

## UXN-20 — Sobre institucional e equipe

**Requisito:** Equipe sem fotografia usa avatar neutro acessível e não pessoa inventada. Fotos, cargos, redes e logotipos exigem origem/aprovação. Ordem institucional do Manual preservada; LBR/LRB sob confirmação.

**Fundamentação:** FT-018,FT-048,SW-036. **Escopo:** Protótipo+React/CMS.

**Aceite verificável:** Sem imagem quebrada; sem logo falsificado, sem perfil público privado por default.

## UXN-21 — Conteúdo textual e microcopy

**Requisito:** Evitar expressões vagas/promessas sobre tempo real, diagnósticos ou eficácia clínica; botões devem dizer consequência, status sem termos técnicos de banco; mensagens objetivas.

**Fundamentação:** FT-024,FT-054,FT-055,FT-056. **Escopo:** Protótipo+React/CMS.

**Aceite verificável:** Revisão editorial com usuários; nenhuma informação clínica falsa.

## UXN-22 — Acessibilidade verificável

**Requisito:** HTML semântico, foco visível, rótulos, teclado integral, contraste WCAG 2.2 AA, zoom/reflow, leitor de tela e reduced-motion; automação não substitui teste manual.

**Fundamentação:** FT-046,FT-047,FT-048,FT-049,EXT-001,EXT-002,EXT-003,EXT-004. **Escopo:** Protótipo+React/QA.

**Aceite verificável:** Verificar axe+NVDA/TalkBack, 320–1440 px, 200%/400% e usuários com deficiência.

## UXN-23 — Mobile-first sem excesso de interface

**Requisito:** Em mobile, somente um menu modal global, sem barra de links rolável, sem duplicidade de comandos e sem exigir gestos ao lado da barra nativa do sistema; preservar visibilidade do conteúdo e do próximo passo.

**Fundamentação:** FT-002,FT-033,FT-049,FT-050. **Escopo:** Protótipo+React.

**Aceite verificável:** Reflow limpo em 320/375/768/1024/1440; sem scroll horizontal global.

## UXN-24 — Desempenho medido no sistema real

**Requisito:** React e APIs devem medir LCP, INP, CLS, custo de consulta e latência sob rede móvel; compactação/split/lazy loading conforme evidência e sem técnicas legadas por obrigação.

**Fundamentação:** FT-057,SW-042,SW-043,EXT-009. **Escopo:** Produção/QA.

**Aceite verificável:** Métricas coletadas em ambiente de homologação, não inferidas do HTML offline.

## UXN-25 — Pesquisa com públicos reais

**Requisito:** Testar tarefas com visitantes, gestores epidemiológicos, representantes de clínicas, escritores e responsáveis institucionais; usar card sorting, primeiro clique, tarefas observadas e critérios de acessibilidade.

**Fundamentação:** FT-001,FT-032,FT-053,SW-038. **Escopo:** Pesquisa/homologação.

**Aceite verificável:** Protocolo de testes, evidência de conclusão e correções priorizadas.

## UXN-26 — Integridade de formulários e estado

**Requisito:** Dados de formulário sensível ficam na memória da aba; troca de clínica exige confirmação; backend aplica contratos, limites, idempotência e CSRF independentemente dos controles HTML.

**Fundamentação:** FT-022,FT-040,SW-025,SW-031. **Escopo:** React/backend.

**Aceite verificável:** Refresh/sessão expirada não expõe rascunho entre contas; retry não gera duplicata.

## UXN-27 — Lista, tabela e filtros escaláveis

**Requisito:** Paginação, busca, ordenação, títulos de coluna, estados 0/1/N, filtros semânticos e resposta acessível para grandes listas; dados reais paginados no backend.

**Fundamentação:** FT-035,FT-037,FT-038,SW-041. **Escopo:** Protótipo+React/backend.

**Aceite verificável:** 45 notícias em 3 páginas, busca com acentos; listas vazias com ajuda e próxima ação.

## UXN-28 — Identidade e governança institucional

**Requisito:** Marca, URLs de instituições, direitos de imagem e consentimentos são configuráveis e revisados; protótipo demonstra fallback sem usurpar autenticação, autorização ou identidade oficial.

**Fundamentação:** FT-018,SW-036,EXT-008. **Escopo:** Protótipo+React/CMS.

**Aceite verificável:** Verificar manual v1.2, governança GOV-02 e conteúdo institucional antes de publicar.
