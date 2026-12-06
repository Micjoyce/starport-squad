extends Node3D

const Armory = preload("res://scripts/honor_armory.gd")
const F = preload("res://scripts/factory.gd")
const Record = preload("res://scripts/honor_record.gd")
const Radio = preload("res://scripts/honor_radio.gd")
const Paint = preload("res://scripts/honor_paint.gd")
const FONT = preload("res://assets/NotoSansSC.ttf")
const SKIN_COLORS := {"星港白":"d8e3e9","极光蓝":"3c9ab0","森野绿":"67b976","荣耀金":"c0a344","余烬红":"d55c57","星云紫":"9d6ed8"}
const START := Vector3(0,.15,42)
const MAP_SIZE := 100.0
const ARCS := 28

var record := Record.new()
var radio := Radio.new()
var rng := RandomNumberGenerator.new()
var map: Node3D
var player: CharacterBody3D
var camera: Camera3D
var glove: MeshInstance3D
var emblem: MeshInstance3D
var sound: AudioStreamPlayer
var enemies: Array[Dictionary] = []
var allies: Array[Dictionary] = []
var doors: Array[MeshInstance3D] = []
var mines: Array[Dictionary] = []
var nameplates: Array[Node3D] = []
var built := false
var active := false
var result := false
var reward_claimed := false
var map_kind := 0
var chunk := Vector2i.ZERO
var hp := 100.0
var guard := 35.0
var stamina := 1.0
var sprint := false
var ammo := 20
var score := 0
var credits := 250
var plates := 0
var scans := 0
var grenades := 2
var suit := false
var order := "follow"
var heal_wait := 0.0
var cooldown := 0.0
var ai_timer := 0.0
var step_timer := 0.0
var grenade_left := -1.0
var arc: MeshInstance3D
var arc_surface: ImmediateMesh
var controls: Control
var modal: PanelContainer
var contents: VBoxContainer
var summary: Label
var message: Label
var comms: Label
var stamina_bar: ProgressBar
var run_button: Button
var grab_mouse := false
var hint: Label
var paint_parts := {}
var paint_name := ""
var paint_index := 0
var outfit: Array[MeshInstance3D] = []
var loot: Array[Dictionary] = []
var animals: Array[Node3D] = []
var practice_targets: Array[Node3D] = []
var shield_max := 50.0
var armor_family := -1
var armor_step := -1
var armor_menu := 0
var enemy_radio := 0.0
var bonus_run := false
var joined_scout := false
var flight_craft: Node3D
var flying := false
var handheld: Node3D

func _ready() -> void:
 if "--honor-check" in OS.get_cmdline_user_args():
  record.path = "user://honor-check-%d.cfg" % Time.get_ticks_usec()
 record.read()
 rng.randomize()
 build_player()
 build_ui()
 show_map_choice()
 if "--honor-check" in OS.get_cmdline_user_args():
  call_deferred("verify")

func _exit_tree() -> void:
 if not radio.voice_ids.is_empty():
  DisplayServer.tts_stop()

func build_player() -> void:
 var env := WorldEnvironment.new()
 var atmosphere := Environment.new()
 atmosphere.background_mode = Environment.BG_COLOR
 atmosphere.background_color = Color("243e53")
 atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 atmosphere.ambient_light_color = Color("becfe4")
 atmosphere.ambient_light_energy = .85
 atmosphere.fog_enabled = true
 atmosphere.fog_light_color = Color("617789")
 atmosphere.fog_density = .008
 env.environment = atmosphere
 add_child(env)
 var light := DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-48,-29,0)
 light.light_energy = 1.23
 light.shadow_enabled = true
 add_child(light)
 player = CharacterBody3D.new()
 player.collision_layer = 2
 player.collision_mask = 1
 add_child(player)
 var shape := CollisionShape3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.radius = .32
 capsule.height = 1.64
 shape.shape = capsule
 shape.position.y = .82
 player.add_child(shape)
 camera = Camera3D.new()
 camera.position.y = 1.53
 camera.fov = 76
 player.add_child(camera)
 camera.make_current()
 var rifle := Node3D.new()
 handheld = rifle
 camera.add_child(rifle)
 rifle.position = Vector3(.33,-.30,-.63)
 F.box(rifle,Vector3.ZERO,Vector3(.2,.16,.58),F.mat(Color("253443")))
 F.box(rifle,Vector3(0,.04,-.34),Vector3(.10,.10,.22),F.mat(Color("75dcca"),.45))
 glove = F.box(rifle,Vector3(.1,-.13,.16),Vector3(.16,.15,.31),F.mat(Color.WHITE))
 emblem = F.box(rifle,Vector3(.03,-.046,.17),Vector3(.105,.015,.105),F.mat(Color.WHITE))
 outfit.append(F.box(player,Vector3(0,.98,.17),Vector3(.46,.37,.15),F.mat(Color.WHITE)))
 for side in [-1,1]:
  outfit.append(F.box(player,Vector3(side*.135,.49,-.09),Vector3(.22,.55,.22),F.mat(Color.WHITE)))
  outfit.append(F.box(player,Vector3(side*.135,.12,-.21),Vector3(.24,.19,.36),F.mat(Color.WHITE)))
 apply_skin()
 arc = MeshInstance3D.new()
 arc_surface = ImmediateMesh.new()
 arc.mesh = arc_surface
 add_child(arc)
 arc.hide()
 sound = AudioStreamPlayer.new()
 sound.bus = "SFX"
 add_child(sound)

