# Kaos Arena — Oynanabilirlik, Açık Odalar ve Arayüz Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Kaos Arena'yı tek tıkla açık odalara girilebilen (LAN + çok odalı PC/PWA sunucu), doğuş sonrası 3 saniyelik adil karakter değişim kurallı, 3v3 bot destekli, kalıcı ayarlar ve mobil-uyumlu arayüzlü tam oynanabilir bir sürüme çıkarmak.

**Architecture:** Mevcut saf deterministik `sim/` çekirdeği ve WebSocket tahmin/uzlaştırma motoru (`net/net_session.gd`, `net/net_transport.gd`) korunur. Yanına UDP `7778` yerel keşif (`net/lan_discovery.gd`), birleşik oda tarayıcısı (`net/room_browser.gd`), çok odalı Node.js dizin/proxy/headless başlatıcı (`tools/serve_pwa.mjs`), kalıcı ayar deposu (`game/settings_store.gd`), yeni arayüz ekranları (`SettingsUi`, `PauseUi`, yenilenmiş `MenuUi`) ve mobil/HUD çakışma düzeltmeleri eklenir.

**Architecture Diagram:**

```mermaid
graph TD
    subgraph "Ağ & Oda Katmanı"
        LD["net/lan_discovery.gd (UDP 7778)"] --> RB["net/room_browser.gd"]
        PWA["tools/serve_pwa.mjs (/api/rooms, /ws/KOD)"] --> RB
        LD -.->|UDP Beacon| PWA
        PWA -.->|spawn --server| NS["net/net_session.gd"]
        NR["net/net_room.gd"] --> NS
        NC["net/net_codec.gd"] --> NS
    end
    subgraph "Saf Simülasyon (sim/)"
        TN["sim/tuning.gd"] --> WD["sim/world.gd"]
        FT["sim/fighter.gd (swap_window, pending)"] --> WD
        CB["sim/combat.gd"] --> WD
        CT["sim/ctf_rules.gd"] --> WD
        BA["sim/bot_ai.gd"] --> NS
    end
    subgraph "Arayüz & Ayarlar (game/)"
        SS["game/settings_store.gd"] --> SU["game/settings_ui.gd"]
        SS --> MN["game/main.gd"]
        RB --> MU["game/menu_ui.gd"]
        PU["game/pause_ui.gd"] --> MN
        LU["game/lobby_ui.gd"] --> MN
        LP["game/loadout_panel.gd"] --> MN
        FU["game/ferman_ui.gd"] --> MN
        HD["game/hud.gd"] --> MN
    end
    NS --> MN
    WD --> MN
```

**Tech Stack:** Godot 4.7.2 (GDScript), Node.js v26+ (sıfır harici `npm` bağımlılığı, yalnızca yerleşik `http`/`net`/`dgram`/`child_process`/`fs`/`path`), PowerShell 5.1 export betikleri (`tools/build_web.ps1`, `tools/build_apk.ps1`).

