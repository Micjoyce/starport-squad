extends Node3D
const F = preload("res://scripts/factory.gd")
const Gear = preload("res://scripts/gear.gd")
const COUNTS = [10,16,27,20,39]
const KINDS = ["步枪兵 · 100","火箭兵 · 100","新兵 · 40","机甲兵 · 100","机炮兵 · 100"]
const Guide = preload("res://scripts/creator_guide.gd")
const FONT = preload("res://assets/NotoSansSC.ttf")
const SPEEDS := [.25,1.0,4.0,100.0]
const MAX_UNITS := 120
const CHARGE_SECONDS := 3600.0
const COLORS = [Color("8798a8"),Color("558ac8"),Color("d29b60"),Color("36885c")]
var units: Array = []
var effects: Array = []
var placement := {}
var pending := 0
var fighting := false
var side := 0
var kind := 0
var batch := 1
var energy := [100,100]
var forge := [0,0]
var stage := 0
var paint := 3
var selected: Dictionary = {}
var camera: Camera3D
var status: Label
var info: Label
var kind_menu: OptionButton
var side_menu: OptionButton
var number: SpinBox
var difficulty: OptionButton
var save_name: LineEdit
var extras: VBoxContainer
var result_label: Label
var result_window: AcceptDialog
var clear_button: Button
var charge_button: Button
var guide: AcceptDialog
var store: AcceptDialog
var deploying := false
var controlled: Dictionary = {}
var bosses: Array[Dictionary] = []
var elapsed_charge := -1.0
var speed_index := 1
var outcome := ""
var boss_summon := 0.0
var scorched := false
var round_started := false
var log_text := "先选队伍和兵种，再点地面部署。按 F 或 O 看九步介绍。"
var accumulator := 0.0
var rng := RandomNumberGenerator.new()
var canvas: CanvasLayer
var panel: VBoxContainer
var world: Node3D

func _ready() -> void:
 rng.randomize()
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 world = Node3D.new()
 add_child(world)
 var env = WorldEnvironment.new()
 env.environment = Environment.new()
 env.environment.background_mode = Environment.BG_COLOR
 env.environment.background_color = Color("111f30")
 env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color = Color("bdcfe0")
 env.environment.ambient_light_energy = .8
 add_child(env)
 var sun = DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-55,-35,0)
 sun.light_energy = 1.2
 sun.shadow_enabled = true
 add_child(sun)
 camera = Camera3D.new()
 add_child(camera)
 camera.position = Vector3(0,1.65,32)
 camera.rotation.x = -.16
 camera.current = true
 terrain()
 build_ui()
 if "--creator-check" in OS.get_cmdline_user_args():
  call_deferred("verify")

func terrain() -> void:
 for child in world.get_children(): child.queue_free()
 var floor_material = ShaderMaterial.new()
 floor_material.shader = preload("res://scripts/deck.gdshader")
 F.box(world,Vector3(0,-.3,0),Vector3(100,.6,100),F.mat(Color("352d34")) if scorched else floor_material)
 if scorched:
  return
 var gray = F.mat(Color("3c5262"))
 var glow = F.mat(Color("eeb77e"),.4)
 for x in [-50,50]: F.box(world,Vector3(x,1.1,0),Vector3(.45,2.2,100),gray)
 for z in [-50,50]: F.box(world,Vector3(0,1.1,z),Vector3(100,2.2,.45),gray)
 for x in [-40,40]:
  for z in [-32,-15,15,32]:
   F.box(world,Vector3(x,2.1,z),Vector3(9,4.2,8),gray)
   F.box(world,Vector3(x,4.3,z),Vector3(9.5,.3,8.5),glow)
 for x in [-28,28]:
  F.text3d(world,"训练营" if x<0 else "锻造室",Vector3(x,1,38),44,Color("c9ddd9"))
  F.box(world,Vector3(x,.025,38),Vector3(15,.04,10),gray)
 for side_sign in [-1,1]:
  for i in range(5):
   var point := Vector3(side_sign*(18+i%2*3),0,28-i*12)
   F.cylinder(world,point+Vector3.UP*1.1,.16,2.2,gray,8)
   F.sphere(world,point+Vector3.UP*2.2,.9,F.mat(Color("456655")))
 if stage>0:
  for z in [-24,-8,8,24]:
   for x in [-14,14]:
    F.box(world,Vector3(x,1.8,z),Vector3(8,3.6,5),gray)
    F.box(world,Vector3(x,3.65,z),Vector3(8,.1,5),glow)

