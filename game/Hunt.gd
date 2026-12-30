extends Node3D
const STATES=["walk","sniff","bite","tail","left","right","jet","dive","swim","land","rest","fall","flee","net","kill","release","shore","bask","eat","warn"]
const MOVES={"bite":[.78,.22,1.05,18,3.],"tail":[1.05,.48,1.35,22,6.],"left":[1.35,.32,1.8,32,7.],"right":[1.35,.32,1.8,32,7.],"jet":[1.55,.68,1.65,24,8.],"land":[1.4,.35,2.,26,0.]}
const PARTS=["左掌","右掌","尾鳍","喉囊","腹侧","背甲"]
const SITES=[Vector2(-24,46),Vector2(0,46),Vector2(22,49.35)]
const RESULTS=["","退潮 · 讨伐完成","回游 · 引渡完成"]
var g
var rig
var active=false
var pending=[]
var hp=0
var cap=6800
var broken=0
var armor=[]
var pos=Vector2.ZERO
var face=PI
var state="walk"
var age=0.
var depth=0.
var stride=0.
var walk=0.
var site=0
var target=0
var turn=0
var energy=5
var stay=0.
var cooldown={}
var victims=0
var fired=false
var palm_confirmed=false
var impact_fx=preload("ReedImpact.gd").new()
var result=0
var result_time=0.
var notes=[]
var trap=-1
var recover=0.
var held=false
var touch=-1
var hold_until=0.
var progress=[0.,0.]
var doing=["",""]
var last_seen=Vector2.ZERO
var seen=0.
var next_send=0.
var next_fx=0.
var remote=Vector2.ZERO
var heading=0.
var scene
var voice
var sounds=[]
var prints=[]
var last_print=Vector2.ZERO
var memory=[0.,0.,0.]
var hunt_time=0.
var tilt=0.
var bank_angle=0.
# Animated volumes are shared by hunter separation and the third-person camera.
var hull=[]

func update_hull():
 hull.clear()
 if depth>1.3 or not rig:return
 for entry in [[0,0,1.28,-1.12,1.47],[0,0,1.49,.65,1.63],[0,0,2.64,.1,1.26],[9,0,1.58,1.95,1.45],[9,0,1.45,3.18,1.04],[10,0,1.17,3.72,.68],[11,-1.73,1.58,1.56,.74],[12,1.73,1.58,1.56,.74],[1,-1.54,.4,1.15,.73],[2,1.54,.4,1.71,.73],[3,-1.54,.4,-1.42,.72],[4,1.54,.4,-.86,.72],[19,-1.5,.89,.59,.64],[20,1.5,.89,1.15,.64],[21,-1.5,.89,-1.66,.64],[22,1.5,.89,-1.1,.64],[5,0,.93,-2.4,1.],[6,0,.57,-3.56,.73],[7,0,.48,-4.58,.76],[8,0,.31,-5.51,.88]]:
  var center=rig.transform*(rig.poses[entry[0]]*Vector3(entry[1],entry[2],entry[3]))
  hull.append([center,entry[4]])

func separate(p):
 if result or g.story.opening() or not g.life or hull.is_empty() or local_distance>9.:return p
 
 for pass_id in 3:
  var correction=Vector3.ZERO
  for volume in hull:
   var center=volume[0]
   var delta=p-center
   var gap=absf(center.y-clampf(center.y,p.y+.28,p.y+1.18))
   var limit=volume[1]+.38
   if gap>=limit:continue
   delta.y=0.
   var overlap=sqrt(limit*limit-gap*gap)-delta.length()
   if overlap<=correction.length():continue
   correction=(delta.normalized() if delta.length()>.001 else Vector3.RIGHT)*overlap
  if correction.length()<.002:break
  var step=correction.limit_length(.21)
  var at=g.body.transform;at.origin=p
  if g.body.test_move(at,step):
   var moved=false
   for angle in [.68,-.68,1.25,-1.25]:
    var slide=step.rotated(Vector3.UP,angle)
    if not g.body.test_move(at,slide):p+=slide;moved=true;break
   if not moved:break
  else:p+=step
 return p

func camera_limit(target,eye):
 if local_distance>12.:return eye
 var from=g.body.position+Vector3.UP*1.12
 var axis=from.direction_to(eye)
 var reach=from.distance_to(eye)
 for volume in hull:
  var delta=volume[0]-from
  var t=delta.dot(axis)
  if t<=0.:continue
  var r=volume[1]+.24
  var disc=r*r-delta.length_squared()+t*t
  if disc>0.:reach=minf(reach,maxf(.0,t-sqrt(disc)-.06))
 return from+axis*reach
var combat=false
var generation=0
var locked=false
var respawn=0.
var quiet=0.
var food=[2,2,2]
var refill=90.
var linger=30.
var fed=false
var alert_distance=0.
var alert_player=0
var last_hit=-100.
var next_look=0.
var print_expiry=INF
var marks_dirty=true
var marks
var last_state=""
var frame_wait=0.
var sync_due=0.
var last_status=-1
var last_hold=false
var remote_velocity=Vector2.ZERO
var sample_at=-1.
var deep_entry=false
var first_pose=true
var attention=0.
var show_pens=false
var last_pose_pos=Vector2.INF
var current_focus=-1
var route_time=0.
var pose_time=0.
var seen_peer=false
var fx_active=false
var local_distance=INF

