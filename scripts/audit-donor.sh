#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
out=${1:-work/audit}
mkdir -p "$out"
out=$(realpath "$out")
for p in system system_ext product; do
  root="$out/$p"
  mkdir -p "$root"
  fsck.erofs --extract="$root" "work/donor/partitions/$p.img"
done
python3 - "$out" <<'PY'
import pathlib, sys, json, subprocess, re
root=pathlib.Path(sys.argv[1]); report={}
for part in ('system','system_ext','product'):
    base=root/part
    files=[p for p in base.rglob('*') if p.is_file() and not p.is_symlink()]
    info={'vintf':{},'init_rc':[], 'apex':[], 'selinux':[], 'elf_count':0,'sve_candidates':[], 'disassembly_errors':[]}
    for p in files:
        rel=str(p.relative_to(base))
        if '/vintf/' in '/'+rel and p.suffix=='.xml': info['vintf'][rel]=p.read_text(errors='replace')
        if p.suffix=='.rc': info['init_rc'].append(rel)
        if p.suffix in ('.apex','.capex'): info['apex'].append(rel)
        if '/selinux/' in '/'+rel: info['selinux'].append(rel)
        with p.open('rb') as f: hdr=f.read(20)
        if hdr[:4]!=b'\x7fELF' or len(hdr)<20 or hdr[18:20]!=b'\xb7\x00': continue
        info['elf_count']+=1
        # Scan standalone ELF executable sections, not embedded APEX payloads.
        proc=subprocess.Popen(['aarch64-linux-gnu-objdump','-d',str(p)],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True,errors='replace')
        hits=[]
        for line in proc.stdout:
            if re.search(r'\b(?:z(?:[0-9]|[12][0-9]|3[01])\.[bhsdq]|p(?:[0-9]|1[0-5])(?:\.[bhsd]|/[zm])|(?:ptrue|whilelo|whilelt|rdvl|addvl|cntb|cnth|cntw|cntd)\b)',line,re.I) and len(hits)<5: hits.append(line.strip())
        if proc.wait(): info['disassembly_errors'].append(rel)
        if hits: info['sve_candidates'].append({'file':rel,'examples':hits})
    report[part]=info
    print(part, 'ELFs:',info['elf_count'],'SVE candidates:',len(info['sve_candidates']))
(root/'donor-audit.json').write_text(json.dumps(report,indent=2))
PY
