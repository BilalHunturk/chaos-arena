class_name FlagState
extends RefCounted
## Tek bir bayrağın durumu. pos, bayrağın alt-orta (zemin seviyesi) noktasıdır.

enum { AT_BASE = 0, CARRIED = 1, DROPPED = 2 }

var team := 0  ## bayrağın sahibi takım
var state := AT_BASE
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var carrier_id := -1
var drop_timer := 0.0  ## DROPPED iken üsse dönmeye kalan süre
