extends Node3D
const MAX_HP=120
const RESPAWN=90.
# Keep the eight original save slots first, followed by Field's seeded groves.
const SITES=[Vector2(-17.03,62.85),Vector2(-19.46,64.7),Vector2(-19.32,68.25),Vector2(-18.25,73.8),Vector2(-16.1,75.4),Vector2(-10.38,78.8),Vector2(-22.1,64.3),Vector2(-24.1,64.9)]
const NAMES=["青竹段","竹叶","竹笋"]
var g
var stems=[]
var icons=[]
var drops=[]
var path
var data
var guest=0
var host=0
var seq=0
var seen=0
var next_hit=[0.,0.]
var next_sync=0.
var focus=-1
var selected=0
var note=""
var note_until=0.
var sounds=[]
var dirty=false
var retry_save=0.
var restoring={}
var unconfirmed={}

# Drive only this grove's slots in the shared forest buffers. A phone can
# unload and re-upload a chunk at any point, even halfway through a fall.
class GrovePivot extends Node3D:
 var parts=[]
 var pivot=Vector3.ZERO
 func _notification(what):
  if what!=NOTIFICATION_LOCAL_TRANSFORM_CHANGED and what!=NOTIFICATION_VISIBILITY_CHANGED:return
  var basis_now=transform.basis
  var pose=Transform3D(basis_now,pivot-basis_now*pivot)
  if not visible:pose=Transform3D(Basis.from_scale(Vector3.ONE*.001),pivot-Vector3.UP*12.)
  for part in parts:
   var batch=part[0];var slot=part[1]
   var t=pose*part[2]
   if batch.colored:batch.items[slot][0]=t
   else:batch.items[slot]=t
   if batch.node.multimesh:batch.node.multimesh.set_instance_transform(slot,t)

func setup(game):
 g=game
 path="user://bamboo_"+("guest" if g.phone else "owner")+".dat"
 data={"id":randi_range(1,99980000),"totals":[0,0,0],"pending":{},"mail":{},"last":{},"serial":0,"trees":[]}
 if FileAccess.file_exists(path):
  var f=FileAccess.open(path,FileAccess.READ)
  var old=f.get_var() if f else null
  if f:f.close()
  if old is Dictionary and old.has("totals"):data=old
  else:
   g.say("背包读取失败");set_process(false);path="";return
 var img=Image.new()
 if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://dusk_assets/bag.bin"))==OK:
  var w=img.get_width()/3
  for j in 3:
   var tile=img.get_region(Rect2i(j*w,0,w,img.get_height()))
   tile.resize(320,320,Image.INTERPOLATE_LANCZOS);tile.generate_mipmaps()
   icons.append(ImageTexture.create_from_image(tile))
 for j in 4:sounds.append(make_sound(j))
 for i in SITES.size():build_stem(i)
 for grove in g.garden.wild.bamboo_groves:build_wild(grove)
 if not g.phone:
  var now=Time.get_unix_time_from_system()
  for i in mini(stems.size(),data.trees.size()):
   var rec=data.trees[i]
   if not data.has("tree_version"):rec[0]=int(rec[0])*60
   var hp=clampi(int(rec[0]),0,MAX_HP)
   var left=clampf(rec[1]-now,0.,RESPAWN)
   if hp>0 or left>0.:state(i,hp,left if hp==0 else 0.,-1)
  data.tree_version=2
 collect_pending()
 save()

func save():
 if path=="":return false
 var tmp=path+".tmp"
 var f=FileAccess.open(tmp,FileAccess.WRITE)
 dirty=true;retry_save=g.clock+2.
 if f:
  f.store_var(data);f.flush()
  var ok=f.get_error()==OK
  f.close()
  if ok and DirAccess.rename_absolute(tmp,path)==OK:
   dirty=false;return true
 g.say("背包保存失败，正在重试")
 return false

func collect_pending():
 for id in data.pending:
  for j in 3:data.totals[j]+=data.pending[id][j]
 data.pending.clear()

func grove_batch(parent,mesh,material,poses,limit=0.):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh;mm.instance_count=poses.size()
 for j in poses.size():mm.set_instance_transform(j,poses[j])
 var inst=MultiMeshInstance3D.new()
 inst.multimesh=mm;inst.material_override=material;inst.visibility_range_end=limit
 parent.add_child(inst)

