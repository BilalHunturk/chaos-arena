class_name NetInterp
extends RenderInterp
## Ağ istemcisinin çizim konumları. Yerel dövüşçü kendi tahmininden (RenderInterp gibi, "şimdi") çizilir; diğer her şey
## (rakipler, mermiler, bayraklar) sunucu paketlerinin geçmişinden, biraz geride ve iki paket arasında yumuşatılarak.
## Geride kalma payı kendini ayarlar: paket aralığı + son ~1,5 sn'deki varış titreşimi (temiz LAN'da ~1 tick = 17 ms).
## Uzlaştırmada yerel dövüşçüde oluşan küçük sıçrama, ışınlanma yerine kısa sürede sönen bir görüntü kaymasıyla kapatılır.

const WINDOW := 90  ## titreşim ölçüm penceresi (varış sayısı)
const MIN_DELAY := 1.0  ## tick
const MAX_DELAY := 8.0  ## tick (133 ms)
const DELAY_GROW := 0.25  ## gecikme artarken tick başına en fazla (hızlı)
const DELAY_SHRINK := 0.01  ## azalırken tick başına en fazla (yavaş; titremesin)
const KEEP_TICKS := 30  ## render zamanından bu kadar eski örnekler atılır
const CORRECTION_DECAY := 0.8  ## yerel düzeltme kaymasının tick başına kalan oranı (~70 ms'de %95'i söner)
const CORRECTION_SNAP := 160.0  ## bundan büyük düzeltme yumuşatılmaz (doğma, geçit)

var local_key := ""
var snapshot_every := 1
var _tick := 0  ## istemcinin kendi adım sayacı
var _offsets: Array[float] = []  ## paket tick'i − varış anındaki yerel tick
var _ahead := 0.0  ## en taze varışa göre sunucu saati − yerel saat
var _delay := 2.0
var _samples: Array = []  ## [{tick: int, pos: Dictionary}], tick'e göre sıralı
var _offset := Vector2.ZERO  ## yerel dövüşçünün görüntü kayması


func _init(p_local_id := -1, p_snapshot_every := 1) -> void:
	local_key = "f%d" % p_local_id
	snapshot_every = p_snapshot_every
	_delay = float(p_snapshot_every) + 1.0


## Sunucu paketi geldiğinde (konumlar NetCodec.snapshot_positions çıktısı).
func push_snapshot(server_tick: int, positions: Dictionary) -> void:
	if not _samples.is_empty() and server_tick <= int(_samples[-1].tick):
		return  # yinelenen/eski paket
	_samples.append({"tick": server_tick, "pos": positions})
	_offsets.append(float(server_tick - _tick))
	if _offsets.size() > WINDOW:
		_offsets.pop_front()
	var lo := _offsets[0]
	var hi := _offsets[0]
	for o in _offsets:
		lo = minf(lo, o)
		hi = maxf(hi, o)
	_ahead = hi
	var target := clampf(float(snapshot_every) + (hi - lo), MIN_DELAY, MAX_DELAY)
	_delay = minf(_delay + DELAY_GROW, target) if target > _delay else maxf(_delay - DELAY_SHRINK, target)


## Uzlaştırmada yerel dövüşçü before → after sıçradı: görüntü eski yerden sönerek gelsin.
func add_correction(delta: Vector2) -> void:
	if delta.length() > CORRECTION_SNAP:
		_offset = Vector2.ZERO
		return
	_offset += delta
	if _curr.has(local_key):  # bir sonraki capture'da _prev olacak: kayma ile birlikte süreklilik korunur
		_curr[local_key] = (_curr[local_key] as Vector2) - delta


func capture(world: World) -> void:
	super.capture(world)
	_tick += 1
	_offset *= CORRECTION_DECAY
	if _offset.length() < 0.05:
		_offset = Vector2.ZERO
	var oldest := render_tick(0.0) - KEEP_TICKS
	while _samples.size() > 2 and int(_samples[1].tick) < oldest:
		_samples.pop_front()


## Uzak nesnelerin çizildiği sunucu zamanı (tick, kesirli).
func render_tick(alpha: float) -> float:
	return float(_tick) + _ahead - _delay + alpha


func delay_ms() -> float:
	return _delay * 1000.0 / Tuning.TICK_RATE


func correction_offset() -> Vector2:
	return _offset


func pos_of(key: String, alpha: float) -> Vector2:
	if key == local_key or _samples.is_empty():
		return super.pos_of(key, alpha) + (_offset if key == local_key else Vector2.ZERO)
	var rt := render_tick(alpha)
	var a: Dictionary = {}
	var b: Dictionary = {}
	for s in _samples:
		if float(s.tick) <= rt:
			a = s
		else:
			b = s
			break
	if a.is_empty():
		a = b
	if b.is_empty():
		b = a
	var pa: Variant = a.pos.get(key)
	var pb: Variant = b.pos.get(key)
	if pa == null and pb == null:
		return super.pos_of(key, alpha)
	if pa == null:
		return pb
	if pb == null or int(b.tick) == int(a.tick):
		return pa
	if (pa as Vector2).distance_to(pb) > Tuning.RENDER_SNAP_DISTANCE:
		return pb if rt >= float(b.tick) - 0.5 else pa
	var k := clampf((rt - float(a.tick)) / float(int(b.tick) - int(a.tick)), 0.0, 1.0)
	return (pa as Vector2).lerp(pb, k)
