class_name Palette
extends RefCounted
## Görünüm renkleri (yalnızca game/). Takım indeksi: 0 mavi, 1 kırmızı.
## Koyuluk sırası (koyudan açığa): silüetler < karo/duvar (orta ton kumtaşı) < arka plan katmanları.

const TEAM_BODY: Array[Color] = [Color("#2f4f8f"), Color("#8f2f3a")]
const TEAM_ACCENT: Array[Color] = [Color("#7fb2ff"), Color("#ff9aa6")]
const TEAM_SCARF: Array[Color] = [Color("#2a68e8"), Color("#e0303c")]  ## çizimli karakterlerde şalın takım rengi (doygun)
const LIGHT := Color("#f3ead2")  ## silah/parıltı gibi takımdan bağımsız açık renk
const FLASH := Color("#fff6e0")  ## isabet parlaması hedef rengi

# Arka plan (açık sıcak; yakın katman uzaktan biraz koyu ama karodan açık)
const SKY_TOP := Color("#f6e6c6")
const SKY_BOTTOM := Color("#fbf1dc")
const BG_SUN := Color("#fff7e4")
const BG_FAR := Color("#ead7b2")
const BG_NEAR := Color("#ddc597")
const BACKGROUND := SKY_TOP

# Zemin ve platformlar (orta ton kumtaşı)
const GROUND := Color("#a48058")
const GROUND_TOP := Color("#d2b182")
const GROUND_LINE := Color("#8d6b46")  ## karo derz çizgisi
const BEAM := Color("#7e5f3f")  ## tek yönlü platform kirişi
const BEAM_TOP := Color("#c9a574")
const PAD_MARK := Color("#f6e9c8")

# HUD
const PANEL := Color(0.09, 0.08, 0.11, 0.74)
const PANEL_EDGE := Color(1, 1, 1, 0.16)
const HUD_TEXT := Color("#f6efdc")
const HUD_TEXT_DIM := Color("#d9d2bf")


## Takımın taş tonu (duvar/kaya): takım gövdesi kumtaşına karışır, orta ton kalır.
static func stone(team: int) -> Color:
	return TEAM_BODY[team].lerp(GROUND, 0.5)


## Taş bloğun açık yüzü (T bloğunun üst yüzeyi).
static func stone_light(team: int) -> Color:
	return stone(team).lerp(GROUND_TOP, 0.4)
