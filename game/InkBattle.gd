extends RefCounted
# BS-03 A. All locations use the same design-space coordinates as Hud.pad.
const PALE=Color("fff1ce")
const GOLD=Color("efc37b")
const JADE=Color("89f5d5")
const RED=Color("bc3922")
const INK=Color("111717f5")
const SEALS=["壹","贰","叁"]
var u
var g
var finger=-1
var slot=-1
var held_id=-1
var previous=-1
var changed=-10.
var life=-1
var trail=0.
var hit=-10.
var cap=100

func setup(hud):
 u=hud;g=u.g

func tile(i):
 var center=Vector2(u.size.x*.5+(i-1)*84,u.size.y-75)
 return Rect2(center-Vector2(38,40),Vector2(76,80))

func clear_touch():
 finger=-1;slot=-1;held_id=-1

func available():
 return g.phone and not g.menu and not g.bag_open and not g.story.dev.visible and g.gearbag.can_change() and u.sword_id<0 and u.fire_id<0 and not g.tide.active() and not g.flow.busy()

func input(e):
 if not g.phone or finger<0:return false
 if e is InputEventScreenDrag and e.index==finger:
  if slot>=0 and not tile(slot).has_point(e.position):slot=-1
  return true
 if not e is InputEventScreenTouch or e.index!=finger:return false
 var target=slot;var id=held_id
 clear_touch()
 if e.pressed and not e.canceled:return false
 if not e.canceled and target>=0 and available() and tile(target).has_point(e.position) and g.gearbag.slots[target]==id and id>=0:
  g.gearbag.choose(target)
 return true

func press(e,i):
 if finger>=0 or not available():return
 finger=e.index;slot=i;held_id=g.gearbag.slots[i]

func diamond(center,r,c,border=Color.TRANSPARENT,weight=1.):
 var a=PackedVector2Array([center+Vector2.LEFT*r,center+Vector2.UP*r,center+Vector2.RIGHT*r,center+Vector2.DOWN*r])
 u.draw_colored_polygon(a,c)
 if border.a>0.:
  a.append(a[0]);u.draw_polyline(a,border,weight,true)

func stamp(p,label):
 u.draw_set_transform(p,-.08,Vector2.ONE)
 var r=Rect2(-11,-14,22,28)
 u.draw_rect(r,RED)
 u.draw_rect(r,Color("ffdba2"),false,1.,true)
 u.draw_string(u.brush_font,Vector2(-11,7),label,HORIZONTAL_ALIGNMENT_CENTER,22,19,PALE)
 u.draw_set_transform(Vector2.ZERO)

func roster():
 var phone=g.phone
 var p=Vector2(58,37 if phone else 47)
 var left=34.
 u.sky_wash()
 u.stroke(26,16,308,41,Color("081314a8"))
 u.portrait(p,.43 if phone else .54)
 var name=g.nickname.left(6)
 var x=89.
 var width=minf(135.,u.brush_font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x)
 u.script(name,x,p.y+7,22,PALE)
 u.script("Lv. "+str(g.level),x+width+12,p.y+6,16,GOLD,-1,false)
 u.draw_line(Vector2(289,p.y-10),Vector2(289,p.y+10),Color("b09b70a3"),1.)
 u.script("属性",292,p.y+6,17,PALE,54,phone)
 u.pad.append([Rect2(24,12,330,50 if phone else 64),"stats"])
 var y=204 if phone else 123
 u.stroke(28,y-22,328,30,Color("091117a8"))
 u.script(g.zone(),left,y,17,PALE)
 diamond(Vector2(140,y-6),3.7,JADE if g.online else GOLD)
 u.script("双人在线" if g.online else g.status,150,y,15,PALE,98,false)
 u.draw_line(Vector2(255,y-15),Vector2(255,y+3),u.RIM)
 u.script("全图" if phone else "Tab  全图",259,y,17,PALE,96,phone)
 u.pad.append([Rect2(256,y-30,104,48),"atlas"])

