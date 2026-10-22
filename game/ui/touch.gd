extends Control
## TRYCKKNAPPAR FÖR PEKSKÄRM (M269). Spelet läser tangenter i `_unhandled_input`, så en knapp här
## behöver bara skicka SAMMA tangent — ingen spelmekanik ändras, och tangentbordet fungerar som förut.
##
## Knapparna ritas i den logiska 480x270-ytan och skalas med vyn. De syns bara när pekskärm finns
## (`DISPLAY = touch`), eller när `touch=1` ges på kommandoraden för att kunna mäta dem i ett prov.

const R := 15.0                       ## knappens radie i logiska px
const MARG := 10.0
## Riktningar och vad de heter i spelet: styrkorset till vänster, handlingar till höger.
const STYR := {"upp": KEY_W, "ned": KEY_S, "vanster": KEY_A, "hoger": KEY_D}

var _tryck: Dictionary = {}           ## namn -> sant medan fingret ligger på knappen
var _rutor: Dictionary = {}           ## namn -> Rect2, räknade om när vyn ändras
var _radie := R

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_räkna()

func _räkna() -> void:
	# KNAPPARNA LIGGER I FÖNSTRETS PIXLAR (M269): vyn är en SubViewport med egen skala, och en
	# pekskärmshändelse kommer i fönstrets koordinater. Samma ruta måste gälla för ritning och träff.
	var vy := size
	var r := maxf(R, vy.y * 0.055)
	var m := maxf(MARG, vy.y * 0.04)
	# OVANFÖR HUD-REMSAN: den nedre listen ligger över knapparna annars (mätt: E och P hamnade under
	# den grå ytan). 0,10 av höjden är listen plus luft.
	var bas := vy.y - m - r - vy.y * 0.10
	_rutor = {
		"upp": Rect2(m + r * 2.0 - r, bas - r * 3.0, r * 2.0, r * 2.0),
		"vanster": Rect2(m + r * 0.6 - r, bas - r, r * 2.0, r * 2.0),
		"hoger": Rect2(m + r * 4.6 - r, bas - r, r * 2.0, r * 2.0),
		"ned": Rect2(m + r * 2.0 - r, bas, r * 2.0, r * 2.0),
		"tur": Rect2(vy.x - m - r * 3.0, bas - r, r * 2.0, r * 2.0),
		"spela": Rect2(vy.x - m - r * 5.4, bas - r, r * 2.0, r * 2.0),
	}
	_radie = r

func _draw() -> void:
	_räkna()                           # knapparna följer vyns storlek, utan egen resize-signal
	var font := ThemeDB.fallback_font
	for namn in _rutor:
		var r: Rect2 = _rutor[namn]
		var c := r.get_center()
		var aktiv: bool = _tryck.get(namn, false)
		draw_circle(c, _radie, Color(0.09, 0.08, 0.10, 0.72 if not aktiv else 0.92))
		draw_arc(c, _radie, 0.0, TAU, 24, Color(0.98, 0.76, 0.36, 0.9), 1.5)
		var text: String = {"upp": "▲", "ned": "▼", "vanster": "◀", "hoger": "▶",
			"tur": "E", "spela": "P"}.get(namn, "?")
		var m := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(font, c + Vector2(-m.x * 0.5, m.y * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.92))

func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch):
		return
	var t := event as InputEventScreenTouch
	var p := t.position
	var träff := ""
	for namn in _rutor:
		if (_rutor[namn] as Rect2).has_point(p):
			träff = namn
			break
	if träff.is_empty():
		return
	accept_event()
	_tryck[träff] = t.pressed
	queue_redraw()
	# Tangenten skickas som en riktig händelse: spelet ser ingen skillnad på ett finger och ett
	# tangenttryck, så ingen spelmekanik behöver en andra väg in.
	var kod := 0
	if STYR.has(träff):
		kod = int(STYR[träff])
	else:
		kod = KEY_E if träff == "tur" else KEY_P
	if t.pressed:
		_skicka(kod, true)
	else:
		_skicka(kod, false)

func _skicka(kod: int, ned: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = kod
	e.physical_keycode = kod
	e.pressed = ned
	Input.parse_input_event(e)
