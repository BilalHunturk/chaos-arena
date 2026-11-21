class_name Tuning
extends RefCounted
## Oyunun genel sayıları. Karakter başına sayılar CharacterDefs'te.
## Süreler saniye, mesafeler piksel, hızlar piksel/saniye.

# Simülasyon
const TICK_RATE := 60
const TILE := 32
const CHAR_SCALE := 1.75  ## karakter ölçeği: karakterle ilgili mesafe/hız/ivme bununla çarpılır (süreler ve hasar değişmez)

# Hareket
const GRAVITY := 2200.0 * CHAR_SCALE
const MAX_FALL := 1100.0 * CHAR_SCALE
const JUMP_VELOCITY := 760.0 * CHAR_SCALE
const MAX_JUMPS := 2
const JUMP_BUFFER_TIME := 0.15  ## dash/atılma/kanca çekişi sırasında basılan zıplama bu süre boyunca hatırlanır
const GROUND_ACCEL := 5000.0 * CHAR_SCALE
const AIR_ACCEL := 3000.0 * CHAR_SCALE
const DROP_THROUGH_TIME := 0.2  ## aşağı + zıpla ile tek yönlü platformun içinden inme süresi
const PAD_VELOCITY := 1100.0 * CHAR_SCALE  ## zıplama pedinin yukarı fırlatma hızı

# Dash
const DASH_SPEED := 1400.0 * CHAR_SCALE
const DASH_TIME := 0.14
const DASH_END_SPEED_MULT := 0.35
const DASH_COOLDOWN := 1.5
const DASH_IFRAMES := 0.15
const DASH_LAND_REFILL_MIN := 0.4

# Bayrak taşıyıcı
const CARRIER_SPEED_MULT := 0.9
const CARRIER_DASH_CD_MULT := 1.5

# Savaş
const RESPAWN_TIME := 2.0
const SPAWN_INVULN := 1.0
const HIT_SLOW_TIME := 0.2  ## isabet alan dövüşçünün koşusu bu süre yavaşlar (savrulma yok)
const HIT_SLOW_MULT := 0.7
const ATTACK_TIME_SCALE := 1.5  ## tüm saldırı evre sürelerinin çarpanı (1 = eski hız; büyüdükçe yavaş)
const ATTACK_BUFFER_TIME := 0.15  ## saldırı sürerken basılan saldırı bu süre boyunca tamponlanır

# Bayrak kapma
const FLAG_PICKUP_RADIUS := 28.0 * CHAR_SCALE
const FLAG_RETURN_TIME := 8.0
const CAPTURES_TO_WIN := 3
const MATCH_TIME := 120.0
const OVERTIME_TIME := 30.0
const FLAG_SIZE := Vector2(12, 12)  ## düşen bayrağın çarpışma kutusu (alt-orta noktalı)

# Mermi / saldırı
const PROJECTILE_SUBSTEP := 8.0  ## mermi alt adım uzunluğu (ince karoları atlamasın)
const BLADE_FINISHER_DASH_LOCK := true  ## true: kombonun 3. vuruşunun toparlanması dash ile kesilemez (deneme ayarı)
const LUNGE_HIT_MARGIN := 4.0  ## atılma vuruşunda kutu genişletme payı

# Çizim
const RENDER_SNAP_DISTANCE := 200.0
