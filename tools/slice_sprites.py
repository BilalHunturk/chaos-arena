#!/usr/bin/env python3
"""Boyalı kaynak sayfalardan oyun karelerini keser.

Kullanım:  python tools/slice_sprites.py blade [--contact <png>]

Kaynak: art/source/<karakter>/*.webp (beyaza yakın arka plan, ızgara sayfaları)
Çıktı : assets/characters/<karakter>/<anim>_<i>.png + frames.json

Adımlar
  1. Arka plan: kenardan taşma dolgu (beyaza yakın pikseller); yalnızca dolgu
     bölgesine komşu 3 px'lik halkada yumuşak alfa + beyaz bulaşığı temizliği.
     Figürün içindeki açık renkler (sarık, kılıç izi) dolguya girmediği için kalır.
  2. Kare bulma: alfa üzerinden bağlı bileşenler; her ızgara hücresinin en büyük
     bileşeni "ana" kare, küçük ayrık parçalar (şal ucu, kılıç izi) en yakın ana
     kareye eklenir (hücre sınırını aşan parçalar da doğru kareye gider).
  3. Ölçek: bekleme karesinin sarık tepesi -> ayak yüksekliği REF_HEIGHT_PX olacak
     şekilde; her sayfa, yerde duran referans karelerinin (ya da yoksa sarık
     genişliğinin) bekleme ile aynı olması için ayrıca ayarlanır.
  4. Çapa: ayak = satırdaki yere basan karelerin en alt noktası (havadaki kareler
     aynı satır çizgisine göre yukarıda kalır); yatay = gövde bandındaki
     (figür yüksekliğinin %45-70'i) piksellerin medyan x'i.
  5. Bir animasyonun tüm kareleri aynı tuval boyutunda, çapalar çakışacak şekilde.

Kılıç izi efekti ("fx" tablosu): kaynak zaten gerçek alfa kanalı taşır (RGBA, saydam
arka plan; beyaz gövde dahil), bu yüzden arka plan temizliği gerekmez — yalnızca
çok düşük alfa (toz) süpürülür, küçük ayrık lekeler atılır. 4 kare aynı hücre
koordinatında kalır (ortak tuval, tek çapa = tam hilalin sol ucu = savurmanın başladığı
nokta). Kare ölçeği: tam hilalin uzunluğu fx "length" piksel olacak şekilde; oyunda
asıl boyut çizim anında menzile göre ayarlanır (WorldView.SLASH_*).
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

REF_HEIGHT_PX = 97.0  # bekleme figürü (sarık tepesi -> ayak); kılıçla tuval ≈ 107 px
CAP_BAND = 0.22  # taş şapka şeridi: figür yüksekliğinin üst %22'si (Toprakçı ölçek göstergesi)
PAD = 1  # tuval kenar boşluğu (oyun pikseli)

# Karakter başına sayfa tablosu.
#  anims : (ad, ilk_kare, kare_sayısı) sayfadaki sıralı karelere dilim
#  gauge : "ref" (ölçek referansı), ("height", [kare...]) yerde duran kareler,
#          "band" (sarık şeridi alanı), "turban" (sarık genişliği oranı)
#  fix   : göstergenin şaştığı sayfalar için elle ölçek çarpanı (baş boyu beklemeyle eşitlenecek şekilde
#          ölçülür; ör. kılıç sarığın önüne geçince sarık geniş ölçülür ve sayfa küçük kalır)
#  ground: yere basan kare indeksleri (sayfa içi); verilmezse satırın en alt
#          noktasına yakın olanlar otomatik seçilir
CHARACTERS = {
    "blade": {
        "ref": "idle_4x1",
        "sheets": {
            "idle_4x1": dict(cols=4, rows=1, anims=[("idle", 0, 4)], gauge="ref"),
            "run_jump_4x4": dict(
                cols=4, rows=4,
                anims=[("run", 0, 8), ("jump", 8, 8)],
                gauge=("height", [8, 15]),
                ground=[0, 1, 2, 4, 5, 6, 7, 8, 9, 14, 15],
            ),
            "fall_4x1": dict(cols=4, rows=1, anims=[("fall", 0, 4)], gauge="turban", ground=[], fix=1.07),
            "dash_4x1": dict(cols=4, rows=1, anims=[("dash", 0, 4)], gauge="turban", ground=[0, 1, 3], fix=1.3),
            # 12 karelik sayfalar (4x3, ızgara çizgili): 0-3 hazırlık, 4-7 vuruş, 8-11 toparlanma
            "lunge_4x3": dict(cols=4, rows=3, anims=[("lunge", 0, 12)], gauge="turban", grid=True),
            "combo1_4x3": dict(cols=4, rows=3, anims=[("combo1", 0, 12)], gauge="turban", grid=True),
            "combo2_4x3": dict(cols=4, rows=3, anims=[("combo2", 0, 12)], gauge="turban", grid=True, fix=1.12),
            "combo3_4x3": dict(cols=4, rows=3, anims=[("combo3", 0, 12)], gauge="turban", grid=True, fix=1.375),
        },
        # kılıç izi: sayfa, kare sayısı, tam hilalin (3. kare) kaynaktaki uzunluğu -> fx_length oyun px
        "fx": dict(sheet="slash_fx_4x1", name="slash", cols=4, full=2, length=128.0),
    },
    "earth": {  # Toprakçı: çizim sayfaları art/source/earth; ölçek göstergesi taş şapka genişliği, yer gölgeleri silinir
        "holes": True,
        "shadows": True,
        # uçan T taşı: rock sayfası 7. karede (kaynak px kutusu); fx/rock_block.png, çapa = merkez
        "block": dict(sheet="rock_4x3", box=(978, 468, 1082, 540), name="rock_block"),
        "ref": "idle_4x1",
        "sheets": {
            "idle_4x1": dict(cols=4, rows=1, anims=[("idle", 0, 4)], gauge="ref"),
            "run_4x2": dict(cols=4, rows=2, anims=[("run", 0, 8)], gauge="cap"),
            "jump_4x2": dict(cols=4, rows=2, anims=[("jump", 0, 8)], gauge="cap", ground=[0, 1, 6, 7]),
            "fall_4x1": dict(cols=4, rows=1, anims=[("fall", 0, 4)], gauge="cap", ground=[]),
            "dash_4x1": dict(cols=4, rows=1, anims=[("dash", 0, 4)], gauge="cap", ground=[0, 1, 3]),
            # fırlatıştan sonraki karelerde (6-9) ayrık taş + hız çizgileri silinir (taşı mermi taşır: ekranda tek blok)
            "rock_4x3": dict(cols=4, rows=3, anims=[("rock", 0, 12)], gauge="cap", grid=True, fix=0.88,
                             erase_boxes=[(960, 440, 1085, 545), (1335, 440, 1448, 545), (268, 795, 362, 885), (655, 790, 723, 845)]),
            "wall_4x3": dict(cols=4, rows=3, anims=[("wall", 0, 12)], gauge="cap", grid=True),
        },
    },
    "chain": {  # Zincirci: çizim sayfaları art/source/chain; ölçek göstergesi sarık şeridi, savurmada gövde yüksekliği
        "holes": True,
        "ref": "idle_4x1",
        "sheets": {
            "idle_4x1": dict(cols=4, rows=1, anims=[("idle", 0, 4)], gauge="ref"),
            "run_4x2": dict(cols=4, rows=2, anims=[("run", 0, 8)], gauge="band"),
            "jump_4x2": dict(cols=4, rows=2, anims=[("jump", 0, 8)], gauge="band", ground=[0, 1, 6, 7]),
            "fall_4x1": dict(cols=4, rows=1, anims=[("fall", 0, 4)], gauge="band", ground=[]),
            "dash_4x1": dict(cols=4, rows=1, anims=[("dash", 0, 4)], gauge="band", ground=[0, 1, 3]),
            "hook_4x3": dict(cols=4, rows=3, anims=[("hook", 0, 12)], gauge="band", grid=True, fix=0.87),
            # zincir oyunda çizilir: boyalı zincir/topuz silinir; hands = zincirin çıktığı el (sayfa pikseli, kare başına)
            "swing_4x3": dict(cols=4, rows=3, anims=[("swing", 0, 12)], gauge=("height", [0, 11]), strip_chain=True, grid=True,
                              erase_boxes=[(600, 412, 712, 482)],  # kare 5: bulanık zincir izi
                              hands=[(130, 210), (487, 212), (855, 160), (1210, 125), (125, 490), (590, 487),
                                     (940, 487), (1303, 515), (188, 908), (545, 915), (907, 908), (1208, 937)]),
            "swing_short_3x2": dict(cols=3, rows=2, anims=[("swing_short", 0, 6)], gauge=("height", [0, 5])),
            "swing_long_3x2": dict(cols=3, rows=2, anims=[("swing_long", 0, 6)], gauge=("height", [0, 5])),
        },
    },
    "archer": {  # Okçu (Kemankeş): çizim sayfaları art/source/archer (GPT). Ölçek: dik duran karelerin boyu; dik karesi
                 # olmayan koşuda uzun krem börkün alanı ("hat")
        "holes": True,
        "ref": "idle_4x1",
        "sheets": {
            "idle_4x1": dict(cols=4, rows=1, anims=[("idle", 0, 4)], gauge="ref"),
            "run_4x2": dict(cols=4, rows=2, anims=[("run", 0, 8)], gauge="hat"),
            # 2. kare (kalkış) dik duruyor: boyu beklemeyle eşitlenir (börk ışığı bu sayfada farklı, gösterge şaşıyor)
            "jump_4x2": dict(cols=4, rows=2, anims=[("jump", 0, 8)], gauge=("height", [1]), ground=[0, 1, 6, 7]),
            # düşmede baş eğik: börk göstergesi şaşar, dik duran gövdenin boyu kullanılır
            "fall_4x1": dict(cols=4, rows=1, anims=[("fall", 0, 4)], gauge=("height", [0, 1, 2, 3]), ground=[]),
            # dash sayfası beklemeyle aynı tuval ve çizim boyunda (börk gölgede kalıyor, gösterge şaşıyor)
            "dash_4x1": dict(cols=4, rows=1, anims=[("dash", 0, 4)], gauge="ref", ground=[0, 1, 3]),
            # saldırılar: dik duran ilk/son kareler beklemeyle aynı boyda
            "arrow_4x3": dict(cols=4, rows=3, anims=[("arrow", 0, 12)], gauge=("height", [0, 11]), grid=True),
            "volley_4x3": dict(cols=4, rows=3, anims=[("volley", 0, 12)], gauge=("height", [10, 11]), grid=True),
            "vault_4x3": dict(cols=4, rows=3, anims=[("vault", 0, 12)], gauge=("height", [11]), grid=True),
            "caltrop_4x3": dict(cols=4, rows=3, anims=[("caltrop", 0, 12)], gauge=("height", [0, 11]), grid=True),
        },
    },
}

HAT_MIN_AREA = 300  # börk göstergesi: bundan küçük krem lekeler (yay ucu, kol) sayılmaz (kaynak px²)

FX_ALPHA_MIN = 10  # bunun altındaki alfa toz sayılır (0..255)
FX_SPECK_MIN = 40  # bundan küçük ayrık bileşenler atılır (piksel)

BG_MIN = 244  # kenardan taşan "arka plan" eşiği (min kanal)
HOLE_MIN = 6  # bu boyuttan büyük kapalı beyaz boşluklar arka plan sayılır (holes=True)
GRID_PAD = 3  # ızgara çizgisi şeridi yarı genişliği (kaynak px)
RING = 3  # yumuşak kenar halkası (kaynak px)


SHADOW_CHROMA = 30  # yer gölgesi: düşük doygunluklu gri-kahve (toz ve karakter daha doygun)
SHADOW_MIN_V = 110  # gölge en az bu parlaklıkta (koyu yüz/gölgeli kıvrımlar korunur)
SHADOW_MIN_W = 30  # gölge lekesinin en az genişliği (kaynak px)
SHADOW_FLAT = 0.4  # yükseklik/genişlik üst sınırı (yassı elips)


def remove_shadows(rgb, alpha):
    """Yassı, düşük doygunluklu yer gölgesi lekelerini siler (alfa -> 0)."""
    chroma = rgb.max(2) - rgb.min(2)
    cm = (alpha > 0) & (chroma <= SHADOW_CHROMA) & (rgb.max(2) < 236) & (rgb.max(2) >= SHADOW_MIN_V)
    lab, n = ndi.label(cm, structure=np.ones((3, 3)))
    kill = np.zeros(cm.shape, bool)
    for i, (sy, sx) in enumerate(ndi.find_objects(lab)):
        w, h = sx.stop - sx.start, sy.stop - sy.start
        if w >= SHADOW_MIN_W and h <= SHADOW_FLAT * w:
            kill |= lab == (i + 1)
    kill = ndi.binary_dilation(kill, iterations=3)
    return np.where(kill, 0.0, alpha)


def load_alpha(path, holes=False, shadows=False, grid=None):
    """RGB kaynak -> (rgb float, alpha float 0..1, arka plan maskesi)."""
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    if grid:  # ızgara çizgileri: hücre sınırları boyunca ince şeritler arka plan (beyaz) yapılır
        gh, gw = rgb.shape[:2]
        for i in range(grid[0] + 1):
            x = int(round(i * gw / grid[0]))
            rgb[:, max(0, x - GRID_PAD):x + GRID_PAD + 1] = 255.0
        for j in range(grid[1] + 1):
            y = int(round(j * gh / grid[1]))
            rgb[max(0, y - GRID_PAD):y + GRID_PAD + 1, :] = 255.0
    mn = rgb.min(2)
    mx = rgb.max(2)
    bg_like = mn >= BG_MIN
    lab, _ = ndi.label(bg_like)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    edge = edge[edge != 0]
    bg = np.isin(lab, edge)
    if holes:  # figürün içinde kalan beyaz boşluklar (şal/kol arası) da arka plandır
        sz = ndi.sum(bg_like, lab, range(1, lab.max() + 1))
        bg |= np.isin(lab, [i + 1 for i in range(len(sz)) if sz[i] >= HOLE_MIN])
    near = ndi.binary_dilation(bg, iterations=RING) & ~bg
    d = np.maximum(254.0 - mn, 2.5 * (mx - mn))
    ring_a = np.clip((d - 6.0) / 34.0, 0.0, 1.0)
    alpha = np.ones(mn.shape, np.float32)
    alpha[bg] = 0.0
    alpha[near] = ring_a[near]
    alpha[alpha < 0.08] = 0.0
    # beyaz bulaşığını çöz: c = a*F + (1-a)*255
    a3 = np.maximum(alpha, 1e-3)[..., None]
    fixed = np.clip((rgb - 255.0 * (1.0 - a3)) / a3, 0, 255)
    rgb = np.where(near[..., None], fixed, rgb)
    if shadows:
        alpha = remove_shadows(rgb, alpha)
    return rgb, alpha


CHAIN_OPEN_R = 3  # zincir inceliği: bu yarıçaplı açma ince zinciri siler, gövde/topuz kalır
CHAIN_CORE_REL = 0.3  # açıldıktan sonra gövde sayılan bileşen: en büyüğün bu oranından büyük
CHAIN_KEEP = 6  # gövdeye bu kadar yakın (px) zincir/gri parça kalır (elin yanındaki kısa kütük)
CHAIN_CHROMA = 40  # zincir/topuz: düşük doygunluklu gri
CHAIN_MAX_V = 235  # beyaza yakın (arka plan bulaşığı) sayılmayan en büyük kanal


def _disk(r):
    y, x = np.ogrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r


def strip_chain(rgb, alpha):
    """Boyalı zinciri ve topuzu siler (Zincirci savurma kareleri; zinciri oyun çizer).
    Gövde = açmadan sonra büyük bileşenler; gövdeden CHAIN_KEEP px'ten uzak gri pikseller (+2 px halo) alfa 0 olur."""
    solid = alpha > 0.3
    opened = ndi.binary_opening(solid, structure=_disk(CHAIN_OPEN_R))
    lab, n = ndi.label(opened, structure=np.ones((3, 3)))
    if n == 0:
        return alpha
    sz = ndi.sum(opened, lab, range(1, n + 1))
    core = np.isin(lab, [i + 1 for i in range(n) if sz[i] >= CHAIN_CORE_REL * sz.max()])
    near = ndi.binary_dilation(core, structure=_disk(CHAIN_KEEP))
    chroma = rgb.max(2) - rgb.min(2)
    steel = (alpha > 0) & (chroma < CHAIN_CHROMA) & (rgb.max(2) < CHAIN_MAX_V)
    far = ndi.binary_dilation(steel & ~near, iterations=2) & ~near
    out = np.where(far, 0.0, alpha)
    lab2, n2 = ndi.label(out > 0.3, structure=np.ones((3, 3)))  # artakalan küçük kırıntılar
    sz2 = ndi.sum(out > 0.3, lab2, range(1, n2 + 1))
    keep = np.isin(lab2, [i + 1 for i in range(n2) if sz2[i] >= 300])
    return np.where(ndi.binary_dilation(keep, iterations=RING), out, 0.0)  # kenar halosu kalsın


