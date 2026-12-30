extends Node
# Host chapter phases. Only the transition into DINNER unlocks normal respawns.
enum {ASK,POOL,SHELL,BUILD,FIRE,ROAST,BREACH,BATTLE,DINNER}
enum {ACCEPT=1,HAND,RECOVER,PLACE,LOAD,TURN,SERVE,AGAIN,ABORT}
const DUR=[0.,0.,1.8,1.6,2.1,1.,.65,.7,1.]
const LABEL=["","接下委托","敲开蟹钳","捡起蟹钳","搭建篝火","架上蟹钳","翻烤","取烤蟹肉","再烤一只"]
const BANK=Vector2(0.,46.55)
const STAND=Vector2(5.09,-1.38)
const LOOSE=Vector2(4.93,.07)
const PLOTS=[Vector2(-1.55,46.45),BANK,Vector2(1.55,46.45)]
var dev=preload("ChapterDebug.gd").new()
var g
var bag
var f
var me=0
var phase=ASK
var data
var started=false
var site=1
var spin=0
var origin
var ready_at=0.
var age=0.
var work=0
var worker=0
var began=0.
var ticket=0
var payer=0
var anchor=Vector2.ZERO
var choosing=false
var preview=1
var facing=0
var refresh=0.
var peer=0
var prize=false
var extra=false
var recovery=false
var awaiting=false
var other_has=false
var props=preload("SupperSet.gd").new()
var spoken=-1
var map_target=Vector2.ZERO
var next_hint=0.
var title=""
var idle=0.
var reset_due=false
var speech_time=-20.

func setup(game):
 g=game;me=int(g.phone);bag=g.bamboo;f=g.supplies
 if not f.initialized:return
 origin=g.talk.actor.position
 if not bag.data.has("supper"):
  bag.data.supper={"phase":ASK,"site":1,"spin":0,"due":{},"paid":{},"tx":0,"host":0,"last":0,"extra":0,"fallback":false}
 data=bag.data.supper
 if not me:
  phase=data.phase;site=data.site;spin=data.spin
  if phase==BREACH:phase=BATTLE;data.phase=phase
  if phase==SHELL:data.fallback=bag.data.totals[6]<=0
  if phase==BATTLE:reset_due=true
  prize=data.due.has(0) or data.extra==-1
  extra=data.extra!=0
  recovery=data.fallback
  bag.save()
 add_child(props);props.setup(g,self)
 actor_place()

func point(p):
 return Vector3(p.x,g.height_at(p.x,p.y),p.y)

func actor_place():
 if not data:return
 var actor=g.talk.actor
 if phase==DINNER and not g.talk.active:
  actor.position=origin;actor.rotation.y=PI-.21
 else:
  actor.position=point(STAND);actor.rotation.y=.07
  if phase>=BUILD and phase<DINNER and (not g.talk.active or actor.position.x<4.8):
   actor.position=Vector3(4.69,.032,-1.38);actor.rotation.y=-PI*.48

func key(i):
 return bag.guest if i else 0

func in_range(i,p,d):
 return g.fight.flat(i).distance_to(p)<=d and absf(g.fight.point(i).y-g.height_at(p.x,p.y))<1.45

func need_claw():
 return phase==SHELL and bag.data.totals[6]<1

func can_pay():
 return bag.data.totals[0]>=2 and bag.data.totals[1]>=1

func build_error(i,j):
 if not in_range(i,PLOTS[j],2.5):return "靠近预览位置"
 for who in 2:
  if who!=me and not g.have:continue
  if g.fight.flat(who).distance_to(PLOTS[j])<.7:return "落位有人，请退一步"
 if i==me and not can_pay() and not data.tx:return "还缺青竹段或竹叶"
 return ""

func op():
 if not started or awaiting or work or g.menu or g.talk.active or g.life<=0 or g.paused or f.jobs[me]>=0 or g.hunt.context(me)!="":return 0
 if phase==SHELL and recovery and need_claw() and in_range(me,LOOSE,1.35):return RECOVER
 if phase==BUILD and in_range(me,BANK,3.8):return PLACE
 if not in_range(me,PLOTS[site],1.8):return 0
 if phase==FIRE:return LOAD
 if phase==ROAST and age>=3.:return TURN
 if phase==DINNER:
  if prize and (not extra or age>=3.):return SERVE
  if not extra and not prize and bag.data.totals[6]>0:return AGAIN
 return 0

