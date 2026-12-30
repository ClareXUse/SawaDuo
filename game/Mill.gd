extends Node3D
# Local origin at the foot of the mill. +X is left from the red bridge.
var routes=preload("MillRoutes.gd").new()
var field
var timber
var beam
var trim
var slate
var metal
var joint
var stones=[]
var pane
var glow
var dark
var planks
var rotor=Node3D.new()
var groups={}
var cube=BoxMesh.new()
var drum=CylinderMesh.new()
var moving=false
var assembly
var rng=RandomNumberGenerator.new()
func part(m,x,y,z,w,h,d,rz=0.,rx=0.,mesh=null):
 var parent=rotor if moving else (assembly if assembly else self)
 var key=[m,parent,mesh]
 if not groups.has(key):groups[key]=[]
 var b=Basis.from_euler(Vector3(rx,0.,rz))*Basis.from_scale(Vector3(w,h,d))
 groups[key].append(Transform3D(b,Vector3(x,y,z)))
func commit():
 for key in groups:
  var node=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=key[2] if key[2] else cube
  var list=groups[key];mm.instance_count=list.size()
  for i in list.size():mm.set_instance_transform(i,list[i])
  node.multimesh=mm;node.material_override=key[0]
  if key[1]!=self and key[0] is StandardMaterial3D and key[0].uv1_world_triplanar:
   node.material_override=field.g.moving_timber(key[0],mm.mesh==drum)
  if key[0]==glow or key[0]==pane:node.cast_shadow=0
  if key[1]!=self and key[1]!=rotor and not (key[1]==routes or routes.is_ancestor_of(key[1])):
   node.visibility_range_end=26.
   node.visibility_range_end_margin=2.
  if key[1]==routes or routes.is_ancestor_of(key[1]):node.visibility_range_end=84.;node.visibility_range_end_margin=5.
  key[1].add_child(node)
 groups.clear()
func build(f):
 field=f
 name="MingquanMill"
 position=Vector3(f.AX,6.44,102.)
 var g=f.g
 rng.seed=31971
 timber=g.material("d49d73","oak.jpg")
 beam=g.material("81523c","oak.jpg")
 trim=g.material("f0be89","oak.jpg")
 slate=g.material("526071","oak.jpg")
 joint=g.material("413933","oak.jpg")
 planks=g.material("ab7352","oak.jpg")
 metal=f.copper
 dark=f.coal
 pane=g.material("e8ab68","",.69)
 glow=g.material("ffc076","",1.54)
 var img=f.mineral_map.get_image()
 img.clear_mipmaps()
 img.convert(Image.FORMAT_RGBA8)
 var bytes=img.get_data()
 for i in range(0,bytes.size(),4):
  var gray=clampi(148+int(bytes[i+2]*.59),120,251)
  bytes[i]=gray;bytes[i+1]=gray;bytes[i+2]=gray
 img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,bytes)
 img.generate_mipmaps()
 var grit=ImageTexture.create_from_image(img)
 for tone in ["b8b2a3","998f7e","d0c4ac","aaa591"]:
  var m=g.material(tone,"stone2.jpg").duplicate()
  m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3(.26,.26,.26)
  m.albedo_texture=grit;m.albedo_color=Color(tone)
  m.emission_enabled=true;m.emission=Color(tone);m.emission_energy_multiplier=.029
  m.normal_enabled=true;m.normal_texture=g.grain;m.normal_scale=.15
  stones.append(m)
 drum.radial_segments=24;drum.height=1.;drum.top_radius=.5;drum.bottom_radius=.5
 g.light(position+Vector3(0,3.,-2.),7.,4.)
 g.light(position+Vector3(0,9.,-3.),8.,2.1)
 terrace()
 g.light(position+Vector3(8.,6.,-5.),8.,2.6)
 cliff()
 arcade()
 lodge(-13.8,9.65,1.,12.4,6.3)
 lodge(15.4,10.1,1.,10.,6.6)
 lodge(0.,12.,7.84,10.4,10.28)
 lift()
 millwheel()
 race()
 routes.build(self)
 commit()
 rig.build(self)
func masonry(x,y,z,w,h,d):
 var nx=ceili(w/1.23)
 var ny=ceili(h/.56)
 var a=w/nx;var b=h/ny
 part(joint,x,y+h*.5,z+.085,w,h,d)
 for j in ny:
  for i in range(nx+j%2):
   var l=maxf(0.,(i-.5*(j%2))*a)
   var r=minf(w,(i+1.-.5*(j%2))*a)
   part(stones[rng.randi()%4],x-w*.5+(l+r)*.5,y+b*(j+.5),z,r-l-.021,b-.021,d+rng.randf_range(-.03,.04))
func arcade():
 # Continuous backing, recessed arch bays, piers and individual voussoirs.
 # Leave space behind the facade for the full height of the ropes.
 part(joint,-6.645,7.96,3.9,6.21,7.93,2.)
 part(joint,5.645,7.96,3.9,4.21,7.93,2.)
 part(joint,0,7.96,2.743,7.1,7.93,.227)
 masonry(-7.11,0.,1.66,1.34,9.53,2.68)
 masonry(8.48,0.,2.78,4.21,11.55,2.58)
 for x in [-6.,-2.,2.,6.]:
  if absf(x)!=2.:masonry(x,-.6,.83,1.04,8.8,2.8)
  else:masonry(x,0.,.83,1.04,8.2,2.8)
  part(stones[2],x,8.16,.72,1.31,.31,3.1)
  part(stones[1],x,7.92,.75,1.14,.16,3.)
 for x in [-4.,0.,4.]:
  for j in 19:
   var t=PI*(j+.5)/19.
   var key=j==9
   part(stones[j%4],x+1.75*cos(t),8.24+1.75*sin(t),.85,.62 if key else .51,.329,3.22 if key else 2.91,t)
   var dx=2.*cos(t)
   var bottom=8.24+1.95*sin(t)
   part(stones[1],x+dx,(bottom+10.4)*.5,.95,.351,10.4-bottom,2.8)
  if x!=0:
   part(beam,x,4.3,1.85,3.14,8.7,.5)
   for i in 9:part(planks,x-1.36+i*.34,4.4,1.54,.316,8.8,.17)
   for y in [1.,4.,6.6,8.]:part(beam,x,y,1.35,3.23,.22,.26)
   window(x,5.18,1.375,1.66)
 masonry(0,10.26,.94,13.,1.74,3.1)
 part(stones[2],0,11.96,.92,13.4,.22,3.42)
 rail(0,12.,-.63,12.6)
 for s in [-1,1]:
  var x=-13.8 if s<0 else 15.4
  var h=9.65 if s<0 else 10.1
  var w=12.2 if s<0 else 9.8
  masonry(x,-1.,1.38,w,h+1.,5.5)
  for j in 4:
   var px=x+(j-1.5)*(w-.6)/3.
   part(stones[1],px,h*.46,-1.5,.86,h*1.09,.85)
   part(stones[2],px,h-.62,-1.52,1.18,.36,1.04)
   part(beam,px,h-1.56,-2.18,.31,3.25,.31,0.,-.58)
  for j in 3:window(x+(j-1)*(w-.6)/3.,h-3.8,-1.45,1.22)
  for j in 4:
   var px=x+(j-1.5)*(w-.6)/3.
   for y in [3.1,7.3,8.55]:part(stones[2],px,y,-1.55,.944,.176,.91)
  for s2 in [-1,1]:
   var px=x+s2*(w*.5-.25)
   part(beam,px,h+2.424,-3.21,.041,1.074,.041)
   part(pane,px,h+1.87,-3.21,.279,.49,.266)
   for off in [-.26,.26]:part(joint,px,h+1.87+off,-3.21,.38,.09,.38)
  part(beam,x,h-.27,-1.84,w+.1,.33,.26)
  part(stones[2],x,h-5.14,-1.52,w,.19,.42)
