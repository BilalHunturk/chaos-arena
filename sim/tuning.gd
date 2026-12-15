class_name Tuning
extends RefCounted
## Oyunun genel sayıları. Karakter başına sayılar CharacterDefs'te.
## Süreler saniye, mesafeler piksel, hızlar piksel/saniye.
## `static var` olanlar oyundaki ayar panelinden (F5) canlı değiştirilebilir.

# Simülasyon
const TICK_RATE := 60
const TILE := 32
const CHAR_SCALE := 1.75  ## karakter ölçeği: karakterle ilgili mesafe/hız/ivme bununla çarpılır (süreler ve hasar değişmez)

# Hareket
static var GRAVITY := 1350.0  ## panelden ayarlandı (ölçekli değer; eski 2200 × ölçek)
const MAX_FALL := 1100.0 * CHAR_SCALE
static var JUMP_VELOCITY := 700.0  ## panelden ayarlandı (eski 760 × ölçek)
const MAX_JUMPS := 2
const COYOTE_TIME := 0.1  ## kenardan yürüyerek düştükten sonra yer zıplamasının hâlâ kullanılabildiği süre (~6 kare)
const JUMP_BUFFER_TIME := 0.15  ## dash/atılma/kanca çekişi sırasında basılan zıplama bu süre boyunca hatırlanır
const GROUND_ACCEL := 5000.0 * CHAR_SCALE
const AIR_ACCEL := 3000.0 * CHAR_SCALE
const DROP_THROUGH_TIME := 0.2  ## aşağı + zıpla ile tek yönlü platformun içinden inme süresi
const PAD_VELOCITY := 1100.0 * CHAR_SCALE  ## zıplama pedinin yukarı fırlatma hızı
const WIND_UP_SPEED := 640.0  ## rüzgâr bacası (~) tavan yükselme hızı (px/sn)
const WIND_ACCEL := 3200.0  ## rüzgâr bacası yukarı ivmesi (px/sn²)
const BARRICADE_HP := 45  ## kırılabilir harita barikatı (=) canı
const BARRICADE_RESPAWN := 15.0  ## kırılan barikatın yeniden kurulma süresi (sn)
const BRUSH_REVEAL_DIST := 175.0  ## çalıdaki gizli rakibin görünme mesafesi (px)
const PORTAL_COOLDOWN := 1.8  ## aynı dövüşçünün tekrar ışınlanma beklemesi (sn)
const PORTAL_RADIUS := 30.0  ## geçit tetikleme yarıçapı (px)
const PICKUP_RADIUS := 32.0  ## şifa / rün alma yarıçapı (px)
const HEAL_AMOUNT := 35  ## şifa çeşmesi (+) iyileştirme miktarı
const HEAL_RESPAWN := 18.0  ## şifa çeşmesi yenilenme süresi (sn)
const BUFF_DURATION := 8.0  ## Kaos Rünü (!) güçlendirme süresi (sn)
static var RUN_SPEED_MULT := 0.85  ## tüm karakterlerin koşu hızı çarpanı (telefonda oyun fazla hızlı geldi; dash etkilenmez)
const BUFF_SPEED_MULT := 1.25  ## Kaos Rünü koşu hızı çarpanı
const BUFF_DMG_MULT := 1.25  ## Kaos Rünü hasar çarpanı
const BUFF_RESPAWN := 24.0  ## Kaos Rünü yenilenme süresi (sn)