func build_ui() -> void:
 canvas = CanvasLayer.new()
 add_child(canvas)
 var screen := Control.new()
 canvas.add_child(screen)
 screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var theme := Theme.new()
 theme.default_font = FONT
 theme.default_font_size = 19
 screen.theme = theme
 var top := HBoxContainer.new()
 top.position = Vector2(24,18)
 screen.add_child(top)
 button(top,"开战 / 暂停", toggle_battle)
 clear_button = button(top,"清空场地",clear_field)
 button(top,"九步介绍 · F / O",rules)
 button(top,"返回主菜单",func(): get_tree().change_scene_to_file("res://main.tscn"))

 var card := PanelContainer.new()
 card.position = Vector2(24,78)
 card.custom_minimum_size.x = 295
 var background := StyleBoxFlat.new()
 background.bg_color = Color("111c28ee")
 background.border_color = Color("395264")
 background.set_border_width_all(1)
 background.content_margin_left = 14
 background.content_margin_right = 14
 background.content_margin_top = 12
 background.content_margin_bottom = 12
 card.add_theme_stylebox_override("panel",background)
 screen.add_child(card)
 panel = VBoxContainer.new()
 panel.add_theme_constant_override("separation",7)
 card.add_child(panel)
 info = Label.new()
 panel.add_child(info)
 info.add_theme_font_size_override("font_size",19)
 var pick := HBoxContainer.new()
 panel.add_child(pick)
 side_menu = OptionButton.new()
 side_menu.add_item("我方")
 side_menu.add_item("敌方")
 pick.add_child(side_menu)
 number = SpinBox.new()
 number.min_value = 1
 number.max_value = 20
 number.value = 1
 pick.add_child(number)
 kind_menu = OptionButton.new()
 for title in KINDS:
  kind_menu.add_item(title)
 panel.add_child(kind_menu)
 button(panel,"部署 · 再点地面",func(): deploying=true; log_text="点击地面部署。右键拖动可转向。"; refresh())
 button(panel,"接管 / 退出 · E",toggle_control)
 button(panel,"敌方随机来袭",spawn_raid)
 var speed := OptionButton.new()
 speed.tooltip_text = "×100 加快清场计时，战斗模拟最高 ×4。"
 for label in ["慢速 ×0.25","正常 ×1","快进 ×4","快进 ×100（计时）"]:
  speed.add_item(label)
 speed.select(speed_index)
 speed.item_selected.connect(func(index): speed_index=index)
 panel.add_child(speed)
 charge_button = button(panel,"充能清场演习 · 60 分钟",start_charge)
 button(panel,"训练与存档",func(): extras.visible=not extras.visible)
 extras = VBoxContainer.new()
 panel.add_child(extras)
 extras.hide()
 button(extras,"训练所选队伍 · 10 能源",train_team)
 button(extras,"锻造护甲 · 20 能源",forge_team)
 button(extras,"升级选中单位 · 10 能源",upgrade_selected)
 button(extras,"随机武器箱",random_weapon)
 button(extras,"军需超市 · Q",open_store)
 button(extras,"下一境界",func(): stage+=1; clear_field())
 save_name = LineEdit.new()
 save_name.text = "我的军事基地"
 extras.add_child(save_name)
 button(extras,"保存创造存档",save_world)
 button(extras,"读取创造存档",load_world)
 status = Label.new()
 status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 status.custom_minimum_size = Vector2(270,72)
 panel.add_child(status)

 result_label = Label.new()
 result_label.text = ""
 result_label.position = Vector2(526,115)
 result_label.custom_minimum_size = Vector2(500,70)
 result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 result_label.add_theme_font_size_override("font_size",44)
 result_label.add_theme_color_override("font_shadow_color",Color.BLACK)
 result_label.add_theme_constant_override("shadow_offset_y",3)
 result_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 screen.add_child(result_label)
 guide = AcceptDialog.new()
 guide.dialog_text = Guide.TEXT
 guide.set_min_size(Vector2i(780,510))
 guide.get_label().add_theme_font_override("font",FONT)
 guide.get_label().add_theme_font_size_override("font_size",18)
 add_child(guide)
 result_window = AcceptDialog.new()
 result_window.set_min_size(Vector2i(400,190))
 result_window.get_label().add_theme_font_override("font",FONT)
 result_window.get_label().add_theme_font_size_override("font_size",21)
 add_child(result_window)
 refresh()

