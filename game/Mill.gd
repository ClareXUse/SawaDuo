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
var groups={}
var cube=BoxMesh.new()
var drum=CylinderMesh.new()
var assembly
var vista:Node3D
var rng=RandomNumberGenerator.new()
func part(m,x,y,z,w,h,d,rz=0.,rx=0.,mesh=null):
 var parent=assembly if assembly else self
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
  if key[1]!=self and not (key[1]==routes or routes.is_ancestor_of(key[1])):
   node.visibility_range_end=26.
   node.visibility_range_end_margin=2.
  if key[1]==routes or routes.is_ancestor_of(key[1]):node.visibility_range_end=84.;node.visibility_range_end_margin=5.
  if key[1].name=="ValleySilhouettes":
   node.visibility_range_end=0.;node.cast_shadow=0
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
 terrace()
 cliff()
 lower_house()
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
# All heights are local to the lower sill. Only the rock face retreats.
const SLOPE=[Vector2(0,0),Vector2(12,.97),Vector2(24,2.8),Vector2(40,5.8),Vector2(54,8.3),Vector2(68,10.8),Vector2(82,11.75),Vector2(106,12.88),Vector2(124,13.23),Vector2(146,13.42),Vector2(162,13.7)]
func front(h):
 for i in range(1,SLOPE.size()):
  var a=SLOPE[i-1];var b=SLOPE[i]
  if h<=b.x:return lerpf(a.y,b.y,(h-a.x)/(b.x-a.x))
 return 13.7
func face_z(x,h):
 var d=absf(x)
 var f=smoothstep(3.12,11.,d)
 var noise=2.3*sin(x*.61+h*.075)+1.6*sin(x*1.13-h*.18)+.69*cos(x*3.26-h*.73)
 var rise=smoothstep(6.,29.,h)*(1.-smoothstep(140.,162.,h))
 var spread=smoothstep(19.,50.,d)
 return front(h)+f*(.4+noise*(.58+rise)-rise*minf(12.,d*.57))-spread*25.*(1.-smoothstep(55.,162.,h))+spread*11.
func quad(st,a,b,c,d):
 for p in [a,b,c,a,c,d]:st.add_vertex(p)
# Non-walkable scenery only. The old valley stops at a rectangle, which the
# horizontal camera never saw. Continue its river between lower forested ridges.
func ridge_height(x,z):
 var border=maxf(absf(x-6.)-41.,maxf(26.-z,z-103.))
 var shore=absf(z-field.river(x))
 var n=sin(.046*x+.029*z)*.42+cos(.097*z-.033*x)*.33+sin(.082*x+.11*z)*.17+sin(.28*x-.152*z)*.13
 var rise=smoothstep(-1.,62.,border)
 var hills=(21.+11.*n)*rise+smoothstep(60.,148.,border)*(16.+12.*n)
 return -1.64+(hills+3.2*smoothstep(-1.,7.,border))*smoothstep(2.,15.+rise*63.,shore)