func build_ui() -> void:
 var layer := CanvasLayer.new()
 add_child(layer)
 controls = Control.new()
 layer.add_child(controls)
 controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var theme := Theme.new()
 var shared_font := FontVariation.new()
 shared_font.base_font = FONT
 shared_font.variation_opentype = {2003265652:550.0}
 theme.default_font = shared_font
 theme.default_font_size = 20
 controls.theme = theme

 make_button(controls,"退出荣誉区",Vector2(30,18),Vector2(168,48),func(): get_tree().change_scene_to_file("res://main.tscn"))
 summary = make_label(controls,Vector2(30,84),23)
 comms = make_label(controls,Vector2(980,88),20)
 comms.custom_minimum_size.x = 415
 comms.size.x = 415
 comms.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 comms.modulate = Color("b1efec")
 hint = make_label(controls,Vector2(32,721),17)
 hint.text = "WASD 移动 · Shift 冲刺 · T 脉冲弹 · E 踹门 · G 侦测 · Tab 切换鼠标"
 hint.modulate = Color("b1efec")
 message = make_label(controls,Vector2(32,760),20)
 var radar := preload("res://scripts/honor_radar.gd").new()
 radar.sector = self
 radar.position = Vector2(1248,224)
 controls.add_child(radar)
 var aim := make_label(controls,Vector2(714,433),25)
 aim.text = "·"
 make_button(controls,"涂装工坊",Vector2(32,814),Vector2(155,52),show_wardrobe)
 make_button(controls,"超市 Q",Vector2(198,814),Vector2(133,52),show_shop)
 make_button(controls,"电台 Enter",Vector2(342,814),Vector2(164,52),show_chat)
 run_button = make_button(controls,"≫ 冲刺",Vector2(1233,814),Vector2(170,48),toggle_sprint)
 stamina_bar = ProgressBar.new()
 controls.add_child(stamina_bar)
 stamina_bar.position = Vector2(990,875)
 stamina_bar.size = Vector2(412,12)
 stamina_bar.max_value = 1.0
 stamina_bar.show_percentage = false
 var track := StyleBoxFlat.new()
 track.bg_color = Color("253447")
 track.border_color = Color.WHITE
 track.set_border_width_all(1)
 stamina_bar.add_theme_stylebox_override("background",track)
 stamina_bar.add_theme_stylebox_override("fill",stamina_fill(Color.WHITE))

 modal = PanelContainer.new()
 controls.add_child(modal)
 modal.position = Vector2(426,155)
 modal.custom_minimum_size.x = 590
 var plate := StyleBoxFlat.new()
 plate.bg_color = Color("132331fa")
 plate.border_color = Color("547282")
 plate.set_border_width_all(1)
 plate.content_margin_left = 26
 plate.content_margin_right = 26
 plate.content_margin_top = 19
 plate.content_margin_bottom = 21
 modal.add_theme_stylebox_override("panel",plate)
 contents = VBoxContainer.new()
 modal.add_child(contents)
 contents.add_theme_constant_override("separation",9)

func make_label(parent: Control, position: Vector2, font_size: int) -> Label:
 var item := Label.new()
 parent.add_child(item)
 item.position = position
 item.add_theme_font_size_override("font_size",font_size)
 item.add_theme_color_override("font_shadow_color",Color("101521"))
 item.add_theme_constant_override("shadow_offset_x",2)
 item.add_theme_constant_override("shadow_offset_y",2)
 item.mouse_filter = Control.MOUSE_FILTER_IGNORE
 return item

func make_button(parent: Control, title: String, position: Vector2, bounds: Vector2, action: Callable) -> Button:
 var button := Button.new()
 parent.add_child(button)
 button.position = position
 button.size = bounds
 button.custom_minimum_size = bounds
 button.text = title
 button.pressed.connect(action)
 return button

func menu(title: String) -> void:
 for child in contents.get_children():
  contents.remove_child(child)
  child.queue_free()
 modal.size = Vector2(590,0)
 modal.show()
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 modal_text(title,30,Color("9de5e9"))

func modal_text(text: String, font_size: int = 20, tint: Color = Color.WHITE) -> void:
 var label := Label.new()
 contents.add_child(label)
 label.text = text
 label.add_theme_font_size_override("font_size",font_size)
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.modulate = tint

func row(title: String, action: Callable) -> Button:
 return make_button(contents,title,Vector2.ZERO,Vector2(0,42),action)

func close_menu() -> void:
 modal.hide()
 if active and not result:
  grab_mouse = true
  Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_map_choice() -> void:
 menu("荣誉模式 · 地图选择")
 modal_text("单人小队演练  /  100 × 100 米\n结识三名新队友。用电台输入指令，指挥他们协同作战。")
 row("地图一 · 辐射区域",func(): start_mission(1))
 row("地图二 · 中心城区",func(): start_mission(0))
 row("奖励演练 · 三倍结算积分",func(): start_mission(0,true))
 row("养殖与标靶练习区",func(): start_mission(2))
 row("本地排行榜",show_scores)
 row("返回星港",func(): get_tree().change_scene_to_file("res://main.tscn"))

func start_mission(kind: int, reward_run: bool = false) -> void:
 map_kind = kind
 bonus_run = reward_run
 joined_scout = false
 armor_family = -1
 armor_step = -1
 shield_max = 50.0
 chunk = Vector2i.ZERO
 hp = 100
 guard = 35
 stamina = 1
 score = 0
 credits = 250
 ammo = 20
 plates = 0
 scans = 0
 grenades = 2
 suit = false
 result = false
 flying = false
 handheld.show()
 reward_claimed = false
 order = "advance"
 active = build_sector()
 apply_skin()
 if active:
  close_menu()
  radio_line(1,"练习区没有敌人。按 B 选择要养的动物。" if map_kind==2 else "小队战术已就位。我们会和你一起向前推进。")
 refresh()