func button(parent: Control, caption: String, action: Callable) -> Button:
 var b := Button.new()
 b.text = caption
 b.custom_minimum_size.y = 34
 b.pressed.connect(action)
 parent.add_child(b)
 return b

func refresh() -> void:
 if not is_instance_valid(info): return
 var line := "已接管 · "+str(controlled.get("kind_name","")) if not controlled.is_empty() else ("战斗中" if fighting else "部署中")
 info.text = "创造模式 · 地面视角\n%s  /  %d / %d 单位\n能源 %d / %d" % [line,units.size(),MAX_UNITS,energy[0],energy[1]]
 if elapsed_charge>=0:
  var left := int(ceilf(maxf(0,CHARGE_SECONDS-elapsed_charge)))
  charge_button.text = "充能倒计时 · %02d:%02d" % [left/60,left%60]
 else:
  charge_button.text = "充能清场演习 · 60 分钟"
 charge_button.disabled = elapsed_charge>=0 or not outcome.is_empty()
 status.text = log_text
 result_label.text = outcome

func clear_field() -> void:
 result_window.hide()
 leave_control()
 for unit in units:
  if is_instance_valid(unit.node): unit.node.queue_free()
 units.clear()
 bosses.clear()
 for effect in effects:
  if is_instance_valid(effect.node): effect.node.queue_free()
 effects.clear()
 selected = {}
 deploying = false
 pending = 0
 placement = {}
 fighting = false
 round_started = false
 elapsed_charge = -1
 outcome = ""
 energy = [100,100]
 forge = [0,0]
 scorched = false
 terrain()
 log_text = "场地已清空，可以重新部署。"
 refresh()

func toggle_battle() -> void:
 if not outcome.is_empty():
  log_text = "本局已结束。请清空场地再开一局。"
  refresh()
  return
 deploying = false
 if not round_started:
  summon_bosses()
  round_started = true
  boss_summon = 4
 fighting = not fighting
 refresh()

func spawn_raid() -> void:
 if not outcome.is_empty():
  return
 var count := mini(rng.randi_range(3,7),MAX_UNITS-2-units.size())
 for i in range(maxi(0,count)):
  var point := Vector3(rng.randf_range(-32,32),0,rng.randf_range(-43,-20))
  spawn_unit(point,1,rng.randi_range(0,2),1)
 log_text = "敌方来袭 · %d 名随机单位" % maxi(0,count)
 if not fighting:
  toggle_battle()
 refresh()

func summon_bosses() -> void:
 if not bosses.is_empty():
  return
 # Reserve two places for the commanders even on densely populated maps.
 for team in range(2):
  var commander := spawn_unit(Vector3(0,0,26 if team==0 else -24),team,3,3)
  commander.boss = true
  commander.hp = 10000.0
  commander.max_hp = 10000.0
  commander.kind_name = "机甲头目"
  commander.node.scale = Vector3.ONE*1.35
  var sign3d := F.text3d(commander.node,"我方头目" if team==0 else "敌方头目",Vector3(0,7.0,0),48,Color("c4f3f5"))
  sign3d.font = FONT
  sign3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
  bosses.append(commander)

func toggle_control() -> void:
 if not controlled.is_empty():
  leave_control()
 elif selected.has("node") and is_instance_valid(selected.node) and selected.hp>0:
  controlled = selected
  # Hide the controlled model from its own eye position.
  controlled.node.hide()
  deploying = false
  log_text = "WASD 移动，左键攻击，E 退出接管。"
 else:
  log_text = "先点击要控制的单位。"
 refresh()

func leave_control() -> void:
 if controlled.has("node") and is_instance_valid(controlled.node):
  controlled.node.show()
 controlled = {}