func plane():
 var data=ImmediateMesh.new()
 var mesh=MeshInstance3D.new();mesh.mesh=data;mesh.cast_shadow=0;mesh.layers=2
 add_child(mesh)
 var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.material_override=mat
 return data

func setup(game):
 g=game
 scene=plane();marks=plane()
 voice=AudioStreamPlayer.new();voice.volume_db=-11;add_child(voice)
 var f=FileAccess.open("res://dusk_assets/reed_sfx.bin",FileAccess.READ)
 for data in f.get_var(false):
  var stream=AudioStreamWAV.new();stream.format=AudioStreamWAV.FORMAT_16_BITS
  stream.data=data;stream.mix_rate=22050;sounds.append(stream)
 rig=preload("ReedRig.gd").new();add_child(rig);rig.build(g.phone)
 add_child(impact_fx);impact_fx.setup(g,sounds[1])
 hide()

func sound(id,pitch=1.):
 var dist=pos.distance_to(player(int(g.phone)))
 if dist>22.:return
 voice.volume_db=-11.-13.*smoothstep(5.,22.,dist)
 voice.pitch_scale=pitch
 voice.stream=sounds[id];voice.play()

func player(i):return g.fight.flat(i)

func ground(p):return Vector3(p.x,g.height_at(p.x,p.y),p.y)

func forward():return Vector2(sin(face),cos(face))

func bank(j):return Vector2(SITES[j].x,g.garden.wild.river(SITES[j].x)-4.5)

func paired():return g.online and g.have

func present(i):return i==int(g.phone) or paired()

func nearest(p):
 var d=p.distance_to(player(int(g.phone)))
 if paired():d=minf(d,p.distance_to(player(1-int(g.phone))))
 return d

func near(i):
 return active and not result and present(i) and player(i).distance_squared_to(pos)<400.

func show_bar():
 return active and local_distance<21. and (combat or result)

func reset_body(number):
 impact_fx.reset()
 first_pose=true;last_pose_pos=Vector2.INF;attention=0.;deep_entry=false
 generation=number;active=true;result=0;locked=false;combat=false
 hp=6800;cap=6800;broken=0;armor=[620,620,820,680]
 trap=-1;recover=0.;marks_dirty=true;prints.clear()
 last_print=Vector2.INF;seen=0.;progress=[0.,0.];doing=["",""]
 hold_until=0.;pending.clear();cooldown.clear();energy=5
 tilt=0.;bank_angle=0.;depth=0.;walk=0.;stride=0.;age=0.;victims=0
 last_hit=-100.;quiet=0.;last_status=-1;next_send=0.;next_look=0.
 sample_at=-1.;remote_velocity=Vector2.ZERO;local_distance=INF;pose_time=0.
 route_time=0.;frame_wait=0.;rig.hide();hull.clear();last_state=""
 if fx_active:scene.clear_surfaces();fx_active=false

func arrive():
 # Enter from deep water. A watcher sees the wake and surfacing, never a pop-in.
 var first=generation==0
 reset_body(generation%9000+1)
 var score=-INF
 for j in [0,2]:
  var x=SITES[j].x+(-5. if j==0 else 4.5)
  var start=Vector2(x,g.garden.wild.river(x))
  var value=randf()*6.+minf(30.,nearest(start))+.6*food[j]
  if value>score:score=value;target=j;pos=start
 site=target;face=PI*.5 if site==0 else -PI*.5
 depth=3.25;deep_entry=true
 if first:
  # Open the room mid-cycle. The first encounter can already be ashore.
  if randf()<.5 and nearest(SITES[site])>22.:
   pos=SITES[site];face=PI;depth=0.;deep_entry=false;settle();return
 change("swim")

func settle():
 stay=0.;linger=randf_range(25.,45.);fed=false;energy=5
 change("walk")

func engage():
 if not locked:
  locked=true
  if paired():cap=10800;hp=cap;armor=[990,990,1310,1090]
 combat=true;quiet=0.;last_hit=hunt_time
 if state in ["warn","sniff","eat","bask"]:change("walk")

func finish(n):
 if result:return
 result=n;result_time=hunt_time+(60. if n==1 else 5.);pending.clear()
 if n==1:
  g.supplies.new_body(1)
  var river=g.garden.wild.river(pos.x)
  if absf(pos.y-river)<3.5:pos.y=river+(-3.75 if pos.y<=river else 3.75)
  depth=0.
 else:g.supplies.release_rewards()
 change("kill" if n==1 else "release");record()
 if g.story.phase in [g.story.BATTLE,g.story.BREACH]:g.story.advance(g.story.DINNER)

func record():
 if result in [1,2]:
  for j in 4:
   if broken&(1<<j) and not PARTS[j] in notes:notes.append(PARTS[j])
  if not RESULTS[result] in notes:notes.append(RESULTS[result])

func depart():
 impact_fx.reset()
 active=false;combat=false;held=false;touch=-1;trap=-1;seen=0.
 respawn=hunt_time+randf_range(180.,300.);hull.clear();prints.clear()
 hide();local_distance=INF;next_send=0.;g.garden.reed_near=false

