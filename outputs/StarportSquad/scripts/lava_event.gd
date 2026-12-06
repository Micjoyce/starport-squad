extends Node3D

const Controls = preload("res://scripts/controls_table.gd")
const Beam = preload("res://scripts/continuous_beam.gd")
const F = preload("res://scripts/factory.gd")
const Reward = preload("res://scripts/lava_reward.gd")
const FONT = preload("res://assets/NotoSansSC.ttf")
const SPAWN := Vector3(0, 1, 23)
const TOWERS := [Vector3(-9, 6, 3), Vector3(9, 8, -4), Vector3(0, 10, -15)]
const WEAPONS := ["喷火器", "喷火冰", "第 10 名 · 数字枪", "第 9 名 · 文坏神", "第 8 名 · 高压枪", "第 7 名 · 钢筋爆裂枪", "第 1 名 · 星核激光枪", "第 2 名 · 灼光枪", "第 3 名 · 穿晶枪", "第 4 名 · 余烬枪"]
const COLORS := [Color.ORANGE_RED, Color.AQUAMARINE, Color.CHARTREUSE, Color.HOT_PINK, Color.LIGHT_SKY_BLUE, Color.GOLD, Color.VIOLET, Color.ORANGE_RED, Color.MEDIUM_PURPLE, Color.CORAL]
const HELMETS := ["钢盔", "抗火钢盔", "吸甲抗钢盔", "特种抗钢盔"]
const MED_GRADES := ["基础", "黄", "浅红", "深红", "绯红"]
const MED_COLORS := ["#9bcaff", "#ffda75", "#ffadad", "#ff7373", "#ff526c"]
const MED_HEAL := [25, 34, 43, 52, 65]
const Gear = preload("res://scripts/gear.gd")
const MASK_COLORS := [Color.SEA_GREEN,Color.GOLD,Color.ROYAL_BLUE,Color.LIGHT_SKY_BLUE]
const BOTS := [Vector3(-3,1,5), Vector3(3,1,-2), Vector3(-2,1,-8), Vector3(4,1,-13), Vector3(-3,1,-18)]

var reward := Reward.new()
var player: CharacterBody3D
var camera: Camera3D
var weapon_model: Node3D
var stream_beam: MeshInstance3D
var controls_view: Control
var supply_view: AcceptDialog
var supplies := 100
var helmet_model: MeshInstance3D
var charm: MeshInstance3D
var status: Label
var message: Label
var panel: VBoxContainer
var rig_menu: Control
var screen: Control
var claim_button: Button
var kit_status: Label
var music: AudioStreamPlayer
var sound: AudioStreamPlayer
var fire_sounds := [preload("res://assets/bolt.wav"), preload("res://assets/shock.wav"), preload("res://assets/ak.wav"), preload("res://assets/shield.wav"), preload("res://assets/shotgun.wav")]
var bots: Array[Dictionary] = []
var weapon := 0
var laser_level := 0
var shots := 0
var aiming := false
var sniper_armor := false
var drops: Array[Node3D] = []
var ally_mech: Node3D
var mech_cooldown := 0.0
var radiation_cooldown := 0.0
var rng := RandomNumberGenerator.new()
var helmet := 0
var med_grade := 0
var hp := 125.0
var shield := 35.0
var doses := [3, 3]
var cooldown := 0.0
var threat_tick := 0.0
var threat_count := 0
var charm_cooldown := 0.0
var charm_armed := false
var active := false
var difficulty := 0
var difficulty_menu: OptionButton
var low_health: Panel
var cleared := false
var pitch := 0.0

func _ready() -> void:
 if "--lava-check" in OS.get_cmdline_user_args():
  reward.path = "user://lava-check-%d.cfg" % Time.get_ticks_usec()
 reward.load_progress()
 difficulty = clampi(int(get_tree().get_meta("selected_difficulty",0)),0,4)
 build_foundry()
 build_player()
 build_interface()
 music = AudioStreamPlayer.new()
 music.stream = preload("res://assets/orbital_drift.wav")
 music.bus = "Music"
 add_child(music)
 if "--lava-check" not in OS.get_cmdline_user_args():
  music.play()
 sound = AudioStreamPlayer.new()
 sound.bus = "SFX"
 add_child(sound)
 update_kit()
 if "--lava-check" in OS.get_cmdline_user_args():
  call_deferred("verify")

func now() -> int:
 return int(Time.get_unix_time_from_system())

func kit_available() -> bool:
 return reward.permanent or reward.remaining(now()) > 0