func interact():
 var cmd=op()
 if not cmd:return false
 if cmd==PLACE and not choosing:
  choosing=true;preview=1;facing=0
  for j in [1,0,2]:
   if build_error(me,j)=="":preview=j;break
  g.hold=false;g.ui.reset_move();g.flush_input()
  return true
 if cmd==SERVE and bag.data.totals[11]>=6:g.say("烤蟹肉已满，留在火边");return true
 if cmd==PLACE:
  var reason=build_error(me,preview)
  if reason!="":g.say(reason);return true
  choosing=false
 request(cmd)
 return true

func request(cmd):
 if not started or work or g.paused or g.life<=0 or f.jobs[me]>=0:return
 if me and not bag.host:g.say("等待伙伴同步");return
 var code=preview*8+facing if cmd==PLACE else 0
 if me:
  if data.tx or awaiting:return
  data.last=data.last%9998+1
  if cmd==PLACE:
   if not can_pay():return
   # Reserve only the guest's local bamboo. The host remembers the winning ticket.
   data.tx=data.last;data.host=bag.host
   bag.data.totals[0]-=2;bag.data.totals[1]-=1
   if not bag.save():settle(false);return
  awaiting=true;ready_at=g.clock+3.
  g.fight.packet(18,cmd*.1,phase,code,data.last)
 else:accept(0,cmd,code,0)

func settle(ok):
 if not data.tx:return
 if not ok:
  bag.data.totals[0]+=2;bag.data.totals[1]+=1
 data.tx=0;data.host=0;bag.save()

func send_state():
 if me or not g.online or not bag.guest:return
 var id=bag.guest
 dev.sync(self)
 var bits=int(data.due.has(id) or data.extra==(id if id else -1))+2*int(extra)+4*int(recovery)+8*int(bag.data.totals[6]>0)
 g.fight.packet(19,phase*.1,(site*8+spin)*.1,minf(90.,age),bits)
 g.fight.packet(20,work*.1,worker,(preview*8+facing)*10.+clampf(g.clock-began,0.,3.) if work else 0.,data.paid.get(id,0))
 refresh=g.clock+1.

func receive(k,y,z,a,b):
 if not data:return
 if not me:
  if k!=18 or not bag.guest or not g.have:return
  var cmd=roundi(y*10.)
  if cmd==ABORT:
   if worker==1 and work and ticket==int(b):cancel()
  elif int(z)==phase and cmd>=ACCEPT and cmd<=AGAIN and int(b)>0 and int(b)<=9998:
   accept(1,cmd,int(a),int(b))
  send_state()
  if cmd!=ABORT:g.fight.packet(18,0,phase,int(worker==1 and work==cmd and ticket==int(b)),b)
  return
 if k==18:
  if int(b)==data.last:
   awaiting=false
   if data.tx==int(b) and not a:settle(false)
  return
 if k==19:
  var n=roundi(y*10.);var p=roundi(z*10.)
  if n<0 or n>DINNER or p<0 or p>=24:return
  phase=n;site=p/8;spin=p%8;age=a;started=true
  prize=bool(int(b)&1);extra=bool(int(b)&2);recovery=bool(int(b)&4);other_has=bool(int(b)&8)
  if phase!=BUILD:choosing=false
  actor_place()
 elif k==20:
  var task=roundi(y*10.)
  if task<0 or task>AGAIN:return
  var code=int(a)/10
  if task==PLACE:choosing=false
  if task and code>=0 and code<24:preview=code/8;facing=code%8
  if task!=work or int(z)!=worker:anchor=g.fight.flat(me)
  work=task;worker=int(z);began=g.clock-fposmod(a,10.)
  if data.tx and data.host==bag.host and phase>=FIRE:settle(data.tx==int(b))
  if not awaiting and data.tx and bag.host and (not work or worker!=me):settle(false)
  if worker==me and work:awaiting=false

