extends Node3D
# Tide uses the same ordered, bounded room frames as the other weapons.
# Slots are room player indices, never camera indices.
const EDGE=.18
const FULL=1.50
const DELAY=.08
const EPS=.00001
const REACH=10.5
const RADIUS=.12
const GRACE=.125
var g
var me
var fx=preload("TideFx.gd").new()
var hand=[{},{}]
var serial=[0,0]
var last_fire=[-10.,-10.]
var until=[0.,0.]
var flights=[]
var recover=-10.
var recast=.36
var low=1.
var probe=PhysicsShapeQueryParameters3D.new()
var water_hit=false

func setup(game):
 g=game;me=int(g.phone)
 var ball=SphereShape3D.new()
 ball.radius=RADIUS
 probe.shape=ball;probe.collision_mask=5
 add_child(fx);fx.setup(g)

func active():return not hand[me].is_empty()

func eligible():
 var mill=g.garden.wild.mill
 if not g.connected or not g.fight.started or (me and not g.online):return false
 if g.gear!=0 or g.life<=0 or g.dash>0. or g.knockback.length_squared()>=.01:return false
 if g.joining or g.menu or g.paused or g.app_paused or g.backgrounded:return false
 if g.talk.active or g.story.choosing or (g.story.work and g.story.worker==me):return false
 if mill.choosing or mill.routes.ride>=0 or mill.routes.cooking>0.:return false
 return not g.hunt.held and not g.supplies.held

func walking():
 return (active() and g.clock-hand[me].start+EPS>=EDGE) or g.clock-recover<.18

func speed():
 if active() and hand[me].release<0.:
  return 1.-.55*smoothstep(EDGE,.50,g.clock-hand[me].start)
 return lerpf(low,1.,smoothstep(0.,.18,g.clock-recover))

func begin(i,n):
 serial[i]=n
 hand[i]={"id":n,"start":g.clock,"release":-1.,"q":0.,"aim":Vector2.ZERO,"full":false,"gather":false}
 fx.sound(i,0,.65)

func press():
 if active() or not eligible() or g.cool.shot>EPS or g.clock+EPS<until[me]:return false
 recast=.36
 g.wave=0.;g.story.interrupt();g.supplies.stop()
 begin(me,serial[me]%9998+1)
 tell(0,serial[me],0.,g.hunt.generation if g.hunt.near(me) else 0,0)
 return true

func release():
 if not active() or hand[me].release>=0.:return
 if not eligible():cancel();return
 var age=g.clock-hand[me].start
 if age+EPS<EDGE:
  cancel()
  if g.clock+EPS<last_fire[me]+.36:return
  g.attack("shot")
  until[me]=g.clock+.36
  return
 var angles=g.shot_aim("shot",true)
 low=speed();recover=g.clock
 lock_aim(me,age,angles)
 tell(1,serial[me],clampf(age,EDGE,FULL),angles.x,angles.y)

func lock_aim(i,age,angles):
 var s=hand[i]
 s.q=1. if age+EPS>=FULL else clampf((age-EDGE)/(FULL-EDGE),0.,1.)
 s.release=g.clock;s.aim=angles
 if s.q>=1. and not s.full:fx.sound(i,2,1.);s.full=true
 fx.stop_gather(i)

func cancel():
 if not active():return
 tell(2,serial[me])
 drop(me)

func drop(i):
 hand[i]={}
 fx.stop_gather(i)
 if i==me:
  recover=-10.;low=1.
  if g.gear==0:g.ui.fire_id=-1

func interrupt(i):
 if hand[i].is_empty():return
 if i==me:cancel()
 else:
  if not g.phone:tell(3,serial[i])
  drop(i)

func reset_peer():
 if not g:return
 drop(0);drop(1);serial[1-me]=0
 until[1-me]=0.;last_fire=[-10.,-10.]
 flights.clear();fx.reset()

# y < -1.1 leaves the blade's -1 arm event untouched. z holds operation
# plus a four-digit cast serial. Ops 4..9 encode shooter & terminal kind.
func tell(op,n,age=0.,a=0.,b=0.):
 if g.online:g.fight.packet(29,-1.2-.1*age,op+n*.0001,a,b)

func newer(id,previous):
 var diff=posmod(id-previous,9998)
 return diff>0 and diff<5000