func ridges():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for ix in 99:
  var x=-190.+4.*ix
  for iz in 96:
   var z=-154.+iz*4.
   var h=ridge_height(x,z)
   st.set_uv(Vector2(x,z)*.073)
   st.add_vertex(Vector3(x,h,z))
   if ix and iz:
    var v=ix*96+iz
    for j in [-97,-96,-1,-1,-96,0]:st.add_index(v+j)
 st.generate_normals()
 var forest=stones[0].duplicate();forest.albedo_color=Color("27413b")
 forest.uv1_scale=Vector3(.067,.067,.067)
 forest.emission=Color("48667c");forest.emission_energy_multiplier=.145
 var mesh=MeshInstance3D.new();mesh.mesh=st.commit();mesh.material_override=forest
 mesh.cast_shadow=0;mesh.layers=2;field.add_child(mesh)
 var mat=field.g.material("225c74","",.51)
 for s in [-1.,1.]:
  for j in 19:
   var x=field.AX+s*(45.+j*6.)
   part(mat,x-field.AX,-6.846,field.river(x)-position.z,6.28,.06,6.8,0.,0.)
 # Crossed and slanted crowns give a top surface to the forest from the car.
 var pine=field.catalog["canopy0"]
 for i in (1350 if field.g.mobile else 2360):
  var x=rng.randf_range(-126.,136.)
  var z=rng.randf_range(-101.,119.)
  var border=maxf(absf(x-6.)-39.,maxf(28.-z,z-102.))
  if border<0. or absf(z-field.river(x))<4. or (z>97. and absf(x-field.AX)<40.):continue
  if z<28. and absf(x-5.)<18. and z> -23.:continue
  var h=rng.randf_range(6.,18.)+minf(9.,maxf(0.,border*.19))
  if border>80. and rng.randf()<smoothstep(80.,120.,border):continue
  var y=ridge_height(x,z)
  var kind=0 if i%7 else (1 if i%2 else 2)
  var item=pine if not kind else field.catalog["canopy"+str(kind)]
  var canopy_width=h*1.5
  part(item[1],x-field.AX,y-position.y+.29*h,z-position.z,canopy_width,h,h,rng.randf_range(-.3,.3),rng.randf_range(-.49,.49),item[0])
  part(item[1],x-field.AX,y-position.y+.39*h,z-position.z,canopy_width,h,h,sin(i*.87),-1.09,item[0])


 # Distant roofs and lanterns stand in for the inn when the interiors unload.
 var old=assembly
 assembly=Node3D.new();assembly.name="ValleySilhouettes";add_child(assembly);vista=assembly;vista.hide()
 var ember=field.g.material("ffb870","",2.2)
 for cabin in [Vector4(-.1,1.,19.,18.),Vector4(2.,-13.,12.,7.),Vector4(-8.,16.,4.,7.),Vector4(7.,19.,6.,4.)]:
  var x=cabin.x;var z=cabin.y-position.z
  part(beam,x,-4.83,z,cabin.z,3.3,cabin.w)
  for s in [-1,1]:
   part(slate,x,-1.97,z+s*cabin.w*.26,cabin.z+1.61,.37,cabin.w*.62,0.,.29*s)
   for j in 7:part(ember,x+cabin.z*(j-3.)*.123,-4.48,z+s*(.5*cabin.w+.02),.59,.7,.09)
   part(trim,x,-2.92,z+s*cabin.w*.54,cabin.z+1.21,.14,.15)
  part(beam,x,-1.21,z,cabin.z+1.8,.22,.33)
  for j in 4:part(ember,x+(j-1.5)*1.78,-.96,z+cabin.w*.54,.62,.5,.43)
 part(stones[1],0,-6.694,-99.,26.,.19,38.)
 for j in 13:
  var z=-93.+j*1.62
  part(stones[1],0.,-6.44,z,3.08,.1,1.61)
  if j%2==0:
   for side in [-1,1]:part(ember,side*1.88,-5.47,z,.41,.55,.41)
 # Reduce overhead viewing gaps between the edge of the playable forest and its backdrop.
 for j in (450 if field.g.mobile else 800):
  var x=rng.randf_range(-66.,66.)
  var z=rng.randf_range(-13.,97.)
  if z<29. and absf(x)<16. and z> -18.:continue
  if z>=29. and absf(x)<32.:continue
  if absf(z-field.river(x+field.AX))<5.:continue
  var pt=field.catalog["canopy"+str([0,0,0,1,2][j%5])]
  var y=maxf(3.,ridge_height(x+field.AX,z))
  part(pt[1],x,y-.7,z-position.z,16.,13.,11.,rng.randf_range(-.6,.6),-1.12,pt[0])
 for x in [-24.,0.,24.]:
  for s in [-1.,1.]:
   part(beam,x+s*1.42,-5.63,-46.,.19,.15,10.25)
   for j in 3:part(ember,x+s*1.42,-4.92,-50.+4.*j,.46,.62,.46)
  part(planks if x else field.red,x,-6.19,-46.,3.23,.12,10.)
  if not x:
   for s in [-1.,1.]:part(field.red,s*1.45,-5.5,-46.,.21,.17,10.2)
 var river_strip=SurfaceTool.new();river_strip.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 85:
  var x=-42.5+j
  var z=field.river(x+field.AX)-position.z
  var next=field.river(x+1.+field.AX)-position.z
  quad(river_strip,Vector3(x,-6.777,z-2.42),Vector3(x+1.,-6.777,next-2.42),Vector3(x+1.,-6.777,next+2.42),Vector3(x,-6.777,z+2.42))
 river_strip.generate_normals()
 var river_view=MeshInstance3D.new();river_view.mesh=river_strip.commit()
 river_view.cast_shadow=0;river_view.material_override=mat;assembly.add_child(river_view)
 assembly=old


