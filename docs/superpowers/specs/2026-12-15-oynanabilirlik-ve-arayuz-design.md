# Kaos Arena — Oynanabilirlik, Açık Odalar ve Arayüz Tasarım Belgesi

**Tarih:** 2026-12-15  
**Hedef Dal:** `plan-2-profesyonel-gorunum`  
**Kapsam:** Proje (tam tasarım)

---

## 1. Amaç ve Neden

Kaos Arena'nın dövüş fiziği, 4 karakter sınıfı, 3 oyun modu ve Ferman kartları çalışır durumda; ancak oyunu gerçek bir kullanıcı açıp arkadaşlarıyla oynamaya kalktığında üç temel duvarla karşılaşıyor:

1. **Bağlanmak zahmetli:** Oyuncular manuel WebSocket URL'si, port ve 4 harfli kod taşımak zorunda; açılmış odaları görüp tıklayabilecekleri bir liste yok.
2. **Maç kuralları ve tek kişilik deneyim "test ekranı" gibi:** Tek kişilik modda botlar hareketsiz ve 1v3 dengesiz başlıyor; karakter maç ortasında sınırsızca değiştirilip full canla yeniden doğulabiliyor; maç başı geri sayımı yok; `F5` tuşu Kemankeş ile geliştirici paneli arasında çakışıyor.
3. **Arayüz, ayarlar ve mobil kullanım eksik:** Ana menü tek küçük kutuya sıkışmış; oyuncu ayarları ekranı yok; oyun içi duraklatma/menü butonu olmadığı için telefonda/PWA'da maça girince çıkılamıyor; Ferman kartları ve maç sonu ekranı mobil/küçük ekranlarda diğer bileşenlerin üstüne biniyor.

Bu tasarımın amacı; mevcut deterministik `sim/` çekirdeğini ve çalışan WebSocket ağ motorunu bozmadan oyunu **açıp 10 saniye içinde tek tıkla oda kurulan, listeden odaya girilen, adil kurallı ve hem masaüstünde hem telefonda pürüzsüz oynanan** bir hale getirmektir.

---

## 2. Hedefler, Kapsam Dışı ve Anti-Hedefler

### Hedefler
- **Tek tıkla açık odalar (LAN + PC Sunucu/Tünel):** Aynı Wi-Fi'daki PC ve APK'lar UDP ile birbirini otomatik keşfeder; `tools/serve_pwa.mjs` aynı odaları ve PWA'dan açılan odaları tek bir `/api/rooms` listesinde toplayıp `/ws/<KOD>` üzerinden proxy'ler.
- **PWA'dan oda açabilme:** Telefondaki PWA oyuncusu "Yeni Oda Aç" dediğinde PC'deki `serve_pwa.mjs` arka planda otomatik kapanan hafif bir headless Godot oda sunucusu başlatır ve o oyuncuyu oda lideri (`host`) yapar.
- **Adil karakter değişim kuralı:** Gerçek maçlarda doğduktan sonraki ilk **3 saniye** içinde (ve henüz saldırı yapmadan / hasar almadan / bayrak almadan) karakter/yetenek anında değiştirilebilir; 3 sn dolunca veya çatışmaya girince kilitlenir, sonraki seçimler **bir sonraki doğuşta** uygulanır.
- **Gerçek maç akışı ve bot dengesi:** 3-2-1 maç başı geri sayımı; tek kişilik "Hızlı Maç"ta varsayılan **3v3 aktif savaşçı botlar**; çok oyunculu lobide ev sahibinin açabileceği **"Botlarla Doldur (3v3)"** seçeneği.
- **Tam oyuncu arayüzü:** Yenilenmiş kartlı Ana Menü, kalıcı Ayarlar ekranı (`user://settings.json`), oyun içi Duraklatma + hızlı `☰` / `Karakter` butonları, sıfır çakışmalı Ferman ve Maç Sonu yerleşimi, temiz HUD (geliştirici araçları varsayılan gizli).