# The room forwards ordered six-number frames. All spawn, death and damage
# decisions stay on the PC. 21 and 28 are guest holds and generation-tagged
# casts. 22 carries HP and flags, 23 motion, 24 interaction, 25-27 feedback.
func receive(k,y,z,a,b):
 if not g.phone:
  if not paired():return
  if k==21 and int(a)==generation:
   hold_until=g.clock+.29 if y else 0.
   if z and active and near(1):last_seen=pos;seen=g.clock+12.
  elif k==28 and (near(1) or int(y)==2) and roundi(fposmod(y,1.)*10000.)==generation and int(y) in [0,1,2] and int(z) in [0,1,2]:
   g.fight.cast(1,int(y),a,b,int(z))
  return
 if k==22:
  var number=roundi(y*2500.)
  if not z:
   if active:depart()
   generation=number;return
  if not active or number!=generation:reset_body(number)
  cap=10800 if z==2 else 6800;hp=roundi(a*10.);broken=int(b)&15
  combat=bool(int(b)&16);result=(int(b)>>5)&3
  deep_entry=bool(int(b)&512)
  var site_code=((int(b)>>7)&3)-1
  if trap!=site_code:trap=site_code;marks_dirty=true
  if result:record()
  return
 if k==24:
  recover=g.clock+a;progress[1]=b;return
 if k==26:
  if paired() and player(0).distance_to(player(1))<35. and int(z) in [0,1,2] and int(y) in [0,1,2]:show_cast(0,int(y),a,b,int(z))
  return
 if not active:return
 if k==23:
  var first_sample=sample_at<0.
  var p=Vector2(y*20.,z*10.)
  var idx=floori(b/100.)
  if idx<0 or idx>=STATES.size():return
  var delta=g.clock-sample_at
  remote_velocity=Vector2.ZERO
  if sample_at<0. or p.distance_squared_to(pos)>25.:pos=p;face=a
  elif delta>.03 and delta<.4:remote_velocity=((p-remote)/delta).limit_length(4.16)
  remote=p;heading=a;sample_at=g.clock
  var t=b-idx*100.
  if first_sample or state!=STATES[idx] or age>t+.45:
   var incoming=STATES[idx]
   var late=MOVES.has(incoming) and t>=MOVES[incoming][0]
   change(incoming,not late)
   fired=late
  age=t
  if state in ["left","right"]:palm_confirmed=t>=MOVES[state][0]
 elif k==25 and int(y) in [0,1] and int(z)>=0 and int(z)<6 and a>0 and a<1000:
  g.tide.water_hit=int(b)>=2
  feedback(int(y),int(z),int(a),bool(int(b)&1))
  g.tide.water_hit=false
 elif k==27:
  if y==1:hurt(1,roundi(b))
  else:last_seen=Vector2(a,b);seen=g.clock+12.

func sync():
 if not paired():seen_peer=false;hold_until=0.;return
 var flags=broken+16*int(combat)+32*result+128*(trap+1)+512*int(deep_entry) if active else -1
 if flags!=last_status or not seen_peer or g.clock>=sync_due:
  g.fight.packet(22,generation*.0004,(2 if cap==10800 else 1) if active else 0,hp*.1,maxi(0,flags))
  last_status=flags;sync_due=g.clock+(.4 if combat else 1.25)
  if not seen_peer:next_send=0.
  seen_peer=true
 # Move the regular motion sample nearest contact onto the actual hit tick.
 # This lets the guest resolve a support break without an extra message.
 var close=active and player(1).distance_squared_to(pos)<1024.
 if close and state in ["left","right"] and not palm_confirmed:
  var until=MOVES[state][0]-age
  if until>0. and (until<.056 or g.clock<next_send):return
  if until<=0.:palm_confirmed=true
 elif g.clock<next_send:return
 next_send=g.clock+(.083 if close else .5)
 if active:g.fight.packet(23,pos.x*.05,pos.y*.1,face,100*STATES.find(state)+minf(99.,age))
 if progress[1] or hold_until>g.clock or recover>g.clock or last_hold:
  g.fight.packet(24,0,0,maxf(0.,recover-g.clock),progress[1]);last_hold=bool(progress[1])

func change(s,play_cue=true):
 if impact_fx.elapsed<impact_fx.DURATION:impact_fx.reset()
 state=s;age=0.;victims=0;fired=false;palm_confirmed=false;frame_wait=0.;next_send=0.
 if MOVES.has(s):
  cooldown[s]=g.clock+MOVES[s][4]
  if s in ["left","right"]:cooldown["left"]=g.clock+7.;cooldown["right"]=g.clock+7.
  if play_cue:sound(2 if s in ["land","jet"] else 0,.68 if s in ["left","right"] else 1.)
 elif s=="fall":sound(1)
 elif s=="warn":sound(0)
 elif s in ["dive","shore"]:sound(2)

func move(p,speed,dt):
 var d=p-pos
 # A swimming waypoint can be just one physics step ahead.
 if d.length_squared()<.000001:return true
 var angle=atan2(d.x,d.y)
 face=rotate_toward(face,angle,dt*3.1)
 pos=pos.move_toward(p,speed*dt*clampf(cos(face-angle)+.18,.1,1.))
 return false

func weak():return hp<=cap*.22

func migrate():
 memory[site]=hunt_time
 target=1
 if weak() and trap>=0:target=trap
 elif site==1:
  var score=-INF
  for j in [0,2]:
   var value=minf(hunt_time-memory[j],70.)+.5*minf(22.,nearest(SITES[j]))+9.*food[j]+randf()*6.
   if value>score:target=j;score=value
 if abs(target-site)>1:target=1
 change("flee")