func valid(i,cmd,plot):
 if not g.fight.health[i] or g.paused or f.jobs[i]>=0:return false
 var id=key(i)
 if cmd==ACCEPT:return phase==ASK and in_range(i,STAND,2.25)
 if cmd==HAND:return phase==SHELL and in_range(i,STAND,2.25) and f.stock(i).totals[6]>0
 if cmd==RECOVER:return phase==SHELL and recovery and in_range(i,LOOSE,1.55) and not f.stock(i).totals[6]
 if cmd==PLACE:return phase==BUILD and plot>=0 and plot<3 and build_error(i,plot)==""
 if not in_range(i,PLOTS[site],1.97):return false
 if cmd==LOAD:return phase==FIRE
 if cmd==TURN:return phase==ROAST and age>=3.
 if phase!=DINNER:return false
 if cmd==SERVE:return (data.due.has(id) or data.extra==(id if id else -1)) and (not extra or age>=3.) and f.stock(i).totals[11]<6
 return cmd==AGAIN and not extra and not data.due.has(id) and f.stock(i).totals[6]>0

func accept(i,cmd,code,tx):
 if work or code<0 or code>=24 or not valid(i,cmd,code/8):return
 if cmd==ACCEPT:advance(POOL);return
 work=cmd;worker=i;payer=key(i);ticket=tx;began=g.clock;anchor=g.fight.flat(i)
 if cmd==PLACE:preview=code/8;facing=code%8;choosing=false
 send_state()

func cancel():
 choosing=false
 if not work:return
 if me:
  if worker==me:
   work=0;g.fight.packet(18,ABORT*.1,phase,0,data.last)
  return
 work=0;send_state()

func interrupt():
 choosing=false
 if worker==me and work and work!=HAND:cancel()

func disconnect_peer():
 if not data:return
 choosing=false;awaiting=false;peer=0;other_has=false
 if me:started=false;work=0
 else:
  started=false;work=0

func advance(n):
 phase=n;data.phase=n;age=0.;work=0;choosing=false;next_hint=0.
 if phase==SHELL:recovery=false
 if phase>=BUILD:recovery=false
 data.fallback=recovery
 if phase==DINNER:
  data.due[0]=true;prize=true
  if bag.guest and g.have:data.due[bag.guest]=true
 bag.save();actor_place();send_state()

func finish():
 var i=worker;var cmd=work;work=0
 match cmd:
  HAND,AGAIN:
   f.stock(i).totals[6]-=1
   if cmd==HAND:advance(BUILD)
   else:
    data.extra=payer if payer else -1;extra=true;prize=i==0 or data.due.has(0);age=0.
    bag.save()
   if i:f.balance(6)
  PLACE:
   if i:data.paid[payer]=ticket
   else:bag.data.totals[0]-=2;bag.data.totals[1]-=1
   site=preview;spin=facing;data.site=site;data.spin=spin
   advance(FIRE)
  RECOVER:
   recovery=false;data.fallback=false;f.grant(i,6)
  LOAD:advance(ROAST)
  TURN:advance(BREACH);spawn_beast(true)
  SERVE:
   if data.extra==(payer if payer else -1):extra=false;data.extra=0
   else:data.due.erase(payer)
   prize=data.due.has(0) or data.extra==-1
   f.grant(i,11)
 send_state()

func crab_down():
 if data and phase<=POOL:advance(SHELL)

func cleared():
 return data!=null and phase>=SHELL and phase<DINNER

func spawn_beast(intro):
 var h=g.hunt
 h.reset_body(h.generation%9000+1);h.site=1;h.target=1;h.face=PI
 h.pos=Vector2(0.,56.) if intro else Vector2(0.,49.)
 h.change("sniff" if intro else "walk")
 if not intro:h.engage()
 h.sync()

func opening():
 return data!=null and phase==BREACH

