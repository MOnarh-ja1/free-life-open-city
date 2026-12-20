extends Control
const ink="101d36ed"
const mint="57f5c2"
const gold="ffc359"
var g
var page=""
var panel
var stack
var note=""
var ttl=0.0
var font=ThemeDB.fallback_font
var stick=Vector2.ZERO
var finger=-1
var origin=Vector2.ZERO
var held={}
var touch=false
var hide_hud=false
var mobile
var sensitivity=1.0
var fps=false

func style(c,r=14):
	var a=StyleBoxFlat.new()
	a.bg_color=Color(c)
	a.set_corner_radius_all(r)
	a.content_margin_left=18
	a.content_margin_right=18
	return a
func card(p,s,c=ink):
	draw_style_box(style(c),Rect2(p,s))
func txt(p,t,n=19,c="ffffff",center=false):
	var w=font.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	draw_string(font,p-Vector2(w*.5 if center else 0,0),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,n,Color(c))

func button(parent,t,fn,accent=false):
	var b=Button.new()
	b.text=t
	b.custom_minimum_size=Vector2(0,51)
	b.focus_mode=FOCUS_NONE
	b.add_theme_font_size_override("font_size",19)
	for k in ["normal","hover","pressed"]:
		var active=k!="normal"
		b.add_theme_stylebox_override(k,style(("8bffdb" if active else mint) if accent else ("395374" if active else "243854"),11))
		b.add_theme_color_override("font_"+("" if k=="normal" else k+"_")+"color",Color("102039" if accent else "ffffff"))
	parent.add_child(b)
	b.pressed.connect(fn)
	return b

func init(game):
	g=game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	touch=DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	mobile=Control.new()
	add_child(mobile)
	mobile.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mobile.mouse_filter=MOUSE_FILTER_IGNORE
	for i in 10:
		var action=["use","car","jump","run","phone","map","pause","view","duck","bag"][i]
		var b=button(mobile,["Дело","Авто","Прыжок","Бег","Телефон","Карта","II","Вид","Сесть","Рюкзак"][i],func():g.action(action),i==0)
		b.set_anchors_preset(PRESET_BOTTOM_RIGHT)
		b.size=Vector2(130,66)
		b.position=size-Vector2(150+140*(i%2),90+78*floori(i/2.0))
		b.button_down.connect(func():held[action]=true)
		b.button_up.connect(func():held[action]=false)

func toast(t):
	note=t
	ttl=3.0
func close():
	if is_instance_valid(panel):
		remove_child(panel)
		panel.queue_free()
		panel=null
	page=""
	mobile.visible=touch
	held.clear()
	finger=-1
	stick=Vector2.ZERO
	queue_redraw()

func open(id,title,home=false):
	close()
	page=id
	mobile.hide()
	panel=PanelContainer.new()
	add_child(panel)
	panel.add_theme_stylebox_override("panel",style("101d36f8",22))
	panel.set_anchors_preset(PRESET_CENTER_LEFT if home else PRESET_CENTER)
	panel.size=Vector2(420 if home else 510,588)
	panel.position=Vector2(52 if home else (size.x-panel.size.x)/2,(size.y-588)/2)
	var col=VBoxContainer.new()
	panel.add_child(col)
	col.add_theme_constant_override("separation",10)
	var l=Label.new()
	l.text=title
	l.add_theme_font_size_override("font_size",40 if home else 29)
	l.add_theme_color_override("font_color",Color(mint))
	l.custom_minimum_size.y=77
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	col.add_child(l)
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	col.add_child(scroll)
	stack=VBoxContainer.new()
	stack.size_flags_horizontal=SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",8)
	scroll.add_child(stack)
	if not home: button(col,"Назад",g.back)
	var pad=Control.new()
	pad.custom_minimum_size.y=8
	col.add_child(pad)

func line(t,c="c0d0e7",n=18):
	var l=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",Color(c))
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(l)
func opt(t,fn,a=false):
	button(stack,t,fn,a)

func map_draw(mid,k):
	var s=g.life.s
	var pos=g.body().position
	if pos.x>100: pos=g.life.point(2)
	var here=mid+Vector2(pos.x,pos.z)*k
	for i in range(-80,81,40):
		draw_line(mid+Vector2(i,-85)*k,mid+Vector2(i,85)*k,Color("455874"),8*k)
		draw_line(mid+Vector2(-85,i)*k,mid+Vector2(85,i)*k,Color("455874"),8*k)
	for i in g.life.data.places.size():
		var p=g.life.point(i)
		var dest=mid+Vector2(p.x,p.z)*k
		if i==s.gps:
			draw_dashed_line(here,dest,Color(gold),3,6)
			draw_arc(dest,8,0,TAU,24,Color(gold),2)
		draw_circle(dest,4,Color(g.life.data.places[i][3]))
	var car=g.actors.car.position
	draw_rect(Rect2(mid+Vector2(car.x,car.z)*k-Vector2(3,3),Vector2(6,6)),Color(gold))
	draw_circle(here,6,Color.WHITE)
	draw_line(here,here+Vector2.UP.rotated(-g.actors.yaw)*14,Color.WHITE,3)

