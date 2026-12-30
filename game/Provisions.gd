extends Node
var chapter=preload("Supper.gd").new()
const EDIBLE=[3,4,11]
const EATING=[0,1,6]
func food_id(c):return 11 if c==6 else c+3
# Job indices 0/1 = eating, 2/3 = gathering, 4/5 = instant pickup.
const NAMES=["三色团子","清茶","赤汤蟹壳","鬼蟹钳","温泉珠","渡苇鳞","苇尾鳍","潮心石","烤蟹肉","敲裂的蟹钳"]
const TIME=[2.2,.9,1.6,1.6,0.,0.,2.6]
const HEAL=[35,15,0,0,0,0,45]
const SPEED=[.75,.90,1.,1.,1.,1.,.7]
const PLACES=[Vector2(19.,42.47),Vector2(15.8,42.47)]
var g
var bag
var me=0
var jobs=[-1,-1]
var since=[0.,0.]
var anchors=[Vector2.ZERO,Vector2.ZERO]
var remaining=[0,0]
var taken=[{},{}]
var held=false
var touch=-1
var renew=0.
var lease=0.
var serial=0
var seen=-1
var partner=0
var wait_until=0.
var next_sync=0.
var recording=-1
var prefs
var hidden={}
var props=[]
var last_sound=-1
var flash_id=-1
var flash=""
var flash_end=0.
var initialized=false

func setup(game):
 g=game;bag=g.bamboo;me=int(g.phone)
 if bag.path=="":return
 while bag.data.totals.size()<13:bag.data.totals.append(0)
 if not bag.data.has("provisions"):
  bag.data.provisions={"slots":[-1,-1],"keys":[KEY_4,KEY_5],"guests":{},"cool":[0.,0.,0.,0.,0.,0.]}
 prefs=bag.data.provisions
 for unit in [g.own,g.pal,g.cam]:props.append(make_props(unit))
 initialized=true
 bag.save()

func stock(i):
 if not i:return bag.data
 var id=bag.guest
 if not prefs.guests.has(id):
  prefs.guests[id]={"totals":[0,0,0,0,0,0,0,0,0,0,0],"cool":[0.,0.,0.,0.,0.,0.]}
 while prefs.guests[id].totals.size()<13:prefs.guests[id].totals.append(0)
 return prefs.guests[id]

func timers(i):
 return prefs.cool if i==me else stock(i).cool

func reset():
 jobs=[-1,-1];held=false;touch=-1;partner=0;seen=-1;wait_until=0.;recording=-1
 if me:remaining=[0,0]

func cap(i):
 return 100+10*floori(g.fight.points[i]/100.)

func slow():
 return SPEED[jobs[me]] if jobs[me] in EATING else 1.

func pickup(i):
 var p=g.fight.flat(i)
 for j in 2:
  var v=PLACES[j]-p
  if v.y<0. and absf(v.x)<1.65 and Vector2(maxf(0.,absf(v.x)-.84),v.y).length()<=1.6 and (i!=me or v.normalized().dot(Vector2(-sin(g.yaw),-cos(g.yaw)))>.22):return j
 return -1

func new_body(j):
 taken[j].clear();remaining[j]=3
 if initialized:send_left()

func left(i,j):
 return remaining[j] if me else 3-taken[j].get(bag.guest if i else 0,0)

func send_left():
 if not me and bag.guest:g.fight.packet(17,left(1,0),left(1,1),0,0)

func close_to(i,j):
 var p=g.fight.flat(i)
 if j==0:return not g.fight.hp and g.fight.rest>0. and g.fight.rest<=29.2 and p.distance_to(g.fight.pos)<=2.2
 var h=g.hunt
 if not h.active or h.result!=1 or h.age<1.2 or h.age>=60.:return false
 for volume in h.hull:
  var c=volume[0]
  if p.distance_to(Vector2(c.x,c.z))<=volume[1]+1.8:return true
 return p.distance_to(h.pos)<3.2

func context():
 if not initialized or not g.fight.started or g.life<=0 or g.hunt.context(me)!="":return -1
 for j in 2:
  if left(me,j)>0 and close_to(me,j):return j+2
 var p=pickup(me)
 return p+4 if p>=0 else -1

func interact():
 var c=context()
 if c<0:return false
 if c<4:held=true
 request(c)
 return true

func feedback(s,id=-1):
 flash_id=id
 flash=s;flash_end=g.clock+1.65