func beast_frame(h):
 var launch=smoothstep(3.43,5.02,age)
 h.pos=Vector2(0.,56.).lerp(Vector2(0.,51.35),launch)
 h.face=PI
 h.depth=lerpf(2.4,1.07,smoothstep(.9,2.71,age))*(1.-smoothstep(3.58,4.76,age))
 h.age=age
 if age>=5.5 and not me and not h.combat:h.engage()

func step(dt):
 if not data or not g.fight.started or not g.connected:return
 if not me and not started:
  started=true
  if cleared() and g.fight.hp>0:g.fight.hp=0;g.fight.rest=0.;g.fight.display()
 if not started:return
 age+=dt
 if choosing and (g.menu or g.life<=0 or not in_range(me,BANK,4.)):choosing=false
 if work and worker==me and (g.menu or g.hurt>.01 or g.life<=0 or g.air>.02 or g.move_input().length()>.1):interrupt()
 if me:
  if awaiting and g.clock>=ready_at:awaiting=false
  if data.tx and bag.host and data.host!=bag.host:settle(false)
 else:
  if g.have and bag.guest and (g.clock>=refresh or peer!=bag.guest):
   peer=bag.guest;send_state()
  if phase==SHELL:
   other_has=g.have and bag.guest!=0 and f.stock(1).totals[6]>0
   var missing=not other_has and need_claw() and g.fight.rest<=0.
   if missing!=recovery:recovery=missing;data.fallback=missing;bag.save();send_state()
  if work:
   if (worker and (not g.have or payer!=bag.guest)) or not valid(worker,work,preview) or g.fight.flat(worker).distance_to(anchor)>.38:cancel()
   elif g.clock-began>=DUR[work]-.00001:finish()
  if phase==BREACH and age>=6.7:
   advance(BATTLE);g.hunt.change("walk")
  if phase==BATTLE:
   if not g.hunt.active:reset_due=true
   if reset_due:
    for i in 2:
     if g.hunt.present(i) and g.fight.health[i] and g.hunt.player(i).distance_to(BANK)<12.:
      spawn_beast(false);reset_due=false;idle=0.;break
   elif not g.hunt.result:
    var near=false
    for i in 2:
     if g.hunt.present(i) and g.fight.health[i] and g.hunt.player(i).distance_to(g.hunt.pos)<26.:near=true
    idle=0. if near else idle+dt
    if idle>10.:g.hunt.depart();reset_due=true
 bag.data.totals[12]=int(phase in [BUILD,FIRE])
 if not g.talk.active:actor_place()
 if g.clock>=next_hint:
  next_hint=g.clock+.25;hint()
 props.show_frame(dt)


func dialogue(t):
 speech_time=-20.;spoken=phase
 if phase==DINNER:
  if not data.get("epilogue",false):
   t.lines=["我在池里都闻见了。","给我留了一口没？"]
   t.choices=["差点让它抢了。","我想去高地。","回头见。"]
  else:spoken=-1
  return
 t.choices=["我去试试。","我想去高地。","待会儿来。"]
 if phase<=POOL:
  t.lines=["我想泡个温泉，蟹却占了池。","能帮我把它请出去吗？"]
 elif phase==SHELL:
  t.lines=["刚才那声响是你干的？","让我瞧瞧那只大钳子。"]
  t.choices[0]="交鬼蟹钳 ×1" if not need_claw() else "去哪儿找？"
 else:
  t.lines=["朱桥边有块干石滩。","劈两段竹，垫把叶子生火。"]
  t.choices[0]="你不一起吃？"

func reply(t,index):
 if spoken<0 or index==1:return false
 if index==2:t.lines=["成，回头见。",""];return true
 if spoken!=phase:t.lines=["你伙伴已经在办啦。","一起去吧。"];return true
 match phase:
  ASK,POOL:
   if phase==ASK:request(ACCEPT)
   t.lines=["大钳子别丢，拿回来！","沿着壳缝剥两回就成。"]
  SHELL:
   if need_claw():t.lines=["快叫你伙伴来。","我来帮忙敲个缝儿。"] if other_has else ["沿着壳缝再剥一次。","沉下去就到池边捡。"]
   elif work:t.lines=["一只就够了！","我正敲呢。"]
   else:
    request(HAND)
    t.lines=["整只烤，壳要崩。","给你敲条缝儿。"]
    t.actor.beat_times=[.8,1.12];t.actor.beat_clock=0.;t.actor.beat_index=0
    speech_time=g.clock
  DINNER:
   data.epilogue=true;bag.save()
   t.lines=["好险，好险。","下回我多带双筷子。"]
  _:t.lines=["我等这池热水等半天了！","你们趁热吃吧。"]
 return true