func ferry(dt):
 if state=="dive":
  face=rotate_toward(face,0.,dt*3.)
  if age>.54:pos=pos.move_toward(Vector2(pos.x,g.garden.wild.river(pos.x)),dt*4.15)
  if age>=1.45:deep_entry=false;change("swim")
 elif state=="swim":
  var speed=2.25 if broken&4 else 3.4
  var x=move_toward(pos.x,SITES[target].x,dt*speed)
  var p=Vector2(x,g.garden.wild.river(x))
  if absf(pos.x-SITES[target].x)<.11:
   p=bank(target)+Vector2(0,3.4)
   if pos.distance_to(p)<.16:
    site=target;face=PI
    if not combat and not (weak() and trap==site) and nearest(bank(site))<3.:
     # A blocked beach sends a peaceful animal back into the channel.
     target=1 if site!=1 else (0 if food[0]>food[2] else 2)
     deep_entry=false;return
    change("land" if combat else "shore");return
  elif not deep_entry and absf(pos.y-g.garden.wild.river(pos.x))>.2 and absf(pos.x-SITES[site].x)<.12:
   p=Vector2(pos.x,g.garden.wild.river(pos.x))
  move(p,speed,dt)
 elif state=="shore":
  pos=bank(site)+Vector2(0.,3.4*(1.-smoothstep(.15,2.45,age)))
  if age>=3.3:settle()
 elif state=="flee":
  if move(bank(site),2.2 if weak() else 3.,dt):change("dive")

func forage(dt,r,d):
 stay+=dt
 if state=="warn":
  face=rotate_toward(face,atan2(d.x,d.y),dt*1.65)
  if r>6.:change("walk")
  elif age>=1.8:
   if r<4. and current_focus==alert_player and r<alert_distance-.22:engage()
   else:migrate()
  return
 if r<4. and current_focus>=0 and clear_path(ground(pos)+Vector3.UP,g.fight.point(current_focus)+Vector3.UP):
  alert_player=current_focus;alert_distance=r;change("warn");return
 if stay>linger:migrate();return
 if state=="sniff":
  if age>=2.:change("eat" if not fed and food[site]>0 else "bask")
 elif state=="eat":
  if age>=5.:
   food[site]=maxi(0,food[site]-1);fed=true;change("bask")
 elif state=="bask":
  if age>=8.:change("walk")
 else:
  var dst=SITES[site]+Vector2(1.35 if turn%2 else -2.,.05)
  if move(dst,1.24 if not weak() else .91,dt):turn+=1;change("sniff")

func think(dt):
 var r=INF;var d=Vector2.ZERO;current_focus=-1
 for i in 2:
  if not present(i) or not g.fight.health[i]:continue
  var delta=player(i)-pos
  if delta.length()<r:r=delta.length();d=delta;current_focus=i
 var angle=atan2(d.x,d.y)
 if combat:
  quiet=quiet+dt if r>18. else 0.
  if g.story.phase!=g.story.BATTLE and quiet>=12. and hunt_time-last_hit>=12. and not MOVES.has(state) and state!="net":
   combat=false;stay=0.;fed=false
   if state in ["walk","rest","fall"]:migrate()
 if state in ["swim","shore","flee","dive"]:ferry(dt);return
 if MOVES.has(state):
  var m=MOVES[state]
  if state=="land":
   pos=bank(site)+Vector2(0.,3.4*(1.-smoothstep(.2,1.43,age)))
  if state in ["left","right"] and age>.88 and age<1.35 and broken&(2 if state=="left" else 1):change("fall");return
  if age>=m[0] and age<m[0]+m[1]:
   for i in 2:
    if not present(i) or not g.fight.health[i] or victims&(1<<i):continue
    if inside(player(i)) and clear_path(rig.position+Vector3.UP,g.fight.point(i)+Vector3.UP*.7):
     victims|=1<<i
     if g.fight.immune[i]>g.clock or g.flow.protected(i):continue
     if g.story.worker==i and g.story.work:g.story.cancel()
     g.supplies.cancel(i)
     g.fight.health[i]=maxi(0,g.fight.health[i]-m[3]);progress[i]=0.
     if not g.fight.health[i]:g.fight.downs[i]=g.clock+8.
     var reaction=g.flow.reaction(i,state in ["left","right","land"])
     if i==0:hurt(0,reaction)
     else:g.fight.packet(27,1,0,0,reaction)
     g.fight.sync_team()
  if age>=m[0]+m[1]+m[2]:
   energy-=1
   if state=="land":stay=0.;energy=5
   change("rest" if energy<=0 else "walk")
  return
 if state in ["rest","fall"]:
  if age>=(4. if state=="rest" else 3.):
   if state=="rest":energy=5
   change("walk")
  return
 if state=="net":
  if age>=5.:trap=-1;marks_dirty=true;recover=g.clock+12.;stay=0.;change("walk")
  return
 if weak() and trap==site:
  if move(bank(site),1.85,dt) or pos.distance_to(bank(site))<2.8:combat=true;change("net")
  return
 if weak() and trap>=0:migrate();return
 if not combat:forage(dt,r,d);return
 stay+=dt
 if g.story.phase==g.story.BATTLE and trap<0:stay=0.
 if stay>32. or (stay>10. and r>13.):migrate();return
 if r>14.:return

 var diff=absf(angle_difference(face,angle))
 var skill=""
 if diff>2.13 and r<6.:skill="tail"
 elif diff<.36:
  if r<4.44:skill=("left" if forward().cross(d)>0 else "right") if cooldown.get("left",0.)<=g.clock else "bite"
  elif r<13.:skill="jet"
 if skill!="" and cooldown.get(skill,0.)<=g.clock:change(skill);return
 face=rotate_toward(face,angle,dt*1.92)
 if r>3.55:
  var goal=SITES[site]+(pos+d-SITES[site]).limit_length(3.65)
  goal.x=clampf(goal.x,SITES[site].x-2.2,SITES[site].x+1.35)
  if site==2:goal.y=maxf(goal.y,48.87)
  goal.y=minf(goal.y,bank(site).y)
  pos=pos.move_toward(goal,dt*(1.52 if weak() else 2.68)*maxf(0.,cos(diff)))