func build_sector() -> bool:
 if is_instance_valid(map):
  remove_child(map)
  map.queue_free()
 map = Node3D.new()
 add_child(map)
 enemies.clear()
 allies.clear()
 doors.clear()
 mines.clear()
 nameplates.clear()
 loot.clear()
 flight_craft = null
 animals.clear()
 practice_targets.clear()
 var surface := ShaderMaterial.new()
 surface.shader = preload("res://scripts/deck.gdshader")
 F.box(map,Vector3(0,-.4,0),Vector3(MAP_SIZE,.8,MAP_SIZE),surface,true)
 if map_kind==2:
  build_practice()
  player.position = START
  player.velocity = Vector3.ZERO
  player.rotation.y = 0
  camera.rotation.x = 0
  built = true
  return true
 var frame := F.mat(Color("3c5567"))
 var glass := F.mat(Color("74cdd8"),.55)
 building(Vector3.ZERO,19.0,frame,glass)
 var sign3d := F.text3d(map,"巨星公司  /  HONOR HQ",Vector3(0,6.35,9.2),50,Color("bafff5"))
 sign3d.font = FONT
 for row_index in range(3):
  for sign_x in [-1,1]:
   var seed_pos := Vector3(sign_x*rng.randf_range(22,34),0,-28+row_index*26+rng.randf_range(-3,3))
   building(seed_pos,rng.randf_range(5,10),frame,glass)
 for i in range(3):
  var side := -1 if i%2==0 else 1
  var place := Vector3(side*rng.randf_range(14,20),0,26-i*25+rng.randf_range(-4,4))
  var tower := F.cylinder(map,place+Vector3.UP*2.45,.75,4.9,frame,10)
  F.cylinder(tower,Vector3.UP*2.5,1.05,.24,F.mat(Color("ff9e59"),.55),10)
 var rare := F.mat(Color("879735") if map_kind==1 else Color("60818a"),.5)
 for dz in [-49.8,49.8]:
  F.box(map,Vector3(0,.04,dz),Vector3(99,.08,.22),rare)
 for dx in [-49.8,49.8]:
  F.box(map,Vector3(dx,.04,0),Vector3(.22,.08,99),rare)
 var count := mini(13,7+absi(chunk.x)+absi(chunk.y))
 var placed := 0
 var attempts := 0
 while placed<count and attempts<count*12:
  attempts += 1
  var p := Vector3(rng.randf_range(-15,15),0,rng.randf_range(-39,-11))
  if enemies.any(func(unit): return unit.node.position.distance_squared_to(p)<5.0):
   continue
  add_actor(p,false,placed)
  placed += 1
 if placed<count:
  menu("区域生成失败")
  modal_text("请退出，再重新选择地图。")
  row("退出",func(): get_tree().change_scene_to_file("res://main.tscn"))
  return false
 for i in range(4 if joined_scout else 3):
  add_actor(Vector3((i-1)*3.2,0,35.5+rng.randf_range(-1,1)),true,i)
 for i in range(5):
  var at := Vector3(rng.randf_range(-13,13),.07,-23+float(i)*11)
  var marker := F.cylinder(map,at,.32,.12,F.mat(Color.DEEP_SKY_BLUE,1.2),12)
  marker.hide()
  mines.append({"point":at,"marker":marker,"used":false})
 player.position = START
 player.velocity = Vector3.ZERO
 camera.rotation.x = 0
 player.rotation.y = 0
 built = true
 return true

func building(p: Vector3, height: float, frame: Material, glass: Material) -> void:
 var width := 17.0 if p==Vector3.ZERO else 10.0
 F.box(map,p+Vector3(0,height-.14,0),Vector3(width,.28,width),frame,true)
 F.box(map,p+Vector3(0,height*.5,-width*.5),Vector3(width,height,.36),frame,true)
 for side in [-1,1]:
  F.box(map,p+Vector3(side*width*.5,height*.5,0),Vector3(.36,height,width),frame,true)
  F.box(map,p+Vector3(side*(width*.25+.75),height*.5,width*.5),Vector3(width*.5-1.5,height,.36),frame,true)
 F.box(map,p+Vector3(0,height*.5+1.3,width*.5),Vector3(3,height-2.6,.36),frame,true)
 var door := F.box(map,p+Vector3(0,1.3,width*.5),Vector3(3,2.6,.46),F.mat(Color("743f35")),true)
 doors.append(door)
 F.box(map,p+Vector3(0,2.72,width*.5+.2),Vector3(2,.09,.1),glass)
 for y in range(4,int(height),3):
  for side in [-1,1]:
   F.box(map,p+Vector3(side*width*.23,y,width*.5+.2),Vector3(width*.32,.16,.12),glass)

func add_actor(p: Vector3, friendly: bool, index: int) -> void:
 var body := CharacterBody3D.new()
 map.add_child(body)
 body.position = p
 body.collision_layer = 8 if friendly else 4
 body.collision_mask = 1
 var collider := CollisionShape3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.radius = .4
 capsule.height = 1.72
 collider.shape = capsule
 collider.position.y = .86
 body.add_child(collider)
 var dark := F.mat(Color("283745"))
 var paint := F.mat(Color("89a85d") if map_kind==1 else (Color("59b8bf") if friendly else Color("9f7763")))
 F.box(body,Vector3(0,.99,0),Vector3(.66,.67,.43),paint)
 F.box(body,Vector3(0,1.5,0),Vector3(.48,.29,.38),dark)
 F.box(body,Vector3(0,1.51,.2),Vector3(.33,.085,.04),F.mat(Color("83fbe3") if friendly else Color("ff9867"),.75))
 for side in [-1,1]:
  F.box(body,Vector3(side*.2,.40,0),Vector3(.26,.68,.31),dark)
  F.box(body,Vector3(side*.48,.96,0),Vector3(.22,.5,.27),paint)
 var tag := F.text3d(body,("新队友 · 白旗" if index==3 else Radio.NAMES[index]) if friendly else "巡逻警卫",Vector3(0,1.98,0),29,Color("b5f3e6") if friendly else Color("e6bea1"))
 tag.font = FONT
 tag.pixel_size = .0055
 tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 var foot := AudioStreamPlayer3D.new()
 foot.stream = preload("res://assets/step.wav")
 foot.bus = "SFX"
 foot.max_distance = 15.0
 foot.unit_size = 3.0
 foot.volume_db = -13.0
 body.add_child(foot)
 var hitpoints := 100.0 if friendly else 55.0+mini(20,count_chunks()*5)
 var unit := {"foot":foot,"node":body,"surrendered":false,"spoke":false,"hp":hitpoints,"max_hp":hitpoints,"ready":rng.randf_range(.5,1.4),"index":index,"stride":0.0}
 if friendly: allies.append(unit)
 else: enemies.append(unit)

func count_chunks() -> int:
 return absi(chunk.x)+absi(chunk.y)

func stamina_fill(tint: Color) -> StyleBoxFlat:
 var fill := StyleBoxFlat.new()
 fill.bg_color = tint
 return fill

func toggle_sprint() -> void:
 if not active or result: return
 sprint = not sprint and stamina>.08
 run_button.text = "≫ 冲刺中" if sprint else "≫ 冲刺"

func tick_stamina(dt: float, moving: bool) -> void:
 var previous := stamina
 if sprint and moving:
  stamina = maxf(0,stamina-dt*.20)
  if stamina<=0:
   sprint = false
   run_button.text = "≫ 冲刺"
 else:
  stamina = minf(1,stamina+dt*.115)
 if (previous>.28)!=(stamina>.28):
  stamina_bar.add_theme_stylebox_override("fill",stamina_fill(Color.WHITE if stamina>.28 else Color("ff5f5f")))
 stamina_bar.value = stamina

