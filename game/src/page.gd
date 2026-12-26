extends Node
## For a browser build shown in a frame: the page around it keeps the save, the sound switch
## and full screen. The other side is old-web/page/nova-shift-frame.tsx. On a phone this does
## nothing.

signal loaded(save: Variant)

var framed := false
var full := false
## Kept, because the browser only borrows it.
var _hear: JavaScriptObject


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	framed = is_true("window.parent !== window")
	if framed:
		_hear = JavaScriptBridge.create_callback(_heard)
		JavaScriptBridge.get_interface("window").addEventListener("message", _hear)


## The bridge hands a yes back as a number, which is never equal to true.
func is_true(js: String) -> bool:
	return JavaScriptBridge.eval("Number(%s)" % js, true) == 1


func tell(what: String, data: Variant = null) -> void:
	if framed:
		var text := JSON.stringify(JSON.stringify({"say": what, "data": data}))
		JavaScriptBridge.eval("parent.postMessage(%s, location.origin)" % text, true)


func _heard(args: Array) -> void:
	var e: JavaScriptObject = args[0]
	if e.origin != JavaScriptBridge.get_interface("location").origin or not e.data is String:
		return
	var message: Variant = JSON.parse_string(e.data)
	if not message is Dictionary:
		return
	match message.get("say"):
		"load":
			loaded.emit(message.data)
		"sound":
			if Settings.sound != message.data:
				Settings.sound = message.data
				Settings.save()
		"full":
			full = message.data
		"hidden":
			Sound.rest(message.data)
