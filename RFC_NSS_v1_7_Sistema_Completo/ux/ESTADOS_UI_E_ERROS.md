# Contrato de estados da interface, erro e feedback

## Semântica de disponibilidade

| Estado | Texto indicativo no UI | Permissão de ação |
|---|---|---|
| `LOADING` | Carregando dados... | Bloquear duplicação, permitir cancelar quando seguro |
| `READY` | Dados atualizados para o período e fonte | Consultar e explorar |
| `NO_DATA` | Nenhuma notificação elegível encontrada para os filtros | Ajustar período/filtro, consultar metadados |
| `UNAVAILABLE` | Dados indisponíveis para esta fonte/período | Explicar indisponibilidade sem exibir zero |
| `PARTIAL` | Dados parciais; consulte a cobertura | Mostrar metadados e ressalvas |
| `ERROR` | Não foi possível carregar. Tentar novamente | Repetir leitura com segurança |
| `FORBIDDEN` | Seu perfil não permite acessar este recurso | Voltar/suporte; não expor resultado |
| `SESSION_EXPIRED` | Sessão expirada. Entre novamente | Preservar dados locais apenas quando seguro |
| `CONFLICT` | Registro alterado por outra pessoa. Atualize antes de salvar | Não sobrescrever silenciosamente |
| `DRAFT` | Rascunho — ainda não publicado/enviado | Editar/descartar com confirmação |
| `SUBMITTED` | Notificação recebida: protocolo [ID real] | Mostrar protocolo só após commit confirmado |

## Erros HTTP e apresentação

- `400`: requisição malformada; não expor stack trace.
- `401`: sessão/credencial ausente ou revogada; orientar login.
- `403`: usuário autenticado sem papel/grant/escopo; não oferecer ação inacessível.
- `404`: recurso não publicado, inexistente ou indisponível ao público; não revelar estados secretos.
- `409`: concorrência, versão, idempotência ou transição ilegal; mostrar ação de recuperação.
- `413`: tamanho excedido; informar limite e arquivos aceitos, sem iniciar upload caro quando conhecido.
- `422`: campo/nível geográfico sem suporte; exibir `fieldErrors` junto aos campos.
- `429`: limite excedido com `Retry-After` quando aplicável.
- `503`: indisponibilidade transitória/limiter seguro; não mascarar como quota do usuário.

O retorno canônico do backend segue `application/problem+json` e contém `code`, `requestId` e `fieldErrors` sem dados internos. A UI não deve inventar IDs de protocolo e não deve informar envio real quando opera com fixtures locais.

## Estados de outros domínios

Solicitação de acesso: `AWAITING_EMAIL→PENDING_REVIEW→APPROVED/REJECTED` ou `EXPIRED`. Convite: `PENDING→ACCEPTED/REVOKED/EXPIRED`. Notícia: `DRAFT→IN_REVIEW→PUBLISHED`; correções criam revisão, não substituem bytes públicos; retirada elimina ponteiro. Boletim `PENDING_REVIEW→PUBLISHED/REJECTED/SUPERSEDED`, sem ressurreição automática após retirada. Upload: `RECEIVING→VALIDATING→VALID/QUARANTINED/REJECTED`, reenvio/versão auditados. Clínica: `ACTIVE/INACTIVE`.

## Regras de interação

1. Cada ação fornece resposta imediata; toda ação persistente exibe andamento até sucesso/erro.
2. Botão de envio desabilitado durante requisição NÃO substitui idempotência de servidor.
3. Confirmações destrutivas dizem qual objeto/efeito será alterado, com escape e retorno do foco.
4. No celular não implementar navegação horizontal escondida, nem menu que desloque o documento para baixo.
5. Campos condicionais aparecem e desaparecem mantendo relação acessível entre instrução, validação e valor.
6. `0` real, `NO_DATA`, `UNAVAILABLE`, `PARTIAL` e dados sintéticos devem ter rótulos distintos em mapas, gráficos, tabelas e boletins.
