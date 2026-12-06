extends CanvasLayer

var seconds := 0.0
var limit_minutes := 15
var notice: AcceptDialog
var clock: Label
var previous_mouse := Input.MOUSE_MODE_VISIBLE
const FONT = preload("res://assets/NotoSansSC.ttf")

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 layer = 50
 clock = Label.new()
 clock.position = Vector2(625,16)
 clock.add_theme_font_override("font",FONT)
 clock.add_theme_font_size_override("font_size",19)
 clock.add_theme_color_override("font_shadow_color",Color.BLACK)
 clock.add_theme_constant_override("shadow_offset_y",2)
 clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(clock)
 notice = AcceptDialog.new()
 notice.title = "休息提醒"
 notice.dialog_text = "已玩到设定时间。可以起来活动一下，回来后再继续。"
 notice.ok_button_text = "继续游戏"
 notice.get_label().add_theme_font_override("font",FONT)
 notice.get_label().add_theme_font_size_override("font_size",22)
 notice.confirmed.connect(resume_game)
 notice.canceled.connect(resume_game)
 add_child(notice)
 set_process(Array(OS.get_cmdline_user_args()).filter(func(arg): return "check" in arg or "test" in arg or "preview" in arg or arg=="--record-promo").is_empty())

func set_limit(minutes: int) -> void:
 limit_minutes = clampi(minutes,10,20)

func _process(dt: float) -> void:
 var scene := get_tree().current_scene
 var active := false
 if is_instance_valid(scene):
  if "active" in scene:
   active = bool(scene.get("active"))
   if "modal" in scene and is_instance_valid(scene.get("modal")):
    active = active and not scene.get("modal").visible
  elif "fighting" in scene:
   active = bool(scene.get("fighting"))
 clock.visible = active or notice.visible
 if not active or notice.visible or get_tree().paused:
  return
 seconds += dt
 var whole := int(seconds)
 clock.text = "%02d:%02d / %d 分钟" % [whole/60,whole%60,limit_minutes]
 if seconds>=limit_minutes*60:
  previous_mouse = Input.mouse_mode
  Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
  get_tree().paused = true
  notice.popup_centered(Vector2i(600,190))

func resume_game() -> void:
 seconds = 0
 get_tree().paused = false
 Input.mouse_mode = previous_mouse
