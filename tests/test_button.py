"""Plays fights with the real addon and the client's own cast sequence code in a small simulated game.
Usage: python -I tests/test_button.py PaladinButton <Blizzard UI source>/Interface/AddOns"""
import sys,re,pathlib,xml.etree.ElementTree as ET
import lupa.lua51 as lupa
addon,src=map(pathlib.Path,sys.argv[1:3])
code=(addon/"PaladinButton.lua").read_text(encoding="utf-8")
sequences=(src/"Blizzard_ChatFrameBase/Shared/CastSequenceManager.lua").read_text(encoding="utf-8-sig")
env=(src/"Blizzard_RestrictedAddOnEnvironment/RestrictedEnvironment.lua").read_text(encoding="utf-8-sig")
allowed=set(re.findall(r"^\t(\w+) = ",env,re.M))|set(re.findall(r'"(\w+)"',env[env.index("DIRECT_MACRO"):env.index("-- Copy the direct")]))|{"ipairs","pairs","type","owner","control"}
def run(cls="PALADIN",judgeGcd=False,unknown="",options=""):
    L=lupa.LuaRuntime(unpack_returned_tuples=True); g=L.globals()
    g.ALLOWED=L.table_from({n:True for n in allowed}); g.CLASS=cls; g.JGCD=judgeGcd; g.UNKNOWN=unknown
    L.execute(r'''
math.huge=1/0; strsub,strlen,strlower,strfind,strmatch,gsub,tinsert=string.sub,string.len,string.lower,string.find,string.match,string.gsub,table.insert
function strtrim(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
function strsplit(sep,s) local r={} for p in (s..sep):gmatch("(.-)%"..sep) do r[#r+1]=p end return unpack(r) end
now,combat,shift,enemy=0,false,false,true; log,said,frames,_={}, {}, {}, {}
SECRET=setmetatable({},{__lt=function() error("compared hidden") end,__concat=function() error("joined hidden") end})
local W={}; W.__index=function(t,k) return W[k] or (type(k)=="string" and k:match("^%u") and function() end or nil) end
local LOCKED={SetAttribute=1,SetPoint=1,ClearAllPoints=1,EnableMouse=1,StartMoving=1,StopMovingOrSizing=1,Hide=1,Show=1,SetShown=1,SetSize=1}
local lock
function CreateFrame(kind,name,parent,template) local f=setmetatable({kind=kind,s={},hooks={},at={},ev={},shown=true,parent=parent,secure=template=="SecureActionButtonTemplate"},W); frames[#frames+1]=f; if name then _G[name]=f end return f end
UIParent=CreateFrame("Frame"); UISpecialFrames={}; SlashCmdList={}; DEFAULT_CHAT_FRAME={AddMessage=function(_,m) said[#said+1]=m end}
function lock(f,what) if f.secure and combat and not restricted then error("BLOCKED in combat: "..what,3) end end
function W:SetScript(k,f) self.s[k]=f end function W:HookScript(k,f) self.hooks[k]=self.hooks[k] or {}; table.insert(self.hooks[k],f) end
function run(f,k,...) if f.s[k] then f.s[k](f,...) end for _,h in ipairs(f.hooks[k] or {}) do h(f,...) end end
function W:RegisterEvent(e) self.ev[e]=true end function W:RegisterUnitEvent(e) self.ev[e]=true end function W:UnregisterEvent(e) self.ev[e]=nil end
function fire(e,...) for i=1,#frames do local f=frames[i]; if f.ev[e] then run(f,"OnEvent",e,...) end end end
function W:SetAttribute(k,v) lock(self,"SetAttribute"); self.at[k]=v; run(self,"OnAttributeChanged",k,v) end function W:GetAttribute(k) return self.at[k] end
function W:SetPoint(...) lock(self,"SetPoint"); self.p={...} end function W:ClearAllPoints() lock(self,"ClearAllPoints") end function W:GetPoint() return "CENTER",UIParent,"CENTER",11,22 end
function W:EnableMouse(v) lock(self,"EnableMouse"); self.mouse=v end function W:EnableKeyboard(v) self.keys=v end function W:StartMoving() lock(self,"StartMoving"); self.moving=true end
function W:SetShown(v) lock(self,"SetShown"); if v~=self.shown then self.shown=v; run(self,v and "OnShow" or "OnHide") end end function W:Show() self:SetShown(true) end function W:Hide() self:SetShown(false) end
function W:IsShown() return self.shown end function W:IsVisible() return self.shown end function W:SetText(t) self.t=t end function W:SetTexture(t) assert(t,"no texture"); self.tex=t end
function W:SetAlpha(a) assert(a~=nil); self.a=a end function W:CreateTexture() return CreateFrame("Texture",nil,self) end function W:CreateFontString() return CreateFrame("FontString",nil,self) end
function W:IsOwned() return false end
GameTooltip=CreateFrame("GameTooltip")
function InCombatLockdown() return combat end function UnitClass() return "x",CLASS end function IsShiftKeyDown() return shift end function IsControlKeyDown() return false end function IsAltKeyDown() return false end
function UnitIsDeadOrGhost() return false end function GetTime() return now end function UnitExists() return enemy end function issecretvalue(v) return rawequal(v,SECRET) end
-- the player's bars and keys, as they are
overridden={}; function ClearOverrideBindings() assert(not combat,"override in combat"); overridden={} end function SetOverrideBindingClick(o,p,k,f,b) assert(not combat and p==true,"override in combat"); overridden[k]={f,b}; fire("UPDATE_BINDINGS") end
slots={[63]={"spell",20271},[64]={"spell",20928},[65]={"spell",20924},[33]={"spell",35395},[2]={"spell",20293},[3]={"spell",20357},[4]={"spell",20349},[5]={"spell",20308},[6]={"macro",3}}
function GetActionInfo(i) if slots[i] then return slots[i][1],slots[i][2] end end
bindings={Q="MULTIACTIONBAR1BUTTON3",["2"]="ACTIONBUTTON2",["3"]="ACTIONBUTTON3",["4"]="ACTIONBUTTON4",["5"]="ACTIONBUTTON5",E="CLICK PaladinButtonMain:LeftButton",
 ["CTRL-E"]="MULTIACTIONBAR3BUTTON9",["ALT-SHIFT-Q"]="CLICK PaladinButtonConsecrate:LeftButton",["ALT-SHIFT-E"]="CLICK PaladinButtonRole:LeftButton"}
function key(k) local o=overridden[k]; if o then return click(_G[o[1]],o[2]) end local f,b=(bindings[k] or ""):match("^CLICK (%w+):(%w+)"); assert(f,"no such key "..k); click(_G[f],b) end
function CreateColor(...) return {...} end PALADINBUTTON_TEST=true; LE_GAME_ERR_SPELL_COOLDOWN,LE_GAME_ERR_ABILITY_COOLDOWN=51,52; BLACK_LISTED_MESSAGE_TYPES={}; UIErrorsFrame={SetMessageTypeEnabled=function(_,k,on) BLACK_LISTED_MESSAGE_TYPES[k]=not on end}; muted={}; function MuteSoundFile(i) assert(type(i)=="number"); muted[i]=true end function UnmuteSoundFile(i) muted[i]=nil end; auraReadable=true
C_UnitAuras={GetAuraDataBySpellName=function(u,n) assert(u=="player"); if combat then error("restricted") end if sealUp==n:lower() and now<sealEnd then return {expirationTime=sealEnd,duration=30} end end}
function W:SetWidth(w) self.width=w end function W:SetDesaturated(v) assert(type(v)=="boolean"); self.gray=v end function W:SetColorTexture(r,g,b,a) self.c={r,g,b} end function W:SetScale(v) lock(self,"SetScale"); self.scale=v end
function W:SetCooldownFromDurationObject(d) self.left=d end function W:Clear() self.left=nil end function W:GetFrameLevel() return 3 end function W:IsMouseOver() return self.over or false end
C_Timer={After=function(_,f) f() end}
Enum={LuaCurveType={Step=1},PowerType={Mana=0},GameMode={Plunderstorm=9}}; mana,health=.9,.9
local C={}; C.__index=C; function C:SetType() end function C:AddPoint(x,y) self[#self+1]={x,y} end
C_CurveUtil={CreateCurve=function() return setmetatable({},C) end}
local function at(c,x) local r; for _,p in ipairs(c) do if x>=p[1] then r=p[2] end end return r end
function UnitPowerPercent(u,kind,raw,c) assert(u=="player" and kind==0); return at(c,mana) end function UnitHealthPercent(u,pred,c) return at(c,health) end
-- spells: id, cooldown. Judgement needs a seal and uses it up.
SPELLS={["holy strike"]={10333,6},["holy shield"]={20928,10},["consecration"]={20924,8},["judgement"]={20271,8},
 ["seal of righteousness"]={20293,0},["seal of wisdom"]={20357,0},["seal of light"]={20349,0},["seal of the crusader"]={20308,0},["crusader strike"]={35395,6}}
local RANK={[10333]="Rank 8",[20293]="Rank 8",[20357]="Rank 5"}
SPELLS[UNKNOWN]=nil
local function find(n) local base,r=n:lower():match("^(.-)%((.-)%)$"); local s=SPELLS[base or n:lower()]; if not s then return end
 -- like the client: a plain name of a ranked spell can give another rank's id
 if not base then return (RANK[s[1]] and s[1]-1 or s[1]),s,s[1] end return s[1],s,s[1] end
C_Spell={GetSpellInfo=function(n) local _,s=find(n); return s and {spellID=s[1]} end,GetSpellSubtext=function(id) return RANK[id] or "" end,
 GetSpellIDForSpellIdentifier=function(n) return (find(n)) end,GetSpellName=function(id) for n,s in pairs(SPELLS) do if s[1]==id then return (n:gsub('(%a)(%a*)',function(a,b) return a:upper()..b end):gsub(' Of ',' of '):gsub(' The ',' the ')) end end end,
 GetSpellCooldownDuration=function(n,noGcd) local e=cd[n:lower()]; if not noGcd then e=math.max(e,gcd) end if e>now then return e-now end end,GetSpellCooldown=function(n) local k=n:lower(); local g=(k=="judgement" and not JGCD) and 0 or gcd; local e=math.max(cd[k],g); return {isActive=e>now,isOnGCD=(IN_EVENT and e>now and g>=cd[k]) or not IN_EVENT and e>now,startTime=combat and SECRET or e-10,duration=combat and SECRET or 10} end,IsSpellInRange=function() return enemy end,
 IsSpellUsable=function(n) return not(n=="Judgement" and not(sealUp and now<sealEnd)) and SPELLS[n:lower()]~=nil end,GetSpellTexture=function(n) return "tex:"..n end}
C_SpellBook={FindSpellOverrideByID=function(i) return i end,FindBaseSpellByID=function(i) return i end}
C_Item={GetItemInfo=function() end,GetItemSpell=function() end,IsEquippableItem=function() end}; function SecureCmdItemParse(a) return a end
C_GameRules={GetActiveGameMode=function() return 0 end}
function SecureCmdOptionParse(m) return (m:gsub("^%[.-%]%s*","")) end
cd,gcd,sealUp,sealEnd,cast=setmetatable({},{__index=function() return 0 end}),0,nil,0,0
function CastSpellByName(n) tried=n:lower():gsub('%(.*','')
 local _,s=find(n); if not s then return end n=n:lower():gsub("%(.*",""); cast=cast+1; local id="c"..cast
 if n=="holy strike" and not enemy then return end
 local offGcd=n=="judgement" and not JGCD
 if now<cd[n] or (now<gcd and not offGcd) or (n=="judgement" and (not enemy or not sealUp or now>=sealEnd)) then return end
 fire("UNIT_SPELLCAST_SENT","player","t",id,s[1])
 cd[n]=now+s[2]; if not offGcd then gcd=now+1.5 end IN_EVENT=true; fire("SPELL_UPDATE_COOLDOWN"); IN_EVENT=false
 if n:find("^seal") then sealUp,sealEnd=n,now+30 elseif n=="judgement" then judged=sealUp; log[#log+1]={now,"judged "..sealUp}; sealUp=nil end
 log[#log+1]={now,n}; fire("UNIT_SPELLCAST_SUCCEEDED","player",id,s[1])
end
function GetBindingAction(k) return bindings[k] or "" end function GetBindingKey(c) for k,v in pairs(bindings) do if v==c then return k end end end
function SetBinding(k,c) assert(not combat,"binding in combat") if c==nil or bindings[k]==nil then bindings[k]=c end return true end function SaveBindings() saves=(saves or 0)+1 end function GetCurrentBindingSet() return 1 end
function GetBindingText(k) return k end function GetBindingName(c) return _G["BINDING_NAME_"..c] or c end
-- restricted code: only the names the client has there
local guard=setmetatable({},{__index=function(_,k) if k=="owner" then return OWNER end assert(ALLOWED[k],"not available in restricted code: "..tostring(k)); return _G[k] end,__newindex=function(_,k) error("global set: "..k) end})
function SecureHandlerWrapScript(f,script,header,body) assert(not combat and script=="OnClick" and not body:find("[{}]") and not body:find("function"))
 local fn=assert(loadstring("return function(self,button,down) "..body.."\nend"))(); setfenv(fn,guard); f.wrap=function(b,d) OWNER=header; restricted=true; local ok,r=pcall(fn,f,b,d); restricted=false; if not ok then error(r,0) end return r end end
local press; function click(f,b,up) if f~=PaladinButtonMain or f.at.setup then return press(f,b,up) end
 local want=PALADINBUTTON_TEST.next(); local n=#log; press(f,b,up); if #log>n then local got=log[n+1][2]; if got:find("^judged") then got="judgement" elseif got:find("^seal") then got="seal" end shown=(shown or 0)+1; if want and want:lower()==got then right=(right or 0)+1 end end end
function GetNetStats() return 1,2,3,40 end function W:RegisterForClicks(...) self.clicks=table.concat({...}," ") end function press(f,b,up) if up and not (f.clicks or ""):find("AnyUp") then return end if f.hooks.OnClick then for _,h in ipairs(f.hooks.OnClick) do h(f,b or "LeftButton",not up) end end if f.wrap(b or "LeftButton",not up)==false then return end; assert(f.at.useOnKeyDown==not up,"the game would ignore this"); local m=f.at.macrotext; assert(#m<=255,"macro too long "..#m)
 for line in (m.."\n"):gmatch("(.-)\n") do local c,rest=line:match("^/(%a+)%s*(.*)$"); if c=="cast" then CastSpellByName(SecureCmdOptionParse(rest)) elseif c=="castsequence" then seqs.CASTSEQUENCE(rest) end end end
function wait(s) now=now+s; for _,f in ipairs(frames) do if f.s.OnUpdate then f.s.OnUpdate(f,s) end end end
function spam(sec,f,b) local stop=now+sec; while now<stop do click(f or PaladinButtonMain,b); wait(.07); click(f or PaladinButtonMain,b,true); wait(.12) end end
function begin() log={}; fire("PLAYER_REGEN_DISABLED"); combat=true end function finish() combat=false; fire("PLAYER_REGEN_ENABLED") end
function count(n) local c=0 for _,e in ipairs(log) do if e[2]==n then c=c+1 end end return c end
function gap(n) local last,g=nil,0 for _,e in ipairs(log) do if e[2]==n then if last then g=math.max(g,e[1]-last) end last=e[1] end end return g end
function show() local r={} for _,e in ipairs(log) do r[#r+1]=("%.1f %s"):format(e[1],e[2]) end return table.concat(r,", ") end
checks=0; function ok(c,m) if not c then error(m.."\n"..show().."\n"..table.concat(said,"|"),2) end checks=checks+1 end
seqs={}
''')
    L.eval("function(s) assert(loadstring(s,'@CastSequenceManager'))('x',{SecureCmdList=seqs}) end")(sequences)
    if options: L.execute("PaladinButtonOptions="+options)
    L.eval("function(s) assert(loadstring(s,'@PaladinButton.lua'))('PaladinButton') end")(code)
    return L