func partner():
 var y=175 if g.phone else 89
 var pos=Vector2(53,y-7)
 u.stroke(29,y-25,310,30,Color("0a1114aa"))
 u.draw_set_transform(pos,0.,Vector2.ONE*.46)
 u.fox_mask(Vector2.ZERO,true)
 u.draw_set_transform(Vector2.ZERO)
 u.script(g.partner.left(5),78,y,19,PALE)
 var max_life=100+10*floori(g.fight.points[1-int(g.phone)]/100.)
 var x=84+minf(98.,u.brush_font.get_string_size(g.partner.left(5),HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)
 u.meter("ally",x,y-12,98,6,float(g.partner_life)/max_life,JADE,Color("297c77"))
 u.script(str(g.partner_life)+" / "+str(max_life),x+108,y,15,PALE,-1,false)

func blood(x,y,w):
 var top=90+g.level*10
 var hp=clampi(g.life,0,top)
 if cap!=top or life<0 or hp>life or hp==0:
  trail=hp;hit=-10.
 elif hp<life:
  trail=maxf(life,lerpf(trail,life,clampf((g.clock-hit-.10)/.18,0.,1.)))
  hit=g.clock
 life=hp;cap=top
 var frac=float(hp)/cap
 var end=x+w*frac
 var delayed=lerpf(trail,hp,clampf((g.clock-hit-.10)/.18,0.,1.))
 u.stroke(x-5,y-4,w+18,22,Color("080d0efc"))
 u.draw_rect(Rect2(x,y,w,13),Color("241b18"))
 u.draw_line(Vector2(x,y-1),Vector2(x+w,y-1),GOLD,1.)
 u.draw_line(Vector2(x,y+13),Vector2(x+w,y+13),Color("a67851"),1.)
 if delayed>hp:u.draw_rect(Rect2(end,y,w*(delayed-hp)/cap,13),GOLD)
 if hp:
  u.draw_rect(Rect2(x,y,w*frac,13),Color("9a2319"))
  u.stroke(x,y,w*frac*.88,10,Color("ff5529"))
  u.draw_rect(Rect2(x,y,w*frac,4),Color("ff8a55"))
  u.draw_line(Vector2(x,y+1),Vector2(end,y+1),PALE,1.4)
  u.draw_line(Vector2(end+1,y-2),Vector2(end-2,y+14),PALE,1.6,true)
 for i in [1,2,3]:
  var t=x+w*i*.25
  u.draw_line(Vector2(t,y+13),Vector2(t+1,y+9),GOLD,1.,true)
 if frac<=.25 and hp>0:
  u.draw_polyline(PackedVector2Array([Vector2(x+w*.25-6,y-5),Vector2(x+w*.25,y+4),Vector2(x+w*.25+6,y-5)]),PALE,2.,true)
 u.draw_line(Vector2(x,y+21),Vector2(x+w,y+21),INK,3.)
 u.draw_line(Vector2(x,y+21),Vector2(x+w*(1. if g.level>=10 else g.xp%100/100.),y+21),GOLD,1.7)

func segments(x,y):
 var f=g.flow
 var amount=f.value()*.01
 var locked=f.locked
 u.script("练" if f.practice else "势",x,y+7,23,GOLD)
 for j in 3:
  var a=x+32+j*65
  var fill=clampf(amount+locked-j,0.,1.)
  var hot=clampf(f.filling()-j,0.,fill)
  var bounds=PackedVector2Array([Vector2(a,y-5),Vector2(a+58,y-5),Vector2(a+55,y+5),Vector2(a-3,y+5),Vector2(a,y-5)])
  u.draw_colored_polygon(bounds,INK)
  for phase in 2:
   var k=fill if not phase else hot
   if k<=0.:continue
   var b=a+56*k
   var tone=JADE if not phase else GOLD
   u.draw_colored_polygon(PackedVector2Array([Vector2(a+1,y-4),Vector2(b+1,y-4),Vector2(b-1,y+4),Vector2(a-1,y+4)]),tone.darkened(.32))
   u.draw_line(Vector2(a,y-2),Vector2(b,y-2),tone,4.)
  u.draw_polyline(bounds,GOLD,1.,true)
  diamond(Vector2(a+27,y),6,(GOLD if hot>=1. else JADE) if fill==1. else INK,INK,2.)
  diamond(Vector2(a+27,y),2.2,INK if fill==1. else GOLD)
 if f.protected(int(g.phone)):
  u.stroke(x+221,y-15,55,29,INK)
  u.script("无敌",x+219,y+6,18,JADE,54,false)

func player():
 var m=g.gearbag
 var x=35.
 var y=58. if g.phone else u.size.y-133.
 var c=Vector2(x+42,y+44)
 var held=m.current
 if previous!=held:changed=g.clock;previous=held
 var slot_index=m.slots.find(held)
 if slot_index<0:return
 u.stroke(x+24,y+1,322,88,Color("080f12b8"))
 u.stroke(x+42,y+18,293,51,Color("0a0e11bd"))
 u.mark(c,41.,INK,GOLD,-.5)
 u.draw_circle(c,37.,Color("1a1b19ee"),true,-1.,true)
 u.draw_arc(c,36.,0.,TAU,48,GOLD,1.,true)
 u.equip.icon(held,c,62.)
 stamp(c+Vector2(30,27),SEALS[slot_index])
 var a=x+93
 u.script(m.label(held),a,y+26,28,PALE)
 var low=g.life<=(90+g.level*10)*.25
 u.script(str(maxi(g.life,0)),a+100,y+25,24,Color("ff9a79") if low else PALE,58,false)
 u.script("/ "+str(90+g.level*10),a+161,y+25,18,PALE,-1,false)
 blood(a,y+36,236.)
 if g.gear==1:segments(a,y+79)
 elif g.gear==0 and g.tide.active():
  var n=clampf((g.clock-g.tide.hand[int(g.phone)].start)/g.tide.FULL,0.,1.)
  u.script("潮眼" if n>=1. else "蓄力",a,y+85,19,JADE)
  u.meter("tide",a+52,y+74,171,7,n,JADE,Color("287767"))
 else:
  u.script(("长按蓄力  ·  松手出杖" if g.gear==0 else "瞄准射击"),a,y+85,18,PALE)
 if g.phone:u.pad.append([Rect2(x,y+5,334,92),"stats"])

func rack(w,h):
 var m=g.gearbag
 var phone=g.phone
 var cx=w*.5 if phone else w-214.
 var y=h-(75 if phone else 91)
 for j in 3:
  var item=m.slots[j]
  var on=item==m.current
  var wait=item>=0 and m.pending==item
  var t=clampf((g.clock-changed)/.12,0.,1.)
  var r=(38.+5.*smoothstep(0.,1.,t)) if on else 35.
  var center=Vector2(cx+(j-1)*84,y)
  var edge=GOLD if on else Color("c8b89b") if item>=0 else Color("84785d")
  diamond(center,r+2,INK,INK,2.)
  diamond(center,r,Color("422419") if on else Color("11191be0"),edge,2. if on else 1.)
  diamond(center,r-5,Color("852f1ebd") if on else Color.TRANSPARENT,Color(edge,.7 if on else .4))
  if item>=0:u.equip.icon(item,center,62. if on else 50.)
  else:u.script("空",center.x-19,y+7,20,Color("c5bca7"),38)
  if on:diamond(center+Vector2(0,r+6),4.,GOLD)
  if wait or (finger>=0 and slot==j and item>=0):
   u.draw_polyline(PackedVector2Array([center+Vector2(-r,0),center+Vector2(0,-r),center+Vector2(r,0)]),JADE,3.,true)
  if phone:u.pad.append([tile(j),"rack"+str(j)])
  else:
   var label=center-Vector2(0,r+7)
   u.draw_circle(label,10.,INK)
   u.draw_arc(label,10.,0.,TAU,24,edge,1.,true)
   u.script(str(j+1),label.x-11,label.y+5,15,edge,22,false)
 if m.pending>=0 and not phone:u.script("切换中",cx-65,y-68,17,JADE,130,false)
 elif not phone and not g.hunt.show_bar() and not u.boss_visible() and g.action=="" and not g.flow.busy():
  u.script(["左键轻点  ·  长按蓄力","左轻  ·  右重  ·  长按左键蓄力","左键攻击"][g.gear],50,h-17,16,PALE,-1,false)
  u.script("Shift  疾跑      V  视角      Esc  菜单",cx-155,h-17,16,PALE,310,false)