func aim_pick(origin: Vector3, direction: Vector3, enemy_of: int = -1) -> Dictionary:
 var range_limit := 75.0
 var chosen := {}
 for unit in units:
  if unit==controlled or unit.hp<=0 or unit.side==enemy_of:
   continue
  var height := (4.2 if unit.boss else 3.1) if unit.kind==3 else .85
  var delta: Vector3 = unit.node.position+Vector3.UP*height-origin
  var depth := delta.dot(direction)
  if depth<0 or depth>range_limit or (delta-direction*depth).length()>(2.2 if unit.kind==3 else 1.1):
   continue
  chosen = unit
  range_limit = depth
 return chosen

func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode in [KEY_F,KEY_O]:
   rules()
  elif event.physical_keycode==KEY_E:
   toggle_control()
  elif event.physical_keycode==KEY_Q:
   open_store()
 if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
  camera.rotation.y -= event.relative.x*.003
  camera.rotation.x = clampf(camera.rotation.x-event.relative.y*.003,-1.2,1.05)
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var origin := camera.project_ray_origin(event.position)
  var direction := camera.project_ray_normal(event.position)
  if not controlled.is_empty():
   var target := aim_pick(origin,direction,controlled.side)
   if fighting and controlled.cooldown<=0 and not target.is_empty():
    controlled.cooldown = .55
    strike(controlled,target,controlled.node.position.distance_to(target.node.position))
   return
  if not deploying:
   selected = aim_pick(origin,direction)
   if not selected.is_empty(): log_text = "已选中 %s · E 接管" % selected.kind_name
   refresh()
   return
  if not outcome.is_empty() or direction.y>=-.005:
   return
  var point := origin-direction*(origin.y/direction.y)
  if absf(point.x)>48 or absf(point.z)>48:
   return
  var count := mini(int(number.value),(MAX_UNITS if round_started else MAX_UNITS-2)-units.size())
  for i in range(maxi(0,count)):
   var offset := Vector3((i%5-2)*1.4,0,(i/5)*1.45) if count>1 else Vector3.ZERO
   spawn_unit(clamp_point(point+offset),side_menu.selected,kind_menu.selected,3 if side_menu.selected==0 else 1)
  deploying = false
  log_text = "已部署 %d 名。点单位选中，或继续部署。" % maxi(0,count)
  refresh()

func clamp_point(point: Vector3) -> Vector3:
 return Vector3(clampf(point.x,-48,48),0,clampf(point.z,-48,48))

func move_observer(dt: float) -> void:
 var focus := get_viewport().gui_get_focus_owner()
 if focus is LineEdit:
  return
 var movement := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
 var delta := Basis(Vector3.UP,camera.rotation.y)*Vector3(movement.x,0,movement.y)*dt*6.0
 if not controlled.is_empty():
  if controlled.kind!=4:
   controlled.node.position = clamp_point(controlled.node.position+delta)
  camera.position = controlled.node.position+Vector3.UP*(5.2 if controlled.get("boss",false) else (3.4 if controlled.kind==3 else 1.65))
 else:
  camera.position = clamp_point(camera.position+delta)+Vector3.UP*1.65

func start_charge() -> void:
 if elapsed_charge<0 and outcome.is_empty():
  elapsed_charge = 0
  log_text = "模拟清场开始充能。可以慢进或快进。"
  refresh()

func finish_draw() -> void:
 clear_field()
 scorched = true
 terrain()
 announce_result("平局","清场演习完成。单位、设施和树木已清空。")

func announce_result(value: String, reason: String) -> void:
 outcome = value
 fighting = false
 elapsed_charge = -1
 log_text = reason
 result_window.title = value
 result_window.dialog_text = value+"\n"+reason+"\n点击「清空场地」可再开一局。"
 if DisplayServer.get_name()!="headless":
  result_window.popup_centered()
 refresh()

