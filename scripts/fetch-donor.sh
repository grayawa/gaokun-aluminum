#!/usr/bin/env bash
set -euo pipefail
out=${1:-work/donor}
mkdir -p "$out"
cd "$out"
url=https://ota.googlezip.net/packages/ota-api/package/6805affa50fa07883c2f9934cec8fcf9b1fdacfe.zip
curl --fail --location --retry 3 --output quartz.zip.tmp "$url"
mv quartz.zip.tmp quartz.zip
python3 - <<'PY'
import zipfile, hashlib, base64, shutil
with zipfile.ZipFile('quartz.zip') as z:
    meta = dict(line.split('=',1) for line in z.read('META-INF/com/android/metadata').decode().splitlines() if '=' in line)
    assert meta.get('post-build-incremental') == '16833189', meta
    assert 'quartz' in meta.get('pre-device','').split('|'), meta
    assert meta.get('ota-type') == 'AB', meta
    assert not meta.get('pre-build-incremental'), 'Incremental OTA unsupported'
    props = dict(line.split('=',1) for line in z.read('payload_properties.txt').decode().splitlines() if '=' in line)
    with z.open('payload.bin') as src, open('payload.bin','wb') as dst:
        shutil.copyfileobj(src,dst)
    with open('payload.bin','rb') as f:
        digest = base64.b64encode(hashlib.file_digest(f,'sha256').digest()).decode()
    assert digest == props['FILE_HASH'], 'Payload hash mismatch'
    import os
    assert os.path.getsize('payload.bin') == int(props['FILE_SIZE'])
    print(meta)
    print('Payload integrity verified (not signature authentication)')
PY
rm quartz.zip
