# Profesyonel Görünüm ve Dövüş Hissi — Uygulama Planı (Plan 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Hızlı saldırı evreleri, akışı kesmeyen isabet geri bildirimi, karaktere özgü gövdeler, takım renkli silüet karakterler (parçalı iskelet animasyonu) ve yeni bir harita ile oyunu profesyonel görünüme kavuşturmak.

**Architecture:** Kurallar `sim/`'de kalır (düğümsüz, deterministik): saldırı evreleri `Fighter` alanları + `Combat`, yavaşlama, karaktere özgü `body_size`, tek yönlü platform ve zıplama pedi. Görüntü `game/`'de: veriyle tanımlı çokgen parçalar + poz anahtar kareleri (`game/rig/`), karakter verileri (`game/characters/`), animasyon seçimi dövüşçü durumundan, efektler olaylardan.

**Tech Stack:** Godot 4.7.2 (GDScript), mevcut test çalıştırıcı (`bash tools/run_tests.sh`).

**Spec:** `docs/tasarim/2026-11-20-profesyonel-gorunum.md` (üst belge: `docs/tasarim/2026-11-20-oyun-tasarimi.md`; araştırma: `docs/arastirma/2026-11-20-karakter-arastirmasi.md`)

## Global Constraints

- Plan 1 kısıtları geçerli: `sim/` düğüm/Input/sahne ağacı kullanmaz; oyun sayıları `sim/tuning.gd` ve `sim/character_defs.gd`'de; 60 Hz sabit adım; hiçbir kod/test 60'ı veya kare sayısını yazmaz (`ticks(seconds)`); testler `bash tools/run_tests.sh` ile, SCRIPT ERROR = başarısız.
- Görüntü sabitleri (renk, efekt süresi, poz açıları) `game/` altında adlandırılmış sabit/veri olarak durur.
- Renkler: mavi takım gövde `#2f4f8f`, vurgu `#7fb2ff`; kırmızı takım gövde `#8f2f3a`, vurgu `#ff9aa6`. Silüetler ekrandaki en koyu öğe.
- Savrulma yok, donma yok, sendeleme yok; isabet = yavaşlama (`HIT_SLOW_TIME=0.2`, `HIT_SLOW_MULT=0.7`) + parlama + kıvılcım + mevcut sarsıntı.
- Maç: `MATCH_TIME=120`, `OVERTIME_TIME=30`, `CAPTURES_TO_WIN=3`, `RESPAWN_TIME=2.0`.
- Gövde boyutları: blade `Vector2(22,44)`, chain `Vector2(20,48)`, earth `Vector2(36,40)`.
- Saldırı evre süreleri (sn, hazırlık/vuruş/toparlanma): combo 0.05/0.06/0.08 · lunge 0.06/`lunge_time`/0.10 · swing 0.08/0.08/0.14 · hook 0.08/0/0.12 · rock 0.10/0/0.12 · wall 0.12/0/0.14.
- Karakterler özgün; dosya/arayüzde başka eserlerin karakter adları geçmez.
- Duman testi: `"$G" --headless --path . --quit-after 600` çıktısında SCRIPT ERROR / ERROR / WARNING yok. Ekran görüntüsü: `"$G" --path . -s res://tools/screenshot.gd -- <sahne> <çıktı.png> <kare>` (pencere açar; Task 5'te eklenir). `G=/c/Users/HateM/AppData/Local/Programs/Godot/Godot_v4.7.2-stable_win64_console.exe`.

## Review Focus

1. **Evre ortasında iptal:** hazırlıkta dash ya da ölüm saldırıyı iptal edince evre/hit listesi takılı kalmamalı, sonraki saldırı normal çalışmalı → Task 2 `test_dash_cancel_then_next_attack_works`, `test_death_cancels_windup_no_projectile`.
2. **Tek yönlü platform ve hızlı hareket:** aşağı dash ya da kanca çekişi platformdan geçirmemeli (aşağı+zıpla dışında) → Task 4 `test_down_dash_lands_on_one_way`, `test_pull_does_not_pass_one_way_downward`.
3. **Eksik/aralık dışı animasyon:** bilinmeyen animasyon adı ya da `u` 0..1 dışı çökmemeli, bekleme pozuna düşmeli → Task 5 `test_unknown_clip_falls_back`, `test_u_clamped`.
4. **Geniş gövde ve doğma noktaları:** 36 px genişliğindeki Toprakçı hiçbir doğma noktasında duvara gömülü doğmamalı → Task 4 `test_all_bodies_spawn_free_on_arena_02`.
5. **Karakter değişince görüntü:** F1–F3 ile değişen karakterin eski iskeleti ekranda kalmamalı → Task 9 elle kontrol + `test_rig_cache_rebuilds_on_char_change`.

---

## Dosya yapısı

```
sim/tuning.gd, sim/character_defs.gd     # yeni sabitler, body_size, evre süreleri
sim/fighter.gd                           # body size, saldırı evre alanları, yavaşlama, düşme
sim/combat.gd                            # saldırı evreleri
sim/world.gd                             # knockback kaldırma, hit olayına pos/kind
sim/map_data.gd, sim/grid_physics.gd     # tek yönlü platform, ped
maps/arena_02.txt                        # yeni harita
game/rig/rig_def.gd                      # RigDef: kemikler, parçalar, klipler
game/rig/anim_clip.gd                    # AnimClip: anahtar kareler + örnekleme
game/rig/anim_select.gd                  # AnimSelect: Fighter durumu -> klip + u
game/rig/rig_view.gd                     # RigView (Node2D): Polygon2D hiyerarşisi
game/rig/rig_preview.tscn/.gd            # tüm karakter ve klipleri ızgarada gösterir
game/characters/character_rigs.gd        # CharacterRigs.get_rig(char_id)
game/characters/blade_rig.gd, earth_rig.gd, chain_rig.gd
game/palette.gd                          # Palette: tüm görüntü renkleri
game/world_view.gd, game/hud.gd, game/main.gd
tools/screenshot.gd                      # sahne ekran görüntüsü aracı
```

---

### Task 1: Tempo ve karaktere özgü gövdeler

**Files:** Modify `sim/tuning.gd`, `sim/character_defs.gd`, `sim/fighter.gd`, `sim/combat.gd`, `sim/ctf_rules.gd` (gerekirse), `game/world_view.gd`, `game/render_interp.gd`(gerekirse), testler. Test: `tests/test_body_size.gd`.

**Interfaces:**
- Produces: `CharacterDefs` her def'te `"body_size": Vector2`; `Fighter.size() -> Vector2` (def.body_size); `Fighter.rect()`, `center()`, `move_box` çağrısı `size()` kullanır. `Tuning.FIGHTER_SIZE` sim'de artık kullanılmaz (sabit silinir; test ve görüntü `f.size()` kullanır).
- Tempo sabitleri Global Constraints'teki değerlere.

- [ ] **Step 1: Testler** (`tests/test_body_size.gd`): `test_sizes_per_character` (blade 22×44, chain 20×48, earth 36×40, `f.rect().size == f.size()`); `test_earth_collides_with_its_width` (Toprakçı sağa duvara yürür → sağ kenarı duvar kenarında, `pos.x + 18`); `test_tempo_constants` (`MATCH_TIME==120`, `RESPAWN_TIME==2.0`, `OVERTIME_TIME==30`). Mevcut testlerde `Tuning.FIGHTER_SIZE` ve 3 sn'lik doğma varsayımı geçen yerleri `f.size()` / `Tuning.RESPAWN_TIME` cinsinden güncelle (davranış değişikliği bilinçli).
- [ ] **Step 2:** Çalıştır → FAIL. **Step 3:** Uygula. **Step 4:** tüm suite PASS + duman testi.
- [ ] **Step 5: Commit** `feat: maç temposu ve karaktere özgü gövde boyutları`

---

### Task 2: Saldırı evreleri

**Files:** Modify `sim/fighter.gd`, `sim/combat.gd`, `sim/world.gd`, `sim/character_defs.gd`; tests `tests/test_attack_phases.gd` + mevcut combat testlerinin güncellenmesi.

**Interfaces:**
- Consumes: Task 1 `Fighter.size()`.
- Produces (`Fighter` alanları): `attack_kind: StringName` (`&""` yok; `&"combo" &"lunge" &"swing" &"hook" &"rock" &"wall"`), `attack_phase: int` (`Combat.PHASE_NONE=0, PHASE_WINDUP=1, PHASE_ACTIVE=2, PHASE_RECOVERY=3`), `attack_t: float` (o evrede geçen süre), `attack_aim: Vector2`, `attack_step: int` (kombo vuruş indeksi), `attack_hit_ids: Array[int]`, `attack_buffer: float` (sıradaki saldırı tamponu).
- `CharacterDefs`: her saldırı için `"<kind>_windup"`, `"<kind>_active"`, `"<kind>_recovery"` (Global Constraints değerleri; lunge_active yoksa `lunge_time` kullanılır).
- `static func Combat.phase_duration(f: Fighter, kind: StringName, phase: int) -> float`.
- `static func Combat.step_attack(world: World, f: Fighter, dt: float) -> void` — `handle_input` içinden çağrılır; evreyi ilerletir, geçişlerde iş yapar.
- `Fighter.cancel_attack() -> void` (evre/hit listesini sıfırlar; bekleme süresi geri verilmez).
- Olaylar: saldırı başlarken `{"type":"attack_start","source":id,"kind":kind,"dir":aim}`; vuruş anı başlarken mevcut `{"type":"attack", ...}` (görüntü yay efekti buna bağlı).
- Kurallar (spec §5.1): saldırı başlarken bekleme süresi başlar; hazırlıkta hasar yok; vuruş anında her rakip en fazla bir kez (`attack_hit_ids`), alan o anki konumdan ve `attack_aim`'den; mermi/duvar hazırlık bitince doğar (active=0 → doğrudan toparlanmaya); atılma hazırlık bitince başlar ve vuruş anı `lunge_time` sürer; dash başlatmak hazırlık veya toparlanmadaki saldırıyı iptal eder (vuruş anını iptal etmez; vuruş anında dash girdisi yok sayılmaz, saldırı devam eder ve dash yine başlar); ölüm/yeniden doğma iptal eder; saldırı sürerken basılan saldırı `ATTACK_BUFFER_TIME=0.15` sn tamponlanır, toparlanma bitince başlar; `combo_window` toparlanma bitince sayılmaya başlar; hareket saldırı boyunca serbest.

- [ ] **Step 1: Testler** (`tests/test_attack_phases.gd`, `CombatTestCase` ile): `test_windup_deals_no_damage` (kombo bas, 1 adım → hp 100); `test_active_hits_once` (vuruş anı boyunca rakip tek kez hasar alır: 90); `test_rock_spawns_after_windup` (0.05 sn'de mermi yok, 0.11 sn'de var); `test_lunge_starts_after_windup`; `test_dash_cancel_then_next_attack_works` (hazırlıkta dash → hasar yok, `attack_phase==0`; bekleme bitince sonraki saldırı isabet eder); `test_death_cancels_windup_no_projectile`; `test_buffered_combo_hit` (toparlanmada basılan ikinci vuruş tamponlanır ve isabet eder: 90→80); `test_move_during_attack` (saldırı boyunca `move=(1,0)` ile x artar); `test_attack_events` (`attack_start` hemen, `attack` vuruş anında). Mevcut combat testlerini evreleri bekleyecek şekilde güncelle (örn. `run(phase süresi)` eklenerek); beklenen hasar değerleri değişmez.
- [ ] **Step 2:** FAIL. **Step 3:** Uygula. **Step 4:** suite PASS + duman. **Step 5: Commit** `feat: saldırı evreleri (hazırlık, vuruş anı, toparlanma)`

---

### Task 3: Akışı kesmeyen isabet

**Files:** Modify `sim/world.gd`, `sim/fighter.gd`, `sim/tuning.gd`, `sim/combat.gd`; test `tests/test_hit_feedback.gd`.

**Interfaces:**
- `World.apply_damage(target, amount, source, dir, kind := &"", hit_pos := Vector2.INF)` — savrulma yok (`Tuning.KNOCKBACK` silinir); `target.slow_timer = HIT_SLOW_TIME`; `hit` olayı `"pos"` (verilmezse hedef merkezi) ve `"kind"` taşır. Combat tüm çağrılarda kind ve isabet noktasını verir (melee: hedef merkezi; mermi: mermi konumu).
- `Fighter.slow_timer: float`; `run_speed()` yavaşlarken `× HIT_SLOW_MULT`; dash/zıplama/çekiş/atılma etkilenmez; spawn sıfırlar.

- [ ] **Step 1: Testler:** `test_no_knockback` (isabet sonrası hız değişmez); `test_hit_slows_run` (0.1 sn sonra hız ≈ `run_speed×0.7`, 0.3 sn sonra normal); `test_slow_refreshes_not_stacks`; `test_dash_not_slowed`; `test_hit_event_has_pos_and_kind` (kaya isabetinde `kind=="rock"`, pos mermi konumuna yakın).
- [ ] **Step 2–4:** FAIL → uygula → PASS. **Step 5: Commit** `feat: savrulmasız isabet, kısa yavaşlama, isabet olayı ayrıntıları`

---

### Task 4: Tek yönlü platform, zıplama pedi, arena_02

**Files:** Modify `sim/map_data.gd`, `sim/grid_physics.gd`, `sim/fighter.gd`, `sim/tuning.gd`, `sim/combat.gd` (gerekirse), `game/main.gd` (harita adı); Create `maps/arena_02.txt`; tests `tests/test_one_way_and_pads.gd`, `tests/test_arena_02.gd`.

**Interfaces:**
- `MapData`: karakterler `-` tek yönlü, `^` ped; `tile_at(cx, cy) -> int` (`MapData.EMPTY=0, SOLID=1, ONE_WAY=2, PAD=3`); `is_solid` yalnızca SOLID ve PAD için true (ped katı bir karodur); `is_one_way(cx, cy) -> bool`.
- `GridPhysics.move_box(map, pos, size, vel, dt, blockers := [], use_one_way := true) -> MoveResult` — tek yönlü karo yalnızca aşağı harekette ve kutunun alt kenarı adım başında karo üst kenarının üstünde/aynı hizadaysa engeller. `MoveResult.on_pad: bool` (zemin karosu ped).
- `Fighter`: `drop_timer: float`; yerde tek yönlü platformdayken `jump` + `move.y > 0.5` → `drop_timer = DROP_THROUGH_TIME (0.2)`, zıplama yok; drop_timer > 0 iken `use_one_way=false`. Pede inince `vel.y = -PAD_VELOCITY (1100)`, `jumps_left = MAX_JUMPS`.
- Mermiler ve görüş hattı tek yönlü karoyu katı saymaz.
- `maps/arena_02.txt`: 100×28, kenarlar kapalı, ayna simetrik (B↔R, b↔r), takım başına 3 doğma noktası, üsler zeminde, üç rota (alt/orta/üst), en az 4 tek yönlü platform ve 2 ped (simetrik), üslerin arkası duvar. Platform araları: yatay ≤ 7, dikey ≤ 5 karo. `game/main.gd` oyunu `arena_02` ile açar.

- [ ] **Step 1: Testler:** `test_one_way_pass_from_below`; `test_one_way_land_from_above`; `test_drop_through_with_down_jump`; `test_down_dash_lands_on_one_way`; `test_pull_does_not_pass_one_way_downward`; `test_rock_passes_one_way`; `test_pad_launches_and_resets_jumps`; arena_02: `test_enclosed_symmetric`, `test_spawns_and_bases_on_floor`, `test_has_one_way_and_pads`, `test_all_bodies_spawn_free_on_arena_02` (üç gövde boyutu da her doğma noktasında katıya gömülü değil).
- [ ] **Step 2–4:** FAIL → uygula → PASS + duman. **Step 5: Commit** `feat: tek yönlü platform, zıplama pedi ve arena_02`

---

### Task 5: İskelet animasyon altyapısı + önizleme + ekran görüntüsü aracı

**Files:** Create `game/rig/rig_def.gd`, `game/rig/anim_clip.gd`, `game/rig/anim_select.gd`, `game/rig/rig_view.gd`, `game/rig/rig_preview.tscn`, `game/rig/rig_preview.gd`, `game/characters/character_rigs.gd`, `game/characters/placeholder_rig.gd`, `tools/screenshot.gd`; tests `tests/test_anim_clip.gd`, `tests/test_anim_select.gd`, `tests/test_rig_defs.gd`.

**Interfaces:**
- `class_name AnimClip extends RefCounted` (Node yok): `loop: bool`, `length: float` (döngüde sn), `keys: Array` = `[{"t": float 0..1, "pose": {bone: StringName -> rot_deg: float  veya  {"rot": deg, "off": Vector2}}, "ease": "linear"|"in"|"out"|"inout"}]`. `func sample(u: float) -> Dictionary` → `{bone: {"rot": rad, "off": Vector2}}`; u 0..1'e kırpılır; anahtarda olmayan kemik 0/ZERO; anahtarlar arası seçilen ease ile.
- `class_name RigDef extends RefCounted`: `bones: Array` = `[{"name", "parent" (&"" kök), "pos": Vector2 (ebeveyn pivotuna göre), "z": int}]`, `parts: Array` = `[{"bone", "points": PackedVector2Array (kemik yerel), "color": "body"|"accent"|"light", "z": int}]`, `clips: Dictionary` (ad → AnimClip), `body_size: Vector2`. `func clip(name: String) -> AnimClip` — yoksa `"idle"`; `func validate() -> Array[String]` (hata listesi: bilinmeyen ebeveyn/kemik, eksik zorunlu klip, boş çokgen).
- Zorunlu klipler: `idle run jump fall dash` + karakterin her saldırısı için `<anim>_windup <anim>_active <anim>_recovery`; anim adları: blade `combo1 combo2 combo3 lunge`; chain `swing hook`; earth `rock wall`.
- `class_name AnimSelect extends RefCounted`: `static func select(f: Fighter, time: float) -> Dictionary {"name": String, "u": float}` — sıra: ölü → `""`; saldırı evresi → `"<anim>_<windup|active|recovery>"`, `u = attack_t / evre süresi` (kombo `attack_step`→`combo1..3`); dash/çekiş/atılma dışı dash → `"dash"`; havada `vel.y<0` → `"jump"`, değilse `"fall"`; `|vel.x|>20` → `"run"`, u koşu döngüsü mesafeye bağlı (`fmod(abs(pos.x)/RUN_STRIDE,1)`, `RUN_STRIDE` karaktere göre RigDef'te opsiyonel, yoksa 90); yoksa `"idle"`, u zamana bağlı.
- `class_name RigView extends Node2D`: `setup(rig: RigDef, team: int)` — her kemik için Node2D, her parça için Polygon2D (renk: body=takım gövde, accent=takım vurgu, light=`Palette.LIGHT`); `apply(pose: Dictionary, facing: int)` (facing=-1 → yatay ayna); `set_flash(k: float)` (0..1, gövdeyi açık renge karıştırır); `bone_global_position(bone: StringName) -> Vector2`.
- `class_name CharacterRigs`: `static func get_rig(char_id: StringName) -> RigDef` (önbellekli). Bu görevde üç karakter de `placeholder_rig.gd`'deki basit bir iskeleti kullanır (Task 6–8 değiştirir).
- `game/palette.gd` `class_name Palette`: takım renkleri (Global Constraints), `LIGHT`, arka plan/zemin renkleri (Task 10 doldurur).
- `tools/screenshot.gd` (`extends SceneTree`): kullanıcı argümanları `<sahne yolu> <çıktı png> [kare=60]`; sahneyi kurar, N kare bekler, görüntüyü kaydeder, çıkar.
- `rig_preview`: üç karakteri iki takım renginde, tüm klipleri ızgarada döngüyle oynatır, her hücrenin altında klip adı.

- [ ] **Step 1: Testler:** `test_sample_interpolates`; `test_u_clamped`; `test_missing_bone_is_rest`; `test_ease_modes_monotonic`; `test_unknown_clip_falls_back`; AnimSelect: `test_idle_run_jump_fall_dash`, `test_attack_phase_mapping` (kombo adım 1 hazırlık → `"combo2_windup"`, u yarıda ≈0.5), `test_dead_returns_empty`; `test_rig_defs.gd`: `test_all_rigs_validate` (üç karakter `validate()` boş).
- [ ] **Step 2–4:** FAIL → uygula → PASS. Ekran görüntüsü: `"$G" --path . -s res://tools/screenshot.gd -- res://game/rig/rig_preview.tscn <scratch>/preview.png 90` → PNG oluşur, okunur (Read ile bakılır), hücreler görünür.
- [ ] **Step 5: Commit** `feat: iskelet animasyon altyapısı, önizleme ve ekran görüntüsü aracı`

---

### Task 6: Kılıççı — silüet ve animasyonlar

**Files:** Create `game/characters/blade_rig.gd`; Modify `game/characters/character_rigs.gd`; test eklemesi `tests/test_rig_defs.gd` (`test_blade_silhouette_bounds`).

**Interfaces:** `BladeRig.build() -> RigDef`. Tasarım spec §7.2 Kılıççı: öne eğik üçgen gövde, uzun börk + kısa kanat, çapraz kesik geriye uçan kaftan eteği, kavisli ucu genişleyen kılıç (gövdeden ayrı okunur), geriye akan şal ucu `accent`. Oran baş:gövde ≈ 1:5. Silüet sınırları: başlık hariç gövde `body_size` (22×44) ile uyumlu (ayak tabanı y=0, tepe ≈ -44; başlık en fazla -58'e kadar). Klipler: ortak 5 + `combo1/2/3_*`, `lunge_*` (her saldırıda net bir hazırlık pozu, vuruş anında kılıç vuruş yayını süpürür, toparlanmada dengeye dönüş). Kılıcın vuruş anındaki ucu `combo_range` ile uyumlu mesafeye uzanır.

- [ ] **Step 1:** `test_blade_silhouette_bounds` (tüm parça noktalarının dinlenme pozundaki sınır kutusu: genişlik 16–40, yükseklik 50–62) → FAIL.
- [ ] **Step 2:** `blade_rig.gd`'yi yaz, kayıt et. **Step 3:** suite PASS. **Step 4:** önizleme ekran görüntüsü al, bak: silüet okunuyor mu, kılıç gövdeden ayrı mı, koşu ve kombo pozları belirgin mi; gerekirse düzelt. **Step 5: Commit** `feat: Kılıççı silüeti ve animasyonları`

### Task 7: Toprakçı — silüet ve animasyonlar

Aynı yapı: `game/characters/earth_rig.gd`, `EarthRig.build()`. Spec §7.2 Toprakçı: alçak geniş trapez kepenek, peribacası şapkası gibi yassı geniş taş başlık, aşırı büyük yuvarlak yumruklar, göğüste açık taş göz `accent`. Sınırlar: genişlik 34–56, yükseklik 40–54. Klipler: ortak 5 + `rock_*` (kayayı yerden koparıp fırlatma), `wall_*` (yere vurma). Test `test_earth_silhouette_bounds`. Commit `feat: Toprakçı silüeti ve animasyonları`.

### Task 8: Zincirci — silüet ve animasyonlar

Aynı yapı: `game/characters/chain_rig.gd`, `ChainRig.build()`. Spec §7.2 Zincirci: dikey ince, uzun bacak, hafif geriye yaslı, dar sarık, omuz zincir halkası, belden sarkan halkalı zincir kuyruğu; zincir + topuz `accent`. Vuruş anında zincir `swing_range`'e kadar yay çizer (zincir parçaları kemik zinciri olarak). Kanca klibinde atan kol `hand` kemiği (görüntü zinciri buradan çizer). Sınırlar: genişlik 16–34, yükseklik 50–62. Test `test_chain_silhouette_bounds`. Commit `feat: Zincirci silüeti ve animasyonları`.

(Task 6–8 ortak: her `RigDef` bir `hand` kemiği içerir — silahı tutan el; `RigView.bone_global_position(&"hand")` efektler için.)

---

### Task 9: Dünya görüntüsünü iskeletlere ve yeni efektlere bağlama

**Files:** Modify `game/world_view.gd`, `game/main.gd`; Create `game/fighter_visual.gd` (gerekirse); test `tests/test_rig_cache.gd`.

**Interfaces:**
- `WorldView` dövüşçüleri dikdörtgen yerine `RigView` ile çizer: id başına önbellek `{char_id, team, rig_view}`; karakter veya takım değişince yeniden kurulur (`func _rig_for(f) -> RigView`); poz `AnimSelect.select(f, time)` + `RigDef.clip(name).sample(u)`; konum interpolasyonlu ayak noktası. Saf yardımcı `class_name RigCache extends RefCounted` (`needs_rebuild(cached: Dictionary, f: Fighter) -> bool`) testlenir.
- Efektler (olaylardan): `hit` → hedef `set_flash` 0.08 sn + `pos`'ta `kind`'e göre kıvılcım (combo/lunge: açık sarı çizgiler; swing/hook: beyaz metal kıvılcım; rock: kahverengi toz + 3–4 taş parçası); ≤0.25 sn. `death` → iskelet parçalarının kopyaları rastgele hızlarla dağılır ve ~0.5 sn'de söner (yalnızca görüntü). `dash` → açık renkli silüet izi (son pozun soluk kopyaları). `attack` (vuruş anı) → swing/combo için açık renkli yay izi (kılıç/zincir ucunun izlediği yay).
- Kanca zinciri `rig.bone_global_position(&"hand")`'den kanca ucuna, açık renkli halkalı çizgi; uçta J çengel.
- Ölü dövüşçünün iskeleti gizli; yeniden doğunca görünür.

- [ ] **Step 1:** `test_rig_cache_rebuilds_on_char_change` (aynı id, farklı char/takım → true; aynı → false) → FAIL → uygula → PASS.
- [ ] **Step 2:** Duman testi + suite. **Step 3:** `tools/screenshot.gd` ile `res://game/main.tscn` görüntüsü (kuklalara yakın bir an: oyuncuyu sağa yürütmek için ana sahnede `--` sonrası ek argüman yoksa varsayılan görüntü yeterli) — bak: silüetler, kıvılcım/yay için ayrıca `rig_preview`. **Step 4: Commit** `feat: iskeletli karakterler, kıvılcım, dağılma ve iz efektleri`

---

### Task 10: Ortam görselleri, HUD, geliştirici aracı

**Files:** Modify `game/palette.gd`, `game/world_view.gd`, `game/hud.gd`, `game/main.gd`; Create `game/background.gd` (paralaks).

**Interfaces / gereksinimler:**
- Arka plan: düz katmanlı açık sıcak tonlar (gökyüzü, uzak sur/kubbe/minare silüeti açık, yakın katman biraz koyu ama karakterlerden açık), kamera hareketine göre paralaks (0.2 / 0.5). Özgün, belirli bir gerçek siluet kopyalanmaz.
- Karolar: orta ton kumtaşı gövde, açık üst kenar; tek yönlü platform ince tahta/taş kiriş; ped açık renkli ok/çentik. Üs: takım renginde zemin işareti; bayrak takım rengi.
- Kaya ve duvar: Toprakçı'nın T biçimli taş blokları (mermi küçük dönen T, duvar dikey T yığını), takımın gövde renginin taş tonu.
- HUD: açık arka planda okunur (koyu yarı saydam panel üzerinde açık metin); geçici FPS sayacı kaldırılır.
- **F4**: vuruş alanı katmanı aç/kapa — gövde kutuları, aktif saldırının yayı/kutusu, mermi yarıçapları (yarı saydam çizgi).
- Silüetler ekrandaki en koyu öğe kalır (zemin ve arka plan daha açık).

- [ ] **Step 1:** Uygula; suite + duman. **Step 2:** `main.tscn` ve `rig_preview` ekran görüntüleri al, bak: okunurluk (karakter > zemin > arka plan koyuluk sırası), HUD okunuyor. **Step 3: Commit** `feat: ortam görselleri, paralaks, okunur HUD ve vuruş alanı katmanı`
