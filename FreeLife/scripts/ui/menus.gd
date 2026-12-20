extends Node
var g
var u
const route=[3,9,5,8,1,0]

func link(t,id):
	u.opt(t,func(): show_page(id))
func show_page(id):
	var s=g.life.s
	var data=g.life.data
	match id:
		"home":
			u.open(id,"FREE LIFE",true)
			u.line("O P E N   C I T Y    /    ПРИМОРСК\n","ffc359",21)
			if not SaveManager.read().is_empty(): u.opt("Продолжить",g.start.bind(-1),true)
			u.opt("Новая игра",show_page.bind("modes"),true)
			link("Настройки","settings")
			link("Управление","help")
			link("Об игре","about")
			link("Загрузить игру","slots")
		"slots":
			u.open(id,"Сохранения")
			for slot in 4:
				var record=SaveManager.read(slot)
				var name="Авто" if slot==0 else "Слот %d"%slot
				if not record.is_empty():
					u.opt("%s    /    День %d    /    %d руб."%[name,1+int(record.time/1440),record.cash],g.start.bind(-1,slot))
					u.opt("Удалить • "+name,confirm_delete.bind(slot))
				if slot>0 and g.active:
					u.opt("Записать • "+name,func():
						if g.save_game(slot): show_page("slots")
						else: u.toast("Ошибка записи"))
		"modes":
			u.open(id,"Новая жизнь")
			u.line("Новая игра заменит автосохранение.\nВыберите стартовый капитал и сложность.")
			for i in 4: u.opt(data.modes[i]+"   /   "+["480 руб.","85 руб. • двойной расход","1 млн руб. + квартира","без затрат и голода"][i],g.start.bind(i),i==0)
		"about":
			u.open(id,"Свободный город")
			u.line("FREE LIFE: OPEN CITY\n\nНачните с доставки посылок. Накопите на квартиру, откройте кофейню и наймите бариста.\n\nКаждый игровой час кафе приносит доход. В дождь выручка удваивается. В полночь списывается аренда.\n\nПрогресс сохраняется в этом браузере каждые 2 минуты.")
		"settings":
			u.open(id,"Настройки")
			u.opt("Тени   /   "+("Вкл" if g.city.sun.shadow_enabled else "Выкл"),func():g.city.sun.shadow_enabled=not g.city.sun.shadow_enabled;show_page(id))
			u.opt("Сенсорные кнопки   /   "+("Вкл" if u.touch else "Выкл"),func():u.touch=not u.touch;show_page(id))
			u.opt("Звук   /   "+("Выкл" if AudioServer.is_bus_mute(0) else "Вкл"),func():AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0));show_page(id))
			u.opt("Обзор   /   ×%.1f"%u.sensitivity,func():u.sensitivity=.5 if u.sensitivity>=2 else u.sensitivity+.5;show_page(id))
			u.opt("Рендеринг   /   %d%%"%roundi(get_viewport().scaling_3d_scale*100),func():
				var vp=get_viewport()
				vp.scaling_3d_scale=1.0 if vp.scaling_3d_scale<.6 else vp.scaling_3d_scale-.25
				show_page(id))
			u.opt("Счётчик FPS   /   "+("Вкл" if u.fps else "Выкл"),func():u.fps=not u.fps;show_page(id))
			u.opt("Полный экран",func():
				var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
			save_settings()
		"help":
			u.open(id,"Управление")
			u.line("WASD   Ходьба и вождение\nЗажмите левую кнопку мыши для обзора\nShift   Бег       Ctrl   Присесть\nПробел   Прыжок или тормоз\nE   Действие на цветной площадке\nF   Войти в жёлтое авто или выйти\nV   Камера       X   Двигатель\nL   Фары       H   Сигнал\nP   Телефон       M   Карта       I   Рюкзак\n1–3   Еда       J   Работа       Tab   Навыки\nEsc   Пауза       F2   Интерфейс\n\nТелефон держите горизонтально. Слева — движение, справа — обзор. «Дело» у метки выполняет действие.")
		"pause":
			u.open(id,"Пауза")
			u.opt("Продолжить",u.close,true)
			u.opt("Сохранить",func():u.toast("Сохранено" if g.save_game() else "Ошибка записи"))
			link("Управление","help")
			link("Настройки","settings")
			link("Слоты сохранений","slots")
			u.opt("Сохранить и выйти",func():
				if g.save_game():
					g.active=false
					g.city.daylight(9,false)
					show_page("home")
				else: u.toast("Ошибка записи"))
		"phone":
			u.open(id,"Телефон   /   %d руб."%s.cash)
			var apps={"map":"Карта и GPS","auto":"Гараж и заезды","jobs":"Работа","bag":"Рюкзак","bank":"Банк","cafe":"Мой бизнес","stats":"Профиль","shop":"Доставка продуктов","settings":"Настройки","pause":"Пауза"}
			for k in apps: link(apps[k],k)
		"auto":
			u.open(id,"Гараж   /   %d руб."%s.cash)
			u.line("Бак %d%%    Состояние %d%%"%[s.fuel,s.health])
			if s.race>=0:
				u.opt("Прервать заезд",func():s.race=-1;s.gps=maxi(s.job,0);u.close())
			elif s.driving:
				u.opt("Заезд   /   6 точек • 45 секунд",func():s.timer=0;s.race=0;s.gps=route[0];u.close(),true)
				u.line("Проезжайте в радиусе 6 м от меток. Рекорд: "+("%.1f с"%s.best if s.best>0 else "ещё нет"))
			else:
				u.line("Для заезда сядьте в автомобиль.")
			for i in data.cars.size():
				var car=data.cars[i]
				var title=car[0]+"   /   %d км/ч"%(car[2]*3.6)
				if i==s.model: u.line(title+"   •   выбран")
				else: u.opt(title+("   /   Выбрать" if s.garage[i] else "   /   %d руб."%car[4]),func():
					if s.garage[i] or g.life.pay(car[4]):
						s.garage[i]=true
						s.model=i
						g.actors.model(i)
						show_page(id))
			if s.fuel<100: u.opt("Доставка 25% топлива   /   85 руб.",func():
				if g.life.pay(85): s.fuel=minf(100,s.fuel+25);show_page(id))
			u.opt("GPS   /   Мастерская",func():s.gps=5;u.close())
		"map":
			u.open(id,"Куда едем?")
			for i in data.places.size():
				u.opt("%s    /    %d м"%[data.places[i][0],g.body().position.distance_to(g.life.point(i))],func():s.gps=i;u.close(),s.gps==i)
			u.opt("Убрать цель",func():s.gps=-1;u.close())
		"jobs":
			u.open(id,"Курьер")
			var i=maxi(s.job,0)
			u.line("Доставок: %d     Заработано: %d руб.\n"%[s.done,s.earned]+("Возьмите посылку у пункта «Экспресс»." if i==0 else "Отнесите посылку в пункт «%s». До окончания бонуса: %d мин."%[data.places[i][0],maxf(0,s.deadline-s.time)]))
			u.opt("Показать цель",func():s.gps=i;u.close(),true)
			u.line("Подработка на месте")
			for j in [3,5,8]: u.opt(["Бариста","Механик","Оператор"][[3,5,8].find(j)]+"   /   "+data.places[j][0],func():s.gps=j;u.close())
		"stats":
			u.open(id,"Профиль")
			u.line("%s\n\nКурьер   •   уровень %d\nЗаказы   %d\nДоход от доставки   %d руб.\nСмены   %d\nКвартира   %s"%[data.modes[s.mode],1+int(s.done/3),s.done,s.earned,s.shift,"своя" if s.owned else "аренда 120 руб./сутки"])
		"bag","shop","store":
			var bag=id=="bag"
			u.open(id,("Рюкзак" if bag else "Продукты")+"   /   %d руб."%s.cash)
			u.line("Сытость %d    Вода %d    Энергия %d"%[s.food,s.water,s.energy])
			for i in 3:
				var a=data.food[i]
				var cost=int(a[1])+(30 if id=="shop" else 0)
				if bag and s.bag[i]==0: continue
				u.opt(a[0]+("   × %d   /   Использовать"%s.bag[i] if bag else "   /   %d руб."%cost),func():
					if bag: g.life.eat(i)
					elif g.life.pay(cost): s.bag[i]+=1
					show_page(id))
			link("Купить с доставкой","shop") if bag else link("Открыть рюкзак","bag")
		"bank":
			u.open(id,"Банк")
			u.line("При себе %d руб.     Счёт %d руб.\nДолг %d руб.   /   5%% за сутки"%[s.cash,s.bank,s.debt])
			if s.cash>=100: u.opt("Внести 100 руб.",func():s.cash-=100;s.bank+=100;show_page(id))
			if s.bank>0: u.opt("Снять всё",func():s.cash+=s.bank;s.bank=0;show_page(id))
			if s.debt==0: u.opt("Взять кредит 1 000 руб.",func():s.cash+=1000;s.debt=1000;show_page(id))
			else: u.opt("Погасить долг",func():
				if g.life.pay(s.debt): s.debt=0
				show_page(id))
		"cafe":
			u.open(id,"Кофейня")
			u.line("Прибыль на счёт каждый час. В дождь доход удваивается.")
			if not s.business: u.opt("Купить кафе   /   2 500 руб.",func():
				if g.life.pay(2500): s.business=true
				show_page(id))
			elif not s.staff: u.opt("Нанять бариста   /   950 руб.",func():
				if g.life.pay(950): s.staff=true
				show_page(id))
			if s.business: u.line("Доход: %d руб./ч"%(85 if s.staff else 34))
		"flat":
			u.open(id,"Квартира")
			var inside=g.body().position.x>100
			u.opt("Выйти на улицу" if inside else "Войти",func():
				g.actors.hero.position=(g.life.point(2) if inside else g.street.room+Vector3(0,0,3))+Vector3.UP*.1
				g.actors.yaw=0
				u.close(),true)
			u.opt("Спать 8 часов",func():
				for i in 480: g.life.tick(.625)
				s.energy=100
				if s.sofa: s.hp=100
				u.close())
			u.opt("Сменить одежду",func():s.outfit=(s.outfit+1)%5;g.actors.dress(data.colors[s.outfit]);u.close())
			if not s.owned: u.opt("Выкупить   /   4 000 руб.",func():
				if g.life.pay(4000): s.owned=true
				show_page(id))
			if not s.sofa: u.opt("Диван   /   500 руб. • здоровье после сна",func():
				if g.life.pay(500): s.sofa=true
				show_page(id))

func place(i):
	var s=g.life.s
	if i in [1,2,4]:
		show_page({1:"store",2:"flat",4:"bank"}[i])
		return
	u.open("place",g.life.data.places[i][0])
	if i==3: link("Бизнес","cafe")
	if i==5:
		if g.actors.car.position.distance_to(g.body().position)>10: u.line("Для ремонта подгоните автомобиль ближе.")
		else:
			if s.health<100: u.opt("Ремонт   /   150 руб.",func():
				if g.life.pay(150): s.health=100;u.close())
			if not s.tuned[s.model]: u.opt("Тюнинг +20% скорости   /   700 руб.",func():
				if g.life.pay(700): s.tuned[s.model]=true;u.close())
	if i in [3,5,8]:
		shift(i,0)
	if i==6: u.opt("Лечение   /   90 руб.",func():
		if g.life.pay(90): s.hp=100;u.close())
	if i==7: u.opt("Новый образ   /   60 руб.",func():
		if g.life.pay(60): s.outfit=(s.outfit+1)%5;g.actors.dress(g.life.data.colors[s.outfit]);u.close())
	if i==9: u.opt("Заполнить бак   /   120 руб.",func():
		if g.actors.car.position.distance_to(g.body().position)>9: u.toast("Подгоните машину ближе")
		elif g.life.pay(120): s.fuel=100;u.close())

func shift(i,n):
	var actions={3:["Смолоть зерно","Сварить кофе","Добавить молоко"],5:["Поднять авто","Заменить масло","Опустить авто"],8:["Открыть заявку","Проверить данные","Отправить ответ"]}[i]
	u.line("Смена   /   шаг %d из 3\nВыберите действие по порядку."%(n+1))
	var options=actions.duplicate()
	options.shuffle()
	for t in options:
		u.opt(t,func():
			if t!=actions[n]: u.toast("Ошибка • смена прервана");u.close()
			elif n<2: u.open("shift","Смена");shift(i,n+1)
			else:
				var s=g.life.s
				for j in 60: g.life.tick(.625)
				s.shift+=1
				s.cash+=135
				u.close()
				u.toast("Смена завершена   +135 руб."))

func confirm_delete(slot):
	u.open("delete","Удалить запись?")
	u.line("Будут удалены запись и её резервная копия.")
	u.opt("Удалить",func():SaveManager.erase(slot);show_page("slots"))
	u.opt("Отмена",show_page.bind("slots"),true)

func save_settings():
	var cfg=ConfigFile.new()
	cfg.set_value("video","shadows",g.city.sun.shadow_enabled)
	cfg.set_value("video","scale",get_viewport().scaling_3d_scale)
	cfg.set_value("video","fps",u.fps)
	cfg.set_value("controls","touch",u.touch)
	cfg.set_value("controls","look",u.sensitivity)
	cfg.set_value("audio","mute",AudioServer.is_bus_mute(0))
	cfg.save("user://settings.cfg")

func load_settings():
	var cfg=ConfigFile.new()
	if cfg.load("user://settings.cfg")!=OK: return
	g.city.sun.shadow_enabled=cfg.get_value("video","shadows",false)
	get_viewport().scaling_3d_scale=cfg.get_value("video","scale",1.0)
	u.fps=cfg.get_value("video","fps",false)
	u.touch=cfg.get_value("controls","touch",u.touch)
	u.sensitivity=cfg.get_value("controls","look",1.0)
	AudioServer.set_bus_mute(0,cfg.get_value("audio","mute",false))
