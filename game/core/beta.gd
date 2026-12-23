class_name Beta
## Сообщает странице, где сейчас игрок. Страница (web/beta/beta.js) отправляет это на сервер бета-теста.
## Вне сайта, например в редакторе или по ссылке на claude.ai, ничего не делает.

static var enabled := true # автотест выключает, чтобы не попасть в статистику
static var _page: JavaScriptObject
static var _on_pause: JavaScriptObject # ссылку надо хранить, иначе браузер потеряет обработчик
static var _speed := 1.0


static func connect_page() -> void:
	if not enabled or not OS.has_feature("web"):
		return
	_page = JavaScriptBridge.get_interface("bobBeta")
	if _page:
		_on_pause = JavaScriptBridge.create_callback(_pause)
		_page.attach(_on_pause)


static func chapter_started(index: int, title: String) -> void:
	if _page:
		_page.started(index, title)


static func chapter_finished() -> void:
	if _page:
		_page.finished()


static func scene(id: String, line: String) -> void:
	if _page:
		_page.scene(id, line)


## Пока открыта анкета или форма отзыва, время в игре стоит.
static func _pause(args: Array) -> void:
	if args[0] and Engine.time_scale > 0.0:
		_speed = Engine.time_scale
		Engine.time_scale = 0.0
	elif not args[0] and Engine.time_scale == 0.0:
		Engine.time_scale = _speed