func refresh() -> void:
 summary.text = "%s  ·  区域 %d,%d\n战斗积分 %d   补给币 %d   名牌 %d\n生命 %d   护盾 %d   弹量 %d   脉冲弹 %d\n小队 %d / 5" % [
  ["中心城区","辐射区域","养殖练习区"][map_kind],chunk.x,chunk.y,score,credits,plates,ceili(hp),ceili(guard),ammo,grenades,allies.size()+1]

func radio_line(who: int, value: String) -> void:
 comms.text = Radio.NAMES[who]+"\n"+value
 radio.speak(who,value)

func show_chat() -> void:
 if not active or result: return
 menu("小队电台")
 modal_text("试着说：跟着我、守住这里、一起进攻、我需要治疗。")
 if radio.voice_ids.is_empty():
  modal_text("当前系统没有可用的中文朗读语音，回答会显示为字幕。",17,Color("ffce9f"))
 var input := LineEdit.new()
 input.placeholder_text = "输入小队指令"
 input.max_length = 100
 contents.add_child(input)
 input.text_submitted.connect(func(value): send_radio(value); close_menu())
 row("发送",func(): send_radio(input.text); close_menu())
 row("召回小队",func(): recall_allies(); close_menu())
 row("队友语音 · "+("开启" if radio.spoken else "关闭"),func():
  radio.spoken = not radio.spoken
  if not radio.spoken and not radio.voice_ids.is_empty(): DisplayServer.tts_stop()
  show_chat())
 row("返回",close_menu)
 input.grab_focus()

func send_radio(value: String) -> void:
 if value.strip_edges().is_empty(): return
 var reply := radio.reply(value)
 if reply.order in ["follow","hold","advance"]:
  order = reply.order
 if reply.order=="heal" and heal_wait<=0:
  guard = minf(shield_max,guard+12)
  heal_wait = 18
 radio_line(reply.speaker,reply.text)

func recall_allies() -> void:
 for i in range(3):
  if not allies.any(func(unit): return unit.index==i):
   add_actor(player.position+Vector3(i-1,0,1.5),true,i)
 order = "follow"
 radio_line(2,"援护队已集结。跟紧指挥官。")

func show_shop() -> void:
 if not active or result: return
 menu("荣誉超市  /  %d 补给币" % credits)
 row("侦测闪光弹 · 45",func(): buy(0))
 row("护盾补给 · 65",func(): buy(1))
 row("辐射服 · 90"+(" · 已穿戴" if suit else ""),func(): buy(2)).disabled = suit
 row("训练脉冲弹 · 55",func(): buy(3))
 row("盔甲专柜",show_armory)
 row("退出超市",close_menu)

func show_armory() -> void:
 menu("盔甲专柜  /  %d 补给币" % credits)
 var families := OptionButton.new()
 for label in Armory.FAMILIES:
  families.add_item(label)
 families.select(armor_menu)
 contents.add_child(families)
 families.item_selected.connect(func(index): armor_menu=index; show_armory())
 for i in range(Armory.LEVELS[armor_menu].size()):
  var price := Armory.price(armor_menu,i)
  row("%s  ·  护盾 %d  ·  %d" % [Armory.LEVELS[armor_menu][i],int(Armory.defense(armor_menu,i)),price],func(): buy_armor(armor_menu,i)).disabled = armor_family==armor_menu and armor_step==i
 row("返回超市",show_shop)

func buy_armor(family: int, step: int) -> bool:
 var price := Armory.price(family,step)
 if credits<price or (armor_family==family and armor_step==step):
  message.text = "补给币不足，或已装备该盔甲。"
  return false
 credits -= price
 armor_family = family
 armor_step = step
 shield_max = Armory.defense(family,step)
 guard = shield_max
 apply_skin()
 show_armory()
 return true

func buy(index: int) -> void:
 var prices := [45,65,90,55]
 if credits<prices[index] or (index==2 and suit):
  message.text = "补给币不足或装备已购买。"
  return
 credits -= prices[index]
 match index:
  0: scans += 1
  1: guard = minf(shield_max,guard+35)
  2:
   suit = true
   apply_skin()
  3: grenades += 1
 message.text = "补给已到手。侦测闪光弹按 G 使用。"
 show_shop()

func scan() -> int:
 if scans<=0:
  message.text = "侦测弹用完了。按 Q 到超市补充。"
  return 0
 scans -= 1
 var found := 0
 for mine in mines:
  if not mine.used and player.position.distance_to(mine.point)<=30:
   mine.marker.show()
   found += 1
 message.text = "发现 %d 个训练雷，蓝光是位置标记。" % found
 return found

func show_scores() -> void:
 menu("荣誉排行榜 · 本机前五")
 for i in range(record.scores.size()):
  modal_text("%d.   %d 分" % [i+1,record.scores[i]])
 if record.scores.is_empty(): modal_text("通关后记录你的最高分。")
 row("返回",show_result if result else (close_menu if active else show_map_choice))

func show_wardrobe() -> void:
 if not active and not result:
  return
 paint_name = record.selected if record.designs.has(record.selected) else ""
 paint_parts = record.designs.get(record.selected, {}).duplicate(true)
 paint_index = 0
 paint_workbench()

