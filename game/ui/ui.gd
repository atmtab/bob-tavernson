class_name GameUI
extends CanvasLayer
## Весь интерфейс: реплики, голос Мастера, выбор, журнал, подсказки, очередь инициативы, титры.

signal _advance
signal _chosen(index: int)
signal prompt_pressed

const INK := Color("#3b2417")
const PAPER := Color("#fdf1d3")
const GOLD := Color("#f2c14e")
const NIGHT := Color(0.09, 0.06, 0.09)
const BLANK := Color("#fbf7ec") # белый лист, которым становится забытое место

const PEOPLE := {
	"БОБ": ["bob", 1.0], "НЕЗНАКОМЕЦ": ["stranger", 0.6], "КУЗНЕЦ": ["smith", 0.7],
	"ВДОВА": ["widow", 1.35], "ЦИРЮЛЬНИК": ["barber", 1.15], "МОГИЛЬЩИК": ["gravedigger", 0.65],
	"ГЕРОЙ": ["guest_hero", 1.2], "КРАСНЫЙ ГНОМ": ["dwarf_red", 0.85], "СЕРЫЙ ГНОМ": ["dwarf_gray", 0.8],
	"ЧЁРНЫЙ ГНОМ": ["dwarf_black", 0.75], "АЛЬДЕБРАНД": ["aldebrand", 0.8], "МРАК": ["mrak", 0.9],
	"ЛЮСЬЕН": ["lucien", 1.25], "ЭЛЬМИРА": ["elmira", 1.4],
	"ТАБУРЕТ": ["stool_mimic", 1.7], "СКЕЛЕТ": ["skeleton", 1.05],
	"ВЕСЫ": ["vesy", 0.95], "ПЕКАРЬ": ["baker", 0.85], "МАРТА": ["marta", 1.3], "АГЛАЯ": ["aglaya", 1.1],
	"ГВИДО": ["guido", 0.75], "СНОСКИН": ["snoskin", 0.7], "ЗУБЧИК": ["zubchik", 1.6], "НОВИЧОК": ["newbie", 1.3],
	"ГУСТАВ": ["gustav", 0.45], "МОР’ГХА’РА’ЗУЛ": ["morghrazul", 0.5],
	"ПОЛСОБАКИ": ["dog_front_half", 1.5], "СОБАКА": ["dog", 1.5], "ЛИСТ": ["character_sheet", 1.8],
}

var busy := false # открыта реплика или выбор
var hurried := false # игрок оборвал говорящего на полуслове

var _root := Control.new()
var _fade := ColorRect.new()
var _box: PanelContainer
var _box_name: Label
var _box_text: Label
var _box_face: TextureRect
var _box_more: Label
var _master: PanelContainer
var _master_text: Label
var _choices: VBoxContainer
var _choices_panel: PanelContainer
var _journal: PanelContainer
var _journal_list: VBoxContainer
var _prompt: PanelContainer
var _prompt_text: Label
var _hint: Label
var _bag: HBoxContainer
var _queue: HBoxContainer
var _queue_title: Label
var _toast: HBoxContainer
var _toast_text: Label
var _cards: Control
var _candles := HBoxContainer.new()
var _buttons := HBoxContainer.new()
var _button_keys := {}
var _boss := VBoxContainer.new()
var _boss_name: Label
var _boss_fill := ColorRect.new()
var _typing: Label
var _selected := 0


func _ready() -> void:
	layer = 10
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_fade()
	_build_queue()
	_build_journal()
	_build_bag()
	_build_prompt()
	_build_master()
	_build_box()
	_build_choices()
	_build_toast()
	_build_extras()
	_cards = Control.new()
	_cards.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cards)


# --- Реплики ---------------------------------------------------------------

