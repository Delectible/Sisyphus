#!/bin/sh
# The web page's first picture, from the app's own scene (see first_art.dart).
set -e
# (By day and by night side by side: a minute and a half.)
flutter test tool/web/first_art.dart --name day & day=$!
sleep 5
flutter test tool/web/first_art.dart --name night
wait $day
python3 - <<'PY'
import glob, os
from PIL import Image
os.makedirs('web/first', exist_ok=True)
quality = {'sky': 80, 'land': 74, 'stone': 84, 'figure': 84, 'shadow': 60}
for f in sorted(glob.glob('build/first/*.png')):
    name = os.path.basename(f)[:-4]
    kind = name.split('-')[1]
    im = Image.open(f)
    if kind == 'sky':
        im = im.convert('RGB')
    out = f'web/first/{name}.webp'
    im.save(out, quality=quality[kind], alpha_quality=90, method=6, use_sharp_yuv=True)
    print(f'{name:18} {im.size} {os.path.getsize(out) / 1000:.1f} kB')
PY
dart run tool/web/first_frame.dart
