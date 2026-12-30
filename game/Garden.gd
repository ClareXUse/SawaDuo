extends Node3D
var mats={}
var lamps=[]
var solid=StaticBody3D.new()
func material(c,tex="",em=0.0):
 var key=str(c)+tex+str(em)
 if mats.has(key):return mats[key]
 var m=StandardMaterial3D.new()
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.albedo_color=Color(c)
 m.roughness=.82
 if tex=="oak.jpg":
  m.normal_enabled=true;m.normal_texture=grain;m.normal_scale=.33;m.roughness=.52
  m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3(.42,.42,.42)
 if tex!="":m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 if tex!="":m.albedo_texture=load("res://"+tex)
 if em>0:
  m.emission_enabled=true
  m.emission=Color(c)
  m.emission_energy_multiplier=em
 mats[key]=m
 return m
# Only moving wood gets a separate material. Buildings share the world-aligned originals.
var motion_materials={}
var plank_shader:Shader
func local_wood(source):
 if not motion_materials.has(source):
  var m=source.duplicate()
  m.uv1_world_triplanar=false
  motion_materials[source]=m
 return motion_materials[source]

# These MultiMeshes instance unit boxes and drums with different dimensions.
# Keep the plank's physical scale, but never use its world origin or orientation.
func moving_timber(source,drum=false):
 var key=[source,drum]
 if motion_materials.has(key):return motion_materials[key]
 if not plank_shader:
  plank_shader=Shader.new()
  plank_shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform sampler2D oak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color;