func second_line(t):
 if spoken==SHELL and t.reply==0 and speech_time>0.:
  if work==HAND or awaiting:return true
  speech_time=-20.
  if phase!=BUILD:return false
  t.lines=["青竹两段，竹叶一把。","去朱桥边生火，烤香翻面。"]
  t.age=0.;t.skip=false;return true
 return false

func hint():
 title="";map_target=BANK
 match phase:
  ASK:title="与池边的阿榫交谈";map_target=STAND
  POOL:title="赶走赤汤鬼蟹";map_target=g.fight.pos
  SHELL:
   if not need_claw():title="带鬼蟹钳去找阿榫";map_target=STAND
   elif other_has:title="伙伴拿到了钳子，去见阿榫";map_target=STAND
   elif recovery:title="拾取池边的蟹钳";map_target=LOOSE
   else:title="长按剥取 · 第二次得蟹钳";map_target=g.fight.pos
  BUILD:
   if can_pay():title="朱桥西岸 · 搭建篝火"
   else:
    title="砍竹  青竹 %d/2  竹叶 %d/1"%[mini(2,bag.data.totals[0]),mini(1,bag.data.totals[1])]
    var best=INF
    for tree in bag.stems:
     if tree.hp<=0:continue
     var d=tree.p.distance_to(g.body.position)
     if d<best:map_target=Vector2(tree.p.x,tree.p.z);best=d
  FIRE:title="架上敲裂的蟹钳";map_target=PLOTS[site]
  ROAST:title="等油珠冒出来" if age<3. else "翻一面，烤到金黄";map_target=PLOTS[site]
  BREACH:title="水里有动静……";map_target=Vector2(0.,52.)
  BATTLE:title="讨伐或引渡渡苇兽";map_target=g.hunt.pos if g.hunt.active else BANK
  DINNER:
   if prize:title="回篝火旁取烤蟹肉";map_target=PLOTS[site]

func button(ui,x,y,w,label,code,on=true):
 var r=Rect2(x,y,w,57)
 ui.rect(r,Color("123931ee") if on else Color("311f13ed"),10,ui.JADE if on else ui.gold)
 ui.script(label,x,y+36,20,ui.PAPER,w,false)
 ui.pad.push_front([r,"story"+str(code)])

func press(code):
 if code==0:interact()
 elif choosing:
  match code:
   1:preview=posmod(preview-1,3)
   2:preview=(preview+1)%3
   3:facing=(facing+1)%8
   4:choosing=false

func input(e):
 if not choosing:return false
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_ESCAPE:choosing=false
   KEY_A,KEY_LEFT:press(1)
   KEY_D,KEY_RIGHT:press(2)
   KEY_E,KEY_ENTER:press(0)
   KEY_R:press(3)
  return true
 if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
  facing=posmod(facing+(1 if e.button_index==4 else -1),8);return true
 return false