func paint_workbench() -> void:
 menu("星港涂装工坊")
 var choices := OptionButton.new()
 for i in range(record.skins.size()):
  choices.add_item(record.skins[i])
  if record.skins[i]==record.selected: choices.select(i)
 contents.add_child(choices)
 choices.item_selected.connect(func(i):
  record.selected = record.skins[i]
  record.write()
  apply_skin()
  show_wardrobe())
 var tabs := HBoxContainer.new()
 contents.add_child(tabs)
 for i in range(Record.PARTS.size()):
  var tab := make_button(tabs,Record.PARTS[i],Vector2.ZERO,Vector2(160,36),func(): paint_index=i; paint_workbench())
  tab.disabled = i==paint_index
 var name_box := LineEdit.new()
 name_box.text = paint_name
 name_box.placeholder_text = "给你的套装取个名字"
 name_box.max_length = 18
 contents.add_child(name_box)
 name_box.text_changed.connect(func(value): paint_name=value)

 var palette := HBoxContainer.new()
 contents.add_child(palette)
 var board := HBoxContainer.new()
 contents.add_child(board)
 var grid := Paint.new()
 board.add_child(grid)
 var overview := VBoxContainer.new()
 board.add_child(overview)
 var part: String = Record.PARTS[paint_index]
 var previous: PackedStringArray = paint_parts.get(part,PackedStringArray())
 var suggestion := Label.new()
 var previews := {}
 for title in Record.PARTS:
  var label := Label.new()
  label.text = title
  overview.add_child(label)
  var swatch := TextureRect.new()
  swatch.custom_minimum_size = Vector2(120,44)
  swatch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  swatch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
  swatch.texture = pattern_texture(paint_parts.get(title,PackedStringArray()))
  overview.add_child(swatch)
  previews[title] = swatch
 grid.setup(previous,func(pixels):
  paint_parts[part] = pixels.duplicate()
  previews[part].texture = pattern_texture(pixels)
  suggestion.text = "相似内置风格  /  "+grid.nearest_style())
 for i in range(Paint.BRUSH.size()):
  var swatch := make_button(palette,"",Vector2.ZERO,Vector2(35,29),func(): grid.ink=i)
  swatch.add_theme_stylebox_override("normal",stamina_fill(Color(Paint.BRUSH[i])))
 contents.add_child(suggestion)
 suggestion.text = "相似内置风格  /  "+grid.nearest_style()
 row("命名并保存套装",func():
  var title := paint_name.strip_edges()
  if title.is_empty() or SKIN_COLORS.has(title):
   suggestion.text = "请输入一个不同于内置皮肤的名称。"
  elif save_design(title,paint_parts):
   suggestion.text = "已保存并穿戴 "+title
  else:
   suggestion.text = "保存失败，请重试。")
 row("返回",show_result if result else close_menu)

func save_design(title: String, parts: Dictionary) -> bool:
 var previous := record.selected
 var designs := record.designs.duplicate(true)
 var skins := record.skins.duplicate()
 record.designs[title] = parts.duplicate(true)
 if not title in record.skins: record.skins.append(title)
 record.selected = title
 if not record.write():
  record.selected = previous
  record.designs = designs
  record.skins = skins
  return false
 apply_skin()
 return true

func save_paint(pixels: PackedStringArray) -> void:
 # Preserve the earlier single-panel save format for existing profiles.
 record.custom = pixels.duplicate()
 save_design("我的图案",{"胸甲":pixels})

func pattern_texture(pixels: PackedStringArray) -> ImageTexture:
 var img := Image.create_empty(8,8,false,Image.FORMAT_RGBA8)
 if pixels.size()==64:
  for i in range(64):
   img.set_pixel(i%8,int(i/8),Color(pixels[i]))
 else:
  img.fill(Color("273848"))
 return ImageTexture.create_from_image(img)

func apply_skin() -> void:
 var tint: Color = Armory.COLORS[armor_family] if armor_family>=0 else Color(SKIN_COLORS.get(record.selected,"d8e3e9"))
 glove.material_override = F.mat(Color("9ea855") if suit else tint)
 var design := F.mat(tint,.15)
 var parts: Dictionary = record.designs.get(record.selected,{})
 if parts.has("胸甲"):
  design.albedo_color = Color.WHITE
  design.albedo_texture = pattern_texture(parts["胸甲"])
  design.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
  if not suit: glove.material_override = design
 emblem.material_override = design
 for i in range(outfit.size()):
  var part: String = Record.PARTS[0 if i==0 else (1 if i%2==1 else 2)]
  var panel_material := F.mat(Color("9ea855") if suit else tint)
  if parts.has(part):
   panel_material.albedo_color = Color.WHITE
   panel_material.albedo_texture = pattern_texture(parts[part])
   panel_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
  outfit[i].material_override = panel_material

func show_result() -> void:
 menu("荣誉胜利" if hp>0 else "小队撤离")
 modal_text("战斗积分  %d\n回收命名牌  %d" % [score,plates])
 if hp>0:
  var skin := "荣耀金" if score>=1150 else ("极光蓝" if score>=800 else "森野绿")
  row("皮肤已领取" if reward_claimed else "领取皮肤 · "+skin,func(): claim_result(skin)).disabled = reward_claimed
 row("查看排行榜",show_scores)
 row("更换衣服",show_wardrobe)
 row("返回地图选择",show_map_choice)

func claim_result(skin: String) -> void:
 if not result or reward_claimed or not record.finish(score,skin):
  return
 reward_claimed = true
 record.selected = skin
 record.write()
 apply_skin()
 show_result()

func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  if modal.visible:
   if event.physical_keycode==KEY_ESCAPE and active:
    close_menu()
   return
  if not active:
   return
  match event.physical_keycode:
   KEY_X:
    if flying: land_craft()
   KEY_Q: show_shop()
   KEY_ENTER:
    if map_kind!=2 and not enemies.is_empty() and enemies.all(func(unit): return unit.surrendered): finish_round()
    else: show_chat()
   KEY_B:
    if map_kind==2: show_ranch()
    else: show_wardrobe()
   KEY_SHIFT: toggle_sprint()
   KEY_E: interact()
   KEY_G: scan()
   KEY_T: grenade_action()
   KEY_R:
    if grenade_left>=0:
     cancel_grenade()
     message.text = "已收起训练脉冲弹。"
    ammo = 20
    cue(preload("res://assets/reload.wav"),.6)
   KEY_ESCAPE,KEY_TAB:
    grab_mouse = not grab_mouse
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if grab_mouse else Input.MOUSE_MODE_VISIBLE
 if not active or modal.visible or not grab_mouse:
  return
 if event is InputEventMouseMotion:
  player.rotate_y(-event.relative.x*.0024)
  camera.rotation.x = clampf(camera.rotation.x-event.relative.y*.0024,-1.27,1.27)
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not flying:
  shoot()