### Kapsam Dışı (Non-Goals)
- Bulutta 7/24 barındırılan harici bir oyun sunucusu (Render/Fly.io/VPS deploy bu fazın dışındadır).
- Masaüstü için özel tuş yeniden atama (keybind) editörü (standart tuşlar + net tuş rehberi yeterlidir).
- Hesap/giriş sistemi, kalıcı sıralama (ELO) veya sesli sohbet.
- Yeni karakter sınıfı, yeni harita veya savaş dengesi (hasar/hız) değişikliği.

### Anti-Hedefler (Neyin Başarısızlık Sayılacağı)
- Mevcut `sim/` katmanının SceneTree düğümlerine bağımlı hale gelmesi veya mevcut 262 birim testinin bozulması.
- Telefonda (PWA veya APK) maça girince menüye dönememe, karakter seçememe veya Ferman kartlarının dokunmatik butonların üstüne binmesi.
- Maç içinde karakter değiştirerek can fulleme veya rakip önünden ışınlanma açığı kalması.
- Arka planda açılan headless oda süreçlerinin oyuncular çıkınca sonsuza kadar PC RAM'inde asılı kalması.

---

## 3. Kısıtlar

- **Motor:** Godot 4.7.2 (GDScript).
- **Mimari ayrım:** `sim/` yalnızca saf deterministik `RefCounted` sınıflarından oluşur (`Node`, `Input`, `AudioServer` yok); tüm görsel/UI/ses `game/` içinde, ağ `net/` içinde kalır.
- **Web / PWA kısıtları:** Tarayıcı (WASM) UDP soketi açamaz ve WebSocket sunucusu dinleyemez; yalnızca `fetch` (HTTP/HTTPS) ve `WebSocket` (`ws://` / `wss://`) istemcisi olabilir. Godot Web ses motoru Secure Context (`https://` veya `http://localhost`) gerektirir.
- **Node.js sunucu kısıtı:** `tools/serve_pwa.mjs` sıfır harici `npm` bağımlılığı ile yalnızca Node.js yerleşik modüllerini (`http`, `net`, `dgram`, `child_process`, `fs`, `path`) kullanır.
- **Dil:** Tüm kullanıcı metinleri, butonlar, hata mesajları ve bildirimler doğal Türkçe olur.
- **Kayıtlı tercihler:** Oyuncu ayarları `user://settings.json`, oyuncu profili (ad, son sunucu) `user://player.json` dosyasında tutulur; mevcut `user://player.json` ile geriye dönük uyumluluk korunur.

---

## 4. Değerlendirilen Yaklaşımlar ve Seçilen Yol

| Yaklaşım | Özet | Artısı | Eksisi |
|---|---|---|---|
| **Yaklaşım A — Katmanlı Modüler Mimari *(Seçilen)*** | Mevcut `NetSession`/`NetTransport` korunur; yanına `LanDiscovery` (UDP) + çok odalı `serve_pwa.mjs` (dizin, `/ws/<kod>` proxy, headless oda başlatıcı) + `sim/` kuralları + yeni UI modülleri tek entegre planda eklenir. | Mevcut 262 test ve tahmin/uzlaştırma motoru risksiz kalır; PC, APK ve PWA ilk seferde birlikte çalışır; temiz modül sınırları. | Tek planda ~10–12 görev; PWA'dan oda açma sadece PC'de `serve_pwa.mjs` açıkken çalışır. |
| **Yaklaşım B — İki Aşamalı Teslimat** | 1. fazda arayüz, kurallar ve sadece LAN UDP; 2. fazda `serve_pwa.mjs` çok odalı proxy ve PWA oda açma. | İlk çalışan sürüm daha hızlı denenir. | 1. fazda telefon PWA'sı açık odaları görmez; menü/ağ katmanına iki kez dönülür. |
| **Yaklaşım C — Tek Merkezi Godot Çok-Odalı Sunucu** | Tek Godot `--server` sürecinde çoklu `World` için `NetTransport`/`NetSession`/`NetCodec` baştan çok-odalı yazılır. | Çoklu odada biraz daha az RAM. | Yüksek regresyon riski; LAN host akışıyla çifte bakım yükü. |

