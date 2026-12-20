extends Node
signal message(t)
var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
var s
func reset(mode):
	s={"version":1,"mode":mode,"cash":[480,85,1000000,9999999][mode],"bank":0,"debt":0,"time":540.0,"food":90.0,"water":88.0,"energy":96.0,"hp":100.0,"stamina":100.0,"fuel":70.0,"model":0,"garage":[true,false,false],"tuned":[false,false,false],"health":100.0,"race":-1,"timer":0.0,"best":0.0,"bag":[1,1,0],"job":-1,"done":0,"gps":0,"outfit":0,"car":Vector3(2.4,0,14),"pos":Vector3(6,.05,15),"angle":0.0,"yaw":0.0,"driving":false,"friends":[0,0,0,0],"owned":mode==2,"business":false,"staff":false,"sofa":false,"rain":false,"earned":0,"shift":0,"deadline":0.0}
func point(i):
	var a=data.places[i]
	return Vector3(a[1],0,a[2])

func pay(cost):
	if s.mode==3: return true
	if s.cash<cost:
		message.emit("Недостаточно денег")
		return false
	s.cash-=cost
	return true

func tick(d):
	var before=int(s.time/60)
	s.time+=d*1.6
	if s.race>=0: s.timer+=d
	if int(s.time/60)!=before:
		var h=int(s.time/60)%24
		if h%4==0: s.rain=randf()<.28
		if s.business:
			var income=(85 if s.staff else 34)*(2 if s.rain else 1)
			s.bank+=income
			message.emit("Выручка кафе на счёте  +%d руб."%income)
		if h==0:
			s.debt=ceili(s.debt*1.05)
			if not s.owned and s.mode!=3:
				s.cash-=120
				message.emit("Аренда за сутки  −120 руб.")
	if s.mode==3: return
	var t=d*(2 if s.mode==1 else 1)
	s.food=maxf(0,s.food-.102*t)
	s.water=maxf(0,s.water-.14*t)
	s.energy=maxf(0,s.energy-.081*t)
	if minf(s.water,minf(s.energy,s.food))<=0:
		s.hp-=d
		if s.hp<=0:
			s.hp=75
			s.water=60
			s.energy=70
			s.food=60
			s.cash-=150
			message.emit("Помощь врача  −150 руб.")

func eat(i):
	if s.bag[i]<1: return
	var item=data.food[i]
	s.bag[i]-=1
	s.food=minf(100,s.food+item[2])
	s.water=minf(100,s.water+item[3])
	message.emit(item[0]+" • запасы сил пополнены")

func delivery():
	if s.job<0:
		s.job=[3,6,8,7,5,4,9][s.done%7]
		s.gps=s.job
		s.deadline=s.time+75
		message.emit("Посылка получена • бонус за скорость +80 руб.")
	else:
		var total=200+min(s.done,15)*12+(80 if s.time<=s.deadline else 0)
		s.cash+=total
		s.earned+=total
		s.done+=1
		s.job=-1
		s.gps=0
		message.emit("Доставлено!   +%d руб.   •   Заказов: %d"%[total,s.done])