func _physics_process(dt: float) -> void:
 if not built or not active or modal.visible:
  return
 cooldown = maxf(0,cooldown-dt)
 heal_wait = maxf(0,heal_wait-dt)
 var move := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length() if grab_mouse else Vector2.ZERO
 if flying:
  update_flight(dt,move)
  return
 tick_stamina(dt,move.length_squared()>.2)
 var motion := player.basis*Vector3(move.x,0,move.y)*(10.0 if sprint else 5.7)
 player.velocity.x = motion.x
 player.velocity.z = motion.z
 player.velocity.y -= dt*18
 player.move_and_slide()
 step_timer -= dt
 if motion.length_squared()>1 and player.is_on_floor() and step_timer<=0:
  cue(preload("res://assets/step.wav"),.23)
  step_timer = .23 if sprint else .40
 if map_kind==2:
  player.position.x = clampf(player.position.x,-48,48)
  player.position.z = clampf(player.position.z,-48,48)
 elif absf(player.position.x)>49.7 or absf(player.position.z)>49.7:
  var axis := Vector2(player.position.x,player.position.z).abs()
  chunk += Vector2i(int(signf(player.position.x)),0) if axis.x>axis.y else Vector2i(0,int(signf(player.position.z)))
  active = build_sector()
  cancel_grenade()
  if active: radio_line(1,"新区域已扫描。警卫数量会随着前进增加。")
  refresh()
  return
 if map_kind==1:
  hp = maxf(0,hp-dt*(.10 if suit else .95))
 if grenade_left>=0:
  grenade_left -= dt
  if grenade_left<=0:
   cancel_grenade()
   hp = 0
   message.text = "训练脉冲弹超时，小队撤离。"
  else:
   draw_arc()
 for mine in mines:
  if not mine.used and player.position.distance_to(mine.point)<.85:
   mine.used = true
   mine.marker.hide()
   guard = maxf(0,guard-18)
   message.text = "触发训练雷。侦测弹可以提前标记位置。"
 for i in range(nameplates.size()-1,-1,-1):
  if nameplates[i].position.distance_to(player.position)<1.4:
   nameplates[i].queue_free()
   nameplates.remove_at(i)
   plates += 1
   score += 30
   cue(preload("res://assets/pickup.wav"),.4)
 ai_timer -= dt
 if ai_timer<=0:
  ai_timer = .15
  step_squad(.15)
 if hp<=0 or (map_kind!=2 and enemies.is_empty()):
  finish_round()
 elif map_kind!=2 and not enemies.is_empty() and enemies.all(func(unit): return unit.surrendered):
  message.text = "警卫已投降。靠近按 E 招募，或按回车结束本轮。"
  if Input.is_physical_key_pressed(KEY_ENTER):
   finish_round()
 refresh()

func build_practice() -> void:
 var turf := F.mat(Color("385c46"))
 F.box(map,Vector3(-20,.04,6),Vector3(30,.08,35),turf)
 var frame := F.mat(Color("8e8a74"))
 for x in [-35,-5]:
  F.box(map,Vector3(x,.47,6),Vector3(.13,.9,35),frame)
 for z in [-11.5,23.5]:
  F.box(map,Vector3(-20,.47,z),Vector3(30,.9,.13),frame)
 var title := F.text3d(map,"养殖区 · B 选择动物",Vector3(-20,2,24),44,Color.WHEAT)
 title.font = FONT
 var range_label := F.text3d(map,"标靶练习 · 无敌方",Vector3(18,2,22),44,Color.AQUA)
 range_label.font = FONT
 for i in range(5):
  var target := F.box(map,Vector3(12+i*4.5,1.65,12-i*3.4),Vector3(1.5,1.5,.20),F.mat(Color.DEEP_SKY_BLUE,.45),true)
  F.cylinder(target,Vector3(0,0,.13),.31,.06,F.mat(Color.WHITE,.7),20).rotation.x = PI*.5
  practice_targets.append(target)
 build_craft()
 spawn_animal(0)
 spawn_animal(1)

func build_craft() -> void:
 flight_craft = Node3D.new()
 map.add_child(flight_craft)
 flight_craft.position = Vector3(8,.6,37)
 var steel := F.mat(Color("647f93"))
 F.box(flight_craft,Vector3.ZERO,Vector3(1.6,.65,4.0),steel)
 F.box(flight_craft,Vector3(0,.03,.15),Vector3(5.6,.16,1.45),steel)
 F.sphere(flight_craft,Vector3(0,.40,-.35),.53,F.mat(Color("55d6db"),.6)).scale.z = 1.6
 for x in [-1.25,1.25]:
  F.box(flight_craft,Vector3(x,-.14,1.06),Vector3(.55,.40,1.2),F.mat(Color("e49555"),.6))
 var label := F.text3d(map,"练习飞行器 · E 登机",Vector3(8,2.5,37),42,Color.AQUA)
 label.font = FONT
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func board_craft() -> void:
 flying = true
 handheld.hide()
 flight_craft.hide()
 player.position = flight_craft.position + Vector3.UP*1.1
 player.velocity = Vector3.ZERO
 camera.rotation.x = 0
 message.text = "飞行训练 · WASD 转移 · 空格升高 · Ctrl 降低 · X 返回地面"

func update_flight(dt: float, move: Vector2) -> void:
 var rise := float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL))
 var shift := (player.basis*Vector3(move.x,0,move.y)*11.0+Vector3.UP*rise*5.5)*dt
 player.position += shift
 player.position.x = clampf(player.position.x,-47,47)
 player.position.y = clampf(player.position.y,2.0,24.0)
 player.position.z = clampf(player.position.z,-47,47)
 summary.text = "飞行训练  ·  高度 %.1f 米\n空格升高 · Ctrl 降低 · X 返回地面" % player.position.y

func land_craft() -> void:
 flying = false
 handheld.show()
 flight_craft.show()
 player.position = flight_craft.position+Vector3(0,-.45,2.9)
 player.velocity = Vector3.ZERO
 message.text = "已回到停机区。"

func show_ranch() -> void:
 menu("星港养殖区")
 modal_text("选择一种动物，最多养 16 只。另一边可以练习打标靶。")
 row("养一只小羊",func(): spawn_animal(0))
 row("养一只小鸡",func(): spawn_animal(1))
 row("养一只小兔",func(): spawn_animal(2))
 row("返回练习场",close_menu)

func spawn_animal(kind: int) -> void:
 if animals.size()>=16:
  message.text = "养殖区已满。"
  return
 var animal := Node3D.new()
 map.add_child(animal)
 animal.position = Vector3(rng.randf_range(-31,-9),0,rng.randf_range(-8,20))
 var tint := F.mat([Color.WHITE,Color.GOLDENROD,Color.WHEAT][kind])
 F.sphere(animal,Vector3.UP*.55,.40 if kind==0 else .26,tint)
 F.sphere(animal,Vector3(0,.65,-.35),.20,tint)
 for direction in [-1,1]:
  F.sphere(animal,Vector3(direction*.13,.29,.13),.13,tint)
  if kind==2: F.sphere(animal,Vector3(direction*.10,.91,-.35),.085,tint).scale.y = 2.2
 animal.rotation.y = rng.randf()*TAU
 animals.append(animal)
 message.text = "养殖区现在有 %d 只动物。" % animals.size()

