extends Node
# BS-04 A. Only the owner of the room resolves contact. The post never sends a combat request.
const GAIN={"L":[22],"LL":[26],"LLL":[42],"H":[34],"HL":[36],"HH":[52],"LH":[21,27],"LLH":[26,32],"LHL":[44],"HLH":[58],"LLHL":[26,34]}
const HOLD=.30
const DRAW=.20
const MARK=[0.,DRAW,.80,1.46]
const NET_GRACE=.125
const EPS=.000001
# Contact, radius or length, half-width (zero for a circle), level one power.
const BEATS=[[],[[.16,5.5,1.2,138]],[[.22,4.4,0.,110],[.60,5.6,0.,148]],[[.42,5.,0.,92],[1.05,7.,0.,115],[1.96,10.,2.4,230],[2.14,10.,0.,161]]]
var g
var fx=preload("BladeFx.gd").new()
var meter=[0,0]
var drill=0
var practice=false
var pending=false
var recognizing=false
var released=false
var charging=false
var pressed=0.
var tail_press=-1.
var delayed=false
var since=0.
var limit=0
var locked=0
var origin=Vector3.ZERO
var tier=0
var released_at=-1.
var serial=0
var peer_serial=0
var peer_arm=-1.
# A swing id identifies the actual cut, independently of any held press.
var swing=0
var peer_swing=0
var peer_form=""
var peer_until=-1.
var stopped=0
var stagger_until=-1.
var peer_since=-1.
var peer_lock=0
var peer_limit=0
var peer_job=[]
var last_cut=["",0,-10.]

func setup(game):
 g=game;add_child(fx);fx.setup(g)

func value():
 return drill if practice else meter[int(g.phone)]

func busy():
 return recognizing or pending or charging or tier>0 or tail_press>=0.

func held_time():
 return maxf(0.,g.clock-pressed)

func elapsed():
 return maxf(0.,g.clock-since) if charging else 0.

# Preserve the original anticipation poses while fitting the shorter first draw.
func pose_time():
 var t=elapsed()
 return minf(1.58,t*1.6 if t<DRAW else t+.12)

func filling():
 if not charging:return 0.
 if locked>=limit:return float(locked)
 var start=DRAW if locked==1 else MARK[locked]
 return locked+clampf(inverse_lerp(start,MARK[locked+1],elapsed()),0.,1.)

func ready():
 return g.connected and not g.paused and not g.joining and not g.menu and not g.talk.active and not g.story.choosing and not g.garden.wild.mill.choosing and g.life>0 and g.gear==1 and not g.backgrounded and not g.app_paused

# Eligibility is sampled once per physical press. A hit during an ordinary hold
# cannot turn it into a finisher. A possible long press never erases queued cuts.
func offer():
 if not ready() or g.dash>0. or g.gearbag.pending>=0:return false
 # During recovery only a new short tap may queue the next cut. A held
 # button must never inject a free light or restart the previous finisher.
 if tier>0 and g.FORMS[g.action][2]-g.age<=.35 and g.queued=="":
  tail_press=g.clock
  return true
 if busy():return false
 g.begin_press()
 serial=serial%9998+1
 limit=clampi(int(value()/100),0,3)
 recognizing=true;pressed=g.clock;released=false;delayed=false
 g.chain_end=maxf(g.chain_end,g.clock+HOLD) if g.chain!="" and g.chain_end>=g.clock else g.chain_end
 if limit>0:send(-1,limit)
 return true

func send(op,n=0):
 if not practice and g.phone and g.connected and g.online:
  g.fight.packet(29,op,n,g.yaw,serial)
  if op in [-1,1,3,4]:g.flush_edge()

func sample_hold():
 if recognizing and held_time()+EPS>=HOLD:
  if limit==0:
   cancel(false)
   g.say("势不足")
   return
  recognizing=false;pending=true
  if g.action!="" or g.queued!="":g.pressed_at=-1.
 if pending:
  if g.clock<stagger_until or g.queued!="" or (g.action!="" and (g.next_cut<90. or g.grip>0. or g.age<g.FORMS[g.action][1]+.145)):
   delayed=true;return
  if value()<100:cancel();return
  limit=mini(limit,int(value()/100))
  if g.action!="":g.prior_guard=g.link_pose(g.action,g.age,g.prior_guard,"C")
  elif g.pressed_at>=0.:g.prior_guard=g.sample_move(g.prime_form(),g.prime_age(),g.GUARD)
  else:g.prior_guard=g.GUARD
  g.pressed_at=-1.
  # Neither waiting nor pressing protects a swing. Protection starts with spend().
  since=g.clock if delayed else pressed+HOLD
  g.action="";g.chain="";g.grip=0.;g.step_push=0.
  pending=false;charging=true
  spend()
  send(1,limit)
 if not charging:return
 while not released and locked<limit and elapsed()+EPS>=MARK[locked+1]:
  spend()
  send(2,locked)
 if (released or locked==limit) and elapsed()+EPS>=DRAW:fire()