func cliff():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Cut a continuous diagonal slot through the outer face. The inner jambs
 # narrow to zero depth as the car emerges. Nothing caps the shaft.
 for i in 81:
  var h=2.*i;var k=h+2.
  for s in [-1.,1.]:
   for j in 31:
    var x=s*(3.12+1.6*j);var u=x+s*1.6
    if h<8. and j<2:
     if j==1:quad(st,Vector3(u,h,face_z(u,h)),Vector3(u,h,11.),Vector3(u,k,11.),Vector3(u,k,face_z(u,k)))
     continue
    quad(st,Vector3(x,h,face_z(x,h)),Vector3(u,h,face_z(u,h)),Vector3(u,k,face_z(u,k)),Vector3(x,k,face_z(x,k)))
   if h>=8. and h<68.:
    var x=3.12*s
    quad(st,Vector3(x,h,front(h)),Vector3(x,h,10.8),Vector3(x,k,10.8),Vector3(x,k,front(k)))
  if h>=8. and h<40.:
   quad(st,Vector3(-3.12,h,front(h)),Vector3(3.12,h,front(h)),Vector3(3.12,k,front(k)),Vector3(-3.12,k,front(k)))
   quad(st,Vector3(-3.12,h,5.8),Vector3(3.12,h,5.8),Vector3(3.12,k,5.8),Vector3(-3.12,k,5.8))
  if h>=68.:quad(st,Vector3(-3.12,h,front(h)),Vector3(3.12,h,front(h)),Vector3(3.12,k,front(k)),Vector3(-3.12,k,front(k)))
  if h<68.:quad(st,Vector3(-3.12,h,10.8),Vector3(3.12,h,10.8),Vector3(3.12,k,10.8),Vector3(-3.12,k,10.8))
  if h<8.:
   for s in [-1,1]:
    quad(st,Vector3(s*3.12,h,10.8),Vector3(s*6.32,h,10.8),Vector3(s*6.32,k,10.8),Vector3(s*3.12,k,10.8))
 for s in [-1.,1.]:
  for j in 31:
   var x=s*(3.12+1.6*j);var u=x+s*1.6
   quad(st,Vector3(x,TOP,face_z(x,TOP)),Vector3(u,TOP,face_z(u,TOP)),Vector3(u,TOP,27.),Vector3(x,TOP,27.))
  quad(st,Vector3(s*6.32,8.,front(8.)),Vector3(s*3.,8.,front(8.)),Vector3(s*3.,8.,11.),Vector3(s*6.32,8.,11.))
 quad(st,Vector3(-3.12,8.,front(8.)),Vector3(3.12,8.,front(8.)),Vector3(3.12,8.,5.8),Vector3(-3.12,8.,5.8))
 st.generate_normals()
 var face=MeshInstance3D.new();face.name="MountainCut";face.mesh=st.commit()
 var granite=stones[0].duplicate()
 granite.cull_mode=BaseMaterial3D.CULL_DISABLED;granite.albedo_color=Color("80868b")
 granite.uv1_scale=Vector3(.119,.083,.119)
 granite.albedo_texture=field.rockmat.albedo_texture
 granite.metallic_specular=.09;granite.roughness=.98
 face.material_override=granite;add_child(face)
 # Irregular outcrops follow the rock strata; none cross the shaft aperture.
 var stone_tints=[]
 for tint in ["606974","747981","626f72","505d62"]:
  var tint_mat=granite.duplicate();tint_mat.albedo_color=Color(tint)
  tint_mat.emission=Color(tint);stone_tints.append(tint_mat)
 var pine=field.catalog["canopy0"]
 for s in [-1,1]:
  for i in 212:
   var u=s*rng.randf_range(7.7,50.)
   var h=rng.randf_range(2.,159.)
   if absf(u)<14. and h<20.:continue
   if u<0. and absf(u)<19. and h<17.:continue
   var z=face_z(u,h)+.77
   var r=minf(absf(u)-3.35,rng.randf_range(3.6,10.4))
   var length=minf(2.*(TOP-h),r*rng.randf_range(1.3,2.78))
   var lean=rng.randf_range(-.17,.22)
   part(stone_tints[i%4],u,h,z,r,length,r*.85,lean,.13,field.riverstone)
   if i%3==0 and r>3.8:
    var sz=rng.randf_range(3.8,8.4)
    var p=Vector3(u,h+length*.27,z-r*.29)
    part(beam,p.x,p.y+sz*.18,p.z,.12,sz*.54,.12,.16*s,0.,drum)
    part(pine[1],p.x,p.y+sz*.24,p.z,sz*1.38,sz,sz,.13*s,-.21,pine[0])
    part(pine[1],p.x+.45,p.y+sz*.24,p.z,sz,sz,sz,-.31*s,-1.1,pine[0])
  for i in 14:
   var h=rng.randf_range(11.,38.3)
   var x=s*rng.randf_range(0.,4.8)
   var z=front(h)
   part(stone_tints[i%4],x,h,z-.12,rng.randf_range(3.5,7.),minf(1.7*(40.-h),rng.randf_range(4.,10.)),1.6,.16,.04,field.riverstone)
  for j in 6:
   part(stone_tints[j%4],s*(9.66+j*1.22),4.,2.1+j*.31,4.61,11.55,4.1,.18*s,.18,field.riverstone)
 ridges()
 var lawn=field.g.material("707343","oak.jpg")
 part(lawn,0,TOP-.42,34.36,56.,.83,41.32)
 for s in [-1,1]:
  for i in 52:
   var x=s*rng.randf_range(8.8,27.4)
   var z=rng.randf_range(16.,53.)
   if i%2==0:part(field.rockmat,x,TOP,z,3.3,2.2,3.2,.1*i,.46,field.riverstone)
   field.tree(field.AX+x,102.+z,rng.randf_range(5.,12.),[0,0,1,2,3][i%5],false)
  for j in 8:part(stones[(j+1)%4],s*1.04,TOP,14.32+j*1.29,2.04,.075,1.27)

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
# Moving parts are batched in the same local reference frame as the fixed mill.
var car=Node3D.new()
var leaves=[]
const ENTRY=.4
const LOW=6.16
const HIGH=10.44
const TOP=162.
const RUN=24.
const SHIFT=TOP-12.
var direction=0
var door=0.
var door_target=0.
var next_sync=0.
var trip_snapshot=false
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