func build_foundry() -> void:
 var world := WorldEnvironment.new()
 var environment := Environment.new()
 environment.background_mode = Environment.BG_COLOR
 environment.background_color = Color("3e1824")
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color("ffbea7")
 environment.ambient_light_energy = 0.95
 environment.fog_enabled = true
 environment.fog_light_color = Color("632434")
 environment.fog_density = 0.014
 world.environment = environment
 add_child(world)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-55, -25, 0)
 sun.light_color = Color("ffe1b4")
 sun.light_energy = 1.35
 sun.shadow_enabled = true
 add_child(sun)
 var lava := ShaderMaterial.new()
 lava.shader = preload("res://scripts/lava_surface.gdshader")
 F.box(self, Vector3(0,-1,0), Vector3(100,0.3,100), lava)
 var deck := F.mat(Color("313740"))
 var steel := F.mat(Color("56606c"))
 var hot := F.mat(Color("ff692a"), 1.3)
 var cold := F.mat(Color("75e3fc"), 0.8)
 F.box(self, Vector3(0,0,1), Vector3(12,1,52), deck, true)
 F.box(self, Vector3(0,0,12), Vector3(30,1,7), deck, true)
 F.box(self, Vector3(0,0,-6), Vector3(30,1,6), deck, true)
 F.box(self, Vector3(0,0,-17), Vector3(16,1,10), deck, true)
 for side in [-1,1]:
  for i in range(14):
   F.box(self, Vector3(5.7*side,0.53,24-i*3.5), Vector3(.12,.06,1.8), hot)
  for i in range(9):
   var z := 23 - i*6
   F.box(self, Vector3(side*24,2,z), Vector3(2.4,6+(i%3)*3,3), steel)
   F.box(self, Vector3(side*22.78,4,z), Vector3(.12,1.2,.25), hot)
 for top in TOWERS:
  F.box(self, top - Vector3(0,.35,0), Vector3(5,.7,5), steel, true)
  for x in [-1.8,1.8]:
   for z in [-1.8,1.8]:
    F.box(self, Vector3(top.x+x,top.y/2-0.3,top.z+z), Vector3(.6,top.y,.6), steel)
    F.box(self, Vector3(top.x+x,top.y+.32,top.z+z), Vector3(.4,.6,.4), cold)
  F.box(self, Vector3(top.x,.55,top.z), Vector3(2,.12,2), cold)
  for rail in [-.38,.38]:
   F.box(self, Vector3(top.x+rail,top.y*.5,top.z+1.2), Vector3(.09,top.y,.09), cold)
  for step in range(1,int(top.y/.45)):
   F.box(self, Vector3(top.x,step*.45,top.z+1.2), Vector3(.85,.055,.10), steel)
 for i in range(13):
  var side := -1 if i%2 == 0 else 1
  var p := Vector3(side*(14+i%3*3),.4,22-i*4.0)
  var ember := F.sphere(self, p, .4, hot)
  var heat := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
  heat.tween_property(ember, "position:y", 2.5+i%3, .7+(i%4)*.19)
  heat.parallel().tween_property(ember, "scale", Vector3.ONE*.2, .7+(i%4)*.19)
  heat.tween_callback(func(): ember.position = p; ember.scale = Vector3.ONE)
 # An NPC tends the incubation station next to the landing strip.
 F.cylinder(self, Vector3(-4,.65,20), .8,.35, steel)
 var egg := F.sphere(self, Vector3(-4,1.03,20), .35, cold)
 egg.scale.y = 1.35
 F.box(self, Vector3(-4,1.2,21.2), Vector3(.65,1.3,.5), hot)
 F.face(self, Vector3(-4,2.0,21.2))
 var egg_label := F.text3d(self, "火山蛋孵化站", Vector3(-4,2.6,20), 42, Color.WHEAT)
 egg_label.font = FONT
 egg_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func build_player() -> void:
 player = CharacterBody3D.new()
 add_child(player)
 player.position = SPAWN
 var shape := CollisionShape3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.radius = .34
 capsule.height = 1.72
 shape.shape = capsule
 shape.position.y = .86
 player.add_child(shape)
 camera = Camera3D.new()
 camera.position.y = 1.55
 camera.fov = 77
 camera.near = .045
 player.add_child(camera)
 camera.make_current()
 weapon_model = Node3D.new()
 weapon_model.position = Vector3(.31,-.27,-.7)
 camera.add_child(weapon_model)
 stream_beam = Beam.make(self,Color.VIOLET)
 refresh_model()

func refresh_model() -> void:
 for child in weapon_model.get_children():
  child.queue_free()
 var metal := F.mat(Color("292f39"))
 var glow := F.mat(COLORS[weapon], 0.9)
 var suit := F.mat(Color("464f72") if sniper_armor else Color("b94720"))
 F.box(weapon_model, Vector3.ZERO, Vector3(.23,.19,.6), metal)
 for side in [-1,1]:
  F.box(weapon_model, Vector3(side*.13,-.085,.185), Vector3(.1,.155,.31), suit)
 F.box(weapon_model, Vector3(0,.03,-.23), Vector3(.13,.12,.25), glow)
 charm = F.box(weapon_model, Vector3(.135,-.14,.075), Vector3(.042,.12,.055), F.mat(Color.GOLD, .7))
 charm.visible = charm_armed

