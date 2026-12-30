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
 ui.txt("高地门已打开" if m.key_state==2 else "开启山顶的高地门",start,y+h*.91,18,IVORY,w*.274)
func center(ui):
 return Vector2(ui.size.x*.5,ui.size.y*.5)
func status(ui,m):
 if not m.direction or not m.carriage(ui.g.body.position.z-m.position.z):return
 var p=center(ui)+Vector2(0,ui.size.y*.22)
 ui.stroke(p.x-116,p.y-28,232,64,INK)
 ui.script(("↑ " if m.direction>0 else "↓ ")+m.STATIONS[m.dest],p.x-100,p.y+2,22,IVORY,200)
 ui.draw_line(p+Vector2(-76,17),p+Vector2(76,17),DIM,1.4,true)
 for i in 2:ui.draw_circle(p+Vector2(-76+i*152.,17),3.4,DIM)
 ui.draw_circle(p+Vector2(-76+m.lift_y*152./m.TOP,17),5.6,JADE)

