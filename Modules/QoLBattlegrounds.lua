local A = BaziUI
local M = {}
A.QoLBattlegrounds = M
local preview = false
local frame, label, badge
function M.Settings()
    local p = A.db and A.db.profile
    if not p or not p.qol then return end
    p.qol.battlegroundTimer = p.qol.battlegroundTimer or {}
    local c = p.qol.battlegroundTimer
    for k,v in pairs({enabled=false,fontSize=12,x=0,y=-12}) do
        if c[k]==nil then c[k]=v end
    end
    return c
end
-- Rates must be verified for the current battleground ruleset.
function M.Predict(a,h,cap,ar,hr)
    for _,v in ipairs({a,h,cap,ar,hr}) do
        if type(v)~="number" or (issecretvalue and issecretvalue(v)) then return end
    end
    if not a or not h or not cap or not ar or not hr or cap<=0 or a<0 or h<0 or ar<0 or hr<0 or a>=cap or h>=cap then return end
    local at = ar>0 and (cap-a)/ar or math.huge
    local ht = hr>0 and (cap-h)/hr or math.huge
    if at==math.huge and ht==math.huge then return end
    if math.ceil(at)==math.ceil(ht) then return "Draw",math.ceil(at) end
    return at<ht and "Alliance" or "Horde",math.ceil(math.min(at,ht))
end
-- Observe actual resource ticks instead of assuming Classic's rate table.
local sample
function M.ReadVerifiedScores()
    local function valid(v)
        return not (issecretvalue and issecretvalue(v)) and (not canaccessvalue or canaccessvalue(v))
    end
    local name, kind = GetInstanceInfo()
    if not valid(name) or not valid(kind) or name ~= "Arathi Basin" or kind ~= "pvp" then sample=nil; return end
    local api=C_UIWidgetManager
    if not api or not api.GetDoubleStatusBarWidgetVisualizationInfo or not api.GetDoubleStateIconRowVisualizationInfo then return end
    local ok,s=pcall(api.GetDoubleStatusBarWidgetVisualizationInfo,7467)
    local ok2,b=pcall(api.GetDoubleStateIconRowVisualizationInfo,1645)
    if not ok or not ok2 or not valid(s) or not valid(b) or type(s)~="table" or type(b)~="table" then sample=nil; return end
    local a,h,cap=s.leftBarValue,s.rightBarValue,s.leftBarMax
    for _,v in pairs({a=a,h=h,cap=cap,right=b.rightIcons,left=b.leftIcons,rightMax=s.rightBarMax}) do
        if not valid(v) then sample=nil; return end
    end
    if type(a)~="number" or type(h)~="number" or type(cap)~="number" or s.rightBarMax~=cap or type(b.leftIcons)~="table" or type(b.rightIcons)~="table" or #b.leftIcons~=5 or #b.rightIcons~=5 then sample=nil; return end
    local function count(icons)
        local n=0
        for _,icon in ipairs(icons) do
            if not valid(icon) or type(icon)~="table" or not valid(icon.iconState) or type(icon.iconState)~="number" then return end
            if icon.iconState==2 then n=n+1 end
        end
        return n
    end
    local ac,hc=count(b.leftIcons),count(b.rightIcons)
    if not ac or not hc then sample=nil; return end
    local now=GetTime()
    local instance=select(8,GetInstanceInfo())
    if not valid(instance) then sample=nil; return end
    if not sample or sample.instance~=instance or sample.ac~=ac or sample.hc~=hc or a<sample.a.last or h<sample.h.last or cap~=sample.cap or now-sample.time>5 then
        sample={instance=instance,ac=ac,hc=hc,cap=cap,time=now,a={last=a},h={last=h}}
    end
    sample.time=now
    local function rate(t,value,bases)
        if bases==0 then return 0 end
        if value>t.last then
            if t.firstTime then
                local dt=now-t.firstTime
                if dt>0 then t.rate=(value-t.firstValue)/dt end
            else
                t.firstTime,t.firstValue=now,value
            end
            t.last=value
        end
        return t.rate
    end
    local ar,hr=rate(sample.a,a,ac),rate(sample.h,h,hc)
    if ar==nil or hr==nil then return end
    return a,h,cap,ar,hr
end