func bridge():
 var h=TOP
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
 for j in 4:part(trim,(j-1.5)*.158,h+2.912,12.103,.081,.217,.051,-.14)
 landing_screen(HIGH,h,2)
 field.g.light(position+Vector3(0,h+2.17,11.45),4.92,3.15)

func lower_house():
 # A single tiled gable wraps the foyer only. The well behind it is open.
 for s in [-1,1]:
  for i in 7:part(stones[i%4],s*1.21,-.04,-1.-i*.96,2.39,.123,.943)
  part(beam,4.212*s,2.02,ENTRY,5.43,4.05,.29)
  for j in 25:part(planks,s*(1.6+j*.219),1.94,ENTRY-.17,.205,3.78,.09)
  masonry(s*4.16,0.,.084,5.26,.64,.41)
  for x in [1.42,4.14,6.92]:
   part(beam,s*x,2.05,.025,.26,4.14,.32)
   part(stones[1],s*x,.32,.025,.399,.65,.455)
   for h in [.69,3.32,3.58]:part(metal,s*x,h,.025,.301,.081,.356)
   part(trim,s*x,3.57,-.26,.22,.19,.92)
   part(beam,s*x,3.205,-.235,.149,.951,.143,0.,-.85)
  for x in [2.84,5.51]:window(x*s,1.95,.018,1.87)
  lantern(s*1.69,2.48,-.36,.94)
  part(beam,6.88*s,2.,3.26,.25,4.04,6.06)
  part(beam,s*5.08,2.07,5.96,4.03,4.19,.26)
  for i in 8:part(timber,s*5.81,-.07,.75+i*.693,3.12,.14,.689)
  for i in 10:part(beam,s*4.08,4.04,-.87+i*.61,5.94,.2,.123)
  part(beam,s*3.3,3.817,.072,6.7,.26,.32)
  part(joint,s*5.17,4.11,3.18,4.37,.12,6.21)
  for x in [2.8,5.5]:
   lantern(s*x,3.38,1.42,.7)
  for z in [4.19,5.54]:part(beam,s*3.23,.1,z,1.66,.18,.141)
  part(planks,s*2.82,.016,4.86,1.29,.172,1.69)
  part(beam,s*2.106,2.83,4.73,.31,.27,.86)
  part(beam,s*2.025,3.45,4.73,.151,1.18,.15)
  part(beam,s*2.025,1.64,4.73,.077,2.62,.061)
  part(joint,s*1.805,1.63,4.73,.041,2.61,.046)
  part(beam,s*2.202,2.96,6.44,.108,.122,3.83)
  part(joint,s*2.202,2.96,8.25,.21,.43,.21)
  part(joint,s*2.202,TOP*.5+3.,8.3,.054,TOP,.054)
 part(planks,0,4.03,2.74,14.21,.178,6.09)
 part(beam,0,4.07,-.25,14.65,.29,.25)
 roof(0,5.94,1.64,15.57,7.79)
 # Close the shallow recess where the back of the gable meets the cliff.
 part(stones[1],0,6.99,2.93,12.69,2.1,5.74)
 for j in 10:
  part(field.rockmat,(j-4.5)*1.23,7.93,.41,3.78,3.99,1.94,.33*j,.22,field.riverstone)
 part(joint,0,3.217,-.19,2.41,.76,.17)
 for y in [2.89,3.55]:part(trim,0,y,-.29,2.45,.046,.045)
 rosette(0,3.219,-.324,.287)
 # Key is visible from the entrance, clear of the cooking counter.
 part(beam,-1.69,1.106,2.598,1.08,2.22,.162)
 part(timber,-1.69,1.426,2.49,.836,1.21,.072)
 for y in [.83,2.05]:part(trim,-1.69,y,2.439,1.01,.079,.086)
 lantern(-1.69,2.385,2.26,.687)
 furnish()
