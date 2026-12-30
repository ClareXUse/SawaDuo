extends RefCounted
# The PC owns combat. The existing room forwards six-number p frames.
# Reserve x >= 12 for events, remap movement to 8.6..10.5 (outside old aggro).
const HOME=Vector2(1.25,.2)
const SPELLS=["shot","nova","dash"]
var g
var pos=HOME
var face=0.
const MAX_HP=1400
const DODGE_TIME=.36
var hp=MAX_HP
var combo=0
var wind=0.
var rest=0.
var guard=false
var focus=-1
var side=1
var recovery_length=0.
# Legs of a shallow loop in clear water. Only the PC selects the patrol heading.
const ROUTE=[Vector2(.12,.52),Vector2(-1.43,-.17),Vector2(-.61,-1.46),Vector2(1.44,-.92),Vector2(1.87,.76),Vector2(.34,1.62),Vector2(-1.21,1.08),HOME]
var leg=0
var pause_left=.24
var pace=0.
var patrol_time=0.

func patrol(dt):
 patrol_time+=dt
 var dst=ROUTE[leg]
 var v=dst-pos
 if pause_left>0.:
  pause_left=maxf(0.,pause_left-dt)
  face=rotate_toward(face,.68*sin(patrol_time*2.15),dt*1.6)
  return
 if v.length()<.045:
  pause_left=[.39,.72,.25,.54][leg%4]
  leg=(leg+1)%ROUTE.size();pace=0.
  return
 var desired=clampf(v.y*.38,-.52,.52)+.23*sin(patrol_time*1.87)
 face=rotate_toward(face,desired,dt*1.63)
 pace=move_toward(pace,minf(.82+.14*sin(patrol_time*2.4),sqrt(3.8*v.length())),dt*2.5)
 pos=pos.move_toward(dst,pace*dt)

var health=[100,100]
var points=[0,0]
var downs=[0.,0.]
var immune=[0.,0.]
var ready=[{},{}]
var shots=[]
# Guest extrapolates only the rendered position between snapshots.
var sample_time=-1.
var velocity=Vector2.ZERO

func render_pos():
 if not g.phone or not hp or wind>0.:return pos
 return pos+velocity*clampf(g.clock-sample_time,0.,.085)
var next_sync=0.
var next_team=0.
var started=false
var total=0
var weapons=[0,0]

func init(game,msg):
 g=game
 weapons=msg[6].duplicate()
 weapons[int(g.phone)]=g.gearbag.scene(int(weapons[int(g.phone)]))
 g.partner=msg[4][1-int(g.phone)]
 for k in 2:
  for j in 3:g.tools[k][j].visible=j==int(weapons[int(g.phone) if k==0 else 1-int(g.phone)])
 g.gear=int(weapons[int(g.phone)])
 if started:return
 started=true
 total=g.kills if g.handoff else int(msg[3])
 for i in 2:
  points[i]=int(msg[5][i]);health[i]=int(msg[1][i])
  if i==int(g.phone) and g.handoff:points[i]=g.xp;health[i]=g.life
  if not health[i]:downs[i]=g.clock+3.
 if not g.phone:
  if g.handoff and g.sock.has_meta("pool_team"):
   var saved=g.sock.get_meta("pool_team")
   health=saved[0];points=saved[1]
  show_team()
  display()
 g.say("赤汤鬼蟹已出现在露天汤池")

func packet(kind,y,z,a,b):
 if g.online:g.send(["p",12.+kind*.1,y,z,a,b])

