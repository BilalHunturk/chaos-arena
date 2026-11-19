# Oynanabilir Çekirdek — Uygulama Planı (Plan 1/3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bilgisayarda klavye+fare ile oynanan, tek harita, 3 karakter, dash ve bayrak kapma kurallarının tamamını içeren oynanabilir bir prototip; oyun mantığı ileride sunucuda çalışacak biçimde görüntüden ayrı.

**Architecture:** Oyun mantığı (`sim/`) düğüm (Node) kullanmayan, sabit 60 Hz adımla ilerleyen saf GDScript sınıflarıdır; karo ızgarası üzerinde kendi çarpışma kodunu kullanır (Godot fizik motoru değil) — böylece Plan 2'de sunucu aynı kodu çalıştırır ve istemci tahmini/düzeltmesi yapılabilir. Görüntü katmanı (`game/`) yalnızca `World` durumunu okuyup çizer ve klavyeyi `InputFrame`'e çevirir.

**Tech Stack:** Godot 4.5+ (standart, .NET değil), GDScript, kendi küçük test çalıştırıcımız (eklenti yok).

**Spec:** `docs/tasarim/2026-11-20-oyun-tasarimi.md`

**Bu planda yok (sonraki planlarda):** lobi ve karakter seçimi kuralı (takımda aynı karakter iki kez seçilemez), oda kodu, ağ, dokunmatik kontroller, dışa aktarma.

**Yol haritası:** Plan 1 (bu) çekirdek → Plan 2 ağ: WebSocket sunucusu, oda kodu, lobi, karakter seçimi, tahmin/interpolasyon → Plan 3 telefon ve yayın: dokunmatik kontroller, web/APK dışa aktarma, tünel, barındırma.

## Global Constraints

- Godot 4.5 veya üstü kararlı sürüm; GDScript; harici eklenti yok.
- Tüm oyun sayıları `sim/tuning.gd` (genel) ve `sim/character_defs.gd` (karakter başına) içinde; başka yerde sabit sayı yok.
- `sim/` altındaki hiçbir dosya `Node`, `Input`, sahne ağacı veya görüntü API'si kullanmaz (sunucuda ve testte çalışmalı).
- Simülasyon sabit adım: `Tuning.TICK_RATE = 60`, `dt = 1.0 / Tuning.TICK_RATE`. Hiçbir kod ve test 60'ı ya da kare sayısını doğrudan yazmaz; süreler saniye cinsindendir, kare sayısı `TestCase.ticks(seconds)` ile hesaplanır. `TICK_RATE` tek satırda değiştirilince (ör. 120) tüm testler hâlâ geçmeli.
- Çizim simülasyondan bağımsız, ekranın yenilenme hızında (90/120 Hz ekranlarda 90/120 FPS) yapılır; iki simülasyon adımı arası interpolasyonla doldurulur (Task 7).
- Takımlar: `0` = mavi (sol üs), `1` = kırmızı (sağ üs).
- Haritalar metin dosyası olarak veri; harita düzeni koda gömülmez.
- Karakterler özgün; kod ve arayüzde başka oyun/dizi karakter adı kullanılmaz. Kimlikler: `&"chain"`, `&"earth"`, `&"blade"`.
- Arayüz metinleri Türkçe.
- Testler: `& $env:GODOT --headless --path . --import` sonra `& $env:GODOT --headless --path . -s res://tests/run_tests.gd`; çıkış kodu 0 = geçti. (`--import` adımı `class_name` önbelleği için şart; yeni `class_name` eklenince tekrar çalıştırılır.)

## Review Focus

1. **Hızlı dash'te duvardan geçme:** 1400 px/s dash ile 1 karo kalınlığındaki platform/duvara çarpan dövüşçü içinden geçmemeli → Task 2 testi `test_fast_box_does_not_tunnel`.
2. **Kancayla duvara gömülme:** Kancayla çekilen rakip duvarın içinden çekilmemeli, duvarda durmalı → Task 5 testi `test_hook_pull_stops_at_wall`.
3. **Havada düşen bayrak:** Taşıyan havada ölürse bayrak havada asılı kalmamalı, zemine düşmeli → Task 6 testi `test_dropped_flag_falls_to_floor`.
4. **Aynı karede ölüm ve sayı:** Taşıyan üsse girdiği karede ölürse sayı olmamalı, bayrak düşmeli (adım sırası: hareket → saldırı → mermi → ölüm → CTF) → Task 6 testi `test_killed_on_capture_tick_does_not_score`.
5. **Duvar rakibin üstüne çıkarsa:** Toprak duvarı bir rakibin üzerinde oluşursa rakip sıkışmamalı, çıkabilmeli → Task 5 testi `test_enemy_inside_new_wall_can_walk_out`.

---

## Dosya yapısı

