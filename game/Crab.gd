extends Node3D
var g
var base
const ink="211b32"
const gold="ffb84c"
const red="da3322"
const ivory="fff1d1"
const teal="218887"
const fire="ff8133"

func put(mesh,p,c):
 var m=g.material(c,"",.68 if c in [fire,"68fff5"] else .045).duplicate()
 m.roughness=.41
 if c==gold:m.metallic=.48
 return g.put(mesh,p-base.position if base!=shell else p,m,base)
func oval(x,y,z,w,h,d,c,roll=0.):
 var b=SphereMesh.new();b.radial_segments=14;b.rings=8
 var a=put(b,Vector3(x,y,z),c);a.scale=Vector3(w,h,d);a.rotation.z=roll
 return a
func rod(a,b,r,t,c,n=12):
 var v=CylinderMesh.new();v.bottom_radius=r;v.top_radius=t;v.height=a.distance_to(b);v.radial_segments=n
 var o=put(v,(a+b)/2,c);o.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return o
func disk(y,z,r,t,h,c):
 return rod(Vector3(0,y-h/2,z),Vector3(0,y+h/2,z),r,t,c,32)
func bell(x,y,z):
 oval(x,y,z,.17,.17,.17,gold)
 oval(x,y-.028,z+.08,.032,.05,.018,ink)
 oval(x,y-.013,z+.078,.144,.01,.022,ink)
func crab():
 oval(0,.38,0,1.25,.71,1.02,"9c2624")
 oval(0,.32,.22,1.02,.49,.76,"ff9955")
 disk(.81,-.08,.36,.45,.45,"af552d")
 for i in 20:
  var d=Vector3(cos(i*PI/10),0,sin(i*PI/10))
  rod(Vector3(0,.61,-.08)+d*.36,Vector3(0,1.04,-.08)+d*.45,.056,.07,["efa35a","ce8247","f7b76c"][i%3],6)
 for y in [.68,.96]:disk(y,-.08,.446+(y-.68)*.32,.455+(y-.68)*.32,.066,ink)
 disk(1.04,-.08,.524,.524,.04,gold)
 disk(1.065,-.08,.424,.424,.015,"68fff5")
 for s in [-1,1]:
  for i in 3:
   var hip=Vector3(.31*s,.32,-.43+i*.31)
   var foot=Vector3(s*(1.14-.06*i),-.13,hip.z+(i-1)*.19)
   var upper=pivot(hip)
   base=upper
   rod(hip,hip+Vector3.UP,.095,.067,red)
   base=pivot(hip)
   rod(hip,hip+Vector3.UP,.099,.015,"ad2025")
   oval(hip.x,hip.y,hip.z,.181,.28,.181,gold)
   legs.append([upper,base,hip,foot])
  base=shell
  oval(s*.215,.655,.436,.24,.29,.21,ink)
  oval(s*.215,.65,.533,.092,.155,.042,fire)
  oval(s*.214,.765,.51,.335,.105,.13,red,s*.35)
  var shoulder=Vector3(.36*s,.3,.23)
  base=pivot(shoulder);arms.append(base)
  rod(shoulder,shoulder+Vector3.UP,.11,.145,ink)
  base=pivot(Vector3(.98*s,.642,.59));claws.append(base)
  oval(s*.77,.515,.48,.29,.29,.29,gold)
  oval(s*.98,.642,.59,.58,.68,.48,red,-s*.5)
  # The fixed finger curves up from the inside. The outer thumb opens away from the mask.
  var root=Vector3(s*.98,.642,.59)
  var knuckle=root+Vector3(-s*.193,.382,.009)
  var hook=root+Vector3(-s*.148,.553,.028)
  rod(root+Vector3(-s*.093,.075,0),knuckle,.187,.107,"ed4124")
  oval(knuckle.x,knuckle.y,knuckle.z,.213,.214,.213,"ef4727")
  rod(knuckle,hook,.107,.06,"f65029")
  rod(hook,root+Vector3(s*.005,.645,.059),.061,.009,"ff9944")
  var palm=base
  var hinge=root+Vector3(s*.151,.119,.012)
  base=pivot(hinge);jaws.append(base)
  var bend=hinge+Vector3(.065*s,.262,.037)
  oval(hinge.x,hinge.y,hinge.z,.254,.257,.25,"e83d1c")
  rod(hinge,bend,.129,.073,"ff973a")
  oval(bend.x,bend.y,bend.z,.145,.146,.145,"ffb95e")
  rod(bend,bend+Vector3(-.095*s,.158,.009),.074,.006,"ffda89")
  base=palm
  for i in 3:oval(s*(.93+.084*i),.594+.07*i,.81,.06,.06,.09,gold)
  base=shell
  rod(Vector3(.106*s,.44,.584),Vector3(.074*s,.315,.62),.048,0.,ivory)
 base=pivot(Vector3(0,.24,.595))
 charm=base
 bell(0,.24,.595)