func build_interface() -> void:
 var layer := CanvasLayer.new()
 add_child(layer)
 screen = Control.new()
 layer.add_child(screen)
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var theme := Theme.new()
 var medium_font := FontVariation.new()
 medium_font.base_font = FONT
 medium_font.variation_opentype = {2003265652: 550.0}
 theme.default_font = medium_font
 theme.default_font_size = 20
 screen.theme = theme
 low_health = Panel.new()
 screen.add_child(low_health)
 low_health.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 low_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var warning := StyleBoxFlat.new()
 warning.draw_center = false
 warning.border_color = Color(.89,.12,.11,.68)
 warning.set_border_width_all(10)
 low_health.add_theme_stylebox_override("panel",warning)
 low_health.hide()
 status = Label.new()
 screen.add_child(status)
 status.position = Vector2(32, 24)
 status.add_theme_color_override("font_shadow_color", Color.BLACK)
 status.add_theme_constant_override("shadow_offset_x", 2)
 status.add_theme_constant_override("shadow_offset_y", 2)
 message = Label.new()
 screen.add_child(message)
 message.position = Vector2(32, 785)
 message.modulate = Color.WHEAT
 message.add_theme_color_override("font_shadow_color", Color.BLACK)
 message.add_theme_constant_override("shadow_offset_x", 2)
 message.add_theme_constant_override("shadow_offset_y", 2)
 var cross := Label.new()
 cross.text = "·"
 screen.add_child(cross)
 cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 cross.grow_horizontal = Control.GROW_DIRECTION_BOTH
 cross.grow_vertical = Control.GROW_DIRECTION_BOTH
 cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
 cross.add_theme_font_size_override("font_size", 30)
 rig_menu = Control.new()
 rig_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
 screen.add_child(rig_menu)
 var shade := PanelContainer.new()
 rig_menu.add_child(shade)
 shade.position = Vector2(30, 105)
 shade.custom_minimum_size = Vector2(500, 0)
 var style := StyleBoxFlat.new()
 style.bg_color = Color("211721ee")
 style.content_margin_left = 22
 style.content_margin_right = 22
 style.content_margin_top = 15
 style.content_margin_bottom = 15
 shade.add_theme_stylebox_override("panel", style)
 panel = VBoxContainer.new()
 shade.add_child(panel)
 var title := Label.new()
 title.text = "熔岩试炼"
 title.modulate = Color("ffb378")
 title.add_theme_font_size_override("font_size", 36)
 panel.add_child(title)
 kit_status = Label.new()
 panel.add_child(kit_status)
 claim_button = add_button("领取免费七天新手礼包", claim_kit)
 var legend := Label.new()
 legend.text = "击败本轮机器人可永久解锁礼包。\n左键 / U 发射 · 右键点按瞄准 · B 整备"
 difficulty_menu = OptionButton.new()
 for i in range(Gear.MODES.size()):
  difficulty_menu.add_item(Gear.MODES[i]+" · %d 台" % Gear.BOT_COUNTS[i])
 difficulty_menu.select(difficulty)
 difficulty_menu.item_selected.connect(change_difficulty)
 panel.add_child(difficulty_menu)
 panel.add_child(legend)
 var preview := SubViewportContainer.new()
 preview.custom_minimum_size = Vector2(0, 120)
 preview.stretch = true
 preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel.add_child(preview)
 var viewport := SubViewport.new()
 viewport.own_world_3d = true
 viewport.transparent_bg = true
 preview.add_child(viewport)
 var model := Node3D.new()
 viewport.add_child(model)
 var suit := F.mat(Color("e66031"), .25)
 F.box(model, Vector3(0,.98,0), Vector3(.69,.83,.38), suit)
 for side in [-1,1]:
  F.box(model, Vector3(side*.49,.95,0), Vector3(.24,.67,.30), suit)
  F.box(model, Vector3(side*.21,.38,0), Vector3(.28,.72,.32), suit)
 helmet_model = F.sphere(model, Vector3(0,1.63,0), .33, F.mat(Color("8895a5"), .2))
 var view := Camera3D.new()
 viewport.add_child(view)
 view.position = Vector3(1.75,1.4,2.8)
 view.look_at(Vector3(0,.95,0))
 view.make_current()
 view.fov = 40
 var sun := DirectionalLight3D.new()
 view.add_child(sun)
 sun.rotation_degrees.x = -35
 add_button("控制表",open_controls)
 add_button("补给超市 · Q",open_supply)
 add_button("切换火防头盔", func(): helmet = (helmet+1)%HELMETS.size(); update_kit())
 add_button("装备升级 · 激光强度", func(): laser_level = (laser_level+1)%3; update_kit())
 add_button("切换狙击甲", func(): sniper_armor = not sniper_armor; update_suit())
 add_button("切换医疗针品质", func(): med_grade = (med_grade+1)%MED_GRADES.size(); update_kit())
 var enter := add_button("进入 / 继续试炼", start_trial)
 var accent := StyleBoxFlat.new()
 accent.bg_color = Color("ab462d")
 accent.set_corner_radius_all(3)
 enter.add_theme_stylebox_override("normal",accent)
 var hover := accent.duplicate() as StyleBoxFlat
 hover.bg_color = Color("cc5836")
 enter.add_theme_stylebox_override("hover",hover)
 add_button("返回星港主菜单", func(): get_tree().change_scene_to_file("res://main.tscn"))
 build_catalog(style)
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func build_catalog(style: StyleBoxFlat) -> void:
 var card := PanelContainer.new()
 card.position = Vector2(988,105)
 card.custom_minimum_size.x = 420
 card.add_theme_stylebox_override("panel",style)
 rig_menu.add_child(card)
 var list := VBoxContainer.new()
 list.add_theme_constant_override("separation",10)
 card.add_child(list)
 var title := Label.new()
 title.text = "武器图鉴"
 title.add_theme_font_size_override("font_size",26)
 title.modulate = Color.WHEAT
 list.add_child(title)
 var details := [
  "火焰流", "冰焰减速", "命中 100", "命中自愈 · 击破碎裂", "命中 100 · 干扰 10 秒",
  "单次 11 道散射", "礼包解锁 · 持续激光", "灼烧", "穿透多个目标", "余烬灼烧"
 ]
 for i in range(WEAPONS.size()):
  var line := Label.new()
  line.text = "%d  %s / %s" % [(i+1)%10,WEAPONS[i],details[i]]
  line.modulate = COLORS[i].lightened(.35)
  line.add_theme_font_size_override("font_size",17)
  list.add_child(line)