function M:Refresh()
    local c = self.Settings()
    if not c then return end
    if not frame then
        frame=CreateFrame("Frame",nil,UIParent)
        frame:SetSize(250,24)
        frame:EnableMouse(false)
        label=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        label:SetPoint("CENTER")
        badge=frame:CreateTexture(nil,"OVERLAY")
        badge:SetPoint("RIGHT",label,"LEFT",-5,0)
        frame:Hide()
    end
    local faction,seconds
    if preview then faction,seconds="Alliance",272
    elseif c.enabled and self.ReadVerifiedScores then
        faction,seconds=self.Predict(self.ReadVerifiedScores())
    end
    if not faction then frame:Hide(); return end
    local anchor=UIWidgetTopCenterContainerFrame
    frame:ClearAllPoints()
    if anchor and anchor:IsShown() then
        frame:SetPoint("TOP",anchor,"BOTTOM",c.x,c.y)
    elseif preview then
        frame:SetPoint("TOP",UIParent,"TOP",c.x,-100+c.y)
    else frame:Hide(); return end
    local font,_,flags=label:GetFont()
    label:SetFont(font,c.fontSize,"THICKOUTLINE")
    label:SetShadowColor(0,0,0,1)
    label:SetShadowOffset(1,-1)
    label:SetTextColor(A.Headers.Text("settings",unpack(A.Theme.colors.headerText)))
    if faction=="Draw" then
        label:SetText("Draw predicted")
        label:SetPoint("CENTER",frame,"CENTER",0,0)
        badge:Hide()
    else
        label:SetText(string.format("%s wins in %02d:%02d",faction,math.floor(seconds/60),seconds%60))
        local size=c.fontSize+4
        badge:SetSize(size,size)
        local atlas="UI-Character-Info-Honor-Icon-"..faction
        if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
            badge:SetAtlas(atlas,false)
        else
            badge:SetTexture("Interface\\TargetingFrame\\UI-PVP-"..faction)
            badge:SetTexCoord(0,1,0,1)
        end
        label:SetPoint("CENTER",frame,"CENTER",(size+5)/2,0)
        badge:Show()
    end
    frame:Show()
end
-- Read-only battleground widget diagnostic.
SLASH_BAZIBGDEBUG1 = "/bazibgdebug"
SlashCmdList.BAZIBGDEBUG = function()
    local lines, seen = {}, {}
    local function safe(v)
        return (not issecretvalue or not issecretvalue(v)) and (not canaccessvalue or canaccessvalue(v))
    end
    local function dump(key,v,depth)
        if #lines >= 1000 then return end
        local prefix = string.rep(" ",depth*2)..key..": "
        if not safe(v) then lines[#lines+1]=prefix.."<protected>"; return end
        if type(v)=="function" then return end
        if type(v)~="table" then lines[#lines+1]=prefix..tostring(v); return end
        if seen[v] or depth>=6 then lines[#lines+1]=prefix.."<table>"; return end
        seen[v]=true
        lines[#lines+1]=prefix
        for k,value in pairs(v) do if safe(k) then dump(tostring(k),value,depth+1) end end
    end
    local api=C_UIWidgetManager
    local function read(fn,...)
        if type(fn)~="function" then return end
        local ok,value=pcall(fn,...)
        if ok and safe(value) then return value end
    end
    dump("Instance",read(GetInstanceInfo),0)
    dump("Timer enabled",M.Settings() and M.Settings().enabled,0)
    if api then
        local set=read(api.GetTopCenterWidgetSetID)
        dump("Top center set",set,0)
        local widgets=set and read(api.GetAllWidgetsBySetID,set)
        dump("Widgets",widgets,0)
        for _,widget in ipairs(widgets or {}) do
            local id=widget.widgetID
            if safe(id) and type(id)=="number" then
                for _,name in ipairs({"GetDoubleStatusBarWidgetVisualizationInfo","GetStatusBarWidgetVisualizationInfo","GetIconAndTextWidgetVisualizationInfo","GetDoubleIconAndTextWidgetVisualizationInfo","GetIconTextAndBackgroundWidgetVisualizationInfo","GetIconTextAndCurrenciesWidgetVisualizationInfo","GetCaptureBarWidgetVisualizationInfo","GetDoubleStateIconRowVisualizationInfo","GetTextWithStateWidgetVisualizationInfo","GetTextColumnRowVisualizationInfo"}) do
                    local value=read(api[name],id)
                    if value then dump(name.." "..id,value,0) end
                end
            end
        end
    end
    if A.BugTab and A.BugTab.AddDiagnostic then
        A.BugTab.AddDiagnostic("Battleground score widget diagnostics",table.concat(lines,"\n"))
        print("BaziUI: Battleground diagnostics saved to BugTab.")
    end
end

function M:SetPreview(v) preview=v==true; self:Refresh() end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent",function()
    C_Timer.NewTicker(1,function()
        local c=M.Settings()
        if preview or (c and c.enabled) or (frame and frame:IsShown()) then M:Refresh() end
    end)
end)