func interact() -> void:
 if flying:
  return
 if is_instance_valid(flight_craft) and flight_craft.position.distance_to(player.position)<4:
  board_craft()
  return
 for i in range(enemies.size()):
  var unit := enemies[i]
  if unit.surrendered and unit.node.position.distance_to(player.position)<4.1:
   recruit(i)
   return
 for i in range(loot.size()-1,-1,-1):
  var crate := loot[i]
  if crate.node.position.distance_to(player.position)<2.5:
   credits += crate.credits
   grenades += crate.supplies
   message.text = "木箱已开启 · 补给币 +%d · 训练脉冲弹 +%d" % [crate.credits,crate.supplies]
   crate.node.queue_free()
   loot.remove_at(i)
   return
 kick_door()

func recruit(index: int) -> bool:
 if allies.size()>=4 or not enemies[index].surrendered:
  message.text = "小队已经满员。"
  return false
 var unit := enemies[index]
 var at: Vector3 = unit.node.position
 unit.node.queue_free()
 enemies.remove_at(index)
 joined_scout = true
 add_actor(at,true,3)
 score += 80
 message.text = "新队友加入。队伍现有 %d 人。" % (allies.size()+1)
 return true

func kick_door() -> bool:
 for i in range(doors.size()-1,-1,-1):
  var door := doors[i]
  if door.position.distance_to(player.position+Vector3.UP) > 2.3:
   continue
  door.queue_free()
  doors.remove_at(i)
  cue(preload("res://assets/metal.wav"),.55)
  message.text = "锁门已踹开。小队可以通过。"
  return true
 message.text = "要先走到锁门旁边。"
 return false

func ray(origin: Vector3, target: Vector3, mask: int) -> Dictionary:
 return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,target,mask,[player.get_rid()]))

func shoot() -> void:
 if cooldown>0 or ammo<=0:
  return
 cooldown = .17
 ammo -= 1
 cue(preload("res://assets/ak.wav"),.55)
 var start := camera.global_position
 var aim := start-camera.global_basis.z*85.0
 var hit := ray(start,aim,5)
 if hit.is_empty(): return
 if map_kind==2:
  for target in practice_targets:
   if hit.collider.get_parent()!=target: continue
   var tint := F.mat(Color.GOLD,.8)
   target.material_override = tint
   var reset := create_tween()
   reset.tween_interval(.50)
   reset.tween_callback(func():
    if is_instance_valid(target): target.material_override = F.mat(Color.DEEP_SKY_BLUE,.45))
   score += 10
   message.text = "命中标靶 · +10"
   break
  return
 for i in range(enemies.size()):
  if enemies[i].node != hit.collider: continue
  var height: float = hit.position.y-enemies[i].node.position.y
  var part := "目镜" if height>1.3 else ("胸甲" if height>.55 else "腿部装甲")
  message.text = "命中 · "+part
  defeat(i,42.0 if part=="目镜" else 34.0)
  break

func cue(stream: AudioStream, volume: float) -> void:
 if "--honor-check" in OS.get_cmdline_user_args(): return
 sound.stream = stream
 sound.volume_db = linear_to_db(volume)
 sound.play()

func defeat(index: int, amount: float) -> void:
 var unit := enemies[index]
 if unit.surrendered:
  return
 var before: float = unit.hp
 unit.hp -= amount
 if unit.hp>0:
  if before>unit.max_hp*.5 and unit.hp<=unit.max_hp*.5 and allies.size()<4:
   unit.surrendered = true
   unit.node.collision_layer = 0
   var flag := F.box(unit.node,Vector3(.5,2.1,0),Vector3(.48,.30,.035),F.mat(Color.WHITE,.35))
   F.box(flag,Vector3(-.22,-.37,0),Vector3(.038,.92,.04),F.mat(Color.WHEAT))
   message.text = "警卫举起白旗。走到附近按 E，可以邀请它加入。"
  return
 var crate := F.box(map,unit.node.position+Vector3.UP*.21,Vector3(.63,.42,.53),F.mat(Color("9b7348")))
 loot.append({"node":crate,"credits":rng.randi_range(25,95),"supplies":rng.randi_range(0,2)})
 if rng.randf()<.5:
  var tag := F.box(map,unit.node.position+Vector3.UP*.3,Vector3(.30,.06,.16),F.mat(Color.GOLD,.7))
  nameplates.append(tag)
 unit.node.collision_layer = 0
 unit.node.queue_free()
 enemies.remove_at(index)
 score += 110*(3 if bonus_run else 1)
 credits += 30
 if enemies.size()==2:
  radio_line(1,"只剩最后两台警卫。注意脚步声。")

func step_squad(dt: float) -> void:
 enemy_radio = maxf(0,enemy_radio-dt)
 for guard_unit in enemies:
  if guard_unit.surrendered:
   continue
  var node: CharacterBody3D = guard_unit.node
  var distance := node.position.distance_to(player.position)
  guard_unit.ready -= dt
  var sense := 30.0 if sprint else 23.0
  if distance>5 and distance<sense:
   var flank := player.position+player.basis.x*(3.5 if guard_unit.index%2==0 else -3.5)
   move_unit(guard_unit,flank if distance>9 else player.position,dt*2.35)
   if enemy_radio<=0 and not guard_unit.spoke and distance<17:
    guard_unit.spoke = true
    enemy_radio = 7.0
    message.text = "敌方电台 · 发现动静，留意侧翼。"
    radio.speak(2,"发现动静。注意侧翼。")
   guard_unit.stride += dt
   if distance<12 and guard_unit.stride>.44:
    guard_unit.stride = 0.0
    if "--honor-check" not in OS.get_cmdline_user_args(): guard_unit.foot.play()
  if distance<14 and guard_unit.ready<=0 and ray(node.position+Vector3.UP,player.position+Vector3.UP,1).is_empty():
   guard_unit.ready = 1.6
   var absorb := minf(guard,5.0)
   guard -= absorb
   hp = maxf(0,hp-5.0+absorb)
 for ally in allies:
  var anchor: CharacterBody3D = ally.node
  ally.ready -= dt
  var target := -1
  var best := INF
  for i in range(enemies.size()):
   if enemies[i].surrendered: continue
   var distance: float = anchor.position.distance_squared_to(enemies[i].node.position)
   if distance<best:
    best = distance
    target = i
  if order=="advance" and target>=0 and best>16:
   move_unit(ally,enemies[target].node.position,dt*3.8)
  elif order=="follow" and anchor.position.distance_to(player.position)>3.3:
   move_unit(ally,player.position+Vector3((ally.index-1)*1.5,0,2.0),dt*4.0)
  if target>=0 and best<20.0*20.0 and ally.ready<=0:
   var point: Vector3 = enemies[target].node.position
   if ray(anchor.position+Vector3.UP,point+Vector3.UP,1).is_empty():
    ally.ready = 1.2
    defeat(target,18.0)