func well():
 part(joint,0,-.762,8.63,6.22,.353,4.74)
 # A recessed, jointed liner keeps all fittings outside the moving envelope.
 var liner=stones[1].duplicate()
 liner.albedo_color=Color("3c4147");liner.albedo_texture=field.rockmat.albedo_texture
 liner.emission=Color("32343b");liner.roughness=.97
 for i in 39:
  var h=8.37+.802*i
  for j in 5:
   var x=(j-2)*1.59+.64*(i%2)
   var depth=rng.randf_range(.13,.27)
   part(liner,x,h,5.816,1.568,.787,depth,.008*sin(i+j))
  if i%8==5:
   part(beam,0,h,5.98,6.17,.193,.12)
   for s in [-1,1]:
    part(metal,2.64*s,h,6.066,.28,.337,.081)
    lantern(s*2.65,h-.56,6.113,.77)
    part(beam,s*2.65,h-.235,6.063,.06,.53,.07)
 for s in [-1,1]:
  part(beam,s*2.66,23.6,5.955,.171,31.68,.19)
  for j in 10:
   var h=40.+j*2.79
   var z=front(h)
   part(liner,s*3.21,h,z+.07,.77,2.82,.54,0.,.17)
   if j%3==0:part(metal,s*3.206,h,z-.15,.81,.19,.176,0.,.17)
 for i in 4:part(liner,(i-1.5)*1.56,39.8,5.68,1.54,.38,.57)

 for s in [-1,1]:
  part(beam,s*2.214,83.,9.988,.24,166.8,.239)
  part(trim,s*2.072,83.,9.988,.052,166.8,.126)
  for x in [2.315,2.941]:part(joint,s*x,83.,8.3,.099,166.75,.162)
  for j in 21:
   var y=.62+j*8.
   part(metal,s*2.214,y,9.988,.286,.201,.31)
   var anchor=maxf(front(y),10.8)+.48
   part(beam,s*2.214,y,(anchor+9.82)*.5,.246,.226,anchor-9.82)
   part(beam,s*2.214,y-.86,10.84,.151,2.5,.18,0.,-.78)
   if y<66.:
    var lip=maxf(front(y),5.94)
    part(beam,s*3.033,y,(10.7+lip)*.5,.198,.226,10.7-lip)
    part(beam,s*3.03,y+4.,10.51,.172,8.,.172)
    if y<55.:lantern(s*2.725,y+1.01,9.58,.86)
  part(beam,s*2.025,166.74,10.76,.28,.29,6.12)
  part(beam,s*2.025,164.34,13.6,.28,4.97,.29)
  part(beam,s*2.025,165.47,12.25,.22,3.69,.192,0.,-.799)
  part(beam,s*2.025,166.41,8.3,.262,.32,.73)
  part(beam,s*3.,TOP-.05,12.88,3.24,.24,1.76)
  for j in 2:
   part(planks,s*(2.321+j*1.53),TOP+1.417,13.18,1.566,2.83,.149)
   part(beam,s*(2.321+j*1.53),TOP+1.417,12.45,1.566,2.83,.167)
  for x in [2.95,4.66]:part(beam,x*s,TOP+1.48,12.48,.161,3.,.23)
  part(slate,s*3.,TOP+2.935,12.85,3.56,.187,1.27)
 for j in 5:part(timber,0,TOP-.079,13.013+j*.215,2.82,.154,.211)
 part(beam,0,166.935,8.31,5.98,.211,.224)
 part(beam,0,166.93,13.6,5.27,.22,.212)
 field.g.light(position+Vector3(0,TOP+3.41,8.3),6.51,4.29)
 bridge()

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
   part(beam,s*1.858,2.87,z-.316*t,.221,.076,.091)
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
 part(metal,1.417,1.11,6.688,.125,.125,.354)
 part(beam,1.417,1.18,6.853,.063,.38,.066,0.,.43)
 part(trim,1.417,1.351,6.933,.288,.079,.079)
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
 leaf_pair(ENTRY,0.,0)
 landing_screen(LOW,0.,1)
 field.g.light(position+Vector3(0,2.819,3.862),6.43,4.93)
 well()
 platform()
 promenade()


