extends Control

func _draw() -> void:
 var plate := Color("152b3c")
 var light := Color("9de5e9")
 var amber := Color("ffc281")
 draw_style_box(tile(),Rect2(Vector2.ZERO,size))
 draw_line(Vector2(size.x*.65,22),Vector2(size.x*.65,size.y-22),Color("355062"),1)
 var gun := PackedVector2Array([Vector2(39,87),Vector2(81,77),Vector2(108,58),Vector2(220,58),Vector2(220,69),Vector2(283,69),Vector2(283,82),Vector2(196,82),Vector2(181,96),Vector2(161,96),Vector2(169,123),Vector2(146,123),Vector2(129,93),Vector2(106,93),Vector2(77,109),Vector2(39,109)])
 draw_colored_polygon(gun,plate)
 gun.append(gun[0])
 draw_polyline(gun,light,2.0,true)
 draw_line(Vector2(115,72),Vector2(185,72),amber,4.0,true)
 var at := Vector2(size.x*.82,size.y*.57)
 draw_circle(at,28,plate)
 draw_arc(at,28,0,TAU,48,light,2,true)
 draw_rect(Rect2(at+Vector2(-16,-38),Vector2(32,12)),amber)
 draw_arc(at+Vector2(22,-32),8,0,TAU,24,amber,2,true)
 draw_line(at+Vector2(-20,0),at+Vector2(20,0),light,2,true)

func tile() -> StyleBoxFlat:
 var background := StyleBoxFlat.new()
 background.bg_color = Color("111e2b")
 background.border_color = Color("3b5667")
 background.set_border_width_all(1)
 background.set_corner_radius_all(5)
 return background