# Dash
static var DASH_SPEED := 1150.0  ## keskin ve hızlı atılma
static var DASH_TIME := 0.22
const DASH_END_SPEED_MULT := 0.42
static var DASH_CHARGES := 1  ## art arda atılabilen dash sayısı
static var DASH_COOLDOWN := 1.8  ## bir dash hakkının dolma süresi (haklar sırayla dolar)
const DASH_IFRAMES := 0.18
const DASH_LAND_REFILL_MIN := 0.3
const DASH_STRIKE_WINDOW := 0.14  ## dash bitiminden sonra saldırıya basılırsa Dash-Strike çıkar
const DASH_STRIKE_REACH_MULT := 1.22  ## Dash-Strike menzil çarpanı
const DASH_STRIKE_BONUS_DMG := 4  ## Dash-Strike ek hasarı
const PERFECT_DODGE_CD_REFUND := 0.55  ## tam zamanlı kaçışta dash beklemesinden iade oranı

# Bayrak taşıyıcı
const CARRIER_SPEED_MULT := 0.9
const CARRIER_DASH_CD_MULT := 1.5

# Savaş
static var RESPAWN_TIME := 2.0
const SPAWN_INVULN := 1.0
const SPAWN_SWAP_WINDOW := 3.0  ## doğuş sonrası karakter değiştirme penceresi (sn)
static var HIT_SLOW_TIME := 0.22  ## isabet alan dövüşçünün koşusu bu süre yavaşlar
static var HIT_SLOW_MULT := 0.65
static var ATTACK_TIME_SCALE := 1.35  ## tüm saldırı evre sürelerinin çarpanı (daha akıcı ve hızlı tempo)
const ATTACK_BUFFER_TIME := 0.15  ## saldırı sürerken basılan saldırı bu süre boyunca tamponlanır
static var HITSTOP_LIGHT := 0.045  ## isabette donma (sn): vurulan ve yakın saldıran birlikte durur
static var HITSTOP_HEAVY := 0.08  ## ağır vuruşta (kombo bitiricisi, atılma) donma
static var HITSTOP_KILL := 0.14  ## öldüren yakın vuruşta saldıranın donması (~8-9 kare)
static var KNOCKBACK_SPEED := 950.0 * CHAR_SCALE  ## bitirici itmesinin hızı (mesafe karakter tanımında)
const FINISHER_POP_UP := 240.0  ## bitirici vuruşunda hafif yukarı kaldırma (hissiyat için)
const AIR_HIT_LIFT := 175.0  ## havada yakın isabette iki tarafın da kısa süre havada tutunması
const CLASH_HITSTOP := 0.075  ## iki yakın saldırı çarpışınca donma süresi
const CLASH_RECOIL := 360.0  ## çarpışmada iki tarafa ters yönlü itki
const HOOK_SLINGSHOT_Y := 680.0  ## duvar kancası sırasında zıplayınca yukarı fırlatma hızı
const HOOK_SLINGSHOT_X_BOOST := 1.15  ## duvar kancası sapanında yatay hız koruması

# Bayrak kapma
const FLAG_PICKUP_RADIUS := 28.0 * CHAR_SCALE
static var FLAG_RETURN_TIME := 20.0  ## düşen bayrağın kendiliğinden üsse dönme süresi (kendi takımı dokununca anında döner)
const CAPTURES_TO_WIN := 3
static var MATCH_TIME := 300.0  ## 5 dk; önce CAPTURES_TO_WIN sayı yapan kazanır
const MATCH_COUNTDOWN := 3.0  ## maç başlangıcı 3-2-1 geri sayım süresi (sn)
static var OVERTIME_TIME := 60.0  ## eşitlikte ani ölüm uzatması: ilk sayı kazanır
const FLAG_SIZE := Vector2(12, 12)  ## düşen bayrağın çarpışma kutusu (alt-orta noktalı)

# Mermi / saldırı
const PROJECTILE_SUBSTEP := 8.0  ## mermi alt adım uzunluğu (ince karoları atlamasın)
const BLADE_FINISHER_DASH_LOCK := true  ## true: kombonun 3. vuruşunun toparlanması dash ile kesilemez (deneme ayarı)
const LUNGE_HIT_MARGIN := 4.0  ## atılma vuruşunda kutu genişletme payı

# Çizim
const RENDER_SNAP_DISTANCE := 200.0
