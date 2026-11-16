"""Génère les ressources : icône adaptative, icône Play Store, images, polices TTF.
Usage : python tool/make_assets.py  (depuis forumganho-mobile/, Pillow + fonttools + brotli)"""
import os, shutil
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GANHO = os.path.dirname(ROOT)
RES = os.path.join(ROOT, 'android/app/src/main/res')
SPEC = ['#5B2BB8', '#2B33C9', '#0A66E8', '#0F8B6D', '#3F9A1A', '#FFBE05', '#F66100', '#E8381A']

BG = '#2B33C9'  # indigo Ganho uni : icône discrète (aucun arc-en-ciel), contraste blanc/fond >= 7:1

def solid(size):
    return Image.new('RGB', (size, size), BG)

def spectrum(size):
    im = Image.new('RGB', (size, size))
    d = ImageDraw.Draw(im)
    w = size / 8
    for i, c in enumerate(SPEC):
        d.rectangle([round(i * w), 0, round((i + 1) * w), size], fill=c)
    return im

# Le G est la partie évidée (alpha 0) de symbole-g-encre.png, au centre de la tuile
_t = Image.open(os.path.join(GANHO, 'design-system/logo/symbole-g-encre.png')).convert('RGBA').getchannel('A')
_inv = _t.point(lambda v: 255 - v).crop((150, 150, 874, 874))
g = Image.new('RGBA', _inv.size, (255, 255, 255, 0))
g.putalpha(_inv)
g = g.crop(_inv.getbbox())

def foreground(size):
    # zone de sécurité adaptative : 66/108 ; le G occupe ~ 56 % de la couche
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    target = int(size * 0.56)
    r = target / max(g.size)
    gg = g.resize((max(1, round(g.width * r)), max(1, round(g.height * r))), Image.LANCZOS)
    layer.paste(gg, ((size - gg.width) // 2, (size - gg.height) // 2), gg)
    return layer

def full(size):
    im = solid(size).convert('RGBA')
    im.alpha_composite(foreground(size))
    return im

dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for k, f in dens.items():
    d = os.path.join(RES, 'mipmap-' + k)
    os.makedirs(d, exist_ok=True)
    legacy = full(round(48 * f))
    legacy.convert('RGB').save(os.path.join(d, 'ic_launcher.png'))
    # version ronde pour l'ancien lanceur
    s = round(48 * f)
    mask = Image.new('L', (s * 4, s * 4), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, s * 4 - 1, s * 4 - 1], fill=255)
    mask = mask.resize((s, s), Image.LANCZOS)
    rd = full(s); rd.putalpha(mask)
    rd.save(os.path.join(d, 'ic_launcher_round.png'))
    foreground(round(108 * f)).save(os.path.join(d, 'ic_launcher_foreground.png'))
    solid(round(108 * f)).save(os.path.join(d, 'ic_launcher_background.png'))
    # monochrome (icônes thématiques Android 13)
    fg = foreground(round(108 * f))
    mono = Image.new('RGBA', fg.size, (0, 0, 0, 0)); mono.paste((0, 0, 0, 255), mask=fg.getchannel('A'))
    mono.save(os.path.join(d, 'ic_launcher_monochrome.png'))
any26 = os.path.join(RES, 'mipmap-anydpi-v26')
os.makedirs(any26, exist_ok=True)
xml = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
'''
for n in ('ic_launcher.xml', 'ic_launcher_round.xml'):
    open(os.path.join(any26, n), 'w', encoding='utf-8').write(xml)
full(512).save(os.path.join(ROOT, 'docs/playstore/assets/icon-512.png'))

# --- images du carrousel (≈ 1080 px de large, WebP)
src = os.path.join(GANHO, 'dossier-images')
for out, name in [('slide-1', 'pexels-anete-lusina-5721337.jpg'), ('slide-2', 'pexels-anete-lusina-5721326.jpg'),
                  ('slide-3', 'pexels-vkmoraesph-103845317-13892449.jpg'), ('slide-4', 'pexels-christian-araujo-2159006-32858602.jpg')]:
    im = Image.open(os.path.join(src, name)).convert('RGB')
    if im.width > 1080:
        im = im.resize((1080, round(im.height * 1080 / im.width)), Image.LANCZOS)
    # recadrage portrait 2:3 max pour alléger
    if im.height > im.width * 1.6:
        top = int((im.height - im.width * 1.6) * 0.25)
        im = im.crop((0, top, im.width, top + int(im.width * 1.6)))
    im.save(os.path.join(ROOT, 'assets/images', out + '.webp'), quality=72, method=6)
for n in ('logo-blanc.png', 'logo-couleur.png'):
    shutil.copy(os.path.join(GANHO, 'prototype_mobile/assets', n), os.path.join(ROOT, 'assets/images', n))
print('ok')
