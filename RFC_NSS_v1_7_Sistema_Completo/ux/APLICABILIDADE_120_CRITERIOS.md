# Avaliação de aplicabilidade — catálogo técnico de 120 critérios

Os 120 itens foram classificados em função do NSS e do estágio demonstrável, não do interesse comercial do exemplo original. Quando o princípio é aplicável, não se descarta a regra apenas porque o exemplo envolve comércio.

| Classe da matriz | Quantidade | Tratamento |
| --- | --- | --- |
| HTML validado | 48 | Verificar regressão do redesign estático e repetir no React. |
| HTML parcial | 30 | Criar cenário adicional, inspeção de foco/erro ou teste com pessoa. |
| Backend + HTML | 26 | Realizar no sistema React/Java/PostgreSQL com integração real. |
| Pesquisa necessária | 10 | Validar com usuários representativos; não marcar pelo HTML. |
| Condicional | 3 | Só implementar com necessidade funcional comprovada. |
| Homologação | 2 | Requer governança institucional e/ou acessibilidade formal. |
| Não aplicável literal | 1 | Descartar apenas o exemplo particular, preservando princípio quando pertinente. |

## Achados do redesign e risco residual

| Estado | Quantidade |
| --- | --- |
| Corrigido | 37 |
| Parcial | 3 |
| Backlog | 4 |

As evidências individuais, severidades, arquivos afetados, condições de aceite e backlog estão nas duas matrizes CSV e no XLSX do pacote. Não equivalem a testes E2E da aplicação React.

## Exemplos que exigem contextualização, não transposição literal

- Checkout/compra como visitante: o NSS não possui checkout; notícias e boletins públicos dispensam login. Mapas continuam autenticados.
- Recomendações de recompra, marketing e conversão: sem funcionalidades comerciais, não gerar módulo de vendas, remarketing ou personalização comportamental.
- Clipboard/sensores: não exigir acesso invasivo sem caso de uso e consentimento ou permissão apropriada.
- Modo escuro: não é requisito da V1; foco, contraste e sistema claro são obrigatórios.
- Sprites/tecnologias antigas: medir e otimizar conforme stack real, não copiar técnica do exemplo histórico.
- Pesquisa de endereço: não confundir endereço de clínica com residência do animal; ESPORO Gold segue município de notificação.