func add_button(caption: String, callback: Callable) -> Button:
 var button := Button.new()
 button.text = caption
 button.custom_minimum_size.y = 39
 panel.add_child(button)
 button.pressed.connect(callback)
 return button

func claim_kit() -> void:
 if reward.claim(now()):
  notify("七天试用已开启，按 7 选择星核激光枪。")
 elif reward.claimed_at == 0:
  notify("礼包存档写入失败，请重试。")
 update_kit()

func update_kit() -> void:
 var left := reward.remaining(now())
 var state := "永久解锁" if reward.permanent else ("剩余 %d 天 %d 小时" % [left / 86400, (left % 86400) / 3600] if left > 0 else ("试用已结束 · 可通关解锁" if reward.claimed_at > 0 else "可免费领取"))
 kit_status.text = "星核套装  /  %s\n%s · %s · %s医疗针 · 激光 %s" % [state, "防火狙击甲" if sniper_armor else "防火服", HELMETS[helmet], MED_GRADES[med_grade], ["弱","中","强"][laser_level]]
 claim_button.disabled = reward.claimed_at > 0 or reward.permanent
 helmet_model.material_override = F.mat([Color.SILVER, Color.ORANGE, Color.TOMATO, Color.GOLD][helmet], .25)

func update_suit() -> void:
 shield = minf(shield, shield_cap())
 refresh_model()
 update_kit()

func shield_cap() -> float:
 return 75.0 if not sniper_armor else 120.0

func change_difficulty(index: int) -> void:
 if active or (not bots.is_empty() and not cleared):
  difficulty_menu.select(difficulty)
  notify("本轮结束后可再选难度。")
  return
 difficulty = index

func start_trial() -> void:
 if cleared:
  cleared = false
 if bots.is_empty():
  reset_trial()
 active = true
 rig_menu.hide()
 Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func reset_trial() -> void:
 for bot in bots:
  bot.node.queue_free()
 bots.clear()
 for drop in drops:
  drop.queue_free()
 drops.clear()
 if is_instance_valid(ally_mech):
  ally_mech.queue_free()
  ally_mech = null
 radiation_cooldown = 0.0
 mech_cooldown = 0.0
 player.position = SPAWN
 player.velocity = Vector3.ZERO
 player.rotation.y = 0
 pitch = 0
 camera.rotation.x = 0
 hp = 125
 shield = 70 if sniper_armor else 35
 doses = [3,3]
 cooldown = 0
 threat_tick = 0
 threat_count = 0
 charm_armed = false
 charm_cooldown = 0
 weapon = 0
 refresh_model()
 var count: int = Gear.BOT_COUNTS[difficulty]
 var gold_spawn := rng.randi_range(0,count-1)
 for i in range(count):
  var point: Vector3 = BOTS[i] if i<BOTS.size() else Vector3(-4.5 if i%2==0 else 4.5,1,8.0-float(i)*1.55)
  spawn_bot(point+Vector3(rng.randf_range(-.45,.45),0,rng.randf_range(-.65,.65)),i==gold_spawn,i%6<4,i%4)

func spawn_bot(point: Vector3, genetic: bool, flamethrower: bool, mask: int) -> void:
 var robot := make_robot(point, Color.GOLD if genetic else Color("92576a"), genetic)
 if flamethrower:
  F.box(robot,Vector3(0,1.47,.27),Vector3(.53,.27,.22),F.mat(MASK_COLORS[mask],.45))
  F.box(robot,Vector3(.48,.76,.44),Vector3(.2,.18,.88),F.mat(Color("ff883c"),.4))
 var max_hp := 200.0 if genetic else 240.0+40.0*difficulty
 bots.append({"node":robot, "hp":max_hp, "max_hp":max_hp, "confused":0.0, "stagger":0.0, "burn":0.0, "burn_level":0, "genetic":genetic, "flame":flamethrower})