func build_stem(i):
 var field=g.garden.wild
 var pos=field.at(SITES[i].x,SITES[i].y)
 var root=Node3D.new();add_child(root);root.position=pos
 var stalk=Node3D.new();root.add_child(stalk);stalk.position.y=.31
 var tips=[]
 var rng=RandomNumberGenerator.new();rng.seed=7311+i
 var h=rng.randf_range(4.8,9.4)
 var trunks=[];var twigs=[];var leaves=[];var crowns=[]
 for j in 5:
  var x=rng.randf_range(-.43,.43);var z=rng.randf_range(-.43,.43)
  var base=field.at(pos.x+x,pos.z+z)-pos
  var lean=Basis.from_euler(Vector3(.021*j,0.,.044*(j-2)))
  var middle=base+Vector3.UP*h*.485-stalk.position
  trunks.append(Transform3D(lean*Basis.from_scale(Vector3(.105,h,.105)),middle))
  tips.append(pos+middle+stalk.position+lean.y*(.76-h*.485))
  if j%2==0:
   for height in [rng.randf_range(1.55,3.45),h*.738]:
    var start=middle+lean.y*(height-h*.485)
    var angle=rng.randf_range(0.,TAU)
    var v=Vector3(cos(angle),.26,sin(angle))
    var d=v*.73
    twigs.append(Transform3D(Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(.031,d.length(),.031)),start+d*.5))
    leaves.append(Transform3D(Basis(Vector3.UP,angle),start+v*.62))
 var az=rng.randf_range(0.,PI)
 for j in 2:
  crowns.append(Transform3D(Basis(Vector3.UP,az+j*PI*.5)*Basis.from_scale(Vector3(h*.89,h*.55,h*.72)),Vector3.UP*h*.773-stalk.position))
 grove_batch(stalk,field.catalog.reed_pole,field.jade,trunks)
 grove_batch(stalk,field.catalog.bark,g.garden.material("77834d"),twigs,31.)
 grove_batch(stalk,field.catalog.sprig,g.garden.material("697d3b"),leaves,27.)
 grove_batch(stalk,field.catalog.canopy0[0],field.catalog.canopy0[1],crowns)
 register_grove(root,stalk,tips)

func build_wild(grove):
 var root=Node3D.new();add_child(root);root.position=grove.p
 var stalk=GrovePivot.new();root.add_child(stalk);stalk.position.y=.31
 stalk.pivot=grove.p+stalk.position;stalk.parts=grove.parts
 stalk.set_notify_local_transform(true)
 var tips=[]
 for trunk in grove.trunks:
  var up=trunk.basis.y
  tips.append(trunk.origin+up.normalized()*(.76-up.length()*.485))
 register_grove(root,stalk,tips)

func register_grove(root,stalk,tips):
 var stumps=Node3D.new();root.add_child(stumps);stumps.hide()
 var collider=StaticBody3D.new();root.add_child(collider)
 var shape=CollisionShape3D.new()
 if stalk is GrovePivot:
  shape.shape=BoxShape3D.new();shape.shape.size=Vector3(.88,2.,.88)
 else:
  shape.shape=CylinderShape3D.new();shape.shape.radius=.38;shape.shape.height=2.
 shape.position.y=1.;collider.add_child(shape)
 stems.append({"stumps":stumps,"node":stalk,"p":root.position,"tips":tips,"body":collider,
  "hp":MAX_HP,"last_hp":MAX_HP,"hit_at":-1.,"until":0.,"motion":null})

# Only allocate the three little stump batches once a grove has been cut.
func build_stumps(s):
 for ring in [[.104,.34,-.17,"435934"],[.102,.006,0.,"dbbd7e"],[.076,.004,.004,"443925"]]:
  var poses=[]
  var shape=Basis.from_scale(Vector3(ring[0],ring[1],ring[0]))
  for j in s.tips.size():
   var up=Basis.from_euler(Vector3(.021*j,0.,.044*(j-2))).y
   var cut=s.tips[j]-s.p-up*.45
   poses.append(Transform3D(shape,cut+Vector3.UP*ring[2]))
  grove_batch(s.stumps,g.garden.wild.cylinder,g.garden.material(ring[3]),poses,35.)