func bind_item(slot,id):
 if id not in EDIBLE:return
 if prefs.slots[1-slot]==id:prefs.slots[1-slot]=prefs.slots[slot]
 prefs.slots[slot]=id
 bag.save();bag.sound(3)

func changed(id,n):
 if n>0:
  if id in EDIBLE and id not in prefs.slots and -1 in prefs.slots:prefs.slots[prefs.slots.find(-1)]=id
  feedback(NAMES[id-3]+"  +"+str(n),id);bag.sound(2)
 bag.save()

func grant(i,id):
 var book=stock(i)
 book.totals[id]+=1
 if i:
  bag.save();balance(id)
 else:changed(id,1)

func release_rewards():
 if not initialized or me:return
 for i in 2:
  if i and (not g.have or not bag.guest):continue
  grant(i,8);grant(i,9)
  if not i:feedback("引渡完成 · 渡苇鳞 +1   苇尾鳍 +1")

func balance(id):
 g.fight.packet(15,id*.1,0,mini(9999,stock(1).totals[id]/10000),stock(1).totals[id]%10000)

func send_cool(j):
 var t=timers(1);var now=Time.get_unix_time_from_system()
 g.fight.packet(16,j,clampf(t[j*3]-now,0.,60.)*.1,clampf(t[j*3+1]-now,0.,60.),clampf(t[j*3+2]-now,0.,60.))

func snapshot():
 for id in range(3,12):balance(id)
 for j in 2:send_cool(j)
 send_left()
 for i in 2:announce(i)

func announce(i,bonus=0):
 if g.online:g.fight.packet(14,i,jobs[i]+1,clampf(g.clock-since[i],0.,3.) if jobs[i]>=0 else 0.,bonus)

func cancel(i):
 if jobs[i]<0:return
 jobs[i]=-1
 if i==me:
  held=false;feedback("已中断")
 if me:
  if i==me:g.fight.packet(13,0,0,serial,0)
 else:announce(i)

func stop():
 held=false
 if jobs[me]>=0:cancel(me)

func request(c):
 if not initialized or not g.connected or g.paused or not g.fight.started or g.life<=0 or jobs[me]>=0 or g.clock<wait_until:return
 if g.hunt.held or g.talk.active:return
 if g.action!="" or g.dash>0. or g.air>.01 or g.hold or g.priming():return
 if c<0 or c>6 or g.story.choosing or (g.story.work and g.story.worker==me):return
 if c in EATING:
  if g.life>=cap(me):feedback("生命已满");return
  if bag.data.totals[food_id(c)]<=0:feedback("食物已用完");return
  if g.bag_open:g.bag()
 if c in [4,5] and bag.data.totals[c-1]>=6:feedback("携带已满");return
 if c in [4,5] and not spare(me,c-4):feedback("正在补货");return
 if me:
  if not bag.host:feedback("等待背包同步");return
  serial=serial%9998+1
  wait_until=g.clock+.28
  if c not in [4,5]:begin(me,c)
  g.fight.packet(13,0,c+1,serial,0)
 else:accept(0,c)

func spare(i,j):
 var t=timers(i)
 for a in 3:
  if t[3*j+a]<=Time.get_unix_time_from_system():return true
 return false

func begin(i,c):
 jobs[i]=c;since[i]=g.clock;anchors[i]=g.fight.flat(i)
 if i==me:last_sound=-1

func accept(i,c):
 if (g.story.work and i==g.story.worker) or jobs[i]>=0 or not g.fight.health[i] or g.paused or (i and g.hunt.hold_until>g.clock):return
 var book=stock(i)
 if c in [4,5]:
  var j=c-4
  if pickup(i)!=j or book.totals[j+3]>=6:return
  var t=timers(i)
  for a in 3:
   if t[j*3+a]<=Time.get_unix_time_from_system():
    t[j*3+a]=Time.get_unix_time_from_system()+60.
    grant(i,j+3)
    if i:send_cool(j)
    return
  return
 if c in EATING:
  if not book.totals[food_id(c)] or g.fight.health[i]>=cap(i):return
 elif not close_to(i,c-2) or left(i,c-2)<=0:return
 begin(i,c);announce(i)