func make_robot(point: Vector3, tint: Color, genetic: bool) -> Node3D:
 var robot := Node3D.new()
 add_child(robot)
 robot.position = point
 var shell := F.mat(tint,.22)
 F.box(robot, Vector3(0,.65,0), Vector3(.95,1.25,.66), shell)
 F.sphere(robot, Vector3(0,1.48,0), .33, F.mat(Color("ffae63"), .9))
 if genetic:
  robot.scale = Vector3.ONE*1.35
  for side in [-1,1]:
   F.box(robot,Vector3(side*.63,.84,0),Vector3(.26,.96,.35),shell)
  F.box(robot,Vector3(.78,.65,-.41),Vector3(.14,.99,.14),F.mat(Color.CYAN,1.2))
 return robot

func deploy_mech() -> void:
 if is_instance_valid(ally_mech):
  notify("我方基因机甲已部署")
  return
 ally_mech = make_robot(player.position+player.basis*Vector3(1.5,0,0),Color.TURQUOISE,true)
 ally_mech.set_meta("hp",200.0)
 notify("我方基因机甲已进场 · 200 生命")

func step_mech(dt: float) -> void:
 if not is_instance_valid(ally_mech) or bots.is_empty():
  return
 mech_cooldown = maxf(0,mech_cooldown-dt)
 var index := 0
 var nearest := INF
 for i in range(bots.size()):
  var distance := ally_mech.position.distance_squared_to(bots[i].node.position)
  if distance<nearest:
   nearest = distance
   index = i
 var point: Vector3 = bots[index].node.position
 if nearest>5.3:
  ally_mech.position = ally_mech.position.move_toward(point, dt*3.8)
 elif mech_cooldown<=0:
  mech_cooldown = 1.2
  pulse(point+Vector3.UP, Color.TURQUOISE, .85)
  var hit := 80.0 if bots[index].genetic else 240.0
  if bots[index].genetic:
   ally_mech.set_meta("hp", float(ally_mech.get_meta("hp"))-70.0)
   if float(ally_mech.get_meta("hp"))<=0:
    ally_mech.queue_free()
    ally_mech = null
  damage_bot(index, hit)

func radiate() -> void:
 if weapon<6 or laser_level<2 or radiation_cooldown>0:
  return
 radiation_cooldown = 12.0
 pulse(player.position+Vector3.UP,COLORS[weapon],4.8)
 for i in range(bots.size()-1,-1,-1):
  damage_bot(i,bots[i].hp*.2)
 if is_instance_valid(ally_mech):
  ally_mech.set_meta("hp",float(ally_mech.get_meta("hp"))*.8)
 notify("辐射脉冲 · 场上双方单位失去五分之一当前生命")

func notify(value: String) -> void:
 message.text = value

func open_controls() -> void:
 rig_menu.hide()
 controls_view = Controls.mount(screen,Controls.LAVA,screen.theme.default_font,close_controls)

func close_controls() -> void:
 controls_view.hide()
 controls_view.queue_free()
 controls_view = null
 rig_menu.show()

func _input(event: InputEvent) -> void:
 if is_instance_valid(controls_view):
  if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
   close_controls()
   get_viewport().set_input_as_handled()
  return
 if not active:
  return
 if event is InputEventMouseMotion:
  player.rotate_y(-event.relative.x*.0025)
  pitch = clampf(pitch-event.relative.y*.0025,-1.35,1.35)
  camera.rotation.x = pitch
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
  aiming = not aiming
 if event is InputEventKey and event.pressed and not event.echo:
  var key: int = event.physical_keycode
  if key>=KEY_1 and key<=KEY_9:
   select_weapon(key-KEY_1)
  elif key==KEY_0:
   select_weapon(9)
  match key:
   KEY_Q:
    open_supply()
   KEY_ESCAPE, KEY_B:
    open_panel()
   KEY_E:
    climb()
   KEY_C:
    deploy_mech()
   KEY_V:
    radiate()
   KEY_G:
    charm_armed = true
    charm.visible = true
    notify("感应枪饰已固定。只有敌对机器人靠近才会触发。")
   KEY_Z:
    use_med(0)
   KEY_X:
    use_med(1)
   KEY_SPACE:
    if player.is_on_floor():
     player.velocity.y = 5.8

func open_supply() -> void:
 open_panel()
 if is_instance_valid(supply_view):
  supply_view.queue_free()
 supply_view = AcceptDialog.new()
 supply_view.title = "熔岩补给超市"
 supply_view.dialog_text = "余额 %d 补给币。击败机器人可赚取补给币。" % supplies
 supply_view.ok_button_text = "返回整备"
 supply_view.get_label().add_theme_font_override("font",FONT)
 supply_view.get_label().add_theme_font_size_override("font_size",20)
 var blue := supply_view.add_button("蓝针 · 25",true,"blue")
 var pink := supply_view.add_button("粉针 · 25",true,"pink")
 for option in [blue,pink]:
  option.add_theme_font_override("font",FONT)
 supply_view.custom_action.connect(buy_needle)
 add_child(supply_view)
 supply_view.popup_centered(Vector2i(515,160))