func window(x,y,z,w):
 part(beam,x,y,z,w+.29,1.92,.19)
 part(pane,x,y,z-.114,w,1.61,.073)
 for k in range(-2,3):part(beam,x+k*w*.25,y,z-.17,.053,1.68,.068)
 for j in [-1,0,1]:part(beam,x,y+j*.42,z-.174,w,.065,.075)
 part(trim,x,y-.884,z-.19,w+.39,.136,.33)
func rail(x,y,z,w):
 var n=ceili(w/1.48)
 for i in n+1:
  var px=x-w*.5+w*i/n
  part(beam,px,y+.52,z,.125,1.05,.125)
  part(metal,px,y+1.07,z,.154,.066,.154)
 for j in [ .18,.86,1.]:part(timber,x,y+j,z,w+.18,.104,.116)
 for i in n*4:part(beam,x-w*.5+(i+.5)*w/(4*n),y+.53,z,.052,.72,.052)
func lodge(x,y,z,w,d):
 var front=z-d*.5
 if y<12.:
  part(beam,x,y-.17,z-.49,w+.3,.34,d+1.33)
  part(planks,x,y+1.54,z,w,3.08,d)
 else:
  part(beam,0,11.845,2.132,w+.3,.31,1.91)
  part(planks,0,16.141,front,w,2.34,.233)
  part(beam,0,15.146,front-.159,w+.06,.284,.234)
  for s in [-1,1]:
   part(planks,s*5.11,14.641,z,.178,5.29,d)
   part(timber,s*3.372,13.5,13.091,3.647,3.,.187)
 for k in 13:part(timber if k%3 else planks,x,y+.123+k*.235,front-.039,w,.218,.077)
 var n=roundi(w/2.52)
 for i in n+1:
  var px=x-w*.5+i*w/n
  part(beam,px,y+1.57,front-.156,.191,3.27,.24)
  part(beam,px,y+2.89,front-.31,.145,.99,.15,0.,-.89)
  part(beam,px,y-.38,front-.51,.206,.244,1.92)
  if i<n:
   if i==1 and x!=15.4:
    part(beam,px+w/(2*n),y+1.25,front-.21,1.57,2.55,.16)
    for k in 8:part(planks,px+w/(2*n)+.169*(k-3.5),y+1.23,front-.32,.153,2.33,.09)
   else:window(px+w/(2*n),y+1.62,front-.19,1.39)
 rail(x,y,front-1.045,w)
 for side in [-1,1]:
  for j in 8:
   part(planks,x+side*w*.501,y+3.04+j*.171,z,.166,.18,d*(1.-j*.126))
  for j in 4:
   part(beam,x+side*w*.502,y+1.5,front+d*j/3.,.24,3.13,.18)
 roof(x,y+(7.65 if y==12. else 4.5),z,w+.99,d+1.76)
func roof(x,y,z,w,d):
 for s in [-1,1]:
  var tilt=s*.39
  var dz=d*.25*s
  part(slate,x,y-d*.103,z+dz,w,.19,d*.544,0.,tilt)
  part(beam,x,y-d*.206-.096,z+dz*2,w+.16,.23,.211)
  part(trim,x,y-d*.206-.193,z+dz*2,w+.19,.042,.228)
  for j in 11:
   var q=(j+.5)/11.
   part(slate,x,y+.111-d*.206*q,z+dz*2*q,w+.037,.063,d*.052,0.,tilt)
  for i in range(ceili(w/.38)):
   part(joint,x-w*.5+.19+i*.38,y-d*.103-.13,z+dz,.091,.118,d*.54,0.,tilt)
  for e in [-1,1]:part(beam,x+e*w*.5,y-d*.103,z+dz,.146,.26,d*.55,0.,tilt)
 part(joint,x,y+.146,z,w+.32,.25,.32)
func lift():
 for s in [-1,1]:
  for i in 7:part(stones[i%4],s*1.21,-.04,-1.-i*.96,2.39,.123,.943)
  for h in [2.62,6.97]:lantern(s*1.3,h,.08,.77)
  for j in 11:
   var x=s*rng.randf_range(4.5,19.)
   if x>5. and x<12.:continue
   part(field.g.surface("fern_02"),x,1.12,-5.25,2.84,2.76,2.31,0.,j*.46,field.g.frond)
 part(beam,0,4.,.13,3.59,.26,.31)
 roof(0,4.22,-.78,4.86,3.24)
 for j in 15:part(beam,-1.4+j*.2,6.62,1.66,.105,4.89,.15)
 furnish()
func millwheel():
 add_child(rotor);rotor.name="OvershotWheel"
 rotor.position=Vector3(8.49,3.86,-2.21)
 moving=true
 for s in [-1,1]:
  for i in 48:
   var t=TAU*i/48.
   var a=cos(t);var b=sin(t)
   part(timber,3.46*a,3.46*b,.63*s,.31,.469,.172,t)
   part(beam,3.27*a,3.27*b,.667*s,.089,.439,.161,t)
   part(metal,3.48*a,3.48*b,.731*s,.09,.086,.049,t)
   if i%4==0:
    part(timber,1.88*a,1.88*b,.43*s,3.26,.227,.22,t)
    part(beam,.87*a,.87*b,.446*s,.153,.46,.24,t)
   if s>0 and i%2==0:
    part(planks,3.36*a,3.36*b,0,.72,.129,1.47,t+.29)
    part(timber,3.07*a,3.07*b,0,.13,.841,1.27,t)
  part(beam,0,0,.55*s,1.43,.43,1.43,0.,PI*.5,drum)
  part(metal,0,0,.779*s,1.05,.088,1.05,0.,PI*.5,drum)
 part(joint,0,0,.92,.544,4.83,.544,0.,PI*.5,drum)
 moving=false
 masonry(8.49,-.8,-3.75,1.09,4.49,1.01)
 part(beam,8.49,3.65,-3.75,1.37,.29,1.39)
 part(metal,8.49,3.98,-3.75,.72,.33,.44)