for judgeGcd in (False,True):
    L=run(judgeGcd=judgeGcd)
    print(L.execute(r'''
fire("ADDON_LOADED","PaladinButton"); fire("PLAYER_ENTERING_WORLD"); local M,S=PaladinButtonMain,PaladinButtonSeal
-- Righteousness for two minutes
begin(); spam(120)
ok(count("holy strike")>=(JGCD and 14 or 19),"holy strikes "..count("holy strike")); ok(count("holy shield")>=(JGCD and 7 or 9),"holy shield "..count("holy shield")); ok(count("judged seal of righteousness")>=11,"judgements "..count("judgement"))
ok(count("consecration")==0 and gap("holy strike")<(JGCD and 9.5 or 7.5),"no consecration, no holes "..gap("holy strike")); local first="steady: "..count("holy strike").." Holy Strike, "..count("holy shield").." Holy Shield, "..count("judgement").." Judgement in 120 s"
ok(overridden.Q[2]=="Judge" and overridden["2"][2]=="R" and overridden["3"][2]=="W" and overridden["4"][2]=="L" and overridden["5"][2]=="C" and not overridden.E,"seal keys found")
-- Consecration on and off; it stays on after the fight
local K,seals="ALT-SHIFT-Q",{["2"]="seal of righteousness",["3"]="seal of wisdom",["4"]="seal of light",["5"]="seal of the crusader"}
key(K); ok(M.at.consecrate and PaladinButtonOptions.consecrate,"on"); log={}; spam(24); ok(count("consecration")>=2 and count("holy strike")>=3 and count("judgement")>=2,"consecration"); finish(); ok(M.at.consecrate,"still on"); begin(); key(K); ok(not M.at.consecrate,"off"); spam(20); ok(count("consecration")==0,"stays off")
local function press(k) for _=1,12 do key(k); wait(.15) end end -- the way one really presses it
-- every other seal: cast by its own key, kept up, never judged by the attack key
for _,k in ipairs{"3","4","5"} do spam(7); log={}; press(k); ok(sealUp==seals[k] and count(seals[k])>=1,"cast by its key "..k); local bare=0; log={}; for _=1,500 do key("E"); wait(.15); if sealUp~=seals[k] or now>=sealEnd then bare=bare+1 end end; ok(bare==0 and count("judgement")==0 and count("holy strike")>=9 and count("holy shield")>=5,"stays up, bare "..bare) end
-- one quick tap while the global cooldown runs: the attack key finishes the job
for _,k in ipairs{"3","2","4","2","5","2"} do for _=1,5 do spam(6.1); key("E"); key(k); local at=now; log={}; spam(2.2); ok(sealUp==seals[k] or count("judged "..seals[k])==1,"one tap "..k) end end
-- back to Righteousness: the old seal isn't judged and the new one isn't cast twice
key("3"); spam(15); wait(2); log={}; key("2"); wait(.1); ok(sealUp==seals["2"],"at once"); spam(4); ok(count("judged seal of wisdom")==0 and count(seals["2"])<=1+count("judged "..seals["2"]),"no seal wasted")
-- judging another seal with your own key: the attack key puts it up again
key("5"); spam(3); wait(12); log={}; key("Q"); ok(count("judged seal of the crusader")==1 and M.at.mode=="C","judged by hand"); spam(4); ok(sealUp==seals["5"],"and up again"); key("2"); spam(12); log={}; wait(12); key("Q"); spam(7); ok(count("judged "..seals["2"])==1 and sealUp==seals["2"],"Righteousness by hand")
-- a seal that ran out comes back with its key
spam(5); wait(2); sealUp=nil; key("2"); ok(sealUp==seals["2"],"renewed")
-- your own Holy Strike button in between doesn't confuse it
key("3"); spam(2); for _=1,300 do key("E"); if _%7==0 then CastSpellByName("Holy Strike(Rank 8)") end wait(.15) end; ok(sealUp==seals["3"],"own button")
for i=1,1100 do key(i%2==0 and "2" or "3"); key("E"); wait(.02) end; spam(3); ok(sealUp==seals["2"] or count("judged "..seals["2"])>=1,"after many switches")
-- Holy Shield off
key("2"); spam(12); key("ALT-SHIFT-E"); ok(M.at.offtank and PaladinButtonOptions.offtank and PALADINBUTTON_TEST.role.t=="OT","off-tank"); log={}; spam(60); ok(count("holy shield")==0 and count("holy strike")>=(JGCD and 7 or 9) and count("judgement")>=5,"off-tank rotation"); key(K); log={}; spam(20); ok(count("holy shield")==0 and count("consecration")>=2,"with consecration"); key(K)
key("3"); spam(2); log={}; spam(40); ok(count("holy shield")==0 and count("holy strike")>=6 and sealUp==seals["3"],"off-tank with wisdom"); key("2"); key("ALT-SHIFT-E"); log={}; spam(20); ok(not M.at.offtank and not PaladinButtonOptions.offtank and count("holy shield")>=1 and PALADINBUTTON_TEST.role.t=="","main tank again")
finish(); wait(60); begin(); spam(14); ok(log[1][2]==seals["2"] and count("judgement")>=1,"next fight starts with the seal")
-- outside combat a click on the bar counts too, and moved spells are found again
finish(); wait(3); CastSpellByName("Seal of Light"); ok(M.at.mode=="L","clicked on the bar"); slots[7]=slots[3]; slots[3]=nil; bindings["7"]="ACTIONBUTTON7"; begin(); fire("ACTIONBAR_SLOT_CHANGED"); finish(); ok(overridden["7"][2]=="W" and not overridden["3"],"moved on the bar")
ok(right/shown>.8,"frame right "..right/shown); return first..(', white frame right %.0f%%'):format(100*right/shown)
'''))
L=run()
print(L.execute(r'''
fire("ADDON_LOADED","PaladinButton"); fire("PLAYER_ENTERING_WORLD"); local M,S=PaladinButtonMain,PaladinButtonSeal
ok(M.at["seal-R"]:find("Seal of Righteousness%(Rank 8%), Holy Strike%(Rank 8%), Judgement$") and M.at["seal-L"]:find("Seal of Light, Holy Strike%(Rank 8%)"),"ranks "..M.at["seal-R"])
-- hints follow mana and health
local V=PALADINBUTTON_TEST; local big,left,right=V.current,V.mana.icon,V.health.icon
local function look(m,h) mana,health=m,h; fire("UNIT_POWER_UPDATE"); return left.a,right.a end
local a,b=look(.9,.9); ok(a==0 and b==0 and big.tex:find("Righteousness"),"no hints"); a,b=look(.2,.4); ok(a==1 and b==1 and left.tex:find("Wisdom") and right.tex:find("Light"),"low")
combat=true; click(S,"W"); a,b=look(.3,.9); ok(big.tex:find("Wisdom") and a==0 and b==0,"in wisdom"); a=look(.5,.9); ok(a==1 and left.tex:find("Righteousness"),"enough mana"); combat=false; click(S,"R"); sealUp=nil; gcd=0; log={}; fire("UNIT_AURA","player")
-- the seal, its time and the cooldowns are shown as they really are
local function near(a,b) return math.abs(a-b)<.05 end; local gold=.86
wait(1); ok(V.seal()==false and V.glow.a==0 and not V.current.gray and near(V.edge.c[1],.28),"nothing up outside a fight"); begin(); wait(.1); ok(V.current.gray and near(V.edge.c[1],.60) and V.glow.a>0,"missing in a fight")
click(M); wait(.1); ok(V.seal().name=="Seal of Righteousness" and near(V.edge.c[1],gold) and not V.current.gray and V.fill.width>43 and V.glow.a==.45,"seal shown"); wait(15); ok(V.fill.width>20 and V.fill.width<24,"half the time "..V.fill.width)
for _=1,3000 do click(M); wait(.05); local s=V.seal(); ok((s and s.name:lower() or nil)==(sealUp and now<sealEnd and sealUp or nil),"seal display is right") end
CastSpellByName("Holy Shield"); wait(12); CastSpellByName("Holy Shield"); ok(V.cells["Holy Shield"].cooldown.left==10,"cooldown shown"); wait(.05); ok(V.cells["Holy Shield"].flash.a>.5,"lights up"); wait(1); ok(V.cells["Holy Shield"].flash.a==0,"and fades")
sealUp="seal of wisdom"; sealEnd=now+100; fire("UNIT_SPELLCAST_SUCCEEDED","player","x",SECRET); wait(.1); ok(V.seal()==nil and not V.current.gray and not V.track.shown,"hidden cast: neutral"); finish(); ok(V.seal().name=="Seal of Wisdom","read from the buff after the fight"); sealUp=nil; wait(2); CastSpellByName('Seal of Light'); ok(V.sweep.left and near(V.sweep.left,1.5),'global cooldown swept'); wait(2); CastSpellByName('Judgement'); sealUp=nil; fire("UNIT_AURA","player"); ok(V.seal()==false and M.at.mode=='L',"gone"); click(S,'R'); wait(2)
for _=1,6 do click(M); wait(.4); local want,lit=V.next(),0; for n,m in pairs(V.markers) do if (m.a or 0)>0 then lit=lit+1; ok(n==want and m.a==1,"frame on the next spell") end end; ok(lit==1,"one frame "..lit) end; click(M); wait(.05); ok(V.cells.seal.icon.a==(V.next()=="seal" and 1 or .3),"seal icon bright only when due"); ok(V.markers.seal.parent==V.cells.seal,"frame stays in the row")
local K=PaladinButtonConsecrate; wait(3); click(K); wait(.05); ok(V.cells.Consecration.icon.a==1 and V.cells.Consecration.back.c[1]>.8 and V.cells.Consecration.off.t=="" and not V.cells.Consecration.icon.gray,"lit"); click(M); click(K); wait(.05); ok(V.cells.Consecration.icon.a==.3 and V.cells.Consecration.back.c[1]==.60 and V.cells.Consecration.off.t=="OFF" and V.cells.Consecration.icon.gray,"off"); click(PaladinButtonRole); wait(.05); local H=V.cells["Holy Shield"]; ok(H.off.t=="OFF" and H.icon.gray,"shield off"); fire("SPELLS_CHANGED"); ok(H.icon.gray,"stays grey"); click(PaladinButtonRole); wait(3); ok(H.off.t=="" and not H.icon.gray and H.icon.a==1,"shield on"); enemy=false; wait(3); wait(3); ok(M.a==.35,"fades"); M.over=true; wait(3); ok(M.a==1,"comes back"); M.over=nil; enemy=true
UnitPowerPercent=function() return SECRET end UnitHealthPercent=UnitPowerPercent; fire("UNIT_HEALTH"); ok(left.a==SECRET,"hidden values go straight to the game")
-- the window
M.hooks.OnMouseUp[1](M,"RightButton"); local win=PaladinButtonFrame; ok(win and win.shown and M.at.setup,"window"); local n=#log; click(M); ok(#log==n,"doesn't cast while the window is open")
M.s.OnDragStart(M); M.s.OnDragStop(M); ok(M.moving and PaladinButtonOptions.place[3]==11,"moved")
local keys={}; for _,f in ipairs(frames) do if f.t=="Not set" then keys[#keys+1]=f end end; ok(#keys==0,"keys are shown"); for _,f in ipairs(frames) do if f.t=="E" or f.t=="ALT-SHIFT-Q" or f.t=="ALT-SHIFT-E" then if f.s.OnClick then keys[#keys+1]=f end end end; ok(#keys==3,"three keys "..#keys); for _,f in ipairs(frames) do if f.t and tostring(f.t):find("^Your keys") then listed=f.t end end; ok(listed and listed:find("3 Wisdom") and listed:find("5 Crusader") and listed:find("Q Judgement"),"listed "..tostring(listed)); said={}; saves=0; keys[1].s.OnClick(keys[1],"RightButton"); keys[2].s.OnClick(keys[2],"RightButton"); saves=0
bindings["X"]="SITORSTAND"; bindings["SHIFT-X"]="FOO"; bindings["CTRL-Q"]=nil; keys[1].s.OnClick(keys[1],"LeftButton"); ok(win.keys and keys[1].t:find("Press"),"listening"); win.s.OnKeyDown(win,"LSHIFT"); win.s.OnKeyDown(win,"X")
ok(bindings.X=="CLICK PaladinButtonMain:LeftButton" and keys[1].t=="X" and saves==1 and not win.keys,"key set"); ok(said[1]:find("SITORSTAND") and not said[2],"told");
keys[1].s.OnClick(keys[1],"LeftButton"); win.s.OnKeyDown(win,"Y"); ok(bindings.X==nil and bindings.Y,"other key"); keys[1].s.OnClick(keys[1],"RightButton"); ok(bindings.Y==nil and keys[1].t=="Not set","removed")
keys[2].s.OnClick(keys[2],"LeftButton"); win.s.OnKeyDown(win,"ESCAPE"); ok(keys[2].t=="Not set" and not win.keys,"cancelled")
for _,f in ipairs(frames) do if f.t and f.s.OnClick and (f.t:find("^Hide") ) then local t=f.t; f.s.OnClick(f); ok(f.t:find("^Show"),t); if t=="Hide button" then wait(3); ok(M.a==0 and M.mouse==false,"hidden") end if t=="Hide cooldowns" then ok(not PALADINBUTTON_TEST.row.shown,"row hidden") end f.s.OnClick(f); ok(f.t==t,"back") end end; fire("X"); win:Hide(); wait(1); local B=BLACK_LISTED_MESSAGE_TYPES; ok(not B[51] and not B[52],"errors normal"); click(M); ok(B[51] and B[52],"quiet after a press"); wait(.3); click(M); wait(.3); ok(B[51],"still pressing"); wait(.3); ok(not B[51] and not B[52],"back after half a second"); B[52]=true; click(M); wait(1); ok(not B[51] and B[52],"someone else's choice stays"); B[52]=nil; PaladinButtonOptions.fizzle=true; click(M); ok(not B[51],"setting"); PaladinButtonOptions.fizzle=nil; win:Show()
ok(muted[569772],"muted"); for _,want in ipairs{"Hide cast errors","Show cast errors"} do for _,f in ipairs(frames) do if f.t=="Show cast errors" or f.t=="Hide cast errors" then f.s.OnClick(f); ok(f.t==want and (muted[569772]==true)==(want=="Show cast errors"),"sound "..want) end end end; wait(3); ok(M.a==1 and M.mouse,"shown"); for _,want in ipairs{1.25,.85,1} do for _,f in ipairs(frames) do if f.t and f.s.OnClick and tostring(f.t):find("^Size") then f.s.OnClick(f) end end; ok(M.scale==want,"size "..want) end
begin(); ok(not win.shown and not M.at.setup,"closes when a fight starts"); SlashCmdList.PALADINBUTTON(); ok(not win.shown and said[#said]:find("combat"),"stays shut"); fire("SPELLS_CHANGED"); finish(); ok(InCombatLockdown()==false,"")
return "window and hints: "..checks.." checks" '''))
L=run()
print(L.execute(r'''
fire("ADDON_LOADED","PaladinButton"); fire("PLAYER_ENTERING_WORLD"); local V=PALADINBUTTON_TEST; local function on() return V.alarm.a==1 end
local function watch(sec) local n=0; local stop=now+sec; while now<stop do spam(.19); if on() then n=n+1 end end return n end
-- a normal fight never warns, with either kind of seal, also with your own Judgement key
begin(); ok(not on(),"quiet at the start"); ok(watch(120)==0,"no false warning"); key("3"); ok(watch(90)==0,"nor with wisdom"); wait(10); key("Q"); ok(watch(10)==0,"nor after judging it"); key("2"); ok(watch(40)==0,"nor back")
local function untilUp() for _=1,200 do if sealUp and now<sealEnd and V.next then return end spam(.19) end error("no seal") end
-- dispelled: about two seconds after Judgement is ready
untilUp(); sealUp=nil; local ready=math.max(now,cd.judgement); watch(ready-now+1.5); ok(not on(),"not too soon"); watch(1.8); ok(on(),"dispelled"); ok(watch(20)>90 and not sealUp,"stays while it's gone")
key("2"); watch(1.8); ok(not on() and (sealUp or judged),"gone with the seal key"); ok(watch(40)==0 and count("judgement")>1,"and all is well")
-- ran out without a press
untilUp(); wait(31); wait(.5); ok(on(),"ran out"); key("2"); wait(.1); ok(not on(),"put up")
-- out of range: no warning while the seal has time left
untilUp(); enemy=false; ok(watch(15)==0,"out of range"); enemy=true; watch(5)
-- never outside a fight
untilUp(); wait(31); wait(.5); ok(on(),"ran out again"); finish(); wait(.1); ok(not on(),"fight over"); wait(5); begin(); ok(watch(30)==0,"next fight")
return "lost seal warning: ok"'''))
L=run()
print(L.execute(r'''
fire("ADDON_LOADED","PaladinButton"); fire("PLAYER_ENTERING_WORLD"); local M,V=PaladinButtonMain,PALADINBUTTON_TEST
local function firsts(n) local r={} for _,e in ipairs(log) do if not e[2]:find("^judged") then r[#r+1]=e[2]:gsub("seal of righteousness","seal") end if #r==n then break end end return table.concat(r,", ") end
local function rest(t) finish(); wait(.2); for _=1,math.ceil(t/.1) do wait(.1) end end
-- no seal: the seal, then Holy Strike before anything else
begin(); spam(5); ok(firsts(4)=="seal, holy strike, judgement, holy shield","no seal: "..firsts(4)); while not sealUp do spam(.19) end
-- the seal still up: Holy Strike and Judgement at once
rest(9); ok(sealUp,"up"); local at=now; begin(); spam(5); ok(firsts(3)=="holy strike, judgement, holy shield" and log[1][1]-at<.2 and log[3][1]-at<.6,"seal up: "..firsts(4))
-- Holy Shield still on cooldown: Consecration takes its place
key("ALT-SHIFT-Q"); while not sealUp or cd["holy shield"]-now<9 do spam(.19) end rest(6.5); cd["consecration"]=0; begin(); spam(5); ok(count("consecration")==1 and count("holy strike")>=1,"starts at a ready one: "..firsts(4)); key("ALT-SHIFT-Q")
-- the seal ran out before the pull, for a judged seal and another one
for _,k in ipairs{"2","3"} do rest(12); key(k); ok(sealUp,"by key"); rest(32); begin(); spam(1); ok(sealUp and now<sealEnd,"notices that it ran out "..k); spam(10) end
-- another seal still up: not cast again until it's needed
key("3"); spam(3); rest(3); key("3"); rest(4); begin(); spam(12); ok(count("seal of wisdom")==0 and count("holy strike")>=2,"wisdom kept: "..firsts(5)); local bare=0; for _=1,300 do spam(.19); if not sealUp or now>=sealEnd then bare=bare+1 end end; ok(bare==0,"and renewed in time")
key("2"); spam(20)
-- your own Judgement key, often and at bad moments: never long without a seal, hardly any wasted one
local function judging(every) local gone,worst,waste=0,0,0; log={}; for i=1,3000 do local n,was=#log,sealUp and now<sealEnd; if i%every<2 then key("Q") else key("E") end for k=n+1,#log do if was and log[k][2]:find("^seal") then waste=waste+1 end end wait(.12); if sealUp and now<sealEnd then gone=0 else gone=gone+.12; worst=math.max(worst,gone) end end return worst,waste end
local worst,waste=judging(67); ok(worst<10,"longest without a seal "..worst); ok(waste<=6,"wasted seals "..waste); local w2,often=judging(23); ok(w2<10 and often<=20,"pressed all the time "..w2.." "..often)
-- out of melee the key is pressed on: the seal comes back after judging by hand
for _=1,12 do spam(6); while not sealUp do spam(.19) end SPELLS["holy strike"][2]=6; cd["holy strike"]=now+4; cd.judgement=0; key("Q"); spam(7); ok(sealUp or count("judgement")>0,"seal back") end
-- Consecration switched on in a fight comes at once
for _=1,6 do spam(9.3); cd["consecration"]=0; log={}; key("ALT-SHIFT-Q"); spam(6); ok(count("consecration")>=1,"at once"); spam(12); key("ALT-SHIFT-Q"); log={}; spam(9); ok(count("consecration")==0,"off") end
-- with Consecration on it follows the pull soon and doesn't wait long for its next turn, and Holy Strike stays first
key("ALT-SHIFT-Q"); for _,k in ipairs{"seal up","no seal"} do if k=="seal up" then while not sealUp or sealEnd-now<20 do spam(.19) end rest(8.5) else sealUp=nil; rest(12) end cd=setmetatable({},{__index=function() return 0 end}); wait(.2); local t0=now; begin(); math.randomseed(7); while now<t0+120 do local g=.19*(.8+.4*math.random()); key("E"); wait(g*.4); click(M,nil,true); wait(g*.6) end
 local c={} for _,e in ipairs(log) do if e[2]=="consecration" then c[#c+1]=e[1]-t0 end end; ok(c[1]<=(k=="seal up" and 2.6 or 3.6),k..", first Consecration "..c[1]); ok(#c>=12 and gap("consecration")<13.5,"Consecrations "..#c.." "..gap("consecration")); ok(count("holy strike")>=17,"Holy Strikes "..count("holy strike")) end key("ALT-SHIFT-Q")
-- the small icons are grey during the global cooldown, except Judgement and the framed one
local seen=0 for _=1,60 do spam(.19); if gcd-now>.1 then local k=V.next(); for n,c in pairs(V.cells) do if n~="Consecration" then ok(c.icon.gray==(n~="Judgement" and n~=k),"grey "..n) end end seen=seen+1 elseif gcd<now then ok(not V.cells["Holy Strike"].icon.gray,"coloured") end end; ok(seen>10,"seen")
return "smart start and own Judgement key: ok, longest without a seal "..("%.1f"):format(worst).." s, "..waste.." wasted seals in 6 minutes, "..often.." with the key pressed all the time"'''))
L=run(unknown="holy strike"); print(L.execute(r'''fire("ADDON_LOADED","PaladinButton"); fire("PLAYER_ENTERING_WORLD"); begin(); spam(60); ok(count("judgement")>=5 and count("holy shield")>=4,"without Holy Strike"); key("ALT-SHIFT-E"); log={}; spam(30); ok(count("judgement")>=2 and count("holy shield")==0,"and off-tanking"); return "no Holy Strike yet: ok"'''))
L=run(unknown="holy shield",options='{place={"TOP","TOP",3,4},hidden=true,offtank=true,consecrate=true,mode="W",log={1}}')
print(L.execute(r'''fire("ADDON_LOADED","PaladinButton"); fire("PLAYER_ENTERING_WORLD"); ok(PaladinButtonMain.p[1]=="TOP" and (wait(1) or PaladinButtonMain.a==0) and PaladinButtonMain.at.offtank and PALADINBUTTON_TEST.role.t=="OT" and PaladinButtonRole.mouse==false and PaladinButtonMain.at.consecrate and PaladinButtonMain.at.mode=="W" and not PaladinButtonOptions.log,"saved"); begin(); spam(60); ok(count("holy strike")>=9 and count("consecration")>=5 and sealUp=="seal of wisdom","without Holy Shield"); return "saved settings, no Holy Shield: ok"'''))
L=run(cls="ROGUE"); print(L.execute('return PaladinButtonMain==nil and "other classes: nothing happens" or error("made")'))
names={b.get("name") for b in ET.parse(addon/"Bindings.xml").getroot()}
assert names==set(re.findall(r'\{ "(CLICK \w+:\w+)"',code)),"bindings differ"
print("bindings match:",len(names))