**Seçim:** Kullanıcı **Yaklaşım A**'yı seçti.

---

## 5. Tasarım Detayları

### 5.1. Birleşik Açık Odalar ve Çoklu Oda Ağ Katmanı

```mermaid
flowchart LR
    HOST["PC / APK Host"] -->|UDP 7778 Beacon| LAN["Wi-Fi PC / APK"]
    HOST -->|UDP 7778 Beacon| SRV["serve_pwa.mjs"]
    PWA_C["PWA Yeni Oda Ac"] -->|POST /api/rooms/create| SRV
    SRV -->|spawn --headless --server| HEAD["Headless Godot Oda"]
    HEAD -->|UDP 7778 Beacon| SRV
    SRV -->|GET /api/rooms| ALL["PWA / Uzak Istemci"]
    ALL -->|wss://host/ws/KOD| SRV
    SRV -->|TCP Proxy host:port| HOST
    SRV -->|TCP Proxy 127.0.0.1:port| HEAD
    LAN -->|ws://LAN_IP:port| HOST
```

#### A) `NetRoom` Genişletmeleri (`net/net_room.gd`)
- Yeni alanlar (varsayılan değerli, mevcut testlerle geriye dönük uyumlu):
  - `room_name: String` (boşsa `"<Host Adı>'nın Odası"` veya `"Oda <KOD>"`)
  - `is_private: bool = false` (özel odalar açık listeye yayınlanmaz, sadece 4 harfli kodla girilir)
  - `fill_bots: bool = false` (ev sahibi lobide açıp kapatır)
- `to_dict()` ve `apply_dict()` bu 3 alanı taşır.

#### B) Dinamik Port Seçimi (`net/net_session.gd` / `net/net_transport.gd`)
- Oda açarken (`host_room` / `start_dedicated`) istenen port (varsayılan `7777`) doluysa `7777..7790` aralığında ilk boş port otomatik denenir; açılan gerçek port (`active_port: int`) saklanır ve UDP yayınına yazılır.

#### C) LAN Otomatik Keşif (`net/lan_discovery.gd`)
- **Yayın (Host/Dedicated tarafı):** Oda açıkken her `1.0 sn`'de UDP `7778` portuna (`255.255.255.255` ve yerel loopback `127.0.0.1`) tek satırlık JSON paketi gönderir *(özel odalar `"private": true` işaretlenir — **geliştirici kararı:** böylece PC/APK'dan açılan özel odalar açık listede gizli kalırken hem LAN hem `serve_pwa.mjs` üzerinden sadece 4 harfli kodla `404` almadan bulunabilir)*:
  ```json
  {
    "proto": "kaos_room_v1",
    "code": "K7PR",
    "name": "Hatem'in Odası",
    "host": "Hatem",
    "port": 7777,
    "players": 2,
    "max_players": 6,
    "map_index": 0,
    "mode_index": 0,
    "state": 0,
    "private": false
  }
  ```
  - `players` alanı **her zaman gerçek insan oyuncu sayısını** bildirir (`fill_bots` ile eklenen botlar `players` kotasından düşülmez — *geliştirici kararı*).