func _process(dt):
 if not field.g.suspend_fx:rotor.rotate_z(dt*.27)
func cliff():
 # A continuous rim under the high ground, backed into the original terrain.
 for side in [-1,1]:
  part(joint,side*23.2,3.62,7.4,35.8,16.64,5.7)
  part(field.g.material("707343","oak.jpg"),side*23.874,11.65,8.611,36.289,.67,8.389)
 part(field.g.material("707343","oak.jpg"),0,11.65,30.1,84.,.67,34.7)
 for s in [-1,1]:
  for i in 18:
   var x=s*rng.randf_range(9.8,15.)
   var z=14.+i*1.72
   field.tree(field.AX+x,102.+z,rng.randf_range(6.,12.),[0,2,0,1][i%4],false)
   part(field.rockmat,s*8.2,12.,z,3.9,2.6,3.8,.1*i,.4,field.riverstone)
   part(field.g.surface("fern_02"),s*6.94,12.47,z,2.78,1.82,2.73,0.,.32*i,field.g.frond)
 for i in 86:
  var x=rng.randf_range(-40.,40.)
  var z=rng.randf_range(7.,34.)
  if absf(x)<10.:continue
  var h=rng.randf_range(6.,15.)
  field.tree(field.AX+x,102.+z,h,[0,0,1,2,3][i%5],false)
 for s in [-1,1]:
  for i in 18:
   var x=s*(24.7+i*1.12)
   for j in 3:
    part(field.rockmat,x,1.2+4.2*j,rng.randf_range(-1.,3.),rng.randf_range(6.,8.),rng.randf_range(6.,8.),7.,rng.randf_range(-.9,.9),.1,field.riverstone)
  for i in 41:
   var x=rng.randf_range(5.35,24.)*s
   var h=rng.randf_range(1.,3.7)
   if s>0 and x<12.:continue
   part(field.rockmat,x,.14,-2.8-rng.randf_range(0.,2.3),h*1.47,h,h,.21*i,.32,field.riverstone)
   if i%4==0:part(field.g.surface("fern_02"),x,h*.28,-4.85,2.,2.,2.,.1,.2,field.g.frond)
