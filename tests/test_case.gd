class_name TestCase
extends RefCounted
## Testlerin temel sınıfı. `test_` ile başlayan her metot ayrı bir örnekte çalışır.

const DT := 1.0 / Tuning.TICK_RATE

var failures: Array[String] = []


static func ticks(seconds: float) -> int:
	return roundi(seconds * Tuning.TICK_RATE)


func assert_true(c: bool, msg := "") -> void:
	if not c:
		_fail("beklenen true" , msg)


func assert_eq(a, b, msg := "") -> void:
	if not _equal(a, b):
		_fail("%s != %s" % [str(a), str(b)], msg)


func assert_near(a: float, b: float, eps := 0.01, msg := "") -> void:
	if absf(a - b) > eps:
		_fail("%f ≉ %f (eps %f)" % [a, b, eps], msg)


func assert_vec_near(a: Vector2, b: Vector2, eps := 0.5, msg := "") -> void:
	if absf(a.x - b.x) > eps or absf(a.y - b.y) > eps:
		_fail("%s ≉ %s (eps %f)" % [str(a), str(b), eps], msg)


func _equal(a, b) -> bool:
	var ta := typeof(a)
	var tb := typeof(b)
	var numeric := [TYPE_INT, TYPE_FLOAT]
	if ta in numeric and tb in numeric:
		return float(a) == float(b)
	if ta != tb:
		# StringName ile String karşılaştırılabilir
		if ta in [TYPE_STRING, TYPE_STRING_NAME] and tb in [TYPE_STRING, TYPE_STRING_NAME]:
			return str(a) == str(b)
		return false
	return a == b


func _fail(detail: String, msg: String) -> void:
	failures.append(detail if msg == "" else "%s — %s" % [msg, detail])