func promenade():
 # Original path and lamps, now on the summit.
 for s in [-1,1]:
  for j in 14:
   var z=14.1+j*2.
   part(beam,s*6.31,TOP+0.5,z,.162,1.08,.162)
   part(metal,s*6.31,TOP+1.06,z,.21,.083,.21)
   if j%3==0 and z<24.:
    part(beam,s*2.88,TOP+0.7,z,.155,1.48,.155)
    lantern(s*2.88,TOP+1.62,z,.82)
    part(slate,s*2.88,TOP+1.966,z,.62,.11,.62)
  for h in [TOP+0.3,TOP+0.92]:part(timber,s*6.31,h,27.1,.119,.123,26.)
  rail(s*3.91,TOP,14.1,4.81)
  for j in 4:
   var z=17.+j*6.
   if z>24.:continue
   part(timber,s*5.26,TOP+0.46,z,.916,.13,2.86)
   for end in [-1,1]:part(stones[1],s*5.26,TOP+0.22,z+end,.765,.47,.32)
 rail(0,TOP,40.1,12.6)


# Only the host commits a trip or a key transition. Clients animate between snapshots.
const LANDING=.66
const LOCK_Z=12.82
const TAKE=4
const UNLOCK=5
const PROMPTS=["开门","关门","拉柄","唤梯","取钥匙","开锁","需钥匙","已候梯"]
const STATIONS=["升降楼","","","鸣泉高地"]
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
var choosing=false # Compatibility flag shared by combat and debug controls.
var rig=preload("HoistRig.gd").new()
var panel=preload("FloorBoard.gd").new()

