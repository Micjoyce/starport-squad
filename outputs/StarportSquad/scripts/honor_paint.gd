extends GridContainer

const BRUSH := ["273848","e5edf2","3c9ab0","67b976","c0a344","d55c57","9d6ed8"]
var art := PackedStringArray()
var ink := 2
var cells: Array[Button] = []
var changed: Callable

func setup(previous: PackedStringArray, callback: Callable) -> void:
 columns = 8
 changed = callback
 art = previous.duplicate()
 if art.size()!=64:
  art.resize(64)
  art.fill(BRUSH[0])
 for i in range(64):
  var cell := Button.new()
  cell.custom_minimum_size = Vector2(35,29)
  cell.focus_mode = Control.FOCUS_NONE
  add_child(cell)
  cells.append(cell)
  apply_color(i)
  cell.pressed.connect(func(): paint(i))
  cell.mouse_entered.connect(func():
   if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): paint(i))

func apply_color(i: int) -> void:
 var style := StyleBoxFlat.new()
 style.bg_color = Color(art[i])
 style.border_color = style.bg_color.lightened(.23)
 style.set_border_width_all(1)
 for state in ["normal","hover","pressed"]:
  cells[i].add_theme_stylebox_override(state,style)

func paint(index: int) -> void:
 art[index] = BRUSH[ink]
 apply_color(index)
 changed.call(art)

func nearest_style() -> String:
 var average := Vector3.ZERO
 var amount := 0
 for pixel in art:
  if pixel==BRUSH[0]: continue
  var c := Color(pixel)
  average += Vector3(c.r,c.g,c.b)
  amount += 1
 if amount==0: return "星港白"
 average /= amount
 var names := ["星港白","极光蓝","森野绿","荣耀金","余烬红","星云紫"]
 var best := INF
 var name := ""
 for i in range(names.size()):
  var color := Color(BRUSH[i+1])
  var distance := average.distance_squared_to(Vector3(color.r,color.g,color.b))
  if distance<best:
   best = distance
   name = names[i]
 return name
