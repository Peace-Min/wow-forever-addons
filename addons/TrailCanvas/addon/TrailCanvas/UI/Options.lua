local _,NS=...
local O={};NS.Options=O
function O.SetAuto(enabled)
    NS.db.settings.autoRoute=enabled and true or false
    if not enabled then
        NS.Recommended.Cancel()
        local route=NS.model.route
        if route and route.routeStatus then route.routeStatus=nil;route.manual=true end
    end
    NS.Persist();NS.Input.Refresh();O.Refresh()
end
function O.Refresh()
    if not O.checks or not NS.db then return end
    for _,item in ipairs(O.checks) do item.button:SetChecked(NS.db.settings[item.key]~=false) end
end
function O.Register()
    if O.registered then return end
    local modern=Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory
    if not modern and not InterfaceOptions_AddCategory then return end
    local panel=CreateFrame("Frame");O.panel=panel;panel.name="TrailCanvas"
    local title=panel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge");title:SetPoint("TOPLEFT",20,-20);title:SetText("TrailCanvas 경로 안내")
    local info=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");info:SetPoint("TOPLEFT",20,-55)
    info:SetText("자동 도로 계산을 끄면 새 좌표는 수동 직선으로 만듭니다.\n지형 경로 계산이 실패한 직선은 정상 안내로 표시하지 않습니다.")
    O.checks={}
    local specs={{"autoRoute","새 좌표의 도로 우선 자동 계산"},{"minimap","미니맵 경로 표시"},{"questie","Questie 목적지 연동"},{"way","/way · /tomtomway 좌표 연동"},{"corpse","TomTom 시체 위치를 경로 안내로 연결"}}
    for i,spec in ipairs(specs) do
        local key=spec[1];local b=CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate");b:SetPoint("TOPLEFT",20,-105-(i-1)*40);b:SetSize(26,26)
        local label=b:CreateFontString(nil,"OVERLAY","GameFontHighlight");label:SetPoint("LEFT",b,"RIGHT",5,0);label:SetText(spec[2])
        b:SetScript("OnClick",function(self)
            if key=="autoRoute" then O.SetAuto(self:GetChecked())
            else NS.db.settings[key]=self:GetChecked() and true or false;NS.Persist();NS.Input.Refresh() end
        end)
        O.checks[#O.checks+1]={key=key,button=b}
    end
    local more=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate");more:SetSize(230,28);more:SetPoint("TOPLEFT",20,-320);more:SetText("단축키 · 화면 안내 세부 설정")
    more:SetScript("OnClick",function() NS.Input.ShowSettings() end)
    panel:SetScript("OnShow",O.Refresh)
    if modern then O.category=Settings.RegisterCanvasLayoutCategory(panel,"TrailCanvas");Settings.RegisterAddOnCategory(O.category)
    else InterfaceOptions_AddCategory(panel) end
    O.registered=true;O.Refresh()
end
