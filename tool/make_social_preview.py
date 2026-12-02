"""Génère docs/social-preview.png (1280x640) : texte + 3 captures réelles de l'application dans des cadres de téléphone."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = os.path.dirname(R)
W, H = 1280, 640
SPEC = ['#5B2BB8', '#2B33C9', '#0A66E8', '#0F8B6D', '#3F9A1A', '#FFBE05', '#F66100', '#E8381A']
f = lambda w, s: ImageFont.truetype(os.path.join(R, 'assets/fonts/Montserrat-%d.ttf' % w), s)
im = Image.new('RGB', (W, H), '#0B0B14')
# halo violet en haut à droite
halo = Image.new('RGB', (W, H), '#0B0B14'); d = ImageDraw.Draw(halo); d.ellipse([760, -320, 1500, 330], fill='#2A1A5E')
im = Image.blend(im, halo.filter(ImageFilter.GaussianBlur(120)), .8)
d = ImageDraw.Draw(im)
for i, c in enumerate(SPEC): d.rectangle([i * 160, 624, (i + 1) * 160, 640], fill=c)
logo = Image.open(os.path.join(G, 'design-system/logo/logo-lettres-blanches-832w.png')).convert('RGBA')
logo.thumbnail((224, 70)); im.paste(logo, (56, 52), logo)
d.text((56, 150), 'APPLICATION MOBILE · ANDROID', font=f(700, 17), fill='#FFBE05')
for i, t in enumerate(['Le forum GANXÔ', 'dans votre poche']):
    d.text((56, 182 + i * 56), t, font=f(800, 46), fill='#FFFFFF')
for i, t in enumerate(['Entraide, contenus éducatifs, bandes dessinées', 'et alerte VBG, depuis votre téléphone.']):
    d.text((56, 316 + i * 32), t, font=f(500, 22), fill='#D5D0EE')
x = 56
for t in ['Fil', 'Éducation', 'BD', 'Alerte VBG']:
    w = d.textlength(t, font=f(700, 17)) + 36
    d.rounded_rectangle([x, 392, x + w, 432], 20, outline='#5B2BB8', width=2); d.text((x + 18, 401), t, font=f(700, 17), fill='#FFFFFF'); x += w + 10

def phone(path, w, y, tilt_shadow=True):
    s = Image.open(path).convert('RGB'); h = round(w * s.height / s.width)
    s = s.resize((w, h), Image.LANCZOS)
    pad = 9; frame = Image.new('RGBA', (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    fd = ImageDraw.Draw(frame); fd.rounded_rectangle([0, 0, frame.width - 1, frame.height - 1], 34, fill='#3B2F6E')
    m = Image.new('L', s.size, 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, s.width - 1, s.height - 1], 26, fill=255)
    frame.paste(s, (pad, pad), m)
    return frame
S = os.path.join(R, 'docs/playstore/sources')
shots = [('04-accueil-fil.png', 214, 150, 640), ('11-bd-lecteur-bulles.png', 232, 70, 805), ('13-alerte-chat.png', 214, 150, 985)]
for name, w, y, x0 in shots:
    p = phone(os.path.join(S, name), w, y)
    sh = Image.new('RGBA', (p.width + 60, p.height + 60), (0, 0, 0, 0)); ImageDraw.Draw(sh).rounded_rectangle([30, 36, p.width + 30, p.height + 36], 34, fill=(0, 0, 0, 150))
    sh = sh.filter(ImageFilter.GaussianBlur(16)); im.paste(sh, (x0 - 30, y - 30), sh); im.paste(p, (x0, y), p)
im.save(os.path.join(R, 'docs/social-preview.png'))
print('ok', im.size)
