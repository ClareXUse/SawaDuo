extends Node
const KEY="""-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAse8HAzRbrge6LgM4u0S3
hKbQJPbA0BFwTzV1eAKdQXs5jR2LMhq4JOWjDRFshRw5YZ1aBFk7DBXUY7jv60Ag
ItP9keRihWHH+i9Q/OFhCYqBlrdU/cnYe4Q3cpygVMWCYJhlYOhfFg+6Y8YJoBuv
+NJLf72Aq7JPePikFqblwrL1+9Dwpz+9m8frD97MLTF3Yvp0WcZrUE0YaUv4QcKZ
bIdSwasl2zto4r02XT95U1N4WIw7bP7dOQX5wUy81ghWnLp6bXrOZt326Of3g6Vu
N3smG8Lr/fPm+0AKSMBJkbb69kQfeoiQMbUzqB44nsbP89AnGC5bJrtfDlH4PWsV
kW60WOylCuk+N3HxjlUy0g+ZqUD0pD0mq8Quk7y8K1mRH697zCwy0zQKyOutegQ7
veVOi7GyWgHtizSDerUUKrpcoS3aVVDsaF1apsOT2wnOfGfXrishxoQMK+BBy67e
5VhCNYNe97n/OFg+zEIKaHI1hbRaPYLcKxhVa4/VUHMnAgMBAAE=
-----END PUBLIC KEY-----"""
const BASE=223
const API="https://sawa.seniorghser.cc/content"
var rev=BASE
var current=PackedByteArray()
var nick=LineEdit.new()
var note=Label.new()

var login=Button.new()
var layer=CanvasLayer.new()
var font=SystemFont.new()
var phone=OS.has_feature("android") or "--guest" in OS.get_cmdline_user_args()
var req=HTTPRequest.new()
func _ready():
 get_tree().auto_accept_quit=false
 configure_request()
 if not phone:
  layer.free();nick.free();login.free();note.free();play("赤狐");return
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 add_child(layer)
 var root=Control.new();layer.add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var photo=TextureRect.new();photo.texture=load("res://dusk.png");photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 root.add_child(photo);photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var veil=ColorRect.new();veil.color=Color("0c17296a");root.add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","Noto Sans SC","sans-serif"])
 var panel=Panel.new();root.add_child(panel);panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT);panel.offset_left=-540;panel.offset_right=-74;panel.offset_top=-279;panel.offset_bottom=279
 panel.add_theme_stylebox_override("panel",style("101f2aef",24))
 label(panel,"S A W A    /    山 泉",38,30,32,"ffe0a3")
 label(panel,"双人庭院     ·     昵称登录",38,90,20,"c4d6db")
 label(panel,"你的昵称",38,158,18,"ffdfae")
 place(panel,nick,38,201,390,62,23)
 nick.max_length=10;nick.placeholder_text="输入昵称";nick.alignment=HORIZONTAL_ALIGNMENT_CENTER
 nick.add_theme_stylebox_override("normal",style("293e48",12))
 nick.add_theme_stylebox_override("focus",style("345365",12))
 nick.text=FileAccess.get_file_as_string("user://nick.txt") if FileAccess.file_exists("user://nick.txt") else "白狐"
 button(panel,login,"免密登录",295,true)
 label(panel,"无需注册    /    游戏内菜单可更新",38,388,19,"cbdce0")
 place(panel,note,38,454,390,77,17);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 note.add_theme_color_override("font_color",Color("cee3e4"))
 login.pressed.connect(func():play(nick.text.strip_edges()))
 note.text="首次加入请在电脑上点允许，之后自动加入"
func style(color,r):
 var s=StyleBoxFlat.new();s.bg_color=Color(color);s.set_corner_radius_all(r);s.border_color=Color("e1cd9333");s.set_border_width_all(1);return s
func place(p,a,x,y,w,h,px):
 p.add_child(a);a.position=Vector2(x,y);a.size=Vector2(w,h);a.add_theme_font_override("font",font);a.add_theme_font_size_override("font_size",px)
func label(p,text,x,y,px,c):
 var a=Label.new();place(p,a,x,y,380,46,px);a.text=text;a.add_theme_color_override("font_color",Color(c))
func button(p,a,s,y,main):
 place(p,a,38,y,390,64,23);a.text=s
 for k in ["normal","hover","pressed","disabled","focus"]:
  a.add_theme_stylebox_override(k,style(("efbd69" if k=="pressed" else "ffd993") if main else ("42616f" if k=="pressed" else "29414d"),12))
  a.add_theme_color_override("font_"+("" if k=="normal" else k+"_")+"color",Color("102430" if main else "fff3d8"))
 a.focus_mode=Control.FOCUS_NONE
func version():
 return "v0.2."+str(rev-200)
var game
var prepared=0
var prepared_script
var want=0
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:get_tree().quit()
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(game):game.menu_toggle()
var starting=false
func loading(message):
 login.text=message
 print("Sawa boot ",Time.get_ticks_msec()," ",message)
 await RenderingServer.frame_post_draw

