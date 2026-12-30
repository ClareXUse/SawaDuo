extends Node3D
var g
var story
var camp
var frame
var spit
var claw
var embers
var light
var sparks=[]
var fumes=[]
var flames=[]
var loose
var hammer_claw
var tub
var lid
var barrier
var stones=[]
var eyes
var circles=[]
var foam=[]
var stamp=-1.
var previewed=false
var tint
var zone
var drip
var hands=[]
var sizzle=AudioStreamPlayer3D.new()

func group(parent,p=Vector3.ZERO):
 var n=Node3D.new();parent.add_child(n);n.position=p
 return n

func mat(c,e=0.):
 return g.garden.material(c,"",e)

func rod(node,a,b,r,c,t=1.):
 return g.rod(node,a,b,r,mat(c),t)

func oval(n,p,d,c,e=0.):
 var part=g.bead(n,p,.5,mat(c,e))
 part.scale=d
 return part

func pincer(parent):
 var n=group(parent)
 oval(n,Vector3(-.164,0,0),Vector3(.34,.253,.22),"bd3220",.22)
 oval(n,Vector3(-.17,.046,.002),Vector3(.297,.193,.222),"ef502a",.15)
 for s in [-1,1]:
  var a=Vector3(-.108,.054*s,0)
  var b=Vector3(.092,.127*s,0)
  var c=Vector3(.263,.112*s,0)
  rod(n,a,b,.076,"e44722",.84)
  rod(n,b,c,.064,"fa7030",.57)
  rod(n,c,Vector3(.341,.045*s,0),.037,"ffc164",.04)
  for j in 3:
   var d=Vector3(.026+.078*j,.089*s,0)
   rod(n,d,d+Vector3(.019,-.051*s,0),.023,"ffd88b",.08)
  for j in 4:oval(n,Vector3(-.241+j*.05,.062*sin(j),.105*s),Vector3.ONE*.022,"ffbc67",.38)
 rod(n,Vector3(-.21,-.08,-.08),Vector3(-.15,.1,-.08),.009,"ffe7b6")
 return n

func setup(game,chapter):
 g=game;story=chapter
 var field=g.garden.wild
 for side in [-1,1]:
  var paw=group(g.cam)
  g.bead(paw,Vector3.ZERO,.071,mat("f3bc85"))
  g.rod(paw,Vector3.ZERO,Vector3(.12*side,-.24,.19),.074,mat("b23e39" if g.phone else "245469"),1.26)
  hands.append(paw);paw.hide()
 zone=group(self)
 camp=group(zone);frame=group(camp);embers=group(camp)
 for j in 11:
  var a=TAU*j/11.
  var rock=g.garden.put(field.riverstone,Vector3(cos(a)*.44,.064,sin(a)*.39),field.rockmat,camp)
  rock.scale=Vector3(.32,.19+.058*sin(j*8.),.31);rock.rotation.y=a
 for j in 5:
  var x=.22*cos(j*2.4);var z=.21*sin(j*2.4)
  rod(camp,Vector3(x,.12,z),Vector3(-x,.19,-z),.048,"542615")
  var m=SphereMesh.new();m.radial_segments=8;m.rings=5;m.radius=.105;m.height=.35
  var flame=g.range_part(embers,m,mat("f34513" if j%2 else "ffa326",.89),Vector3(x*.64,.28,z*.67))
  var warp=ShaderMaterial.new()
  warp.shader=Shader.new()
  warp.shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float offset;