## voice: путь к записи реплики. Без записи текст печатается со стуком.
func say(who: String, mood: String, text: String, voice := "") -> void:
	busy = true
	hide_prompt()
	text = text.replace("…", "...") # в шрифте многоточие висит посередине строки
	var label := _box_text
	var pitch := 1.0
	if who in ["МАСТЕР", "ГОЛОС ИЗДАЛЕКА"]:
		_master_text.text = text
		_master.visible = true
		_box.visible = false
		label = _master_text
		pitch = 0.5
	else:
		var person: Array = PEOPLE[who]
		_box_name.text = who if mood == "" else "%s  (%s)" % [who, mood]
		_box_face.texture = Art.portrait(person[0])
		_box_text.text = text
		_box.visible = true
		_master.visible = false
		pitch = person[1]
	_place()
	await _type(label, pitch, Sfx.speak(voice))
	await _advance
	Sfx.hush()
	_box.visible = false
	_master.visible = false
	busy = false


func choose(title: String, options: Array) -> int:
	busy = true
	hide_prompt()
	for child in _choices.get_children():
		child.free()
	_choices.add_child(_label(title.replace("…", "..."), INK))
	for i in options.size():
		var b := Button.new()
		b.text = String(options[i]).replace("…", "...")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(minf(400, _size().x - 60), 0)
		b.add_theme_font_size_override("font_size", 12)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
		b.mouse_entered.connect(_select.bind(i))
		b.pressed.connect(func(): _chosen.emit(i))
		_choices.add_child(b)
	_choices_panel.visible = true
	_select(0)
	_place()
	var index: int = await _chosen
	Sfx.play("click")
	_choices_panel.visible = false
	busy = false
	return index


func _select(index: int) -> void:
	_selected = index
	for i in range(1, _choices.get_child_count()):
		var on := i - 1 == index
		var style := StyleBoxFlat.new()
		style.bg_color = GOLD if on else Color(0, 0, 0, 0)
		style.set_content_margin_all(4)
		for state in ["normal", "hover", "pressed"]:
			_choices.get_child(i).add_theme_stylebox_override(state, style)


func _type(label: Label, pitch: float, voiced: float) -> void:
	_box_more.visible = false
	_typing = label
	label.visible_characters = 0
	var total := label.text.length()
	var shown := 0.0
	var last := 0
	# С голосом текст идёт ровно и заканчивается чуть раньше речи.
	var pace := clampf(voiced * 0.85 / maxf(1.0, total), 0.012, 0.09) if voiced > 0.0 else Tuning.LETTER_TIME
	while label.visible_characters < total and _typing == label:
		await get_tree().process_frame
		var i := label.visible_characters
		var slow := Tuning.SENTENCE_PAUSE if voiced == 0.0 and i > 0 and label.text[i - 1] in ".?!" else 1.0
		shown += get_process_delta_time() / (pace * slow)
		label.visible_characters = mini(total, int(shown))
		if voiced == 0.0 and label.visible_characters - last >= 3:
			last = label.visible_characters
			Sfx.play("blip", -12.0, pitch * randf_range(0.94, 1.06))
	label.visible_characters = -1
	_typing = null
	_box_more.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not busy:
		if event is InputEventKey and event.pressed and not event.echo and _button_keys.has(event.physical_keycode):
			get_viewport().set_input_as_handled()
			_button_keys[event.physical_keycode].call()
		return
	var next := false
	if event is InputEventMouseButton:
		next = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if _choices_panel.visible:
			var count := _choices.get_child_count() - 1
			if key in [KEY_DOWN, KEY_S]:
				_select((_selected + 1) % count)
			elif key in [KEY_UP, KEY_W]:
				_select((_selected + count - 1) % count)
			elif key >= KEY_1 and key < KEY_1 + count:
				_chosen.emit(key - KEY_1)
			elif key in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				_chosen.emit(_selected)
			get_viewport().set_input_as_handled()
			return
		next = key in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
	if next and not _choices_panel.visible:
		get_viewport().set_input_as_handled()
		if _typing:
			hurried = true
			_typing = null # первое нажатие показывает фразу целиком
		else:
			_advance.emit()


# --- Журнал, предметы, подсказки -------------------------------------------

## rows: [{text, done, side}]
func set_journal(title: String, rows: Array) -> void:
	for child in _journal_list.get_children():
		child.free()
	var head := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.texture = Art.texture("ui_quest_journal")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)
	head.add_child(_label(title, INK))
	_journal_list.add_child(head)
	for row in rows:
		var line := _label(("+ " if row.get("done", false) else "- ") + row.text, INK)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 168
		if row.get("done", false) or row.get("side", false):
			line.modulate.a = 0.55
		_journal_list.add_child(line)
	_journal.visible = true
	_place()