func spend():
 locked+=1
 if practice:drill-=100
 else:meter[int(g.phone)]-=100
 fx.sound(2,.84+locked*.13)

# No release edge was delivered for the previous press. It must never
# borrow time from the next one or cross a charge threshold on its own.
func lost_release():
 tail_press=-1.
 if recognizing:
  if ready():light()
  else:cancel()
 elif (pending or charging) and not released:
  released=true

func light():
 recognizing=false
 g.blade("L")
 g.pressed_at=-1.

func heavy():
 # The primary pointer owns its gesture. A second finger must not convert it.
 if not recognizing and not charging and not pending and tail_press<0.:g.blade("H")

func release():
 if tail_press>=0.:
  var tap=g.clock-tail_press+EPS<HOLD
  tail_press=-1.
  if tap and ready():g.blade("L")
  return
 if not recognizing and not pending and not charging:return
 if not ready():cancel();return
 if recognizing and held_time()+EPS<HOLD:
  light()
  return
 sample_hold()
 if pending or charging:
  released=true
  if charging and elapsed()+EPS>=DRAW:fire()

func cancel(notify=true):
 tail_press=-1.
 if busy():
  if notify and limit>0:send(4)
  g.release_attack=true;g.pressed_at=-1.
 if tier:g.action="";g.step_push=0.
 pending=false;recognizing=false;charging=false;released=false
 tier=0;locked=0;limit=0

func fire():
 send(3,locked)
 released_at=g.clock;tier=locked;locked=0
 g.prior_guard=g.sample_move("C",pose_time(),g.prior_guard)
 charging=false;released=false;g.release_attack=true
 g.chain="";g.action="F"+str(tier);g.age=0.;g.phase=0;g.grip=0.
 g.attack_dir=g.yaw;g.own.rotation.y=g.yaw+PI;origin=g.body.position
 g.slash_power=1.45
 g.supplies.stop()

# A distinct source of protection. Never truncate a dash, revive or rescue timer.
func protected(i):
 if i==int(g.phone):
  if practice or not ready():return false
  return charging or (tier>0 and g.clock+EPS<released_at+g.FORMS[g.action][2])
 if g.phone or not g.have or not g.online or g.fight.weapons[1]!=1:return false
 if peer_since>=0.:return g.clock<peer_since+MARK[peer_limit]+NET_GRACE
 return not peer_job.is_empty() and g.clock+EPS<peer_job[3]+g.FORMS["F"+str(peer_job[0])][2]

func can_dodge():
 match tier:
  1:return g.age+EPS>=.30
  2:return g.age+EPS>=.22
  3:return g.age+EPS<.24 or g.age+EPS>=2.36
 return true

func advance(dt):
 var was=g.age;g.age=g.clock-released_at;g.step_push=0.
 if tier==1:
  g.step_push=1.6*(smoothstep(.015,.175,g.age)-smoothstep(.015,.175,was))/dt
 var beats=BEATS[tier]
 while g.phase<beats.size() and g.age+EPS>=beats[g.phase][0]:
  var beat=beats[g.phase]
  g.phase+=1
  if practice:
   if covers(origin,g.attack_dir,g.POST,beat):g.strike_post(power(int(g.phone),beat))
  elif not g.phone:resolve(0,origin,g.attack_dir,beat)
 if g.age+EPS>=g.FORMS[g.action][2]:
  g.action="";tier=0;g.step_push=0.

func clear_peer():
 peer_since=-1.;peer_arm=-1.;peer_lock=0;peer_limit=0;peer_job.clear()

func reset_guest():
 peer_swing=0;peer_form="";peer_until=-1.;stopped=0
 meter[1]=0;peer_serial=0;clear_peer();last_cut=["",0,-10.]

func reset():
 reset_guest()
 meter[0]=0;drill=0;stagger_until=-1.
 cancel(false)

func down(i):
 meter[i]=0
 if i==int(g.phone):
  drill=0;stagger_until=-1.;cancel(false)
 elif i==1:
  clear_peer();peer_form="";stopped=peer_swing