# Ordered relay, only the host mutates counts. Guest receives absolute balances.
func receive(k,y,z,a,b):
 if not initialized:return
 if not me:
  if k!=13 or not bag.guest or not g.have:return
  if partner!=bag.guest:join_guest()
  if int(z)==0:
   if int(a)==seen:cancel(1)
   return
  if int(z)==8:
   if int(a)==seen:lease=g.clock+.55
   return
  if int(a)<1 or int(a)>9998 or int(z) not in [1,2,3,4,5,6,7]:return
  if seen>=0 and (int(a)<=seen and not (seen>9900 and int(a)<100)):return
  seen=int(a);lease=g.clock+.55
  accept(1,int(z)-1)
  if jobs[1]<0:announce(1)
  return
 if k==14 and int(y) in [0,1] and int(z) in [0,1,2,3,4,7]:
  var i=int(y);var c=int(z)-1
  if c>=0:
   if i==me and jobs[i]!=c:return
   if jobs[i]!=c:begin(i,c)
   since[i]=g.clock-a
  else:
   if i==me and jobs[i]>=0 and not b and g.clock-since[i]<TIME[jobs[i]]-.15:feedback("已中断")
   jobs[i]=-1
   if i==me:
    held=false
    if b>0:feedback("生命  +"+str(int(b)))
 if k==15:
  var id=roundi(y*10.)
  if id<3 or id>11:return
  var n=int(a)*10000+int(b)
  var diff=n-bag.data.totals[id]
  if diff:
   bag.data.totals[id]=n;changed(id,diff)
 if k==16 and int(y) in [0,1]:
  for j in 3:prefs.cool[3*int(y)+j]=Time.get_unix_time_from_system()+[z*10.,a,b][j]
 if k==17:remaining=[clampi(int(y),0,3),clampi(int(z),0,3)]

func join_guest():
 partner=bag.guest;seen=-1;jobs[1]=-1;snapshot()

func finish(i,c):
 var overrun=maxf(0.,g.clock-since[i]-TIME[c])
 jobs[i]=-1
 var bonus=0
 if c in EATING:
  var book=stock(i)
  bonus=mini(HEAL[c],cap(i)-g.fight.health[i])
  if bonus>0 and book.totals[food_id(c)]>0:
   book.totals[food_id(c)]-=1;bag.save()
   g.fight.health[i]+=bonus;g.fight.sync_team()
   if i:balance(food_id(c))
   else:feedback("生命  +"+str(bonus));bag.sound(2)
 else:
  var j=c-2
  var n=3-left(i,j)
  var rare=randf()<(.4 if j and g.hunt.broken else .2)
  taken[j][bag.guest if i else 0]=n+1
  grant(i,5+3*j+([0,1,int(rare)*2][n]))
  send_left()
  if n<2 and (held if not i else lease>g.clock):
   begin(i,c);since[i]-=minf(.05,overrun)
  elif i==me:held=false
 announce(i,bonus)

func update_stall():
 var now=Time.get_unix_time_from_system()
 for j in 6:
  var off=prefs.cool[j]>now
  if hidden.get(j,false)==off:continue
  hidden[j]=off
  for part in g.garden.wild.servings[j]:
   var batch=part[0];var slot=part[1]
   var pose=part[2] if not off else Transform3D(Basis.from_scale(Vector3.ONE*.001),Vector3.DOWN*12.)
   if batch.colored:batch.items[slot][0]=pose
   else:batch.items[slot]=pose
   if batch.node.multimesh:batch.node.multimesh.set_instance_transform(slot,pose)

func step():
 if not initialized or not g.fight.started:return
 if not me and bag.guest and g.have and partner!=bag.guest:join_guest()
 if g.clock>=next_sync:
  next_sync=g.clock+.15;update_stall()
 if jobs[me] in [2,3]:
  if not held or g.menu or g.move_input().length()>.08:stop()
  elif me and g.clock>=renew:
   g.fight.packet(13,0,8,serial,0);renew=g.clock+.13
 if jobs[me]>=0:
  var c=jobs[me];var t=g.clock-since[me]
  var beat=(int(t>=.48)+int(t>=1.10)+int(t>=1.78)) if c==0 else (int(t>=.38) if c==1 else int(t>=.43)+int(t>=1.01))
  if beat>0 and beat!=last_sound:
   last_sound=beat;bag.sound(0 if c in [2,3] else 3)
 if me:return
 for i in 2:
  var c=jobs[i]
  if c<0:continue
  if not g.fight.health[i] or (i and (not g.have or not bag.guest)):
   cancel(i);continue
  if c in [2,3] and ((i and g.clock>lease) or not close_to(i,c-2) or g.fight.flat(i).distance_to(anchors[i])>.24):
   cancel(i);continue
  if g.clock-since[i]+.00001>=TIME[c]:finish(i,c)