func spawn_unit(point: Vector3, team: int, role: int, color_index: int) -> Dictionary:
 var root=Node3D.new()
 add_child(root)
 root.position=point
 var finish=F.mat(COLORS[color_index])
 var dark=F.mat(Color("1c2d39"))
 var mech=role==3
 var height=6.0 if mech else 1.7
 if role==4:
  F.cylinder(root,Vector3(0,.3,0),1.0,.6,dark)
  F.box(root,Vector3(0,1.3,0),Vector3(1.4,1.0,1.7),finish)
  F.box(root,Vector3(0,1.4,-1),Vector3(.25,.25,2),dark)
 else:
  var body=F.sphere(root,Vector3(0,height*.58,0),height*.22,finish)
  body.scale.z=.60
  F.sphere(root,Vector3(0,height*.9,0),height*.13,finish)
  for sign_value in [-1,1]:
   F.box(root,Vector3(sign_value*height*.12,height*.21,0),Vector3(height*.15,height*.4,height*.19),dark)
   F.sphere(root,Vector3(sign_value*height*.26,height*.63,0),height*.11,finish)
  if mech:
   F.box(root,Vector3(height*.33,height*.5,-.7),Vector3(.18,.14,3.8),F.mat(Color("8be6d8"),.7))
   F.cylinder(root,Vector3(-1.8,height*.5,-.25),.34,1.5,dark)
  else:
   var weapon=Gear.make_weapon(root,[0,5,4][mini(role,2)],0)
   weapon.position=Vector3(.45,1.1,-.4)
 F.cylinder(root,Vector3(0,.04,0),1.25 if mech else .55,.035,F.mat(Color("69d6d3") if team==0 else Color("ee8765"),.5))
 var health := (40.0 if role==2 else 100.0)+float(forge[team]*10)
 var data={"node":root,"side":team,"kind":role,"paint":color_index,"hp":health,"max_hp":health,"armor":100.0+forge[team]*40,"level":1,"cooldown":rng.randf(),"weapon":[0,5,4,0,0][role],"boss":false,"kind_name":KINDS[role]}
 units.append(data)
 return data

func _process(dt: float) -> void:
 move_observer(dt)
 if elapsed_charge>=0:
  elapsed_charge += dt*SPEEDS[speed_index]
  if elapsed_charge>=CHARGE_SECONDS:
   finish_draw()
   return
 accumulator+=dt
 if accumulator<.1:
  return
 var step := accumulator*minf(4.0,SPEEDS[speed_index])
 accumulator = 0
 for effect in effects.duplicate():
  effect.life-=step
  if effect.life<=0:
   effect.node.queue_free()
   effects.erase(effect)
 if fighting and (not is_instance_valid(store) or not store.visible):
  step_combat(step)
 refresh()

func step_combat(step: float) -> void:
 if round_started and bosses.size()==2:
  boss_summon -= step
  if boss_summon<=0:
   boss_summon = 8
   for boss in bosses:
    if boss.hp>0 and units.size()<MAX_UNITS:
     var point: Vector3 = boss.node.position+Vector3(2,0,0)
     spawn_unit(clamp_point(point),boss.side,3,boss.paint)
 for unit in units:
  if unit.hp<=0:
   continue
  unit.cooldown-=step
  if unit==controlled:
   continue
  var target := {}
  var closest := INF
  for other in units:
   if other.side==unit.side or other.hp<=0:
    continue
   var distance: float = unit.node.position.distance_to(other.node.position)
   if distance<closest:
    closest = distance
    target = other
  if target.is_empty():
   continue
  var reach := 18.0 if unit.kind==3 else 30.0
  if closest>reach and unit.kind!=4:
   var motion: Vector3 = (target.node.position-unit.node.position).normalized()*step*(2.5 if unit.kind==3 else 4.0)
   unit.node.position = clamp_point(unit.node.position+motion)
  elif unit.cooldown<=0:
   unit.cooldown = .7 if unit.kind in [3,4] else .48
   strike(unit,target,closest)
 if round_started and bosses.size()==2 and (bosses[0].hp<=0 or bosses[1].hp<=0):
  if bosses[0].hp<=0 and bosses[1].hp<=0:
   announce_result("平局","双方机甲头目同时停机。")
  elif bosses[0].hp<=0:
   announce_result("失败","我方机甲头目停机。")
  else:
   announce_result("胜利","敌方机甲头目停机。")
 for unit in units.duplicate():
  if unit.hp<=0:
   if controlled==unit: leave_control()
   if selected==unit: selected = {}
   energy[1-unit.side]+=5
   unit.node.queue_free()
   units.erase(unit)