func draw(ui,w,h,mobile):
 if not started or not data or g.paused or g.life<=0:return
 var cx=w*.5
 if title!="" and not choosing:
  var target=point(map_target)+Vector3.UP*1.5
  var r=g.fight.flat(me).distance_to(map_target)
  var x=30.;var y=200. if g.have else 167.
  ui.rect(Rect2(x,y,302,41),Color("0c1c22d6"),8)
  var d=map_target-g.fight.flat(me)
  var angle=atan2(d.x,-d.y)+g.yaw
  ui.draw_set_transform(Vector2(x+21,y+20),angle,Vector2.ONE)
  ui.draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(-7,7),Vector2(0,4),Vector2(7,7)]),ui.gold)
  ui.draw_set_transform(Vector2.ZERO)
  ui.script(title,x+40,y+27,17,ui.PAPER,-1,false)
  ui.script("%dm"%ceili(r),x+247,y+27,16,ui.gold,52,false)
  if r>2.6 and r<26. and phase not in [POOL,BATTLE,BREACH] and not g.cam.is_position_behind(target):
   var v=g.cam.unproject_position(target)
   if v.y>160. and v.y<h-166.:ui.mark(v,9,ui.gold,ui.PAPER,PI*.25)
 if phase==BREACH and age>1.15 and age<5.2:
  var shore=Vector3(0.,1.,51.)
  if g.cam.is_position_behind(shore) or not Rect2(0,0,w,h).has_point(g.cam.unproject_position(shore)):
   ui.script("河岸有动静  ›" if g.cam.global_basis.x.dot(shore-g.cam.position)>0 else "‹  河岸有动静",cx-155,h-172,21,ui.gold,310,false)
 if choosing:
  var reason=build_error(me,preview)
  var y=h-233.
  ui.rect(Rect2(cx-249,y-50,498,121),Color("09191be8"),12)
  ui.script(("青竹段 ×2   竹叶 ×1    ·    落位 %d/3"%(preview+1)) if reason=="" else reason,cx-240,y-17,20,ui.gold,480,false)
  if mobile:
   button(ui,cx-235,y,66,"左",1);button(ui,cx-163,y,66,"右",2)
   button(ui,cx-91,y,96,"旋转",3);button(ui,cx+11,y,112,"搭建",0,reason=="");button(ui,cx+129,y,106,"取消",4,false)
  else:ui.script("A / D 换位    滚轮旋转    E 搭建    Esc 取消",cx-246,y+34,19,ui.PAPER,492,false)
  return
 if work and work!=HAND and (worker==me or g.fight.flat(me).distance_to(g.fight.flat(worker))<6.):
  ui.rect(Rect2(cx-147,h-169,294,60),Color("0b1f22ec"),10,ui.RIM)
  ui.script(("伙伴 · " if worker!=me else "")+LABEL[work],cx-141,h-138,20,ui.PAPER,282,false)
  ui.meter("supper",cx-128,h-127,256,7,clampf((g.clock-began)/DUR[work],0.,1.),ui.JADE,Color("417060"))
  return
 var action=op()
 if action:
  var text=LABEL[action]
  if action==SERVE and bag.data.totals[11]>=6:text="烤蟹肉已满"
  if action==PLACE:text="建造篝火"
  button(ui,cx-122,h-174,244,("" if mobile else "E    ")+text,0)

func pose(k,unit):
 if not work or worker!=(me if k==0 else 1-me):return
 var t=clampf((g.clock-began)/DUR[work],0.,1.)
 var dst=STAND if work==HAND else (LOOSE if work==RECOVER else PLOTS[preview if work==PLACE else site])
 var diff=dst-g.fight.flat(worker)
 var lean=smoothstep(0.,.2,t)*(1.-smoothstep(.84,1.,t))
 unit.rotation.y=lerp_angle(unit.rotation.y,atan2(diff.x,diff.y),lean)
 for n in g.tools[k]:n.hide()
 if not k:
  g.hand_blade.hide();g.sleeve.hide()
  for w in g.near_range:g.near_range[w].hide()
 unit.chest.position.y-=lean*(.19 if work in [PLACE,RECOVER] else .05)
 unit.chest.rotation.x+=lean*.28
 unit.arm.rotation=Vector3(-lean*(1.33+.34*sin(TAU*t*2.)),0.,.15)
 unit.offhand.rotation=Vector3(-lean*1.26,0.,-.15)


func actor_animation():
 if not data:return
 var a=g.talk.actor
 if not a.visible:return
 if work==HAND:
  var t=g.clock-began
  var hit=exp(-pow((t-.8)*13.,2.))+exp(-pow((t-1.12)*14.,2.))
  a.hammer.rotation=Vector3(-1.97+hit*1.12,.27,-.26)
  a.hand.rotation.x=-1.35
 elif phase>=BUILD and phase<DINNER and not g.talk.active:
  a.foot.rotation.x=1.16
 else:a.foot.rotation.x=0.