var claws=[]
var legs=[]
var shell
var warning
const REACH=[1.55,1.55,2.05,2.28]
const COSINE=[.34,.34,-1.,.84]
const WIND=[.62,.58,.94,.78]
var arms=[]
var jaws=[]
var charm
var flinch=0.
var recoil=0.
var gait=0.
var block=0.
var left=0.
var trails=[]
var zones=[]
var last_move=-1
var heading=Vector3.ZERO
var spawn_age=0.

var swing=-1
var stride=0.
func pivot(p):
 var a=Node3D.new();shell.add_child(a);a.position=p
 return a
func batch(node):
 # Bake the rigid pieces into one surface per joint, plus luminous accents.
 for glow in [false,true]:
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var count=0
  for piece in node.get_children():
   if not piece is MeshInstance3D or piece.material_override==null:continue
   var mat=piece.material_override
   if (mat.emission_energy_multiplier>.5)!=glow:continue
   var arrays=piece.mesh.surface_get_arrays(0)
   var tr=piece.transform
   var normals=tr.basis.inverse().transposed()
   for i in arrays[Mesh.ARRAY_INDEX]:
    st.set_color(mat.albedo_color)
    st.set_normal((normals*arrays[Mesh.ARRAY_NORMAL][i]).normalized())
    st.add_vertex(tr*arrays[Mesh.ARRAY_VERTEX][i])
    count+=1
   piece.free()
  if count:
   st.index()
   var mat=StandardMaterial3D.new()
   mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.roughness=.49
   mat.emission_enabled=true;mat.emission=Color.WHITE;mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
   mat.emission_energy_multiplier=.83 if glow else .17
   st.set_material(mat)
   var mesh=MeshInstance3D.new();mesh.mesh=st.commit();node.add_child(mesh)
func build(garden):
 g=garden
 shell=Node3D.new();add_child(shell);base=shell
 crab()
 for joint in claws+arms+jaws+[shell,charm]:batch(joint)
 for leg in legs:
  batch(leg[0]);batch(leg[1])
 for i in 2:
  var mat=StandardMaterial3D.new()
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.transparency=1
  mat.cull_mode=2;mat.vertex_color_use_as_albedo=true;mat.blend_mode=1
  var trail=g.put(ImmediateMesh.new(),Vector3.ZERO,mat,self)
  trail.cast_shadow=0;trail.layers=2
  trails.append([trail,[]])
 for i in 4:zones.append(zone(i))
 shell.position.y=-.49
 shell.scale=Vector3.ONE*.70
 warning=MeshInstance3D.new();add_child(warning);warning.position.y=-.46
 warning.material_override=g.material("ff5221","",1.8)
 warning.hide()
func zone(move):
 var slam=move==2
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var arc=acos(COSINE[move])
 var radius=REACH[move]
 for i in 48:
  var a=lerpf(-arc,arc,i/48.)
  var b=lerpf(-arc,arc,(i+1)/48.)
  var u=Vector3(sin(a),0,cos(a));var v=Vector3(sin(b),0,cos(b))
  for p in [u*radius,v*radius,u*(radius-.056),u*(radius-.056),v*radius,v*(radius-.056)]:st.add_vertex(p)
 if not slam:
  for k in [-1,1]:
   var tip=Vector3(k*sin(arc),0,cos(arc))*radius
   var w=Vector3(0,0,.036)
   for p in [Vector3.ZERO,tip,w,w,tip,tip+w]:st.add_vertex(p)
 return st.commit()
func link(node,a,b):
 var d=b-a
 node.position=a
 node.quaternion=Quaternion(Vector3.UP,d.normalized())
 node.scale=Vector3(1.,maxf(.01,d.length()),1.)