func strike(attacker: Dictionary, target: Dictionary, distance: float) -> void:
 var start: Vector3=attacker.node.position+Vector3.UP*(3.2 if attacker.kind==3 else 1.2)
 var end: Vector3=target.node.position+Vector3.UP
 var flame=attacker.kind==3 and distance>4
 var material=F.mat(Color("ff944c") if flame else Color("8de8ed"),1.0)
 var beam=F.box(self,(start+end)*.5,Vector3(.34 if flame else .06,.20 if flame else .06,start.distance_to(end)),material)
 if start.distance_to(end)>.01 and absf((end-start).normalized().dot(Vector3.UP))<.99: beam.look_at(end)
 effects.append({"node":beam,"life":.2})
 var base: float = Gear.damage(attacker.weapon,0,distance) if attacker.kind<3 else (130.0 if attacker.kind==3 else 250.0)
 var power=base*attacker.level
 var absorbed=minf(target.armor,power)
 target.armor-=absorbed
 target.hp-=power-absorbed

func upgrade_selected() -> void:
 if not selected.has("node") or not is_instance_valid(selected.node): log_text="先点击一个单位"; refresh(); return
 var team: int=selected.side
 if energy[team]<10: return
 energy[team]-=10
 selected.level+=1
 selected.max_hp+=50
 selected.hp+=50
 selected.armor+=30
 refresh()

func train_team() -> void:
 var team=side_menu.selected
 if energy[team]<10: return
 energy[team]-=10
 for unit in units:
  if unit.side==team: unit.level+=1
 log_text="训练完成，本方单位伤害等级提升"
 refresh()

func forge_team() -> void:
 var team=side_menu.selected
 if energy[team]<20: return
 energy[team]-=20
 forge[team]+=1
 for unit in units:
  if unit.side==team: unit.armor+=40
 log_text="护甲已熔炼强化"
 refresh()

func random_weapon() -> void:
 if not selected.has("node") or selected.kind>2: return
 selected.weapon=rng.randi_range(0,Gear.MODEL_NAMES.size()-1)
 log_text="获得武器："+Gear.MODEL_NAMES[selected.weapon]
 var old=selected.node.get_node_or_null("DrawnWeapon")
 if old!=null: old.queue_free()
 var weapon=Gear.make_weapon(selected.node,selected.weapon,0)
 weapon.name="DrawnWeapon"
 weapon.position=Vector3(-.4,1,-.4)
 refresh()

func open_store() -> void:
 if is_instance_valid(store):
  if store.visible:
   return
  store.queue_free()
 store = AcceptDialog.new()
 store.title = "创造模式军需超市"
 store.ok_button_text = "返回战场"
 store.get_label().add_theme_font_override("font",FONT)
 store.get_label().add_theme_font_size_override("font_size",20)
 var team := side_menu.selected
 store.dialog_text = "当前队伍有 %d 能源。维修补给可恢复己方仍在场单位的护甲。" % energy[team]
 var buy := store.add_button("护甲维修 · 25 能源",true,"repair")
 buy.add_theme_font_override("font",FONT)
 store.custom_action.connect(func(_action):
  if energy[team]<25:
   store.dialog_text = "能源不足。"
   return
  energy[team] -= 25
  for unit in units:
   if unit.side==team and unit.hp>0:
    unit.armor = maxf(unit.armor,100.0+forge[team]*40.0)
  store.dialog_text = "维修完毕，剩余 %d 能源。" % energy[team]
  refresh())
 add_child(store)
 store.popup_centered(Vector2i(560,175))

func rules() -> void:
 guide.popup_centered()

func file_path() -> String:
 return "user://creator_"+save_name.text.validate_filename().left(40)+".json"