```
project.godot                 # ayarlar + InputMap eylemleri
sim/tuning.gd                 # Tuning: genel sabitler
sim/character_defs.gd         # CharacterDefs: karakter verileri
sim/input_frame.gd            # InputFrame: bir karelik girdi
sim/map_data.gd               # MapData: karo ızgarası, üsler, doğma noktaları
sim/grid_physics.gd           # GridPhysics + MoveResult: kutu–ızgara çarpışma
sim/fighter.gd                # Fighter: dövüşçü durumu + hareket/dash
sim/combat.gd                 # Combat: saldırılar, mermiler, kanca, duvar
sim/ctf_rules.gd              # CtfRules + FlagState: bayrak kuralları, süre, kazanan
sim/world.gd                  # World: hepsini sırayla adımlayan kök
maps/arena_01.txt             # ilk harita
game/main.tscn, game/main.gd  # yerel oyun: World + klavye + eğitim kuklaları
game/keyboard_input.gd        # KeyboardInput: klavye/fare → InputFrame
game/render_interp.gd         # RenderInterp: iki simülasyon adımı arası çizim interpolasyonu
game/world_view.gd            # WorldView: her şeyi şekillerle çizer, efektler
game/hud.gd                   # Hud: skor, süre, can, dash/özel göstergesi
tests/run_tests.gd            # test çalıştırıcı
tests/test_case.gd            # TestCase: assert yardımcıları
tests/test_*.gd               # testler
```

---

### Task 1: Proje iskeleti, test çalıştırıcı, ayarlar

**Files:**
- Create: `project.godot`, `.gitignore`, `sim/tuning.gd`, `sim/input_frame.gd`, `tests/run_tests.gd`, `tests/test_case.gd`, `tests/test_sanity.gd`

**Interfaces:**
- Produces:
  - `class_name TestCase extends RefCounted` — `assert_true(c: bool, msg := "")`, `assert_eq(a, b, msg := "")`, `assert_near(a: float, b: float, eps := 0.01, msg := "")`, `assert_vec_near(a: Vector2, b: Vector2, eps := 0.5, msg := "")`; başarısızlıkları `failures: Array[String]` içine yazar. `static func ticks(seconds: float) -> int` = `roundi(seconds * Tuning.TICK_RATE)`; `const DT := 1.0 / Tuning.TICK_RATE`.
  - `tests/run_tests.gd` (`extends SceneTree`): `res://tests/` altında `test_*.gd` dosyalarını bulur, her biri için `new()`, `test_` ile başlayan her metodu ayrı yeni örnekte çağırır, sonuçları yazdırır, başarısızlık varsa `quit(1)`, yoksa `quit(0)`.
  - `class_name Tuning extends RefCounted` — yalnızca `const`. İlk değerler:
    `TICK_RATE=60, TILE=32, FIGHTER_SIZE=Vector2(24,40), GRAVITY=2200.0, MAX_FALL=1100.0, JUMP_VELOCITY=760.0, MAX_JUMPS=2, GROUND_ACCEL=5000.0, AIR_ACCEL=3000.0, DASH_SPEED=1400.0, DASH_TIME=0.14, DASH_END_SPEED_MULT=0.35, DASH_COOLDOWN=1.5, DASH_IFRAMES=0.15, DASH_LAND_REFILL_MIN=0.4, CARRIER_SPEED_MULT=0.9, CARRIER_DASH_CD_MULT=1.5, RESPAWN_TIME=3.0, SPAWN_INVULN=1.0, KNOCKBACK=250.0, FLAG_PICKUP_RADIUS=28.0, FLAG_RETURN_TIME=8.0, CAPTURES_TO_WIN=3, MATCH_TIME=300.0, OVERTIME_TIME=60.0, RENDER_SNAP_DISTANCE=200.0`
  - `class_name InputFrame extends RefCounted` — `move: Vector2` (her eksen −1..1), `aim: Vector2` (birim ya da `Vector2.ZERO`), `jump`, `dash`, `attack`, `special: bool` (bu karede basıldı). `static func empty() -> InputFrame`.

- [ ] **Step 1: Godot'u hazırla.** Godot 4.5+ standart Windows sürümü (konsol exe'si dahil) kullanıcı onayıyla indirilir, `$env:GODOT` konsol exe yoluna ayarlanır. Doğrulama: `& $env:GODOT --version` → `4.5` veya üstü.
- [ ] **Step 2: `git init`, `.gitignore`** (içerik: `.godot/` ve `export/`).
- [ ] **Step 3: `project.godot`** — ad "Kaos Arena" (geçici), ana sahne `res://game/main.tscn`, pencere 1280×720, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, `physics/common/physics_ticks_per_second` = 60, `physics/common/physics_jitter_fix=0.0` (interpolasyonu kendimiz yapıyoruz), `application/run/max_fps=0` ve V-Sync açık (çizim ekran yenilenme hızında). InputMap eylemleri: `move_left`(A), `move_right`(D), `move_up`(W), `move_down`(S), `jump`(Space, W), `dash`(Shift), `attack`(fare sol), `special`(fare sağ).
- [ ] **Step 4: Test çalıştırıcıyı ve `TestCase`'i yaz; `tests/test_sanity.gd`:**

