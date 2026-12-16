local function noop() end
local methods={}
local frames={}
function CreateFrame(kind,name,parent)
    local f=setmetatable({kind=kind,children={},shown=true,scripts={}}, {__index=methods})
    if parent then table.insert(parent.children,f) end
    table.insert(frames,f)
    return f
end
for name in ("SetAllPoints SetFrameLevel SetPoint SetHeight SetWidth SetColorTexture SetText SetTextColor RegisterEvent"):gmatch("%S+") do methods[name]=noop end
function methods:GetFrameLevel() return 1 end
function methods:SetScript(key,fn) self.scripts[key]=fn end
methods.HookScript=methods.SetScript
function methods:CreateTexture() return CreateFrame("Texture") end
methods.CreateFontString=methods.CreateTexture
function methods:GetChildren() return table.unpack(self.children) end
function methods:IsObjectType(t) return self.kind==t end
function methods:IsShown() return self.shown end
function methods:SetShown(v) self.shown=v end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:EnableMouse(v) self.mouse=v end
SlashCmdList={}
C_Timer={After=function(_,fn) fn() end}
local sets={1,2}
C_EquipmentSet={GetEquipmentSetIDs=function() return sets end,GetEquipmentSetInfo=function(id) return id==1 and "Holy" or "Prot" end,GetItemIDs=function(id) return {0,-1,1,123,123,id==1 and 222 or 333} end}
local items={123,123,999,222}
C_Container={GetContainerItemID=function(b,s) return items[s] end}
GameTooltip={lines={}}
function GameTooltip:GetOwner() return self.owner end
function GameTooltip:IsOwned(button) return self.owner==button end
function GameTooltip:SetOwner(button) self.owner=button end
function GameTooltip:NumLines() return #self.lines end
function GameTooltip:AddLine(line)
    table.insert(self.lines,line)
    _G["GameTooltipTextLeft"..#self.lines]={GetText=function() return line end}
end
function GameTooltip:SetBagItem(b,s)
    self.lines={}
    self:AddLine("Item "..items[s])
end
GameTooltip.Show=noop
function hooksecurefunc(obj,key,callback)
    local old=obj[key]
    obj[key]=function(...) local result=old(...) callback(...) return result end
end
methods.SetSize=noop
function methods:SetText(value) self.text=value end
local alt, ctrl, guid=false,false,"guid1"
function IsAltKeyDown() return alt end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return false end
function InCombatLockdown() return false end
local clock=100
function GetTime() return clock end
methods.SetStatusBarTexture=noop
methods.SetStatusBarColor=noop
function methods:SetMinMaxValues(low,high) assert(low==0 and high==6) end
function methods:SetValue(v) self.value=v end
local timer
function C_Timer.After(seconds,fn) if seconds==0 then fn() else assert(seconds==6) timer=fn end end
MerchantFrame={IsShown=function() return false end}
StaticPopupDialogs={}
local popup
function StaticPopup_Show(key,text,_,data)
    popup={key=key,data=data,text=text}
    return popup
end
function StaticPopup_Hide() popup=nil end
local function accept()
    local dialog=popup
    popup=nil
    StaticPopupDialogs[dialog.key].OnAccept(nil,dialog.data)
end
UIErrorsFrame={AddMessage=function(self,text) self.message=text end}
function C_Container.GetContainerItemLink(b,s) return "[Gear"..items[s].."]" end
function C_Container.GetContainerItemInfo(b,s) return {itemID=items[s],stackCount=2} end
C_Item={GetItemGUID=function() return guid end}
ItemLocation={CreateFromBagAndSlot=function(_,b,s) return {bag=b,slot=s} end}
local target, cursor, panel, opened
function SpellIsTargeting() return target end
function GetCursorInfo() if cursor then return "item",cursor,"[Test]" end end
function ClearCursor() cursor=nil end
local hook=hooksecurefunc
function hooksecurefunc(obj,key,cb)
    if type(obj)=="string" then return hook(_G,obj,key) end
    hook(obj,key,cb)
end
methods.ClearAllPoints=noop
function methods:SetScale(v) self.scale=v end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetPoint(point) self.point=point end
Settings={
 RegisterCanvasLayoutCategory=function(p) panel=p return {GetID=function() return 123 end} end,
 RegisterAddOnCategory=noop,
 OpenToCategory=function(id) opened=id end
}
local oldInfo=C_Container.GetContainerItemInfo
function C_Container.GetContainerItemInfo(b,s)
    local info=oldInfo(b,s)
    info.quality=items[s]==999 and 3 or 4
    return info
end
SetKeepLocks={[777]=true}
local hammer=false
function InRepairMode() return hammer end
local mouseX, mouseY=200,400
function GetCursorPosition() return mouseX,mouseY end
methods.RegisterForClicks=noop
methods.RegisterForDrag=noop
methods.SetTexture=noop
methods.SetHighlightTexture=noop
function methods:GetCenter() return 100,100 end
function methods:GetWidth() return 160 end
function methods:GetHeight() return 160 end
function methods:GetEffectiveScale() return 2 end
function methods:SetPoint(point,parent,relative,x,y) self.point=point self.x=x self.y=y end
GameTooltip.Hide=function(self) self.owner=nil end
Minimap=setmetatable({children={},scripts={}}, {__index=methods})
dofile("SetKeep.lua")
local event=function(e) frames[1].scripts.OnEvent(nil,e) end
ContainerFrameCombinedBags=CreateFrame("Frame")
local buttons={}
for i=1,4 do
    local b=CreateFrame("Button",nil,ContainerFrameCombinedBags)
    b.bagID=0
    b.slotID=i
    buttons[i]=b
end
event("PLAYER_LOGIN")
assert(SetKeepLocks[777])
panel.scripts.OnShow(panel)
event("PLAYER_ENTERING_WORLD")
MerchantFrame.IsShown=function() return true end
local first=buttons[1].children[1]
assert(first.shown and not first.mouse and first.names=="Holy, Prot")
assert(buttons[2].children[1].shown and not buttons[3].children[1])
GameTooltip:SetOwner(buttons[1])
GameTooltip:SetBagItem(0,1)
buttons[1].scripts.OnEnter(buttons[1])
assert(#GameTooltip.lines==2 and GameTooltip.lines[2]=="SetKeep  •  Vendor click guard")
GameTooltip:SetBagItem(0,1)
assert(#GameTooltip.lines==2)
GameTooltip:SetOwner(buttons[3])
GameTooltip:SetBagItem(0,3)
assert(#GameTooltip.lines==1)
assert(first.lock.shown and not first.strip.shown)
local function click(m,key) m.scripts.OnMouseDown(m,key) end
local function mod(a,c) alt,ctrl=a,c event("MODIFIER_STATE_CHANGED") end
mod(true,false)
local third=buttons[3].children[1]
assert(third.mouse)
click(third,"LeftButton")
assert(SetKeepLocks[999] and third.lock.shown)
click(first,"LeftButton")
click(first,"LeftButton")
assert(not SetKeepLocks[123] and first.lock.shown)
mod(false,false)
event("MERCHANT_SHOW")
first.scripts.OnEnter(first)
assert(#GameTooltip.lines==2 and GameTooltip.lines[2]=="SetKeep  •  Vendor click guard")
assert(first.mouse and first.edges[1].shown and first.label.text=="KEEP" and not first.lock.shown)
click(first,"RightButton")
assert(not popup and UIErrorsFrame.message:find("Gear123"))
mod(false,true)
click(first,"RightButton")
assert(popup.text=="Gear123 x 2" and first.mouse)
hammer=true
event("CURSOR_CHANGED")
assert(not popup and not first.mouse and first.lock.shown and not first.strip.shown)
target=true
mod(true,false)
assert(not first.mouse and not third.mouse)
GameTooltip:SetOwner(buttons[1])
GameTooltip:SetBagItem(0,1)
assert(#GameTooltip.lines==1)
target=false
mod(false,true)
hammer=false
frames[1].scripts.OnUpdate(nil,.01)
assert(first.mouse and first.strip.shown and first.label.text=="KEEP")
click(first,"RightButton")
accept()
assert(first.label.text=="SELL")
hammer=true
frames[1].scripts.OnUpdate(nil,.01)
assert(not first.mouse and not first.countdown.shown)
hammer=false
event("CURSOR_CHANGED")
assert(first.mouse and first.label.text=="KEEP" and not first.countdown.shown)
click(first,"RightButton")
guid="duplicate"
accept()
assert(first.mouse)
click(first,"RightButton")
event("MERCHANT_CLOSED")
assert(not popup and not first.mouse)
event("MERCHANT_SHOW")
click(first,"RightButton")
event("BAG_UPDATE")
assert(not popup and first.mouse)
click(first,"RightButton")
accept()
mod(false,false)
assert(not first.mouse and first.label.text=="SELL" and buttons[2].children[1].mouse)
local bar=first.countdown
assert(bar.shown and not bar.mouse and bar.value==6)
assert(not buttons[2].children[1].countdown)
clock=103
bar.scripts.OnUpdate(bar)
assert(bar.value==3)
mod(false,true)
assert(bar.deadline==106)
clock=106
bar.scripts.OnUpdate(bar)
assert(bar.value==0)
timer()
assert(not bar.shown)
assert(first.mouse and first.label.text=="KEEP")
mod(false,true)
click(first,"RightButton")
accept()
assert(bar.shown and bar.value==6 and bar.deadline==112)
buttons[1].scripts.OnMouseUp(buttons[1])
assert(not bar.shown)
assert(first.mouse)
click(first,"RightButton")
accept()
event("BAG_UPDATE")
assert(not bar.shown)
click(first,"RightButton")
accept()
assert(bar.shown)
event("MERCHANT_CLOSED")
assert(not bar.shown)
event("MERCHANT_SHOW")
assert(first.mouse)
mod(true,false)
click(third,"LeftButton")
mod(false,false)
assert(not SetKeepLocks[999] and not third.shown)
items[1],items[3]=999,123
event("BAG_UPDATE_DELAYED")
assert(not first.shown and buttons[3].children[1].mouse)
sets={2}
event("EQUIPMENT_SETS_CHANGED")
assert(not buttons[4].children[1].shown and buttons[3].children[1].names=="Prot")
event("MERCHANT_CLOSED")
assert(not buttons[3].children[1].mouse)
ContainerFrameCombinedBags:Hide()
ContainerFrame1=CreateFrame("Frame")
local b=CreateFrame("Button",nil,ContainerFrame1)
function b:GetBagID() return 0 end
function b:GetSlotID() return 2 end
event("MERCHANT_SHOW")
assert(b.children[1].mouse and not buttons[3].children[1].shown)
sets={}
event("EQUIPMENT_SETS_CHANGED")
assert(not b.children[1].shown)
event("MERCHANT_CLOSED")
sets={1}
event("EQUIPMENT_SETS_CHANGED")
assert(b.children[1].lock.scale==.8)
target=true
event("CURSOR_CHANGED")
assert(b.children[1].mouse)
click(b.children[1],"LeftButton")
assert(UIErrorsFrame.message:find("Targeting blocked"))
target=false
frames[1].scripts.OnUpdate(nil,.1)
assert(not b.children[1].mouse)
cursor=123
StaticPopup_Show("DELETE_GOOD_ITEM")
assert(not cursor and not popup)
cursor=777
event("DELETE_ITEM_CONFIRM")
assert(not cursor)
cursor=999
StaticPopup_Show("DELETE_ITEM")
assert(cursor==999 and popup)
cursor=nil
BankFrame=CreateFrame("Frame")
local bank=CreateFrame("Button",nil,BankFrame)
bank.bankTabID=6
bank.containerSlotID=2
event("BANKFRAME_OPENED")
assert(bank.children[1].lock.shown and not bank.children[1].mouse)
bank.containerSlotID=1
frames[1].scripts.OnUpdate(nil,.4)
assert(not bank.children[1].shown)
SlashCmdList.SETKEEP("settings")
assert(opened==123)
local checks={}
for _,child in ipairs(panel.children) do
    if child.kind=="CheckButton" then table.insert(checks,child) end
    if child.kind=="Button" then child.scripts.OnClick() end
end
assert(SetKeepOptions.size==100 and SetKeepOptions.corner=="TOPRIGHT")
assert(b.children[1].lock.scale==1 and b.children[1].lock.point=="TOPRIGHT")
checks[4]:SetChecked(true)
checks[4].scripts.OnClick(checks[4])
assert(bank.children[1].shown)
checks[3]:SetChecked(false)
checks[3].scripts.OnClick(checks[3])
assert(not bank.children[1].shown)
checks[2]:SetChecked(false)
checks[2].scripts.OnClick(checks[2])
cursor=123
event("DELETE_ITEM_CONFIRM")
assert(cursor==123)
event("BANKFRAME_CLOSED")
SlashCmdList.SETKEEP("")
local button=Minimap.children[1]
assert(button.shown and button.x<0 and button.y>0)
opened=nil
button.scripts.OnEnter(button)
assert(GameTooltip:IsOwned(button))
button.scripts.OnMouseDown(button)
button.scripts.OnDragStart(button)
button.scripts.OnUpdate(button)
button.scripts.OnDragStop(button)
button.scripts.OnClick(button)
assert(not opened and not button.scripts.OnUpdate and button.x==0 and button.y==84)
button.scripts.OnMouseDown(button)
button.scripts.OnClick(button)
assert(opened==123)
SettingsPanel={shown=false,IsShown=methods.IsShown}
function panel:IsVisible() return SettingsPanel.shown and opened==123 end
GameMenuFrame={shown=false,IsShown=methods.IsShown}
function HideUIPanel(frame)
    if frame==SettingsPanel then
        GameMenuFrame.shown=true
    else
        assert(frame==GameMenuFrame)
    end
    frame.shown=false
end
function Settings.OpenToCategory(id)
    SettingsPanel.shown=true
    opened=id
end
local function toggle()
    button.scripts.OnMouseDown(button)
    button.scripts.OnClick(button)
end
toggle()
assert(panel:IsVisible())
toggle()
assert(not SettingsPanel.shown and not GameMenuFrame.shown)
toggle()
HideUIPanel(SettingsPanel)
assert(GameMenuFrame.shown)
toggle()
toggle()
assert(GameMenuFrame.shown and not SettingsPanel.shown)
GameMenuFrame.shown=false
toggle()
assert(panel:IsVisible())
opened=456
toggle()
assert(panel:IsVisible())
SlashCmdList.SETKEEP("settings")
assert(panel:IsVisible())
SettingsPanel.shown=false
toggle()
assert(panel:IsVisible())
local x=CreateFrame("Button")
SettingsPanel.ClosePanelButton=x
panel.scripts.OnShow(panel)
local function closeX()
    x.scripts.PreClick(x)
    HideUIPanel(SettingsPanel)
    x.scripts.PostClick(x)
end
closeX()
assert(not SettingsPanel.shown and not GameMenuFrame.shown)
Settings.OpenToCategory(456)
closeX()
assert(GameMenuFrame.shown)
GameMenuFrame.shown=false
toggle()
HideUIPanel(SettingsPanel)
assert(GameMenuFrame.shown)
GameMenuFrame.shown=false
toggle()
local after=C_Timer.After
local queued
C_Timer.After=function(_,fn) queued=fn end
x.scripts.PreClick(x)
SettingsPanel.shown=false
x.scripts.PostClick(x)
GameMenuFrame.shown=true
queued()
assert(not GameMenuFrame.shown)
C_Timer.After=after
print("X, delayed parent, other pages and Escape passed")
checks[6]:SetChecked(false)
checks[6].scripts.OnClick(checks[6])
assert(not button.shown and SetKeepOptions.minimap==false)
ContainerFrame1:Hide()
SetKeepOptions.rare=false
SetKeepOptions.epic=false
SetKeepOptions.spells=true
mod(false,false)
local listener
local function newSlot()
    local b=CreateFrame("Button")
    b.slot=2
    b.info={itemID=123}
    b.IsVisible=methods.IsShown
    function b:GetID() return self.slot end
    function b:IsCached() return self.cached end
    return b
end
local a=newSlot()
function a:GetBagID() return 0 end
function a:GetItemID() return self.info.itemID end
a.SetItemDetails=noop
Baganator={API={Skins={RegisterListener=function(f) listener=f end,
GetAllFrames=function() return {{regionType="ItemButton",region=a}} end}}}
Bagnon={ContainerItem={Update=noop}}
frames[1].scripts.OnEvent(nil,"ADDON_LOADED","Baganator")
local n=newSlot()
function n:GetBag() return "0" end
Bagnon.ContainerItem.Update(n)
assert(listener and a.children[1] and n.children[1])
local function update(b)
    if b==a then b:SetItemDetails(b.info) else Bagnon.ContainerItem.Update(b) end
end
for _,b in ipairs({a,n}) do
    local marker=b.children[1]
    assert(marker.shown and marker.lock.shown)
    event("MERCHANT_SHOW")
    assert(marker.mouse and marker.strip.shown)
    click(marker,"RightButton")
    assert(UIErrorsFrame.message:find("Gear123"))
    mod(false,true)
    click(marker,"RightButton")
    accept()
    assert(not marker.mouse and marker.label.text=="SELL")
    timer()
    assert(marker.mouse and marker.label.text=="KEEP")
    mod(false,false)
    hammer=true
    event("CURSOR_CHANGED")
    assert(not marker.mouse and marker.lock.shown)
    hammer=false
    event("CURSOR_CHANGED")
    assert(marker.mouse)
    b.cached=true
    update(b)
    assert(not marker.shown)
    b.cached=false
    b.slot=1
    update(b)
    assert(not marker.shown)
    b.info.itemID=999
    update(b)
    assert(not marker.shown)
    mod(true,false)
    click(marker,"LeftButton")
    assert(SetKeepLocks[999])
    click(marker,"LeftButton")
    mod(false,false)
    b.slot=2
    b.info.itemID=123
    update(b)
    assert(marker.shown)
    event("MERCHANT_CLOSED")
end
SlashCmdList.SETKEEP("")
print("Baganator and Bagnon passed")
