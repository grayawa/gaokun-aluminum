#!/usr/bin/env bash
set -euo pipefail
out=${1:-work/base}
mkdir -p "$out"
cd "$out"
base=https://github.com/gaokun3-dev/gaokun-android/releases/download/v1.0.0
for f in boot.img super.img.zst install-artifacts.sha256; do
  curl --fail --location --retry 3 --output "$f.tmp" "$base/$f"
  mv "$f.tmp" "$f"
done
python3 - <<'PY'
import hashlib, pathlib, re
manifest = pathlib.Path('install-artifacts.sha256').read_text()
for name in ('boot.img', 'super.img.zst'):
    matches = [m.group(1) for line in manifest.splitlines() if (m := re.fullmatch(r'([0-9a-fA-F]{64})\s+\*?(?:\./)?'+re.escape(name), line.strip()))]
    if len(matches) != 1:
        raise SystemExit(f'Missing or ambiguous checksum: {name}')
    with open(name, 'rb') as f:
        actual = hashlib.file_digest(f, 'sha256').hexdigest()
    if actual != matches[0].lower():
        raise SystemExit(f'Checksum mismatch: {name}')
    print(f'{name}: verified {actual}')
PY
zstd -t super.img.zst