func read_frame(msg):
 if not started:return
 var kind=roundi((msg[1]-12.)*10.)
 var y=msg[2];var z=msg[3];var a=msg[4];var b=msg[5]
 if g.story.dev.filter_frame(g,kind,y,z,a,b):return
 if kind in [18,19,20]:g.story.receive(kind,y,z,a,b);return
 if kind==29 and y< -1.1:g.tide.receive(y,z,a,b);return
 if kind==29:g.flow.receive(kind,y,z,a,b);return
 if kind>=13 and kind<=17:g.supplies.receive(kind,y,z,a,b);return
 if kind>=21:g.hunt.receive(kind,y,z,a,b);return
 if kind>=6:
  g.bamboo.receive(kind,y,z,a,b);return
 if not g.phone:
  if kind==2 and g.have and not g.paused and int(y) in [0,1,2] and int(z) in [0,1,2]:
   if int(y)==2 or not g.hunt.near(1):cast(1,int(y),a,b,int(z))
  return
 match kind:
  0:
   # Keep the complete state below the legacy relay limit of 10000.
   var packed_state=roundi(b*10000.)
   var flags=packed_state/1000
   if hp==0 and (flags>>4)>0:g.say("赤汤鬼蟹已刷新")
   var incoming=Vector2(y*2.,z)
   var elapsed=g.clock-sample_time
   velocity=Vector2.ZERO
   if hp and (flags>>4)>0 and sample_time>=0. and elapsed>=.035 and elapsed<.25:
    velocity=((incoming-pos)/elapsed).limit_length(2.12)
   sample_time=g.clock
   pos=incoming
   hp=flags>>4;combo=flags&3;guard=bool(flags&4)
   wind=(packed_state%1000)*.001
   if hp==0:rest=a
   else:face=a
   display()
  1:
   health=[roundi(y*100.),roundi(z*100.)]
   var packed=roundi(a*100.)
   points=[packed/1000,packed%1000]
   total=int(b);show_team(roundi((b-total)*10.))
  3:
   if flat(0).distance_squared_to(flat(1))<1225.:visual(int(y),int(z),a,b)
  4:
   if flat(1).y<27.:g.hit_enemy(["hit",int(y),0,int(a),int(z)-1])
  5:
   wind=0.;display()
   g.handle(["claw",int(y),pos.x,pos.y,a])
   if z>0 and g.flow.react(roundi(b)):push(1)

func display():
 g.stats=[[pos.x,pos.y,hp,wind>0,wind,face,combo,guard]]

func show_team(rescued=0):
 for k in 2:
  if health[k]<=0:g.flow.down(k)
 if not g.phone:g.sock.set_meta("pool_team",[health,points])
 var i=int(g.phone)
 if health[i]<g.life:
  g.hurt=.26;g.ui.equip.interrupted()
 if g.life==0 and health[i]>0:
  if rescued&(1<<i):g.say("伙伴扶你站了起来")
  else:g.spawn();g.say("已在木廊复活")
 if total>g.kills and not g.first_sync:g.say("击退赤汤鬼蟹")
 g.first_sync=false;g.kills=total
 g.life=health[i];g.partner_life=health[1-i];g.xp=points[i]
 var before=g.level
 g.level=1+floori(g.xp/100.)
 if g.level>before:g.say("升级   Lv. "+str(g.level))

func sync_team(rescued=0):
 show_team(rescued)
 packet(1,health[0]*.01,health[1]*.01,(points[0]*1000+points[1])*.01,total+rescued*.1)
 next_team=g.clock+.55

func point(i):
 return g.body.position if i==int(g.phone) else g.fpos

func flat(i):
 var v=point(i)
 return Vector2(v.x,v.z)

func push(_i):
 g.knockback=(g.body.position-Vector3(pos.x,g.body.position.y,pos.y)).normalized()*6.

func damage(i,amount,source_weapon=-1):
 if hp<=0:return
 if guard:amount=maxi(1,int(amount)/2)
 hp=maxi(0,hp-amount)
 g.hit_enemy(["hit",i,0,amount,source_weapon]);packet(4,i,source_weapon+1,amount,0)
 next_sync=0.
 if hp:return
 wind=0.;guard=false;rest=30.;shots.clear();g.supplies.new_body(0);g.story.crab_down()
 total+=1
 for j in 2:
  if j and not g.online:continue
  var old=floori(points[j]/100.)
  points[j]=mini(900,points[j]+40)
  var tier=floori(points[j]/100.)
  if health[j]:health[j]=100+10*tier if tier>old else mini(100+10*tier,health[j]+(12 if j==i else 0))
 sync_team()

