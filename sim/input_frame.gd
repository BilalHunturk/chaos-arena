class_name InputFrame
extends RefCounted
## Bir dövüşçünün tek simülasyon adımındaki girdisi.
## Basma alanları (jump, dash, attack, special, special2) yalnızca basıldığı adımda true.

var move := Vector2.ZERO  ## her eksen -1..1
var aim := Vector2.ZERO   ## birim vektör ya da sıfır (sıfırsa baktığı yön)
var jump := false
var dash := false
var attack := false
var special := false   ## Özel 1 (Sağ Tık)
var special2 := false  ## Özel 2 (Q / E)


static func empty() -> InputFrame:
	return InputFrame.new()
