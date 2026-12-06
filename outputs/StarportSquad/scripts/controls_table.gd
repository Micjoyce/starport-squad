extends RefCounted

const STARPORT := [
 ["移动与瞄准", [
  ["W A S D / 鼠标", "移动 / 转向"],
  ["Shift / 空格", "奔跑 / 跳跃"],
  ["Ctrl / Alt / Z", "滑铲 / 翻滚 / 趴下"],
  ["右键", "点按开镜或退出瞄准"],
  ["左键 / U", "发射"],
  ["1 / 2 / R", "主武器 / 副武器 / 换弹"],
  ["E / X", "互动、登塔或上车 / 切换车座"],
  ["V / Esc", "切换视角 / 暂停"],
 ]],
 ["背包与小队", [
  ["B / M", "背包 / 军械工坊（自由实验场）"],
  ["J / L", "小队驻守 / 跟随进攻"],
  ["K", "招兵或打开城堡指挥"],
  ["C / F / G", "突进 / 治疗 / 脉冲技能"],
  ["H / Shift+Q", "风衣治疗 / 装甲充能"],
  ["T / Y", "投掷道具 / 定时脉冲"],
  ["3", "切换永久剑"],
  ["Q / F11", "补给超市 / 全屏切换"],
 ]],
]

const LAVA := [
 ["移动与战斗", [
  ["W A S D / 鼠标", "移动 / 转向"],
  ["空格 / E", "跳跃 / 登上附近钢塔"],
  ["右键", "点按开镜或退出瞄准"],
  ["左键 / U", "发射，激光可按住持续喷射"],
  ["1–9 / 0", "切枪，7 选择星核激光枪"],
 ]],
 ["熔岩整备", [
  ["B / Esc", "暂停并打开整备"],
  ["Z / X", "蓝针回血 / 粉针补护盾"],
  ["G", "装配敌方感应枪饰"],
  ["C", "召唤我方基因机甲"],
  ["V", "最高强度激光释放全场脉冲"],
  ["Q", "补给超市"],
 ]],
]

static func mount(parent: Control, sections: Array, font: Font, on_back: Callable) -> Control:
 var view := ColorRect.new()
 view.color = Color("0b1522f5")
 view.size = Vector2(1440,900)
 parent.add_child(view)
 var heading := Label.new()
 view.add_child(heading)
 heading.text = "控制表"
 heading.position = Vector2(112,92)
 heading.add_theme_font_override("font",font)
 heading.add_theme_font_size_override("font_size",42)
 var subtitle := Label.new()
 view.add_child(subtitle)
 subtitle.position = Vector2(116,156)
 subtitle.text = "熔岩试炼" if sections==LAVA else "星港战役 / 自由实验场 · 部分技能受模式限制"
 subtitle.add_theme_font_override("font",font)
 subtitle.add_theme_font_size_override("font_size",21)
 subtitle.modulate = Color("a3e4e6")
 for index in range(sections.size()):
  var column := VBoxContainer.new()
  view.add_child(column)
  column.position = Vector2(112+index*621,220)
  column.add_theme_constant_override("separation",9)
  var title := Label.new()
  column.add_child(title)
  title.text = sections[index][0]
  title.add_theme_font_override("font",font)
  title.add_theme_font_size_override("font_size",27)
  title.modulate = Color("ffc08f")
  for row in sections[index][1]:
   var entries := HBoxContainer.new()
   column.add_child(entries)
   for cell in range(2):
    var label := Label.new()
    entries.add_child(label)
    label.custom_minimum_size = Vector2(190 if cell==0 else 0,38)
    label.text = row[cell]
    label.add_theme_font_override("font",font)
    label.add_theme_font_size_override("font_size",20)
    label.modulate = Color("a3e4e6") if cell==0 else Color.WHITE
 if sections==STARPORT:
  var route := Label.new()
  view.add_child(route)
  route.position = Vector2(112,670)
  route.text = "原星港战役路线  ·  登陆区集合 → 守住登陆区 → 突破外环 → 占领中继核心"
  route.add_theme_font_override("font",font)
  route.add_theme_font_size_override("font_size",21)
  route.modulate = Color("a3e4e6")
 var back := Button.new()
 view.add_child(back)
 back.position = Vector2(112,745)
 back.size = Vector2(245,58)
 back.text = "返回"
 back.add_theme_font_override("font",font)
 back.add_theme_font_size_override("font_size",23)
 back.pressed.connect(on_back)
 back.grab_focus()
 return view