func hurt(i,code=0):
 g.hurt=.38
 if g.flow.react(code):g.knockback=(g.body.position-rig.position).normalized()*(3. if broken&3 else 6.)
 g.burst(g.body.position+Vector3.UP,"ffc989")

func clear_path(a,b):
 var ray=PhysicsRayQueryParameters3D.create(a,b,5)
 ray.exclude=[g.body.get_rid()]
 return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
# Origin, length and half angle. PI represents a full circle.

func zone():
 var f=forward()
 match state:
  "left","right":return [pos+f*2.25+Vector2(f.y,-f.x)*(1.3 if state=="right" else -1.3),2.6,PI]
  "land":return [Vector2(pos.x,g.garden.wild.river(pos.x)-4.5)+f*2.,3.,PI]
  "jet":return [pos+f*2.2,11.,.22 if broken&8 else .51]
  "tail":return [pos,3.8 if broken&4 else 6.,1.26]
 return [pos+f*2.15,2.45,.89]

func inside(p):
 var z=zone();var v=p-z[0]
 return v.length()<=z[1] and absf(v.angle_to(-forward() if state=="tail" else forward()))<=z[2]

func spots():
 var a=[]
 for entry in [[1,Vector3(-1.49,.46,1.10),.84],[2,Vector3(1.49,.46,1.66),.84],[7,Vector3(0,1.,-4.55),1.18],[9,Vector3(0,1.36,2.82),1.05],[0,Vector3(0,.99,-.44),1.65],[0,Vector3(0,2.04,0),1.43]]:
  a.append([rig.transform*(rig.poses[entry[0]]*entry[1]),entry[2]])
 return a

func aim():
 var best=230. if g.phone else 108.
 var dir=Vector2(g.yaw,g.pitch)
 var center=get_viewport().get_visible_rect().size*.5
 for item in spots():
  var p=item[0]
  if g.cam.is_position_behind(p):continue
  # Aim in the original view even during a nearby landing.
  var offset=impact_fx.camera_offset
  var stable=p+g.cam.global_basis*Vector3(offset.x,offset.y,0.)
  var dist=g.cam.unproject_position(stable).distance_to(center)
  if dist<best:
   best=dist
   var v=p-g.body.position-Vector3.UP*.91
   dir=Vector2(atan2(-v.x,-v.z),atan2(-v.y,Vector2(v.x,v.z).length()))
 return dir

func show_cast(i,id,yaw,pitch,w):
 if id or w==1:
  if int(g.phone)!=i and player(0).distance_squared_to(player(1))>1225.:return
  g.fx(["fx",i,g.fight.SPELLS[id],yaw,pitch]);return
 var src=g.fight.point(i)+Vector3.UP*.91
 var dir=Vector3(-sin(yaw)*cos(pitch),-sin(pitch),-cos(yaw)*cos(pitch))
 var reach=13. if w==2 else 10.5
 for spot in spots():
  var v=spot[0]-src
  if v.dot(dir)>0. and v.cross(dir).length()<spot[1]:reach=minf(reach,v.dot(dir))
 var dst=src+dir*reach
 var duration=maxf(.12,reach/(17. if w==2 else 12.))
 if i==int(g.phone) or player(0).distance_squared_to(player(1))<1225.:
  g.projectile(["bolt",i,[src.x,src.y,src.z],[dst.x,dst.y,dst.z],duration,w])
 if not g.phone:pending.append([g.clock+duration,i,w,src,dst])

func cast(i,id,yaw,pitch,w,form=""):
 show_cast(i,id,yaw,pitch,w)
 if i==0:g.fight.packet(26,id,w,yaw,pitch)
 if id==2:g.fight.immune[i]=g.clock+.36
 elif id or w==1:
  var src=g.fight.point(i)+Vector3.UP*.91
  return strike(i,w,src,src+Vector3.FORWARD.rotated(Vector3.UP,yaw)*2.65,id==1,form)

