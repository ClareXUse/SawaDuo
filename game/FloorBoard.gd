extends RefCounted
# Draw in the game's existing canvas. No focus change or cursor warp.
const INK=Color("131b1ef7")
const BRASS=Color("edba72")
const JADE=Color("8fd1bd")
const IVORY=Color("fff1d9")
const DIM=Color("a69b85")
func key(ui,p,d):
 var a=Vector2(.69,-.724);var b=Vector2(.724,.69)
 var c=p+a*d*.246
 ui.draw_line(c-a*d*.145,p-a*d*.47,BRASS,d*.087,true)
 for j in [0,1]:
  var v=p-a*d*(.418-.149*j)
  ui.draw_line(v,v+b*d*(.15-.035*j),BRASS,d*.068,true)
 ui.draw_arc(c,d*.184,0.,TAU,24,BRASS,d*.052,true)
 for j in 4:
  var u=Vector2.from_angle(PI*.25*j)*d*.16
  ui.draw_line(c-u,c+u,BRASS,maxf(1.,d*.018),true)
 ui.draw_circle(c,d*.062,JADE)
func details(ui,x,y,h,w):
 var m=ui.g.garden.wild.mill
 key(ui,Vector2(x,y+h*.3),minf(104,h*.4))
 var start=x-w*.137
 ui.script("轮纹铜钥匙",start,y+h*.618,26,IVORY,w*.274,false)
 ui.txt("已使用" if m.key_state==2 else "任务物品",start,y+h*.765,18,JADE,w*.274)
 ui.txt("高地门已打开" if m.key_state==2 else "开启四楼的高地门",start,y+h*.91,18,IVORY,w*.274)
func center(ui):
 return Vector2(ui.size.x*.5,ui.size.y*.5)
func row(ui,i):
 return Rect2(center(ui)+Vector2(-159,-130+(3-i)*69),Vector2(318,63))
func close(ui):
 return Rect2(center(ui)+Vector2(109,-187),Vector2(56,54))
func symbol_icon(ui,m,i,p,color):
 match i:
  0:
   ui.draw_polyline(PackedVector2Array([p+Vector2(-13,-1),p+Vector2(0,-11),p+Vector2(13,-1)]),color,2.,true)
   for j in [-1,1]:ui.draw_line(p+Vector2(8*j,-2),p+Vector2(8*j,9),color,2.,true)
   ui.draw_line(p+Vector2(-11,9),p+Vector2(11,9),color,2.,true)
   ui.draw_rect(Rect2(p+Vector2(-3,2),Vector2(6,7)),color)
  1:
   ui.draw_arc(p,9,0.,TAU,32,color,1.8,true)
   for j in 8:
    var r=Vector2.from_angle(j*TAU/8.)
    ui.draw_line(p+8*r,p+12*r,color,3.,true)
    ui.draw_line(p,p+9*r,color,1.25,true)
   ui.draw_circle(p,3,color)
  2:
   if m.key_state==0:key(ui,p,30.)
   else:
    for j in 3:ui.draw_arc(p,5.+3.*j,0.,TAU,24,color,1.6,true)
    ui.draw_line(p+Vector2(6,9),p+Vector2(13,9),color,2.,true)
  3:
   ui.draw_polyline(PackedVector2Array([p+Vector2(-14,8),p+Vector2(-4,-10),p+Vector2(1,-2),p+Vector2(6,-7),p+Vector2(15,8),p+Vector2(-14,8)]),color,2.,true)
   if m.key_state<2:
    var v=p+Vector2(12,6)
    ui.draw_circle(v,10,INK)
    ui.draw_arc(v-Vector2(0,2),4,PI,TAU,12,BRASS,2.,true)
    ui.rect(Rect2(v-Vector2(6,2),Vector2(12,10)),BRASS,2)
    ui.draw_circle(v+Vector2(0,3),1.45,INK)
func draw(ui,m):
 var c=center(ui)
 ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("09080769"))
 ui.rect(Rect2(c-Vector2(178,190),Vector2(356,380)),INK,11,Color("b38a57"))
 ui.script("鸣泉工坊",c.x-142,c.y-152,24,BRASS)
 var k=close(ui).get_center()
 for j in [-1,1]:ui.draw_line(k-Vector2(8,8*j),k+Vector2(8,8*j),IVORY,2.,true)
 for i in 4:
  var r=row(ui,i);var p=r.get_center()
  var chosen=m.selected==i;var here=m.station==i
  var col=JADE if here else (BRASS if chosen else IVORY)
  ui.rect(r,Color("413428") if chosen else Color("ffffff09"),5,BRASS if chosen else Color.TRANSPARENT)
  ui.txt("0"+str(i+1),p.x-139,p.y+8,22,col)
  ui.script(m.STATIONS[i],p.x-83,p.y+9,24,col)
  if here:ui.draw_circle(p+Vector2(130,0),4.7,JADE)
  symbol_icon(ui,m,i,p+Vector2(84,0),col)
  if chosen:ui.draw_line(p+Vector2(-154,-13),p+Vector2(-154,13),BRASS,3.,true)
 ui.txt("●  所在楼层" if ui.g.phone else "W / S  选择      E  确认      Esc  返回",c.x-170,c.y+170,16,DIM,340)
func input(ui,m,e):
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_ESCAPE:m.choosing=false
   KEY_W,KEY_UP:m.selected=(m.selected+1)%4
   KEY_S,KEY_DOWN:m.selected=posmod(m.selected-1,4)
   KEY_E,KEY_ENTER,KEY_KP_ENTER:m.choose(ui.g,m.selected)
   KEY_1,KEY_2,KEY_3,KEY_4:m.choose(ui.g,e.keycode-KEY_1)
 if e is InputEventScreenTouch and e.pressed and not e.canceled:
  if close(ui).has_point(e.position):m.choosing=false
  for i in 4:
   if row(ui,i).has_point(e.position):m.choose(ui.g,i)
func status(ui,m):
 if not m.direction or not m.carriage(ui.g.body.position.z-m.position.z):return
 var p=center(ui)+Vector2(0,ui.size.y*.22)
 ui.stroke(p.x-116,p.y-28,232,64,INK)
 ui.script(("↑ " if m.direction>0 else "↓ ")+m.STATIONS[m.dest],p.x-100,p.y+2,22,IVORY,200)
 ui.draw_line(p+Vector2(-76,17),p+Vector2(76,17),DIM,1.4,true)
 for i in 4:ui.draw_circle(p+Vector2(-76+i*152./3.,17),3.4,DIM)
 ui.draw_circle(p+Vector2(-76+m.lift_y*152./12.,17),5.6,JADE)

