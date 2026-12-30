extends Node3D
# Local presentation only. The host's hit and the player's hurt response are separate.
const DURATION=.55
const SHAKE=.22
var game
var field
var chips=MultiMesh.new()
var spray=MultiMeshInstance3D.new()
var elapsed=DURATION
var amplitude=0.
var nearby=[]
var origin=Vector2.ZERO
var wet=false
var scatter=[]
var camera_offset=Vector2.ZERO
var thump=AudioStreamPlayer.new()

func setup(g,sample):
 game=g;field=g.garden.wild
 thump.stream=sample;thump.pitch_scale=.43;add_child(thump)
 # One small, opaque, reusable batch. Never draw it into the river reflection.
 var stone=SphereMesh.new()
 stone.radial_segments=5;stone.rings=2;stone.radius=.5;stone.height=1.
 chips.mesh=stone;chips.transform_format=MultiMesh.TRANSFORM_3D;chips.use_colors=true
 chips.instance_count=14 if g.phone else 24
 spray.material_override=field.detail_mat;spray.multimesh=chips;spray.layers=2
 spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 spray.hide();add_child(spray)
 for i in chips.instance_count:
  # Deterministic grit, leaf tips and small clods. Do not consume gameplay RNG.
  var dir=Vector2.from_angle(i*2.39996)
  var leaf=i%3==0
  var size=Vector3(.045,.037,.215) if leaf else Vector3(.13,.076,.11)
  var color=Color("baba77") if leaf else (Color("bc9162") if i%2 else Color("8d6846"))
  chips.set_instance_color(i,color)
  scatter.append([dir,.28+.16*fposmod(i*.67,1.),.15+.59*fposmod(i*.31,1.),size*(.72+.58*fposmod(i*.45,1.)),0.])

func reset():
 for r in nearby:r[0].set_instance_transform(r[1],r[2])
 nearby.clear()
 if wet:field.river_mat.set_shader_parameter("impact",Vector3.ZERO)
 spray.hide()
 elapsed=DURATION;amplitude=0.;wet=false
 thump.stop()

func start(point,landing,delay):
 reset()
 origin=point
 var distance=origin.distance_to(game.fight.flat(int(game.phone)))
 if distance>20.:return
 elapsed=delay
 var strength=.78 if landing else 1.
 amplitude=strength*(1.-smoothstep(1.,8.,distance))*(.62 if game.phone else 1.)
 thump.volume_db=-7.-15.*smoothstep(2.,20.,distance)
 thump.play()
 wet=field.bank(origin.x,origin.y)<7.4
 field.collect_reeds(origin,nearby)
 var center=Vector3(point.x,game.height_at(point.x,point.y),point.y)
 spray.position=center
 for r in scatter:
  var end=origin+r[0]*(.43+1.62*r[2])
  r[4]=game.height_at(end.x,end.y)-center.y
 update(0.)
 spray.show()

func update(dt):
 if elapsed>=DURATION:return
 elapsed+=dt
 if elapsed>=DURATION:
  reset()
  return
 if wet:field.river_mat.set_shader_parameter("impact",Vector3(origin.x,origin.y,elapsed))
 for r in nearby:
  var t=clampf((elapsed-r[4])/.38,0.,1.)
  var swing=sin(t*TAU)*pow(1.-t,1.6)*r[5]
  var pose=r[2]
  pose.basis=Basis(r[3],swing)*pose.basis
  r[0].set_instance_transform(r[1],pose)
 if elapsed>=.44:
  spray.hide()
  return
 for i in scatter.size():
  var r=scatter[i];var t=minf(1.,elapsed/r[1]);var dir=r[0]
  var d=.43+1.62*r[2]*(1.-(1.-t)*(1.-t))
  var p=Vector3(dir.x*d,.055+4.*t*(1.-t)*r[2]+r[4]*t,dir.y*d)
  var size=r[3]*(1.-smoothstep(.68,1.,t))
  chips.set_instance_transform(i,Transform3D(Basis(Vector3(dir.y,0.,-dir.x),t*6.+i)*Basis.from_scale(size),p))


func camera(recoil):
 camera_offset=Vector2.ZERO
 if elapsed>=SHAKE or amplitude<=0. or game.paused or game.menu or not game.connected:return camera_offset
 var t=elapsed/SHAKE
 var gain=amplitude*(.50 if game.first_person else 1.)*(1.-.55*smoothstep(.0,.1,recoil))
 var pulse=(1.-t)*(1.-t)*gain
 camera_offset=Vector2(.010*sin(t*TAU*1.7),-.044*sin(t*TAU*1.38))*pulse
 return camera_offset