func race():
 var water=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode cull_disabled;
 uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
 varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
  bool vertical=world.y>11.0 && world.y<18.74;
  vec2 uv=vertical?vec2(world.x*.71,-world.y*.115):world.xz*.41;
  float a=texture(grain,uv-vec2(0.,TIME*.52)).b;
  float b=texture(grain,uv*vec2(3.,1.6)-vec2(0.,TIME*1.1)).r;
  float streak=texture(grain,uv*vec2(1.6,.53)-vec2(0.,TIME*.34)).b;
  float froth=smoothstep(.31,.79,a*.58+b*.22+streak*.36)*(vertical?1.:.23);
  ALBEDO=mix(vec3(.075,.24,.287),vec3(.65,.85,.82),froth);
  EMISSION=vec3(.045,.1,.14)+vec3(.235,.32,.33)*froth;
  ROUGHNESS=.28;
 }"""
 water.shader=shader;water.set_shader_parameter("grain",field.mineral_map)
 for s in [-1,1]:
  part(stones[1],8.47+s*1.25,12.26,4.46,.33,.72,13.)
  part(beam,8.47+s*1.25,11.74,.7,.36,.29,5.64)
  part(beam,8.47+s*1.25,9.87,.68,.3,4.94,.31,0.,-.8)
 part(stones[2],8.47,11.91,4.46,2.63,.35,13.)
 part(water,8.47,12.21,4.46,2.23,.14,13.1)
 part(water,8.47,9.66,-2.05,2.17,5.13,.28)
 for i in 14:
  var h=rng.randf_range(4.98,5.76)
  part(water,7.46+i*.153,12.21-h*.5,-2.18,.052,h,.055,0.,rng.randf_range(.006,.046))
 part(water,8.49,.108,-2.4,8.4,.066,5.08)
 for s in [-1,1]:
  for j in 9:part(stones[j%4],8.49+s*4.23,.14,-.34-j*.55,.29,.53,.535)
 for j in 15:part(stones[j%4],4.56+j*.56,.17,-4.99,.544,.52,.27)

func terrace():
 # Stair landing before the mill and a stone retaining course on the valley side.
 part(field.g.material("706944","oak.jpg"),0,-1.92,-.1,79.,3.8,12.4)
 for s in [-1,1]:
  masonry(s*12.,-3.49,-6.13,19.6,3.47,.62)
  part(stones[1],s*12.,.02,-6.13,19.68,.18,.87)
  for k in 4:
   var x=s*(2.62+k*2.66)
   part(stones[0],x,.43,-6.11,.32,.97,.32)
   part(beam,x,.96,-6.11,.39,.122,.38)
  for h in [.35,.78]:part(beam,s*6.6,h,-6.11,8.12,.116,.14)
  for j in 32:
   var x=s*rng.randf_range(3.5,33.)
   var w=minf(rng.randf_range(1.6,5.55),absf(x)-2.22)
   part(field.rockmat,x,-2.59,-6.28,w,w*1.39,w,.231*j,.45,field.riverstone)
  for i in 3:
   var z=-4.1-i*2.4
   var y=-maxf(0.,-z-6.)*.82
   var x=s*2.37
   part(stones[0],x,y+.36,z,.48,.83,.48)
   part(beam,x,y+.84,z,.55,.15,.55)
   part(glow,x,y+1.12,z,.31,.47,.31)
   for k in [-1,1]:part(beam,x+k*.175,y+1.12,z-.18,.048,.49,.043)
   part(slate,x,y+1.4,z,.62,.136,.62)
   part(metal,x,y+1.51,z,.088,.12,.086)
 for j in 16:
  var y=-.1875*(j+.5)
  part(stones[j%4],0,y,-6.35-j*.217,4.35,.208,.248)
 for i in 47:
  var x=rng.randf_range(-22.,22.)
  var z=rng.randf_range(10.,31.)
  if absf(x)<9.:continue
  part(field.rockmat,x,12.,z,2.,1.44,2.,0.,.3*i,field.riverstone)
 for s in [-1,1]:
  for j in 22:part(stones[(j+1)%4],s*1.04,12.,13.65+j*1.29,2.04,.075,1.27)

# Moving parts are batched in the same local reference frame as the fixed mill.
var car=Node3D.new()
var leaves=[]
const ENTRY=.4
const LOW=6.16
const HIGH=10.44
const TOP=12.
var direction=0
var door=0.
var door_target=0.
var next_sync=0.
var next_use=0.
var lift_y=0.
var car_light=OmniLight3D.new()
func lantern(x,y,z,k):
 part(pane,x,y,z,.39*k,.63*k,.39*k)
 for s in [-1,1]:
  part(beam,x,y+s*.34*k,z,.51*k,.08*k,.51*k)
  part(metal,x,y+s*.257*k,z,.427*k,.036*k,.427*k)
  for t in [-1,1]:part(joint,x+s*.196*k,y,z+t*.196*k,.041*k,.666*k,.041*k)
 part(metal,x,y-.444*k,z,.105*k,.17*k,.105*k)
func rosette(x,y,z,r,face=-1):
 part(joint,x,y,z,r*2.09,.091,r*2.09,0.,PI*.5,drum)
 part(beam,x,y,z+face*.041,r*1.89,.072,r*1.89,0.,PI*.5,drum)
 for j in 16:
  var t=TAU*j/16
  part(trim,x+cos(t)*r*.875,y+sin(t)*r*.875,z+face*.085,r*.107,r*.35,.052,t)
  if j%2==0:part(metal,x+cos(t)*r*.51,y+sin(t)*r*.51,z+face*.093,r*.72,r*.085,.048,t+.15)
 part(metal,x,y,z+face*.109,.436*r,.079,.436*r,0.,PI*.5,drum)
func workshop_details():
 for s in [-1,1]:
  rosette(s*3.57,2.13,2.29,.56,1)
  part(beam,s*3.57,2.13,2.,.16,.16,.63)
  part(beam,s*3.57,1.37,2.31,2.07,.126,.35)
  for j in [-1,1]:part(beam,s*3.57+j*.74,1.17,2.14,.111,.51,.134,0.,.74)
func lift_hardware():
 for s in [-1,1]:
  var z=8.3+s*1.77
  part(joint,1.522,1.23,z,.38,.71,.092)
  var lamp=MeshInstance3D.new()
  lamp.mesh=cube;lamp.material_override=glow
  lamp.scale=Vector3(.186,.066,.039)
  lamp.position=Vector3(1.522,1.465,z-s*.072)
  car.add_child(lamp);indicators.append(lamp)
var indicators=[]
func leaf_pair(z,y,id):
 for s in [-1,1]:
  assembly=Node3D.new();add_child(assembly)
  assembly.name="Door%d_%d"%[id,s+1]
  leaves.append([assembly,s,id])
  var x=s*.631
  var h=2.67 if id==0 else 2.43
  for k in [-1,1]:
   part(beam,x+k*.574,y+h*.5,z,.102,h,.136)
   for level in [.25,h-.23]:part(metal,x+k*.574,y+level,z,.12,.086,.165)
  for level in [.091,.94,h-.094]:part(timber,x,y+level,z,1.21,.144,.152)
  for j in 8:
   var px=x+(j-3.5)*.133
   part(planks,px,y+.494,z,.128,.77,.095)
   part(beam,px,y+(h+.938)*.5,z,.048,h-.99,.081)
  if id==0:
   part(pane,x,y+(h+.938)*.5,z+.054,1.04,h-1.11,.015)
   for level in [1.34,1.75,2.16]:part(timber,x,y+level,z,1.12,.048,.18)
   for face in [-1,1]:
    part(metal,s*.146,y+1.12,z+face*.119,.055,.404,.063)
    for v in [.948,1.301]:part(metal,s*.146,y+v,z+face*.092,.09,.052,.1)
 assembly=null
var guards=[]
func landing_screen(z,y,id):
 for s in [-1,1]:
  assembly=Node3D.new();add_child(assembly)
  assembly.name="Landing%d_%d"%[id,s+1]
  leaves.append([assembly,s,id])
  var x=s*.63
  for j in 7:
   part(beam,x+(j-3)*.191,y+.533,z,.064,.94,.068)
  for v in [.14,.96]:
   part(timber,x,y+v,z,1.249,.116,.125)
   part(metal,x,y+v+.059,z,1.232,.022,.13)
  for t in [-1,1]:
   part(joint,x+t*.572,y+.521,z,.093,1.028,.111)
   part(metal,x+t*.572,y+1.026,z,.117,.054,.131)
  part(metal,x,y+.551,z,.289,.289,.098,PI*.25)
  part(joint,x,y+.551,z,.192,.192,.103,PI*.25)
  part(trim,x,y+.551,z,.075,.075,.11,PI*.25)
 assembly=null

func bridge(level):
 var h=level*4.
 # The deck ends at the back sill. Nothing runs along the sides of the car.
 part(joint,0,h-.135,10.36,3.04,.221,.213)
 part(metal,0,h-.026,10.36,2.65,.049,.213)
 for j in 11:part(timber if j%4 else planks,0,h-.074,10.58+j*.223,2.79,.146,.217)
 for s in [-1,1]:
  part(beam,s*1.144,h-.233,11.626,.227,.224,2.716)
  part(beam,s*1.144,h-.794,12.061,.164,1.831,.165,0.,-.864)
  for j in 10:
   var z=10.614+j*.197
   var strong=j%3==0
   var w=.139 if strong else .063
   part(beam if strong else timber,1.304*s,h+.483,z,w,1.06,w)
   if strong:part(metal,1.304*s,h+.914,z,w+.031,.121,w+.031)
  for v in [.143,1.024]:part(planks,1.304*s,h+v,11.546,.152,.115,2.089)
  part(trim,1.304*s,h+1.084,11.546,.16,.034,2.095)
  part(beam,s*1.482,h+1.47,12.392,.237,3.17,.268)
  part(beam,s*1.921,h+2.434,12.255,.184,.184,.589)
  lantern(s*1.921,h+1.973,12.009,.875)
  for k in [.13,.4,2.541,2.791]:part(metal,s*1.482,h+k,12.392,.265,.067,.297)
 part(planks,0,h+3.426,12.891,3.26,.887,.224)
 part(beam,0,h+2.926,12.387,3.89,.312,.41)
 part(slate,0,h+3.031,12.33,4.158,.103,.617)
 part(joint,0,h+2.912,12.167,.916,.355,.103)
 for j in level+1:part(trim,(j-level*.5)*.158,h+2.912,12.103,.081,.217,.051,-.14)
 landing_screen(HIGH,h,[0,3,4,2][level])
 field.g.light(position+Vector3(0,h+2.17,11.45),4.92,3.15)
 if level==3:return
 # Both annexes are cut into the rock behind the bridge.
 part(beam,0,h-.16,14.427,7.14,.237,3.321)
 for j in 20:part(planks if j%3 else timber,(j-9.5)*.351,h-.039,14.451,.344,.078,3.34)
 part(beam,0,h+1.834,16.137,7.14,3.683,.205)
 for j in 22:part(planks,(j-10.5)*.317,h+1.591,16.007,.31,3.222,.093)
 part(joint,0,h+3.272,14.436,7.21,.143,3.55)
 for j in 7:part(beam,(j-3)*1.061,h+3.139,14.436,.124,.166,3.55)
 for s in [-1,1]:
  part(planks,s*3.552,h+1.616,14.463,.191,3.318,3.464)
  for z in [13.249,15.82]:part(beam,s*3.376,h+1.579,z,.18,3.232,.18)
  lantern(s*2.639,h+2.544,13.41,.699)
 field.g.light(position+Vector3(0,h+2.28,14.42),5.22,4.64)

func well():
 # Glazed bays close the upper front without a floor projecting into the well.
 for j in 3:
  var h=4.*j+4.
  part(beam,0,h+1.971,2.929,7.17,3.971,.166)
  part(planks,0,h+1.937,3.02,6.727,3.478,.114)
  for x in [-2.116,0.,2.116]:
   part(joint,x,h+1.95,3.119,1.962,2.741,.154)
   part(pane,x,h+1.95,3.196,1.71,2.425,.052)
   for t in 7:part(beam,x+.226*(t-3),h+1.95,3.242,.054,2.527,.061)
   for y in [.735,1.151,2.691,3.158]:part(beam,x,h+y,3.252,1.88,.069,.086)
   part(trim,x,h+.611,3.221,2.022,.091,.273)
  for s in [-1,1]:part(beam,s*3.257,h+1.923,3.156,.215,4.012,.259)
  part(beam,0,h+3.798,3.12,7.02,.283,.289)
  field.g.light(position+Vector3(0,h+1.973,4.127),5.11,2.01)
 part(joint,0,-.762,9.369,10.2,.353,6.373)
 masonry(0,-.71,12.943,10.24,4.692,.386)
 masonry(0,15.,12.943,10.24,2.37,.386)
 for s in [-1,1]:
  masonry(s*3.321,3.98,12.943,3.649,8.02,.386)
  # The highland door slides into this pocket between the two wall faces.
  masonry(s*3.321,12.,12.431,3.649,3.004,.129)
  part(beam,s*3.03,8.575,12.425,.209,17.393,.212)
  part(joint,s*5.118,8.344,7.801,.29,17.975,10.108)
  for z in [3.017,5.826,10.677,12.404]:
   part(beam,s*4.859,8.53,z,.248,17.45,.232)
  for j in 4:
   var h=4.*j
   if s>0:part(beam,0,h+3.649,12.643,10.124,.271,.293)
   part(beam,s*4.846,h+3.667,7.88,.22,.279,10.113)
   part(beam,s*4.856,h+1.821,4.455,.17,4.54,.162,0.,.658)
   for z in [7.171,9.309]:
    part(beam,s*4.933,h+1.946,z,.158,2.58,1.879)
    part(pane,s*4.846,h+1.946,z,.088,2.233,1.54)
    for k in 5:part(joint,s*4.783,h+1.946,z+(k-2)*.297,.087,2.251,.045)
    for v in [.787,1.302,2.591,3.105]:part(beam,s*4.743,h+v,z,.151,.074,1.859)
  # Raking shores frame four plumb runners, with a separate counterweight track.
  for z in [6.68,9.92]:
   part(beam,s*2.259,8.043,z,.27,16.997,.272)
   part(trim,s*2.105,8.043,z,.054,16.976,.148)
   part(timber,s*3.199,8.039,z,.207,16.615,.213,s*.096)
   for j in 5:part(metal,s*2.259,.293+j*3.943,z,.317,.196,.319)
   part(stones[1],s*3.972,-.203,z,.635,.898,.656)
  for x in [2.315,2.941]:part(joint,s*x,8.098,8.3,.103,16.72,.162)
  part(beam,s*2.027,16.614,6.832,.249,.236,4.377)
  part(beam,s*2.256,16.661,8.283,.246,.212,3.753)
  for z in [5.535,8.791]:part(beam,s*2.84,16.62,z,4.288,.228,.201)
  part(beam,s*3.892,8.786,5.922,.211,15.729,.22)
  part(stones[2],s*3.892,.466,5.922,.432,.926,.438)
  for j in 4:part(metal,s*3.892,1.043+4.*j,5.922,.241,.166,.241)
 for z in [4.73,6.68,9.92]:part(beam,0,16.893,z,9.879,.231,.244)
 part(planks,0,17.276,7.84,10.27,.211,10.37)
 for j in 9:part(beam,(j-4)*1.114,17.107,7.84,.103,.16,10.34)
 field.g.light(position+Vector3(0,15.391,6.57),6.51,4.29)
 for level in [1,2,3]:bridge(level)

func platform():
 car.name="LiftCar";add_child(car);assembly=car
 part(beam,0,-.151,8.3,3.887,.142,3.811)
 for j in 16:part(timber if j%3 else planks,(j-7.5)*.241,-.044,8.3,.236,.088,3.818)
 for x in [-1.72,-.84,0.,.84,1.72]:part(beam,x,-.232,8.3,.113,.079,3.773)
 part(beam,0,2.909,8.3,3.954,.243,.278)
 part(trim,0,2.805,8.3,3.897,.056,.311)
 for s in [-1,1]:
  part(joint,0,-.127,8.3+s*1.875,3.89,.235,.086)
  part(metal,0,-.013,8.3+s*1.858,3.84,.039,.087)
  part(beam,s*1.853,2.932,8.3,.16,.194,3.694)
  part(beam,s*1.858,1.461,8.3,.154,2.938,.151)
  for t in [-1,1]:
   var z=8.3+t*1.77
   part(beam,s*1.858,1.464,z,.151,2.949,.153)
   part(planks,s*1.857,2.578,z-.29*t,.113,.827,.121,0.,-.83*t)
   for h in [.13,1.069,2.747]:part(metal,s*1.858,h,z,.187,.087,.191)
   part(beam,s*1.858,2.87,z-.316*t,.407,.076,.091)
   lantern(s*1.655,2.552,z-.316*t,.605)
   for h in [.16,.993]:part(planks,1.55*s,h,z,.599,.112,.118)
   part(beam,1.303*s,.544,z,.095,1.054,.107)
  for j in 13:part(timber,s*1.842,.561,6.614+j*.28,.062,.971,.063)
  for h in [.194,.993]:part(planks,s*1.842,h,8.3,.134,.119,3.664)
  part(trim,s*1.842,1.06,8.3,.14,.035,3.647)
  # A retracting rail sits inside each fixed landing gate.
  var rail_node=Node3D.new();car.add_child(rail_node);guards.append(rail_node)
  assembly=rail_node
  for j in 11:part(beam,(j-5)*.229,.492,8.3+s*1.77,.058,.89,.067)
  for h in [.137,.967]:part(timber,0,h,8.3+s*1.77,2.449,.123,.102)
  part(metal,0,1.034,8.3+s*1.77,2.45,.029,.12)
  assembly=car
 lift_hardware()
 car_light.position=Vector3(0,2.34,8.3);car_light.light_color=Color("ffce95")
 car_light.light_energy=2.19;car_light.omni_range=4.74;car.add_child(car_light)
 assembly=null

func furnish():
 for i in 27:part(timber if i%3 else planks,(i-13)*.388,-.067,3.29,.382,.135,5.737)
 part(beam,0,3.164,ENTRY,3.061,.919,.21)
 rosette(0,3.119,.21,.389)
 part(beam,0,3.734,1.511,10.6,.282,2.861)
 part(beam,0,3.441,2.819,10.42,.327,.254)
 part(joint,0,-.111,6.239,3.261,.194,.218)
 part(metal,0,-.015,6.237,2.585,.032,.218)
 for s in [-1,1]:
  part(beam,s*1.38,1.58,ENTRY,.246,3.21,.34)
  part(beam,s*1.39,.566,LOW-.228,.217,1.199,.224)
  part(metal,s*1.39,1.183,LOW-.228,.256,.071,.248)
  part(beam,s*2.84,3.25,2.71,.047,.92,.047)
  lantern(s*2.84,2.74,2.71,.94)
  part(beam,s*3.91,.477,LOW,2.249,.916,.172)
  part(timber,s*3.91,.98,LOW,2.327,.121,.24)
 workshop_details()
 leaf_pair(ENTRY,0.,0)
 landing_screen(LOW,0.,1)
 field.g.light(position+Vector3(0,2.819,3.862),6.43,4.93)
 well()
 platform()
 promenade()


func promenade():
 for s in [-1,1]:
  for j in 14:
   var z=14.1+j*2.
   part(beam,s*6.31,12.5,z,.162,1.08,.162)
   part(metal,s*6.31,13.06,z,.21,.083,.21)
   if j%3==0 and z<24.:
    part(beam,s*2.88,12.7,z,.155,1.48,.155)
    lantern(s*2.88,13.62,z,.82)
    part(slate,s*2.88,13.966,z,.62,.11,.62)
  for h in [12.3,12.92]:part(timber,s*6.31,h,27.1,.119,.123,26.)
  rail(s*3.91,12.,14.1,4.81)
  for j in 4:
   var z=17.+j*6.
   if z>24.:continue
   part(timber,s*5.26,12.46,z,.916,.13,2.86)
   for end in [-1,1]:part(stones[1],s*5.26,12.22,z+end,.765,.47,.32)
 rail(0,12.,40.1,12.6)


# Only the host commits a trip or a key transition. Clients animate between snapshots.
const LANDING=.66
const LOCK_Z=12.82
const TAKE=4
const UNLOCK=5
const PROMPTS=["开门","关门","选层","唤梯","取钥匙","开锁","需钥匙","已候梯"]
const STATIONS=["鸣泉工坊","轮机廊","索具库","鸣泉高地"]
const KEY_FILE="user://mingquan_lock.cfg"
const LIFT_KEY=90
var station=0
var dest=0
var elapsed=0.
var duration=0.
var dwell=0.
var waiting=[]
var calling=-1
var sent=0
var last_seen=-1
var initialized=false
var key_state=0
var job=0
var job_time=0.
var peer_job=false
var open_amount=0.
var choosing=false
var selected=1
var rig=preload("HoistRig.gd").new()
var panel=preload("FloorBoard.gd").new()

func init_owner(g):
 if initialized:return
 initialized=true
 if not g.phone:
  var file=ConfigFile.new()
  if file.load(KEY_FILE)==OK:key_state=clampi(int(file.get_value("hoist","access",0)),0,2)
  if key_state==2:open_amount=1.
 # A player saved in an old front gallery now enters its rear annex.
 var q=g.body.position-position
 if q.z>=2.74 and q.z<LOW and q.y>2. and q.y<10.:
  g.body.position=position+Vector3(-q.x,4.*roundf(q.y*.25),minf(19.-q.z,wall_z(roundi(q.y*.25))))
 # Keep a hot reload in the nearest valid landing instead of dropping passengers.
 if carriage(g.body.position.z-position.z) and not g.phone:
  station=floor_of(g.body.position);dest=station;lift_y=4.*station
func disconnect_peer(guest):
 if guest:
  routes.state=0;routes.crossed=0.
  key_state=0;open_amount=0.;job=0;job_time=0.;initialized=false
  waiting.clear()
 last_seen=-1;next_sync=0.;calling=-1;choosing=false
 if peer_job:job=0;job_time=0.
func carriage(z):
 return z>=LOW and z<HIGH
func floor_of(p):
 var q=p-position
 if q.z<LOW:return 0
 if q.z>=16.2:return 3
 return clampi(roundi(q.y*.25),1 if q.z>=HIGH else 0,3)
func level_name(p):
 var z=p.z-position.z
 if carriage(z) and direction!=0:return "升降厢"
 return STATIONS[floor_of(p)]
func gate_blocked(p,z,level):
 var q=p-position
 return absf(q.z-z)<(.894 if carriage(q.z) else LANDING) and absf(q.x)<1.55 and absf(q.y-4.*level)<1.64
func occupied(g,z,level):
 return gate_blocked(g.body.position,z,level) or (g.have and gate_blocked(g.fpos,z,level))
func ready_at(s):
 return direction==0 and station==s
func interaction(p):
 var extra=routes.operation(p)
 if extra>=0:return extra+8
 if routes.ride>=0 or routes.outside(p-position):return -1
 var q=p-position;var level=floor_of(p)
 if level==0 and absf(q.x)<1.95 and absf(q.z-ENTRY)<2.3:
  if door_target==0.:return 0
  if absf(q.z-ENTRY)>LANDING and door>=.99:return 1
 if carriage(q.z):
  if direction==0 and absf(q.y-lift_y)<1.53:return 2
  return -1
 if level==2 and key_state==0 and Vector2(q.x+1.64,q.z-15.757).length()<1.43:return TAKE
 if level==3 and q.z>LOCK_Z-1.42 and q.z<LOCK_Z and key_state<2:
  return UNLOCK if key_state==1 else 6
 var gate=LOW if level==0 else HIGH
 if absf(q.x)<=2.18 and absf(q.z-gate)<=1.62 and not ready_at(level):
  return 7 if calling==level or level==dest or waiting.has(level) else 3
 return -1
func use(g):
 if g.menu or g.paused or g.life<=0 or g.joining:return false
 var op=interaction(g.body.position)
 if op<0:return false
 if op>=8:routes.use(op-8);return true
 if g.clock<next_use:return true
 next_use=g.clock+.42
 if op==2:
  choosing=true;selected=station+1 if station<3 else 0
  g.ui.reset_move();g.ui.cancel_blade();g.hold=false;g.ui.look_id=-1
  return true
 if op==6:g.say("钥匙在三楼索具库");return true
 if op==7:return true
 submit(g,op,floor_of(g.body.position))
 return true
func choose(g,id):
 if not choosing or id<0 or id>3:return
 choosing=false
 if id!=station and interaction(g.body.position)==2:
  if occupied(g,LOW if station==0 else HIGH,station):
   g.say("请退离门槛");return
  submit(g,2,id)
func submit(g,op,id):
 if g.phone:
  if not g.online:return
  var p=g.wire_pos(g.body.position)
  sent=sent%9998+1
  g.send(["p",p.x,p.y,p.z,g.own.rotation.y,g.motion_code()])
  g.send(["p",13.1,op*.5,id,sent,0])
  if op==3:calling=id
 else:request(g,op,id,g.body.position,false)
func request(g,op,id,p,remote):
 if op<0 or op>UNLOCK or id<0 or id>3 or op!=interaction(p):return
 if op<2:
  if op==1 and occupied(g,ENTRY,0):return
  door_target=1.-op
 elif op==2:
  if id==station:return
  if occupied(g,LOW if station==0 else HIGH,station):
   g.say("请退离门槛");return
  depart(id)
 elif op==3:
  if id!=floor_of(p):return
  waiting.append(id)
 elif op in [TAKE,UNLOCK] and job==0:
  job=op;job_time=0.;peer_job=remote
 next_sync=0.
func depart(id):
 waiting.erase(id)
 dest=id;direction=signi(dest-station)
 elapsed=0.;duration=2.*abs(dest-station)+3.
 choosing=false;next_sync=0.
func arrive(g):
 station=dest;direction=0;elapsed=0.;duration=0.
 lift_y=station*4.;dwell=2.45;next_sync=0.
 if calling==station:calling=-1
 if g.body.position.z>99.:g.bamboo.sound(3)
 if carriage(g.body.position.z-position.z):
  var away=cos(g.yaw)*(-1. if station==0 else 1.)
  if away>.45:g.say(STATIONS[station]+"  ·  身后开门")
func step_job(g,dt,owner):
 if job==0:return
 var p=g.fpos if peer_job else g.body.position
 if owner and (interaction(p)!=job or (peer_job and (not g.have or g.partner_life<=0)) or (not peer_job and (g.life<=0 or g.menu))):
  job=0;job_time=0.;next_sync=0.;return
 job_time+=dt
 if not owner or job_time<(.3 if job==TAKE else .66):return
 var file=ConfigFile.new()
 file.set_value("hoist","access",key_state+1)
 if file.save(KEY_FILE)==OK:
  key_state+=1
  g.say("铜钥匙已放入背包" if key_state==1 else "高地门已开启")
  g.bamboo.sound(3)
 else:g.say("进度未保存，请重试")
 job=0;job_time=0.;next_sync=0.
func receive(g,msg):
 if msg.size()!=6:return
 if msg[2]==-1:routes.receive(msg);return
 var kind=roundi(msg[1]*10.)
 if not g.phone and kind==131 and g.have:
  var serial=int(msg[4])
  if serial<1 or serial>9998 or (last_seen>=0 and (serial==last_seen or posmod(serial-last_seen,9998)>4999)):return
  last_seen=serial
  request(g,roundi(msg[2]*2.),int(msg[3]),g.fpos,true)
 elif g.phone and kind==132:
  var state=int(msg[4]);var prior=key_state
  if state<0 or state>=4608:return
  waiting.clear()
  for i in 4:
   if int(state/288)&(1<<i):waiting.append(i)
  calling=-1
  station=state%4;dest=(state/4)%4;key_state=(state/16)%3
  door_target=float((state/48)%2)
  job=[0,TAKE,UNLOCK][(state/96)%3];job_time=maxf(0.,msg[3])
  door=clampf(msg[2],0.,1.)
  direction=signi(dest-station)
  duration=2.*abs(dest-station)+3.;elapsed=clampf(msg[5],0.,duration)
  if direction!=0:choosing=false
  if key_state>prior:
   g.say("铜钥匙已放入背包" if key_state==1 else "高地门已开启")
   if not initialized:open_amount=float(key_state==2)
# Mixed-radix packing in the existing room frame. Floors 4x4, access 3,
# lobby 2, hand interaction 3, and a four-bit set of pending calls.
func send_state(g):
 var code=station+4*dest+16*key_state+48*int(door_target)+96*[0,TAKE,UNLOCK].find(job)
 for i in waiting:code+=288*(1<<i)
 g.send(["p",13.2,snappedf(door,.001),snappedf(job_time,.001),code,snappedf(elapsed,.001)])
 var active=direction!=0 or door!=door_target or job!=0
 next_sync=g.clock+(.083 if active else (.55 if g.body.position.z>89. or g.fpos.z>89. else 3.))
func advance(g,dt):
 init_owner(g)
 routes.step(dt)
 if g.paused:choosing=false;return
 var owner=not g.phone
 if choosing and (g.menu or g.life<=0 or interaction(g.body.position)!=2):choosing=false
 var near=g.body.position.z>88.
 car_light.visible=near
 if owner:
  if door_target==0. and door>0. and occupied(g,ENTRY,0):door_target=1.
  dwell=maxf(0.,dwell-dt)
  var blocked=occupied(g,LOW if station==0 else HIGH,station)
  if direction!=0 and elapsed<1. and blocked:
   if not waiting.has(dest):waiting.push_front(dest)
   direction=0;dest=station;elapsed=0.;dwell=1.5;next_sync=0.
  if not waiting.is_empty() and not choosing and direction==0 and dwell==0. and not blocked:
   depart(waiting.pop_front())
 door=move_toward(door,door_target,dt*1.38)
 if direction!=0:
  elapsed=minf(elapsed+dt,duration)
  if elapsed==duration:arrive(g)
 var t=smoothstep(1.,maxf(2.,duration-1.),elapsed)
 lift_y=4.*lerpf(station,dest,t)
 car.position.y=lift_y
 var from_slide=1.-smoothstep(.35,1.,elapsed)
 var to_slide=smoothstep(duration-1.,duration,elapsed) if direction else 0.
 var slides=[door,0.,0.,0.,0.]
 var ids=[1,3,4,2]
 slides[ids[station]]=from_slide
 if direction:slides[ids[dest]]=to_slide
 for row in leaves:row[0].position.x=row[1]*slides[row[2]]*1.27
 var rear=slides[2]+slides[3]+slides[4]
 guards[0].scale.y=maxf(.001,1.-slides[1])
 guards[1].scale.y=maxf(.001,1.-rear)
 for guard in guards:guard.visible=guard.scale.y>.01
 indicators[0].visible=slides[1]>.96;indicators[1].visible=rear>.96
 step_job(g,dt,owner)
 var exit_side=returning(g.body.position) or (g.have and returning(g.fpos))
 var open=key_state==2 or exit_side or (open_amount>.8 and occupied(g,LOCK_Z,3))
 open_amount=move_toward(open_amount,float(open),dt/.65)
 if near:rig.animate(self,dt)
 if owner and g.online and g.clock>=next_sync:send_state(g)
func returning(p):
 var dz=p.z-position.z-LOCK_Z
 return floor_of(p)==3 and dz>=0. and dz<2.65 and absf(p.x-position.x)<2.
func player_floor(p):
 if routes.outside(p-position):return position.y+routes.ground(p-position)
 var z=p.z-position.z
 if z>=HIGH and floor_of(p)<3:return position.y+floor_of(p)*4.
 return floor_y(p.z)
func floor_y(z):
 var v=z-position.z
 if v< -6.29:return 3.44+3.*smooth_ramp(v)
 if v<LOW:return position.y
 if v<HIGH:return position.y+lift_y
 if v<=13.:return position.y+TOP+.015
 return position.y+TOP+.036
func smooth_ramp(v):
 return clampf((v+9.71)/3.42,0.,1.)
func walk_width(z,level):
 if z< -1.07:return 1.8
 if z< -.27:return 1.036
 if z<1.1:return .784
 if z<2.93:return 1.03
 if z<3.55:return 2.68
 if z<5.48:return 1.03
 if z<7.04:return .79
 if z<9.56:return 1.28
 if z<11.09:return .79
 if z<13.71:return .85
 if level<3:return 2.01 if level==2 else 2.739
 if z<14.67:return 1.01
 return 5.84
func width(z):
 return walk_width(z,3)
func gate_open(gate,level):
 if gate==ENTRY:return door>=.96
 if gate==LOCK_Z:return level!=3 or open_amount>=.94
 if gate==LOW and level!=0:return false
 if gate==HIGH and level==0:return false
 return station==level and (direction==0 or elapsed<.35)
func wall_z(level):
 return 15.177 if level==2 else (14.431 if level==1 else 39.65)
func constrain(p,prev):
 var q=p-position
 var b=prev-position
 if b.z<= -10. and absf(q.x)>1.8:
  p.z=minf(p.z,92.)
  return p
 var level=floor_of(prev)
 if b.z>=HIGH:q.z=minf(q.z,wall_z(level))
 q.z=minf(q.z,39.65)
 for gate in [ENTRY,LOW,HIGH,LOCK_Z]:
  if gate_open(gate,level):
   if gate==LOCK_Z and level==3 and key_state!=2 and b.z<gate:q.z=minf(q.z,gate-.02)
   continue
  var gap=.685
  if gate==LOW and b.z>=LOW or gate==HIGH and b.z<HIGH:gap=.91
  if gate==LOCK_Z:gap=.841 if b.z<gate else .61
  if b.z<gate:q.z=minf(q.z,gate-gap)
  else:q.z=maxf(q.z,gate+gap)
 # Sweep the full move, including knockback and a dash across a narrow jamb.
 var steps=maxi(1,ceili(absf(q.z-b.z)/.15))
 var stop=b.z
 for i in range(1,steps+1):
  var z=lerpf(b.z,q.z,float(i)/steps)
  var span=walk_width(z,level)
  if absf(q.x)>span and absf(b.x)>span and span<walk_width(b.z,level):break
  stop=z
 q.z=stop
 var limit=walk_width(q.z,level)
 q.x=clampf(q.x,-limit,limit)
 if q.z>14.51 and level==3:
  for s in [-1,1]:
   for j in 4:
    var dz=17.+j*6.
    if absf(q.z-dz)<1.74 and q.x*s>4.47:
     if b.x*s<=4.47:q.x=s*4.47
     else:q.z=b.z
   for j in 5:
    var post=Vector2(2.88*s,14.1+j*6.)
    var delta=Vector2(q.x,q.z)-post
    if delta.length()<.53:
     var bound=post+delta.normalized()*.53
     q.x=bound.x;q.z=bound.y
 return q+position
func inside_camera(eye,p):
 var q=p-position
 if routes.platform(q) or (routes.ride>=0 and absf(q.x+14)<3. and q.z<0. and q.z> -10.):
  eye.z=minf(eye.z,position.z-3.64);eye.y=minf(eye.y,position.y+(10.98 if q.y>=7 else 6.96));return eye
 if routes.ride>=0 or routes.outside(q):return eye
 if q.z< -6.:return eye
 var pt=eye-position
 var level=floor_of(p)
 var origin=q+Vector3.UP*1.12
 var steps=maxi(1,ceili(origin.distance_to(pt)/.045))
 var last=origin
 for i in range(1,steps+1):
  var v=origin.lerp(pt,float(i)/steps)
  if level==3 and v.z>24.3 and (absf(v.x)>5.54 or v.z>38.65 or (v.x< -2.1 and absf(v.z-32.)<1.58)):break
  if v.z>39.78 or (v.z>=-6. and absf(v.x)>walk_width(v.z,level)+.181):break
  if v.z>wall_z(level)+.238:break
  var base=lift_y if carriage(v.z) else (4.*level if v.z>=HIGH else 0.)
  if v.y<base+.208:break
  if carriage(v.z) and v.y>base+2.553:break
  if v.z<LOW and v.z> -3.22 and v.y>2.943:break
  if absf(v.z-ENTRY)<.48 and v.y>2.51:break
  if v.z>=HIGH and (level!=3 or v.z<14.44) and v.y>base+2.516:break
  if level==3 and v.z>14.44 and absf(absf(v.x)-2.88)<.343 and absf(fposmod(v.z-14.1+3.,6.)-3.)<.343:break
  var blocked=false
  for gate in [ENTRY,LOW,HIGH,LOCK_Z]:
   if gate_open(gate,level):continue
   var gap=.515 if (gate==LOW and q.z>=gate or gate==HIGH and q.z<gate or gate==LOCK_Z and q.z<gate) else .232
   if absf(v.z-gate)<gap or (q.z-gate)*(v.z-gate)<0.:
    blocked=true;break
  if blocked:break
  last=v
 return position+last