func splash():
 for s in [-1,1]:
  var drops=CPUParticles3D.new()
  get_parent().add_child(drops)
  drops.global_position=global_position+Vector3(.62*s,-.452,.76).rotated(Vector3.UP,rotation.y)
  drops.emitting=false;drops.one_shot=true;drops.explosiveness=.93
  drops.amount=32;drops.lifetime=.56;drops.direction=Vector3(s*.36,1.,.14)
  drops.spread=43;drops.initial_velocity_min=1.7;drops.initial_velocity_max=3.8
  drops.gravity=Vector3(0,-12.,0);drops.scale_amount_min=.43;drops.scale_amount_max=1.26
  var bead=SphereMesh.new();bead.radius=.023;bead.height=.085
  bead.radial_segments=6;bead.rings=3;bead.material=g.material("91e4f6","",.77)
  drops.mesh=bead;drops.cast_shadow=0
  drops.finished.connect(drops.queue_free)
  drops.emitting=true
func strike(move):
 if move==2:splash()
 swing=move;recoil=.46;left=0.
func streak(i,active,t):
 var strip=trails[i][0].mesh;var points=trails[i][1]
 while points.size() and t-points[0][2]>.134:points.pop_front()
 if active:
  var hand=claws[i]
  points.append([to_local(hand.global_position),to_local(hand.to_global(Vector3(0,.64,.05))),t])
 strip.clear_surfaces()
 if points.size()<2:return
 strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
 for pair in points:
  var f=clampf(1.-(t-pair[2])/.134,0.,1.)
  strip.surface_set_color(Color(1.,.22,.04,.06*f));strip.surface_add_vertex(pair[0])
  strip.surface_set_color(Color(1.,.72,.24,.83*f));strip.surface_add_vertex(pair[1])
 strip.surface_end()
func walk(dt,motion):
 var speed=motion.length()/maxf(.001,dt)
 gait=lerpf(gait,clampf(speed*.62,0.,1.),1.-exp(-14.*dt))
 if speed>.03:heading=heading.lerp(motion.normalized().rotated(Vector3.UP,-rotation.y),1.-exp(-21.*dt))
 stride+=motion.length()*8.6
 for j in 6:
  var leg=legs[j];var hip=leg[2]
  var phase=stride+PI*(j%2)
  var toe=leg[3]-heading*cos(phase)*.25*gait
  toe.y+=maxf(0.,sin(phase))*.34*gait
  toe.y-=shell.rotation.z*toe.x*.82
  var knee=hip.lerp(toe,.62)+Vector3.UP*(.46+.07*gait*sin(phase))
  link(leg[0],hip,knee);link(leg[1],knee,toe)