func make_props(parent):
 var list=[]
 for j in 4:
  var node=Node3D.new();parent.add_child(node);node.hide();list.append(node)
  if j==0:
   g.rod(node,Vector3.DOWN*.065,Vector3.UP*.221,.009,g.garden.material("dba358"))
   for a in 3:g.bead(node,Vector3.UP*(.087+.069*a),.038,g.garden.material(["84bb62","fff3dc","f598a0"][a]))
  elif j==1:
   g.rod(node,Vector3.UP*.029,Vector3.UP*.133,.059,g.garden.material("bbdbce"),1.32)
   g.rod(node,Vector3.UP*.133,Vector3.UP*.136,.069,g.garden.material("778e34"))
  elif j==3:
   for a in 3:
    var meat=g.bead(node,Vector3(.0,.077+.037*a,0.),.056,g.garden.material("ffb272" if a==0 else "fff0ca"))
    meat.scale.x*=1.4;meat.rotation.z=.3
  else:
   g.rod(node,Vector3.BACK*-.07,Vector3.BACK*.092,.021,g.garden.material("73422c"))
   g.garden.box(Vector3(0,0,.17),Vector3(.017,.052,.18),g.garden.material("c4ddd9","",.25),node)
   g.rod(node,Vector3.BACK*.074,Vector3.BACK*.1,.037,g.garden.material("edb654"))
  if parent==g.cam:
   g.bead(node,Vector3.ZERO,.073,g.garden.material("f2bd80"))
   g.rod(node,Vector3.ZERO,Vector3(.14,-.21,.16),.071,g.garden.material("235766"),1.25)
 return list

func pose(k,unit):
 if not initialized:return
 var i=me if not k else 1-me
 var c=jobs[i]
 var prop=3 if c==6 else mini(2,c)
 for j in 4:
  props[k][j].visible=c>=0 and j==prop
  if not k:props[2][j].visible=g.first_person and props[k][j].visible
 if c<0:return
 for n in g.tools[k]:n.hide()
 if not k:
  g.hand_blade.hide()
  for w in g.near_range:g.near_range[w].hide()
 var t=g.clock-since[i]
 var u=clampf(t/TIME[c],0.,1.)
 var lift=smoothstep(0.,.18,u)*(1.-smoothstep(.8,1.,u))
 var bite=sin(6.*PI*u)
 var hand=Vector3(.225,-.096,.25)
 var angles=Vector3.ZERO
 if c in EATING:
  var eaten=int(t>.48)+int(t>1.1)+int(t>1.78)
  hand=hand.lerp(Vector3(.074,(.013+.061*eaten+.011*bite) if not c else .134,.381),lift)
  angles=Vector3(-.12 if c==0 else -.58*lift,0.,.28*lift)
  unit.head.rotation.x+=lift*(.085+.036*bite if not c else -.11)
  if c==0:
   for a in 3:
    props[k][0].get_child(a+1).visible=a<3-eaten
    if not k:props[2][0].get_child(a+1).visible=a<3-eaten
 else:
  var dst=g.fight.pos if c==2 else g.hunt.pos
  var d=dst-g.fight.flat(i)
  unit.rotation.y=lerp_angle(unit.rotation.y,atan2(d.x,d.y),smoothstep(0.,.25,t))
  unit.chest.position+=Vector3(0,-.132,.04)*lift
  unit.chest.rotation.x+=.48*lift
  unit.head.rotation.x+=.16*lift
  hand=Vector3(.17,-.173+.042*bite,.25+.072*bite)
  angles.x=.5+.29*bite
 var dir=hand-Vector3(unit.arm.position.x,0,0)
 unit.arm.basis=Basis(Quaternion(Vector3.DOWN,dir.normalized())).scaled_local(Vector3(1.,dir.length()/.232,1.))
 var item=props[k][prop]
 item.global_transform=Transform3D(unit.global_basis*Basis.from_euler(angles),unit.arm.to_global(Vector3.DOWN*.232))
 if not k and g.first_person:
  var fp=props[2][prop]
  fp.position=Vector3(.255,-.259,-.535).lerp(Vector3(.086,-.185,-.17) if c in EATING else Vector3(.126,-.225,-.45-.068*bite),lift)
  fp.rotation=Vector3(-angles.x,PI,-angles.z)
  fp.scale=Vector3.ONE*.78