func save_world() -> void:
 var records=[]
 for unit in units:
  records.append({"boss":unit.boss,"x":unit.node.position.x,"z":unit.node.position.z,"side":unit.side,"kind":unit.kind,"paint":unit.paint,"hp":unit.hp,"max_hp":unit.max_hp,"armor":unit.armor,"level":unit.level,"weapon":unit.weapon})
 var data={"version":1,"units":records,"energy":energy,"forge":forge,"stage":stage}
 var file=FileAccess.open(file_path()+".tmp",FileAccess.WRITE)
 if file==null: log_text="保存失败"; refresh(); return
 file.store_string(JSON.stringify(data))
 file.close()
 var ok=DirAccess.rename_absolute(ProjectSettings.globalize_path(file_path()+".tmp"),ProjectSettings.globalize_path(file_path()))==OK
 log_text="存档已保存" if ok else "保存失败"
 refresh()

func load_world() -> void:
 if not FileAccess.file_exists(file_path()): log_text="未找到存档"; refresh(); return
 var data=JSON.parse_string(FileAccess.get_file_as_string(file_path()))
 if not data is Dictionary or not data.get("units") is Array: return
 if data.units.size()>120: return
 for record in data.units:
  if not record is Dictionary or not record.has_all(["x","z","side","kind","paint","hp","max_hp","armor","level","weapon"]): return
 clear_field()
 stage=maxi(0,int(data.get("stage",0)))
 energy=[100,100]
 forge=[0,0]
 if data.get("energy") is Array and data.energy.size()==2: energy=data.energy
 if data.get("forge") is Array and data.forge.size()==2: forge=data.forge
 terrain()
 for record in data.units:
  var unit=spawn_unit(Vector3(clampf(record.x,-48,48),0,clampf(record.z,-48,48)),clampi(record.side,0,1),clampi(record.kind,0,4),clampi(record.paint,0,3))
  for key in ["hp","max_hp","armor","level","weapon"]: unit[key]=record[key]
  if record.get("boss",false) and bosses.filter(func(boss): return boss.side==unit.side).is_empty():
   unit.boss = true
   unit.kind_name = "机甲头目"
   unit.node.scale = Vector3.ONE*1.35
   if unit.side==0: bosses.push_front(unit)
   else: bosses.append(unit)
 if bosses.size()==1:
  bosses[0].boss=false
  bosses.clear()
 log_text="存档已读取"
 refresh()

func verify() -> void:
 rng.seed = 19
 var passed := true
 var soldier := spawn_unit(Vector3(0,0,0),0,0,3)
 var rookie := spawn_unit(Vector3(0,0,-3),1,2,0)
 passed = passed and soldier.hp==100 and rookie.hp==40
 selected = soldier
 toggle_control()
 passed = passed and controlled==soldier and not soldier.node.visible
 toggle_control()
 passed = passed and controlled.is_empty() and soldier.node.visible
 upgrade_selected()
 forge_team()
 passed = passed and soldier.level==2 and forge[0]==1
 var turret := spawn_unit(Vector3(2,0,0),0,4,3)
 rookie.armor = 0
 rookie.hp = 500
 strike(turret,rookie,3)
 passed = passed and rookie.hp==250
 save_name.text = "自动检查-%d" % Time.get_ticks_usec()
 save_world()
 var count := units.size()
 load_world()
 passed = passed and units.size()==count and units[0].level==2
 DirAccess.remove_absolute(file_path())
 toggle_battle()
 passed = passed and bosses.size()==2 and bosses[0].hp==10000 and bosses[1].hp==10000
 boss_summon = 0
 for unit in units: unit.cooldown = 10
 var before := units.size()
 step_combat(.1)
 passed = passed and units.size()==before+2
 bosses[1].hp = 0
 step_combat(.1)
 passed = passed and outcome=="胜利" and not fighting
 clear_field()
 toggle_battle()
 bosses[0].hp = 0
 step_combat(.1)
 passed = passed and outcome=="失败" and not fighting
 clear_field()
 toggle_battle()
 start_charge()
 speed_index = 3
 # Resolve the clock without making an automated test wait a full game hour.
 _process(35.9)
 passed = passed and elapsed_charge<CHARGE_SECONDS and outcome.is_empty()
 _process(.2)
 passed = passed and outcome=="平局" and units.is_empty() and scorched and not fighting
 await get_tree().process_frame
 await get_tree().process_frame
 passed = passed and world.get_child_count()==1
 print("CREATOR CHECKS PASSED" if passed else "CREATOR CHECKS FAILED")
 get_tree().quit(0 if passed else 1)