func overlaps(p):
 if p.distance_to(pos)<=4.09:return true
 for hand in g.crab.claws:
  var world=hand.global_position
  if p.distance_to(Vector2(world.x,world.z))<=3.86:return true
 return false

func request(spell,yaw,pitch):
 if not started:return
 var id=SPELLS.find(spell)
 if g.phone:
  if not g.online:return
  if g.hunt.near(1):
   packet(28,id+g.hunt.generation*.0001,g.gear,yaw,pitch)
   g.hunt.show_cast(1,id,yaw,pitch,g.gear)
  else:
   packet(2,id,g.gear,yaw,pitch)
   visual(1,id+3*g.gear,yaw,pitch)
 else:cast(0,id,yaw,pitch,g.gear)

func aim_at(i,weapon,yaw,pitch):
 var v=pos-flat(i)
 var forward=Vector2(-sin(yaw),-cos(yaw))
 var front=forward.dot(v)
 var r=v.length()
 return hp>0 and r<[10.5,2.65,13.][weapon] and front>-.12 and absf(forward.cross(v))<[.79,1.85,.68][weapon]+.09*r and absf(point(i).y+.82-tan(pitch)*front)<1.2+.12*r

func visual(i,tag,yaw,pitch):
 var id=tag%3;var weapon=tag/3
 if id!=0 or weapon==1:
  g.fx(["fx",i,SPELLS[id],yaw,pitch]);return
 var src=point(i)+Vector3.UP*.91
 var dst=Vector3(pos.x,.385,pos.y) if aim_at(i,weapon,yaw,pitch) else src+Vector3.FORWARD.rotated(Vector3.UP,yaw)*[10.5,0.,13.][weapon]-Vector3.UP*sin(pitch)*5.
 var duration=maxf(.15,Vector2(dst.x-src.x,dst.z-src.z).length()/(17. if weapon==2 else 12.))
 g.projectile(["bolt",i,[src.x,src.y,src.z],[dst.x,dst.y,dst.z],duration,weapon])

func blade_damage(i):return 46+3*floori(points[i]/100.)

func cast(i,id,yaw,pitch,w,form=""):
 if not health[i] or g.clock<ready[i].get(id,0.):return
 if g.story.worker==i and g.story.work:g.story.cancel()
 g.supplies.cancel(i)
 ready[i][id]=g.clock+[[.32,.265,.72][w],4.95,2.92][id]
 if g.hunt.near(i):return g.hunt.cast(i,id,yaw,pitch,w,form)
 visual(i,id+3*w,yaw,pitch)
 if i==0:packet(3,i,id+3*w,yaw,pitch)
 if id==2:
  immune[i]=maxf(immune[i],g.clock+DODGE_TIME)
  return
 var p=flat(i)
 if hp<=0 or not (p.x<4.74 or (p.x<7.43 and p.y> -1.6 and p.y<4.1)):return
 var bonus=3*floori(points[i]/100.)
 if id==1:
  if overlaps(p):damage(i,52+bonus)
 elif aim_at(i,w,yaw,pitch):
  if w==1:damage(i,blade_damage(i))
  else:shots.append([g.clock+maxf(.15,p.distance_to(pos)/(17. if w==2 else 12.)),pos,i,(65 if w==2 else 30)+bonus,w])

func strike():
 var slam=combo==2
 var pushed=false;var reaction=0
 for i in 2:
  if (i and (not g.online or not g.have)) or health[i]<=0 or immune[i]>g.clock or g.flow.protected(i) or point(i).y>=-.15:continue
  var delta=flat(i)-pos
  if delta.length()>g.crab.REACH[combo]:continue
  if not slam and delta.dot(Vector2(sin(face),cos(face)))<g.crab.COSINE[combo]*delta.length():continue
  if g.story.worker==i and g.story.work:g.story.cancel()
  g.supplies.cancel(i)
  health[i]=maxi(0,health[i]-[18,18,26,22][combo])
  if not health[i]:downs[i]=g.clock+3.
  elif slam:
   var code=g.flow.reaction(i,true)
   if i:pushed=true;reaction=code
   elif g.flow.react(code):push(i)
 g.handle(["claw",combo,pos.x,pos.y,face])
 packet(5,combo,int(pushed),face,reaction)
 combo=(combo+1)%4;side*=-1;guard=slam and hp<=MAX_HP*.30
 recovery_length=[.85,.91,1.45,1.12][(combo+3)%4]
 rest=recovery_length
 sync_team();next_sync=0.