func init_owner(g):
 if initialized:return
 initialized=true
 if not g.phone:
  var file=ConfigFile.new()
  if file.load(KEY_FILE)==OK:key_state=clampi(int(file.get_value("hoist","access",0)),0,2)
  if key_state==2:open_amount=1.
 # Migrate visitors from the removed galleries, preserving old summit access.
 var q=g.body.position-position
 if routes.outside(q) or q.z<ENTRY:return
 if q.z>=HIGH:
  if q.y<11. or (q.y<30. and q.z<13.4):
   g.body.position=position+Vector3(0,0,3.5)
  elif q.y<30.:
   g.body.position.y=position.y+TOP+.036
 elif carriage(q.z):
  # A hot handoff carries no trip clock. Reunite both riders at the lower station.
  g.body.position=position+Vector3(clampf(q.x,-1.,1.),0,8.3)
 elif q.y>2.:g.body.position=position+Vector3(0,0,3.5)
func disconnect_peer(guest):
 if guest:
  routes.state=0;routes.crossed=0.
  key_state=0;open_amount=0.;job=0;job_time=0.;initialized=false
  waiting.clear()
 last_seen=-1;next_sync=0.;calling=-1;choosing=false;trip_snapshot=false
 if peer_job:job=0;job_time=0.
func carriage(z):
 return z>=LOW and z<HIGH
func floor_of(p):
 var q=p-position
 if q.z<LOW:return 0
 if q.z>=HIGH:return 3
 return station
func station_y(id):
 return TOP if id==3 else 0.
func run_height(seconds):
 # Integral of a four second cubic velocity ramp with zero end acceleration.
 var clock=clampf(seconds-1.,0.,22.)
 var t=minf(clock,22.-clock)
 var u=t*.25
 var y=36.*u*u*u*(1.-u*.5) if t<4. else 18.+9.*(t-4.)
 return y if clock<=11. else TOP-y
func car_at(seconds):
 if direction==0:return station_y(station)
 return station_y(station)+direction*run_height(seconds)
func level_name(p):
 var z=p.z-position.z
 if carriage(z) and direction!=0:return "升降厢"
 return STATIONS[floor_of(p)]
func gate_blocked(p,z,level):
 var q=p-position
 return absf(q.z-z)<(.894 if carriage(q.z) else LANDING) and absf(q.x)<1.55 and absf(q.y-station_y(level))<1.64
func occupied(g,z,level):
 return gate_blocked(g.body.position,z,level) or (g.have and gate_blocked(g.fpos,z,level))
func ready_at(s):
 return direction==0 and station==s
