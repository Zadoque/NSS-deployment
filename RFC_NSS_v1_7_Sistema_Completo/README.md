# RFC-NSS-001 v1.7 — pacote integral do sistema NSS

**Data:** 24/11/2026 · **Status:** consolidação técnica proposta; pronta para orientar implementação e homologações, mas não comprova código implantado ou endosso jurídico/institucional.

## Comece por aqui

1. **`RFC_NSS_v1_7_Completo.pdf`** — caderno integral para leitura/apresentação.
2. **`RFC_NSS_v1_7_Completo.md` / `.docx`** — texto editável completo.
3. **`decisoes/DELTA_V1_6_PARA_V1_7.md`** — diferença, precedência e decisões novas.
4. **`ux/REQUISITOS_UXN_01_28.md`** e **`ux/MATRIZES_120_CRITERIOS_44_ACHADOS.xlsx`** — requisitos, avaliação por catálogo e achados.
5. **`arquitetura/`, `dados/`, `seguranca/`, `contratos/`, `testes/`** — anexos técnicos.
6. **`prototipo/index.html`** — último protótipo HTML mobile-first, referência de experiência; não possui backend.
7. **`implementacao/PROMPT_CODEX_IMPLEMENTAR_RFC_V1_7.md`** — integração dos cinco repositórios com verificações.

## Integridade e escopo

A RFC v1.7 é a **v1.6 completa preservada e ampliada** com requisitos UXN-01..28, estados e critérios de aceite. P-01..20, T-01..09, DT-02..13, DEC-ESP-01..07, AUD-001..032 e TST-AUD/ESP/PROT continuam válidos. A implementação real deve validar versões das branches e diferenças desde a auditoria de novembro. O OpenAPI incluído é o baseline v1.6 não modificado; não se fabricou esquema/rota que não tenha base nas fontes.

A ESPORO permanece **municipal por município de notificação**; Gold histórica e clínica são independentes; CEP/CNES não justificam bairro. O XLSX bruto de ESPORO (potencialmente identificável) **não** é incluído. Os SQLs da pasta contratos são exclusivamente referenciais e explicitamente **NÃO EXECUTAR** sem migração real no NSS-database.

## Controle de prioridade

`RFC v1.7 (UXN e deltas explícitos) → RFC v1.6 integral (dados, segurança e contratos) → Manual de Marca v1.2 → OpenAPI baseline v1.6 → protótipo ilustrativo.` Regras legais, direitos de marca e confirmação de sigla dependem dos responsáveis institucionais. Em conflito material, documentar antes de mudar.

## Como verificar o pacote

```bash
python scripts/verificar_pacote.py
cd prototipo
npm run test:static
```

O segundo comando depende apenas do Node; os testes de navegador que constam como evidência histórica não são automaticamente reexecutados por este comando. Para qualquer nova implementação, siga `testes/PLANO_TESTES_E2E_INTEGRACAO_UX.md`.

## Limites

Protótipo estático não demonstra API real, integração SMTP, dados clínicos, banco, revogação efetiva, cobertura WCAG completa nem benchmarks de produção. Contagens agregadas ESPORO são perfilamento do arquivo original, não validação epidemiológica de 258 casos confirmados. Direitos e políticas institucionais exigem homologação `GOV-01..07`.