func play(name_in):
 if starting:return
 var n=str(name_in).strip_edges().left(10)
 if n.is_empty():note.text="请填一个昵称";return
 starting=true
 if phone:
  login.disabled=true
  nick.editable=false
  DisplayServer.virtual_keyboard_hide()
  note.text="请保持游戏在前台，加载完成后会自动连接"
  await loading("正在准备庭院…")
  var f=FileAccess.open("user://nick.txt",FileAccess.WRITE)
  if f:f.store_string(n);f.close()
 var script=null
 var prefs=ConfigFile.new()
 if prefs.load("user://active.cfg")==OK:
  var saved=int(prefs.get_value("game","rev",BASE))
  var cache="user://content%d.json"%saved
  # Android release builds of 246/247 skipped the hoist header read.
  if saved>BASE and saved<300 and not (OS.has_feature("android") and saved in [246,247]):
   if phone:await loading("正在校验更新…")
   if FileAccess.file_exists(cache) and validate(saved,FileAccess.get_file_as_bytes(cache)):
    script=prepared_script;rev=saved
   elif phone:
    note.text="更新缓存不可用，先用安装包版本进入，再同步房间"
 if phone:await loading("正在加载场景…")
 if script==null:script=load("res://Duo.gd")
 if not script or not script.can_instantiate():
  if phone:
   note.text="庭院加载失败，请检查可用空间后重试"
   login.text="重新加载";login.disabled=false;nick.editable=true;starting=false
  return
 launch(script,n,{})
 if phone:
  print("Sawa scene ready ",Time.get_ticks_msec()," ",version())
  layer.queue_free()
func launch(script,n,state):
 game=script.new()
 game.nickname=n;game.boot=self;game.handoff=state
 add_child(game)
func configure_request():
 add_child(req);req.use_threads=true;req.timeout=90;req.body_size_limit=25165824;req.max_redirects=0
 req.request_completed.connect(done.bind(req))
func download(v):
 if want==v:return
 if want:abort_download()
 want=v;prepared=0
 if v==BASE:
  prepared=BASE;prepared_script=load("res://Duo.gd");report(true);return
 if v<218 or v>=300:report(false);return
 # Allow a newly installed phone to join the old room without a second download.
 var bundled="res://room_sync/%d.bin"%v
 if FileAccess.file_exists(bundled) and validate(v,FileAccess.get_file_as_bytes(bundled)):
  report(true);return
 var cache="user://content%d.json"%v
 if FileAccess.file_exists(cache) and validate(v,FileAccess.get_file_as_bytes(cache)):
  report(true);return
 var url=API if phone else "http://127.0.0.1:19744/content"
 if req.request(url+"?rev="+str(v))!=OK:report(false)
func done(result,http,_headers,data,source):
 if source!=req or want==0:return
 if result!=HTTPRequest.RESULT_SUCCESS or http!=200 or not validate(want,data):report(false);return
 var f=FileAccess.open("user://content%d.json"%want,FileAccess.WRITE)
 if not f:report(false);return
 f.store_buffer(data);f.close()
 report(true)
func report(ok):
 var v=want;want=0
 if not ok:prepared=0
 game.tip="已校验，等待同步" if ok else "下载或校验失败，请重试"
 game.send(["prepared" if ok else "failed",v])
func validate(v,data):
 var obj=JSON.parse_string(data.get_string_from_utf8())
 if not obj is Dictionary or not obj.get("zip") is String or not obj.get("sig") is String:return false
 var bytes=Marshalls.base64_to_raw(obj.zip)
 var key=CryptoKey.new()
 if key.load_from_string(KEY,true)!=OK:return false
 var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(bytes)
 if not Crypto.new().verify(HashingContext.HASH_SHA256,hc.finish(),Marshalls.base64_to_raw(obj.sig),key):return false
 var tmp="user://live%d.zip"%v
 var f=FileAccess.open(tmp,FileAccess.WRITE)
 if not f:return false
 f.store_buffer(bytes);f.close()
 var zip=ZIPReader.new()
 if zip.open(tmp)!=OK:return false
 var valid=int(zip.read_file("rev.txt").get_string_from_utf8())==v and zip.file_exists("live%d/Duo.gd"%v)
 zip.close()
 if not valid or not ProjectSettings.load_resource_pack(tmp,false):return false
 prepared_script=load("res://live%d/Duo.gd"%v)
 if not prepared_script or not prepared_script.can_instantiate():return false
 prepared=v;return true
func abort_download():
 if not want:return
 want=0
 req.cancel_request();req.queue_free()
 req=HTTPRequest.new()
 configure_request()
func commit(v):
 if prepared!=v or not game.connected:return
 rev=v;var prefs=ConfigFile.new();prefs.set_value("game","rev",v);prefs.save("user://active.cfg")
 var old=game
 var state={"pos":old.body.position,"yaw":old.yaw,"pitch":old.pitch,"zoom":old.zoom,"socket":old.sock,"online":old.online,"code":old.code,"score":old.score,"gear":old.gear,"life":old.life,"xp":old.xp,"kills":old.kills,"v":old.vspeed,"jump":old.air,"cool":old.cool,"sense":old.sense}
 var nick_old=old.nickname
 remove_child(old);old.queue_free()
 launch(prepared_script,nick_old,state)