func _process(d):
	if mobile and mobile.visible:
		var drive=g.life.s.driving
		var titles=["Сигнал","Выйти","Тормоз","Фары","Телефон","Карта","II","Вид","Мотор","Рюкзак"] if drive else ["Дело","Авто","Прыжок","Бег","Телефон","Карта","II","Вид","Присесть","Рюкзак"]
		for i in 10: mobile.get_child(i).text=titles[i]
	ttl-=d
	queue_redraw()

func _draw():
	if not g: return
	var w=size.x
	var h=size.y
	if page!="":
		draw_rect(Rect2(Vector2.ZERO,size),Color("0a122736" if page=="home" else "0a122790"))
		if page=="home":
			card(Vector2(w-281,h-74),Vector2(255,47))
			txt(Vector2(w-255,h-43),"ПРИМОРСК   /   09:00",19,mint)
		elif page=="map":
			var p=Vector2((w-510)/2-282,h/2-137)
			card(p,Vector2(272,272))
			map_draw(p+Vector2(136,136),1.5)
	elif not hide_hud:
		var s=g.life.s
		card(Vector2(20,18),Vector2(342,97))
		txt(Vector2(38,49),"ДЕНЬ %d    %02d:%02d    %s"%[1+int(s.time/1440),int(s.time/60)%24,int(s.time)%60,"Дождь" if s.rain else "Ясно"],20,mint)
		for i in 5:
			var x=38+62*i
			txt(Vector2(x,78),["Жизнь","Еда","Вода","Силы","Бег"][i],14)
			draw_rect(Rect2(x,89,52,7),Color("43506a"))
			draw_rect(Rect2(x,89,.52*[s.hp,s.food,s.water,s.energy,s.stamina][i],7),Color(["ff7478","ffc359","6dc9ff",mint,"c3aaff"][i]))
		card(Vector2(w-286,18),Vector2(266,97))
		txt(Vector2(w-264,56),"%d руб."%s.cash,29,mint)
		txt(Vector2(w-264,91),"Заказов   %d     •     Ур. %d"%[s.done,1+int(s.done/3)],17)
		if s.gps>=0 and g.body().position.x<100:
			var to=g.life.point(s.gps)-g.body().position
			var angle=wrapf(atan2(-to.x,-to.z)-g.actors.yaw,-PI,PI)
			card(Vector2(w/2-180,18),Vector2(360,74))
			txt(Vector2(w/2,47),(("Заезд %.1f с"%s.timer) if s.race>=0 else ("Доставка" if s.job==s.gps else "Цель"))+"   /   "+g.life.data.places[s.gps][0],19,gold,true)
			txt(Vector2(w/2,75),"%d м   •   "%to.length()+("На месте" if to.length()<3 else ("Прямо" if abs(angle)<.3 else ("Налево" if angle>0 else "Направо"))),17,"ffffff",true)
			var center=Vector2(w/2,113)
			var tip=Vector2.UP.rotated(-angle)
			draw_colored_polygon([center+tip*14,center+tip.rotated(2.4)*12,center+tip.rotated(-2.4)*12],Color(gold))
		var mid=Vector2(119,h-118 if not touch else 224)
		card(mid-Vector2(99,99),Vector2(198,198))
		map_draw(mid,1.04)
		if touch:
			var o=origin if finger>=0 else Vector2(137,h-135)
			draw_circle(o,83,Color("14223c88"))
			draw_circle(o+stick*60,35,Color("ffffffaa"))
		if fps: txt(Vector2(32,138),str(Engine.get_frames_per_second())+" FPS",17,mint)
		var hint=g.hint()
		if hint!="":
			card(Vector2(w/2-225,h-115),Vector2(450,50))
			txt(Vector2(w/2,h-82),hint,19,mint,true)
		if not touch:
			txt_box("P  Телефон    M  Карта    I  Рюкзак    Esc  Меню",h-33)
		if s.driving:
			txt_box("%d км/ч    •    Бак %d%%    •    %s"%[abs(g.actors.speed)*3.6,s.fuel,"Мотор включён" if g.actors.engine else "Мотор выключен"],h-151)
	if ttl>0: txt_box(note,159 if page=="" else h-32)

func txt_box(t,y):
	card(Vector2(size.x/2-260,y-24),Vector2(520,43))
	txt(Vector2(size.x/2,y+5),t,18,"ffffff",true)