func interaction(p):
 var extra=routes.operation(p)
 if extra>=0:return extra+8
 if routes.ride>=0 or routes.outside(p-position):return -1
 var q=p-position;var level=floor_of(p)
 if level==0 and key_state==0 and q.z>1.18 and q.x<-.48 and Vector2(q.x+1.69,q.z-2.34).length()<1.36:return TAKE
 if level==0 and absf(q.x)<1.95 and absf(q.z-ENTRY)<1.62:
  if door_target==0.:return 0
  if absf(q.z-ENTRY)>LANDING and door>=.99:return 1
 if carriage(q.z):
  if direction==0 and absf(q.y-lift_y)<1.53 and Vector2(q.x-1.22,q.z-6.89).length()<1.96:return 2
  return -1
 if level==3 and q.z>LOCK_Z-1.42 and q.z<LOCK_Z and key_state<2:
  return UNLOCK if key_state==1 else 6
 var gate=LOW if level==0 else HIGH
 if absf(q.x)<=2.18 and absf(q.z-gate)<=1.45 and not ready_at(level):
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
  if occupied(g,LOW if station==0 else HIGH,station):g.say("请退离门槛")
  else:submit(g,2,3-station)
  return true
 if op==6:g.say("钥匙在升降楼门厅");return true
 if op==7:return true
 submit(g,op,floor_of(g.body.position))
 return true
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
 if op<0 or op>UNLOCK or id not in [0,3] or op!=interaction(p):return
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
 elapsed=0.;duration=RUN
 choosing=false;next_sync=0.
func arrive(g):
 station=dest;direction=0;elapsed=0.;duration=0.
 lift_y=station_y(station);dwell=2.45;next_sync=0.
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
  if state<0 or state>=4608 or state%4 not in [0,3] or (state/4)%4 not in [0,3]:return
  waiting.clear()
  for i in [0,3]:
   if int(state/288)&(1<<i):waiting.append(i)
  calling=-1
  station=state%4;dest=(state/4)%4;key_state=(state/16)%3
  door_target=float((state/48)%2)
  job=[0,TAKE,UNLOCK][(state/96)%3];job_time=maxf(0.,msg[3])
  door=clampf(msg[2],0.,1.)
  direction=signi(dest-station)
  duration=RUN;elapsed=clampf(msg[5],0.,duration);trip_snapshot=true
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
 vista.visible=g.body.position.y>28. and g.body.position.z>99.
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
  # A guest snapshot already includes the host tick for this frame.
  if owner or not trip_snapshot:elapsed=minf(elapsed+dt,duration)
  if elapsed==duration:arrive(g)
 trip_snapshot=false
 lift_y=car_at(elapsed)
 car.position.y=lift_y
 var from_slide=1.-smoothstep(.35,1.,elapsed)
 var to_slide=smoothstep(duration-1.,duration,elapsed) if direction else 0.
 var slides=[door,0.,0.]
 slides[1 if station==0 else 2]=from_slide
 if direction:slides[1 if dest==0 else 2]=to_slide
 for row in leaves:row[0].position.x=row[1]*slides[row[2]]*1.27
 var rear=slides[2]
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
 if z<2.93:return .816
 if z<3.99:return 3.9
 if z<5.48:return 1.03
 if z<7.36:return .79
 if z<9.56:return 1.28
 if z<11.09:return .79
 if z<13.71:return .85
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
func constrain(p,prev):
 var q=p-position
 var b=prev-position
 if b.z<= -10. and absf(q.x)>1.8:
  p.z=minf(p.z,92.)
  return p
 var level=floor_of(prev)
 q.z=minf(q.z,39.65)
 for gate in [ENTRY,LOW,HIGH,LOCK_Z]:
  if gate_open(gate,level):
   if gate==LOCK_Z and level==3 and key_state!=2 and b.z<gate:q.z=minf(q.z,gate-.02)
   continue
  var gap=.69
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
   for j in 2:
    var dz=17.+j*6.
    if absf(q.z-dz)<1.74 and q.x*s>4.47:
     if b.x*s<=4.47:q.x=s*4.47
     else:q.z=b.z
   for j in 2:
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
  var base=lift_y if carriage(v.z) else (station_y(level) if v.z>=HIGH else 0.)
  if v.y<base+.208:break
  if carriage(v.z) and v.y>base+2.553:break
  if v.z<LOW and v.z> -3.22 and v.y>2.943:break
  if v.z>2.91 and v.z<4.08 and absf(v.x)>4.11:break
  if v.z>1.18 and v.z<2.91 and absf(v.x)>.94:break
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