func hide_journal() -> void:
	_journal.visible = false


func set_bag(items: Array) -> void:
	for child in _bag.get_children():
		child.free()
	for item in items:
		var icon := TextureRect.new()
		icon.texture = Art.texture(item)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		_bag.add_child(icon)


func show_prompt(text: String, at: Vector2) -> void:
	_prompt_text.text = "E  " + text
	_prompt.visible = true
	_prompt.reset_size()
	var pos := at - Vector2(_prompt.size.x / 2.0, _prompt.size.y)
	_prompt.position = pos.clamp(Vector2(4, 4), _size() - _prompt.size - Vector2(4, 4)).round()


func hide_prompt() -> void:
	_prompt.visible = false


func set_hint(text: String) -> void:
	_hint.text = text


## Галочка «Без броска» над головой.
func success(at: Vector2, text := "Без броска") -> void:
	Sfx.play("ok", -4.0)
	_toast_text.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast.reset_size()
	_toast.position = (at - Vector2(_toast.size.x / 2.0, 0)).clamp(Vector2(4, 4), _size() - _toast.size - Vector2(4, 4)).round()
	var t := create_tween()
	t.tween_property(_toast, "position:y", _toast.position.y - 14.0, 0.9)
	t.tween_property(_toast, "modulate:a", 0.0, 0.3)
	t.tween_callback(_toast.hide)


## Свечи Терпения Мастера. Пока не вызвана, их не видно.
func set_candles(lit: int) -> void:
	for child in _candles.get_children():
		child.free()
	for i in Tuning.CANDLES:
		var icon := TextureRect.new()
		icon.texture = Art.texture("ui_patience_candle_lit" if i < lit else "ui_patience_candle_out")
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(22, 43)
		icon.size_flags_vertical = Control.SIZE_SHRINK_END
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_candles.add_child(icon)
	_candles.reset_size()


func hide_candles() -> void:
	for child in _candles.get_children():
		child.free()


## Кнопки внизу экрана: [[клавиша, подпись, что вызвать]]. Пустой список убирает их.
func set_buttons(list: Array) -> void:
	for child in _buttons.get_children():
		child.queue_free()
	_button_keys.clear()
	for item in list:
		var b := Button.new()
		b.text = ("%s  %s" % [OS.get_keycode_string(item[0]), item[1]]).replace("…", "...")
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 12)
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(state, INK)
		b.add_theme_stylebox_override("normal", _flat(PAPER, 6))
		b.add_theme_stylebox_override("hover", _flat(GOLD, 6))
		b.add_theme_stylebox_override("pressed", _flat(GOLD, 6))
		b.pressed.connect(func(): if not busy: item[2].call())
		_button_keys[item[0]] = item[2]
		_buttons.add_child(b)
	_buttons.visible = not list.is_empty()


## Короткая надпись, которая всплывает над местом и гаснет.
func pop(text: String, at: Vector2, color := PAPER) -> void:
	var l := _label(text, color)
	l.add_theme_color_override("font_outline_color", NIGHT)
	l.add_theme_constant_override("outline_size", 4)
	_root.add_child(l)
	l.reset_size()
	l.position = (at - Vector2(l.size.x / 2.0, 0)).round()
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 18.0, 0.9)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)


# --- Очередь инициативы -----------------------------------------------------

## fighters: [[skin, число]]
func show_queue(title: String, fighters: Array, current := 0) -> void:
	for child in _queue.get_children():
		child.free()
	for i in fighters.size():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _flat(GOLD if i == current else Color(PAPER, 0.85), 2))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		var face := TextureRect.new()
		face.texture = Art.portrait(fighters[i][0])
		col.add_child(face)
		var num := _label(str(fighters[i][1]), INK)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(num)
		card.add_child(col)
		_queue.add_child(card)
	_queue_title.text = title
	_queue_title.get_parent().visible = true
	_place()


func hide_queue() -> void:
	_queue_title.get_parent().visible = false


# --- Полоска большого врага ---------------------------------------------------