func think(dt):
 if not hp and rest<=0.:
  if g.story.cleared():return
  rest=.001
 if rest>0:
  # Shift after contact, leaving the telegraphed footprint fixed through impact.
  if hp and focus>=0 and not guard and recovery_length>.5:
   var span=recovery_length-.38
   var u=clampf(1.-rest/span,0.,1.)
   var v=clampf(1.-(rest-dt)/span,0.,1.)
   var step=Vector2(.55*side,-.32 if combo==0 else .04).rotated(-face)
   pos=(pos+step*(smoothstep(0.,1.,v)-smoothstep(0.,1.,u))).clamp(Vector2(-3.,-5.8),Vector2(3.18,5.8))
  rest=maxf(0.,rest-dt)
  if rest<=0:
   guard=false
   if not hp:
    if g.story.cleared():return
    hp=MAX_HP;pos=HOME;face=0.;combo=0;focus=-1;rest=.85;recovery_length=0.
    leg=0;pace=0.;pause_left=0.
    next_sync=0.;g.say("赤汤鬼蟹已刷新")
  return
 if wind>0:
  wind=maxf(0.,wind-dt)
  if wind<=0:strike()
  return
 var best=INF;var target=-1
 for i in 2:
  if not health[i] or (i and (not g.have or not g.online)):continue
  var p=flat(i)
  if p.x>=4.65 or absf(p.y)>7.8:continue
  var r=pos.distance_to(p)
  if r>(8. if focus==i else 6.6):continue
  var cost=r-(.85 if focus==i else 0.)
  if cost<best:best=cost;target=i
 if target<0:
  if focus>=0:
   pace=0.;pause_left=.2;leg=0
   for k in ROUTE.size():
    if pos.distance_squared_to(ROUTE[k])<pos.distance_squared_to(ROUTE[leg]):leg=k
  focus=-1
  patrol(dt)
  return
 focus=target
 var goal=flat(focus)
 var d=goal-pos
 if d.length()>.01:face=atan2(d.x,d.y)
 if focus>=0:
  if d.length()<=g.crab.REACH[combo]-.27 and point(focus).y<-.15:
   wind=g.crab.WIND[combo];next_sync=0.;return
  goal+=Vector2(cos(face),-sin(face))*side*clampf((d.length()-1.28)*1.1,0.,1.45)
 # Stay in the unobstructed interior of the pool, clear of the rock banks.
 goal=goal.clamp(Vector2(-3.,-5.8),Vector2(3.18,5.8))
 # Keep moving along the bank if the target is on a step or outside claw reach.
 if goal.distance_to(flat(focus))>.75 and (point(focus).y>=-.15 or d.length()>g.crab.REACH[combo]):
  goal=(goal+Vector2(cos(face),-sin(face))*sin(g.clock*2.)*.65).clamp(Vector2(-3.,-5.8),Vector2(3.18,5.8))
 pos=pos.move_toward(goal,dt*2.12)

func step(dt):
 if not started or g.phone or not g.connected:return
 for i in 2:
  if not health[i] and g.clock>=downs[i]:
   health[i]=100+10*floori(points[i]/100.);immune[i]=g.clock+1.;next_team=0.
 for shot in shots.duplicate():
  if g.clock>=shot[0]:
   shots.erase(shot)
   if pos.distance_to(shot[1])<=.93:damage(shot[2],shot[3],shot[4])
 think(dt)
 display()
 if g.clock>=next_sync:
  packet(0,pos.x*.5,pos.y,face if hp else rest,((hp<<4)+combo+int(guard)*4)*.1+roundi(wind*1000.)*.0001)
  next_sync=g.clock+(.38 if g.have and g.fpos.z>25. and not wind else .085)
 if g.clock>=next_team:sync_team()

