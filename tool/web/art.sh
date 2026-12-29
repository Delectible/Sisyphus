#!/bin/sh
# The website's ready-made pieces, from the app's own programs (see art.dart).
set -e
flutter test tool/web/art.dart
python3 - <<'PY'
import glob, os
from PIL import Image
os.makedirs('web/art', exist_ok=True)
total = 0
for f in sorted(glob.glob('build/art/*.png')):
    name = os.path.basename(f)[:-4]
    im = Image.open(f)
    # The stone's maps are numbers for the light, not pictures, but this is fine enough to see no difference.
    maps = name in ('tone', 'slope')
    if maps: im = im.convert('RGB')
    out = f'web/art/{name}.webp'
    im.save(out, quality=60 if maps else 86, alpha_quality=92, method=6, use_sharp_yuv=True)
    total += os.path.getsize(out)
    print(f'{name:14} {im.size} {os.path.getsize(out) / 1000:.1f} kB')
print(f'{total / 1000:.0f} kB')
PY
