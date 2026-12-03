# Evidências de QA — redesign sistemático v1.6

## Resultados reproduzidos

- `node build.mjs`: concluído.
- `node --test tests/static.test.mjs`: aprovado.
- `python tests/browser_smoke.py`: **77/77** verificações aprovadas.
- `python tests/ux_deep_smoke.py`: **92/92** verificações aprovadas, `docs/deep-browser-results.json` com identificadores de teste.
- JavaScript: **zero** erros de página registrados nas verificações.
- Reflow: sem overflow horizontal global nas larguras 320, 375, 430, 768, 1024 e 1440 px nas rotas verificadas.
- Menu móvel: diálogo nativo, teclado, Escape, clique fora, restauração de foco, fechamento, links autorizados por papel e ausência de segundo menu expansível.
- Formulário endereço: rejeição de texto não selecionado, pesquisa, aria-expanded, aria-activedescendant, seleção por teclado, preservação da seleção.
- Formulários veterinários: campos 'Outra espécie/raça', tratamento de não informado, validação por campo e resumo sem códigos técnicos.
- Informações de ESPORO: granulação municipal, sem bairro e sem confundir zero com indisponível.

## O que esses resultados NÃO provam

- Não houve testes moderados com usuários reais; resultado automático não é aprovação de UX.
- Não houve validação formal WCAG 2.2 AA com tecnologias assistivas.
- Não houve teste real de autenticação, autorização, carga, servidor, filas, latência, upload ou publicação.
- Não houve homologação de nomes, logos, imagens institucionais, endereços ou textos legais.
- O catálogo tem princípios derivativos e exemplos de e-commerce: algumas linhas são critérios de arquitetura/produto, não componentes concretos do HTML.

## Interpretação da matriz

`HTML validado` significa **demonstração ou teste específico**, não homologação geral. `HTML parcial` significa que a interface cobre parte do comportamento, mas a prova final ainda requer validação. `Backend + HTML` significa que a solução depende da aplicação real. `Pesquisa necessária` requer pessoas reais. `Homologação`, `Condicional` e `Não aplicável literal` têm justificativa por item.

## Limite de navegação imposto pelo ambiente de avaliação

O Chromium do ambiente de testes bloqueou a navegação direta tanto para `file://` quanto para `http://127.0.0.1` com `ERR_BLOCKED_BY_ADMINISTRATOR`. Por isso, os testes foram realizados carregando HTML/CSS/JavaScript via `set_content`, `add_style_tag` e `add_script_tag` na mesma página do navegador. Isso verifica o comportamento, mas **não demonstra** o carregamento pelo caminho real de arquivos ou um servidor HTTP. O ZIP inclui os arquivos de distribuição e os comandos para o usuário conferir a abertura em um navegador local. Não é uma falha JavaScript observada; o bloqueio ocorreu antes de a página carregar.
