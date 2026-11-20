# Çizimli Kılıççı ve 1,75× Karakter Ölçeği — Uygulama Planı (Plan 2b)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development. Steps use checkbox (`- [ ]`).

**Goal:** Kılıççı'yı kullanıcının verdiği boyalı kare kare çizimlerle oynatmak, takım rengini şal + ayak halkasıyla göstermek, tüm karakterleri (görüntü + kurallar) 1,75× büyütmek ve arena_02'yi büyük karakterlere göre yeniden yerleştirmek.

**Architecture:** Kaynak sayfalar `art/source/blade/*.webp` → Python dilimleme aracı (`tools/slice_sprites.py`, PIL+numpy) → `assets/characters/blade/*.png` + `frames.json` (her kare için ayak/gövde çapası). Görüntüde `SpriteView` (Node2D, Sprite2D) çizimi olan karakterler için `RigView` yerine kullanılır. Ölçek tek sabit: `Tuning.CHAR_SCALE = 1.75`; karakterle ilgili mesafe/hız/ivme değerleri bununla çarpılır (süreler değişmez → zıplama yüksekliği ve menziller 1,75×, zamanlama aynı).

**Spec:** Kullanıcı onayı sohbette (2026-11-21): çizimler kabul, %75 büyütme, şal takım rengine boyanır + ayak altında takım halkası, diğer iki karakter çizim gelene kadar silüet (1,75×), harita yeniden yerleştirilir. Üst belgeler: `docs/tasarim/2026-11-20-profesyonel-gorunum.md`.