def erase_block(rgb, alpha, box):
    """Kutudaki en büyük bileşeni (uçan taş bloğu) siler; slice_block ile aynı seçim."""
    x0, y0, x1, y1 = box
    a = alpha[y0:y1, x0:x1]
    lab, n = ndi.label(a > 0.3, structure=np.ones((3, 3)))
    if n == 0:
        return alpha
    sz = ndi.sum(a > 0.3, lab, range(1, n + 1))
    kill = ndi.binary_dilation(lab == (int(np.argmax(sz)) + 1), iterations=RING + 1)
    out = alpha.copy()
    out[y0:y1, x0:x1] = np.where(kill, 0.0, a)
    return out


def body_mask(rgb, alpha):
    """Kılıç (çelik gri) ve şal (turkuaz) hariç gövde pikselleri."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    chroma = rgb.max(2) - rgb.min(2)
    steel = (chroma < 16) & (rgb.max(2) < 232)
    teal = (r < 110) & (g > 140) & (b > 140)
    return (alpha > 0.5) & ~steel & ~teal


def turban_mask(rgb, alpha):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    chroma = rgb.max(2) - rgb.min(2)
    m = (r >= 200) & (g >= 185) & (b >= 140) & (chroma >= 14) & (chroma <= 70) & (r >= g) & (g >= b) & (alpha > 0.9)
    return ndi.binary_opening(m, iterations=2)


def band_mask(rgb, alpha):
    """Sarığın altın şeridi (Zincirci ölçek göstergesi)."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 150) & (g > 90) & (g < 190) & (b < 110) & (r - b > 80) & (alpha > 0.9)


