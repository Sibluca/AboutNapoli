"""Dai mockup della Home: sfondo senza testi/fumetto/trofeo/barre/trattini, strato della mano e dei trattini."""
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import sys
# Uso: python3 Tools/home-scene.py cartella  (nella cartella: day.png, night.png 880x1786 e gli scontorni
# day_cut.png, night_cut.png fatti con Tools/pulci-cutout.swift). Scrive *_bg.png, *_hand.png, *_lines.png.
D = sys.argv[1].rstrip('/') + '/'
W, H = 880, 1786


def lum(a):
    return a[..., :3].astype(np.float32) @ np.array([0.299, 0.587, 0.114], np.float32)


def inpaint(img, hole, iters=(260, 220, 180, 140, 100)):
    """Riempie `hole` (bool) diffondendo i colori intorno, dal grossolano al fine."""
    img = img.astype(np.float32)
    levels = [(img, hole)]
    for _ in range(4):
        i, h = levels[-1]
        ni = np.asarray(Image.fromarray(i.clip(0, 255).astype(np.uint8)).resize((max(1, i.shape[1] // 2), max(1, i.shape[0] // 2)), Image.BOX)).astype(np.float32)
        nh = np.asarray(Image.fromarray((h * 255).astype(np.uint8)).resize((ni.shape[1], ni.shape[0]), Image.BOX)) > 40
        levels.append((ni, nh))
    fill = None
    for (i, h), n in zip(reversed(levels), iters):
        cur = i.copy()
        if fill is None:
            known = ~h
            mean = cur[known].mean(axis=0) if known.any() else np.array([128, 128, 128], np.float32)
            cur[h] = mean
        else:
            up = np.asarray(Image.fromarray(fill.clip(0, 255).astype(np.uint8)).resize((i.shape[1], i.shape[0]), Image.BILINEAR)).astype(np.float32)
            cur[h] = up[h]
        for _ in range(n):
            blurred = np.asarray(Image.fromarray(cur.clip(0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(2))).astype(np.float32)
            cur[h] = blurred[h]
        fill = cur
    return fill


def rounded(mask_img, box, r):
    ImageDraw.Draw(mask_img).rounded_rectangle(box, radius=r, fill=255)


def grow(mask, px):
    im = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(px * 2 + 1))
    return np.asarray(im) > 127


def make(name, palm_seed):
    rgb = np.asarray(Image.open(D + name + '.png').convert('RGB'))
    cut = np.asarray(Image.open(D + name + '_cut.png').convert('RGBA').resize((W, H)))
    L = lum(rgb)

    # --- Trattini gialli (in alto a destra della mano)
    r, g, b = [rgb[..., k].astype(np.float32) for k in range(3)]
    yellow = (np.minimum(r, g) - b) / 255
    line_alpha = np.clip((yellow - 0.18) / 0.35, 0, 1)
    region = np.zeros((H, W), bool)
    region[380:660, 600:870] = True
    line_alpha[~region] = 0
    line_alpha[r < 170] = 0
    lines_mask = line_alpha > 0.05
    core = line_alpha > 0.6
    color = rgb[core].mean(axis=0) if core.any() else np.array([248, 186, 40])
    lines = np.zeros((H, W, 4), np.uint8)
    lines[..., :3] = color
    lines[..., 3] = (line_alpha * 255).astype(np.uint8)

    # --- Mano: la pelle collegata al palmo, più il suo contorno nero, dentro la sagoma di Vision
    skin = (r > 195) & (g > 120) & (g < 225) & (b > 80) & (b < 195) & (r - b > 35)
    # crescita di 1 px alla volta dal palmo, solo sulla pelle: il contorno nero ferma il viso e l'orecchio
    y0, y1, x0, x1 = 480, 1000, 420, 880
    zone = skin[y0:y1, x0:x1]
    grown = np.zeros_like(zone)
    grown[palm_seed[1] - y0, palm_seed[0] - x0] = True
    for _ in range(900):
        nxt = np.asarray(Image.fromarray((grown * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 127
        nxt &= zone
        if (nxt == grown).all():
            break
        grown = nxt
    hand_skin = np.zeros((H, W), bool)
    hand_skin[y0:y1, x0:x1] = grown
    # niente collo/viso: la mano sta a destra del viso e sopra la manica
    outline = grow(hand_skin, 10) & (L < 150)
    hand = grow(hand_skin | outline, 2)
    hand &= cut[..., 3] > 30
    hand_alpha = np.asarray(Image.fromarray((hand * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))).astype(np.float32) / 255
    hand_alpha *= cut[..., 3].astype(np.float32) / 255
    handl = np.zeros((H, W, 4), np.uint8)
    handl[..., :3] = rgb
    handl[..., 3] = (hand_alpha * 255).astype(np.uint8)

    # --- Cosa togliere dallo sfondo
    hole_img = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(hole_img)
    # barra di stato: ora, isola, icone
    d.rectangle((80, 20, 205, 88), fill=255)
    d.rounded_rectangle((325, 12, 555, 95), radius=40, fill=255)
    d.rectangle((630, 25, 820, 85), fill=255)
    # trofeo (con l'ombra)
    d.ellipse((728, 120, 862, 254), fill=255)
    # fumetto: il riquadro bianco trovato nel disegno, più la punta a sinistra e l'ombra
    reg = rgb[1030:1240, 330:875].astype(int)
    white = reg.min(axis=2) > 238
    rows = np.where(white.sum(axis=1) > 200)[0]
    cols = np.where(white.sum(axis=0) > 60)[0]
    bx0, bx1, by0, by1 = 330 + cols.min(), 330 + cols.max(), 1030 + rows.min(), 1030 + rows.max()
    rounded(hole_img, (bx0 - 6, by0 - 10, bx1 + 12, by1 + 16), 52)
    d.rectangle((bx0 - 22, by0 + 38, bx0 + 4, by0 + 70), fill=255)
    bubble = (int(bx0), int(by0), int(bx1), int(by1))
    # tab bar con l'ombra
    rounded(hole_img, (20, 1586, 862, 1760), 70)
    hole = np.asarray(hole_img) > 0
    # titolo e data: solo i pixel delle lettere
    box = (slice(140, 300), slice(35, 700))
    Lb = L[box]
    # di giorno lettere scure sul cielo chiaro, di notte lettere chiare sul cielo scuro
    letters = (Lb < 150) if Lb.mean() > 120 else (Lb > 120)
    text = np.zeros((H, W), bool)
    text[box] = letters
    hole |= grow(text, 5)
    hole |= grow(lines_mask, 4)

    filled = inpaint(rgb, hole)
    out = rgb.astype(np.float32).copy()
    out[hole] = filled[hole]
    bg = Image.fromarray(out.clip(0, 255).astype(np.uint8))
    bg.save(D + name + '_bg.png')
    Image.fromarray(handl).save(D + name + '_hand.png')
    Image.fromarray(lines).save(D + name + '_lines.png')
    Image.fromarray((hole * 255).astype(np.uint8)).save(D + name + '_hole.png')
    ys, xs = np.where(hand_alpha > 0.5)
    return dict(hand_bbox=[int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())], bubble=bubble)


info = {}
info['day'] = make('day', (620, 775))
info['night'] = make('night', (625, 790))
json.dump(info, open(D + 'scene.json', 'w'), indent=1)
print(info)
