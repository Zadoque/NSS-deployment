# Segurança, privacidade e governança

## Nove papéis da V1.6

1. Chefe Geral (`CHEFE_GERAL`)
2. Administrador (`ADMINISTRADOR`)
3. Agente Epidemiológico (`AGENTE_EPIDEMIOLOGICO`)
4. Analista de Dados (`ANALISTA_DADOS`)
5. Escritor-Chefe (`ESCRITOR_CHEFE`)
6. Escritor (`ESCRITOR`)
7. Representante de Clínica (`REPRESENTANTE_CLINICA`)
8. Representante Municipal (`REPRESENTANTE_MUNICIPAL`)
9. Usuário Comum (`USUARIO_COMUM`)

Um usuário pode manter múltiplos papéis. `map.human.view` e `map.animal.view` são grants independentes. O papel municipal isolado não concede mapa. Os cinco papéis Chefia, Administração, Agente, Analista e Escritor-Chefe possuem grants automáticos conforme P-03; Escritor, Representante Clínico e Usuário comum dependem de concessões explícitas; Representante Municipal também depende de grants efetivos segundo P-03/P-15.

## Matriz mínima de responsabilidades

| Operação | Autoridade | Controle independente |
|---|---|---|
| Promover/revogar Chefe Geral e Administrador | Chefe Geral | Proteção último Chefe + step-up + auditoria |
| Gerir papéis não administrativos | Administrador, no escopo permitido | Não alterar usuário com papel administrativo nem promover Chefia |
| Escrever notícia | Escritor ou Escritor-Chefe | Propriedade do rascunho, versionamento |
| Publicar notícia | Escritor-Chefe | Revisão, ponteiro publicado, auditoria |
| Aprovar boletim | Chefe Geral ou Agente delegado especificamente | Delegação atual e registro do aprovador |
| Criar/gerir clínica | Agente Epidemiológico, regras da Chefia | Gestores N:M e vínculo ativo |
| Notificar por clínica | Representante autorizado na clínica selecionada | Vínculo específico, idempotência |
| Receber/validar arquivo municipal | Analista de Dados / responsável designado | Vínculo do município, quota, hash, quarentena |
| Editar Sobre/equipe | Somente Chefe Geral na V1 | Controle de publicação e direitos de imagem |
| Visualizar mapas | Usuário autenticado com grant por recurso | API verifica no banco em cada solicitação |

## Matriz de ameaça e medidas mandatórias

| Risco | Impacto | Controle |
|---|---|---|
| Permissão revogada permanece em JWT/cache | Exposição indevida de dados | accountVersion atual no PostgreSQL, testes de revogação concorrente |
| Último Chefe Geral removido | Perda de governança | lock transacional e 409 LAST_CHIEF_PROTECTED |
| Enumeração de contas por login/convite/solicitação | Privacidade e força bruta | Resposta uniforme, normalização, HMAC, limites distribuídos |
| Redis indisponível libera autenticação | Força bruta | fail-closed para mutações/identidade, 503 honesto |
| Upload de XLSX/CSV malicioso | Fórmulas e conteúdo ativo | Upload restrito, validação de formato, quarentena, exportação neutralizada |
| Post/mídia despublicado ainda em cache/CDN | Divulgação indevida | Ponteiro autoritativo, verificação de mídia e epoch transacional |
| Notificação clínica duplicada por retry | Duplicidade epidemiológica | Idempotency-Key + unicidade transacional e auditoria |
| Planilha animal divulgada em repositório | Dados pessoais/sensíveis | Custódia restrita; não incluir XLSX de origem no ZIP |
| Inferência de bairro por CNES | Falsa precisão epidemiológica | Gold municipal e labels/contratos explícitos |
| Log contém segredo/token/identificadores | Vazamento | Redação estruturada e dados mínimos em outbox/logs |

## Privacidade e legislação

A RFC v1.6 estabelece inventário de tratamento, base legal por finalidade, medidas técnicas, retenção e revisão institucional conforme LGPD, Marco Civil e LBI. O NSS, como portal universitário sem checkout, **não deve importar obrigações comerciais sem enquadramento jurídico**. Prazo de guarda não deve ser declarado automaticamente em seis meses sem análise da natureza do serviço e enquadramento específico. Não confundir anonimização com pseudonimização reversível. Antes de publicar: homologar controlador, encarregado/canal, política institucional, direitos de imagem e fontes de dados.

## Gates

`GOV-01` semântica veterinária; `GOV-02` identidade/marca/siglas; `GOV-03` LGPD e minimização; `GOV-04` Marco Civil e logs; `GOV-05` TI/infra; `GOV-06` alcance de aprovação editorial; `GOV-07` proveniência científica e dados. Gates bloqueiam **publicação em produção**, sem impedir desenvolvimento/testes controlados de features técnicas.