def find_frames(alpha, cols, rows):
    """Her hücre için ana bileşen + yakın küçük parçalar. -> [bool maske]."""
    h, w = alpha.shape
    cw, ch = w / cols, h / rows
    solid = alpha > 0.3
    lab, n = ndi.label(solid, structure=np.ones((3, 3)))
    objs = ndi.find_objects(lab)
    sizes = ndi.sum(solid, lab, range(1, n + 1))
    cents = ndi.center_of_mass(solid, lab, range(1, n + 1))
    cell_of = []
    for cy, cx in cents:
        cell_of.append(min(rows - 1, int(cy // ch)) * cols + min(cols - 1, int(cx // cw)))
    mains = {}
    for i in range(n):
        if sizes[i] < 300:
            continue
        c = cell_of[i]
        if c not in mains or sizes[i] > sizes[mains[c]]:
            mains[c] = i
    assign = {c: [i] for c, i in mains.items()}
    for i in range(n):
        if i in mains.values() or sizes[i] < 12:
            continue
        sy, sx = objs[i]
        best, bd = None, 1e9
        for c, mi in mains.items():
            my, mx = objs[mi]
            dx = max(0, mx.start - sx.stop, sx.start - mx.stop)
            dy = max(0, my.start - sy.stop, sy.start - my.stop)
            dd = math.hypot(dx, dy)
            if dd < bd:
                best, bd = c, dd
        if best is not None and bd < 0.2 * max(cw, ch):
            assign[best].append(i)
    out = []
    for c in range(cols * rows):
        ids = assign.get(c)
        if not ids:
            raise SystemExit("hücre %d boş" % c)
        out.append(np.isin(lab, [i + 1 for i in ids]))
    return out


def analyse_sheet(path, cols, rows, holes=False, shadows=False, sc=None):
    sc = sc or {}
    rgb, alpha = load_alpha(path, holes, shadows, (cols, rows) if sc.get("grid") else None)
    if sc.get("strip_chain"):
        alpha = strip_chain(rgb, alpha)
    for box in sc.get("erase_blocks", []):
        alpha = erase_block(rgb, alpha, box)
    for x0, y0, x1, y1 in sc.get("erase_boxes", []):  # kutudaki her şey (taş + hız çizgileri)
        alpha = alpha.copy()
        alpha[y0:y1, x0:x1] = 0.0
    masks = find_frames(alpha, cols, rows)
    body = body_mask(rgb, alpha)
    turb = turban_mask(rgb, alpha)
    band = band_mask(rgb, alpha)
    frames = []
    for m in masks:
        ys, xs = np.nonzero(m)
        bm = body & m
        by, bx = np.nonzero(bm)
        top, bottom = by.min(), by.max()
        # sarık genişliği: en büyük krem bileşen
        tl, tn = ndi.label(turb & m)
        tw = 0
        if tn:
            sz = ndi.sum(turb & m, tl, range(1, tn + 1))
            tys, txs = np.nonzero(tl == (int(np.argmax(sz)) + 1))
            tw = txs.max() - txs.min() + 1
        bl, bn = ndi.label(band & m)
        band_a = float(np.sqrt(ndi.sum(band & m, bl, range(1, bn + 1)).max())) if bn else 0.0
        # börk (Okçu): en üstteki büyük krem bileşenin alanının kare kökü
        hat_a = 0.0
        if tn:
            best_top = None
            for k in range(1, tn + 1):
                if sz[k - 1] < HAT_MIN_AREA:
                    continue
                kt = np.nonzero(tl == k)[0].min()
                if best_top is None or kt < best_top:
                    best_top, hat_a = kt, float(np.sqrt(sz[k - 1]))
        sel = ys < ys.min() + CAP_BAND * (ys.max() - ys.min())
        cap_w = float(xs[sel].max() - xs[sel].min() + 1)
        frames.append(dict(
            cap_w=cap_w, band_a=band_a, hat_a=hat_a, mask=m, bbox=(xs.min(), ys.min(), xs.max() + 1, ys.max() + 1),
            top=top, bottom=bottom, bx=bx, by=by, turban_w=tw,
        ))
    return rgb, alpha, frames


def torso_x(f):
    h = f["bottom"] - f["top"]
    lo, hi = f["bottom"] - 0.70 * h, f["bottom"] - 0.45 * h
    sel = (f["by"] >= lo) & (f["by"] <= hi)
    xs = f["bx"][sel] if sel.any() else f["bx"]
    return float(np.median(xs))


def sheet_scales(cfg_char, data):
    """Sayfa başına ölçek (kaynak px -> oyun px)."""
    ref = cfg_char["ref"]
    fr = data[ref][2]
    ref_h = float(np.median([f["bottom"] - f["top"] + 1 for f in fr]))
    ref_scale = REF_HEIGHT_PX / ref_h
    ref_turban = float(np.median([f["turban_w"] for f in fr]))
    ref_cap = float(np.median([f["cap_w"] for f in fr]))
    scales = {}
    for name, cfg in cfg_char["sheets"].items():
        g = cfg["gauge"]
        frames = data[name][2]
        if g == "ref":
            s = ref_scale
        elif g == "band":  # sarık altın şeridi alanının kare kökü (ölçek göstergesi)
            ba = float(np.median([f["band_a"] for f in frames]))
            s = ref_scale * float(np.median([f["band_a"] for f in fr])) / ba
        elif g == "cap":  # taş şapka şeridi genişliği (medyan) bekleme ile aynı olacak şekilde
            s = ref_scale * ref_cap / float(np.median([f["cap_w"] for f in frames]))
        elif g == "turban":
            tw = float(np.median([f["turban_w"] for f in frames]))
            s = ref_scale * ref_turban / tw
        elif g == "hat":  # börk alanının kare kökü (medyan) bekleme ile aynı olacak şekilde
            ref_hat = float(np.median([f["hat_a"] for f in fr]))
            s = ref_scale * ref_hat / float(np.median([f["hat_a"] for f in frames]))
        else:
            hs = [frames[i]["bottom"] - frames[i]["top"] + 1 for i in g[1]]
            s = REF_HEIGHT_PX / float(np.median(hs))
        scales[name] = s * cfg.get("fix", 1.0)
    return scales


def anchors_for_sheet(cfg, frames, rows, cols, h_src):
    """Kare başına (ax, ay) kaynak pikselinde."""
    n = len(frames)
    ground = cfg.get("ground")
    ref_h = float(np.median([f["bottom"] - f["top"] + 1 for f in frames]))
    out = [None] * n
    for row in range(rows):
        idx = [row * cols + c for c in range(cols)]
        if ground is None:
            mx = max(frames[i]["bottom"] for i in idx)
            gr = [i for i in idx if frames[i]["bottom"] >= mx - 0.06 * ref_h]
        else:
            gr = [i for i in idx if i in ground]
        pool = gr if gr else idx
        base = max(frames[i]["bottom"] for i in pool) + 1
        for i in idx:
            ay = frames[i]["bottom"] + 1 if i in gr else base
            out[i] = (torso_x(frames[i]), float(ay))
    return out


def render_anim(rgb, alpha, frames, anchors, scale):
    """Bir animasyonun karelerini ortak tuvale koyar. -> [(RGBA Image, (ax, ay))]"""
    ext = []
    for f, (ax, ay) in zip(frames, anchors):
        x0, y0, x1, y1 = f["bbox"]
        ext.append((ax - x0, ay - y0, x1 - ax, ay - y1))
    # ay-y1 ≤ 0 olabilir (kare çapanın altına inmez) ama havada pozitif
    left = max(e[0] for e in ext)
    up = max(e[1] for e in ext)
    right = max(e[2] for e in ext)
    down = max(0.0, max(-e[3] for e in ext))
    cw = int(math.ceil(left * scale)) + int(math.ceil(right * scale)) + 2 * PAD
    chh = int(math.ceil(up * scale)) + int(math.ceil(down * scale)) + 2 * PAD
    anchor = (int(math.ceil(left * scale)) + PAD, int(math.ceil(up * scale)) + PAD)
    imgs = []
    for f, (ax, ay) in zip(frames, anchors):
        x0, y0, x1, y1 = f["bbox"]
        sub_rgb = rgb[y0:y1, x0:x1]
        sub_a = np.where(f["mask"][y0:y1, x0:x1] | (alpha[y0:y1, x0:x1] > 0), alpha[y0:y1, x0:x1], 0)
        sub_a = np.where(ndi.binary_dilation(f["mask"][y0:y1, x0:x1], iterations=RING + 1), sub_a, 0)
        pm = np.concatenate([sub_rgb * sub_a[..., None], sub_a[..., None] * 255.0], axis=2)
        chans = [Image.fromarray(pm[..., k].astype(np.float32)) for k in range(4)]
        nw = max(1, int(round((x1 - x0) * scale)))
        nh = max(1, int(round((y1 - y0) * scale)))
        rs = [np.asarray(c.resize((nw, nh), Image.LANCZOS)) for c in chans]
        a = np.clip(rs[3], 0, 255)
        col = np.stack(rs[:3], -1)
        col = np.where(a[..., None] > 0.5, col / np.maximum(a[..., None], 1e-3) * 255.0, 0)
        rgba = np.dstack([np.clip(col, 0, 255), a]).astype(np.uint8)
        piece = Image.fromarray(rgba)
        canvas = Image.new("RGBA", (cw, chh), (0, 0, 0, 0))
        px = anchor[0] - int(round((ax - x0) * scale))
        py = anchor[1] - int(round((ay - y0) * scale))
        canvas.paste(piece, (px, py))
        imgs.append((canvas, anchor))
    return imgs


def slice_fx(src, cfg):
    """Kılıç izi karelerini keser. -> (imgs [(RGBA Image, anchor)], ölçek)."""
    im = Image.open(os.path.join(src, cfg["sheet"] + ".webp")).convert("RGBA")
    arr = np.asarray(im).astype(np.float32)
    rgb, alpha = arr[..., :3], arr[..., 3] / 255.0
    alpha = np.where(alpha * 255.0 < FX_ALPHA_MIN, 0.0, alpha)
    lab, n = ndi.label(alpha > 0, structure=np.ones((3, 3)))
    if n:
        sz = ndi.sum(alpha > 0, lab, range(1, n + 1))
        keep = np.isin(lab, [i + 1 for i in range(n) if sz[i] >= FX_SPECK_MIN])
        alpha = np.where(keep, alpha, 0.0)
    h, w = alpha.shape
    cw = w // cfg["cols"]
    boxes = []
    for c in range(cfg["cols"]):
        ys, xs = np.nonzero(alpha[:, c * cw:(c + 1) * cw] > 0)
        boxes.append((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))  # hücre yerel koordinatı
    # çapa: tam hilalin en soldaki ucu (hücre yerel)
    fb = boxes[cfg["full"]]
    col = alpha[:, cfg["full"] * cw + fb[0]:cfg["full"] * cw + fb[0] + 4]
    ay_src = float(np.nonzero(col > 0)[0].mean())
    ax_src = float(fb[0])
    scale = cfg["length"] / float(fb[2] - fb[0])
    x0 = min(b[0] for b in boxes); y0 = min(b[1] for b in boxes)
    x1 = max(b[2] for b in boxes); y1 = max(b[3] for b in boxes)
    left = int(math.ceil((ax_src - x0) * scale)) + PAD
    up = int(math.ceil((ay_src - y0) * scale)) + PAD
    cvw = left + int(math.ceil((x1 - ax_src) * scale)) + PAD
    cvh = up + int(math.ceil((y1 - ay_src) * scale)) + PAD
    imgs = []
    for c in range(cfg["cols"]):
        bx0, by0, bx1, by1 = boxes[c]
        sl = slice(c * cw + bx0, c * cw + bx1)
        sub_a = alpha[by0:by1, sl]
        sub_rgb = rgb[by0:by1, sl]
        pm = np.concatenate([sub_rgb * sub_a[..., None], sub_a[..., None] * 255.0], axis=2)
        nw = max(1, int(round((bx1 - bx0) * scale)))
        nh = max(1, int(round((by1 - by0) * scale)))
        rs = [np.asarray(Image.fromarray(pm[..., k].astype(np.float32)).resize((nw, nh), Image.LANCZOS)) for k in range(4)]
        a = np.clip(rs[3], 0, 255)
        colr = np.stack(rs[:3], -1)
        colr = np.where(a[..., None] > 0.5, colr / np.maximum(a[..., None], 1e-3) * 255.0, 0)
        piece = Image.fromarray(np.dstack([np.clip(colr, 0, 255), a]).astype(np.uint8))
        canvas = Image.new("RGBA", (cvw, cvh), (0, 0, 0, 0))
        canvas.paste(piece, (left + int(round((bx0 - ax_src) * scale)), up + int(round((by0 - ay_src) * scale))))
        imgs.append((canvas, (left, up)))
    return imgs


def slice_block(src, cfg, scale, holes, shadows):
    """Kaynak karedeki uçan taş bloğunu keser (kutudaki en büyük bileşen). -> (RGBA Image, anchor)."""
    rgb, alpha = load_alpha(os.path.join(src, cfg["sheet"] + ".webp"), holes, shadows, (4, 3))
    x0, y0, x1, y1 = cfg["box"]
    a = alpha[y0:y1, x0:x1]
    lab, n = ndi.label(a > 0.3, structure=np.ones((3, 3)))
    sz = ndi.sum(a > 0.3, lab, range(1, n + 1))
    keep = ndi.binary_dilation(lab == (int(np.argmax(sz)) + 1), iterations=RING + 1)
    a = np.where(keep, a, 0.0)
    ys, xs = np.nonzero(a > 0)
    bx0, by0, bx1, by1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    sub_a = a[by0:by1, bx0:bx1]
    sub_rgb = rgb[y0:y1, x0:x1][by0:by1, bx0:bx1]
    pm = np.concatenate([sub_rgb * sub_a[..., None], sub_a[..., None] * 255.0], axis=2)
    nw = max(1, int(round((bx1 - bx0) * scale)))
    nh = max(1, int(round((by1 - by0) * scale)))
    rs = [np.asarray(Image.fromarray(pm[..., k].astype(np.float32)).resize((nw, nh), Image.LANCZOS)) for k in range(4)]
    al = np.clip(rs[3], 0, 255)
    col = np.stack(rs[:3], -1)
    col = np.where(al[..., None] > 0.5, col / np.maximum(al[..., None], 1e-3) * 255.0, 0)
    im = Image.fromarray(np.dstack([np.clip(col, 0, 255), al]).astype(np.uint8))
    return im, (nw / 2.0, nh / 2.0)


def contact_sheet(anims, path):
    """Tüm kareler yan yana, çapa noktası kırmızı çarpı; koyu zeminde."""
    rows = []
    for name, imgs in anims.items():
        h = imgs[0][0].height + 8
        w = sum(i.width + 8 for i, _ in imgs)
        row = Image.new("RGBA", (w, h), (40, 44, 56, 255))
        x = 4
        for im, (ax, ay) in imgs:
            row.alpha_composite(im, (x, 4))
            for k in range(-4, 5):
                for p in ((x + ax + k, 4 + ay), (x + ax, 4 + ay + k)):
                    if 0 <= p[0] < w and 0 <= p[1] < h:
                        row.putpixel(p, (255, 40, 40, 255))
            # zemin çizgisi
            for xx in range(x, x + im.width):
                row.putpixel((xx, 4 + ay), (80, 255, 120, 255))
            x += im.width + 8
        rows.append(row)
    W = max(r.width for r in rows)
    H = sum(r.height for r in rows)
    sheet = Image.new("RGBA", (W, H), (40, 44, 56, 255))
    y = 0
    for r in rows:
        sheet.alpha_composite(r, (0, y))
        y += r.height
    sheet.save(path)


def run(char, contact=None):
    cfg = CHARACTERS[char]
    src = os.path.join(ROOT, "art", "source", char)
    out = os.path.join(ROOT, "assets", "characters", char)
    os.makedirs(out, exist_ok=True)
    data = {}
    for name, sc in cfg["sheets"].items():
        data[name] = analyse_sheet(os.path.join(src, name + ".webp"), sc["cols"], sc["rows"], cfg.get("holes", False), cfg.get("shadows", False), sc)
    scales = sheet_scales(cfg, data)
    result = {"scale": round(float(scales[cfg["ref"]]), 6), "anims": {}}
    preview = {}
    for name, sc in cfg["sheets"].items():
        rgb, alpha, frames = data[name]
        anchors = anchors_for_sheet(sc, frames, sc["rows"], sc["cols"], rgb.shape[0])
        print("%-14s ölçek %.4f" % (name, scales[name]))
        for anim, first, count in sc["anims"]:
            fr = frames[first:first + count]
            an = anchors[first:first + count]
            imgs = render_anim(rgb, alpha, fr, an, scales[name])
            entries = []
            hands = sc.get("hands") if sc["anims"][0][0] == anim else None  # kaynak sayfa pikseli; yalnızca ilk klip
            for i, (im, anc) in enumerate(imgs):
                fn = "%s_%d.png" % (anim, i)
                im.save(os.path.join(out, fn), optimize=True)
                e = {"file": fn, "anchor": [anc[0], anc[1]]}
                if hands:  # elin dokudaki konumu (zincir buradan çıkar)
                    hx, hy = hands[first + i]
                    e["hand"] = [round(anc[0] + (hx - an[i][0]) * scales[name], 1), round(anc[1] + (hy - an[i][1]) * scales[name], 1)]
                entries.append(e)
            result["anims"][anim] = entries
            preview[anim] = imgs
            print("  %-7s %d kare, tuval %dx%d" % (anim, len(imgs), imgs[0][0].width, imgs[0][0].height))
    fx = cfg.get("fx")
    blk = cfg.get("block")
    if blk:
        os.makedirs(os.path.join(out, "fx"), exist_ok=True)
        # blok, sayfanın elle ölçek düzeltmesinden etkilenmez (mermi boyu aynı kalsın)
        blk_scale = scales[blk["sheet"]] / cfg["sheets"][blk["sheet"]].get("fix", 1.0)
        im, anc = slice_block(src, blk, blk_scale, cfg.get("holes", False), cfg.get("shadows", False))
        fn = "fx/%s.png" % blk["name"]
        im.save(os.path.join(out, fn), optimize=True)
        result["fx"] = {blk["name"]: [{"file": fn, "anchor": [anc[0], anc[1]]}]}
        print("  blok %s: %dx%d" % (blk["name"], im.width, im.height))
    if fx:
        os.makedirs(os.path.join(out, "fx"), exist_ok=True)
        fimgs = slice_fx(src, fx)
        result.setdefault("fx", {}).update({fx["name"]: [], fx["name"] + "_length": fx["length"]})
        for i, (im, anc) in enumerate(fimgs):
            fn = "fx/%s_%d.png" % (fx["name"], i)
            im.save(os.path.join(out, fn), optimize=True)
            result["fx"][fx["name"]].append({"file": fn, "anchor": [anc[0], anc[1]]})
        preview["fx_" + fx["name"]] = fimgs
        print("  fx %s: %d kare, tuval %dx%d" % (fx["name"], len(fimgs), fimgs[0][0].width, fimgs[0][0].height))
    with open(os.path.join(out, "frames.json"), "w", encoding="utf-8", newline="\n") as fh:
        # kare başına tek satır (okunur fark)
        lines = ["{", ' "scale": %s,' % result["scale"], ' "anims": {']
        names = list(result["anims"])
        for k, an in enumerate(names):
            lines.append('  "%s": [' % an)
            es = result["anims"][an]
            for j, e in enumerate(es):
                lines.append("   %s%s" % (json.dumps(e), "," if j < len(es) - 1 else ""))
            lines.append("  ]" + ("," if k < len(names) - 1 else ""))
        lines += [" }" + ("," if "fx" in result else "")]
        if "fx" in result:
            fxd = result["fx"]
            lines.append(' "fx": {')
            ks = list(fxd)
            for k, key in enumerate(ks):
                tail = "," if k < len(ks) - 1 else ""
                if isinstance(fxd[key], list):
                    lines.append('  "%s": [' % key)
                    for j, e in enumerate(fxd[key]):
                        lines.append("   %s%s" % (json.dumps(e), "," if j < len(fxd[key]) - 1 else ""))
                    lines.append("  ]" + tail)
                else:
                    lines.append('  "%s": %s%s' % (key, json.dumps(fxd[key]), tail))
            lines.append(" }")
        lines.append("}")
        fh.write("\n".join(lines) + "\n")
    if contact:
        contact_sheet(preview, contact)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:]]
    contact = None
    if "--contact" in args:
        k = args.index("--contact")
        contact = args[k + 1]
        del args[k:k + 2]
    if not args or args[0] not in CHARACTERS:
        raise SystemExit("kullanım: slice_sprites.py <%s> [--contact out.png]" % "|".join(CHARACTERS))
    run(args[0], contact)