func buy_needle(code: String) -> void:
 if supplies<25:
  notify("补给币不足")
  return
 var kind := 0 if code=="blue" else 1
 supplies -= 25
 doses[kind] += 1
 supply_view.dialog_text = "已补充 1 支医疗针。余额 %d。" % supplies
 update_kit()

func open_panel() -> void:
 active = false
 aiming = false
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 rig_menu.show()
 update_kit()

func select_weapon(index: int) -> void:
 if index == 6 and not kit_available():
  notify("领取试用礼包，或完成试炼解锁星核激光枪。")
  return
 weapon = index
 refresh_model()

func climb() -> void:
 for top in TOWERS:
  if Vector2(player.position.x-top.x,player.position.z-top.z).length()<3.4:
   player.position = top+Vector3.UP*.12
   player.velocity = Vector3.ZERO
   notify("钢筋防火塔已登顶")
   return
 notify("靠近蓝色塔梯再按 E。")

func use_med(kind: int) -> void:
 if doses[kind]<=0 or (kind==0 and hp>=125) or (kind==1 and shield>=shield_cap()):
  return
 doses[kind] -= 1
 if kind==0:
  hp = minf(125,hp+MED_HEAL[med_grade])
 else:
  shield = minf(shield_cap(),shield+MED_HEAL[med_grade])
 pulse(player.position+Vector3.UP, Color(MED_COLORS[med_grade]).lerp(Color.DODGER_BLUE if kind==0 else Color.HOT_PINK,.65),.6)
 notify("蓝色液体针恢复生命" if kind==0 else "粉色熔盐针恢复护盾")

func _physics_process(dt: float) -> void:
 stream_beam.hide()
 if active:
  var move := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
  var world_move := player.basis * Vector3(move.x,0,move.y) * 6.6
  player.velocity.x = world_move.x
  player.velocity.z = world_move.z
  player.velocity.y -= 18*dt
  player.move_and_slide()
  if player.position.y < -.15:
   player.position = SPAWN
   player.velocity = Vector3.ZERO
   hurt(30.0-helmet*5.0)
   notify("熔岩灼伤，已撤回安全平台。")
  if weapon==6 and not kit_available():
   select_weapon(0)
  camera.fov = lerpf(camera.fov,45.0 if aiming else 77.0,minf(1.0,dt*12))
  radiation_cooldown = maxf(0,radiation_cooldown-dt)
  cooldown -= dt
  var firing := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_U)
  if firing and weapon==6:
   var from := camera.global_position
   var path := shot_segment(60.0)
   var direction: Vector3 = path.direction
   var reach: float = from.distance_to(path.end)
   var hit := nearest_bot(from,direction,reach,1.1)
   var end: Vector3 = path.end
   if hit>=0:
    end = from + direction * (bots[hit].node.position+Vector3.UP-from).dot(direction)
   Beam.point_between(stream_beam,weapon_model.to_global(Vector3(0,0,-.3)),end)
  if firing and cooldown<=0:
   fire()
  if active:
   update_bots(dt)
  if active:
   step_mech(dt)
  if active:
   collect_drops(player.position, {})
 low_health.visible = active and hp<=62.5
 status.text = "熔岩试炼 · "+Gear.MODES[difficulty]+"  ·  防火服 / %s     机器人 %d / %d\n生命 %d   护盾 %d   蓝针 %d   粉针 %d     %s" % [HELMETS[helmet], bots.size() if active or cleared or not bots.is_empty() else Gear.BOT_COUNTS[difficulty], Gear.BOT_COUNTS[difficulty], ceili(hp), ceili(shield), doses[0], doses[1], WEAPONS[weapon]]