# Run before either enemy tests damage on this physics frame.
func prepare():
 var at_post=g.body.position.distance_to(g.POST)<=8.5
 if practice!=at_post:
  cancel();drill=0;practice=at_post
 if g.life<=0:down(int(g.phone))
 if busy():
  if not ready():g.flush_input()
  else:sample_hold()
 if not g.phone:
  if not g.fight.health[1]:down(1)
  if g.fight.weapons[1]!=1:
   peer_form=""
   if peer_arm>=0. or peer_since>=0. or not peer_job.is_empty():clear_peer()
  if peer_since>=0. and not protected(1):
   clear_peer();sync(-1,peer_serial)
  elif peer_arm>=0. and g.clock-peer_arm>6.:clear_peer()

func advance_peer():
 if g.phone or peer_job.is_empty():return
 if not g.have or not g.online or g.fight.weapons[1]!=1 or not g.fight.health[1]:
  clear_peer();return
 var beats=BEATS[peer_job[0]]
 var t=g.clock-peer_job[3]
 while peer_job[4]<beats.size() and t+EPS>=beats[peer_job[4]][0]:
  resolve(1,peer_job[1],peer_job[2],beats[peer_job[4]])
  peer_job[4]+=1
 if t+EPS>=g.FORMS["F"+str(peer_job[0])][2]:clear_peer()


func heavy_form(key):
 return key=="LLL" or key.ends_with("H")

func start_swing(key,lead):
 swing=swing%9998+1
 if g.phone and not practice and g.connected and g.online:
  g.fight.packet(29,0,-1,g.CUT_NAMES.find(key)+lead,swing)
  g.flush_edge()

# Only the current action has armor. An H in the buffer grants none.
func armored(i):
 if i==int(g.phone):
  if g.gear==0:return g.tide.active()
  return g.gear==1 and (heavy_form(g.action) or charging or tier>0)
 if g.fight.weapons[i]==0:return not g.tide.hand[i].is_empty()
 return g.fight.weapons[i]==1 and g.clock<peer_until and heavy_form(peer_form)

# The room sends a reaction with the same hit that caused it. -1 means
# withstand, zero means normal push, a positive id breaks only that swing.
func reaction(i,breaker):
 if armored(i):return -1
 if not breaker:return 0
 if i==int(g.phone):
  return swing if g.gear==1 and GAIN.has(g.action) else 0
 if g.fight.weapons[1]==1 and peer_form!="" and g.clock<peer_until:
  stopped=peer_swing;peer_form=""
  return stopped
 return 0

func react(code):
 if code<0 or armored(int(g.phone)):return false
 if code>0 and g.gear==1 and code==swing and GAIN.has(g.action):
  g.action="";g.chain="";g.chain_end=-1.;g.phase=0;g.next_cut=99.
  g.queued="";g.head_expiry=-1.;g.grip=0.;g.step_push=0.
  g.release_attack=true
  if recognizing:cancel()
  if not pending:g.ui.cancel_blade(false)
  stagger_until=g.clock+.16
 return true

func cut(key,part,aim):
 fx.sound(0, .83 if g.slash_power>1. else 1.13)
 if practice or not g.fight.started:return
 if g.phone:
  g.fight.packet(29,0,g.CUT_NAMES.find(key)+part*.1,aim,g.hunt.generation if g.hunt.near(1) else 0)
 else:contact(0,key,part,aim)

func contact(i,key,part,aim):
 var f=g.fight
 var old=f.hp
 var wild=f.cast(i,0,aim,clampf(atan2(f.point(i).y+.82,1.82),-.1,.62),1,key)
 if old>f.hp or wild:
  if meter[i]<300:
   meter[i]=mini(300,meter[i]+GAIN[key][part-1])
   if i:sync()

func sync(status=0,id=0):
 g.fight.packet(29,meter[1]*.01,peer_lock,id,status)

