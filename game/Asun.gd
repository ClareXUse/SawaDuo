extends Node3D
# The millwright faces local +Z. Keep the feet and tail board planted while listening.
const FUR="984f32"
const PAW="643121"
const CREAM="ffe0ad"
const MOSS="505b32"
const CLOTH="da9036"
const INK="251c1b"
var g
var head
var torso
var tail
var foot
var hand
var hammer
var teeth=[]
var eyes=[]
var sphere=SphereMesh.new()
var block=BoxMesh.new()
var clock=0.
var interest=0.
var sound_player=AudioStreamPlayer3D.new()
var beat_times=[]
var beat_index=0
var beat_clock=0.
var soft_hit
var tail_hit
var fill=OmniLight3D.new()

func pivot(parent,pos):
 var node=Node3D.new()
 parent.add_child(node);node.position=pos
 return node

func piece(parent,mesh,pos,dim,finish):
 var n=MeshInstance3D.new()
 n.mesh=mesh;n.material_override=finish if finish is Material else g.garden.material(finish)
 n.scale=dim;n.position=pos
 parent.add_child(n)
 return n

func oval(parent,p,d,col):
 return piece(parent,sphere,p,d,col)

func box(parent,p,d,col):
 return piece(parent,block,p,d,col)

func cylinder(parent,p,h,top,bottom,col):
 var mesh=CylinderMesh.new()
 mesh.top_radius=top;mesh.bottom_radius=bottom;mesh.height=h;mesh.radial_segments=20
 return piece(parent,mesh,p,Vector3.ONE,col)

# Wrap the apron, its pocket and the stitched edges over the same tapered tunic.
func apron_point(u,y,lift):
 var radius=.32-.19*(y+.04)+lift
 return Vector3(sin(u)*radius,y,cos(u)*radius*.9)

func panel(lo,hi,bottom,top,lift,col):
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 21:
  var f=float(j)/20.
  for i in 2:
   var u=(f*2.-1.)*(bottom if i==0 else top)
   surface.set_normal(Vector3(sin(u),.19,cos(u)/.9).normalized())
   surface.add_vertex(apron_point(u,lo if i==0 else hi,lift))
  if j>0:
   var k=j*2
   for index in [k-2,k-1,k+1,k-2,k+1,k]:surface.add_index(index)
 piece(torso,surface.commit(),Vector3.ZERO,Vector3.ONE,col)

func setup(game):
 g=game;name="Asun"
 position=g.garden.wild.at(-9.05,48.06)
 rotation.y=PI-.21
 sphere.radial_segments=20;sphere.rings=12
 var wood=g.garden.local_wood(g.garden.material("efbd82","oak.jpg"))
 var brass=g.garden.material("e9ae53","",.105)
 var shadow=PlaneMesh.new();shadow.size=Vector2(1.08,.82)
 piece(self,shadow,Vector3(0,.018,0),Vector3.ONE,g.garden.soft(false)).cast_shadow=0
 box(self,Vector3(.505,.032,-.291),Vector3(.57,.07,.33),wood).rotation.y=.53
 tail=pivot(self,Vector3(.065,.14,-.098))
 tail.rotation.y=.4
 oval(tail,Vector3(.362,0,0),Vector3(.75,.147,.322),PAW)
 for s in [-1,1]:
  var boot=oval(self,Vector3(.136*s,.087,.045),Vector3(.195,.174,.295),"492724")
  if s==1:foot=boot
  oval(self,Vector3(.129*s,.184,.006),Vector3(.174,.223,.179),PAW)
 torso=pivot(self,Vector3(0,.237,0))
 var shirt=cylinder(torso,Vector3(0,.193,0),.374,.218,.311,CLOTH)
 shirt.scale.z=.90
 oval(torso,Vector3(0,.385,0),Vector3(.451,.274,.402),CLOTH)
 panel(-.044,.362,1.16,.76,.009,MOSS)
 panel(-.044,-.032,1.16,1.15,.011,"616739")
 panel(.065,.234,.446,.459,.017,"5c663a")
 panel(.22,.236,.46,.46,.021,"797c49")
 for s in [-1,1]:
  box(torso,Vector3(s*.141,.414,.151),Vector3(.067,.151,.042),MOSS).rotation.x=-.46
  var button=oval(torso,apron_point(s*.594,.33,.026),Vector3(.056,.056,.031),brass)
  button.rotation.y=.594*s
  var arm=pivot(torso,Vector3(s*.23,.432,0))
  oval(arm,Vector3(0,-.114,0),Vector3(.181,.311,.205),CLOTH)
  oval(arm,Vector3(0,-.269,.014),Vector3(.135,.166,.153),PAW)
  oval(arm,Vector3(-s*.053,-.254,.068),Vector3(.068,.091,.062),PAW)
  if s==1:hand=arm
  else:
   hammer=arm
   var mallet=pivot(arm,Vector3(0,-.267,0))
   mallet.rotation.z=-.91
   cylinder(mallet,Vector3(0,-.088,0),.377,.023,.028,wood)
   cylinder(mallet,Vector3(0,-.257,0),.2,.069,.069,wood).rotation.x=PI*.5
   for end in [-1,1]:
    cylinder(mallet,Vector3(0,-.257,.079*end),.015,.071,.071,"784633").rotation.x=PI*.5
 head=pivot(torso,Vector3(0,.684,0))
 oval(head,Vector3.ZERO,Vector3(.671,.561,.568),FUR)
 for s in [-1,1]:
  oval(head,Vector3(.235*s,.195,-.025),Vector3(.164,.172,.115),FUR)
  oval(head,Vector3(.235*s,.198,.013),Vector3(.104,.114,.062),"55291e")
  var eye=pivot(head,Vector3(.124*s,.055,.257))
  eyes.append(eye)
  oval(eye,Vector3.ZERO,Vector3(.051,.069,.032),INK)
  oval(eye,Vector3(-.005,.012,.015),Vector3(.012,.013,.009),"fff4d8")
  oval(head,Vector3(.105*s,-.071,.249),Vector3(.257,.201,.167),CREAM)
  var tooth=box(head,Vector3(.025*s,-.156,.303),Vector3(.043,.075,.042),"fff4db")
  tooth.rotation.z=.075*s;teeth.append(tooth)
 oval(head,Vector3(0,-.012,.318),Vector3(.118,.084,.082),INK)
 fill.position=Vector3(-.88,1.68,1.21);fill.omni_range=2.61
 fill.light_color=Color("ffe2bd");fill.light_energy=2.16;fill.shadow_enabled=false
 add_child(fill)
 soft_hit=g.bamboo.make_sound(0);tail_hit=g.bamboo.make_sound(1)
 add_child(sound_player);sound_player.max_distance=8.;sound_player.unit_size=2.
 sound_player.volume_db=-14.
 reset_beats(false)