func pose(row,dt,motion,t):
 if row[2]<=0:
  spawn_age=0.;recoil=0.;flinch=0.;left=0.;block=0.;warning.hide()
  for line in trails:line[1].clear();line[0].mesh.clear_surfaces()
  return
 var move=int(row[6])
 if spawn_age==0.:rotation.y=row[5]
 spawn_age+=dt
 rotation.y=lerp_angle(rotation.y,row[5],1.-exp(-dt*(31. if row[3] else 14.)))
 if row[3]:
  if not warning.visible or move!=last_move:
   warning.mesh=zones[move];left=float(row[4])
  else:left=clampf(left-dt,float(row[4])-.09,float(row[4]))
  last_move=move
  warning.rotation.y=row[5]-rotation.y
 warning.visible=row[3]
 recoil=maxf(0.,recoil-dt);flinch=maxf(0.,flinch-dt)
 if recoil>0:move=swing
 var progress=clampf(1.-left/WIND[move],0.,1.) if row[3] else 0.
 var load_up=smoothstep(0.,.63,progress)
 var cut=smoothstep(.69,1.,progress)
 var backswing=load_up*(1.-cut)
 var age=.46-recoil
 var follow=1.-smoothstep(.055,.46,age) if recoil>0 else cut
 var snap=sin(PI*clampf(age/.36,0.,1.)) if recoil>0 else 0.
 block=lerpf(block,float(row[7])*(1.-follow),1.-exp(-dt*13.))
 var hit=sin(PI*flinch/.16)
 var easy=(1.-load_up)*(1.-follow)*(1.-block)
 var glance=sin(t*1.93+.75*sin(t*.87))*easy
 var lift=.014*easy*sin(t*2.38)+sin(t*3.7)*.018+.028*gait*absf(sin(stride))
 var twist=[.56,-.39,0.,0.][move]
 var rise=[.025,-.13,.31,-.11][move]
 var drive=[.19,.21,.12,.54][move]
 var crouch=[-.02,.1,-.09,-.04][move]
 var jump=sin(PI*smoothstep(.27,1.,progress)) if move==2 else 0.
 var emerge=1.-smoothstep(0.,.44,spawn_age)
 shell.position=Vector3(.045*gait*sin(stride),-.49+lift+backswing*rise+follow*crouch-.105*block-.33*emerge,drive*follow-.11*backswing-.065*hit)
 shell.rotation=Vector3(-.21*backswing+.16*follow-.13*hit,twist*(backswing-follow*.79)+.104*glance,.038*glance+.07*gait*sin(stride)+.1*hit+twist*.36*(backswing-follow))
 shell.scale.y=.7*(1.-.23*block-.06*hit-.095*snap+.055*jump)
 charm.position=Vector3(.063*sin(t*5.)+.1*shell.rotation.y,.24+.05*jump,.595+.087*follow)
 charm.rotation.z=-.4*sin(stride)*gait
 walk(dt,motion)
 for i in 2:
  var s=i*2-1
  var active=move>=2 or i==move
  var phase=t*2.47+i*2.8+.42*sin(t*1.08)
  var wave=pow(maxf(0.,sin(t*1.42+i*PI)),6.)*easy
  var step=sin(stride+i*PI)*gait
  var idle=Vector3(s*(1.015+.045*cos(phase)+.05*step),.54+.067*sin(phase)+.155*wave+.07*step,.53+.055*cos(phase)+.085*step)
  var draw=Vector3(.68*s,.45,.72)
  var end=Vector3(.93*s,.51,.42)
  var angle=Vector3(.23+.12*cos(phase)-.16*wave,.18*s+.07*glance,-s*(.61+.09*sin(phase)-.25*wave+.09*step))
  var cock=Vector3(.17,.12*s,-.51*s);var finish=Vector3(.28,.16*s,-.43*s)
  if active:
   match move:
    0:
     draw=Vector3(-1.31,.96,.29);end=Vector3(-.16,.73,1.45)
     cock=Vector3(-.62,-.3,.48);finish=Vector3(.85,.9,-.92)
    1:
     draw=Vector3(1.17,.22,.53);end=Vector3(.46,1.06,1.27)
     cock=Vector3(.84,.28,-.48);finish=Vector3(-.4,-.53,.51)
    2:
     draw=Vector3(1.03*s,1.33,.32);end=Vector3(.87*s,.17,1.03)
     cock=Vector3(-.51,0.,-.53*s);finish=Vector3(1.31,0.,-.27*s)
    3:
     draw=Vector3(s*1.39,.76,.49);end=Vector3(s*.28,.54,1.48)
     cock=Vector3(.36,.54*s,-.78*s);finish=Vector3(1.31,-.29*s,.17*s)
  var palm=idle.lerp(draw,backswing).lerp(end,follow)
  if active:palm.z+=.1*snap
  palm=palm.lerp(Vector3(.34*s,.66,.91),block)
  var hand=claws[i];hand.position=palm
  hand.rotation=angle.lerp(cock,backswing).lerp(finish,follow).lerp(Vector3(.19,0.,s*.41),block)
  var jaw=jaws[i]
  jaw.position=palm+hand.basis*Vector3(s*.151,.119,.012)
  var flex=.17+.115*sin(phase*1.6)+.17*wave
  if active:flex=lerpf(lerpf(flex,.51,backswing),-.28,follow)
  jaw.basis=hand.basis*Basis(Vector3.BACK,-s*lerpf(flex,-.19,block))
  link(arms[i],Vector3(.36*s,.3,.23),palm)
  streak(i,active and ((row[3] and progress>.68) or recoil>.34),t)


func resting_pose(seconds):
 if seconds<0.:
  rotation.z=0.
  return
 var slump=smoothstep(0.,.8,30.-seconds)
 rotation.z=.17*slump
 position.y=.385-.135*slump-.85*smoothstep(0.,1.,1.-seconds)
 shell.rotation=Vector3(.12,0.,.18)*slump
 shell.position=Vector3(0,-.49,0)
 for i in 2:
  var side=i*2-1
  var palm=Vector3(side*1.09,.53-.37*slump,.45)
  var hand=claws[i]
  hand.position=palm
  hand.rotation=Vector3(.54*slump,.18*side,-side*(.61+.61*slump))
  jaws[i].position=palm+hand.basis*Vector3(side*.151,.119,.012)
  jaws[i].basis=hand.basis
  link(arms[i],Vector3(.36*side,.3,.23),palm)