func update_bots(dt: float) -> void:
 var threat := false
 charm_cooldown = maxf(0,charm_cooldown-dt)
 threat_tick -= dt
 for bot_index in range(bots.size()-1,-1,-1):
  var bot := bots[bot_index]
  var node: Node3D = bot.node
  collect_drops(node.position,bot)
  if bot.burn>0:
   bot.burn -= dt
   damage_bot(bot_index,dt*[9.0,18.0,32.0][bot.burn_level])
   if bot.hp<=0:
    if not active:
     return
    continue
   if fmod(bot.burn,.22)<dt:
    pulse(node.position+Vector3.UP,Color.ORANGE,.17+.14*bot.burn_level)
  bot.confused = maxf(0,bot.confused-dt)
  bot.stagger = maxf(0,bot.stagger-dt)
  var offset := player.position-node.position
  var distance := offset.length()
  if charm_armed and charm_cooldown<=0 and distance<3.3:
   charm_cooldown = 5
   pulse(node.position+Vector3.UP,Color.GOLD,1.1)
   damage_bot(bot_index,180)
   if not active:
    return
   continue
  if bot.confused>0:
   node.rotate_y(dt*3.2)
   continue
  if bot.stagger>0:
   continue
  if distance>3.2 and absf(offset.y)<2:
   var movement := Vector3(offset.x,0,offset.z).normalized()
   var next := node.position + movement*dt*1.65
   node.position = Vector3(clampf(next.x,-5.65,5.65),next.y,clampf(next.z,-24,24))
  if distance<(7.5 if bot.flame else 13.0) and threat_tick<=0:
   threat = true
   threat_count += 1
   var rocket := threat_count%4==0
   if bot.flame and not rocket:
    for i in range(1,5):
     pulse((node.position+Vector3.UP).lerp(player.position+Vector3.UP*.7,i/5.0),Color.ORANGE_RED,.16+i*.075)
   else:
    beam(node.position+Vector3.UP, player.position+Vector3.UP*.7, Color.GOLD if rocket else Color.ORANGE_RED, .17 if rocket else .06)
   # A stylized heavy pulse gives the last helmet a distinct role.
   var damage := (10.0 if helmet==3 else 27.0) if rocket else 15.0-helmet*2.0
   if helmet==2 and not rocket:
    shield = minf(75,shield+3)
   hurt(damage+difficulty*2.5)
   break
 if threat:
  threat_tick = maxf(.6,1.25-difficulty*.13)

func hurt(amount: float) -> void:
 var absorbed := minf(shield,amount)
 shield -= absorbed
 hp = maxf(0,hp-amount+absorbed)
 if hp<=0:
  reset_trial()
  notify("防火服已重新整备。")
  open_panel()

func shot_segment(range_limit: float) -> Dictionary:
 var origin := camera.global_position
 var direction := -camera.global_transform.basis.z
 var target := origin+direction*range_limit
 var query := PhysicsRayQueryParameters3D.create(origin,target,1,[player.get_rid()])
 var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
 return {"direction":direction,"end":target if obstruction.is_empty() else obstruction.position}

func nearest_bot(origin: Vector3, direction: Vector3, reach: float, tolerance: float) -> int:
 var index := -1
 for i in range(bots.size()):
  var delta: Vector3 = bots[i].node.position+Vector3.UP-origin
  var along := delta.dot(direction)
  if along>0 and along<reach and (delta-direction*along).length()<tolerance:
   index = i
   reach = along
 return index

func fire() -> void:
 shots += 1
 var origin := camera.global_position
 var segment := shot_segment(12.0 if weapon in [0,1] else 60.0)
 var direction: Vector3 = segment.direction
 var target: Vector3 = segment.end
 cooldown = [.33,.46,.52,2.6,12.0,1.05,.07,.33,.52,.39][weapon]
 sound.stream = fire_sounds[[0,1,2,3,1,4,0,0,1,0][weapon]]
 sound.play()
 var beam_color: Color = COLORS[weapon]
 match weapon:
  0, 1:
   for i in range(1,7):
    var fraction := i/7.0
    pulse(origin.lerp(target,fraction)+camera.basis.x*.26,beam_color,.13+fraction*.37)
  6:
   pass # A single mesh stays visible for the whole trigger hold.
  5:
   for i in range(11):
    beam(origin-camera.basis.y*.22+camera.basis.x*.28,target+camera.basis.x*(i-5)*.13,beam_color,.023)
  _:
   beam(origin-camera.basis.y*.22+camera.basis.x*.28,target,beam_color,.05)
 var reach := origin.distance_to(target)
 if weapon==8:
  for i in range(bots.size()-1,-1,-1):
   var delta: Vector3 = bots[i].node.position+Vector3.UP-origin
   var along := delta.dot(direction)
   if along>0 and along<reach and (delta-direction*along).length()<.9:
    bots[i].burn = 3.6
    bots[i].burn_level = laser_level
    damage_bot(i, 126.0+18.0*laser_level)
  return
 var tolerance := 1.1 if weapon in [0,1,5,6] else .74
 var index := nearest_bot(origin,direction,reach,tolerance)
 if index<0:
  return
 var bot := bots[index]
 var hit_point: Vector3 = bot.node.position+Vector3.UP
 if weapon==4:
  bot.confused = 10.0
  notify("方向干扰 10 秒 · 高压枪冷却 12 秒")
 elif weapon==1:
  bot.stagger = 1.7
 elif weapon==3:
  hp = minf(125,hp+35.0)
 if weapon==3:
  for edge in range(6):
   var drift := Vector3(cos(edge*TAU/6),.7,sin(edge*TAU/6))
   beam(hit_point,hit_point+drift,Color.HOT_PINK,.032)
 if weapon==2:
  var number := F.text3d(self,"100",hit_point+Vector3.UP,55,beam_color)
  number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
  var float_up := create_tween()
  float_up.tween_property(number,"position:y",number.position.y+.75,.55)
  float_up.tween_callback(number.queue_free)
 pulse(hit_point,beam_color,.55)
 var damage: int = [72,82,100,240,100,11*22,195,148,126,110][weapon]
 if weapon>=6:
  if bot.burn<=0:
   pulse(hit_point,Color.ORANGE,.55)
  bot.burn = 3.6
  bot.burn_level = laser_level
  damage += laser_level*18
 if weapon==6:
  damage = 66 + laser_level*8
 if weapon==5:
  var pellets := 0
  for i in range(11):
   var spread := (i-5)*.13
   var delta: Vector3 = hit_point-origin
   if (delta-direction*delta.dot(direction)-camera.basis.x*spread).length()<1.1:
    pellets += 1
  damage = pellets*22
 damage_bot(index,float(damage))