func strike(i,w,src,dst,nova=false,form=""):
 if not active or result or depth>1.4 or (g.story.opening() and g.story.age<5.5):return
 var best=INF;var part=-1;var parts=spots()
 for j in parts.size():
  if depth>.7 and j not in [2,5]:continue
  var p=parts[j][0];var radius=parts[j][1]
  var v=p-src;var axis=src.direction_to(dst);var dist=v.dot(axis)
  var perp=v.cross(axis).length()
  if nova:
   dist=v.length()-radius
   if dist>3.6:continue
  else:
   if w==1:radius+=.68
   if perp>radius or dist<-.22:continue
   dist-=sqrt(maxf(0.,radius*radius-perp*perp))
   if dist>src.distance_to(dst):continue
  if dist<best and clear_path(src,p):best=dist;part=j
 if part<0:return
 apply_hit(i,w,part,nova,0,form)
 return true

func apply_hit(i,w,part,nova=false,power=0,form=""):
 var mult=[[1.,1.2,.85],[1.,1.2,.85],[.95,1.1,1.15],[1.15,1.,1.25],[1.,1.,1.],[.55,.55,.55]][part][w]
 if part==3 and state=="jet" and age<1.55:mult*=1.35
 if form=="":form=g.action if i==0 else g.their_move
 if w==1 and not power and g.flow.heavy_form(form):mult*=1.46
 engage()
 var bonus=3*floori(g.fight.points[i]/100.)
 var amount=52+bonus if nova else roundi((power if power else [30,46,65][w]+bonus)*mult)
 hp=maxi(0,hp-amount)
 var crack=false
 if part<4 and not broken&(1<<part):
  armor[part]-=amount/2 if nova else amount
  if armor[part]<=0:
   broken|=1<<part;crack=true
   if part==3 and state=="jet" and age<1.55:change("fall")
 sync_due=0.
 feedback(i,part,amount,crack);g.fight.packet(25,i,part,amount,int(crack)+2*int(g.tide.water_hit))
 if not hp:finish(1)

func feedback(i,j,amount,crack):
 if local_distance>26.:return
 var p=spots()[j][0]
 if i==int(g.phone):g.impact(p,g.gear==1 and not g.tide.water_hit)
 if crack or not g.tide.water_hit:g.burst(p,"ffc568" if crack else "89dace")
 g.impacts.append([p,PARTS[j]+" "+str(amount),.78,int(g.phone)==i])
 if crack:g.say(PARTS[j]+"破损");sound(1)

func context(i):
 if not g.fight.started or not g.fight.health[i]:return ""
 if paired() and not g.fight.health[1-i] and player(i).distance_to(player(1-i))<2. and player(i).y>28.:return "救援"
 if not active or result or g.story.opening():return ""
 if state=="net" and player(i).distance_to(pos)<4.8:return "握绳"
 if trap<0 and g.clock>=recover:
  for j in [0,2]:
   if player(i).distance_to(bank(j))<2.:return "布围"
 return ""

func duration(task):return {"救援":2.,"握绳":1.6,"布围":1.2}.get(task,1.)

func interact(dt):
 for i in 2:
  if not present(i) or not (held if i==0 else hold_until>g.clock):
   progress[i]=0.;doing[i]="";continue
  var task=context(i)
  if task!=doing[i]:progress[i]=0.;doing[i]=task
  if task=="":continue
  progress[i]+=dt
  if progress[i]<duration(task):continue
  progress[i]=0.
  match task:
   "救援":
    g.fight.health[1-i]=40;g.fight.immune[1-i]=g.clock+2.;g.fight.downs[1-i]=0.
    g.fight.sync_team(1<<(1-i))
   "布围":trap=0 if player(i).x<0 else 2;marks_dirty=true
   "握绳":finish(2);return

func follow_tracks():
 if g.clock<next_look:return
 next_look=g.clock+.35
 var me=int(g.phone)
 if local_distance<15. and depth<1.45 and not g.cam.is_position_behind(rig.position+Vector3.UP):
  if clear_path(g.fight.point(me)+Vector3.UP,rig.position+Vector3.UP*1.6):
   last_seen=pos;seen=g.clock+12.
 for mark in prints:
  if mark[2]>hunt_time and mark[0].distance_squared_to(player(me))<2.56:
   mark[2]=0.;marks_dirty=true
   if seen<g.clock:
    last_seen=pos;seen=g.clock+12.;g.say("新鲜的爪印 · 已标记去向")
    if g.phone:g.fight.packet(21,int(held),1,generation,0)
    elif paired():g.fight.packet(27,0,0,pos.x,pos.y)

