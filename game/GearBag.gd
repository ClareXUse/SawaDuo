extends RefCounted

# Inventory item IDs are separate from food indices, lift key 90, and wire weapon types.
const ITEMS=[100,101,102]
const EMPTY=-1
const REPLY_LIMIT=3.
var g
var bag
var items=ITEMS.duplicate()
var slots=ITEMS.duplicate()
var current=100
var first_scene=true
var follow_session=false
var pending=-1
var draft=[]
var expires=0.
var message=""
var message_end=0.
var marked=[]
var marked_at=-5.

func setup(game):
 g=game
 bag=g.bamboo
 var old=bag.data.get("equipment",null)
 restore(old,g.gear)
 follow_session=not (old is Dictionary) or not g.handoff.is_empty()
 if bag.path!="" and old!=record():save(slots,current)

func restore(old,kind):
 slots=ITEMS.duplicate()
 items=ITEMS.duplicate()
 current=ITEMS[clampi(kind,0,2)]
 if not (old is Dictionary):return
 # These three permanent starting items are granted once, including to existing saves.
 # Preserve a deliberate empty position even on a subsequent migration.
 var ordered=old.get("owned",[])
 if ordered is Array:
  items=[]
  for id in ordered:
   if id is int and ITEMS.has(id) and not items.has(id):items.append(id)
  for id in ITEMS:
   if not items.has(id):items.append(id)
 var a=old.get("slots",null)
 if a is Array:
  slots=[EMPTY,EMPTY,EMPTY]
  for i in mini(a.size(),3):
   if a[i] is int and items.has(a[i]) and not slots.has(a[i]):slots[i]=a[i]
 var held=old.get("held",current)
 if held is int and items.has(held):current=held
 if slots.count(EMPTY)==3:slots[0]=current
 if not slots.has(current):current=slots[next_index(-1,slots)]

func record():
 return {"version":1,"owned":items.duplicate(),"slots":slots.duplicate(),"held":current}

func feedback(s):
 message=s;message_end=g.clock+2.
 if not g.bag_open:g.say(s)

func save(layout,held,confirmed=false):
 if not valid(layout,held):return false
 var before=slots
 var last=current
 slots=layout.duplicate();current=held
 bag.data.equipment=record()
 if not bag.save():
  if not confirmed:
   slots=before;current=last;bag.data.equipment=record()
  feedback("保存失败，正在重试")
  return false
 marked=[]
 for j in 3:
  if before[j]!=slots[j] or (last!=current and slots[j]==current):marked.append(j)
 marked_at=g.clock
 message=""
 return true

func valid(layout,held):
 if layout.size()!=3 or not items.has(held) or not layout.has(held):return false
 for id in layout:
  if id!=EMPTY and (not items.has(id) or layout.count(id)>1):return false
 return true

func label(item):
 return g.WEAPONS[ITEMS.find(item)] if items.has(item) else "空位"

func stats(kind):
 var bonus=3*(g.level-1)
 return ["%d–%d"%[30+bonus,192+bonus] if kind==0 else str([30,46,65][kind]+bonus),["10.5 米","2.65 米","13 米"][kind],["0.36 秒","0.53 秒","0.77 秒"][kind]]

func next_index(start,layout):
 for offset in range(1,4):
  var index=posmod(start+offset,3)
  if layout[index]!=EMPTY:return index
 return -1

func can_change():
 if pending>=0 or not g.connected or g.joining or g.paused or g.life<=0 or g.backgrounded or g.app_paused:return false
 var mill=g.garden.wild.mill
 return not g.talk.active and not g.story.choosing and not mill.choosing and mill.routes.ride<0

func plan(item,target,take=false,remove=false):
 if not items.has(item):return []
 var layout=slots.duplicate()
 var held=current
 var src=slots.find(item)
 if remove:
  if src<0 or slots.count(EMPTY)==2:return []
  layout[src]=EMPTY
  if item==held:held=layout[next_index(src,layout)]
 elif take:
  if src<0 or item==held:return []
  held=item
 else:
  if target<0 or target>2 or target==src:return []
  var previous=slots[target]
  if src>=0:layout[src]=previous
  elif previous==held:held=item
  layout[target]=item
 if not valid(layout,held):return []
 return [layout,held]

func apply(change):
 if change.is_empty() or not can_change():return false
 if bag.path=="":
  feedback("背包读取失败，请重新进入")
  return false
 if change[1]==current:
  if not save(change[0],current):return false
  bag.sound(3)
 else:
  request(change[0],change[1])
 return true

func choose(index):
 if index<0 or index>2 or not can_change():return
 if slots[index]==EMPTY:
  feedback("%d 号位为空"%(index+1))
  return
 apply(plan(slots[index],index,true))

func cycle():
 var index=next_index(slots.find(current),slots)
 if index>=0:choose(index)

func request(layout,held):
 pending=held;draft=layout.duplicate();expires=g.clock+REPLY_LIMIT
 g.stop_weapon_input()
 g.send(["weapon",ITEMS.find(held)])

func clear_request():
 pending=EMPTY;draft=[]

func disconnected():
 # Resolve a possible in-flight swap against the next authoritative room snapshot.
 first_scene=true;follow_session=true

func advance():
 if pending>=0 and g.connected and g.clock>=expires:
  clear_request();feedback("切换未确认，请重试")
  first_scene=true;follow_session=true

func scene(kind):
 # A scene is the server's ordered echo. No speculative attacks with the new weapon.
 if kind<0 or kind>=ITEMS.size():return g.gear
 var id=ITEMS[kind]
 if pending>=0:
  if id==pending:
   var layout=draft
   clear_request()
   first_scene=false
   if save(layout,id,true):
    if g.bag_open:bag.sound(3)
    else:g.say(label(id))
   return kind
  if not first_scene:return ITEMS.find(current)
  clear_request()
 if first_scene:
  first_scene=false
  if not follow_session and id!=current:
   request(slots,current)
   return ITEMS.find(current)
 if id!=current:
  if slots.has(id):
   save(slots,id,true)
  else:
   request(slots,current)
   return ITEMS.find(current)
 return kind