func beam(from: Vector3, to: Vector3, tint: Color, radius: float) -> void:
 if from.distance_squared_to(to)<.01:
  return
 var ray := F.box(self,(from+to)*.5,Vector3(radius,radius,from.distance_to(to)),F.mat(tint,1.7))
 ray.look_at(to)
 fade_effect(ray,.12)

func pulse(at: Vector3, tint: Color, size: float) -> void:
 var puff := F.sphere(self,at,size,F.mat(tint,1.6))
 fade_effect(puff,.28)

func fade_effect(effect: Node3D, time: float) -> void:
 var fade := create_tween()
 fade.tween_property(effect,"scale",Vector3.ONE*.05,time)
 fade.tween_callback(effect.queue_free)

func damage_bot(index: int, damage: float) -> void:
 var bot := bots[index]
 bot.hp -= damage
 if bot.hp>0:
  return
 pulse(bot.node.position+Vector3.UP,Color.ORANGE,1.25)
 var pickup := F.box(self,bot.node.position+Vector3.UP*.18,Vector3(.32,.32,.32),F.mat(Color.AQUA,.9))
 drops.append(pickup)
 bot.node.queue_free()
 bots.remove_at(index)
 supplies += 10
 if bots.is_empty():
  cleared = true
  if reward.unlock():
   notify("试炼完成，星核套装已永久解锁！")
  else:
   notify("试炼完成，但存档失败。请检查存档目录后重试。")
  open_panel()

func collect_drops(at: Vector3, bot: Dictionary) -> void:
 for i in range(drops.size()-1,-1,-1):
  var pickup := drops[i]
  if pickup.position.distance_to(at)>1.35:
   continue
  if bot.is_empty():
   shield = minf(shield_cap(),shield+12)
  else:
   bot.hp = minf(bot.max_hp,bot.hp+25)
  pickup.queue_free()
  drops.remove_at(i)
  break

func verify() -> void:
 var time := now()
 var passed := reward.claim(time)
 passed = passed and reward.remaining(time)==604800 and reward.remaining(time+604800)==0
 passed = passed and not reward.claim(time+604800)
 start_trial()
 passed = passed and bots.size()==Gear.BOT_COUNTS[0] and active
 passed = passed and bots.filter(func(bot): return bot.flame).size()==4
 passed = passed and bots.filter(func(bot): return bot.genetic).size()==1
 var aim := InputEventMouseButton.new()
 aim.button_index = MOUSE_BUTTON_RIGHT
 aim.pressed = true
 _input(aim)
 passed = passed and aiming and shots==0
 _input(aim)
 passed = passed and not aiming and shots==0
 await get_tree().physics_frame
 player.position = Vector3(0,.55,20)
 var first_bot: Node3D = bots[0].node
 camera.look_at(first_bot.position+Vector3.UP)
 select_weapon(2)
 var before_hit: float = bots[0].hp
 fire()
 passed = passed and shots==1 and is_equal_approx(float(bots[0].hp),before_hit-100.0)
 var bot_point: Vector3 = first_bot.position
 drops.append(F.box(self,bot_point,Vector3.ONE*.2,F.mat(Color.AQUA)))
 collect_drops(bot_point,bots[0])
 passed = passed and drops.is_empty() and is_equal_approx(float(bots[0].hp),before_hit-75.0)
 select_weapon(6)
 passed = passed and weapon==6
 fire()
 passed = passed and bots[0].burn>0
 passed = passed and cooldown<=.07
 open_panel()
 open_controls()
 passed = passed and controls_view.visible and not rig_menu.visible
 close_controls()
 passed = passed and rig_menu.visible
 start_trial()
 deploy_mech()
 passed = passed and float(ally_mech.get_meta("hp"))==200
 laser_level = 2
 var before_pulse: float = bots[0].hp
 radiate()
 passed = passed and is_equal_approx(float(bots[0].hp),before_pulse*.8)
 passed = passed and float(ally_mech.get_meta("hp"))==160
 hurt(50)
 use_med(0)
 passed = passed and doses[0]==2 and hp==125
 use_med(1)
 passed = passed and doses[1]==2 and shield>0
 for i in range(bots.size()-1,-1,-1):
  damage_bot(i,1000.0)
 var restored := Reward.new()
 restored.path = reward.path
 restored.load_progress()
 passed = passed and cleared and restored.permanent and restored.claimed_at==time
 DirAccess.remove_absolute(restored.path)
 print("LAVA CHECKS PASSED" if passed else "LAVA CHECKS FAILED")
 get_tree().quit(0 if passed else 1)