**Spec:** [2026-12-15-oynanabilirlik-ve-arayuz-design.md](file:///c:/work/kaos-arena/docs/superpowers/specs/2026-12-15-oynanabilirlik-ve-arayuz-design.md)

## Global Constraints

- Motor Godot 4.7.2; test komutu: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd` (tek dosya filtresi: `-- <dosya_parçası>`).
- `sim/` katmanı %100 saf deterministik `RefCounted` kalır (`Node`, `Input`, `AudioServer`, SceneTree yok); mevcut 262 testin tamamı geçmeye devam eder.
- `tools/serve_pwa.mjs` yalnızca Node.js yerleşik modüllerini kullanır (sıfır harici paket).
- Tüm kullanıcı metinleri, butonlar, bildirimler ve hata mesajları doğal Türkçe olur.
- Web/PWA tarayıcı kısıtları: `OS.has_feature("web")` iken UDP soketi veya WebSocket sunucusu açılmaz; yalnızca HTTP `fetch` ve `ws://`/`wss://` istemcisi kullanılır.
- `TuningPanel` değişmezi: `CharacterDefs.DEFS[char_id]` içine sayısal olmayan dizi konmaz.
- `user://player.json` mevcut formatıyla geriye dönük uyumlu kalır; yeni ayarlar `user://settings.json`'da saklanır.
- PowerShell 5.1 komutu zincirlerken `&&` kullanılmaz, `;` kullanılır.

## Review Focus

- **Özel oda sızıntısı / 404 riski:** `is_private = true` odalar `GET /api/rooms` ve LAN açık listesinde asla görünmemeli, ancak 4 harfli kodla hem LAN kod çözümlemesinde hem `/ws/<KOD>` proxy'sinde hatasız bağlanmalı. *(Task 3 ve Task 4 testleriyle sabitlenir)*
- **3 sn karakter değişim suistimali ve devre arası:** Doğuş sonrası ilk saldırı/hasar/bayrak alımında `swap_window` anında `0.0` olmalı; devre arası (`on_halftime_swap`) geldiğinde bekleyen `pending_char_id` uygulanıp 3 sn pencere yenilenmeli. *(Task 1 testiyle sabitlenir)*
- **Maç ortası drop-in sırasında bayrak taşıyan botun çıkarılması:** `fill_bots = true` maçında yeni insan girerken takımdan çıkarılan bot bayrak taşıyorsa bayrak yere düşmeli ve takımda 3'ten fazla dövüşçü (4v3) oluşmamalı. *(Task 2 testiyle sabitlenir)*
- **Headless oda kaynak sızıntısı ve limit/bozuk istek dayanıklılığı:** Yönetilen oda sayısı `4`'e ulaşınca `POST /api/rooms/create` `429` dönmeli; 0 oyuncu kalan `--idle-exit` sunucu zamanlayıcısı dolduğunda kapanma sinyali üretmeli; bozuk JSON veya bilinmeyen `/ws/<KOD>` sunucuyu çökertmeden `400`/`404` dönmeli. *(Task 2 ve Task 4 testleriyle sabitlenir)*
- **Bozuk veya sınır dışı `settings.json`:** Bozuk JSON, eksik alan veya sınır dışı değer (`touch_scale = 99.0`, `master_volume = -5.0`) yüklendiğinde çökmeden güvenli aralığa/varsayılana dönmeli. *(Task 5 testiyle sabitlenir)*

---

### Task 1: Simülasyon Kuralları — 3 sn Karakter Değişim Penceresi ve 3-2-1 Maç Geri Sayımı

**Files:**
- Modify: [sim/tuning.gd](file:///c:/work/kaos-arena/sim/tuning.gd)
- Modify: [sim/fighter.gd](file:///c:/work/kaos-arena/sim/fighter.gd)
- Modify: [sim/combat.gd](file:///c:/work/kaos-arena/sim/combat.gd)
- Modify: [sim/ctf_rules.gd](file:///c:/work/kaos-arena/sim/ctf_rules.gd)
- Modify: [sim/world.gd](file:///c:/work/kaos-arena/sim/world.gd)
- Test: `tests/test_swap_window_and_countdown.gd`

**Interfaces:**
- Consumes: `CharacterDefs.IDS`, `CharacterDefs.ability_pool()`, `CharacterDefs.default_loadout()`, `Fighter.spawn_at()`, `World.step()`, `World.apply_damage()`, `World.on_halftime_swap()`.
- Produces:
  - `Tuning.SPAWN_SWAP_WINDOW := 3.0`, `Tuning.MATCH_COUNTDOWN := 3.0`
  - `Fighter.swap_window: float`, `Fighter.pending_char_id: StringName`, `Fighter.pending_slot1: StringName`, `Fighter.pending_slot2: StringName`
  - `Fighter.apply_character_swap(new_char: StringName, s1: StringName, s2: StringName) -> void`
  - `World.countdown_timer: float`, `World.start_countdown(sec: float = Tuning.MATCH_COUNTDOWN) -> void`
  - `World.request_fighter_loadout(id: int, char_id: StringName, s1: StringName, s2: StringName, allow_anytime := false) -> Dictionary` → `{"applied": bool, "queued": bool}`
  - Event: `{"type": "match_start"}`

- [ ] **Step 1: Write the failing test** (`tests/test_swap_window_and_countdown.gd`)

```gdscript
extends CombatTestCase


func test_swap_window_allows_within_3s_and_queues_after_expiry():
	make_world()
	var f := put(1, 0, &"blade", 300)
	assert_near(f.swap_window, 3.0, 0.01)
	var r1 := w.request_fighter_loadout(1, &"archer", &"volley", &"vault", false)
	assert_true(r1.applied and not r1.queued)
	assert_eq(f.char_id, &"archer")
	assert_near(f.pos.x, 300.0, 1.0)
	run(3.1)
	assert_near(f.swap_window, 0.0, 0.01)
	var r2 := w.request_fighter_loadout(1, &"earth", &"wall", &"orbit", false)
	assert_true(not r2.applied and r2.queued)
	assert_eq(f.char_id, &"archer")
	assert_eq(f.pending_char_id, &"earth")
	# Ölüm sonrası yeniden doğuşta bekleyen karakter uygulanır ve fermanlar korunur
	f.add_ferman(&"iron_body")
	w.apply_damage(f, 999, null, Vector2.RIGHT, &"combo")
	assert_true(not f.alive)
	run(Tuning.RESPAWN_TIME + 0.1)
	assert_true(f.alive)
	assert_eq(f.char_id, &"earth")
	assert_eq(f.special2_id, &"orbit")
	assert_true(f.has_ferman(&"iron_body"))
	assert_eq(f.pending_char_id, &"")
	assert_near(f.swap_window, 3.0, 0.15)


func test_swap_window_locks_on_attack_damage_or_flag_and_halftime_applies_pending():
	var m := MapData.load_file("res://maps/arena_04.txt")
	w = World.new(m, CtfRules.MODE_CTF)
	var f1 := w.add_fighter(1, 0, &"blade")
	var f2 := w.add_fighter(2, 1, &"chain")
	# 1) Saldırı anında kilit
	w.step({1: press(true, false, Vector2.RIGHT)})
	assert_near(f1.swap_window, 0.0, 0.001, "saldırı swap_window'u kilitler")
	# 2) Hasar alma anında kilit
	f2.invuln = 0.0
	w.apply_damage(f2, 10, f1, Vector2.RIGHT, &"combo")
	assert_near(f2.swap_window, 0.0, 0.001, "hasar alma swap_window'u kilitler")
	# 3) Bayrak alma anında kilit
	f1.spawn_at(w.ctf.flags[1].pos)
	assert_near(f1.swap_window, 3.0, 0.01)
	w.step({})
	assert_eq(f1.carrying, 1)
	assert_near(f1.swap_window, 0.0, 0.001, "bayrak alma swap_window'u kilitler")
	# 4) Devre arası bekleyen seçimi uygular ve 3 sn pencereyi açar
	w.request_fighter_loadout(1, &"archer", &"volley", &"caltrop", false)
	assert_eq(f1.pending_char_id, &"archer")
	w.ctf.trigger_halftime(w)
	assert_eq(f1.char_id, &"archer")
	assert_near(f1.swap_window, 3.0, 0.01)


func test_match_countdown_freezes_world_preserves_swap_window_and_emits_match_start():
	make_world()
	var f := put(1, 0, &"blade", 300)
	w.start_countdown(1.0)
	var start_pos := f.pos
	var start_time := w.ctf.time_left
	var move_inp := InputFrame.new()
	move_inp.move = Vector2.RIGHT
	for i in 30:
		w.step({1: move_inp})
	assert_near(f.pos.x, start_pos.x, 0.01, "geri sayımda hareket kilitli")
	assert_near(w.ctf.time_left, start_time, 0.001, "geri sayımda maç saati akmaz")
	assert_near(f.swap_window, 3.0, 0.01, "geri sayımda swap_window azalmaz")
	var started := false
	for i in 40:
		w.step({})
		for ev in w.events:
			if ev.type == "match_start":
				started = true
	assert_true(started, "geri sayım bitince match_start olayı")
	assert_near(w.countdown_timer, 0.0, 0.001)
```

- [ ] **Step 2: Run test to verify it fails**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd -- test_swap_window_and_countdown`
Expected: FAIL (parse/method error: `swap_window` / `request_fighter_loadout` / `start_countdown` tanımsız).

- [ ] **Step 3: Implement sim rules in `sim/tuning.gd`, `sim/fighter.gd`, `sim/combat.gd`, `sim/ctf_rules.gd`, `sim/world.gd`**
  - [sim/tuning.gd](file:///c:/work/kaos-arena/sim/tuning.gd): `const SPAWN_SWAP_WINDOW := 3.0` ve `const MATCH_COUNTDOWN := 3.0` ekle.
  - [sim/fighter.gd](file:///c:/work/kaos-arena/sim/fighter.gd): `swap_window := 0.0`, `pending_char_id: StringName = &""`, `pending_slot1: StringName = &""`, `pending_slot2: StringName = &""` ekle. `apply_character_swap(new_char: StringName, s1: StringName, s2: StringName) -> void` metodu `char_id`, `def`, `set_loadout(s1, s2)` günceller, `hp = max_hp()`, aktif saldırı/yetenek/beklemeleri temizler (`pos`, `team`, `fermans`, `swap_window` korunur). `spawn_at()` içinde `pending_char_id != &""` ise önce `apply_character_swap(pending_char_id, pending_slot1, pending_slot2)` çağırıp `pending_*` temizle ve her doğuşta `swap_window = Tuning.SPAWN_SWAP_WINDOW` ata.
  - [sim/combat.gd](file:///c:/work/kaos-arena/sim/combat.gd): `_start_attack()` başında `f.swap_window = 0.0` yap.
  - [sim/ctf_rules.gd](file:///c:/work/kaos-arena/sim/ctf_rules.gd): bayrak/altın sancak pickup anında `f.swap_window = 0.0` yap.
  - [sim/world.gd](file:///c:/work/kaos-arena/sim/world.gd): `countdown_timer := 0.0` ve `start_countdown(sec := Tuning.MATCH_COUNTDOWN) -> void` ekle. `step()` başında `countdown_timer > 0.0` ise yalnızca `countdown_timer = maxf(countdown_timer - dt, 0.0)` azalt, `0.0` olunca `events.append({"type": "match_start"})`, `tick += 1`, return. Normal `step()` içinde canlı dövüşçülerde `f.swap_window = maxf(f.swap_window - dt, 0.0)`. `apply_damage()` içinde hasar uygulandığında (`amount > 0`) `target.swap_window = 0.0`. `request_fighter_loadout(id: int, char_id: StringName, s1: StringName, s2: StringName, allow_anytime := false) -> Dictionary` ekle.

- [ ] **Step 4: Run full test suite to verify pass**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd`
Expected: Tüm yeni ve mevcut 262 test PASS (`0 başarısız`).

- [ ] **Step 5: Commit (if `.git/index.lock` writable, else stage note for final commit)**

Run: `git add sim/ tests/test_swap_window_and_countdown.gd; git commit -m "feat(sim): add 3s spawn swap window and match countdown"`

---

### Task 2: Ağ Modeli, Dinamik Port, Bot Doldurma ve Maç Ortası Drop-in/Backfill

**Files:**
- Modify: [net/net_room.gd](file:///c:/work/kaos-arena/net/net_room.gd)
- Modify: [net/net_codec.gd](file:///c:/work/kaos-arena/net/net_codec.gd)
- Modify: [net/net_session.gd](file:///c:/work/kaos-arena/net/net_session.gd)
- Test: `tests/test_room_and_bot_fill.gd`

**Interfaces:**
- Consumes: Task 1's `World.start_countdown()`, `World.request_fighter_loadout()`, `World.countdown_timer`, `Fighter.swap_window`, `BotAi.compute_input()`, `BotAi.pick_ferman_for_bot()`.
- Produces:
  - `NetRoom`: `room_name: String`, `is_private: bool`, `fill_bots: bool`, `bot_names: Dictionary` (id -> String), serialized in `to_dict()` / `apply_dict()`.
  - `NetCodec.pack_world()` / `apply_snapshot()`: `"cd"` (`w.countdown_timer`) and fighter index 46 (`f.swap_window`).
  - `NetSession`:
    - Signal: `loadout_feedback(applied: bool, queued: bool, char_id: StringName)`, `idle_timeout_reached()`
    - `const PORT_MIN := 7777`, `const PORT_MAX := 7790`
    - `active_port: int`, `idle_exit_sec: float`, `idle_elapsed: float`, `net_bot_ids: Array[int]`
    - `host_room(port: int, player_name: String, map_idx := 0, fixed_code := "", room_name := "", mode_idx := 0, is_private := false) -> Error`
    - `start_dedicated(port: int, map_idx := 0, fixed_code := "", room_name := "", mode_idx := 0, is_private := false, p_idle_exit := 0.0) -> Error`
    - `request_fill_bots(enabled: bool) -> void`
    - `all_fighter_names() -> Dictionary` (insan + bot adları birleşik)

- [ ] **Step 1: Write the failing test** (`tests/test_room_and_bot_fill.gd`)

```gdscript
extends CombatTestCase


func test_net_room_roundtrip_metadata_and_codec_countdown_swap_window():
	var r := NetRoom.new("K7PR")
	r.room_name = "Akşam Maçı"
	r.is_private = true
	r.fill_bots = true
	r.bot_names = {101: "Bot Zincirci"}
	var r2 := NetRoom.new()
	r2.apply_dict(r.to_dict())
	assert_eq(r2.room_name, "Akşam Maçı")
	assert_true(r2.is_private and r2.fill_bots)
	assert_eq(r2.bot_names.get(101, ""), "Bot Zincirci")

	var m := MapData.load_file("res://maps/arena_04.txt")
	var srv := World.new(m)
	var f := srv.add_fighter(1, 0, &"archer")
	f.swap_window = 1.75
	srv.start_countdown(2.5)
	var snap := NetCodec.decode(NetCodec.encode(NetCodec.pack_world(srv, [], {})))
	var cli := World.new(m)
	NetCodec.apply_snapshot(cli, snap)
	assert_near(cli.countdown_timer, 2.5, 0.02)
	assert_near((cli.fighters[1] as Fighter).swap_window, 1.75, 0.05)


func test_fill_bots_mid_match_dropin_evicts_bot_drops_flag_and_backfills_on_disconnect():
	var srv := NetSession.new()
	srv._ready()
	var err := srv.host_room(17810, "Host", 0, "BOT1", "Bot Odası", CtfRules.MODE_CTF, false)
	assert_eq(err, OK)
	srv.request_fill_bots(true)
	srv.request_start_match()
	assert_eq(srv.world.fighters.size(), 6, "3v3 dolu")
	assert_eq(srv.net_bot_ids.size(), 5)
	assert_true(srv.world.countdown_timer > 2.5)
	# Geri sayımı bitir ve Takım 1'deki bir bota bayrak ver
	srv.world.countdown_timer = 0.0
	var red_bot: Fighter = null
	for bid in srv.net_bot_ids:
		var bf: Fighter = srv.world.fighters[bid]
		if bf.team == 1:
			red_bot = bf
			break
	assert_true(red_bot != null)
	red_bot.pos = srv.world.ctf.flags[0].pos
	srv.step_network(InputFrame.empty())
	assert_eq(red_bot.carrying, 0, "bot mavi bayrağı aldı")
	# Yeni insan (peer 42) maç ortasında katılıyor -> Takım 1'e atanmalı, bayraklı bot seçilse bile bayrak düşmeli, toplam 6 kalmalı
	srv._handle_server_packet(42, "join", {"code": "BOT1", "name": "GeçGelen"})
	assert_eq(srv.world.fighters.size(), 6, "4v3 olmadı, hâlâ 6 kişi")
	assert_true(srv.world.fighters.has(42))
	if not srv.world.fighters.has(red_bot.id):
		assert_eq(srv.world.ctf.flags[0].state, FlagState.DROPPED, "çıkarılan botun bayrağı düştü")
	# Gerçek oyuncu kopunca yerine bot doldurulur
	srv._on_peer_disconnected(42)
	assert_eq(srv.world.fighters.size(), 6, "kopan oyuncunun yerine bot geldi")
	assert_eq(srv.net_bot_ids.size(), 5)
	srv.leave()


func test_dedicated_idle_exit_timer_and_dynamic_port_fallback():
	var s1 := NetSession.new()
	var s2 := NetSession.new()
	s1._ready()
	s2._ready()
	assert_eq(s1.start_dedicated(17820, 0, "ID01", "Test", 0, false, 0.25), OK)
	assert_eq(s2.start_dedicated(17820, 0, "ID02", "Test2", 0, false, 0.25), OK)
	assert_true(s2.active_port != s1.active_port, "dolu portta otomatik sonraki porta geçti")
	var fired := [false]
	s1.idle_timeout_reached.connect(func(): fired[0] = true)
	for i in 20:
		s1.step_network(InputFrame.empty())
	assert_true(fired[0], "boş sunucu idle_exit sonunda sinyal verdi")
	s1.leave()
	s2.leave()
```

- [ ] **Step 2: Run test to verify it fails**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd -- test_room_and_bot_fill`
Expected: FAIL.

- [ ] **Step 3: Implement changes in `net/net_room.gd`, `net/net_codec.gd`, `net/net_session.gd`**
  - [net/net_room.gd](file:///c:/work/kaos-arena/net/net_room.gd): `room_name := ""`, `is_private := false`, `fill_bots := false`, `bot_names := {}` ekle ve `to_dict()` / `apply_dict()` içinde geriye dönük güvenli `.get()` ile taşı.
  - [net/net_codec.gd](file:///c:/work/kaos-arena/net/net_codec.gd): `pack_world()` sözlüğüne `"cd": w.countdown_timer`, her dövüşçü satırına (indeks 46) `f.swap_window` ekle; `apply_snapshot()` bunları geri yüklesin.
  - [net/net_session.gd](file:///c:/work/kaos-arena/net/net_session.gd):
    - `_start_server_with_fallback(port: int) -> Error`: `port` başarısız olursa `PORT_MIN..PORT_MAX` (veya `port+1..port+13`) dene, `active_port` sakla.
    - `host_room` ve `start_dedicated` imzalarını geriye dönük uyumlu varsayılan parametrelerle genişlet; `_build_server_world(false)` içinde `world.start_countdown()` çağır ve `room.fill_bots` açıksa her takımda 3'ten eksik yerleri `101..106` botlarla doldur (`net_bot_ids` + `room.bot_names`).
    - `_evict_team_bot(team: int)`: maç ortasında insan katılınca aynı takımdaki bir botu (öncelik bayrak taşımayan, yoksa bayrak taşıyanın bayrağını `world.ctf.on_fighter_died` ile düşürerek) çıkar.
    - `_backfill_team_bot(team: int)`: `STATE_MATCH` + `room.fill_bots` iken insan kopunca o takıma boş `101..106` ID'siyle bot ekle.
    - `_handle_server_packet("loadout")` ve `request_loadout()`: `world.request_fighter_loadout(pid, ..., room.state == NetRoom.STATE_LOBBY)` kullan ve `loadout_ack` paketi + `loadout_feedback` sinyali üret.
    - `_handle_server_packet("fill_bots")`: sadece `from_id == room.host_id` kabul eder.
    - `_step_server()`: `net_bot_ids` için `BotAi.compute_input`, `ferman_offer` olayında botlara `BotAi.pick_ferman_for_bot`, `mode == MODE_DEDICATED and idle_exit_sec > 0.0` iken `room.players.is_empty()` ise `idle_elapsed += 1.0 / Tuning.TICK_RATE` artırıp `idle_timeout_reached.emit()`.

- [ ] **Step 4: Run full test suite to verify pass**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd`
Expected: PASS (`0 başarısız`).

- [ ] **Step 5: Commit**

Run: `git add net/ tests/test_room_and_bot_fill.gd; git commit -m "feat(net): add room metadata, dynamic ports, fill_bots drop-in/backfill, and idle exit"`

---

### Task 3: LAN Otomatik Keşif (`LanDiscovery`) ve Birleşik Oda Tarayıcısı (`RoomBrowser`)

**Files:**
- Create: `net/lan_discovery.gd`
- Create: `net/room_browser.gd`
- Test: `tests/test_room_discovery.gd`

**Interfaces:**
- Consumes: `NetRoom` (`code`, `room_name`, `host_id`, `players`, `map_index`, `mode_index`, `state`, `is_private`).
- Produces:
  - `LanDiscovery` (`RefCounted`):
    - `const BROADCAST_PORT := 7778`, `const BEACON_INTERVAL := 1.0`, `const ROOM_TTL := 4.5`
    - `static func build_beacon(room: NetRoom, port: int) -> Dictionary`
    - `static func parse_beacon(raw: String, sender_ip: String) -> Dictionary`
    - `start_advertising() -> void`, `stop_advertising() -> void`, `tick_advertise(dt: float, room: NetRoom, port: int) -> void`
    - `start_listening() -> bool`, `stop_listening() -> void`, `poll(now_sec: float) -> void`
    - `ingest_packet(raw: String, sender_ip: String, now_sec: float) -> void` (test edilebilir saf giriş)
    - `get_public_rooms(now_sec: float) -> Array[Dictionary]`
    - `resolve_private_code(code: String, now_sec: float) -> Dictionary` (özel/açık tüm aktif odalardan kodla URL çözer)
  - `RoomBrowser` (`Node`):
    - Signal: `rooms_changed(rooms: Array)`
    - `static func merge_rooms(lan_rooms: Array, http_rooms: Array, is_web: bool, ws_origin: String) -> Array[Dictionary]`
    - `set_api_origin(http_origin: String, ws_origin: String) -> void`
    - `start_browsing() -> void`, `stop_browsing() -> void`, `refresh_now() -> void`
    - `get_rooms() -> Array[Dictionary]`, `resolve_lan_code(code: String) -> String`

- [ ] **Step 1: Write the failing test** (`tests/test_room_discovery.gd`)

```gdscript
extends TestCase


func test_lan_beacon_hides_private_rooms_from_public_list_but_resolves_by_code():
	var pub := NetRoom.new("PUB1")
	pub.room_name = "Açık Oda"
	pub.add_player(1, "Ali")
	var priv := NetRoom.new("PRV2")
	priv.room_name = "Gizli Oda"
	priv.is_private = true
	priv.add_player(1, "Veli")

	var disc := LanDiscovery.new()
	disc.ingest_packet(JSON.stringify(LanDiscovery.build_beacon(pub, 7777)), "192.168.1.20", 10.0)
	disc.ingest_packet(JSON.stringify(LanDiscovery.build_beacon(priv, 7778)), "192.168.1.21", 10.0)

	var list := disc.get_public_rooms(11.0)
	assert_eq(list.size(), 1, "özel oda açık listeye sızmaz")
	assert_eq(list[0].code, "PUB1")
	assert_eq(list[0].url, "ws://192.168.1.20:7777")
	assert_eq(int(list[0].players), 1, "insan oyuncu sayısı")

	var found := disc.resolve_private_code("prv2", 11.0)
	assert_eq(found.get("url", ""), "ws://192.168.1.21:7778", "özel oda kodla çözümlendi")
	assert_eq(disc.get_public_rooms(16.0).size(), 0, "4.5 sn TTL sonrası düştü")


func test_room_browser_merges_and_deduplicates_lan_and_http_rooms():
	var lan := [{"code": "K7PR", "name": "Hatem", "host": "Hatem", "players": 2, "max_players": 6, "map_index": 0, "mode_index": 0, "state": 0, "url": "ws://192.168.1.10:7777", "source": "Wi-Fi"}]
	var http := [
		{"code": "K7PR", "name": "Hatem", "host": "Hatem", "players": 2, "max_players": 6, "map_index": 0, "mode_index": 0, "state": 0, "ws_path": "/ws/K7PR"},
		{"code": "TUN9", "name": "Tünel Odası", "host": "Ayşe", "players": 1, "max_players": 6, "map_index": 1, "mode_index": 2, "state": 1, "ws_path": "/ws/TUN9"},
	]
	var desktop := RoomBrowser.merge_rooms(lan, http, false, "ws://127.0.0.1:8080")
	assert_eq(desktop.size(), 2, "aynı kod tekilleşti")
	assert_eq(desktop[0].url, "ws://192.168.1.10:7777", "masaüstünde LAN öncelikli")
	var web := RoomBrowser.merge_rooms(lan, http, true, "wss://ornek.trycloudflare.com")
	assert_eq(web[0].url, "wss://ornek.trycloudflare.com/ws/K7PR", "webde WSS proxy öncelikli")
```

- [ ] **Step 2: Run test to verify it fails**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd -- test_room_discovery`
Expected: FAIL.

- [ ] **Step 3: Create `net/lan_discovery.gd` and `net/room_browser.gd`**
  - `net/lan_discovery.gd`: `PacketPeerUDP` ile yayın (`set_broadcast_enabled(true)`, hedef `255.255.255.255` ve `127.0.0.1` port `7778`) ve dinleme (`bind(7778)` hata verirse sessizce `false` döner). `OS.has_feature("web")` iken tüm UDP çağrıları no-op.
  - `net/room_browser.gd`: `LanDiscovery` + `HTTPRequest` (`GET <http_origin>/api/rooms`, 2.5 sn periyot + manuel `refresh_now()`). Web'de `http_origin`/`ws_origin` otomatik `window.location` üzerinden çözülür.

- [ ] **Step 4: Run test to verify it passes**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd -- test_room_discovery`
Expected: PASS.

- [ ] **Step 5: Commit**

Run: `git add net/lan_discovery.gd net/room_browser.gd tests/test_room_discovery.gd; git commit -m "feat(net): add UDP LAN discovery and unified room browser"`

---

### Task 4: Çok Odalı `tools/serve_pwa.mjs` (UDP Dinleyici, `/api/rooms`, `/ws/<KOD>` Proxy ve Headless Başlatıcı)

**Files:**
- Modify: [tools/serve_pwa.mjs](file:///c:/work/kaos-arena/tools/serve_pwa.mjs)
- Create: `tools/test_serve_pwa.mjs`

**Interfaces:**
- Consumes: Task 3's UDP `7778` beacon format (`proto: "kaos_room_v1"`), Task 2's dedicated CLI flags (`--server --port=<p> --code=<KOD> --map=<m> --mode=<md> --room-name=<ad> --idle-exit=60 [--private]`).
- Produces:
  - Exported `createPwaServer(opts)` (test edilebilir) + CLI giriş noktası (doğrudan `node tools/serve_pwa.mjs` çalıştırıldığında dinler).
  - `GET /api/health` → `{ok: true, can_create: bool, managed: int, max_managed: 4}`
  - `GET /api/rooms` → açık odalar JSON dizisi (`private === true` olanlar hariç)
  - `POST /api/rooms/create` → `201 {code, ws_path, port}` veya `400`/`429`/`503` Türkçe hata JSON
  - `UPGRADE /ws/<CODE>` → kayıtlı odanın `host:port` hedefine TCP tüneli (`404` bilinmeyen kod)

- [ ] **Step 1: Write the failing Node.js test** (`tools/test_serve_pwa.mjs`)

Assert with `node:assert/strict`:
1. `GET /api/health` returns `200`, `ok: true`, `max_managed: 4`.
2. Sending a public UDP beacon (`code: "PUB1"`, `private: false`) and a private UDP beacon (`code: "PRV2"`, `private: true`) pointing to a local mock TCP echo server:
   - `GET /api/rooms` contains ONLY `"PUB1"` (`"PRV2"` is excluded!).
   - WebSocket/HTTP upgrade request to `/ws/PRV2` successfully proxies to the mock TCP server (proving private rooms route by code without 404!).
   - Upgrade to `/ws/NOPE` receives `HTTP/1.1 404`.
3. `POST /api/rooms/create` with invalid JSON returns `400`; with a stubbed `spawnRoom` factory, creating 4 rooms returns `201` with unique codes and `/ws/<CODE>`, and the 5th returns `429`.

- [ ] **Step 2: Run test to verify it fails**

Run: `node tools/test_serve_pwa.mjs`
Expected: FAIL (`createPwaServer` not exported).

- [ ] **Step 3: Refactor and extend `tools/serve_pwa.mjs`**
  - Export `createPwaServer({ root, port, defaultWsPort, udpPort, maxManaged, godotBin, spawnRoom })`.
  - Keep `dgram.createSocket({ type: 'udp4', reuseAddr: true })` listening on `udpPort` (default `7778`) to ingest `kaos_room_v1` beacons into `rooms` Map (`5000 ms` TTL).
  - Add `/api/health`, `/api/rooms`, `/api/rooms/create` (with CORS headers, `no-cache`, JSON body cap 8 KB, `429` when `managed.size >= maxManaged`, `400` on invalid JSON).
  - In `spawnRoom` default implementation: locate `process.env.GODOT_BIN` or `%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe`, spawn `--headless --path <projectRoot> -- --server --port=<p> --code=<code> --map=<m> --mode=<md> --room-name=<name> --idle-exit=60` (+ `--private` if requested), resolve on `KAOS_SERVER_READY` stdout line (8 s timeout), clean up `managed` Map on child exit.
  - Upgrade handler: match `/^\/ws\/([A-Za-z0-9]{2,8})/i`, look up uppercase code in `rooms` (both public and private), proxy raw TCP to `room.ip:room.port`; `/` or `/ws` falls back to sole active room or `127.0.0.1:defaultWsPort`.
  - Ensure `process.on('SIGINT'/'SIGTERM')` terminates any spawned child Godot processes cleanly.

- [ ] **Step 4: Run Node.js test and syntax check**

Run: `node --check tools/serve_pwa.mjs; node tools/test_serve_pwa.mjs`
Expected: PASS (exit code 0).

- [ ] **Step 5: Commit**

Run: `git add tools/serve_pwa.mjs tools/test_serve_pwa.mjs; git commit -m "feat(pwa): add multi-room directory, /ws/<code> proxy, and headless room spawner"`

---

### Task 5: Merkezi Kalıcı Ayar Deposu (`SettingsStore`) ve Ayarlar Ekranı (`SettingsUi`)

**Files:**
- Create: `game/settings_store.gd`
- Create: `game/settings_ui.gd`
- Modify: [game/world_view.gd](file:///c:/work/kaos-arena/game/world_view.gd)
- Modify: [game/touch_controls.gd](file:///c:/work/kaos-arena/game/touch_controls.gd)
- Test: `tests/test_settings_store.gd`

**Interfaces:**
- Consumes: `Palette`, `AudioServer`, `DisplayServer`.
- Produces:
  - `SettingsStore` (`RefCounted`):
    - Signal: `changed()`
    - Fields: `master_volume: float`, `muted: bool`, `fullscreen: bool`, `screen_shake: float`, `show_minimap: bool`, `touch_mode: int` (`0: Otomatik, 1: Açık, 2: Kapalı`), `aim_assist: float`, `touch_scale: float`, `dev_mode: bool`
    - `load_from(path := "user://settings.json") -> void`, `save_to(path := "user://settings.json") -> void`, `reset_defaults() -> void`, `apply_to_dict(d: Dictionary) -> void`, `to_dict() -> Dictionary`
    - `apply_audio_and_display() -> void`
  - `SettingsUi` (`CanvasLayer`, `layer = 24`):
    - Signal: `closed()`
    - `bind_store(store: SettingsStore) -> void`, `open() -> void`, `close() -> void`, `is_open() -> bool`
  - `WorldView.shake_scale: float = 1.0` (multiplies `shake_offset`)
  - `TouchControls.button_scale: float = 1.0`, `TouchControls.apply_mode(mode: int) -> void`

- [ ] **Step 1: Write the failing test** (`tests/test_settings_store.gd`)

```gdscript
extends TestCase


func test_settings_store_defaults_roundtrip_and_clamps_malformed_values():
	var s := SettingsStore.new()
	assert_near(s.master_volume, 0.85, 0.001)
	assert_true(not s.dev_mode and s.show_minimap)

	s.apply_to_dict({
		"master_volume": -5.0, "screen_shake": 9.0, "touch_scale": 99.0,
		"touch_mode": 42, "aim_assist": 0.5, "dev_mode": true, "muted": true,
	})
	assert_near(s.master_volume, 0.0, 0.001, "alt sınır kırpıldı")
	assert_near(s.screen_shake, 1.0, 0.001, "üst sınır kırpıldı")
	assert_near(s.touch_scale, 1.15, 0.001, "buton ölçeği 0.85..1.15 aralığında")
	assert_eq(s.touch_mode, 0, "geçersiz mod varsayılana döndü")
	assert_true(s.dev_mode and s.muted)

	var tmp := "user://test_settings_tmp.json"
	s.save_to(tmp)
	var s2 := SettingsStore.new()
	s2.load_from(tmp)
	assert_true(s2.dev_mode and s2.muted)
	assert_near(s2.aim_assist, 0.5, 0.001)

	# Bozuk JSON dosyası çökmeden varsayılana döner
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string("{bozuk_json!!!")
	f.close()
	var s3 := SettingsStore.new()
	s3.load_from(tmp)
	assert_near(s3.master_volume, 0.85, 0.001)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
```

- [ ] **Step 2: Run test to verify it fails**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd -- test_settings_store`
Expected: FAIL.

- [ ] **Step 3: Implement `SettingsStore`, `SettingsUi`, and `WorldView`/`TouchControls` hooks**
  - Create `game/settings_store.gd` with safe JSON parse, clamping (`master_volume: 0..1`, `screen_shake: 0..1`, `touch_scale: 0.85..1.15`, `aim_assist: 0..1`, `touch_mode: 0..2`), and `apply_audio_and_display()` (`AudioServer.set_bus_volume_db`, `set_bus_mute`, `DisplayServer.window_set_mode` skipped in headless/web when unsupported).
  - Create `game/settings_ui.gd`: 3-tab modal (`Ses`, `Görüntü`, `Kontroller` including keyboard controls reference card & `Geliştirici Modu` checkbox) + `Varsayılana Sıfırla` + `Kapat` buttons; all changes call `store.save_to()` & `store.changed.emit()`.
  - Modify [game/world_view.gd](file:///c:/work/kaos-arena/game/world_view.gd): add `var shake_scale := 1.0` and multiply final `shake_offset` by `shake_scale`.
  - Modify [game/touch_controls.gd](file:///c:/work/kaos-arena/game/touch_controls.gd): add `var button_scale := 1.0` (applied in `_layout_buttons` to button radii and offsets) and `apply_mode(mode: int)` (`0` auto detect, `1` always on, `2` always off).

- [ ] **Step 4: Run full test suite**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd`
Expected: PASS (`0 başarısız`).

- [ ] **Step 5: Commit**

Run: `git add game/settings_store.gd game/settings_ui.gd game/world_view.gd game/touch_controls.gd tests/test_settings_store.gd; git commit -m "feat(ui): add persistent SettingsStore, SettingsUi, shake scale, and touch sizing"`

---

### Task 6: Oyun İçi Hızlı Butonlar, Duraklatma Menüsü (`PauseUi`) ve `LoadoutPanel` Kuyruk Geri Bildirimi

**Files:**
- Create: `game/pause_ui.gd`
- Modify: [game/loadout_panel.gd](file:///c:/work/kaos-arena/game/loadout_panel.gd)

**Interfaces:**
- Consumes: `CharacterDefs`, `Palette`.
- Produces:
  - `PauseUi` (`CanvasLayer`, `layer = 19`):
    - Signals: `resume_requested()`, `loadout_requested()`, `settings_requested()`, `restart_requested()`, `return_lobby_requested()`, `quit_to_menu_requested()`
    - `set_hud_visible(v: bool) -> void` (menü açıkken üst hızlı butonları gizler)
    - `open_pause(is_networked: bool, is_host: bool, in_match: bool) -> void`, `close_pause() -> void`, `is_pause_open() -> bool`
    - `sync_swap_badge(swap_window: float, pending_char: StringName, allow_anytime: bool) -> void`
  - `LoadoutPanel.set_match_status(swap_window: float, pending_char: StringName, allow_anytime: bool) -> void`

- [ ] **Step 1: Create `game/pause_ui.gd`**
  - Top-right bar (`PRESET_TOP_RIGHT`, `offset_top = 10`, height `38`): two compact touch-friendly buttons (`Karakter` + `☰ Menü`), `focus_mode = Control.FOCUS_NONE`.
  - When `swap_window > 0.0` and `not allow_anytime`: `Karakter` button highlights gold (`#fde047`) with text `"Karakter (%.1fs)"`. When `pending_char != &""`: shows `"Sonraki: <Ad>"`.
  - Pause modal (`CenterContainer` + `PanelContainer` with dim backdrop): `Devam Et`, `Karakter / Yetenek`, `Ayarlar`, `Maçı Yeniden Başlat` (visible only when `not is_networked`), `Lobiye Dön` (visible only when `is_networked and is_host and in_match`), `Ana Menüye Çık`.

- [ ] **Step 2: Update [game/loadout_panel.gd](file:///c:/work/kaos-arena/game/loadout_panel.gd)**
  - Add a status banner `Label` right under the title updated by `set_match_status(swap_window, pending_char, allow_anytime)`:
    - `allow_anytime`: `"Lobi / Antrenman — Seçimin anında uygulanır"`
    - `swap_window > 0.0`: `"Doğuş değişim süresi: %.1f sn (anında uygulanır)"` (altın)
    - `pending_char != &""`: `"Süre doldu — Bir sonraki doğuşta: %s"` (mavi)
    - Otherwise: `"Süre doldu — Yeni seçimin bir sonraki doğuşta uygulanır"` (turuncu)
  - Make panel width responsive (`minf(640.0, viewport_x - 24.0)`) so it fits cleanly on mobile landscape screens.

- [ ] **Step 3: Verify scripts compile cleanly in Godot headless**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd -- test_sanity`
Expected: PASS (`0 başarısız`, sıfır GDScript parse hatası).

- [ ] **Step 4: Commit**

Run: `git add game/pause_ui.gd game/loadout_panel.gd; git commit -m "feat(ui): add PauseUi quick buttons and LoadoutPanel swap-window status"`

---

### Task 7: Yenilenmiş İki Sütunlu Ana Menü (`MenuUi`)

**Files:**
- Modify: [game/menu_ui.gd](file:///c:/work/kaos-arena/game/menu_ui.gd)

**Interfaces:**
- Consumes: `NetRoom.normalize_code`, `CtfRules.MODE_NAMES`, `LobbyUi.MAP_LABELS`, `LoadoutPanel.CHAR_NAMES`.
- Produces:
  - Signals:
    - `quick_match_requested(player_name: String, map_idx: int, mode_idx: int, team_size: int)`
    - `training_requested(player_name: String)`
    - `host_requested(player_name: String, room_name: String, map_idx: int, mode_idx: int, is_private: bool, port: int)`
    - `web_create_room_requested(player_name: String, room_name: String, map_idx: int, mode_idx: int, is_private: bool)`
    - `join_requested(player_name: String, url: String, code: String)`
    - `refresh_rooms_requested()`
    - `settings_requested()`
    - `loadout_requested()`
  - Methods:
    - `set_rooms(rooms: Array) -> void`
    - `set_selected_char(char_id: StringName) -> void`
    - `set_web_can_create(can_create: bool) -> void`
    - `show_menu(msg := "") -> void`, `hide_menu() -> void`, `is_open() -> bool`, `set_status(msg: String, is_error := false) -> void`, `player_name() -> String`

- [ ] **Step 1: Redesign [game/menu_ui.gd](file:///c:/work/kaos-arena/game/menu_ui.gd) with responsive 2-column layout**
  - **Üst şerit:** `KAOS ARENA`, `Adın:` `LineEdit`, seçili karakter butonu (`Karakter: Zincirci`), `⚙ Ayarlar` butonu.
  - **Sol sütun — Açık Odalar:** Başlık + `↻ Yenile` butonu + `ScrollContainer` içinde oda kartları (her kartta: Oda Adı, `Wi-Fi`/`Sunucu` etiketi, `Mod · Harita`, `2/6`, `Lobide` yeşil / `Maçta` turuncu, tek tık `KATIL` butonu). Boş listede net Türkçe ipucu. En altta açılır/kapanır `▸ Kod / Adres ile Bağlan` bölümü (`Sunucu` URL + `Oda Kodu` + `KATIL`; Web'de `Sunucu` otomatik `wss://<location.host>` dolar ve `?oda=` okunur).
  - **Sağ sütun — Oyna:**
    - `+ YENİ ODA AÇ` kartı/açılır formu: Oda Adı, Mod, Harita, `Özel Oda (sadece 4 harfli kodla)` onay kutusu, `Odayı Başlat` (Web'de `web_create_room_requested`, masaüstü/APK'da `host_requested`).
    - `HIZLI MAÇ (Botlarla)` kartı/açılır formu: Mod, Harita, Takım (`1v1`, `2v2`, `3v3` — varsayılan `3v3`), `Maça Başla`.
    - `SERBEST ANTRENMAN` tek tık butonu.
  - Keep `user://player.json` load/save backward-compatible (`name`, `url`, `port`).

- [ ] **Step 2: Verify compile & sanity tests**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd -- test_sanity`
Expected: PASS (`0 başarısız`).

- [ ] **Step 3: Commit**

Run: `git add game/menu_ui.gd; git commit -m "feat(ui): redesign MenuUi with open room browser, room creation, and quick match"`

---

### Task 8: HUD, FermanUi, LobbyUi Mobil Çakışma Düzeltmeleri ve Geliştirici Tuşu Temizliği

**Files:**
- Modify: [game/ferman_ui.gd](file:///c:/work/kaos-arena/game/ferman_ui.gd)
- Modify: [game/hud.gd](file:///c:/work/kaos-arena/game/hud.gd)
- Modify: [game/lobby_ui.gd](file:///c:/work/kaos-arena/game/lobby_ui.gd)
- Modify: [game/tuning_panel.gd](file:///c:/work/kaos-arena/game/tuning_panel.gd)

**Interfaces:**
- Consumes: Task 1's `World.countdown_timer`, `Fighter.swap_window`; Task 2's `NetRoom.fill_bots`.
- Produces:
  - `Hud.show_minimap: bool = true`, `Hud.dev_mode: bool = false`, `Hud.training_mode: bool = false`
  - `LobbyUi` signal: `fill_bots_toggled(enabled: bool)`
  - `TuningPanel.dev_enabled: bool = false` (gates `KEY_F12`)

- [ ] **Step 1: Move [game/ferman_ui.gd](file:///c:/work/kaos-arena/game/ferman_ui.gd) to top-center (`PRESET_CENTER_TOP`)**
  - Replace bottom anchors with `PRESET_CENTER_TOP`, `offset_top = 122`, `offset_bottom = 274`, responsive half-width `minf(340.0, vp.x * 0.5 - 16.0)` in `_process` / `_ready`, so touch buttons at the bottom are 100% unobstructed.

- [ ] **Step 2: Upgrade [game/hud.gd](file:///c:/work/kaos-arena/game/hud.gd)**
  - Remove dead `SPECIAL_CD_KEYS` constant.
  - Add `var show_minimap := true`, `var dev_mode := false`, `var training_mode := false`.
  - Draw 3-2-1 countdown overlay when `_world.countdown_timer > 0.0` (large center digit `ceili(countdown_timer)` + mode objective subtitle: CTF `"Rakip bayrağı kap, üssüne getir!"`, Center Flag `"Altın Sancağı rakip kaleye taşı!"`, KOTH `"Sarı bölgeyi %100'e kadar tut!"`).
  - Draw compact 3-second swap-window bar below the top score panel when `not _in_lobby and not training_mode and me.alive and me.swap_window > 0.0`.
  - Gate `_draw_minimap` behind `show_minimap`.
  - Gate bottom-left dev shortcut bar behind `dev_mode or training_mode` (updated text: `"Tab: Yetenek · F1-F4: Karakter · F6: Bot · F7: Harita · F10: Mod · F12: Denge"`).
  - Fix `_draw_end_screen(vp)` vertical layout so `y0 + h <= vp.y - 126.0` (adjusting row height cleanly on short/mobile screens so it never overlaps `LobbyUi._post_panel`), and hide `"R: rövanş"` hint when `Palette.is_touch_device()`.

- [ ] **Step 3: Upgrade [game/lobby_ui.gd](file:///c:/work/kaos-arena/game/lobby_ui.gd)**
  - Shift `_lobby_panel.offset_top = 56` so it sits cleanly below `PauseUi`'s top-right quick buttons.
  - Add `signal fill_bots_toggled(enabled: bool)` and a `CheckBox` `"Botlarla Doldur (3v3)"` inside `_host_controls`, synced with `room.fill_bots` (blocking recursive signal emission).
  - Add `"Davet Linki"` copy button when `OS.has_feature("web")` (copies `window.location.origin + '/?oda=' + room.code` via `JavaScriptBridge` / `DisplayServer.clipboard_set`).

- [ ] **Step 4: Fix `KEY_F5` conflict in [game/tuning_panel.gd](file:///c:/work/kaos-arena/game/tuning_panel.gd)**
  - Add `var dev_enabled := false`, add `&"archer": "Kemankeş"` to `CHAR_NAMES`, and change the toggle key from `KEY_F5` to `KEY_F12` gated by `dev_enabled`.

- [ ] **Step 5: Verify compile & full test suite**

Run: `& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd`
Expected: PASS (`0 başarısız`).

- [ ] **Step 6: Commit**

Run: `git add game/ferman_ui.gd game/hud.gd game/lobby_ui.gd game/tuning_panel.gd; git commit -m "feat(ui): fix mobile HUD/Ferman/end-screen overlaps, add lobby fill-bots, move TuningPanel to F12"`

---

### Task 9: `game/main.gd` Tam Entegrasyon ve Uçtan Uca Smoke Test

**Files:**
- Modify: [game/main.gd](file:///c:/work/kaos-arena/game/main.gd)

**Interfaces:**
- Consumes: Tasks 1–8 (`SettingsStore`, `SettingsUi`, `PauseUi`, `LanDiscovery`, `RoomBrowser`, updated `MenuUi`, `LobbyUi`, `LoadoutPanel`, `Hud`, `TuningPanel`, `WorldView`, `TouchControls`, `NetSession`).
- Produces: Complete end-to-end game loop (Solo 3v3 Quick Match, Free Training, LAN/PWA Open Rooms, Pause, Settings, 3s swap rule, Dedicated CLI flags `--room-name=`, `--map=`, `--mode=`, `--private`, `--idle-exit=`).

- [ ] **Step 1: Wire all subsystems in [game/main.gd](file:///c:/work/kaos-arena/game/main.gd)**
  - Parse new dedicated CLI flags: `--room-name=`, `--map=`, `--mode=`, `--private`, `--idle-exit=`, pass into `net.start_dedicated(...)`, connect `net.idle_timeout_reached` to `get_tree().quit(0)`, and run `lan_discovery.tick_advertise(dt, net.room, net.active_port)` even in `dedicated_mode` so `serve_pwa.mjs` receives live player count updates!
  - Instantiate and connect `SettingsStore`, `SettingsUi`, `PauseUi`, `LanDiscovery`, `RoomBrowser` (including `HTTPRequest` for `POST /api/rooms/create` and `GET /api/health` on Web).
  - Replace `CHAR_KEYS` with `{KEY_F1: &"chain", KEY_F2: &"earth", KEY_F3: &"blade", KEY_F4: &"archer"}` (eliminating `F5` conflict).
  - Move hitbox debug to `KEY_F8` gated by `settings.dev_mode`; gate `KEY_F6`/`KEY_F7`/`KEY_F10`/`KEY_F11` (and move manual halftime test from `KEY_F8` to `KEY_F9`, since touch controls are now configured in `SettingsUi`) behind `training_mode or settings.dev_mode`.
  - Implement `_start_quick_match(pname, map_idx, mode_idx, team_size)` (spawns `team_size - 1` ally bots + `team_size` enemy bots with IDs `101..105`, `training_mode = false`, `dummy_mode = 2`, `world.start_countdown()`) and `_start_training(pname)` (`training_mode = true`, `dummy_mode = 0`, no countdown).
  - Update `_on_loadout_applied` and `_switch_character` to call `world.request_fighter_loadout(PLAYER_ID, ..., training_mode)` in solo and `net.request_loadout(...)` in multiplayer; show clear Turkish HUD notifications for immediate vs next-respawn swaps; pass live swap status to `PauseUi` and `LoadoutPanel`.
  - Pause solo simulation (`world.step`) when `pause_ui.is_pause_open()` or `settings_ui.is_open()`; in multiplayer keep stepping `net.step_network(InputFrame.empty())`.
  - In `MenuUi` join flow: if user enters a 4-letter code without custom URL on PC/APK, resolve via `room_browser.resolve_lan_code(code)` before falling back to URL field; on Web, resolve to `wss://<host>/ws/<CODE>`.

- [ ] **Step 2: Run full test suite + headless smoke tests**

Run:
```powershell
$godot = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path . -s res://tests/run_tests.gd
& $godot --headless --path . --quit-after 90 -- --solo --char=archer --demo-attack=2
& $godot --headless --path . -- --server --port=17855 --code=SMK1 --room-name=Smoke --idle-exit=1
```
Expected: All unit tests PASS (`0 başarısız`), `--solo` exits `0`, `--server --idle-exit=1` prints `KAOS_SERVER_READY port=17855 code=SMK1` and exits cleanly with code `0` after ~1s.

- [ ] **Step 3: Commit**

Run: `git add game/main.gd; git commit -m "feat(game): integrate open rooms, 3v3 quick match, 3s swap rules, settings, and pause UI"`

---

### Task 10: Tam Doğrulama, Web (PWA) ve Android APK Yeniden Derleme

**Files:**
- Verify: `build/web/index.html`, `build/android/KaosArena.apk`

**Interfaces:**
- Consumes: Tasks 1–9, [tools/build_web.ps1](file:///c:/work/kaos-arena/tools/build_web.ps1), [tools/build_apk.ps1](file:///c:/work/kaos-arena/tools/build_apk.ps1).
- Produces: Fresh release PWA bundle and signed Android APK containing the new icon and all gameplay/UI/room-browser upgrades.

- [ ] **Step 1: Run all GDScript tests and Node.js server tests**

Run:
```powershell
& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_tests.gd
node tools/test_serve_pwa.mjs
```
Expected: Both exit `0` with `0 başarısız`.

- [ ] **Step 2: Rebuild PWA (`build/web/`) and Android APK (`build/android/KaosArena.apk`)**

Run:
```powershell
powershell -ExecutionPolicy Bypass -File tools\build_web.ps1
powershell -ExecutionPolicy Bypass -File tools\build_apk.ps1
```
Expected: `build/web/index.html`, `build/web/index.pck`, `build/web/index.manifest.json`, and signed `build/android/KaosArena.apk` built cleanly without errors.
*(Not: Export templates `%APPDATA%\Godot\export_templates` okuduğu için sandbox dışı veya kullanıcı onayıyla çalışması gerekebilir.)*

- [ ] **Step 3: Final `git status` check**

Run: `git status --short`
Expected: Tüm kaynak ve test dosyaları temiz; yalnızca `build/` (`.gitignore`'da) güncellenmiş.
