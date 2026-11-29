local A = BaziUI
local M = {}
A.QoLBattlegrounds = M
local preview = false
local frame, label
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
function M:Refresh()
    local c = self.Settings()
    if not c then return end
    if not frame then
        frame=CreateFrame("Frame",nil,UIParent)
        frame:SetSize(250,24)
        frame:EnableMouse(false)
        label=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        label:SetPoint("CENTER")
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
    label:SetFont(font,c.fontSize,flags)
    if faction=="Draw" then label:SetText("Draw predicted"); label:SetTextColor(1,.8,.4)
    else
        label:SetText(string.format("%s wins in %02d:%02d",faction,math.floor(seconds/60),seconds%60))
        if faction=="Alliance" then label:SetTextColor(.38,.63,1) else label:SetTextColor(1,.35,.35) end
    end
    frame:Show()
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