varying float h;
void vertex(){
 h=clamp(VERTEX.y/0.35+0.5,0.0,1.0);
 VERTEX.xz*=1.1-h*h;
 VERTEX.x+=0.08*h*h*sin(TIME*7.0+offset+h*3.5);
}
void fragment(){
 ALBEDO=mix(vec3(1.0,0.95,0.28),vec3(1.0,0.12,0.01),h);
 EMISSION=vec3(0.93,0.46,0.03)*(1.0-h);
}"""
  if j:warp.shader=flames[0].material_override.shader
  warp.set_shader_parameter("offset",j*2.45)
  flame.material_override=warp
  flames.append(flame)
 light=OmniLight3D.new();embers.add_child(light);light.position.y=.52;light.omni_range=3.9;light.light_color=Color("ff9c41");light.shadow_enabled=false
 for j in 10:
  sparks.append(oval(embers,Vector3.ZERO,Vector3(.014,.037,.014),"ffbc42",2.))
 for s in [-1,1]:
  var p=Vector3(s*.57,0,0)
  rod(frame,p,p+Vector3.UP*.79,.036,"8c9d49",.8)
  for d in [-1,1]:rod(frame,p+Vector3.UP*.69,p+Vector3(0,.91,.105*d),.024,"a4af57",.73)
  for y in [.21,.46,.675,.7,.725]:rod(frame,p+Vector3.UP*y,p+Vector3.UP*(y+.023),.042,"d7a561")
 spit=group(frame,Vector3.UP*.766)
 rod(spit,Vector3.LEFT*.78,Vector3.RIGHT*.73,.02,"e6b368")
 rod(spit,Vector3.LEFT*.78,Vector3(-.78,.127,0),.025,"875428")
 rod(spit,Vector3(-.78,.127,0),Vector3(-.92,.127,0),.028,"fcbd63")
 claw=pincer(spit)
 drip=oval(camp,Vector3(0,.69,0),Vector3(.036,.058,.036),"ffb52e",.75)
 tint=StandardMaterial3D.new();tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 # The hiss follows the coals, with a short attack and a quieter crackling tail.
 camp.add_child(sizzle);sizzle.max_distance=8.;sizzle.position.y=.52
 var noise=PackedByteArray();var rng=RandomNumberGenerator.new();rng.seed=7267
 var low=0.
 for i in 13230:
  var t=i/22050.;var sample=rng.randf_range(-1.,1.)
  low=lerpf(low,sample,.24)
  noise.append(int((sample-low)*91.*exp(-6.*t)*(.83+.17*sin(177.*t)))&255)
 var clip=AudioStreamWAV.new();clip.mix_rate=22050;clip.format=AudioStreamWAV.FORMAT_8_BITS;clip.data=noise
 sizzle.stream=clip;sizzle.volume_db=-7.
 var smoke=StandardMaterial3D.new()
 smoke.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;smoke.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;smoke.albedo_color=Color("ffdfae20")
 for j in 12:fumes.append(g.bead(zone,Vector3.ZERO,.1,smoke))
 loose=pincer(self);loose.position=story.point(story.LOOSE)+Vector3.UP*.18
 hammer_claw=pincer(self);hammer_claw.scale=Vector3.ONE*.57
 tub=group(self,story.point(story.STAND)+Vector3(.44,0,.06))
 rod(tub,Vector3.ZERO,Vector3.UP*.297,.167,"b07343",1.14)
 for y in [.05,.23]:rod(tub,Vector3.UP*y,Vector3.UP*(y+.024),.19,"543b2a")
 rod(tub,Vector3.UP*.296,Vector3.UP*.303,.155,"46301e")
 lid=group(self)
 rod(lid,Vector3.ZERO,Vector3.UP*.045,.182,"ce904a")
 g.garden.box(Vector3(0,.065,0),Vector3(.134,.041,.035),mat("84451e"),lid)
 barrier=StaticBody3D.new();add_child(barrier);barrier.position=Vector3(0,.47,51.)
 var col=CollisionShape3D.new();col.shape=BoxShape3D.new();col.shape.size=Vector3(4.24,1.46,.82);barrier.add_child(col)
 for j in 12:
  var x=(j%6-2.5)*.74
  var p=Vector3(x+.136*sin(j*2.),.12+.48*(j/6),51.+.28*cos(j))
  var b=g.garden.put(field.riverstone,p,field.rockmat,zone)
  b.scale=Vector3(1.36,1.07+.43*cos(j*5.),1.32)
  b.rotation=Vector3(.31*sin(j),j,.12*j)
  stones.append([b,p,b.rotation])
 eyes=group(zone,Vector3(0,.81,51.8))
 for side in [-1,1]:oval(eyes,Vector3(.32*side,0,0),Vector3(.114,.058,.067),"ffc14d",1.45)
 for j in 3:
  var tor=TorusMesh.new();tor.inner_radius=.97;tor.outer_radius=1.;tor.rings=24;tor.ring_segments=4
  circles.append(g.range_part(zone,tor,mat("96c5c8",.12)))
 for j in (9 if g.phone else 21):foam.append(oval(zone,Vector3.ZERO,Vector3(.071,.15,.066),"acd9db",.25))
 camp.hide();zone.hide();hammer_claw.hide();loose.hide();lid.hide()

func show_frame(dt):
 var s=story;var phase=s.phase;var clock=g.clock
 var pos=g.body.position
 var work_time=clock-s.began
 for j in 2:
  var paw=hands[j]
  paw.visible=g.first_person and s.work and s.worker==s.me and not g.talk.active
  if paw.visible:
   var u=clampf(work_time/s.DUR[s.work],0.,1.)
   paw.position=Vector3((j*2.-1.)*(.24-.09*sin(PI*u)),-.39+.16*sin(PI*u)+.041*sin(TAU*(u*2.+j*.5)),-.44-.14*sin(PI*u))
 var actor=g.talk.actor
 tub.visible=phase<s.DINNER and pos.z<19.
 loose.visible=s.recovery and s.need_claw() and pos.z<15.
 if loose.visible:loose.position.y=.316+.04*sin(clock*3.)
 hammer_claw.visible=s.work==s.HAND
 if hammer_claw.visible:
  hammer_claw.position=actor.to_global(Vector3(0,.65,.36))
  hammer_claw.rotation.y=actor.rotation.y
 lid.visible=phase<=s.POOL and g.fight.hp>0 and g.crab.visible and not g.fight.wind
 if lid.visible:
  lid.global_transform=g.crab.claws[0].global_transform*Transform3D(Basis(Vector3.RIGHT,1.1),Vector3(.06,.16,.15))
 var smashed=phase>s.BREACH or (phase==s.BREACH and s.age>=3.9)
 barrier.collision_layer=0 if smashed else 1
 zone.visible=pos.distance_squared_to(Vector3(0,0,49))<1156.
 if not zone.visible:stamp=s.age;return
 var event=phase==s.BREACH
 var t=s.age if event else (10. if smashed else 0.)
 var dt_hit=t-3.9
 var show_rocks=dt_hit<1.4
 for j in stones.size():
  var rec=stones[j];var b=rec[0]
  b.visible=show_rocks and (not g.phone or j<5 or not smashed)
  if not b.visible:continue
  var d=maxf(dt_hit,0.)
  var side=signf(rec[1].x)
  b.position=rec[1]+Vector3(side*d*(3.3+.25*(j%5)),d*(2.4+float(j%4))-7.1*d*d,-d*(.42+float(j%3)))
  b.scale=Vector3(1.36,1.07+.43*cos(j*5.),1.32)*(1.-.58*smoothstep(.0,.22,d))
  if not smashed and t>3.:b.position.x+=sin(t*48.+j)*.046
  b.rotation=rec[2]+Vector3(d*side*3.,d*4.,d*side*4.)
 eyes.visible=event and t>1.89 and t<3.69
 eyes.position.y=1.22+.29*smoothstep(1.89,3.6,t)
 for j in circles.size():
  var q=circles[j];q.visible=t>1. and t<4.5
  if q.visible:
   var u=fposmod(.74*t+.33*j,1.)
   q.position=Vector3(sin(t)*.33,.076,54.7-.58*t);q.scale=Vector3(u*1.7+.1,.21,u+.1)
 for j in foam.size():
  var drop=foam[j];drop.visible=dt_hit>=0. and dt_hit<1.3
  if drop.visible:drop.position=Vector3(sin(j*16.)*(.7+dt_hit*3.),.4+dt_hit*(5.+j%5)-8.*dt_hit*dt_hit,51.25+cos(j*4.)*dt_hit*3.)
 if event and stamp<=t:
  if stamp<.13 and t>=.13:sizzle.play()
  for beat in [1.49,2.26]:
   if stamp<beat and t>=beat:g.hunt.sound(0,.72)
  if stamp<3.9 and t>=3.9:
   g.hunt.impact_fx.start(Vector2(0.,51.),true,0.);g.hunt.sound(1,.69)
 stamp=t if event else -1.
 var placing=s.choosing or s.work==s.PLACE
 camp.visible=phase>=s.FIRE or placing
 for q in fumes:q.visible=event and t<4.6
 if not camp.visible:return
 var id=s.preview if placing else s.site
 camp.position=s.point(s.PLOTS[id]);camp.rotation.y=PI*.25*(s.facing if placing else s.spin)
 if previewed!=s.choosing:
  previewed=s.choosing
  for child in camp.find_children("*","MeshInstance3D",true,false):
   child.material_overlay=tint if previewed else null
 if s.choosing:tint.albedo_color=Color("42efacaa") if s.build_error(s.me,id)=="" else Color("ff8333b8")
 frame.visible=s.work!=s.PLACE or work_time>.52
 embers.visible=phase>=s.FIRE or (s.work==s.PLACE and work_time>1.46)
 claw.visible=phase in [s.ROAST,s.BREACH,s.BATTLE] or (phase==s.DINNER and (s.prize or s.extra)) or (s.work in [s.LOAD,s.AGAIN] and work_time>.45)
 spit.rotation.x=PI*smoothstep(0.,.65,work_time) if s.work==s.TURN else (PI if smashed or event else 0.)
 frame.rotation.z=-.135 if smashed and phase!=s.DINNER else 0.
 if not embers.visible:return
 drip.visible=(phase==s.ROAST and s.age>=2.) or (event and t<.18)
 drip.position.y=.628-(.39*smoothstep(.0,.18,t) if event else 0.)
 var heat=1.+.11*sin(clock*14.)+.1*sin(clock*23.)+(.74*(1.-smoothstep(.0,.7,t)) if event else 0.)
 light.light_energy=heat*1.28
 for j in flames.size():
  var flame=flames[j]
  flame.scale.y=heat*(1.+.34*sin(clock*7.+j*4.))
  flame.position.y=.165+.13*flame.scale.y
  flame.rotation.z=sin(clock*5.+j)*.33
 for j in sparks.size():
  var u=fposmod(clock*(.7+.03*j)+j*.43,1.)
  sparks[j].position=Vector3(.166*sin(j*4.+u),.21+u*.89,.17*cos(j*4.+u))
  sparks[j].scale=Vector3(.018,.046,.018)*(1.-.95*u)
 if event and t<4.6:
  for j in fumes.size():
   var u=clampf((t-j*.149)/2.56,0.,1.)
   fumes[j].position=camp.position.lerp(Vector3(0,0,51.),u)+Vector3(.16*sin(12.*u+t),.86+.41*sin(PI*u)+.055*cos(j),0.)
   fumes[j].scale=Vector3(.26,.18,.91)*sin(PI*u)