func set_boss(title: String, value: float, total: float, color := Color("#cf4f42")) -> void:
	_boss_name.text = title
	_boss_fill.color = color
	_boss_fill.size = Vector2(roundf(_boss.custom_minimum_size.x * clampf(value / total, 0.0, 1.0)), 7)
	_boss.visible = true


func hide_boss() -> void:
	_boss.visible = false


## Вспышка во весь экран.
func flash(color: Color, time := 1.0) -> void:
	var rect := ColorRect.new()
	rect.color = color
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rect)
	var t := create_tween()
	t.tween_property(rect, "modulate:a", 0.0, time)
	t.tween_callback(rect.queue_free)


# --- Экран целиком ----------------------------------------------------------

func set_dark(on: bool) -> void:
	_fade.modulate.a = 1.0 if on else 0.0


## Убрать всё, что осталось от главы, и затемнить экран.
func reset() -> void:
	set_dark(true)
	set_bag([])
	set_buttons([])
	set_hint("")
	hide_prompt()
	hide_journal()
	hide_queue()
	hide_candles()
	hide_boss()


func fade_to(alpha: float, time: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "modulate:a", alpha, time)
	await t.finished


## Надпись по центру: строки вида [текст, размер, цвет].
func card(lines: Array, time := 0.8) -> void:
	clear_card()
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	_cards.add_child(col)
	for line in lines:
		var l := _label(String(line[0]).replace("…", "..."), line[2])
		l.add_theme_font_size_override("font_size", line[1])
		l.add_theme_color_override("font_outline_color", NIGHT)
		l.add_theme_constant_override("outline_size", 6)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate.a = 0.0
		col.add_child(l)
	# Один твин на все строки: новый твин из сигнала предыдущего в долгом кадре роняет движок.
	var t := create_tween()
	for l in col.get_children():
		t.tween_property(l, "modulate:a", 1.0, time)
	await t.finished


func clear_card() -> void:
	for child in _cards.get_children():
		child.queue_free()


# --- Сборка -----------------------------------------------------------------

func _size() -> Vector2:
	return _root.get_viewport_rect().size


## Размеры окна в браузере меняются, поэтому место панелей считаем заново.
func _place() -> void:
	var s := _size()
	var width := minf(s.x - 16.0, 460.0)
	_box_text.custom_minimum_size.x = width - 28 - 56 - 28
	_box.custom_minimum_size = Vector2(width, 78)
	_box.reset_size()
	_box.position = Vector2((s.x - width) / 2.0, s.y - _box.size.y - 8.0).round()
	_master_text.custom_minimum_size.x = width - 28
	_master.reset_size()
	_master.position = Vector2((s.x - _master.size.x) / 2.0, 10).round()
	_choices_panel.reset_size()
	_choices_panel.position = Vector2((s.x - _choices_panel.size.x) / 2.0, s.y - _choices_panel.size.y - 8.0).round()
	_journal.reset_size()
	_journal.position = Vector2(s.x - _journal.size.x - 6.0, 6)
	_buttons.modulate.a = 0.0 if busy else 1.0
	_hint.modulate.a = 0.0 if _box.visible or _choices_panel.visible else 1.0
	# Подсказка не залезает на предметы слева и свечи справа.
	_hint.size = Vector2(maxf(200.0, s.x - 270.0), 0)
	_hint.position = Vector2((s.x - _hint.size.x) / 2.0, s.y - _hint.size.y - 8.0).round()
	_buttons.reset_size()
	_buttons.position = Vector2((s.x - _buttons.size.x) / 2.0, s.y - _buttons.size.y - 8.0).round()
	_candles.position = Vector2(s.x - _candles.size.x - 8.0, s.y - _candles.size.y - 6.0).round()
	_candles.modulate.a = 0.0 if _box.visible or _choices_panel.visible and s.x < 720.0 else 1.0
	_boss.reset_size()
	_boss.position = Vector2((s.x - _boss.size.x) / 2.0, 8).round()
	_boss.modulate.a = 0.0 if _master.visible else 1.0
	var q: Control = _queue_title.get_parent()
	q.reset_size()
	q.position = Vector2(6, 6)