```gdscript
extends TestCase
func test_tuning_loaded():
    assert_eq(Tuning.TICK_RATE, 60)
func test_input_empty():
    var f := InputFrame.empty()
    assert_eq(f.move, Vector2.ZERO)
    assert_true(not f.dash)
```

- [ ] **Step 5: Çalıştır.** Global Constraints'teki iki komut. Beklenen: 2 test geçti, çıkış kodu 0. Ayrıca geçici olarak `assert_eq(1, 2)` ekleyip çıkış kodunun 1 olduğunu gör, sonra geri al.
- [ ] **Step 6: Commit** — `chore: Godot projesi, test çalıştırıcı, ayarlar`

---

### Task 2: Harita verisi ve çarpışma

**Files:**
- Create: `sim/map_data.gd`, `sim/grid_physics.gd`, `maps/arena_01.txt`, `tests/test_map_data.gd`, `tests/test_grid_physics.gd`

**Interfaces:**
- Consumes: `Tuning.TILE`
- Produces:
  - `class_name MapData extends RefCounted` — `width: int`, `height: int` (karo), `static func from_text(text: String) -> MapData`, `static func load_file(path: String) -> MapData`, `is_solid(cx: int, cy: int) -> bool` (sınır dışı = `true`), `is_solid_at(p: Vector2) -> bool`, `rect_hits_solid(r: Rect2) -> bool`, `base_pos: Array[Vector2]` ([mavi, kırmızı]; karonun alt-orta noktası, piksel), `spawns: Array` (`spawns[team]` = `Array[Vector2]`, alt-orta, piksel).
  - Harita metni: `#` katı, `.` boş, `B`/`R` mavi/kırmızı üs, `b`/`r` mavi/kırmızı doğma noktası. Boş satırlar yok sayılır.
  - `class_name MoveResult extends RefCounted` — `pos: Vector2`, `vel: Vector2`, `on_floor: bool`, `hit_wall: bool`, `hit_ceiling: bool`.
  - `class_name GridPhysics extends RefCounted` — `static func move_box(map: MapData, pos: Vector2, size: Vector2, vel: Vector2, dt: float, blockers: Array[Rect2] = []) -> MoveResult`. `pos` kutunun **alt-ortası**. Önce x sonra y ekseninde hareket; adım başına yer değiştirme `TILE/2`'yi geçmeyecek şekilde alt adımlara böl (tünellemeyi önler). Çarpışan eksende hız 0'lanır. `blockers` ek katı dikdörtgenlerdir (toprak duvarı).

- [ ] **Step 1: Testleri yaz.** `test_map_data.gd`:

```gdscript
const SMALL := "#####\n#b.R#\n#...#\n#####"
func test_parse_small():
    var m := MapData.from_text(SMALL)
    assert_eq(m.width, 5); assert_eq(m.height, 4)
    assert_true(m.is_solid(0, 0)); assert_true(not m.is_solid(2, 2))
    assert_true(m.is_solid(-1, 2)); assert_true(m.is_solid(5, 2))
    assert_vec_near(m.base_pos[1], Vector2(3.5 * 32, 2 * 32))
    assert_eq(m.spawns[0].size(), 1)
func test_arena_enclosed_symmetric_complete():
    var m := MapData.load_file("res://maps/arena_01.txt")
    for x in m.width:
        assert_true(m.is_solid(x, 0)); assert_true(m.is_solid(x, m.height - 1))
    for y in m.height:
        assert_true(m.is_solid(0, y)); assert_true(m.is_solid(m.width - 1, y))
    for y in m.height: for x in m.width:
        assert_eq(m.is_solid(x, y), m.is_solid(m.width - 1 - x, y), "simetri %d,%d" % [x, y])
    assert_eq(m.spawns[0].size(), 3); assert_eq(m.spawns[1].size(), 3)
    assert_true(m.width >= 120)
```