uniform float repeats;
uniform float depth;
uniform float rough;
uniform bool drum;
void vertex() {
 // Quantize dimensions so round-off during rotation cannot flip a square face's long axis.
 vec3 dims = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 dims = round(dims * 10000.0) * 0.0001;
 vec3 p = VERTEX * dims;
 if (drum && abs(NORMAL.y) < 0.5) {
  UV = vec2(UV.x * PI * dims.x, -p.y);
 } else {
  vec3 span = dims * (1.0 - abs(NORMAL));
  vec3 along = span.x >= max(span.y, span.z) ? vec3(1,0,0) :
               (span.y >= span.z ? vec3(0,1,0) : vec3(0,0,1));
  TANGENT = cross(along, NORMAL);
  BINORMAL = along;
  UV = vec2(dot(p, TANGENT),dot(p, along));
 }
 // A fixed cut from the same board for each instance, independent of time and pose.
 UV = UV * repeats + fract(float(INSTANCE_ID) * vec2(0.618034,0.414214));
}
void fragment() {
 ALBEDO = texture(oak,UV).rgb * tint.rgb;
 NORMAL_MAP = texture(grain,UV).rgb;
 NORMAL_MAP_DEPTH = depth;
 ROUGHNESS = rough;
}"""
 var m=ShaderMaterial.new();m.shader=plank_shader
 m.set_shader_parameter("oak",source.albedo_texture)
 m.set_shader_parameter("grain",source.normal_texture)
 m.set_shader_parameter("tint",source.albedo_color)
 m.set_shader_parameter("repeats",source.uv1_scale.x)
 m.set_shader_parameter("depth",source.normal_scale)
 m.set_shader_parameter("rough",source.roughness)
 m.set_shader_parameter("drum",drum)
 motion_materials[key]=m
 return m

func surface(n):
 match n:
  "Paper lantern":return material("ffb668","",.76)
  "Shade":return material("d6985a","",.57)
  "Shoji":return material("d59d64","",.26)
  "Indigo cotton":return material("253750")
  "Chalk","Limestone":return material("ffead3")
  "Andesite","Charcoal slate","Honed basalt":return material("796c62","oak.jpg")
  "rock_moss_set_01":return material("eedac4","stone.jpg")
  "rock_moss_set_02":return material("dacebb","stone2.jpg")
  "fern_02":return material("9baf68","fern.jpg")
  "Moss","Foliage.002":return material("607345","stone.jpg")
  "Sumi","Blackened iron":return material("342328")
  "Cypress","Weathered bamboo":return material("e5b797","oak.jpg")
  "Bath cedar":return material("ffd8b1","oak.jpg")
  "Aged chestnut","Smoked cedar":return material("b57b59","oak.jpg")
  "Tile lip","Kiln-fired ibushi":return material("3e4960")
  "Brushed inox":return material("8799ae")
  "Rice plaster","Unlit washi","Unlit washi.001","Unlit washi.002":return material("d2b68b")
  "Mortar","Volcanic bottom":return material("224451")
  "Aged brass","Marigold":return material("c18e46")
  _:return material("674631")
func put(me,p,m,par=self):
 var a=MeshInstance3D.new()
 a.mesh=me;a.position=p;a.material_override=m
 par.add_child(a)
 return a
func box(p,d,m,par=self):
 var me=BoxMesh.new()
 me.size=d
 return put(me,p,m,par)
func obstacle(p,d):
 var a=CollisionShape3D.new()
 var b=BoxShape3D.new()
 b.size=d
 a.shape=b;a.position=p
 solid.add_child(a)
var joinery=preload("Joinery.gd").new()
func load_geo():
 joinery.read(mobile)
 var f=FileAccess.open("res://world.bin",FileAccess.READ)
 for i in f.get_32():
  var n=f.get_buffer(f.get_32()).get_string_from_utf8()
  var count=f.get_32()
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=f.get_buffer(count*12).to_vector3_array()
  arrays[Mesh.ARRAY_NORMAL]=f.get_buffer(count*12).to_vector3_array()
  arrays[Mesh.ARRAY_TEX_UV]=f.get_buffer(count*8).to_vector2_array()
  if joinery.omit(n,count,arrays):continue
  var a=ArrayMesh.new()
  a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var geo=put(a,Vector3.ZERO,surface(n))
  if n in ["Volcanic bottom","Andesite","Cypress","Sumi"]:geo.layers=2
  if n=="Indigo cotton":geo.transparency=.28
  if n in ["fern_02","Kiln-fired ibushi","Paper lantern","Bamboo strips"]:geo.cast_shadow=0
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://map.json"))
 add_child(solid)
 var curtain=StaticBody3D.new();curtain.collision_layer=4;add_child(curtain)
 for z in [0,-6.54,6.54]:
  var c=CollisionShape3D.new();var b=BoxShape3D.new()
  b.size=Vector3(.135,1.08,2.2);c.shape=b;c.position=Vector3(9.22,2.16,z);curtain.add_child(c)
 for z in [-2.0,4.7]:
  for j in range(11 if z<0 else 7):
   var x=7.45
   var zz=z+sign(z)*.78*j
   box(Vector3(x,.53,zz),Vector3(.09,.72,.09),material("4c3025"))
  box(Vector3(7.45,.88,(-5.88 if z<0 else 7.02)),Vector3(.11,.10,8.0 if z<0 else 5.6),material("723e24"))
  box(Vector3(7.45,.46,(-5.88 if z<0 else 7.02)),Vector3(.06,.06,8.0 if z<0 else 5.6),material("47291e"))
 for a in data.solids:
  var p=Vector3((a[1]+a[4])/2,(a[3]+a[6])/2,-(a[2]+a[5])/2)
  var d=Vector3(a[4]-a[1],a[6]-a[3],a[5]-a[2])
  if p.y>2.2 or p.x< -6 or p.z< -10.5 or p.z>10.5:continue
  if a[0]=="Riverstone":
   if p.x>5.3 or a[6]<-.1:continue
   d*=.66
  if a[0]=="Baluster":continue
  if a[0]=="Floor cushion":continue
  obstacle(Vector3(p.x,.9,p.z),Vector3(max(d.x,.08),3.3,max(d.z,.08)))
 for j in [-1,1]:
  if j<0:obstacle(Vector3(7.29,1,-10.03),Vector3(15,4,.2))
  else:
   obstacle(Vector3(3.95,1,10.03),Vector3(7.96,4,.2))
   obstacle(Vector3(12.,1,10.03),Vector3(5.5,4,.2))
  obstacle(Vector3(0,1,j*7.98),Vector3(10.3,4,.25))
  obstacle(Vector3(5.26 if j<0 else 6.04,1,1.54 if j<0 else 4.07),Vector3(1.3 if j<0 else 2.92,3,.16))
  box(Vector3(5.29 if j<0 else 6.05,.48,1.54 if j<0 else 4.06),Vector3(1.24 if j<0 else 2.75,.09,.1),material("754630","oak.jpg"))
  for x in ([4.78,5.89] if j<0 else [4.8,6.05,7.34]):
   box(Vector3(x,.28,1.54 if j<0 else 4.06),Vector3(.09,.65,.1),material("512e20"))
 obstacle(Vector3(-4.32,.5,0),Vector3(.15,4,16))
 obstacle(Vector3(14.57,1,0),Vector3(.28,4,21))
 obstacle(Vector3(4.86,1,-4.93),Vector3(.28,4,6.8))
 obstacle(Vector3(4.86,1,6.16),Vector3(.28,4,4.57))
 obstacle(Vector3(7.44,1,-5.07),Vector3(.12,4,6.98))
 obstacle(Vector3(7.44,1,7.1),Vector3(.12,4,6.2))
 box(Vector3(0,-.98,0),Vector3(95,.7,95),material("26312d")).layers=2
 var trees={}
 for a in data.trees:
  var h=a[3]*1.24
  var me=QuadMesh.new()
  me.size=Vector2(h,h)
  var m=material(["a04622","94a675","7e9b81","b15827"][randi()%4],"tree.png")
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  m.alpha_scissor_threshold=.44
  m.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
  m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
  var pos=Vector3(a[0],a[2]+h*.39,-a[1])
  if not mobile:
   put(me,pos,m).cast_shadow=0
   continue
  m.billboard_keep_scale=true
  if not trees.has(m):trees[m]={}
  var cell=Vector2i(floori(pos.x/21.),floori(pos.z/21.))
  if not trees[m].has(cell):trees[m][cell]=[]
  trees[m][cell].append(Transform3D(Basis.from_scale(Vector3.ONE*h),pos))
 for m in trees:
  for items in trees[m].values():
   var n=MultiMeshInstance3D.new()
   n.material_override=m;n.cast_shadow=0;add_child(n)
   var quad=QuadMesh.new();quad.size=Vector2.ONE
   wild.upload([n,quad,items,false])
 for a in data.lights:
  if a[2]>4:continue
  var p=Vector3(a[0],a[2],-a[1])
  halo(p,.92)
  light(p+Vector3(0,.16,.24),3.7,1.5)
 for z in [-6.6,0,6.6]:light(Vector3(11.7,2.8,z),5.9,2.15)
 light(Vector3(6.3,2.85,1.87),5.5,1.55)
func light(p,r,e):
 var a=OmniLight3D.new()
 a.light_color=Color("ffae65");a.omni_range=r;a.light_energy=e*.84
 add_child(a);a.position=p
var mobile=OS.has_feature("android")
var low_power=false
var suspend_fx=false
var reed_near=false
var mirror_elapsed=1.
var sun
var spray
func power_mode(low):
 low_power=low
 wild.adjust_budget(low)
 sun.shadow_enabled=not low
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=16.
 sun.shadow_blur=1.
 spray.emitting=false
 spray.amount=22 if low else 48
 spray.emitting=true
 if mirror:
  for m in surfaces:m.set_shader_parameter("mirror_ready",not low)
  mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
  mirror_elapsed=1.
func landscape():
 var sky=Sky.new()
 var sm=ShaderMaterial.new();sm.shader=load("res://ridge.gdshader")
 sm.set_shader_parameter("mountains",photo("ridge"))
 sky.sky_material=sm
 var env=Environment.new();env.background_mode=Environment.BG_SKY;env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("b6c4ea")
 env.ambient_light_energy=.29
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.fog_enabled=true;env.background_energy_multiplier=.69;env.fog_sky_affect=.04;env.fog_density=.0048;env.fog_light_color=Color("475870")
 var we=WorldEnvironment.new();we.environment=env;add_child(we);dusk_env=env
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-26,-56,0)
 sun.light_color=Color("ffd9ac");sun.light_energy=.24;sun.shadow_enabled=true;sun.directional_shadow_max_distance=29;sun.shadow_blur=2.4
 add_child(sun)
func water():
 var pl=PlaneMesh.new();pl.size=Vector2(10.05,17.04);pl.subdivide_width=66;pl.subdivide_depth=110
 var mat=ShaderMaterial.new();mat.shader=load("res://pond.gdshader")
 register_pool(put(pl,Vector3(0,-.11,0),mat),mat,false)
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 43:
  var t=i/42.
  for j in 15:
   var u=j/14.;var side=u*2.-1.
   st.set_uv(Vector2(u,t))
   st.add_vertex(Vector3(-3.04+.62*t+.014*sin(u*22.)*t,1.09-1.24*t*t+.018*cos(13.*u)*t,2.14+side*(.215-.069*t)))
   if i>0 and j>0:
    for k in [-16,-1,-15,-15,-1,0]:st.add_index(i*15+j+k)
 st.generate_normals()
 var fm=ShaderMaterial.new();fm.shader=load("res://stream.gdshader")
 put(st.commit(),Vector3.ZERO,fm)
 spray=CPUParticles3D.new();add_child(spray);spray.position=Vector3(-2.42,-.095,2.14);spray.amount=143;spray.lifetime=.45
 spray.direction=Vector3.UP;spray.spread=45;spray.initial_velocity_min=.6;spray.initial_velocity_max=2.1;spray.gravity=Vector3.DOWN*9.8
 var b=SphereMesh.new();b.radius=.008;b.height=.019;b.radial_segments=5;b.rings=3;b.material=material("ade9ef","",.2);spray.mesh=b;spray.emitting=true
 var fog=ShaderMaterial.new();fog.shader=load("res://mist.gdshader")
 for i in 16:
  var q=QuadMesh.new();q.size=Vector2(3+randf()*2,1.14)
  var mist_pos=Vector3(randf_range(-3,3),.31,randf_range(-6.5,6.5))
  if not mobile or i%2==0:put(q,mist_pos,fog).cast_shadow=0
var wild=preload("res://Field.gd").new()
func _ready():
 grain=photo("grain")
 specimens()
 if not mobile and DisplayServer.get_name()!="headless":get_viewport().msaa_3d=Viewport.MSAA_2X
 seed(47);landscape();load_geo();water();outer_garden()
 if mobile:batch_garden()
 for obj in get_children():
  if obj is GeometryInstance3D:
   obj.visibility_range_end=58. if mobile else 76.
   if mobile and obj is MeshInstance3D and obj.mesh is ArrayMesh and obj.position==Vector3.ZERO:
    obj.visibility_range_end=34.
   obj.visibility_range_end_margin=4.
 add_child(wild);wild.build(self);finish_beams()
 joinery.attach(self)
 start_mirror()



# Batch static pieces by material for mobile.
var lamp_sites=[]
var batches={}
func beam(x,y,z,w,h,d,m,tilt=0.,roll=0.):
 var key=Vector2i(floori((x+5.)/24.),floori((z+1.)/24.)) if mobile else Vector2i.ZERO
 if not batches.has(m):batches[m]={}
 if not batches[m].has(key):batches[m][key]=[]
 var axes=Basis.from_euler(Vector3(tilt,0,roll))*Basis.from_scale(Vector3(w,h,d))
 batches[m][key].append(Transform3D(axes,Vector3(x,y,z)))
func finish_beams():
 for m in batches:
  for transforms in batches[m].values():
   var node=MultiMeshInstance3D.new()
   node.material_override=m
   if m in floors:node.layers=2
   if mobile:
    node.visibility_range_end=56.;node.visibility_range_end_margin=4.
   if wild.g==null:
    add_child(node)
    wild.upload([node,BoxMesh.new(),transforms,false])
   else:wild.submit(node,BoxMesh.new(),transforms,false)
 batches.clear()
func beacon(x,z,y=.85):
 var coal=material("383039");var lit=material("ffa956","",1.02)
 if y<1.:
  beam(x,.32,z,.25,.62,.25,surface("Andesite"))
  obstacle(Vector3(x,.56,z),Vector3(.38,2,.38))
 beam(x,y,z,.30,.46,.30,lit)
 for s in [-1,1]:
  beam(x,y+s*.25,z,.47,.07,.47,coal)
  for t in [-1,1]:beam(x+s*.154,y,z+t*.154,.034,.49,.034,coal)
 beam(x,y+.31,z,.32,.065,.32,coal)
 beam(x,y+.38,z,.11,.09,.11,coal)
 lamp_sites.append(Vector3(x,y,z))
 halo(Vector3(x,y,z),1.44)
 light(Vector3(x,y,z),3.4,1.7)
 if y<1.:shade(x,z,1.2,1.2)
func shelter(x,z,w,d,h,shop):
 var oak=surface("Aged chestnut");var tile=surface("Tile lip");var trim=material("41281e")
 for side in [-1,1]:
  for t in [-1,1]:
   var q=x+side*w*.5;var r=z+t*d*.5
   shade(q,r,1.55,1.55)
   beam(q,h*.5,r,.19,h,.19,oak)
   beam(q,.17,r,.32,.4,.32,surface("Andesite"))
   obstacle(Vector3(q,1.5,r),Vector3(.24,3.6,.24))
   beam(q,h-.32,r,.44,.12,.44,trim)
  beam(x,h-.13,z+side*d*.5,w+.8,.23,.21,oak)
  beam(x+side*w*.5,h-.21,z,.21,.2,d+.8,trim)
  var span=d*.5+.63
  beam(x,h+.12*span,z+side*span*.5,w+1.32,.15,span*1.047,tile,side*.29)
  beam(x,h-.06,z+side*span,w+1.46,.15,.18,trim)
  for j in int((w+1.3)*5):
   beam(x-w*.5-.57+j*.2,h+.12*span+.092,z+side*span*.5,.056,.065,span*1.058,tile,side*.29)
 beam(x,h+d*.135+.22,z,w+1.64,.18,.21,tile)
 for j in int(w*3):beam(x-w*.5+.15+j*.33,h-.18,z,.08,.12,d+1.,oak)
 if shop:
  var back=z+d*.5
  beam(x,1.44,back,w,2.9,.15,trim)
  beam(x,1.58,back-.09,w-.48,1.65,.04,surface("Shoji"))
  for j in int(w*4):beam(x-w*.5+j*.25,1.58,back-.13,.034,1.76,.07,trim)
  for j in 6:beam(x,.765+j*.33,back-.14,w,.039,.08,trim)
  beam(x,.52,z+.36,w-.7,.98,.75,oak)
  beam(x,1.04,z+.36,w-.54,.095,.88,surface("Cypress"))
  obstacle(Vector3(x,1,z+.68),Vector3(w-.6,3,1.58))
  for j in 9:
   var xx=x+(j-4)*.56
   beam(xx,h-.61,z-d*.5,.54,.76,.035,material("293959"))
   beam(xx,h-.87,z-d*.5-.022,.54,.032,.01,material("d2b78c"))
  for j in [-1,1]:beacon(x+j*(w*.5-.38),z-d*.5-.2,2.)
  light(Vector3(x,2.15,z),4.,1.9)
var floors=[]
func mineral(tone,frequency):
 var m=material(tone)
 var noise=FastNoiseLite.new()
 noise.seed=128;noise.frequency=frequency
 var img=noise.get_seamless_image(128,128)
 img.convert(Image.FORMAT_L8)
 var raw=img.get_data()
 var strength=.29 if frequency>.15 else .13
 for i in raw.size():raw[i]=clampi(roundi(129+(raw[i]-128)*strength),0,255)
 img.set_data(128,128,false,Image.FORMAT_L8,raw)
 img.generate_mipmaps()
 floors.append(m)
 m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3(.69,.69,.69)
 m.roughness=.68
 m.albedo_texture=ImageTexture.create_from_image(img)
 return m
func outer_garden():
 seed(205)
 var oak=surface("Aged chestnut");var dark=material("452b22","oak.jpg")
 var stone=surface("Andesite");var slate=surface("Tile lip")
 var earth=mineral("9d9685",.42)
 var moss=mineral("849764",.17)
 # Raised passage from the existing east veranda.
 for j in 20:
  var z=10.075+j*.15;var y=.237-.197*clampf((z-10.6)/2.4,0.,1.)
  beam(8.62,y-.074,z,2.52,.14,.147,surface("Cypress"))
 for s in [-1,1]:
  var x=8.62+s*1.23
  obstacle(Vector3(x,1.1,11.44),Vector3(.17,3.,3.12))
  beam(x,.78,11.52,.115,.11,3.1,oak,.068)
  for j in 10:beam(x,.42,10.1+j*.31,.07,.78,.07,dark)
  beam(x,1.44,12.92,.2,2.94,.21,oak)
  beam(8.62+s*.92,2.79,11.38,2.02,.14,3.82,slate,0.,-s*.3)
  beacon(8.62+s*1.55,12.79)
  beacon(8.62+s*.86,12.85,2.05)
 beam(8.62,2.62,12.92,3.12,.22,.21,dark)
 for x in range(-5,15):
  for z in range(12,28):
   if x>=-2 and x<4 and z>=15 and z<19:continue
   if z==12 and x in [7,8,9]:continue
   beam(x+.5,-.12,z+.5,1.,.285,1.,earth)
 for x in [7.18,10.08]:beam(x,-.16,12.5,.6,.36,1.,earth)
 # Staggered flagstones join the bridge, tea counter and covered pavilion.
 var paving=[mineral("938b80",.08),mineral("afa598",.1),mineral("95928f",.075)]
 for j in 23:
  for s in [-1,1]:
   beam(8.62+s*.57,.03,13.23+j*.48,1.12,.026,.465,paving.pick_random())
 for j in 15:
  for z in [13.44,19.84,20.46]:
   beam(-.92+j*.56,.03,z,.545,.026,.6,paving.pick_random())
 for j in 14:
  for x in [4.7,5.36,-2.98]:beam(x,.03,14.04+j*.4,.64,.026,.385,paving.pick_random())


 var pool=PlaneMesh.new();pool.size=Vector2(6.15,4.2);pool.subdivide_width=32;pool.subdivide_depth=24
 var ripple=ShaderMaterial.new();ripple.shader=load("res://pond.gdshader")
 register_pool(put(pool,Vector3(1,-.085,17),ripple),ripple,true)
 for s in [-1,1]:
  obstacle(Vector3(1+s*2.,.66,17),Vector3(2.12,3,4.12))
  for j in 2:
   for k in 4:rock(1+s*(1.22+k*.51),15+j*4)
  for k in 8:rock(1+s*3.,15.25+.5*k)
  for j in 17:
   var z=14.2+j*.325;var y=.04+.34*cos((z-16.8)*PI/5.2)
   beam(1+s*.91,y+.59,z,.09,.1,.35,material("9e402a","oak.jpg"),.407*sin((z-16.8)*PI/5.2))
   if j%4==0:beam(1+s*.91,y+.24,z,.11,1.03,.11,dark)
  obstacle(Vector3(1+s*.91,.84,16.8),Vector3(.09,2.,5.24))
 for j in 26:
  var z=14.3+.2*j
  beam(1,-.028+.34*cos((z-16.8)*PI/5.2),z,2.,.13,.196,oak,.407*sin((z-16.8)*PI/5.2))
 shelter(.55,23.45,4.3,3.62,2.72,false)
 for s in [-1,1]:
  beam(.55+s*1.74,.37,23.45,.53,.16,2.32,oak)
  obstacle(Vector3(.55+s*1.74,.55,23.45),Vector3(.5,2.,2.32))
  for t in [-1,1]:beam(.55+s*1.74,.19,23.45+t*.94,.46,.36,.14,dark)
 beacon(.55,23.45,2.18)
 shelter(9.78,25.78,5.9,3.38,2.94,true)
 for pos in [[-.56,14.47],[2.75,18.98],[6.58,21.24],[12.65,16.3],[-2.95,22.18],[4.96,25.36]]:
  beacon(pos[0],pos[1])
 # Continuous plaster wall, capped in tile.
 for side in [-1,1]:
  var x=5.08+side*9.49
  obstacle(Vector3(x,1.,19.94),Vector3(.19,4.,16.3))
  beam(x,1.,19.94,.16,2.,16.3,material("887965"))
  beam(x,2.,19.94,.5,.16,16.45,slate)
  beam(x,.24,19.94,.32,.48,16.3,stone)
  for j in 9:beam(x,1.,12+j*2,.23,2.08,.18,dark)
 for segment in [[-.29,8.42],[10.83,7.44]]:
  var cx=segment[0];var width=segment[1]
  obstacle(Vector3(cx,1.,27.9),Vector3(width,4,.19))
  beam(cx,1.,27.9,width,2.,.17,dark)
  beam(cx,2.,27.9,width,.16,.54,slate)
  for j in int(width*4):beam(cx-width*.5+.124+j*.25,1.,27.79,.18,1.96,.085,oak)
 obstacle(Vector3(1.42,1.,12.),Vector3(11.9,4.,.2))
 obstacle(Vector3(12.26,1.,11.),Vector3(4.45,4.,2.15))
 beam(12.26,1.,12.,4.45,2.,.2,dark)
 beam(12.26,2.,12.,4.45,.16,.4,slate)
 for j in 17:beam(10.21+j*.25,1.,12.12,.17,2.,.08,oak)
 for pos in [[-3.68,13.22],[4.86,12.38],[13.35,14.1],[12.44,18.76],[13.37,20.9],[5.16,23.55],[-3.24,26.31],[3.76,26.56]]:
  var x=pos[0];var z=pos[1]
  beam(x,.09,z,1.48,.15,1.38,moss)
  shade(x,z,3.3,3.3)
  for j in 8:fern(x+.57*sin(j*2.4),z+.54*cos(j*2.4),randf_range(.72,1.45))
  for j in 6:rock(x+.6*cos(j*1.047),z+.6*sin(j*1.047))
  maple(x,z,randf_range(4.4,6.3))
 for j in 19:
  if absf(-6+j*1.3-5.55)>3.:maple(-6+j*1.3,randf_range(29.,32.),randf_range(5.,10.))
  if j<14:
   for s in [-1,1]:maple(5.+s*randf_range(10.8,13.6),12+j*1.3,randf_range(5.,9.))
 for j in 3:
  var tray=8.18+j*1.54
  beam(tray,1.105,26.12,.69,.045,.37,material("40201d"))
  for t in [-1,1]:
   var cup=CylinderMesh.new();cup.top_radius=.071;cup.bottom_radius=.049;cup.height=.113
   put(cup,Vector3(tray+t*.14,1.18,26.12),material("bfdbcb"))
   var tea=CylinderMesh.new();tea.top_radius=.06;tea.bottom_radius=.06;tea.height=.007
   put(tea,Vector3(tray+t*.14,1.24,26.12),material("674323"))
 finishing()
 # Leaf drift stays close to the garden edges and tree wells.
 var colors=[material("a74b20"),material("ac632c"),material("7d301e"),material("764221")]
 for i in 390:
  var x=randf_range(-4.,14.)
  var z=randf_range(12.58,27.5)
  if x>-2.3 and x<4.35 and z>14.2 and z<19.5:continue
  if z<13.3 and absf(x-8.62)<1.58:continue
  if x>-.7 and x<11. and z<23. and i%4!=0:continue
  var scale_factor=randf_range(.036,.081)
  var leaf=colors.pick_random()
  if not batches.has(leaf):batches[leaf]={Vector2i.ZERO:[]}
  var rot=randf()*TAU
  for j in [-1,0,1]:
   var axes=Basis(Vector3.UP,rot+j*.72)*Basis.from_scale(Vector3(scale_factor*.43,.002,scale_factor))
   batches[leaf][Vector2i.ZERO].append(Transform3D(axes,Vector3(x,.047+randf()*.002,z)+axes.z*.34))
 finish_beams()
func rock(x,z):
 var b=put(boulder,Vector3(x,.032,z),surface("rock_moss_set_02"))
 b.scale=Vector3(randf_range(.59,1.04),randf_range(.29,.69),randf_range(.52,.77));b.rotation.y=randf()*PI
 if z>14.8 and z<19.4 and x<4.4:
  shade(x,z,1.25,1.15)
  if randf()<.53:fern(x,z,.86)
func fern(x,z,h):
 var a=put(frond,Vector3(x,.23*h,z),material("829257","fern.jpg"))
 a.scale=Vector3(h,h*.52,h);a.rotation.y=randf()*TAU;a.cast_shadow=0
func maple(x,z,h):
 var m=material(["da7b41","b7492c","72916b","b36434"].pick_random(),"tree.png")
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.42
 var q=QuadMesh.new();q.size=Vector2(h,h)
 for angle in [0.,PI*.5]:
  var a=put(q,Vector3(x,h*.43,z),m)
  a.rotation.y=angle+.32;a.cast_shadow=0
 if h<6.31 and x>-4. and x<14. and z<28.:
  var trunk=CylinderMesh.new();trunk.top_radius=.045;trunk.bottom_radius=.157;trunk.height=h*.54;trunk.radial_segments=9
  put(trunk,Vector3(x,h*.27,z),material("674536","oak.jpg"))



var boulder
var frond
var grain
var mirror
var lens
var surfaces=[]
var glows={}
func photo(title):
 var img=Image.new()
 img.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://dusk_assets/"+title+".bin"))
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)
func specimens():
 var f=FileAccess.open("res://dusk_assets/plant.bin",FileAccess.READ)
 for k in 2:
  var n=f.get_32();var a=[];a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
  a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
  a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
  var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  var indexed=SurfaceTool.new();indexed.create_from(mesh,0);indexed.index();mesh=indexed.commit()
  if k:frond=mesh
  else:boulder=mesh
func soft(glow):
 if glows.has(glow):return glows[glow]
 var m=StandardMaterial3D.new();m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var tex=GradientTexture2D.new();tex.width=96;tex.height=96
 tex.fill=GradientTexture2D.FILL_RADIAL;tex.fill_from=Vector2(.5,.5);tex.fill_to=Vector2(1.,.5)
 var grad=Gradient.new()
 grad.offsets=PackedFloat32Array([0.,.28,1.])
 grad.colors=PackedColorArray([Color("ff993ebe"),Color("ff903948"),Color("ff852000")] if glow else [Color("100e0cd4"),Color("100e0c88"),Color("100e0c00")])
 tex.gradient=grad;m.albedo_texture=tex
 if glow:
  m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 glows[glow]=m;return m
func halo(p,w):
 var q=QuadMesh.new();q.size=Vector2(w,w)
 var a=put(q,p,soft(true));a.cast_shadow=0;a.layers=2
func shade(x,z,w,d):
 var q=PlaneMesh.new();q.size=Vector2(w,d)
 var a=put(q,Vector3(x,.047,z),soft(false));a.cast_shadow=0;a.layers=2
func register_pool(node,mat,outside):
 node.cast_shadow=0;node.layers=2
 mat.set_shader_parameter("outdoor",outside);surfaces.append(mat)
func start_mirror():
 if DisplayServer.get_name()=="headless":return
 mirror=SubViewport.new();mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(mirror)
 lens=Camera3D.new();lens.cull_mask=1;lens.near=.035;lens.far=90.;mirror.add_child(lens)
 for m in surfaces:
  m.set_shader_parameter("reflected",mirror.get_texture())
  m.set_shader_parameter("mirror_ready",true)
var dusk_env
var light_blend=-1.
func _process(_delta):
 if not mirror or suspend_fx:return
 var eye=get_viewport().get_camera_3d()
 if not eye:return
 var p=eye.global_position
 var blend=smoothstep(25.,34.,p.z)
 if absf(blend-light_blend)>.002:
  light_blend=blend
  dusk_env.ambient_light_energy=.29+.035*blend
  dusk_env.fog_density=.0048+.0019*blend
  dusk_env.fog_light_color=Color("475870").lerp(Color("535f73"),blend)
  sun.light_energy=.24+.097*blend
  sun.light_color=Color("ffd9ac").lerp(Color("ffdbb7"),blend)
 var high=smoothstep(30.,155.,p.y)
 dusk_env.fog_density=lerpf(.0048+.0019*blend,.00175,high)
 if mobile:
  var nearby=p.distance_squared_to(spray.position)<144.
  if spray.emitting!=nearby:spray.emitting=nearby
  if low_power:return
 mirror_elapsed+=_delta
 var outside=p.z>10.
 var center=Vector3(1.,-.085,17.) if outside else Vector3(0.,-.11,0.)
 if p.z>30.:
  if wild.bank(p.x,p.z)>17.:return
  if absf(p.z-56.)>4. and (56.-p.z)*eye.global_basis.z.z>absf(p.z-56.)*.9:return
  center=Vector3(p.x,wild.WATER,wild.river(p.x))
 elif p.distance_to(center)>(14. if outside else 15.):return
 var changed=absf(lens.fov-eye.fov)>.15 or absf(lens.rotation.y-eye.rotation.y)>.002 or absf(lens.rotation.x+eye.rotation.x)>.002 or lens.position.distance_squared_to(Vector3(p.x,2.*center.y-p.y,p.z))>.0004
 var period=(.12 if changed else .5) if mobile else (.016 if changed else .10)
 if reed_near:period=maxf(period,.24 if mobile else .069)
 if mirror_elapsed<period:return
 mirror_elapsed=0.
 var size=get_viewport().get_visible_rect().size
 var w=288 if mobile else (576 if p.z>30. else 768)
 mirror.size=Vector2i(w,roundi(w*size.y/size.x))
 lens.fov=eye.fov
 lens.position=Vector3(p.x,2.*center.y-p.y,p.z)
 lens.rotation=Vector3(-eye.rotation.x,eye.rotation.y,0.)
 mirror.render_target_update_mode=SubViewport.UPDATE_ONCE


func finishing():
 var cypress=surface("Aged chestnut")
 var trim=material("593527","oak.jpg")
 var tile=material("404853","oak.jpg")
 var gravel=mineral("696557",.24)
 var base=mineral("948775",.12)
 var gilt=material("b38843")
 # Ridge caps, rafters and fascia frame the corridor on both sides.
 for j in 2:
  var side=2*j-1
  beam(8.62+side*.92,2.68,13.31,2.13,.132,.11,cypress,0.,-side*.3)
  beam(8.62+side*.92,2.83,13.34,2.13,.067,.13,trim,0.,-side*.3)
  beam(8.62+side*1.86,2.46,11.39,.14,.21,4.14,trim)
  for i in 14:
   beam(8.62+side*.93,2.64,9.55+.278*i,2.02,.117,.105,cypress,0.,-side*.3)
   beam(8.62+side*.93,2.901,9.55+.278*i,2.095,.094,.101,tile,0.,-side*.3)
  beam(8.62+side*1.24,2.315,12.92,.47,.15,.46,cypress)
  beam(8.62+side*1.24,2.22,12.92,.29,.07,.32,trim)
  beam(8.62+side*.86,2.43,12.85,.035,.33,.035,gilt)
  for y in [.22,.9,2.19]:beam(8.62+side*1.23,y,12.92,.222,.045,.232,gilt)
 beam(8.62,3.16,11.4,.2,.16,4.23,tile)
 for j in 6:beam(8.62,2.36,9.92+j*.51,2.69,.122,.105,trim)
 for side in [-1,1]:
  var x=5.08+side*9.49
  for i in 41:
   beam(x-side*.092,.36,12.16+i*.385,.26,.47,.37,base)
  for y in [.69,1.77,1.91]:beam(x-side*.105,y,19.97,.113,.091,16.16,trim)
  for i in 84:beam(x,2.1,12.+i*.19,.61,.067,.078,tile)
  for i in 22:
   var z=12.5+i*.67
   beam(x-side*.29,.073,z,.48,.077,.67,gravel)
   if i%3!=0:fern(x-side*.35,z,randf_range(.49,1.13))
 # Western fence and the timber return wall.
 for section in [[1.25,11.65],[12.34,4.48]]:
  var x=section[0];var w=section[1]
  var h=2.55 if x<6. else 2.
  for y in [.41,1.32,h-.15]:beam(x,y,12.139,w,.117,.127,trim)
  beam(x,h+.02,12.,w+.15,.12,.48,tile)
  beam(x,.165,12.14,w,.285,.33,base)
  for j in int(w/.192):beam(x-w*.5+j*.192,h+.102,12.,.08,.061,.56,tile)
  for j in int(w/1.33)+1:
   var px=x-w*.5+j*1.33
   beam(px,h*.51,12.19,.136,h,.12,cypress)
   if px<6.4 or px>10.9:fern(px,12.4,.84)
  for j in int(w/.45):beam(x-w*.5+j*.45,.116,12.31,.444,.159,.24,base)
 # Shaded joints, lantern ribs and moss at foundation level.
 for pos in lamp_sites:
  var x=pos.x;var z=pos.z
  for k in [-1,1]:
   for i in 6:
    var y=pos.y-.182+.072*i
    beam(x,y,z+k*.153,.302,.008,.01,cypress)
    beam(x+k*.153,y,z,.01,.008,.302,cypress)
  if pos.y<1.:
   beam(x,.14,z,.43,.19,.43,base)
   beam(x,.245,z,.31,.045,.31,tile)
   beam(x,.596,z,.373,.052,.373,cypress)
   beam(x,pos.y+.402,z,.159,.041,.159,gilt)
 for x in [9.78,.55]:
  var z=25.78 if x>5 else 23.45
  var w=5.9 if x>5 else 4.3
  var h=2.94 if x>5 else 2.72
  var d=3.38 if x>5 else 3.62
  for side in [-1,1]:
   var px=x+side*w*.5
   for k in [-1,1]:
    beam(px,h-.39,z+k*d*.5,.33,.084,.37,cypress)
    beam(px,h-.47,z+k*d*.5,.246,.073,.28,trim)
    beam(px,.46,z+k*d*.5,.21,.063,.21,gilt)
   beam(px,h-.32,z,.13,.125,d+.93,cypress)
   if x<5:
    beam(px,.94,z,.094,.11,d,cypress)
    for j in 15:beam(px,.51,z-d*.5+j*.25,.043,.86,.043,trim)
   var span=d*.5+.63
   for j in 8:beam(x,h+.277*span-.089*j,z+side*(.09+j*.313),w+1.36,.034,.063,tile,side*.29)
  if x<5:shade(x,z,w+1.4,d+1.45)
  else:
   shade(x,z,w+1.,3.45)
   for i in 35:beam(x-w*.5+.4+i*.15,.52,z-.024,.081,.89,.045,cypress)
   beam(x,.21,z-.053,w-.62,.11,.08,trim)
 for k in [-1,1]:
  for j in 5:
   var z=14.2+j*1.3
   var y=.04+.34*cos((z-16.8)*PI/5.2)
   beam(1+k*.91,y+.79,z,.151,.067,.151,gilt)
  for j in 17:
   var z=14.2+j*.325
   var y=.04+.34*cos((z-16.8)*PI/5.2)
   beam(1+k*.91,y+.22,z,.052,.062,.352,trim,.407*sin((z-16.8)*PI/5.2))


# Collapse repeated courtyard props while retaining each material and render layer.
func batch_garden():
 var groups={}
 for n in get_children():
  if not n is MeshInstance3D:continue
  var m=n.material_override
  var mesh=n.mesh
  var tr=n.transform
  if mesh is QuadMesh and m is StandardMaterial3D:
   if m.billboard_mode!=BaseMaterial3D.BILLBOARD_DISABLED:m.billboard_keep_scale=true
   tr.basis=tr.basis.scaled_local(Vector3(mesh.size.x,mesh.size.y,1.))
   mesh=QuadMesh.new();mesh.size=Vector2.ONE
  elif mesh is PlaneMesh and m==glows.get(false):
   tr.basis=tr.basis.scaled_local(Vector3(mesh.size.x,1.,mesh.size.y))
   mesh=PlaneMesh.new();mesh.size=Vector2.ONE
  elif mesh is BoxMesh and n.layers==1:
   tr.basis=tr.basis.scaled_local(mesh.size)
   mesh=BoxMesh.new()
  elif mesh!=boulder and mesh!=frond:continue
  var key=[m,mesh.get_class(),n.layers,n.cast_shadow, floori(n.position.z/10.)]
  if not groups.has(key):groups[key]=[mesh,[]]
  groups[key][1].append(tr)
  remove_child(n);n.free()
 for key in groups:
  var n=MultiMeshInstance3D.new()
  n.material_override=key[0];n.layers=key[2];n.cast_shadow=key[3]
  add_child(n)
  wild.upload([n,groups[key][0],groups[key][1],false])