# Ordered room frames carry a press id as well as the requested tier. The host
# independently checks the start, the available whole points and every debit.
func receive(kind,y,z,a,b):
 if kind!=29:return
 if g.phone:
  if g.life<=0:return
  if b<0 and roundi(a)==serial and not practice:
   cancel(false);g.ui.cancel_blade()
  var amount=clampi(roundi(y*100.),0,300)
  if not charging or practice:meter[1]=amount
  elif a==0:meter[1]=maxi(0,amount-locked*100)
  return
 if not g.have or not g.online or not g.fight.health[1]:return
 var op=roundi(y);var n=roundi(z);var id=roundi(b)
 if op==0 and z==-1:
  var index=floori(a)
  if g.fight.weapons[1]!=1 or id<=0 or id==peer_swing or index<0 or index>=g.CUT_NAMES.size():return
  var form=g.CUT_NAMES[index]
  if not GAIN.has(form):return
  peer_swing=id;peer_form=form;stopped=0
  peer_until=g.clock+g.FORMS[form][2]-clampf(a-index,0.,g.FORMS[form][1])
  return
 if op==0:
  if stopped>0 and peer_swing==stopped:return
  if g.fight.weapons[1]!=1 or not peer_job.is_empty() or peer_since>=0.:return
  var idx=floori(z);var part=roundi((z-idx)*10.)
  if idx<0 or idx>=g.CUT_NAMES.size():return
  var key=g.CUT_NAMES[idx]
  if not GAIN.has(key) or part<1 or part>GAIN[key].size():return
  if part==2 and (last_cut[0]!=key or last_cut[1]!=1 or g.clock-last_cut[2]>1.2):return
  last_cut=[key,part,g.clock]
  if roundi(b)!=(g.hunt.generation if g.hunt.near(1) else 0):return
  contact(1,key,part,a)
  return
 if op==-1:
  if id<=0 or id==peer_serial or n not in [1,2,3] or peer_since>=0. or not peer_job.is_empty():return
  if g.fight.weapons[1]!=1 or g.fpos.distance_to(g.POST)<=8.5:return
  peer_serial=id;peer_arm=g.clock;peer_limit=mini(n,int(meter[1]/100))
  return
 if id!=peer_serial or id<=0:return
 if op==4:
  var spent=peer_since>=0. or not peer_job.is_empty()
  clear_peer()
  if spent:sync(0,id)
  return
 if not peer_job.is_empty():return
 if op==1 and peer_since>=0.:return
 var valid=g.fight.weapons[1]==1 and g.fpos.distance_to(g.POST)>8.5
 if op==1:
  if valid and peer_arm>=0. and HOLD-NET_GRACE<=g.clock-peer_arm and g.clock-peer_arm<=6. and n>=1 and n<=peer_limit and meter[1]>=n*100:
   peer_arm=-1.;peer_form="";peer_since=g.clock;peer_lock=1;peer_limit=n
   meter[1]-=100;g.supplies.cancel(1)
   if g.story.worker==1 and g.story.work:g.story.cancel()
   return
 elif valid and peer_since>=0. and n>=1 and n<=peer_limit:
  var t=g.clock-peer_since
  if t<=MARK[peer_limit]+NET_GRACE and t+NET_GRACE>=MARK[n]:
   if op==2 and n==peer_lock+1 and meter[1]>=100:
    peer_lock=n;meter[1]-=100;return
   if op==3 and n==peer_lock:
    peer_job=[n,g.fpos,a,g.clock,0]
    peer_since=-1.;peer_lock=0;sync(1,id);return
 clear_peer();sync(-1,id)


func covers(src,yaw,p,beat):
 var v=(p-src).rotated(Vector3.UP,-yaw)
 if absf(v.y)>2.15:return false
 if beat[2]>0.:return -v.z>=-.001 and -v.z<=beat[1] and absf(v.x)<=beat[2]
 return v.x*v.x+v.z*v.z<=beat[1]*beat[1]

func power(i,beat):
 return roundi(beat[3]*g.fight.blade_damage(i)/46.)

func resolve(i,src,yaw,beat):
 var h=g.hunt;var f=g.fight
 if not f.health[i]:return
 var eye=src+Vector3.UP*.95
 var base=power(i,beat)
 var crab=Vector3(f.pos.x,-.05,f.pos.y)
 if f.hp>0 and covers(src,yaw,crab,beat) and h.clear_path(eye,crab):f.damage(i,base,1)
 if not h.active or h.result or h.depth>1.4 or not h.near(i) or (g.story.opening() and g.story.age<5.5):return
 var best=INF;var pick=-1;var spots=h.spots()
 for j in spots.size():
  if h.depth>.7 and j not in [2,5]:continue
  var p=spots[j][0];var d=eye.distance_to(p)-spots[j][1]
  if d<best and covers(src,yaw,p,beat) and h.clear_path(eye,p):
   pick=j;best=d
 if pick>=0:h.apply_hit(i,1,pick,false,base)

