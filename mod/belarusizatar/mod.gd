extends Node
## Беларусізатар для The Dark Queen of Mortholme. (c) mashninski, MIT.
## Файлы гульні не мяняюцца: пераклад дадаецца ў памяці як яшчэ адна мова, «Беларуская».

const LANG := "be"
const TITLE := "Беларуская"
const CREDIT := "Беларуская                    mashninski"
var dir := ""
var tex := {}
var icons := {}

class BeTranslation extends Translation:
	var map := {}
	func _get_message(src: StringName, _context: StringName) -> StringName:
		return StringName(map.get(String(src).sha256_text().left(16), ""))

func _init() -> void:
	dir = (get_script() as Script).resource_path.get_base_dir()
	var data = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("be.json")))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("belarusizatar: be.json ня прачытаны, гульня застаецца безь перакладу")
		return
	var m = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("tex/meta.json")))
	if typeof(m) == TYPE_DICTIONARY: icons = m
	var t := BeTranslation.new()
	t.locale = LANG
	t.map = data
	TranslationServer.add_translation(t)
	_first_run()

func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)

## Першы запуск пасьля ўсталяваньня: адразу ўключыць беларускую. Далей выбар за гульцом.
func _first_run() -> void:
	if FileAccess.file_exists("user://belarusizatar.txt"): return
	var f := FileAccess.open("user://belarusizatar.txt", FileAccess.WRITE)
	if f == null: return
	# Запомніць ранейшую мову, каб выдаленьне яе вярнула
	f.store_string(FileAccess.get_file_as_string("user://settings.save").strip_edges())
	f.close()
	f = FileAccess.open("user://settings.save", FileAccess.WRITE)
	if f:
		f.store_line(JSON.stringify(LANG))
		f.close()

func _on_node_added(n: Node) -> void:
	if n.scene_file_path == "res://Scenes/titlescreen.tscn":
		_add_language(n)
	if TranslationServer.get_locale() != LANG: return
	if n.scene_file_path == "res://Scenes/credits.tscn":
		_add_credit(n)
	if n is Sprite2D or n is TextureRect:
		var r = _be_tex(n.texture)
		if r: n.texture = r
	elif n is AnimatedSprite2D and n.sprite_frames:
		_be_frames(n)

func _add_language(root: Node) -> void:
	var ru := root.get_node_or_null("Canvas/MenuBar/Languages/HBoxContainer/ru")
	if ru == null: return
	var box := ru.get_parent()
	if box.has_node(LANG): return
	var c := ru.duplicate()
	c.name = LANG
	c.get_node("Button").text = TITLE
	box.add_child(c)
	box.move_child(c, 1)
	c.owner = root
	c.get_node("Button").owner = root

## Радок перакладчыка ў канцы сьпісу «Пераклад» (толькі калі ўключаная беларуская).
func _add_credit(root: Node) -> void:
	var box := root.get_node_or_null("3/Names") as VBoxContainer
	if box == null or box.has_node("Belarusizatar"): return
	var src := box.get_node_or_null("RichTextLabel3") as RichTextLabel
	if src == null: return
	var c := src.duplicate() as RichTextLabel
	c.name = "Belarusizatar"
	c.text = CREDIT
	# Радкоў стала больш: крыху сьцішыць прамежкі, каб сьпіс застаўся на экране
	box.add_theme_constant_override("separation", box.get_theme_constant("separation") - 2)
	box.add_child(c)

func _be_tex(t: Texture2D) -> Texture2D:
	if t == null or not t.resource_path.begins_with("res://UI/Multilingual/"): return null
	var key := t.resource_path.get_file().get_basename().trim_suffix("_en")
	if tex.has(key): return tex[key]
	var im := Image.new()
	var p := dir.path_join("tex").path_join(key + ".png")
	if not FileAccess.file_exists(p) or im.load_png_from_buffer(FileAccess.get_file_as_bytes(p)) != OK: return null
	# Значок кнопкі геймпада бярэцца з малюнка самой гульні
	var src := t.get_image()
	if src.is_compressed(): src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	im.convert(Image.FORMAT_RGBA8)
	if icons.has(key):
		im.blit_rect(src, _icon(src), Vector2i(int(icons[key][0]), int(icons[key][1])))
	tex[key] = ImageTexture.create_from_image(im)
	return tex[key]

## Значок — адзіны шэры (непразрысты, амаль бяз колеру) круг у малюнку.
func _icon(im: Image) -> Rect2i:
	var a := Vector2i(999, 999)
	var b := Vector2i(-1, -1)
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.9 and c.v > 0.2 and c.v < 0.5 and c.s < 0.15:
				a = Vector2i(mini(a.x, x), mini(a.y, y))
				b = Vector2i(maxi(b.x, x), maxi(b.y, y))
	if b.x < 0: return Rect2i()
	return Rect2i(a - Vector2i.ONE, b - a + Vector2i(3, 3)).intersection(Rect2i(Vector2i.ZERO, im.get_size()))

func _be_frames(n: AnimatedSprite2D) -> void:
	var sf := n.sprite_frames
	var copy: SpriteFrames = null
	for an in sf.get_animation_names():
		for i in sf.get_frame_count(an):
			var r := _be_tex(sf.get_frame_texture(an, i))
			if r:
				if copy == null: copy = sf.duplicate()
				copy.set_frame(an, i, r, sf.get_frame_duration(an, i))
	if copy:
		var an := n.animation
		n.sprite_frames = copy
		n.animation = an