func receive(y,z,a,b):
 if not g.online or not g.have or g.paused:return
 var op=floori(z)
 var id=roundi((z-op)*10000.)
 if id<1 or id>9998:return
 if op>=4 and op<=9:
  if g.phone:terminal((op-4)/3,id,(op-4)%3,Vector3(a,(-y-1.55)*250.,b))
  return
 if op==3:
  if g.phone:
   if active() and serial[me]==id:drop(me)
   for shot in flights.duplicate():
    if shot.i==me and shot.id==id:flights.erase(shot)
  return
 var i=1-me
 if op==2:
  if serial[i]==id:drop(i)
  return
 if op==0:
  if serial[i] and not newer(id,serial[i]):return
  if not g.fight.health[i] or (not me and (g.fight.weapons[i]!=0 or g.clock+GRACE<maxf(until[i],g.fight.ready[i].get(0,0.)) or roundi(a)!=(g.hunt.generation if g.hunt.near(i) else 0))):
   if not me:tell(3,id)
   return
  if hand[i]:drop(i)
  begin(i,id)
  return
 if op!=1:return
 var age=snappedf((-y-1.2)*10.,.00001)
 if id!=serial[i] or hand[i].is_empty():
  # A newly visible partner may have missed the host's original press.
  if not me or (serial[i] and not newer(id,serial[i])):return
  begin(i,id);hand[i].start-=age
 var s=hand[i]
 if s.release>=0.:return
 if absf(a)>PI+.001 or absf(b)>PI*.5+.001 or age<EDGE-EPS or age>FULL+EPS or (not me and age>g.clock-s.start+GRACE):
  interrupt(i);return
 lock_aim(i,age,Vector2(a,b))

func step():
 if active() and not eligible():cancel()
 var other=1-me
 if hand[other] and (not g.online or not g.have or not g.fight.health[other] or g.fight.weapons[other]!=0):interrupt(other)
 for i in 2:
  var s=hand[i]
  if s.is_empty():continue
  if s.release>=0.:
   if g.clock-s.release+EPS>=DELAY:launch(i,s)
   continue
  var age=g.clock-s.start
  if age+EPS>=EDGE and not s.gather:
   s.gather=true;fx.sound(i,1,.92)
  if age+EPS>=FULL and not s.full:
   s.full=true;fx.stop_gather(i);fx.sound(i,2,1.)
 for shot in flights.duplicate():advance(shot)

func jade(i,view=true):
 var item=g.near_range[0] if view and i==me and g.first_person else g.tools[int(i!=me)][0]
 return item.get_node("Jade").global_position

func launch(i,s):
 var f=g.fight
 if not g.phone and (not f.health[i] or g.clock+EPS<maxf(until[i],f.ready[i].get(0,0.)) or (i and f.weapons[i]!=0)):
  interrupt(i);return
 var start=minf(g.clock,s.release+DELAY)
 var next=maxf(s.start+.36,s.release+.22+.32*s.q)
 until[i]=next
 if i==me:
  recast=next-s.release
  g.cool.shot=maxf(0.,next-g.clock)
  g.recoil=.23
 if not g.phone:
  f.ready[i][0]=next
  g.supplies.cancel(i)
  if g.story.work and g.story.worker==i:g.story.cancel()
 var src=f.point(i)+Vector3.UP*.91
 var a=s.aim.x;var b=s.aim.y
 var dir=Vector3(-sin(a)*cos(b),-sin(b),-cos(a)*cos(b))
 var wild=g.hunt.near(i)
 var origin=jade(i)
 var tip=jade(i,false)
 var power=roundi(30.*(1.+5.4*s.q))+3*floori(f.points[i]/100.)
 var shot={"id":s.id,"i":i,"q":s.q,"power":power,"start":start,"src":src,"dir":dir,"muzzle":origin,"p":src,"dist":0.,"speed":12.+8.*s.q,"wild":wild,"generation":g.hunt.generation}
 hand[i]={};last_fire[i]=start;g.range_time[int(i!=me)]=start
 flights.append(shot)
 fx.fire(i,origin,s.q)
 if not g.phone:
  # A hand (especially a near-camera model) may poke through thin doors.
  for end in ([tip] if tip.is_equal_approx(origin) else [tip,origin]):
   var wall=barrier(src,end)
   if wall<1.:
    var point=src.lerp(end,wall)
    finish(shot,2 if at_post(point) else 0,point);return

func at_post(p):
 var delta=(p-g.POST-Vector3.UP*.93).abs()
 return delta.x<=.515 and delta.y<1.04 and delta.z<=.515

func barrier(a,b):
 if a.is_equal_approx(b):return 1.
 probe.transform=Transform3D(Basis.IDENTITY,a);probe.motion=b-a
 var space=get_world_3d().direct_space_state
 var res=space.cast_motion(probe)
 return res[0] if res.size() else 1.

func intersection(p,dir,spot,radius):
 var v=spot-p
 var along=v.dot(dir)
 var d2=(radius+RADIUS)*(radius+RADIUS)-v.cross(dir).length_squared()
 if d2<0.:return INF
 var edge=sqrt(d2)
 return maxf(0.,along-edge) if along+edge>=0. else INF

