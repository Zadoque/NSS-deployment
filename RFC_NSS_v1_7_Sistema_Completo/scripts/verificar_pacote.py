#!/usr/bin/env python3
from pathlib import Path
import csv, re, sys, hashlib
root=Path(__file__).resolve().parent.parent
required=[
 'README.md','RFC_NSS_v1_7_Completo.md','RFC_NSS_v1_7_Completo.pdf','RFC_NSS_v1_7_Completo.docx',
 'ux/MATRIZ_CATALOGO_120.csv','ux/MATRIZ_44_ACHADOS.csv','ux/REQUISITOS_UXN_01_28.md',
 'marca/Manual_Marca_NSS_v1_2.md','contratos/openapi-nss-v1.6-base.yaml',
 'prototipo/index.html','prototipo/js/app.bundle.js','implementacao/PROMPT_CODEX_IMPLEMENTAR_RFC_V1_7.md'
]
missing=[p for p in required if not (root/p).exists()]
assert not missing, f'Missing: {missing}'
main=(root/'RFC_NSS_v1_7_Completo.md').read_text(encoding='utf-8')
assert all(re.search(r'\b'+re.escape(p)+r'\b',main) for p in ['P-01','P-20','T-01','T-09','DT-02','DT-13','DEC-ESP-01','DEC-ESP-07','TST-AUD-001','TST-AUD-022','TST-ESP-014','TST-PROT-012','AUD-032','UXN-01','UXN-28'])
with (root/'ux/MATRIZ_CATALOGO_120.csv').open(encoding='utf-8-sig',newline='') as f:
    assert len(list(csv.DictReader(f,delimiter=';')))==120
with (root/'ux/MATRIZ_44_ACHADOS.csv').open(encoding='utf-8-sig',newline='') as f:
    assert len(list(csv.DictReader(f,delimiter=';')))==44
assert not any(x.name.lower().endswith('.xlsx') for x in (root/'dados').glob('*'))
print('PASS: files, inherited requirements, 28 UXN, 120 catalog criteria, 44 findings, privacy exclusion')
