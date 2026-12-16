extends Control

# A tela inicial cabe inteira nos 720 px de altura do viewport: a versão
# anterior empilhava os quatro modos em coluna única (96 px de título + quatro
# blocos de botão e descrição) e estourava a tela em cima e embaixo, porque o
# CenterContainer não encolhe nem rola o conteúdo. Agora os modos vivem numa
# grade 2x2, que sobra espaço na vertical e ainda deixa cada modo com área de
# clique generosa.

const TILE_TEXTURE := preload("res://assets/minesweeper_tiles/masked_tile.png")
# O fundo repete o tile do campo minado na mesma escala do jogo (16 px x 2).
const PATTERN_SCALE := 2

const COL_BG := Color(0.055, 0.057, 0.082)
const COL_PATTERN := Color(0.52, 0.56, 0.78, 0.055)
const COL_CARD := Color(0.102, 0.108, 0.149)
const COL_CARD_HOVER := Color(0.149, 0.157, 0.216)
const COL_CARD_PRESSED := Color(0.082, 0.086, 0.122)
const COL_BORDER := Color(0.200, 0.212, 0.282)
const COL_TEXT := Color(0.902, 0.914, 0.953)
const COL_MUTED := Color(0.576, 0.600, 0.682)
const COL_TITLE_OUTLINE := Color(0.137, 0.106, 0.047)
const COL_TITLE := Color(0.961, 0.871, 0.502)

const CARD_SIZE := Vector2(470, 124)

# Cada modo herda a cor do que ele é no jogo: a chave dourada, o azul dos
# setores, o vermelho da cripta e o verde da ilha do Dodo.
const MODES := [
	{
		"key": "1",
		"title": "Caça às chaves",
		"desc": "Ache 5 chaves escondidas no campo antes do tempo acabar.\nUm passo em falso numa bomba encerra a corrida.",
		"accent": Color(0.949, 0.780, 0.259),
		"scene": "res://main.tscn",
	},
	{
		"key": "2",
		"title": "Exploração (proto)",
		"desc": "Mova o cavaleiro por um mapa infinito de setores.\nCada portal abre um novo campo para revelar.",
		"accent": Color(0.361, 0.718, 0.949),
		"scene": "res://explore.tscn",
	},
	{
		"key": "3",
		"title": "Cripta",
		"desc": "Role os dados para desarmar as armadilhas do campo.\nJunte ouro e sobreviva com seus 5 pontos de vida.",
		"accent": Color(0.878, 0.322, 0.353),
		"scene": "res://classic.tscn",
	},
	{
		"key": "4",
		"title": "Save the Dodo",
		"desc": "Abra caminho pelos quatro lados da ilha até o Dodo.\nCada anel só cede quando você o cerca por inteiro.",
		"accent": Color(0.400, 0.820, 0.478),
		"scene": "res://dodo.tscn",
	},
]

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var pattern := TextureRect.new()
	pattern.texture = _make_pattern_texture()
	pattern.stretch_mode = TextureRect.STRETCH_TILE
	pattern.modulate = COL_PATTERN
	pattern.set_anchors_preset(Control.PRESET_FULL_RECT)
	pattern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pattern)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "MSDD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", COL_TITLE)
	title.add_theme_color_override("font_outline_color", COL_TITLE_OUTLINE)
	title.add_theme_constant_override("outline_size", 10)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "M I N E S W E E P E R   ×   D & D"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", COL_MUTED)
	vbox.add_child(subtitle)

	vbox.add_child(_make_spacer(40))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	vbox.add_child(grid)

	var first: Button = null
	for mode in MODES:
		var card := _make_card(mode)
		grid.add_child(card)
		if first == null:
			first = card

	vbox.add_child(_make_spacer(28))

	var hint := Label.new()
	hint.text = "clique num modo  ·  ou tecle 1 – 4"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.38, 0.40, 0.47))
	vbox.add_child(hint)

	if first != null:
		first.grab_focus()

func _make_spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer

# O fundo usa o próprio tile fechado do campo, reamostrado em nearest pra não
# borrar o pixel art.
func _make_pattern_texture() -> ImageTexture:
	# copy_from em vez de duplicate(): devolve um Image de verdade (duplicate()
	# é tipado como Resource) e garante que o original não seja mexido.
	var img := Image.new()
	img.copy_from(TILE_TEXTURE.get_image())
	img.resize(
		img.get_width() * PATTERN_SCALE,
		img.get_height() * PATTERN_SCALE,
		Image.INTERPOLATE_NEAREST
	)
	return ImageTexture.create_from_image(img)

func _card_stylebox(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border_width)
	sb.border_color = border
	sb.set_corner_radius_all(3)
	return sb

# O cartão é um Button de verdade — assim ganha hover, foco e navegação por
# teclado de graça — com o conteúdo desenhado por cima, sem capturar o mouse.
func _make_card(mode: Dictionary) -> Button:
	var accent: Color = mode["accent"]

	var btn := Button.new()
	btn.custom_minimum_size = CARD_SIZE
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_stylebox_override("normal", _card_stylebox(COL_CARD, COL_BORDER, 1))
	btn.add_theme_stylebox_override("hover", _card_stylebox(COL_CARD_HOVER, accent, 1))
	btn.add_theme_stylebox_override("pressed", _card_stylebox(COL_CARD_PRESSED, accent, 1))
	btn.add_theme_stylebox_override("focus", _card_stylebox(Color(0, 0, 0, 0), accent, 2))
	var scene_path := str(mode["scene"])
	btn.pressed.connect(func() -> void: _go_to(scene_path))

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(row)

	# Faixa de cor na lateral: é o que identifica o modo de relance.
	var strip := ColorRect.new()
	strip.color = accent
	strip.custom_minimum_size = Vector2(6, 0)
	strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(strip)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(margin)

	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 7)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(text)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(head)

	var key := Label.new()
	key.text = mode["key"]
	key.custom_minimum_size = Vector2(16, 0)
	key.add_theme_font_size_override("font_size", 16)
	key.add_theme_color_override("font_color", accent)
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(key)

	var name_label := Label.new()
	name_label.text = mode["title"]
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.add_theme_color_override("font_color", COL_TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(name_label)

	var desc := Label.new()
	desc.text = mode["desc"]
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", COL_MUTED)
	desc.add_theme_constant_override("line_spacing", 4)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(desc)

	# A faixa acende sob o mouse ou com o foco do teclado. Os dois estados são
	# relidos juntos: sair com o mouse de um cartão focado não pode apagá-la.
	var refresh_strip := func() -> void:
		var lit: bool = btn.is_hovered() or btn.has_focus()
		strip.color = accent.lightened(0.25) if lit else accent
	btn.mouse_entered.connect(refresh_strip)
	btn.mouse_exited.connect(refresh_strip)
	btn.focus_entered.connect(refresh_strip)
	btn.focus_exited.connect(refresh_strip)

	return btn

func _go_to(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)

func _on_play_pressed() -> void:
	_go_to("res://main.tscn")

func _on_explore_pressed() -> void:
	_go_to("res://explore.tscn")

func _on_classic_pressed() -> void:
	_go_to("res://classic.tscn")

func _on_dodo_pressed() -> void:
	_go_to("res://dodo.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1 or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_on_play_pressed()
		elif event.keycode == KEY_2:
			_on_explore_pressed()
		elif event.keycode == KEY_3:
			_on_classic_pressed()
		elif event.keycode == KEY_4:
			_on_dodo_pressed()
