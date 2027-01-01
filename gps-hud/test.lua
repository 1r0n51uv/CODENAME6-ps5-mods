-- Test di GPS HUD PS5 sul gioco finto. Lancia: tools/test.sh gps-hud
local kit=dofile(os.getenv("ROOT").."/tools/testkit.lua")
local fake,check,polys,dump=kit.fake,kit.check,kit.polys,kit.dump
-- percorso: 300 m nord, svolta a destra, 300 m est, svolta a sinistra, 1500 m nord; pendenza
local function build()
  local p={}
  local function z(x,y) return 10+0.05*y end
  for y=0,300,6 do p[#p+1]={x=0.0,y=y+0.0,z=z(0,y)} end
  for x=6,300,6 do p[#p+1]={x=x+0.0,y=300.0,z=z(x,300)} end
  for y=306,1800,6 do p[#p+1]={x=300.0,y=y+0.0,z=z(300,y)} end
  return p
end
local slots={} ; local badslot,calls=false,0
local me={x=0.0,y=0.0,z=10.5}; local car=fake.vehicle(5,me); local cam={x=0.0,y=-6.0,z=12.5}; local rot={x=-0.1,y=0.0,z=0.0}
local ground=true; local heading=0
fake.files["store.json"]='{"settings":{"DEBUG":true}}' fake.load(arg[1])
local N,I=fake.natives,fake.natives_by_id
N["PED::GET_VEHICLE_PED_IS_USING"]=function() return car end
N["ENTITY::GET_ENTITY_COORDS"]=function() return me end
N["ENTITY::GET_ENTITY_SPEED"]=function() return 15.0 end
N["CAM::IS_SCREEN_FADED_OUT"]=function() return false end
N["CAM::GET_GAMEPLAY_CAM_FOV"]=function() return 50.0 end
local faded=true N["CAM::IS_SCREEN_FADED_IN"]=function() return faded end
N["CAM::GET_GAMEPLAY_CAM_COORD"]=function() return cam end
N["CAM::GET_GAMEPLAY_CAM_ROT"]=function() return rot end
I[0x5A9D873E78161EBA]=function(s) if s<0 or s>7 then badslot=true end return slots[s] and #slots[s] or 0 end
I[0xD60E129B40A3CD50]=function(s,i,o) calls=calls+1 if s<0 or s>7 then badslot=true end
  local p=slots[s] and slots[s][i:i32(0)+1] if not p then return false end
  o:set_f32(0,p.x) o:set_f32(4,p.y) o:set_f32(8,p.z) return true end
local gid=fake.mod_vh.native_id("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD")
local gcalls=0
I[gid]=function(at,z,n) gcalls=gcalls+1 if not ground then return false end
  local g=10+0.05*at.y if g>at.z then return false end z:set_f32(0,g) n:set_f32(0,0.0) n:set_f32(4,-0.05) n:set_f32(8,1.0) return true end
-- l'avviso all'avvio non conta, tranne nelle sue prove
local function hello(s) return s:find("caricata",1,true) or s=="touchpad + croce: menu" end
local function text() for _,d in ipairs(fake.draws) do if (d.kind or d[1])=="text" and not hello(d.text or d[2]) then return d.text or d[2] end end end
fake.frame(3); check("senza percorso nessuna freccia",#polys()==0,text())
slots[0]=build(); fake.frame(60)
check("con segnaposto appaiono frecce",#polys()>=6,text())
check("suolo trovato per tutte",text():find("(%d+)/%1 a terra"),text())
dump("prima")
-- guida: il gioco toglie i punti superati; una freccia resta ferma nel mondo
local function drive(y) me={x=0.0,y=y,z=10.5+0.05*y}; cam={x=0.0,y=y-6,z=13+0.05*y}; while slots[0][1].y<y and slots[0][1].x==0 do table.remove(slots[0],1) end end
local before=calls; local lost=0
for y=1,200 do drive(y+0.0) fake.frame(4) if #polys()==0 then lost=lost+1 end end
check("guidando non sfarfalla",lost==0,lost); check("nessuna rilettura completa",calls-before<12000,calls-before)
drive(215.0) fake.frame(30) dump("svolta"); check("prima della svolta",#polys()>0,text())
do local o=fake.mod_vh.world_to_screen fake.mod_vh.world_to_screen=function() return 0.5,0.5 end fake.frame(2)
check("confronto telecamera nella riga di stato",text():find("telecamera 0%."),text()) fake.mod_vh.world_to_screen=o end
-- risposte sporche: "vero" ma senza scrivere niente
do local o,f=I[gid],N["CAM::IS_SCREEN_FADED_OUT"] I[gid]=function() return true end N["CAM::IS_SCREEN_FADED_OUT"]=function() return true end
fake.frame(4) check("risposte sporche: niente errori, frecce presenti",#polys()>0 and not text():find("ERRORE"),text())
faded=false fake.frame(2) check("schermo nero davvero: niente frecce",#polys()==0,text()) faded=true I[gid]=o N["CAM::IS_SCREEN_FADED_OUT"]=f end
-- ricalcolo
local np={} for y=216,900,5 do np[#np+1]={x=0.0,y=y+0.0,z=10+0.05*y} end slots[0]=np fake.frame(40)
check("dopo un ricalcolo segue quello nuovo",#polys()>=6,text())
-- invertito
local rv={} for i=#np,1,-1 do rv[#rv+1]=np[i] end slots[0]=rv fake.frame(40); check("percorso al contrario",#polys()>=6 and text():find("mancano 68"),text())
-- missione in slot 3
slots[0]=nil slots[3]=np fake.frame(40); check("percorso di missione in un altro slot",text():find("slot 3"),text())
ground=false slots[3]=build() me={x=0.0,y=0.0,z=10.5} cam={x=0.0,y=-6.0,z=13.0} gcalls=0 fake.frame(120)
check("senza suolo disegna lo stesso, senza insistere",#polys()>=6 and gcalls<400,gcalls)
ground=true; me={x=90.0,y=0.0,z=10.5} fake.frame(30) check("lontano dal percorso: niente",#polys()==0,text())
me={x=0.0,y=0.0,z=10.5} fake.press("F8") fake.frame(2) check("F7 spegne",#polys()==0,text()); fake.press("F8") fake.frame(5) check("F7 riaccende",#polys()>0)
-- lungo: tempo
local L={} for i=0,8000 do L[#L+1]={x=300*math.sin(i/90),y=i*5.0,z=10.0} end slots[3]=L me={x=0.0,y=0.0,z=10.0} fake.frame(60)
local t=os.clock() fake.frame(300) check("8000 punti: tempo per fotogramma",(os.clock()-t)/300<0.002,string.format("%.2f ms",(os.clock()-t)/300*1000))
N["CAM::GET_GAMEPLAY_CAM_FOV"]=function() error("prova") end fake.frame(3) check("un errore si vede a schermo",text():find("ERRORE"),text())
fake.load(arg[1]) N["CAM::GET_GAMEPLAY_CAM_FOV"]=function() return 50.0 end
check("slot sempre tra 0 e 7",not badslot)

-- ===== parti nuove (0.2 e 0.3)
local function fresh(dir) fake.reset() fake.files["store.json"]=FILE or '{"settings":{"DEBUG":true}}' fake.load(dir or arg[1]) N,I=fake.natives,fake.natives_by_id
  me={x=0.0,y=0.0,z=10.5} cam={x=0.0,y=-6.0,z=12.5} slots={[0]=build()} ground=true
  car=fake.vehicle(5,me)
  N["PED::GET_VEHICLE_PED_IS_USING"]=function() return car end N["ENTITY::GET_ENTITY_COORDS"]=function() return me end
  N["ENTITY::GET_ENTITY_SPEED"]=function() return 15.0 end N["CAM::IS_SCREEN_FADED_OUT"]=function() return false end
  N["CAM::GET_GAMEPLAY_CAM_FOV"]=function() return 50.0 end N["CAM::GET_GAMEPLAY_CAM_COORD"]=function() return cam end
  N["CAM::GET_GAMEPLAY_CAM_ROT"]=function() return rot end
  I[0x5A9D873E78161EBA]=function(s) return slots[s] and #slots[s] or 0 end
  I[0xD60E129B40A3CD50]=function(s,i,o) local p=slots[s] and slots[s][i:i32(0)+1] if not p then return false end o:set_f32(0,p.x) o:set_f32(4,p.y) o:set_f32(8,p.z) return true end
  I[gid]=function(at,z,n) local g=10+0.05*at.y if g>at.z then return false end z:set_f32(0,g) n:set_f32(0,0.0) n:set_f32(4,-0.05) n:set_f32(8,1.0) return true end
end
fresh() local rays,ign=0,nil
fake.ray=function(a,b,o) rays=rays+1 ign=o.ignore if b.y>40 then return {pos=b,normal={x=0,y=0,z=1}} end end
fake.frame(60) check("frecce dietro un palazzo nascoste",text():find("[1-9] coperte") and #polys()>=2 and #polys()<=6,text())
rays=0 fake.frame(60) check("raggi per fotogramma entro RAYS",rays<=240 and rays>0,rays/60) 
fake.ray=nil fake.frame(60) check("tornano quando la via e' libera",text():find(" 0 coperte"),text())
fake.ray=function() return nil,"rotto" end fake.frame(60) check("raggi rotti: le frecce restano",#polys()>=6 and text():find("raggi non disponibili"),text())
-- pausa
fresh() fake.frame(40) I[0x720E1FEEB8C2F549]=function() return true end fake.frame(3) check("in pausa niente frecce",#polys()==0 and text()==nil)
me={x=0.0,y=0.5,z=10.5} fake.frame(3) check("pausa bugiarda mentre guidi: le frecce restano",#polys()>=6,text())
-- riga di stato

-- colore dal gioco
fresh() N["HUD::_GET_COLOR_FROM_NAME"]=function(h,a,b,c,d) a:set_i32(0,18) b:set_i32(0,200) c:set_i32(0,90) end
local viaid=pcall(function() fake.frame(40) end) check("colore (risposta del gioco o riserva)",viaid and text():find("#%x%x%x%x%x%x"),text():match("#%x+"))
-- ===== 0.4: modalita'
local function bounds(d) local p=d.points or d[2] local a,b,c,e=9,-9,9,-9 for i=1,#p,2 do a=math.min(a,p[i]) b=math.max(b,p[i]) c=math.min(c,p[i+1]) e=math.max(e,p[i+1]) end return a,b,c,e end
fresh() fake.frame(60) dump("frecce")
local right=true for _,d in ipairs(polys()) do if bounds(d)<0.5 then right=false end end
check("frecce: tutte a destra del centro",right and #polys()>=6,text())
for y=1,262 do drive(y+0.0) fake.frame(1) end fake.frame(40)
fake.press("F8") fake.frame(2) check("tasto: spegne",#polys()==0 and text():find("spento"))
fake.press("F8") fake.frame(60) dump("frecce-svolta") check("tasto: riaccende",text():find("frecce") and #polys()>0,text())
fresh() local ig fake.ray=function(a,b,o) ig=o.ignore end cam={x=0.0,y=0.2,z=11.5} fake.frame(20) check("dall'interno la tua auto non copre",ig==car)
cam={x=0.0,y=-6.0,z=12.5} fake.frame(20) check("da fuori la tua auto copre",ig~=car)
-- ===== 0.5: menu
local function texts(all) local o={} for _,d in ipairs(fake.draws) do if (d.kind or d[1])=="text" and (all or not hello(d.text or d[2])) then o[#o+1]=d.text or d[2] end end return table.concat(o,"|") end
local function tap(k,n) for _=1,n or 1 do fake.pad_state={[k]=true} fake.frame(2) fake.pad_state={} fake.frame(2) end end
FILE="{}" fresh() fake.pad_state={} fake.frame(60) check("di base la riga di stato e' spenta",texts()=="" and #polys()>=6)
fake.pad_state={a=true} fake.press("F7") fake.frame(3) check("F7 apre il menu",texts():find("Modo|<  frecce  >",1,true),texts())
check("la croce ancora premuta non cambia niente",texts():find("<  frecce  >",1,true))
check("il gioco non riceve le freccette",fake.pad_blocked and fake.pad_blocked.up and fake.pad_blocked.a and not fake.pad_blocked.rt)
fake.pad_state={} fake.frame(2)
local function leftmost() local m=9 for _,d in ipairs(polys()) do m=math.min(m,(bounds(d))) end return m end
local x0=leftmost() tap("down") tap("right",4) fake.frame(3) check("distanza dal centro: cambia subito",texts():find("<  7.0 m  >",1,true) and leftmost()>x0,texts():match("<[^|]*>"))
fake.pad_state={left=true} local none=0 for _=1,300 do fake.frame(1) if #polys()<4 then none=none+1 end end fake.pad_state={} fake.frame(2)
check("tenendo premuto scorre, si ferma al limite e le frecce restano",texts():find("<  -12.0 m  >",1,true) and none<=6,none)
tap("b") check("cerchio chiude",texts()=="") check("chiuso: i tasti tornano al gioco",not (fake.pad_blocked and fake.pad_blocked.up))
local saved=fake.files["store.json"] check("salvato solo cio' che cambia",saved:find("SIDE") and not saved:find("HEIGHT"),saved)
FILE=saved fresh() fake.pad_state={} fake.frame(60) check("alla partita dopo riparte da li'",leftmost()<0.5,leftmost())
fake.press("F7") fake.frame(2) tap("up",2) tap("a") tap("up") check("ripristina",true) tap("b")
check("dopo il ripristino non resta niente",not fake.files["store.json"]:find("SIDE"),fake.files["store.json"])
fake.press("F7") fake.frame(2) fake.press("F7") fake.frame(2) check("F7 chiude anche",texts()=="")
fake.press("F7") fake.frame(2) fake.frame(2200) check("senza toccare niente si chiude da solo",texts()=="")
-- ogni riga di ogni modo, avanti e indietro, senza errori
for m=1,2 do fake.press("F7") fake.frame(2) for _=1,15 do tap("right") tap("left",2) tap("down") end if texts()~="" then tap("b") end fake.press("F8") fake.frame(2) end
check("tutte le righe si cambiano senza errori",not texts():find("ERRORE"),texts())
FILE='{"settings":{"SIDE":"rotto","SIZE":999,"START":"boh","HIDE_BEHIND":3,"DEBUG":true}}' fresh() fake.frame(60) check("salvataggio rovinato: parte lo stesso",#polys()>=4 and text():find("frecce"),text())
fake.pad_state=nil fake.press("F7") fake.frame(2) check("senza controller non resta bloccato",not texts():find("Modo"))
-- ===== 0.7: avviso all'avvio e logo
local function images() local n=0 for _,d in ipairs(fake.draws) do if d.kind=="image" then n=n+1 end end return n end
FILE="{}" fresh() N["CAM::IS_SCREEN_FADED_OUT"]=function() return true end N["CAM::IS_SCREEN_FADED_IN"]=function() return false end
fake.frame(600) check("avviso: non durante il caricamento",texts(true)=="",texts(true))
N["CAM::IS_SCREEN_FADED_OUT"]=function() return false end fake.frame(60)
check("avviso: quando la partita si vede, con il logo",texts(true):find("GPS HUD PS5 0.7.0 caricata",1,true) and images()==1,texts(true)) dump("avviso")
fake.frame(600) check("avviso: poi sparisce e non torna",texts(true)=="" and images()==0,texts(true))
-- ===== 0.6: orientamento e dimensione
local function look(set) FILE='{"settings":{'..set..'}}' fresh() fake.pad_state={} fake.frame(60)
  local a,b,c,e=9,-9,9,-9 for i=1,2 do local p,q,r,s=bounds(polys()[i]) a=math.min(a,p) b=math.max(b,q) c=math.min(c,r) e=math.max(e,s) end
  local p=polys()[1].points or polys()[1][2] return {w=b-a,h=e-c,tipx=(p[1]-a)/(b-a),tipy=(p[2]-c)/(e-c),n=#polys()} end
local base=look('"SIDE":5')
check("ferma: punta in alto e al centro",base.tipy<0.1 and math.abs(base.tipx-0.5)<0.1,base.tipy)
local v=look('"ROTATE":90') check("Ruota 90: punta a destra",v.tipx>0.9 and math.abs(v.tipy-0.5)<0.15,v.tipx)
v=look('"ROTATE":-90') check("Ruota -90: punta a sinistra",v.tipx<0.1,v.tipx)
v=look('"ROTATE":180') check("Ruota 180: punta in basso",v.tipy>0.9,v.tipy)
v=look('"YAW":60') check("Gira verso la strada: si stringe, stessa altezza",v.w<base.w*0.8 and math.abs(v.h/base.h-1)<0.25,v.w/base.w)
base=look('"HEIGHT":0.4') v=look('"HEIGHT":0.4,"PITCH":90') check("Inclina 90: sdraiata, punta ancora avanti",v.h<base.h*0.6 and math.abs(v.w/base.w-1)<0.25 and v.tipy<0.1,v.h/base.h)
base=look('"SIDE":5') v=look('"SIZE":3.6') check("Dimensione doppia: il doppio sullo schermo",math.abs(v.w/base.w-2)<0.2,v.w/base.w)
v=look('"START":"linea","LINE_WIDTH":2') check("salvataggio con la linea: parte con le frecce",v.n==base.n,v.n)
FILE='{"settings":{"ROTATE":45,"YAW":45,"SIZE":2.6}}' fresh() fake.pad_state={} fake.frame(60) dump("ruotate")
FILE='{"settings":{"PITCH":90,"SIDE":0,"HEIGHT":0.4}}' fresh() fake.pad_state={} fake.frame(60) dump("sdraiate")
FILE="{}" fresh() fake.pad_state={} fake.frame(60) fake.press("F7") fake.frame(5) dump("menu")
kit.done()