- **Tarama (PC/APK Menü tarafı):** Menü açıkken `PacketPeerUDP` UDP `7778` portunu dinler (`OS.has_feature("web")` iken pasif — web'de çalışmaz). Gelen her pakette gönderen IP (`get_packet_ip()`) + `port` ile `ws://<ip>:<port>` adresi oluşturulur. `4.5 sn` sinyal gelmeyen oda düşer. `private == true` olan odalar **açık oda listesinde asla gösterilmez**, yalnızca "Kod ile Bağlan" adımında oda koduyla IP/port çözümlemek için gizli önbellekte tutulur.
- **Windows/Aynı PC çakışma önlemi:** `PacketPeerUDP.bind(7778)` aynı PC'de iki Godot penceresi açıkken 2. pencerede bağlanamayabilir (SO_REUSEADDR farkı). Bağlama başarısız olursa sessizce HTTP oda listesine (`http://127.0.0.1:8080/api/rooms`) veya manuel bağlantıya düşer, hata vermez.

#### D) Çok Odalı `tools/serve_pwa.mjs`
- **Oda Dizini:**
  - `dgram` (UDP4, `reuseAddr: true`) ile `7778` portunu dinler; LAN ve yerel Godot odalarının beacon'larını (hem açık hem `"private": true` olanları) dahili `rooms` haritasında toplar (`5 sn` TTL).
  - Ayrıca kendi başlattığı yönetilen (managed) headless odaları anında haritaya yazar.
  - `GET /api/rooms` yanıtında `private == true` olan odalar **kesinlikle filtrelenir** (sadece herkese açık odalar döner); buna karşılık `/ws/<KOD>` yönlendirmesi tüm aktif odalar (açık + özel) için çalışır.
- **HTTP API Uçları (CORS + `no-cache`):**
  - `GET /api/health` → `{ "ok": true, "can_create": <godot_console_var_mi>, "managed": <sayi>, "max_managed": 4 }`
  - `GET /api/rooms` → herkese açık odaların listesi (`[{ code, name, host, players, max_players, map_index, mode_index, state, ws_path: "/ws/<CODE>" }]`).
  - `POST /api/rooms/create` → Gövde: `{ "name": "...", "host": "...", "map_index": 0, "mode_index": 0, "is_private": false }`.
    - Yönetilen oda sayısı `>= 4` ise `429` Türkçe hata döner.
    - `7777..7790` aralığında kullanılmayan TCP portu seçer, benzersiz 4 harfli Türkçe-dostu kod üretir.
    - Godot konsol ikilisini (`GODOT_BIN` env veya `%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe`) şu argümanlarla başlatır:
      `--headless --path <proje_koku> -- --server --port=<port> --code=<KOD> --map=<m> --mode=<md> --room-name=<ad> --idle-exit=60 [--private]`
    - Stdout'ta `KAOS_SERVER_READY` satırını bekler (zaman aşımı 8 sn) ve istemciye `{ "code": "<KOD>", "ws_path": "/ws/<KOD>" }` döner.
- **WebSocket Proxy (`server.on('upgrade')`):**
  - İstek yolu `/ws/<CODE>` (büyük/küçük harf duyarsız) ise `rooms` haritasından ilgili odanın `ip:port` hedefine raw TCP köprüsü kurar (yoksa `404`).
  - İstek yolu `/` veya `/ws` ise geriye dönük uyumluluk için kayıtlı tek oda varsa ona, yoksa `127.0.0.1:7777`'ye bağlanır.
- **Dedicated Sunucu Otomatik Kapanma (`--idle-exit=60`):**
  - `game/main.gd` + `net/net_session.gd`: `--idle-exit=<sn>` verildiğinde sunucuda 0 oyuncu kaldığı süreyi sayar; hiç kimse bağlanmazsa veya herkes çıktıktan sonra süre dolunca süreç temizce `get_tree().quit(0)` ile kapanır.
  - `--room-name=...`, `--map=...`, `--mode=...`, `--private` CLI bayrakları `start_dedicated` tarafından `NetRoom`'a işlenir.

#### E) Birleşik Oda Listesi İstemcisi (`net/room_browser.gd`)
- Hem LAN UDP (`LanDiscovery`) hem HTTP (`HTTPRequest` → `<api_base>/api/rooms`) kaynaklarını tek listede birleştirir, aynı `code` iki kaynaktan da gelirse tek satırda (öncelik Web'de `/ws/<KOD>`, masaüstü/APK'da doğrudan LAN `ws://<ip>:<port>`) gösterir.
- Web'de (`OS.has_feature("web")`) `api_base` otomatik olarak `window.location.origin`, WebSocket tabanı otomatik `wss://<host>` (veya `http:` ise `ws://<host>`) olur.
- Masaüstünde `http://127.0.0.1:8080` varsa onu da sessizce tarar (bulamazsa sessizce sadece LAN listesini gösterir).

---

### 5.2. Maç İçi Kurallar, 3 Saniyelik Karakter Kilidi ve Bot Dengesi

#### A) 3 Saniyelik Karakter / Yetenek Değişim Penceresi (`sim/fighter.gd`, `sim/world.gd`, `sim/combat.gd`)
- `Tuning.SPAWN_SWAP_WINDOW := 3.0` (sn).
- `Fighter` yeni alanları:
  - `swap_window: float = 0.0`
  - `pending_char_id: StringName = &""`
  - `pending_slot1: StringName = &""`
  - `pending_slot2: StringName = &""`
- **Doğuşta (`spawn_at`):**
  - Eğer `pending_char_id != &""` ise doğuş anında yeni karakter + yetenekler uygulanır (`char_id`, `def`, `set_loadout`, mevcut `fermans` korunur) ve `pending_*` alanları sıfırlanır.
  - `swap_window = Tuning.SPAWN_SWAP_WINDOW` (`3.0`).
- **Süre ve Anında Kilit Kuralları (Simülasyonda Deterministik):**
  - `World.countdown_timer > 0.0` iken `swap_window` azalmaz (3-2-1 geri sayım boyunca değişim açık kalır).
  - Normal maç akışında her `World.step`'te `f.swap_window = maxf(f.swap_window - dt, 0.0)`.
  - Şu olayların herhangi birinde `f.swap_window = 0.0`:
    1. Oyuncu herhangi bir saldırı veya özel yetenek başlatınca (`Combat._start_attack` / `Combat.handle_input` yetenek tetiklenince).
    2. Oyuncu herhangi bir hasar alınca (`Combat.apply_damage` içinde `amount > 0`).
    3. Oyuncu bayrak/sancak alınca (`CtfRules._touch` pickup anında).
- **`World.request_fighter_loadout(id, char_id, s1, s2, allow_anytime := false) -> Dictionary`:**
  - `allow_anytime == true` (Lobi veya Serbest Antrenman): Karakteri anında değiştirir (lobide/antrenmanda konum korunur veya tam canla güncellenir, aktif yetenekler sıfırlanır). Dönen sonuç: `{"applied": true, "queued": false}`.
  - `allow_anytime == false` (Gerçek Maç):
    - `f.alive and f.swap_window > 0.0`: Karakter + yetenekler **mevcut konum (`f.pos`), takım, fermanlar ve kalan `swap_window` korunarak** anında değişir (`hp = f.max_hp()`, aktif saldırı/efektler temizlenir). Dönen sonuç: `{"applied": true, "queued": false}`.
    - Aksi halde (`not f.alive` veya `f.swap_window <= 0.0`): `f.pending_char_id`, `f.pending_slot1`, `f.pending_slot2` kaydedilir. Dönen sonuç: `{"applied": false, "queued": true}`.
- **Çok Oyunculu Senkronizasyon:**
  - `NetSession._handle_server_packet("loadout")`: Sunucu `room.set_loadout(...)` günceller, ardından `world.request_fighter_loadout(from_id, ..., room.state == NetRoom.STATE_LOBBY)` çağırır ve sonucu gönderene `{"t": "loadout_ack", "applied": bool, "queued": bool, "c": String(char_id)}` olarak bildirir (böylece istemci HUD'da *"Kemankeş seçildi!"* veya *"Bir sonraki doğuşta Kemankeş olacaksın"* mesajını net görür).
  - `NetCodec.pack_world` / `apply_snapshot`: `f.swap_window` (ve `w.countdown_timer` `"cd"` anahtarıyla) snapshot'a eklenir; yerel oyuncunun `pending_*` ve `swap_window` alanları `full_state()` ile otomatik senkronlanır.

#### B) Maç Başı 3-2-1 Geri Sayımı (`sim/world.gd`)
- `Tuning.MATCH_COUNTDOWN := 3.0`.
- `World.countdown_timer: float = 0.0` (varsayılan `0.0` — mevcut tüm 262 birim testi mevcut haliyle hiç kırılmadan geçer! Gerçek maç başlatılırken `world.start_countdown()` ile `3.0` yapılır; lobide ve serbest antrenmanda `0.0` kalır).
- `countdown_timer > 0.0` iken `World.step()`:
  - Hareket, saldırı, mermi, bayrak ve maç süresi (`ctf.step`) işlemez.
  - Sadece `countdown_timer = maxf(countdown_timer - dt, 0.0)` azalır; `0.0`'a düştüğü tick'te `{"type": "match_start"}` olayı yayar.
- HUD'da büyük 3 / 2 / 1 rakamı + seçili modun tek cümlelik hedefi gösterilir (*"Rakip bayrağı kap, üssüne getir!"* / *"Altın Sancağı rakip kaleye taşı!"* / *"Sarı bölgeyi %100'e kadar tut!"*).

#### C) Bot Dengesi (Tek Kişilik + Çok Oyunculu)
- **Tek Kişilik Hızlı Maç:**
  - Menüden seçilen `map_index`, `mode_index`, `team_size` (`1v1`, `2v2`, `3v3` — varsayılan `3v3`) ile başlar.
  - Oyuncu Takım 0'da (`PLAYER_ID = 1`), takım arkadaşları `team_size - 1` dost bot, rakipler `team_size` rakip bot (ID'ler `101..105`, farklı sınıflardan dengeli dağıtılmış).
  - `BotAi` doğrudan aktif başlar (`dummy_mode = 2`), `world.start_countdown()` çağrılır.
  - Ferman turu geldiğinde tüm dost ve rakip botlar `BotAi.pick_ferman_for_bot` ile kart seçer.
- **Tek Kişilik Serbest Antrenman:**
  - `training_mode = true`, geri sayım yok, 3 sn karakter kilidi yok, kuklalar duran/yürüyen/savaşçı seçilebilir.
- **Çok Oyunculu "Botlarla Doldur (3v3)" ve Maç Ortası Katılım (Drop-in):**
  - `NetRoom.fill_bots == true` iken sunucu gerçek maç başlatırken (`_build_server_world(false)`) Takım 0 ve Takım 1'de 3'ten eksik olan koltuklara bot dövüşçüler (ID `101..106`, adlar `"Bot Zincirci"` vb.) ekler.
  - **Maç sürerken sonradan katılma (`STATE_MATCH` drop-in — kullanıcı kararı):**
    - `Maçta` olan odalarda gerçek oyuncu sayısı `< 6` ise yeni oyuncular odaya **anında katılabilir** (ve doğuşta normal 3 sn karakter değişim penceresini alır).
    - `fill_bots == true` ve katılan oyuncunun takımında bot varsa: sunucu o takımdan **bir botu temizce çıkarır** (bot bayrak taşıyorsa önce `world.ctf.on_fighter_died` ile bayrağı düşürür, `world.fighters` ve `net_bot_ids`'den siler) ve yerine gerçek oyuncuyu doğurur — böylece takım 3 kişiyi aşmaz (4v3 oluşmaz).
  - **Maç ortası bağlantı kopması (backfill — kullanıcı kararı):**
    - `STATE_MATCH` ve `fill_bots == true` iken gerçek bir oyuncu koparsa, sunucu o oyuncunun takımında 3'ten eksik koltuk için tek bir bot dövüşçü ekler (boş `101..106` ID'si ile) ve oda durumunu yayınlar.
  - `NetSession._step_server` aktif `net_bot_ids` için her tick `BotAi.compute_input(world, bid)` üretir ve `ferman_offer` olayında botlara Ferman seçtirir. Bot adları `room` / `hud` isim tablosuyla istemcilere senkronlanır.

#### D) Kısayol Çakışması ve Geliştirici Modu
- Karakter kısayolları: `F1` Zincirci, `F2` Toprakçı, `F3` Kılıççı, `F4` Kemankeş (eski `F5` kaldırılır; maç içinde 3 sn kuralına tabidir).
- Geliştirici araçları yalnızca `SettingsStore.dev_mode == true` iken etkinleşir:
  - `F12`: `TuningPanel` aç/kapa (eski `F5` yerine).
  - `F8`: Hitbox hata ayıklama (eski `F4` yerine).
  - `F6`, `F7`, `F10`, `F11`: Sadece Serbest Antrenman veya `dev_mode == true` iken çalışır.

---

### 5.3. Arayüz, Kalıcı Ayarlar, Duraklatma ve Mobil/HUD Düzeltmeleri

#### A) Merkezi Ayar Deposu (`game/settings_store.gd`)
- `user://settings.json` dosyasını okur/yazar ve değişiklikte `changed` sinyali yayar.
- Varsayılan ayarlar:
  - `master_volume: float = 0.85` (`0.0..1.0`)
  - `muted: bool = false`
  - `fullscreen: bool = false`
  - `screen_shake: float = 1.0` (`0.0..1.0` — `WorldView.shake_scale`)
  - `show_minimap: bool = true` (`Hud.show_minimap`)
  - `touch_mode: int = 0` (`0: Otomatik`, `1: Her Zaman Açık`, `2: Kapalı`)
  - `aim_assist: float = 1.0` (`0.0: Kapalı`, `0.5: Düşük`, `1.0: Standart`)
  - `touch_scale: float = 1.0` (`0.85: Küçük`, `1.0: Normal`, `1.15: Büyük`)
  - `dev_mode: bool = false`

#### B) Ayarlar Ekranı (`game/settings_ui.gd`)
- `CanvasLayer` (`layer = 24`, hem Ana Menü hem Duraklatma üzerinden açılabilir).
- 3 sekme: **Ses** (Ana Ses + Sessiz), **Görüntü** (Tam Ekran + Ekran Sarsıntısı + Mini-Harita + Geliştirici Modu), **Kontroller** (Dokunmatik Modu + Nişan Yardımı + Buton Boyutu + Masaüstü Tuş Rehberi kartı).
- Tüm değişiklikler anında uygulanır ve otomatik kaydedilir; "Varsayılana Sıfırla" butonu bulunur.

#### C) Yenilenmiş Ana Menü (`game/menu_ui.gd`)
- İki sütunlu, ekran boyutuna duyarlı kart düzeni (dar/mobil ekranlarda düzgün sığar):
  - **Üst Şerit:** `KAOS ARENA` başlığı, Oyuncu Adı girişi, seçili karakter etiketi + "Karakter Seç" butonu (`LoadoutPanel` açar), `⚙ Ayarlar` butonu.
  - **Sol Panel — Açık Odalar:** Canlı oda kartları (`Oda Adı`, `Wi-Fi` / `Sunucu` etiketi, `Mod · Harita`, `2/6`, `Lobide` / `Maçta`, tek tık **KATIL**), `↻ Yenile` butonu, boş durumda açıklayıcı mesaj + altta katlanabilir **"Kod / Adresle Bağlan"** bölümü (özel odalar ve manuel URL için).
  - **Sağ Panel — Oyna:**
    1. **`+ YENİ ODA AÇ`** → Küçük açılır panel: Oda Adı, Mod, Harita, "Özel Oda (sadece kodla)" seçeneği, **Odayı Başlat** (PC/APK'da yerel host + UDP yayını; Web/PWA'da `POST /api/rooms/create` ile sunucu odası açıp otomatik bağlanır; sunucu kapalıysa net Türkçe uyarı verir).
    2. **`HIZLI MAÇ (Botlarla)`** → Mod, Harita, Takım Boyutu (`1v1` / `2v2` / `3v3`, varsayılan `3v3`), **Maça Başla**.
    3. **`SERBEST ANTRENMAN`** → Tek tıkla sınırsız karakter/kukla pratiği.

#### D) Oyun İçi Hızlı Butonlar ve Duraklatma (`game/pause_ui.gd`)
- `CanvasLayer` (`layer = 19`): Maç ve lobi sırasında menü kapalıyken görünür.
- **Sağ üst hızlı çubuk (Lobide çakışmayı önlemek için sol üst can barının hemen sağında veya üst-sağda `LobbyUi`'nin üstünde sabit şerit):**
  - `☰ Menü` butonu (`Esc` ile aynı)
  - `Karakter` butonu (`Tab` ile aynı; `swap_window > 0` iken altın çerçeve ve kalan saniye `"Karakter (2.4s)"` gösterir)
- **Duraklatma Modalı:**
  - *Devam Et*
  - *Karakter / Yetenek Değiştir* (kalan süre veya *"Sonraki doğuşta uygulanır"* bilgisiyle)
  - *Ayarlar* (`SettingsUi` açar)
  - *Maçı Yeniden Başlat* (yalnızca tek kişilikte)
  - *Lobiye Dön* (yalnızca çok oyunculuda host iken ve maçtayken)
  - *Ana Menüye Çık*
- **Duraklatma davranışı:** Tek kişilikte duraklatma veya ayarlar açıkken `world.step` durur; çok oyunculuda ağ senkronizasyonunun kopmaması için arka planda akmaya devam eder (yerel girdi boş gönderilir).

#### E) Mobil & HUD Çakışma Düzeltmeleri
- **`FermanUi` ([ferman_ui.gd](file:///c:/work/kaos-arena/game/ferman_ui.gd)):** `PRESET_CENTER_BOTTOM` yerine **`PRESET_CENTER_TOP`** (`offset_top = 122`, `offset_bottom = 274`, genişlik ekran genişliğine göre `min(680, vp.x - 32)`) konumuna taşınır → mobil joystick ve 5 butonla sıfır çakışma.
- **Maç Sonu Ekranı ([hud.gd](file:///c:/work/kaos-arena/game/hud.gd) + [lobby_ui.gd](file:///c:/work/kaos-arena/game/lobby_ui.gd)):** `_draw_end_screen` alt kenarı `vp.y - 126.0` üstünde kalacak şekilde yerleşir ve satır yüksekliğini dar ekranda sıkıştırır; `LobbyUi._post_panel` ile üst üste binmez; `R: rövanş` ipucu dokunmatik cihazda gizlenir.
- **Lobide Davet & Bot Doldurma ([lobby_ui.gd](file:///c:/work/kaos-arena/game/lobby_ui.gd)):**
  - Host kontrollerine **"Botlarla Doldur (3v3)"** onay kutusu eklenir.
  - Web'de "Davet Linki" butonu `window.location.origin + "/?oda=" + room.code` adresini panoya kopyalar; masaüstünde oda kodunu kopyalar.
  - `_lobby_panel` üst boşluğu (`offset_top = 56`) hızlı üst butonların altına oturur.
- **Temiz HUD ([hud.gd](file:///c:/work/kaos-arena/game/hud.gd)):**
  - Sol alttaki geliştirici kısayol satırı yalnızca `dev_mode == true` iken çizilir.
  - 3 sn değişim penceresi aktifken üst-ortada (skor panelinin altında) küçük geri sayım çubuğu gösterilir; 3-2-1 geri sayımında büyük merkez sayaç + mod hedefi çizilir.
  - Kullanılmayan `SPECIAL_CD_KEYS` sabiti temizlenir.
- **Dokunmatik Ölçekleme ([touch_controls.gd](file:///c:/work/kaos-arena/game/touch_controls.gd)):**
  - `button_scale` (`0.85..1.15`) özelliği eklenir; `_layout_buttons` yarıçap ve mesafeleri buna göre ölçekler.

---

## 6. Geliştiriciye (Planlayıcıya) Bırakılanlar

- Ortak buton/panel `StyleBoxFlat` renk tonları, kenar yarıçapları ve metin boyutlarının görsel uyumu (mevcut `Palette` ve koyu altın tema çizgisinde).
- `LoadoutPanel`'de "Bir sonraki doğuşta uygulanacak" rozetinin tam görsel yerleşimi.
- Birim testlerinin dosya düzeni (yeni test dosyaları: `tests/test_swap_window_and_countdown.gd`, `tests/test_room_and_bot_fill.gd`, `tests/test_settings_store.gd` vb.) ve Node.js `serve_pwa.mjs` HTTP/WebSocket otomatik smoke testi.
- Uygulama bitiminde `build/web/` (PWA) ve `build/android/KaosArena.apk` (yeni ikon + tüm güncellemelerle) derlemelerinin yenilenmesi.