func _process(_delta: float) -> void:
	_place()
	# Пока говорит Мастер, журнал не должен залезать под его слова.
	_journal.modulate.a = 0.0 if _master.visible and _size().x < 860.0 else 1.0
	(_queue_title.get_parent() as Control).modulate.a = _journal.modulate.a


func _label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text.replace("…", "...")
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_constant_override("line_spacing", 2)
	return l


func _flat(color: Color, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = INK
	s.set_border_width_all(1)
	s.set_content_margin_all(margin)
	s.anti_aliasing = false
	return s


func _paper(margin := 14) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = Art.texture("ui_panel_9slice")
	s.set_texture_margin_all(10)
	s.set_content_margin_all(margin)
	return s


func _panel(style: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(p)
	return p


func _build_fade() -> void:
	_fade.color = NIGHT
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)


func _build_box() -> void:
	_box = _panel(_paper())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(row)
	_box_face = TextureRect.new()
	_box_face.custom_minimum_size = Vector2(56, 56)
	_box_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_box_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_box_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_box_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_box_face)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_box_name = _label("", Color("#a13d2d"))
	col.add_child(_box_name)
	_box_text = _label("", INK)
	_box_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_box_text)
	_box_more = _label("→", Color("#a13d2d"))
	_box_more.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_box_more)


func _build_master() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(NIGHT, 0.88)
	s.border_color = GOLD
	s.border_width_bottom = 1
	s.border_width_top = 1
	s.set_content_margin_all(12)
	s.anti_aliasing = false
	_master = _panel(s)
	_master_text = _label("", GOLD)
	_master_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_master_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_master.add_child(_master_text)


func _build_choices() -> void:
	_choices_panel = _panel(_paper())
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 2)
	_choices_panel.add_child(_choices)


func _build_journal() -> void:
	_journal = _panel(_paper(12))
	_journal_list = VBoxContainer.new()
	_journal_list.add_theme_constant_override("separation", 2)
	_journal.add_child(_journal_list)


func _build_prompt() -> void:
	_prompt = _panel(_flat(PAPER, 4))
	_prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	_prompt_text = _label("", INK)
	_prompt.add_child(_prompt_text)
	_prompt.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_prompt.accept_event()
			prompt_pressed.emit())


func _build_bag() -> void:
	_bag = HBoxContainer.new()
	_bag.add_theme_constant_override("separation", 6)
	_bag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	_bag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bag)
	_hint = _label("", PAPER)
	_hint.add_theme_color_override("font_outline_color", NIGHT)
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)


func _build_queue() -> void:
	var col := VBoxContainer.new()
	col.visible = false
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_queue_title = _label("", PAPER)
	_queue_title.add_theme_color_override("font_outline_color", NIGHT)
	_queue_title.add_theme_constant_override("outline_size", 4)
	col.add_child(_queue_title)
	_queue = HBoxContainer.new()
	_queue.add_theme_constant_override("separation", 3)
	col.add_child(_queue)
	_root.add_child(col)


func _build_extras() -> void:
	_candles.add_theme_constant_override("separation", 0)
	_candles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_candles)
	_boss.visible = false
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss.custom_minimum_size.x = 300
	_boss_name = _label("", PAPER)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_color_override("font_outline_color", NIGHT)
	_boss_name.add_theme_constant_override("outline_size", 4)
	_boss.add_child(_boss_name)
	var bar := ColorRect.new()
	bar.color = NIGHT
	bar.custom_minimum_size = Vector2(300, 9)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_fill.position = Vector2(0, 1)
	_boss_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_boss_fill)
	_boss.add_child(bar)
	_root.add_child(_boss)
	_buttons.visible = false
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.add_theme_constant_override("separation", 8)
	_root.add_child(_buttons)


func _build_toast() -> void:
	_toast = HBoxContainer.new()
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = Art.texture("ui_action_no_roll")
	_toast.add_child(icon)
	_toast_text = _label("", PAPER)
	_toast_text.add_theme_color_override("font_outline_color", NIGHT)
	_toast_text.add_theme_constant_override("outline_size", 4)
	_toast.add_child(_toast_text)
	_root.add_child(_toast)