func ground(p):
 # The walkable floor spans a river. Projectiles use the bed instead.
 var field=g.garden.wild
 if p.z>49. and p.z<63. and field.bank(p.x,p.z)<3. and field.floor_at(p.x,p.z)<.05:
  return field.ground(p.x,p.z)
 return g.height_at(p.x,p.z)

func advance(s):
 var age=maxf(0.,g.clock-s.start)
 var dist=minf(REACH,age*s.speed)
 var target=s.src+s.dir*dist
 if g.phone:
  s.p=target;s.dist=dist
  if age>1.75:flights.erase(s)
  return
 var delta=dist-s.dist
 if delta<EPS:return
 var wall=barrier(s.p,target)
 var best=delta*wall if wall<1. else INF
 # Terrain outside the mill uses a sampled height field, not a collision mesh.
 if target.z<92. and target.y-RADIUS<ground(target):
  var lo=0.;var hi=delta
  for n in 5:
   var middle=.5*(lo+hi)
   var p=s.p+s.dir*middle
   if p.y-RADIUS<ground(p):hi=middle
   else:lo=middle
  best=minf(best,hi)
 var part=-1
 var hunt=g.hunt
 var f=g.fight
 if s.wild:
  if hunt.active and hunt.generation==s.generation and not hunt.result and hunt.depth<=1.4 and not (g.story.opening() and g.story.age<5.5):
   var spots=hunt.spots()
   for j in spots.size():
    if hunt.depth>.7 and j not in [2,5]:continue
    var d=intersection(s.p,s.dir,spots[j][0],spots[j][1])
    if d<best and d<=delta and hunt.clear_path(s.p,spots[j][0]):
     best=d;part=j
 else:
  if f.hp>0 and (s.src.x<4.74 or (s.src.x<7.43 and s.src.z> -1.6 and s.src.z<4.1)):
   var d=intersection(s.p,s.dir,Vector3(f.pos.x,.385,f.pos.y),.79)
   if d<best and d<=delta:best=d;part=6
  if s.p.distance_squared_to(g.POST)<pow(2.3+delta,2.):
   # The post shares the garden's static collider. Its near face is the target.
   var post=g.POST+Vector3.UP*clampf(s.p.y-g.POST.y,.18,1.82)
   var d=intersection(s.p,s.dir,post,.38)
   if d<best and d<=delta:best=d;part=7
   elif wall<1. and at_post(s.p+s.dir*best):part=7
 if best<=delta:
  var hit=s.p+s.dir*best
  if s.dist<2.6:
   var path=barrier(s.muzzle,hit)
   if path<.999 and not at_post(hit):
    finish(s,0,s.muzzle.lerp(hit,path));return
  if part>=0 and part<6:
   water_hit=true;hunt.apply_hit(s.i,0,part,false,s.power);water_hit=false
  elif part==6:f.damage(s.i,s.power,3)
  finish(s,2 if part==7 else (1 if part>=0 else 0),hit)
  return
 s.p=target;s.dist=dist
 if dist>=REACH:finish(s,0,target)

func finish(s,result,point):
 g.fight.packet(29,-1.55-point.y*.004,4+s.i*3+result+s.id*.0001,point.x,point.z)
 terminal(s.i,s.id,result,point)

func terminal(i,id,result,point):
 # A delayed release and its impact can arrive in the same network poll.
 # Settle that prediction before the next physics tick can emit a stale shot.
 if g.phone and hand[i] and hand[i].id==id and hand[i].release>=0.:
  launch(i,hand[i])
 for s in flights:
  if s.i!=i or s.id!=id:continue
  flights.erase(s)
  if result==2 and i==me:g.strike_post(s.power,true)
  fx.contact(s,point,result)
  return

# Wrist lift, shoulder draw and forward snap also drive the near model.
func pose(unit,k):
 var i=me if k==0 else 1-me
 var s=hand[i]
 var since=g.clock-last_fire[i]
 var push=0.
 var lift=0.
 var pull=0.
 if s:
  var t=g.clock-s.start
  var u=smoothstep(0.,DELAY,g.clock-s.release) if s.release>=0. else 0.
  lift=smoothstep(0.,.06,t)*(1.-smoothstep(.12,.41,t))
  pull=smoothstep(.18,.74,t)*(1.-u)
  push=u
 elif since<.32:push=1.-smoothstep(.026,.32,since)
 if pull+push>0.:
  unit.chest.position.y-=.06*pull
  unit.chest.rotation.x+=-.112*pull+.14*push
  unit.chest.rotation.y-=.19*pull
  unit.tail.rotation.x+=.28*pull-.14*push
  unit.offhand.rotation.z-=.53*pull
 return Vector3(lift,pull,push)

func draw():
 if g.paused:return
 fx.render(self)