## Global Constraints
- Plan 1/2 kısıtları geçerli (sim düğümsüz, sayılar Tuning/CharacterDefs'te, süreler saniye, 60 Hz, testler `bash tools/run_tests.sh`, SCRIPT ERROR = başarısız, LF satır sonları).
- `Tuning.CHAR_SCALE = 1.75`. Gövde boyutları (ölçek sonrası, tam sayıya yuvarlanmış): blade 38×77, chain 35×84, earth 63×70.
- Kaynak sayfa eşlemesi (dosya → hareket, kare, ızgara): `run_jump_4x4` → run 0–7, jump 8–15 (4×4); `lunge_3x2` 6; `fall_4x1` 4; `idle_4x1` 4; `combo1_3x2` 6; `combo2_3x2` 6; `combo3_3x2` 6; `dash_4x1` 4. 6 karelik saldırılar: kare 0–1 hazırlık, 2–3 vuruş anı, 4–5 toparlanma.
- Görsel yükseklik: bekleme karesinin tam figürü (sarık tepesi → ayak) oyunda ≈ 100 px.
- Takım: şalın turkuaz pikselleri takım vurgu rengine çevrilir (mavi `#7fb2ff`→ daha doygun mavi uygun, kırmızı `#ff9aa6`→ kırmızı; geliştirici doygun ton seçebilir); ayak altında takım gövde renginde ince elips halka.

## Review Focus
1. **Arka plan silme sarığı yemesin:** krem/beyaz sarık ve açık kılıç izi korunmalı → Task 1 görsel kontrol + `test_frames_json_complete`.
2. **Kare hizası:** animasyon boyunca karakter yerinde zıplamamalı (ayak çizgisi ve gövde merkezi sabit) → Task 1 önizleme ekran görüntüsü.
3. **Ölçekten sonra harita:** hiçbir karakter doğma noktasında gömülü doğmamalı, tüm katlara ulaşılabilmeli → Task 2 testleri.
4. **Saldırı yönü:** çizim, saldırı sırasında nişan yönüne dönmeli (mevcut `AnimSelect.visual_facing`) → Task 3.
5. **Silüet karakterler ve çizimli karakter aynı ölçekte** okunmalı → Task 3 ekran görüntüsü.

---

### Task 1: Kare dilimleme aracı ve Kılıççı kareleri
**Files:** Create `tools/slice_sprites.py`, `assets/characters/blade/<anim>_<i>.png`, `assets/characters/blade/frames.json`, `tests/test_sprite_frames.gd`.
**Interfaces:** `python tools/slice_sprites.py blade` üretir. `frames.json`: `{"scale": float (kaynak px → oyun px), "anims": {"idle": [{"file": "idle_0.png", "anchor": [x, y]}...], "run": [...8], "jump": [...8], "fall": [...4], "dash": [...4], "combo1": [...6], "combo2": [...6], "combo3": [...6], "lunge": [...6]}}` — `anchor` = PNG içinde ayak-orta noktası (piksel), PNG'ler zaten oyun ölçeğinde (bekleme figürü ≈100 px yüksek). Arka plan: kenardan taşma dolgu (beyaza yakınlık eşiği), kenar yumuşatma; iç beyazlar (sarık) korunur. Kare bulma: ızgara hücreleri + hücre içinde bağlı bileşen; ayak çizgisi = satırdaki yere basan karelerin en alt noktası (havadaki kareler aynı satır çizgisine göre); yatay çapa = gövde bandındaki (figürün %45–70 yüksekliği) piksellerin medyan x'i.
- [ ] Test: `test_frames_json_complete` (tüm animasyonlar ve kare sayıları var, dosyalar yüklenebilir, her PNG'de alfa var, bekleme karesi yüksekliği 90–110).
- [ ] Aracı yaz, çalıştır, PNG'leri commit et. Tüm kareleri bir kontrol görselinde yan yana (çapa noktası işaretli) üretip Read ile bak; sarık ve kılıç sağlam, karakter kareler arasında yerinde.
- [ ] Commit `feat: Kılıççı çizim kareleri ve dilimleme aracı`

### Task 2: 1,75× karakter ölçeği ve arena_02 yeniden yerleşim
**Files:** Modify `sim/tuning.gd`, `sim/character_defs.gd`, ilgili testler, `maps/arena_02.txt`, `tests/test_arena_02.gd`.
- `CHAR_SCALE` ile çarpılır: body_size; RUN hızları; JUMP_VELOCITY, GRAVITY, MAX_FALL, GROUND/AIR_ACCEL; DASH_SPEED; PAD_VELOCITY; FLAG_PICKUP_RADIUS; tüm menzil/mesafe/mermi hızı/yarıçap/duvar boyutu/wall_gap/lunge_distance/hook_stop_gap/hook_pull_speed değerleri. Süreler ve hasar değişmez. Tercihen sabit tanımında `X * CHAR_SCALE` olarak (tek yerden geri alınabilir).
- Testler: sabit piksel varsayan testleri ölçeğe bağla; yeni `test_char_scale_applied` (gövde boyutları Global Constraints değerleri, zıplama yüksekliği ≈ eskinin 1,75 katı).
- arena_02: 100×34 (genişlik aynı), katlar arası dikey ≥ 5 karo, yatay boşluk ≤ 10 karo (yeni zıplama ile ulaşılabilir — erişilebilirlik testini yeni hareket değerlerine göre güncelle), doğma noktası üstünde ≥ 3 karo boşluk, üç rota korunur, ≥4 tek yönlü, ≥2 ped, simetri.
- [ ] Testler → FAIL → uygula → PASS + duman. Ekran görüntüsü al, bak. Commit `feat: karakterler 1,75× ve arena_02 yeniden yerleşim`.

### Task 3: Çizimli karakter görüntüsü (SpriteView), şal rengi, ayak halkası
**Files:** Create `game/sprite/sprite_set.gd` (frames.json yükler; `frame_for(name, u) -> {texture, anchor}`), `game/sprite/sprite_view.gd` (Node2D: Sprite2D + şal renk shader'ı + ayak halkası; `setup(set, team)`, `apply(name, u, facing)`, `set_flash(k)`, `bone_global_position(&"hand")` → kılıç eli için kare başına yaklaşık nokta ya da gövde önü), `game/sprite/team_scarf.gdshader`; Modify `game/world_view.gd` (char_id için sprite set varsa SpriteView, yoksa RigView), `game/characters/character_rigs.gd` (rig'ler 1,75×: RigView ölçeği), `game/rig/rig_preview.gd` (blade için sprite gösterebilir); tests `tests/test_sprite_set.gd`.
- Animasyon eşleme: idle/run/fall/dash doğrudan; jump: yükselişte jump karelerinin 1–4'ü (`u` dikey hıza göre), düşüşte fall döngüsü; saldırı `<anim>_<windup|active|recovery>` → 6 karenin 0–1/2–3/4–5'i `u` ile; ölüm dağılması çizimli karakterde: çizimin kopyası sönerek dağılır (basit: parçalara bölmeden küçülüp sönen 3–4 kopya).
- Şal shader'ı: turkuaz ton aralığındaki pikselleri (hue ≈ 170–195°, doygunluk > 0.35) takım rengine çevirir, parlaklığı korur; flash için beyaza karışım.
- [ ] Testler (`test_frame_mapping` — her klip adı doğru kareye; `test_unknown_falls_back_idle`) → FAIL → uygula → PASS + duman. `main.tscn` ve önizleme ekran görüntüleri; mavi ve kırmızı Kılıççı ayırt ediliyor, boyut doğru, saldırıda yön doğru. Commit `feat: çizimli Kılıççı görüntüsü, takım şalı ve ayak halkası`.