func step(dt):
 if not g.fight.started or not g.connected:
  if impact_fx.elapsed<impact_fx.DURATION:impact_fx.reset()
  return
 if impact_fx.elapsed<impact_fx.DURATION:impact_fx.update(dt)
 hunt_time+=dt
 if g.menu or g.paused:held=false
 if g.phone:
  if paired() and (held!=last_hold or (held and g.clock>=next_send)):
   g.fight.packet(21,int(held),0,generation,0);next_send=g.clock+.085;last_hold=held
  if not held:progress[1]=0.
 else:
  if hunt_time>=refill:
   refill+=90.
   for j in 3:food[j]=mini(3,food[j]+1)
  if not active and hunt_time>=respawn and (not g.story.data or g.story.phase==g.story.DINNER):arrive()
  if not g.story.opening():interact(dt)
  if result and active and hunt_time>=result_time:depart()
 if not active:
  if not g.phone:sync()
  return
 if g.phone and sample_at<0.:return
 var closest=nearest(pos)
 if not g.phone:route_time+=dt
 if g.story.opening() and not result:
  g.story.beast_frame(self);route_time=0.
 elif g.phone:
  age+=dt
  # Never predict through a last-instant support break. The next regular
  # host sample decides whether this paw plants or the creature buckles.
  if state in ["left","right"] and not palm_confirmed and not fired:
   age=minf(age,MOVES[state][0]-.001)
  var aim_pos=remote+remote_velocity*clampf(g.clock-sample_at,0.,.108)
  pos=pos.lerp(aim_pos,1.-exp(-dt*20.))
  face=lerp_angle(face,heading,1.-exp(-dt*18.))
 elif not result:
  if pending:
   for shot in pending.duplicate():
    if shot[0]<=g.clock:
     pending.erase(shot);strike(shot[1],shot[2],shot[3],shot[4])
  if not result and (combat or closest<26. or route_time>=.1):
   age+=route_time;think(route_time);route_time=0.
 else:age+=dt
 if not g.phone:sync()
 local_distance=pos.distance_to(player(int(g.phone)))
 g.garden.reed_near=local_distance<22.
 var nearby=local_distance<47.
 var hit_range=closest<22. if not g.phone else local_distance<22.
 if visible!=nearby:visible=nearby
 # The host still evaluates exact pose and hit volumes for a remote hunter.
 pose_time+=dt
 if not nearby and not hit_range:
  first_pose=true
  if hull:hull.clear()
  return
 if not hit_range and pose_time<.083 and not first_pose:return
 var time=pose_time;pose_time=0.
 var dist=0. if last_pose_pos==Vector2.INF else minf(1.,pos.distance_to(last_pose_pos))
 last_pose_pos=pos
 walk=move_toward(walk,minf(1.,dist/maxf(.001,time)),time*6.)
 stride+=dist*2.6
 update_pose(time,hit_range)
 if not nearby:return
 if depth<.3 and pos.distance_to(last_print)>1.85 and not result and state!="swim":
  last_print=pos
  prints.append([pos+forward().orthogonal()*(1.12 if sin(stride)>0 else -1.12),forward(),hunt_time+24.])
  if prints.size()>16:prints.pop_front()
  marks_dirty=true
 follow_tracks()
 if MOVES.has(state) and not result and not fired and age>=MOVES[state][0]:
  fired=true
  var late=age-MOVES[state][0]
  if late<.14 and local_distance<25.:
   if state in ["left","right","land"]:
    sound(1,.83 if state=="land" else .94)
    impact_fx.start(zone()[0],state=="land",minf(late,.025))
   elif state=="bite":
    sound(1,1.57)
    g.burst(rig.transform*(rig.poses[10]*Vector3(0.,1.4,3.87)),"c9eae4")
   elif state=="tail":
    sound(2,.62)
    var edge=rig.transform*(rig.poses[7 if broken&4 else 8]*Vector3(0.,.23,-3.67 if broken&4 else -5.48))
    g.burst(edge,"bdb87a")
   else:sound(2,.87)
 if g.clock>next_fx:
  next_fx=g.clock+.34
  if local_distance<25. and not result:
   if depth>.15 and depth<1.6:g.burst(Vector3(pos.x,-.22,pos.y),"afefec")
   if broken&8:g.burst(spots()[3][0],"89bacc")
   if state=="jet" and age>=1.55 and age<2.22:
    var area=zone()
    for j in [-1.,0.,1.]:g.burst(ground(area[0]+forward().rotated(j*area[2])*area[1]),"b9ebfb")
  for j in 2:
   if present(j) and not g.fight.health[j] and player(j).y>28.:g.burst(g.fight.point(j)+Vector3.UP*.78,"81fcdf")

func update_pose(dt,hit_range):

 var sub=0.
 if state=="swim":
  var bridge_gap=absf(fposmod(pos.x-5.55+12.,24.)-12.)
  sub=1.08+2.12*(1.-smoothstep(3.54,6.39,bridge_gap))
  if deep_entry and age<2.7:sub=maxf(sub,3.25*(1.-smoothstep(.6,2.7,age)))
 if state=="dive":sub=smoothstep(.55,1.4,age)
 if state=="shore":sub=1.-smoothstep(.12,2.38,age)
 if state=="land":sub=1.-smoothstep(.72,1.43,age)
 if state=="release":sub=smoothstep(0.,2.8,age)*2.6
 if g.story.opening():sub=depth
 depth=sub if first_pose else move_toward(depth,sub,dt*4.2)
 first_pose=false
 rig.position=ground(pos)-Vector3.UP*depth*1.52
 if state=="swim":rig.position.y=-depth*1.52
 var f=forward()*1.6
 var side=Vector2(f.y,-f.x)
 var weight=1.-minf(depth,1.)
 tilt=lerpf(tilt,weight*clampf((ground(pos-f).y-ground(pos+f).y)/3.2,-.26,.26),minf(dt*9.,1.))
 bank_angle=lerpf(bank_angle,weight*clampf((ground(pos+side).y-ground(pos-side).y)/3.2,-.2,.2),minf(dt*9.,1.))

 rig.rotation=Vector3(tilt,face,bank_angle)
 rig.visible=depth<3.1 and (not g.story.opening() or g.story.age>=2.35)
 rig.distance_detail(local_distance)
 var turn_to=0.
 if not combat and state in ["walk","eat","sniff","bask"] and local_distance<8.:
  var offset=player(int(g.phone))-pos
  turn_to=clampf(angle_difference(face,atan2(offset.x,offset.y)),-.27,.27)
 attention=move_toward(attention,turn_to,dt*.8)
 rig.pose(self,dt,hit_range)
 if state=="kill":rig.position.y-=smoothstep(59.,60.,age)*4.
 if hit_range:
  if not g.story.opening():rig.contact(self)
  update_hull()
 else:hull.clear()