func target(p,yaw,requested=-1):
 if p.z<56. or p.x> -3.:return -1
 var best=-1
 var score=INF
 var forward=Vector3.FORWARD.rotated(Vector3.UP,yaw)
 var eye=p+Vector3.UP*.76
 var first=maxi(requested,0)
 var end=requested+1 if requested>=0 else stems.size()
 for i in range(first,end):
  var s=stems[i]
  if s.hp<=0 or s.p.distance_squared_to(p)>16.:continue
  for tip in s.tips:
   var d=tip-eye
   if absf(d.y)>1.:continue
   d.y=0.
   var reach=d.length()
   var depth=d.dot(forward)
   if reach>2.2 or depth<.70710678*reach:continue
   var rank=reach+absf(d.cross(forward).y)*2.5
   if rank>=score:continue
   var ray=PhysicsRayQueryParameters3D.create(eye,tip,1,[s.body.get_rid()])
   if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
    score=rank;best=i
 return best

func strike(yaw,heavy):
 if g.gear!=1 or g.life<=0:return
 # A sweeping combo can face two nearby groves. Prefer the one under
 # the bar as long as it remains inside this particular strike.
 var i=target(g.body.position,yaw,focus)
 if i<0 and focus>=0:i=target(g.body.position,yaw)
 if i<0:return
 var power=2 if heavy else 1
 if g.phone:
  if host==0:return
  seq=seq%9998+1
  g.fight.packet(7,i*.01,power,seq,wrapf(yaw,-PI,PI))
 else:cut(0,i,power,yaw)

func cut(player,i,power,yaw):
 if path=="" or g.phone or g.clock<next_hit[player]:return
 var health=g.fight.health
 if health[player]<=0:return
 if player and absf(angle_difference(g.frot+PI,yaw))>1.25:return
 var origin=g.fpos if player else g.body.position
 if i<0 or i>=stems.size() or stems[i].hp<=0:return
 # Position frames trail swings on a moving phone. Recheck the requested
 # grove against the cone, reach and obstructions without re-ranking neighbours.
 if target(origin,yaw,i)!=i:return
 next_hit[player]=g.clock+.46
 var damage=g.fight.blade_damage(player)*power
 var hp=maxi(0,stems[i].hp-damage)
 state(i,hp,RESPAWN if hp==0 else 0.,player)
 data.trees.clear()
 var now=Time.get_unix_time_from_system()
 for s in stems:data.trees.append([s.hp,now+maxf(0.,s.until-g.clock)])
 if hp==0:
  data.serial+=1
  var amounts=[randi_range(2,3),randi_range(1,2),int(randf()<.15)]
  if g.body.position.distance_to(stems[i].p)<=8.:spawn_drop(i,amounts,data.serial)
  if guest and g.have and g.online and g.fpos.distance_to(stems[i].p)<=8.:
   if not data.mail.has(guest):data.mail[guest]={}
   data.mail[guest][data.serial]=[i,amounts[0]*10+amounts[1]*2+amounts[2]]
 save()
 send_state(i,player)
 send_mail()

func over_stump(p,center):
 # Ignore jump height: a player landing here still needs a way out.
 return Vector2(p.x-center.x,p.z-center.z).length_squared()<1.

func restore_collision(i):
 var s=stems[i]
 # Wait for both players to walk clear of the stump, including the capsule radius.
 if over_stump(g.body.position,s.p) or (g.have and over_stump(g.fpos,s.p)):
  restoring[i]=true
 else:
  s.body.collision_layer=1
  restoring.erase(i)