func move_unit(unit: Dictionary, goal: Vector3, distance: float) -> void:
 var node: CharacterBody3D = unit.node
 var move := Vector3(goal.x-node.position.x,0,goal.z-node.position.z).normalized()
 if move.length_squared()<.01: return
 var blocked := node.move_and_collide(move*distance)
 if blocked!=null:
  var tangent := move.slide(blocked.get_normal())
  if tangent.length_squared()<.04:
   tangent = move.rotated(Vector3.UP,PI*.5*(1 if int(unit.index)%2==0 else -1))
  node.move_and_collide(tangent.normalized()*distance)
 node.rotation.y = atan2(move.x,move.z)

func grenade_action() -> void:
 if grenade_left<0:
  if grenades<=0: return
  grenades -= 1
  grenade_left = 10.0
  message.text = "脉冲弹已启动。T 投放，R 收起。"
  return
 var target := grenade_target(false)
 cancel_grenade()
 var mark := F.sphere(map,target+Vector3.UP*.4,1.1,F.mat(Color("77e4dc"),.9))
 var fade := create_tween()
 fade.tween_property(mark,"scale",Vector3.ONE*.06,.35)
 fade.tween_callback(mark.queue_free)
 for i in range(enemies.size()-1,-1,-1):
  if enemies[i].node.position.distance_to(target)<4.2:
   defeat(i,70.0)
 cue(preload("res://assets/bolt.wav"),.6)
 message.text = "训练脉冲弹已投放。"

func cancel_grenade() -> void:
 grenade_left = -1
 arc.hide()

func grenade_target(show_path: bool) -> Vector3:
 var start := camera.global_position-camera.global_basis.z*.8
 var heading := -camera.global_basis.z
 var landing := start
 var points := PackedVector3Array([start])
 var target_found := false
 for i in range(1,ARCS+1):
  var t := i/float(ARCS)
  var p := start+heading*(t*19.0)+Vector3.UP*(2.8*t-6.2*t*t)
  var stop := ray(landing,p,5)
  if not stop.is_empty():
   landing = stop.position
   points.append(landing)
   target_found = true
   break
  landing = p
  points.append(landing)
 if show_path:
  var tint := Color.GOLD if target_found else Color.SPRING_GREEN
  var material := StandardMaterial3D.new()
  material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  material.albedo_color = tint
  arc_surface.clear_surfaces()
  arc_surface.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,material)
  for point in points: arc_surface.surface_add_vertex(point)
  arc_surface.surface_end()
 return landing

func draw_arc() -> void:
 grenade_target(true)
 arc.show()
 message.text = "训练脉冲弹  %.1f 秒 · T 投放" % grenade_left

func finish_round() -> void:
 active = false
 result = true
 cancel_grenade()
 if hp>0:
  score += (count_chunks()*120+150)*(3 if bonus_run else 1)
  cue(preload("res://assets/win.wav"),.5)
 else:
  credits = 0
  scans = 0
  grenades = 0
  guard = 0
  ammo = 0
 show_result()

func verify() -> void:
 rng.seed = 773
 start_mission(1)
 var passed := active and enemies.size()==7 and allies.size()==3 and doors.size()==7
 send_radio("守住这里")
 passed = passed and order=="hold" and comms.text.contains("磐石")
 send_radio("一起进攻")
 passed = passed and order=="advance"
 buy(2)
 passed = passed and suit and credits==160
 buy(0)
 player.position = mines[0].point+Vector3(0,.1,2)
 passed = passed and scan()>0 and mines[0].marker.visible
 player.position = doors[0].position-Vector3.UP
 passed = passed and kick_door() and doors.size()==6
 sprint = true
 tick_stamina(5.1,true)
 passed = passed and is_zero_approx(stamina) and not sprint
 chunk = Vector2i(1,1)
 passed = passed and build_sector() and enemies.size()==9
 var ink := PackedStringArray()
 ink.resize(64)
 ink.fill("3c9ab0")
 save_paint(ink)
 var restored := Record.new()
 restored.path = record.path
 restored.read()
 passed = passed and restored.custom==ink and restored.selected=="我的图案"
 passed = passed and record.finish(1110,"极光蓝")
 restored.read()
 passed = passed and restored.scores==[1110] and "极光蓝" in restored.skins
 score = 1000
 finish_round()
 claim_result("荣耀金")
 claim_result("荣耀金")
 restored.read()
 passed = passed and reward_claimed and restored.scores.size()==2 and restored.selected=="荣耀金"
 start_mission(0)
 grenade_action()
 passed = passed and grenade_left==10.0 and grenades==1
 grenade_left = .1
 _physics_process(.12)
 passed = passed and result and not active and hp==0
 start_mission(0)
 var unit := enemies[0]
 defeat(0,unit.hp*.60)
 passed = passed and enemies[0].surrendered and recruit(0) and allies.size()==4
 passed = passed and buy_armor(0,1) and guard>50.0
 var parts := {"胸甲":ink,"护腿":ink,"靴子":ink}
 passed = passed and save_design("三件试装",parts)
 restored.read()
 passed = passed and restored.designs.get("三件试装",{}).size()==3
 start_mission(2)
 passed = passed and practice_targets.size()==5 and animals.size()==2
 spawn_animal(2)
 passed = passed and animals.size()==3
 board_craft()
 passed = passed and flying and not handheld.visible
 land_craft()
 passed = passed and not flying and handheld.visible
 DirAccess.remove_absolute(record.path)
 print("HONOR CHECKS PASSED" if passed else "HONOR CHECKS FAILED")
 get_tree().quit(0 if passed else 1)