# Static ground marks and telegraphs have separate lifetimes. Only render one
# changing surface per displayed frame, even on a 24 Hz phone with 60 Hz physics.
var pen

func _process(dt):
 if not visible or not active or not g.connected or g.paused or not g.fight.started:return
 var local=player(int(g.phone))
 var reveal=combat or trap>=0 or local.distance_squared_to(bank(0))<16. or local.distance_squared_to(bank(2))<16.
 if reveal!=show_pens:show_pens=reveal;marks_dirty=true
 if marks_dirty or hunt_time>=print_expiry:
  pen=marks;marks_dirty=false;print_expiry=INF
  paint_marks()
 var flashing=MOVES.has(state) and not result and age<MOVES[state][0]+MOVES[state][1]
 var wake=depth>.15 and depth<1.6
 if not flashing and not wake:
  if fx_active:scene.clear_surfaces();fx_active=false
  return
 frame_wait-=dt
 if frame_wait>0. and last_state==state:return
 frame_wait=1./(24. if g.phone and g.battery else 36.)-.002
 pen=scene;fx_active=true;last_state=state
 draw_world()

func ribbon(a,b,width,col):
 var side=(b-a).cross(Vector3.UP).normalized()*width
 for p in [a+side,a-side,b+side,b+side,a-side,b-side]:
  pen.surface_set_color(col);pen.surface_add_vertex(p)

func arc(p,r,angle,half,width,col):
 var start=angle-half
 var last=ground(p+Vector2.from_angle(start)*r)+Vector3.UP*.085
 var steps=32 if g.phone else 48
 for j in range(1,steps+1):
  var v=ground(p+Vector2.from_angle(start+j*half*2./steps)*r)+Vector3.UP*.085
  if j%6 or half<PI:ribbon(last,v,width,col)
  last=v

func paint_marks():
 marks.clear_surfaces()
 var has_tracks=false
 for mark in prints:
  if mark[2]>hunt_time:has_tracks=true;break
 if not show_pens and not has_tracks:return
 marks.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for mark in prints:
  if mark[2]<hunt_time:continue
  print_expiry=minf(print_expiry,mark[2])
  for n in [-1,0,1]:
   var pt=mark[0]+mark[1].orthogonal()*n*.16
   ribbon(ground(pt)+Vector3.UP*.065,ground(pt+mark[1]*(.48-.13*abs(n)))+Vector3.UP*.065,.046,Color("c89e61"))
 for j in [0,2]:
  if not show_pens or (trap>=0 and j!=trap):continue
  var p=bank(j);var on=trap==j
  var color=Color("95fbd7") if on else Color("ceb579")
  arc(p,2.8 if on else 1.6,0,PI,.032,color)
  for i in 12:
   var a=ground(p+Vector2.from_angle(i*PI/6.)*(2.8 if on else 1.6))
   ribbon(a,a+Vector3(.05,.92 if on else .31,.04),.045,color)
 marks.surface_end()

func draw_world():
 scene.clear_surfaces();scene.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 if result==0 and MOVES.has(state):
  var m=MOVES[state];var z=zone()
  var angle=forward().angle()+(PI if state=="tail" else 0.)
  if age<m[0]+m[1]:
   var origin=ground(z[0])+Vector3.UP*.1
   var col=Color("ffc15b").lerp(Color("ff5134"),minf(1.,age/m[0]))
   arc(z[0],z[1],angle,z[2],.052,col)
   arc(z[0],z[1]*minf(1.,age/m[0]),angle,z[2],.023,col)
   if z[2]<PI:
    for d in [-1,1]:ribbon(origin,ground(z[0]+Vector2.from_angle(angle+d*z[2])*z[1])+Vector3.UP*.09,.033,col)
   if age>=m[0]:
    if state=="jet":
     var mouth=rig.transform*(rig.poses[9]*Vector3(0,1.21,3.97))
     for j in range(-13,14,2 if g.phone else 1):
      var dst=z[0]+Vector2.from_angle(angle+j*z[2]/13.)*z[1]
      var end=ground(dst)+Vector3.UP*.22
      for k in 4:
       var t=fposmod(age*1.91+k*.25+j*.618+.11*sin(j*19.+k),1.)
       var a=mouth.lerp(end,t)+Vector3.UP*(sin(t*PI)*(.34+.24*cos(j*3.)))
       var b=a+mouth.direction_to(end)*(.16+.52*(1.-t))
       var side=(b-a).cross(Vector3.UP).normalized()*(.009+.029*(1.-t))
       for point in [a+side,a-side,b]:
        scene.surface_set_color(Color("d4f7ed") if k%2 else Color("5299a9"));scene.surface_add_vertex(point)

 if depth>.15 and depth<1.6:
  for d in [-1,1]:
   var a=rig.position;a.y=-.29
   var b=pos-forward().rotated(.38*d)*4.
   ribbon(a,Vector3(b.x,-.29,b.y),.09,Color("b6e1dc"))
 scene.surface_end()