func state(i,hp,left,player):
 var s=stems[i]
 var old=s.hp
 s.hp=hp;s.until=g.clock+left
 if old==hp:return
 s.hit_at=g.clock
 s.last_hp=old if player>=0 else hp
 if s.motion:s.motion.kill()
 var n=s.node
 n.rotation=Vector3.ZERO;n.scale=Vector3.ONE;n.visible=hp>0
 if hp==0:
  if not s.stumps.get_child_count():build_stumps(s)
  s.body.collision_layer=0
  restoring.erase(i)
 elif old==0:restore_collision(i)
 s.stumps.visible=hp==0
 if hp==MAX_HP:
  n.scale.y=.01
  s.motion=create_tween()
  s.motion.tween_property(n,"scale:y",1.,.55).set_trans(Tween.TRANS_SINE)
  return
 if player<0:return
 var p=s.p+Vector3.UP*.64
 var local=player==int(g.phone)
 var dir=s.p-(g.body.position if local else g.fpos)
 var axis=Vector3.UP.cross(dir).normalized()
 if axis.is_zero_approx():axis=Vector3.RIGHT
 n.show()
 s.motion=create_tween()
 if hp==0:
  s.motion.tween_property(n,"quaternion",Quaternion(axis,1.28),.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  s.motion.tween_property(n,"scale",Vector3.ONE*.01,.17)
  s.motion.tween_callback(n.hide)
 else:
  s.motion.tween_property(n,"quaternion",Quaternion(axis,.075),.07)
  s.motion.tween_property(n,"quaternion",Quaternion.IDENTITY,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 if local:
  if g.action!="":g.grip=maxf(g.grip,.052 if hp==0 else .03)
  if hp==0:g.punch=.095;g.kick_age=0.
 if g.body.position.distance_to(p)<12.:
  sound(1 if hp==0 else 0)
  for j in (8 if hp==0 else 4):
   var flake=g.garden.box(p,Vector3(.045,.012,.12),g.garden.material("fada86"),self)
   var dst=p+Vector3(randf_range(-.54,.54),randf_range(.12,.47),randf_range(-.54,.54))
   var tw=create_tween()
   tw.tween_property(flake,"position",dst,.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
   tw.parallel().tween_property(flake,"rotation",Vector3(2,j,4),.34)
   tw.tween_property(flake,"position:y",p.y-.61,.18)
   tw.tween_callback(flake.queue_free)

# The relay accepts four numeric payload fields. Split IDs into two base-10000 words.
func reset():
 guest=0;host=0;seen=0;next_sync=0.;unconfirmed.clear()
 if data and not data.pending.is_empty():
  collect_pending();save()
  for d in drops:d.node.queue_free()
  drops.clear()

func send_state(i,player):
 var s=stems[i]
 g.fight.packet(8,i*.01,s.hp*.01,maxf(0.,s.until-g.clock),player)

func send_mail():
 if not guest or dirty:return
 var mail=data.mail.get(guest,{})
 if mail.is_empty():return
 var serial=mail.keys()[0]
 var pack=mail[serial]
 g.fight.packet(9,pack[0]*.01,pack[1]*.1,serial/10000,serial%10000)

# Normal heartbeat costs just one reply. Send damaged groves on join or
# divergence, then restore previously damaged entries omitted from the snapshot.
func tree_signature():
 var result=0
 for s in stems:result=(result*131+s.hp)%99991
 return result

func receive(kind,y,z,a,b):
 if path=="":return
 var i=roundi(y*100.)
 var number=int(a)*10000+int(b)
 if kind==6 and number>0:
  if g.phone:
   host=number
   if y==1:
    unconfirmed.clear()
    for j in stems.size():
     if stems[j].hp!=MAX_HP:unconfirmed[j]=true
   elif y==2:
    for j in unconfirmed:state(j,MAX_HP,0.,-1)
    unconfirmed.clear()
  else:
   if guest!=number:seen=0
   guest=number
   var sync=roundi(z*10000.)!=tree_signature()
   g.fight.packet(6,int(sync),0,data.id/10000,data.id%10000)
   if sync:
    for j in stems.size():
     if stems[j].hp!=MAX_HP:send_state(j,-1)
    g.fight.packet(6,2,0,data.id/10000,data.id%10000)
   send_mail()
  return
 if not g.phone:
  if guest==0:return
  if kind==10 and data.mail.has(guest) and data.mail[guest].erase(number):save()
  var fresh=int(a)>seen or (seen>9900 and int(a)<100)
  if kind==7 and g.have and (z==1 or z==2) and fresh and int(g.fight.weapons[1])==1:
   seen=int(a)
   cut(1,i,int(z),b)
  return
 if i<0 or i>=stems.size() or host==0:return
 if kind==8:
  var hp=roundi(z*100.)
  if hp<0 or hp>MAX_HP:return
  unconfirmed.erase(i)
  state(i,hp,clampf(a,0.,RESPAWN) if hp==0 else 0.,int(b))
 if kind==9:
  var code=roundi(z*10.)
  if code not in [22,23,24,25,32,33,34,35]:return
  if number>data.last.get(host,0):
   data.last[host]=number
   var amounts=[code/10,(code%10)/2,code%2]
   if g.body.position.distance_to(stems[i].p)>8.:
    for j in 3:data.totals[j]+=amounts[j]
   else:spawn_drop(i,amounts,number)
   save()
  if not dirty:g.fight.packet(10,0,0,a,b)

func spawn_drop(i,amounts,id):
 var origin=stems[i].p
 var dir=g.body.position-origin;dir.y=0.;dir=dir.normalized()
 var dst=origin+dir*clampf(g.body.position.distance_to(origin)*.48,.45,.85)
 dst.y=g.height_at(dst.x,dst.z)+.22
 var node=Node3D.new();add_child(node);node.position=origin+Vector3.UP*.62
 for j in 3:
  if amounts[j]==0 or icons.is_empty():continue
  var item=Sprite3D.new();node.add_child(item)
  item.texture=icons[j];item.pixel_size=.00136
  item.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  item.position=dir.cross(Vector3.UP)*(.32*(j-.5)) + Vector3.UP*(.17 if j==1 else 0.)
  item.cast_shadow=0
 data.pending[id]=amounts
 drops.append({"node":node,"id":id,"start":node.position,"dst":dst,"age":0.,"fly":-1.})

func step(dt):
 if path=="":return
 if dirty and g.clock>=retry_save:save()
 if g.online and g.fight.started and g.clock>=next_sync:
  next_sync=g.clock+3.
  if g.phone:
   g.fight.packet(6,0,-1. if not host else tree_signature()*.0001,data.id/10000,data.id%10000)
  else:send_mail()
 if not g.phone:
  for i in stems.size():
   if stems[i].hp==0 and g.clock>=stems[i].until:
    state(i,MAX_HP,0.,-1);send_state(i,-1)
 for i in restoring.keys():restore_collision(i)
 focus=target(g.body.position,g.yaw) if g.gear==1 and not g.menu and g.life>0 else -1
 for d in drops.duplicate():
  d.age+=dt
  var t=minf(1.,d.age/.32)
  if d.fly<0.:
   d.node.position=d.start.lerp(d.dst,t)+Vector3.UP*(1.48*t*(1.-t)+.105*sin(PI*clampf((d.age-.32)/.14,0.,1.)))
   if d.age>.46 and g.life>0 and g.body.position.distance_to(d.dst)<1.8:d.fly=0.
   continue
  d.fly+=dt
  t=minf(d.fly/.18,1.)
  d.node.position=d.dst.lerp(g.body.position+Vector3.UP*.66,t)+Vector3.UP*sin(PI*t)*.22
  d.node.scale=Vector3.ONE*(1.-.9*t)
  if t<1.:continue
  var amounts=data.pending[d.id]
  var labels=[]
  for j in 3:
   if amounts[j]>0:
    data.totals[j]+=amounts[j];labels.append(NAMES[j]+" ×"+str(amounts[j]))
    if not g.menu:selected=j
  data.pending.erase(d.id);drops.erase(d);d.node.queue_free()
  note="    ".join(labels);note_until=g.clock+1.6
  sound(2);save()

# Short noise transients and damped hollow resonances.
func make_sound(k):
 var bytes=PackedByteArray()
 var length=[.13,.37,.16,.09][k]
 var hz=[620.,310.,1350.,850.][k]
 var rng=RandomNumberGenerator.new()
 rng.seed=130+k
 for j in int(length*22050):
  var t=j/22050.
  var n=rng.randf_range(-1.,1.)
  var hit=exp(-t*55.)*n
  if k==1:hit+=n*(.55*exp(-absf(t-.075)*65.)+.26*exp(-t*7.))
  var wave=sin(TAU*hz*t)+.36*sin(TAU*hz*2.24*t)
  var v=wave*exp(-6.*t/length)*.34+hit*(.58 if k<2 else .07)
  bytes.append(int(clampf(v,-1.,1.)*126.)&255)
 var clip=AudioStreamWAV.new();clip.format=AudioStreamWAV.FORMAT_8_BITS
 clip.mix_rate=22050;clip.data=bytes
 return clip
func sound(k):
 if sounds.is_empty():return
 var player=AudioStreamPlayer.new();add_child(player)
 player.stream=sounds[k];player.volume_db=-10.;player.pitch_scale=randf_range(.96,1.04)
 player.finished.connect(player.queue_free);player.play()
