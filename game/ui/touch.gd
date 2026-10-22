extends Control
## TRYCKKNAPPAR FÖR PEKSKÄRM (M269/M270). Spelet läser tangenter i `_unhandled_input`, så en knapp här
## skickar SAMMA tangent — ingen spelmekanik ändras, och tangentbordet fungerar som förut.
##
## LAYOUTEN RÄKNAS I ETT RUTNÄT (M270). Första versionen lade knapparna med fasta förskjutningar i
## radier, och på en bred telefon gled styrkorset ihop: "upp" och "vänster" delade pixlar. Nu räknas
## varje knapp ur ett centrum och ett mellanrum, och `krockar()` mäter att inga två rutor överlappar.
##
## ENTER-KNAPPEN (M270): gaten och trappan svarar på Enter/Space. Utan den gick det inte att gå ut
## ur byn på en telefon.

const MIN_R := 24.0
const MAX_R := 78.0
const KNAPPAR := {
	"upp": KEY_W, "ned": KEY_S, "vanster": KEY_A, "hoger": KEY_D,
	"enter": KEY_ENTER, "tur": KEY_E, "spela": KEY_P,
}
const TECKEN := {"upp": "▲", "ned": "▼", "vanster": "◀", "hoger": "▶", "enter": "⏎", "tur": "E", "spela": "P"}

var _rutor: Dictionary = {}            ## namn -> Rect2 i fönstrets pixlar
var _tryck: Dictionary = {}            ## namn -> sant medan fingret ligger på knappen

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_preset(Control.PRESET_FULL_RECT)

## Rutnätet: styrkors i ett plus till vänster, en kolumn med tre handlingar till höger. Allt mäts ur
## skärmens minsta sida, så samma layout håller både i porträtt och landskap.
func räkna() -> void:
	var vy := size
	if vy.x < 1.0 or vy.y < 1.0:
		return
	var r: float = clampf(minf(vy.x, vy.y) * 0.062, MIN_R, MAX_R)
	var mellan := r * 0.45
	var steg := r * 2.0 + mellan
	var kant := r * 0.5
	var botten := vy.y - kant - vy.y * 0.11       # ovanför HUD:ens nedre list
	var mitten_y := botten - steg
	var vänster_x := kant + r + steg      # vänsterknappen börjar vid kanten, inte utanför
	var höger_x := vy.x - kant - r
	_rutor = {
		"upp": _ruta(Vector2(vänster_x, mitten_y - steg), r),
		"ned": _ruta(Vector2(vänster_x, mitten_y + steg), r),
		"vanster": _ruta(Vector2(vänster_x - steg, mitten_y), r),
		"hoger": _ruta(Vector2(vänster_x + steg, mitten_y), r),
		"enter": _ruta(Vector2(höger_x, mitten_y - steg), r),
		"tur": _ruta(Vector2(höger_x, mitten_y), r),
		"spela": _ruta(Vector2(höger_x, mitten_y + steg), r),
	}

func _ruta(c: Vector2, r: float) -> Rect2:
	return Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0))

## Provet: par av knappar som delar pixlar. Ska alltid vara tomt.
func krockar() -> Array:
	var namn := _rutor.keys()
	var par := []
	for a in range(namn.size()):
		for b in range(a + 1, namn.size()):
			if (_rutor[namn[a]] as Rect2).intersects(_rutor[namn[b]] as Rect2):
				par.append("%s/%s" % [namn[a], namn[b]])
	return par

func _draw() -> void:
	räkna()
	var font := ThemeDB.fallback_font
	for namn in _rutor:
		var r: Rect2 = _rutor[namn]
		var c := r.get_center()
		var radie: float = r.size.x * 0.5
		var aktiv: bool = _tryck.get(namn, false)
		draw_circle(c, radie, Color(0.09, 0.08, 0.10, 0.78 if not aktiv else 0.95))
		draw_arc(c, radie, 0.0, TAU, 28, Color(0.98, 0.76, 0.36, 0.9), 1.5)
		var text: String = TECKEN.get(namn, "?")
		var storlek := int(clampf(radie * 0.85, 12.0, 30.0))
		var m := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, storlek)
		draw_string(font, c + Vector2(-m.x * 0.5, m.y * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, storlek, Color(1, 1, 1, 0.95))

func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch):
		return
	var t := event as InputEventScreenTouch
	for namn in _rutor:
		if (_rutor[namn] as Rect2).has_point(t.position):
			accept_event()
			_tryck[namn] = t.pressed
			queue_redraw()
			_skicka(int(KNAPPAR[namn]), t.pressed)
			return

func _skicka(kod: int, ned: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = kod
	e.physical_keycode = kod
	e.pressed = ned
	Input.parse_input_event(e)