func reset_beats(single):
 beat_times=[.46] if single else [.18,.50,.98]
 beat_index=0;beat_clock=0.

func stop_beats():
 beat_times=[];sound_player.stop()

func beat(dt):
 var prev=beat_clock
 beat_clock+=dt
 while beat_index<beat_times.size() and beat_clock>=beat_times[beat_index]:
  var last=beat_index==beat_times.size()-1
  beat_index+=1
  if beat_clock-prev>.25:continue
  sound_player.position=Vector3(.51,.11,-.29) if last else Vector3(.12,.83,-1.54)
  sound_player.stream=tail_hit if last else soft_hit
  sound_player.pitch_scale=.85 if last else .68
  sound_player.play()
 if beat_times.is_empty():return 0.
 var t=beat_clock-beat_times[-1]
 return smoothstep(-.24,-.08,t)*(1.-smoothstep(-.08,0.,t))+.18*sin(clampf(t/.12,0.,1.)*PI)

func update_pose(dt,amount,reply,age,speaking):
 var diff=g.body.position-position
 var dist=diff.length()
 visible=dist<38.
 fill.visible=dist<8.
 if fill.visible:fill.light_energy=2.16*(1.-smoothstep(5.,8.,dist))
 if not visible:return
 var near=dist<2.65 and not g.talk.in_combat()
 if not near and dist>8.:return
 clock+=dt
 if amount==0. and beat_clock>10.5:reset_beats(false)
 var tap=beat(dt)
 var local=basis.inverse()*diff
 var turn=clampf(atan2(local.x,local.z),-.96,.96)
 interest=lerpf(interest,turn if near else -.61,1.-exp(-dt*5.))
 var reveal=(smoothstep(.02,.32,age)*(1.-smoothstep(.65,1.25,age))) if reply==0 else 0.
 var point=(smoothstep(.08,.41,age)*(1.-smoothstep(1.05,1.48,age))) if reply==1 else 0.
 var greet=(smoothstep(.02,.27,age)*(1.-smoothstep(.64,1.,age))) if reply==-1 else 0.
 var nod=sin(clampf(age/.44,0.,1.)*PI) if reply==2 else 0.
 var listen=.14+.05*sin(clock*2.3)+.105*tap*(1.-amount)
 var face=lerp_angle(.32,interest,.32) if g.talk.include_player else .32
 var yaw=lerp_angle(interest,face,amount)
 yaw=lerp_angle(yaw,1.16,reveal)
 yaw=lerp_angle(yaw,-1.02,point)
 torso.rotation.y=yaw*.41
 torso.position.y=.237+.008*sin(clock*2.2)-reveal*.024
 head.rotation=Vector3(-.05+.44*reveal+.15*nod+.028*sin(clock*3.),yaw*.59,listen*(1.-reveal)-.1*point)
 head.position.y=.684+(.009*sin(age*23.) if speaking else 0.)
 for eye in eyes:eye.scale.y=maxf(.055,1.-sin(PI*clampf((fmod(clock,3.73)-3.53)/.15,0.,1.)))
 for tooth in teeth:tooth.position.y=-.156-(.011*absf(sin(age*19.)) if speaking else 0.)
 tail.rotation.z=tap*.17
 var press=smoothstep(.47,.79,age) * amount if reply==0 else 0.
 foot.position=Vector3(.136,.087,.045)+Vector3(.099,.073,-.142)*press
 foot.position.y+=sin(press*PI)*.065
 foot.rotation.y=press*.53
 hand.rotation=Vector3(-.16-greet*.77,.15,.14+greet*1.55-reveal*.14)
 hammer.rotation=Vector3(-.12-.39*point,0.,-.18-.1*sin(clock*1.7)-1.47*point)