`test_grid_physics.gd` — 20×12 elle yazılmış harita üzerinde:
  - `test_falls_and_lands`: havadaki kutu `ticks(2.0)` adım yerçekimiyle düşer → `on_floor == true`, `pos.y` zemin karosunun üst kenarına eşit (±0.5).
  - `test_stops_at_wall`: sağa 300 px/s ile `ticks(1.0)` adım → `hit_wall`, kutunun sağ kenarı duvarın sol kenarında.
  - `test_fast_box_does_not_tunnel`: 1 karo kalınlığında duvara `vel=(1400,0)`, `dt=DT` ile `ticks(0.5)` adım → kutu duvarın solunda kalır. Aynısı aşağı doğru `vel=(0,1400)` ile 1 karoluk platform için. Ayrıca aynı test `dt = 1.0/30` ile de geçmeli (alt adım bölmesi `dt`'den bağımsız çalışıyor).
  - `test_blocker_rect_blocks`: `blockers=[Rect2(...)]` ile boş alandaki dikdörtgen duvar gibi davranır.

- [ ] **Step 2: Çalıştır** → FAIL (`MapData` tanımsız).
- [ ] **Step 3: `MapData` ve `GridPhysics`'i yaz.**
- [ ] **Step 4: `maps/arena_01.txt`'yi yaz.** Gereksinimler: genişlik 140, yükseklik 34; kenarlar tamamen katı; sol–sağ ayna simetrik (B↔R, b↔r); mavi üs solda, kırmızı sağda, ikisi de zeminde; her üsün yanında 3 doğma noktası; ortada en az 3 kat yükseklikte platformlar; üsler arasında hem yerden hem havadan (platform zinciri) farklı rotalar; hiçbir platform arası boşluk çift zıplama + dash ile aşılamayacak kadar geniş değil (yatay ≤ 8 karo, dikey ≤ 6 karo).
- [ ] **Step 5: Çalıştır** → tümü PASS.
- [ ] **Step 6: Commit** — `feat: harita verisi, ızgara çarpışması, arena_01`

---

### Task 3: Dövüşçü hareketi ve dash

**Files:**
- Create: `sim/character_defs.gd`, `sim/fighter.gd`, `tests/test_fighter_movement.gd`

**Interfaces:**
- Consumes: `Tuning`, `InputFrame`, `MapData`, `GridPhysics.move_box`
- Produces:
  - `class_name CharacterDefs extends RefCounted` — `static func get_def(char_id: StringName) -> Dictionary`. Anahtarlar ve ilk değerler:
    - `chain`: `hp=100, run_speed=330, swing_damage=14, swing_range=110, swing_arc_deg=100, swing_cd=0.45, hook_speed=1500, hook_range=330, hook_cd=5.0, hook_pull_speed=1100, hook_damage=5, hook_max_pull_time=0.4`
    - `earth`: `hp=85, run_speed=320, rock_damage=16, rock_speed=900, rock_radius=10, rock_cd=0.5, wall_size=Vector2(32,96), wall_life=4.0, wall_offset=48, wall_cd=7.0`
    - `blade`: `hp=100, run_speed=380, combo_damage=[10,10,18], combo_range=60, combo_hit_cd=0.18, combo_window=0.5, lunge_damage=28, lunge_distance=220, lunge_time=0.15, lunge_cd=5.0`
  - `class_name Fighter extends RefCounted` — alanlar: `id: int, team: int, char_id: StringName, def: Dictionary, pos: Vector2 (alt-orta), vel: Vector2, facing: int (1/−1), hp: int, alive: bool, respawn_timer: float, on_floor: bool, jumps_left: int, dash_ready: bool, dash_cd: float, dash_timer: float, dash_dir: Vector2, since_dash: float, invuln: float, carrying: int (−1 ya da taşınan bayrağın takımı), attack_cd: float, special_cd: float, combo_step: int, combo_timer: float, pull_vel: Vector2, pull_timer: float`.
  - `func _init(id: int, team: int, char_id: StringName)`, `func spawn_at(p: Vector2) -> void` (canı doldurur, `invuln = SPAWN_INVULN`), `func rect() -> Rect2`, `func center() -> Vector2`, `func can_be_hit() -> bool` (`alive and invuln <= 0`), `func step_movement(input: InputFrame, map: MapData, blockers: Array[Rect2], dt: float) -> void`.
- Kurallar (spec §5.2, Global'deki sayılarla):
  - Yatay hız `run_speed` hedefine `GROUND_ACCEL`/`AIR_ACCEL` ile yaklaşır; taşıyıcıda `run_speed * CARRIER_SPEED_MULT`.
  - Zıplama: `jump` basılınca `jumps_left > 0` ise `vel.y = -JUMP_VELOCITY`; yere değince `jumps_left = MAX_JUMPS`; yerden düşünce bir hak düşer (yerden düşen sadece 1 hava zıplaması yapar).
  - Dash: `dash` basılı ve `dash_ready` ise; yön = `input.move`'un 8 yöne yuvarlanmışı, sıfırsa `(facing, 0)`. `DASH_TIME` boyunca `vel = dir * DASH_SPEED`, yerçekimi yok; `invuln = max(invuln, DASH_IFRAMES)`; bitince `vel *= DASH_END_SPEED_MULT`.
  - Dash hakkı: `dash_cd = DASH_COOLDOWN` (taşıyıcıda `× CARRIER_DASH_CD_MULT`) bitince döner. **[Plan kararı]** Ayrıca havada kullanılmış dash, yere inildiğinde ve dash'ten bu yana `DASH_LAND_REFILL_MIN` geçmişse hemen döner (yerde sonsuz dash'i önler).
  - Kanca çekişi: `pull_timer > 0` iken `vel = pull_vel`, girdi yok sayılır (Task 5 ayarlar).
  - `facing` yatay girdiye göre güncellenir.

- [ ] **Step 1: Testleri yaz** (`test_fighter_movement.gd`, 40×20 düz zeminli elle yazılmış harita):
  - `test_runs_to_speed`: `move=(1,0)` ile `ticks(1.0)` adım → `vel.x` ≈ 330.
  - `test_double_jump_then_no_more`: zıpla, `ticks(0.15)` sonra zıpla (`vel.y < 0`), `ticks(0.15)` sonra zıpla → `vel.y` yükselmiyor (üçüncü yok).
  - `test_dash_direction_8way`: `move=(0.7,-0.8)` ile dash → `dash_dir ≈ (0.707,-0.707)`; `move=0`, `facing=-1` → `(-1,0)`.
  - `test_air_dash_and_iframes`: havada dash → ilk adımda `can_be_hit() == false`; `ticks(DASH_IFRAMES) + 1` adım sonra `true`.
  - `test_dash_cooldown`: yerde dash; 0.5 sn sonra tekrar dash → olmaz; 1.6 sn sonra → olur.
  - `test_air_dash_refills_on_landing`: havada dash; yere iniş (0.4 sn'den sonra) → `dash_ready == true`, 1.5 sn dolmadan.
  - `test_carrier_slower`: `carrying = 1` → hız ≈ 297; dash sonrası `dash_cd ≈ 2.25`.
- [ ] **Step 2: Çalıştır** → FAIL.
- [ ] **Step 3: `CharacterDefs` ve `Fighter`'ı yaz.**
- [ ] **Step 4: Çalıştır** → PASS.
- [ ] **Step 5: Commit** — `feat: dövüşçü hareketi, çift zıplama, 8 yönlü dash`

---

### Task 4: World, hasar, ölüm, yeniden doğma

**Files:**
- Create: `sim/world.gd`, `tests/test_world.gd`

**Interfaces:**
- Consumes: `MapData`, `Fighter`, `InputFrame`, `Tuning`
- Produces:
  - `class_name World extends RefCounted` — `map: MapData, tick: int, fighters: Dictionary (id → Fighter), projectiles: Array, walls: Array, events: Array[Dictionary]`, `next_entity_id: int`; `func new_entity_id() -> int` (mermiler ve duvarlar için kalıcı kimlik; çizim interpolasyonu ve Plan 2'deki ağ bunlarla eşleştirir).
  - `func _init(map: MapData)`, `func add_fighter(id: int, team: int, char_id: StringName) -> Fighter` (takımın sıradaki doğma noktasında doğar), `func step(inputs: Dictionary) -> void` (id → `InputFrame`, eksik id = `InputFrame.empty()`; `dt = 1.0/TICK_RATE`; başında `events.clear()`).
  - `func apply_damage(target: Fighter, amount: int, source: Fighter, dir: Vector2) -> void` — `source.team == target.team` ya da `not target.can_be_hit()` ise hiçbir şey; yoksa can düşer, `vel += dir.normalized() * KNOCKBACK`, olay `{type="hit", target, source, amount}`; can ≤ 0 → `alive=false`, `respawn_timer=RESPAWN_TIME`, olay `{type="death", target, source}`.
  - `func blockers_for(f: Fighter) -> Array[Rect2]` — Task 5 doldurur; şimdilik boş.
  - Adım sırası (sabit): 1) canlıların `step_movement` 2) saldırılar/yetenekler (Task 5) 3) mermiler (Task 5) 4) ölüler: `respawn_timer` azalır, 0'da kendi takım doğma noktasında `spawn_at` 5) CTF (Task 6) 6) `tick += 1`.
  - Olaylar Dictionary'dir; `type` ∈ `hit, death, respawn, dash, attack, capture, pickup, drop, return, match_end`. Görüntü katmanı ve Plan 2 bunları okur.

- [ ] **Step 1: Testleri yaz:**
  - `test_no_friendly_fire`: aynı takımdan `apply_damage` → can değişmez.
  - `test_damage_and_death_event`: rakibe 200 hasar → `alive == false`, `events`'te `death` var.
  - `test_respawn_after_3s_with_invuln`: ölümden sonra `ticks(2.95)` adım → hâlâ ölü; `ticks(3.05)` adım → canlı, can dolu, kendi doğma noktasında, `can_be_hit() == false`; ardından `ticks(1.05)` adım sonra `true`.
  - `test_dash_iframes_block_damage`: rakip dash'in ilk adımında → hasar almaz.
  - `test_dead_fighter_ignores_input`: ölüyken `move=(1,0)` → konum değişmez.
- [ ] **Step 2: Çalıştır** → FAIL. **Step 3:** `World`'ü yaz. **Step 4:** PASS.
- [ ] **Step 5: Commit** — `feat: dünya adımı, hasar, ölüm ve yeniden doğma`

---

### Task 5: Karakter saldırıları ve özel yetenekler

**Files:**
- Create: `sim/combat.gd`, `tests/test_combat_chain.gd`, `tests/test_combat_earth.gd`, `tests/test_combat_blade.gd`
- Modify: `sim/world.gd` (adım 2–3'te `Combat` çağrıları, `blockers_for`)

**Interfaces:**
- Consumes: `World.apply_damage`, `World.events`, `Fighter` alanları, `CharacterDefs`, `GridPhysics`, `MapData.is_solid_at`
- Produces:
  - `class_name Combat extends RefCounted` — `static func handle_input(world: World, f: Fighter, input: InputFrame, dt: float) -> void` (cd'leri azaltır, `attack`/`special` işler), `static func step_projectiles(world: World, dt: float) -> void` (mermi ve kancaları ilerletir, duvarların ömrünü azaltır).
  - Nişan yönü: `input.aim` sıfır değilse o, değilse `Vector2(f.facing, 0)`.
  - Mermi: Dictionary `{id, kind: "rock"|"hook", owner_id, team, pos, vel, radius, traveled, max_range}`. Duvar: `{id, team, rect: Rect2, life: float, ignore_ids: Array[int]}`. `id` = `world.new_entity_id()`.
  - Yetenekler (sayılar `CharacterDefs`'ten):
    - **chain saldırı:** anında; merkezden `swing_range` yarıçapında, nişan yönüne ±`swing_arc_deg/2` yay içindeki her rakibe `swing_damage`.
    - **chain özel (kanca):** `hook_speed` ile giden `hook` mermisi, en fazla `hook_range`. Rakibe değerse: rakibin `pull_vel = (sahip − rakip).normalized() * hook_pull_speed`, `pull_timer` = mesafe/hız (en fazla `hook_max_pull_time`), `hook_damage` hasar. Katı karoya değerse: sahip aynı şekilde o noktaya çekilir. Çekilen dövüşçü normal `move_box` ile hareket eder (duvarda durur).
    - **earth saldırı:** `rock` mermisi, `rock_speed` düz; katı karoya ya da rakip duvara değince yok olur; ilk rakibe `rock_damage`.
    - **earth özel (duvar):** dövüşçünün `wall_offset` önünde, zemine oturan `wall_size` dikdörtgen, `wall_life` sn. Yalnızca rakip dövüşçüleri (`blockers_for`) ve rakip mermilerini engeller. Oluştuğu anda içinde kalan rakiplerin id'leri `ignore_ids`'e yazılır; bu rakipler duvarla örtüşmeyi bırakana kadar duvar onları engellemez.
    - **blade saldırı:** 3'lü kombo; her vuruş anında, nişan yönünde `combo_range` önündeki kutudaki rakiplere `combo_damage[combo_step]`; vuruşlar arası `combo_hit_cd`; `combo_window` içinde basılmazsa `combo_step = 0`.
    - **blade özel (atılma vuruşu):** `lunge_time` boyunca nişan yönünde `lunge_distance / lunge_time` hızla gider (dash gibi, `move_box` ile), yol üstündeki ilk rakibe `lunge_damage`; isabet ederse `dash_ready = true`, `dash_cd = 0`.
  - Her saldırı `{type="attack", source, kind}` olayı üretir.

- [ ] **Step 1: Testleri yaz** (her dosyada açık alanlı elle yazılmış küçük harita, bir sahip ve bir rakip):
  - chain: `test_swing_hits_in_arc_not_behind` (önde 80 px → hasar 14; arkada 80 px → 0), `test_hook_pulls_enemy_toward_owner` (rakip 250 px sağda → 0.3 sn sonra mesafe < 100), `test_hook_on_wall_pulls_owner`, `test_hook_pull_stops_at_wall` (rakip ile sahip arasında duvar varken çekilen rakip duvarın içine girmez: `map.rect_hits_solid(rakip.rect()) == false` her adımda), `test_aim_zero_uses_facing` (`aim=0, facing=-1` → soldaki rakip vurulur).
  - earth: `test_rock_travels_and_hits` (rakip 300 px → ~0.33 sn içinde 16 hasar), `test_rock_stops_at_tile`, `test_wall_blocks_enemy_not_ally` (rakip duvardan geçemez, takım arkadaşı geçer), `test_wall_blocks_enemy_rock`, `test_wall_expires_after_4s`, `test_enemy_inside_new_wall_can_walk_out` (duvar rakibin üstünde oluşur → rakip `move=(1,0)` ile `ticks(0.5)` adımda duvardan çıkar; çıktıktan sonra geri dönemez).
  - blade: `test_combo_damage_sequence` (üç vuruş: 10, 10, 18), `test_combo_resets_after_window`, `test_lunge_hits_and_refills_dash` (önce dash kullanılır, sonra atılma isabet eder → `dash_ready == true`), `test_lunge_stops_at_wall`.
- [ ] **Step 2: Çalıştır** → FAIL. **Step 3:** `Combat`'ı yaz, `World`'e bağla. **Step 4:** tümü PASS (önceki testler dahil).
- [ ] **Step 5: Commit** — `feat: zincir, toprak ve kılıç karakterlerinin yetenekleri`

---

### Task 6: Bayrak kapma kuralları, süre, kazanan

**Files:**
- Create: `sim/ctf_rules.gd`, `tests/test_ctf.gd`
- Modify: `sim/world.gd` (adım 5'te `CtfRules.step`, ölümde bayrak düşürme)

**Interfaces:**
- Consumes: `World`, `Fighter.carrying`, `MapData.base_pos`, `GridPhysics.move_box`, `Tuning`
- Produces:
  - `class_name FlagState extends RefCounted` — `team: int, state: int (AT_BASE=0, CARRIED=1, DROPPED=2), pos: Vector2, vel: Vector2, carrier_id: int, drop_timer: float`.
  - `class_name CtfRules extends RefCounted` — `flags: Array[FlagState]` ([mavi, kırmızı]), `score: Array[int]`, `time_left: float`, `overtime: bool`, `winner: int` (−1 sürüyor, 0/1 kazanan), `func _init(map: MapData)`, `func step(world: World, dt: float) -> void`, `func on_fighter_died(world: World, f: Fighter) -> void`.
  - `World` alanı: `ctf: CtfRules`; `winner != -1` iken `World.step` hiçbir şeyi ilerletmez.
- Kurallar (spec §5.1):
  - Rakip bayrağına (`AT_BASE` ya da `DROPPED`) `FLAG_PICKUP_RADIUS` içinde gelen canlı rakip alır → `CARRIED`, `carrying = flag.team`, olay `pickup`.
  - Kendi `DROPPED` bayrağına dokunan → üsse döner, olay `return`. `DROPPED` bayrak `FLAG_RETURN_TIME` sonunda üsse döner.
  - Taşıyan kendi üssünün `FLAG_PICKUP_RADIUS` içine girer → sayı (`score[team] += 1`), bayrak üsse, olay `capture`. Kendi bayrağının üste olması gerekmez.
  - Taşıyan ölünce bayrak `DROPPED`, ölüm konumunda; `move_box` + yerçekimi ile zemine düşer.
  - `score[t] >= CAPTURES_TO_WIN` → `winner = t`. `time_left` 0 olunca: skor farklıysa önde olan kazanır; eşitse `overtime = true`, `time_left = OVERTIME_TIME`, uzatmada ilk sayı kazanır; uzatma da biterse **[Plan kararı]** berabere: `winner = 2`. Olay `match_end`.

- [ ] **Step 1: Testleri yaz:**
  - `test_pickup_enemy_flag_only` (kendi bayrağına dokunmak almaz).
  - `test_capture_scores_and_resets` (`score == [1,0]`, bayrak üste, `carrying == -1`).
  - `test_capture_without_own_flag_home` (kendi bayrağı rakipteyken de sayı olur).
  - `test_drop_on_death_and_enemy_continues`, `test_owner_touch_returns`, `test_auto_return_after_8s`.
  - `test_dropped_flag_falls_to_floor` (havada ölüm → 2 sn sonra bayrak zeminde, katı karonun içinde değil).
  - `test_killed_on_capture_tick_does_not_score` (aynı adımda üsse giren ve ölen taşıyan → skor 0, bayrak `DROPPED`).
  - `test_three_captures_win`, `test_time_up_leader_wins`, `test_tie_goes_to_overtime_then_first_score_wins`, `test_world_frozen_after_win`.
- [ ] **Step 2: Çalıştır** → FAIL. **Step 3:** yaz ve bağla. **Step 4:** tümü PASS.
- [ ] **Step 5: Commit** — `feat: bayrak kapma kuralları, süre ve uzatma`

---

### Task 7: Görüntü, interpolasyon, kontroller, yerel oynanış

**Files:**
- Create: `game/render_interp.gd`, `tests/test_render_interp.gd`, `game/main.tscn`, `game/main.gd`, `game/keyboard_input.gd`, `game/world_view.gd`, `game/hud.gd`

**Interfaces:**
- Consumes: `World` (tüm alanlar, `events`, mermi/duvar `id`'leri), `InputFrame`, `MapData`, `CharacterDefs`, `Tuning.RENDER_SNAP_DISTANCE`
- Produces:
  - `class_name RenderInterp extends RefCounted` (Node kullanmaz, testte çalışır) — `func capture(world: World) -> void`: mevcut konumları "önceki"ye taşır, dünyadan yenilerini alır. Anahtarlar: `"f%d" % fighter.id`, `"p%d" % projectile.id`, `"flag%d" % team`. `func pos_of(key: String, alpha: float) -> Vector2`: `önceki.lerp(şimdiki, alpha)`; önceki yoksa (yeni doğan mermi) ya da iki konum arası `RENDER_SNAP_DISTANCE`'tan büyükse (yeniden doğma, bayrağın üsse dönmesi) doğrudan şimdiki konum.
  - Akış: `main.gd` her `_physics_process`'te `world.step(...)` sonra `interp.capture(world)`; `WorldView` her `_process`'te `alpha = Engine.get_physics_interpolation_fraction()` ile `interp.pos_of(...)` kullanarak çizer (`queue_redraw()`). Kamera da interpolasyonlu oyuncu konumunu takip eder. Mantık (vuruş, skor) her zaman `World`'ün kendi konumlarından; interpolasyon yalnızca görüntü.
  - `class_name KeyboardInput extends RefCounted` — `func sample(mouse_world: Vector2, fighter_center: Vector2) -> InputFrame` (`move` WASD'den; `aim = (mouse_world − fighter_center).normalized()`; basma kenarları `Input.is_action_just_pressed`).
  - `main.gd` (`Node2D`): `arena_01` ile `World` kurar; oyuncu id 1, mavi, `chain`; eğitim kuklaları id 11/12/13, kırmızı, sırayla `chain/earth/blade`, girdi almaz. `_physics_process`'te bir `world.step` (60 Hz). F1/F2/F3 oyuncunun karakterini değiştirir (yeniden doğar). R maçı sıfırlar.
  - `WorldView` (`Node2D`): `_draw` ile karolar, üsler (takım rengi), bayraklar, dövüşçüler (karaktere göre farklı siluet: zincir = kare gövde + halka, toprak = geniş gövde, kılıç = ince uzun gövde; takım rengi mavi `#3b82f6` / kırmızı `#ef4444`), mermiler, kanca zinciri (çizgi), duvarlar, saldırı yayları/kutuları (kısa süreli yarı saydam). Efektler `events`'ten: `hit` → küçük ekran sarsıntısı + beyaz parlama; `death` → büyük sarsıntı + parçacık halkası; `dash` → 0.15 sn iz. `Camera2D` oyuncuyu takip eder, harita sınırlarıyla kısıtlı.
  - `Hud` (`CanvasLayer`): üstte "MAVİ 0 – 0 KIRMIZI" ve `M:SS` süre ("UZATMA" etiketi); altta can çubuğu, dash ve özel yetenek doluluk göstergeleri; ölüyken "Yeniden doğuluyor: N"; maç sonunda "MAVİ KAZANDI" / "KIRMIZI KAZANDI" / "BERABERE" ve "R: tekrar".

- [ ] **Step 1: `tests/test_render_interp.gd`'yi yaz:**
  - `test_lerp_between_ticks`: dövüşçü bir adımda (100,0)→(110,0) gider → `pos_of("f1", 0.5) ≈ (105,0)`, `0.0` → (100,0), `1.0` → (110,0).
  - `test_snaps_on_respawn`: ölüp başka uçtaki üste doğan dövüşçü → `pos_of("f1", 0.5)` = yeni konum (yolda bir yerde çizilmez).
  - `test_new_projectile_no_prev`: ilk kez görülen mermi → şimdiki konum.
  - `test_removed_entity_forgotten`: yok olan merminin anahtarı bir sonraki `capture`'dan sonra yok.
- [ ] **Step 2: Çalıştır** → FAIL. **`RenderInterp`'i yaz** → PASS.
- [ ] **Step 3: Sahneyi ve kalan betikleri yaz.**
- [ ] **Step 4: Duman testi.** `& $env:GODOT --headless --path . --quit-after 600` → çıktıda `SCRIPT ERROR` ve `ERROR` yok, çıkış kodu 0.
- [ ] **Step 5: Tüm testler.** Global'deki komut → PASS.
- [ ] **Step 6: Elle kontrol** (`& $env:GODOT --path .`), her madde gözle doğrulanır:
  - Koşma, çift zıplama, 8 yönlü dash havada ve yerde çalışıyor; dash anında tepki veriyor.
  - Üç karakterin saldırı ve özel yetenekleri kuklalara isabet ediyor; kuklalar ölüp 3 sn sonra doğuyor.
  - Kırmızı bayrağı alıp mavi üsse getirince skor 1 oluyor; taşırken yavaşlık hissediliyor.
  - (Taşırken ölme kuklalar saldırmadığı için burada elle denenemez; `test_drop_on_death_and_enemy_continues` kapsar, Plan 2'de iki oyuncuyla elle doğrulanır.)
  - 3 sayıda "MAVİ KAZANDI" görünüyor, R ile yeni maç başlıyor.
  - Karelerde takılma yok. FPS ekranın yenilenme hızına eşit (`Engine.get_frames_per_second()` geçici olarak HUD köşesinde gösterilir; 60 Hz monitörde 60, yüksek yenilemeli monitörde üstü); koşarken ve dash atarken karakter titremiyor.
  - Yeniden doğma ve bayrağın üsse dönmesinde nesne haritada "kayarak" gitmiyor, anında beliriyor.
- [ ] **Step 7: Commit** — `feat: yerel oynanabilir prototip — çizim, interpolasyon, kontroller, HUD, efektler`
