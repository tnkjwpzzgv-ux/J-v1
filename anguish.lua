-- ██████████████████████████████████████████████████████
--  ANGUISH  v2.0  —  Black & White Edition
--  Anti Ragdoll from Cash Hub x EclipseX
-- ██████████████████████████████████████████████████████

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService  = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")
local LP           = Players.LocalPlayer

local _isfile    = isfile    or (syn and syn.isfile)    or function() return false end
local _readfile  = readfile  or (syn and syn.readfile)  or function() return nil  end
local _writefile = writefile or (syn and syn.writefile) or function()             end
local getconnections = getconnections or get_signal_cons or getconnects or (syn and syn.get_signal_cons)

-- ──────────────────────────────────────────────────────
--  STATE
-- ──────────────────────────────────────────────────────
local State = {
    normalSpeed=60, carrySpeed=30, laggerSpeed=13, laggerCarrySpeed=13,
    speedType="normal", laggerActive=false, laggerCarryActive=false,
    autoBatToggled=false, hittingCooldown=false,
    batCounterEnabled=false, batCounterDebounce=false,
    infJumpEnabled=false, infJumpMode="manual",
    antiRagdollEnabled=false, fpsBoostEnabled=false,
    medusaCounterEnabled=false, medusaLastUsed=0, medusaDebounce=false,
    autoLeftEnabled=false, autoRightEnabled=false,
    autoLeftPhase=1, autoRightPhase=1,
    dropBrainrotActive=false, autoTpDownEnabled=false, autoTpDownY=20,
    guiVisible=true, lastMoveDir=Vector3.new(0,0,0),
    unwalkEnabled=false, animEnabled=false,
    keyAutoLeft=Enum.KeyCode.Unknown, keyAutoRight=Enum.KeyCode.Unknown,
    keyDropBR=Enum.KeyCode.Unknown,   keyTpDown=Enum.KeyCode.Unknown,
    keyAutoBat=Enum.KeyCode.Unknown,  keyGuiHide=Enum.KeyCode.LeftControl,
}

local AutoSteal = {
    Enabled=false, Radius=20, Duration=1.3, IsStealing=false,
    Data={}, ProgressFill=nil, ProgressText=nil,
}

-- Walk positions (original Agony)
local POS_L1=Vector3.new(-476.48,-6.28,92.73); local POS_L2=Vector3.new(-483.12,-4.95,94.80)
local POS_R1=Vector3.new(-476.16,-6.52,25.62); local POS_R2=Vector3.new(-483.04,-5.09,23.14)

local MEDUSA_COOLDOWN=25; local VYSE_AIMBOT_SPEED=85; local VYSE_HIT_DIST=14
local SWING_COOLDOWN=0.03; local DROP_ASCEND_DURATION=0.2; local DROP_ASCEND_SPEED=150
local MOVE_KEYS={[Enum.KeyCode.W]=true,[Enum.KeyCode.A]=true,[Enum.KeyCode.S]=true,[Enum.KeyCode.D]=true,[Enum.KeyCode.Up]=true,[Enum.KeyCode.Left]=true,[Enum.KeyCode.Down]=true,[Enum.KeyCode.Right]=true}

local AntiRagdollConns = {}
local Conns = { autoLeft=nil, autoRight=nil, anchor={}, batCounter=nil }
local h, hrp, speedLbl
local animHBConn=nil; local savedAnimate=nil; local originalAnims=nil

-- forward-declared setters (filled in by makeToggleRow calls)
local setAutoLeft, setAutoRight, setInstaGrab, setAutoBat, setInfJump
local setAntiRag, setFps, setMedusaCounter, setAutoTpDown
local setAnimToggle, setUnwalkToggle, setBatCounter
local setMenuDropBR, setMenuTpDown, setLockToggle, setVisToggle
local modeValLbl, normalBox, carryBox, laggerBox, laggerCarryBox, radiusBox, progressRadLbl
local setSpeedToggleUI, setLaggerToggleUI, setLaggerCarryUI
local saveConfig, loadConfig, rebuildPresetList, applyPreset
local presetListFrame, presetNameBox
local startAntiRagdoll, stopAntiRagdoll, applyFPSBoost
local startUnwalk, stopUnwalk
local setupMedusaCounter, stopMedusaCounter
local startAutoLeft, stopAutoLeft, startAutoRight, stopAutoRight
local startBatCounter, stopBatCounter
local startAutoSteal, stopAutoSteal
local MobileButtons={Visible=true,Locked=true,Containers={},Buttons={}}

-- ──────────────────────────────────────────────────────
--  SPEED HELPERS
-- ──────────────────────────────────────────────────────
local function refreshUIToggles()
    if setSpeedToggleUI  then setSpeedToggleUI(State.speedType=="carry") end
    if setLaggerToggleUI then setLaggerToggleUI(State.laggerActive) end
    if setLaggerCarryUI  then setLaggerCarryUI(State.laggerCarryActive) end
    if modeValLbl then
        if State.laggerCarryActive then modeValLbl.Text="Lagger Carry"
        elseif State.laggerActive  then modeValLbl.Text="Lagger Normal"
        else modeValLbl.Text=(State.speedType=="normal") and "Normal" or "Carry" end
    end
end

local function deactivateAllSpeedModes()
    if State.speedType=="carry" then State.speedType="normal"; if MobileButtons.Buttons.carrySpeed then MobileButtons.Buttons.carrySpeed(false) end end
    if State.laggerActive then State.laggerActive=false; AutoSteal.Enabled=false; if setInstaGrab then setInstaGrab(false) end; stopAutoSteal(); if MobileButtons.Buttons.lagger then MobileButtons.Buttons.lagger(false) end end
    if State.laggerCarryActive then State.laggerCarryActive=false; AutoSteal.Enabled=false; if setInstaGrab then setInstaGrab(false) end; stopAutoSteal(); if MobileButtons.Buttons.laggerCarry then MobileButtons.Buttons.laggerCarry(false) end end
end

local function toggleSpeedType()
    if State.speedType=="carry" then State.speedType="normal"; refreshUIToggles(); if MobileButtons.Buttons.carrySpeed then MobileButtons.Buttons.carrySpeed(false) end; return end
    deactivateAllSpeedModes(); State.speedType="carry"; refreshUIToggles(); if MobileButtons.Buttons.carrySpeed then MobileButtons.Buttons.carrySpeed(true) end
end

local function toggleLagger()
    if State.laggerActive then State.laggerActive=false; AutoSteal.Enabled=false; if setInstaGrab then setInstaGrab(false) end; stopAutoSteal(); refreshUIToggles(); if MobileButtons.Buttons.lagger then MobileButtons.Buttons.lagger(false) end; return end
    deactivateAllSpeedModes(); State.laggerActive=true; AutoSteal.Enabled=true; if setInstaGrab then setInstaGrab(true) end; startAutoSteal(); refreshUIToggles(); if MobileButtons.Buttons.lagger then MobileButtons.Buttons.lagger(true) end
end

local function toggleLaggerCarry()
    if State.laggerCarryActive then State.laggerCarryActive=false; AutoSteal.Enabled=false; if setInstaGrab then setInstaGrab(false) end; stopAutoSteal(); refreshUIToggles(); if MobileButtons.Buttons.laggerCarry then MobileButtons.Buttons.laggerCarry(false) end; return end
    deactivateAllSpeedModes(); State.laggerCarryActive=true; AutoSteal.Enabled=true; if setInstaGrab then setInstaGrab(true) end; startAutoSteal(); refreshUIToggles(); if MobileButtons.Buttons.laggerCarry then MobileButtons.Buttons.laggerCarry(true) end
end

local function getCurrentSpeed()
    if State.laggerCarryActive then return State.laggerCarrySpeed
    elseif State.laggerActive  then return State.laggerSpeed
    else return (State.speedType=="normal") and State.normalSpeed or State.carrySpeed end
end
local function getAutoMoveSpeed()
    if State.laggerCarryActive then return State.normalSpeed
    elseif State.laggerActive  then return State.laggerSpeed
    else return State.normalSpeed end
end

-- ──────────────────────────────────────────────────────
--  AUTO STEAL
-- ──────────────────────────────────────────────────────
local autoStealConn=nil
local PLOT_CACHE_DURATION=2; local PROMPT_CACHE_REFRESH=0.15
local plotCache={}; local plotCacheTime={}; local cachedPrompts={}; local promptCacheTime=0

local function isMyPlotByName(pn)
    local ct=tick(); if plotCache[pn] and (ct-(plotCacheTime[pn] or 0))<PLOT_CACHE_DURATION then return plotCache[pn] end
    local plots=workspace:FindFirstChild("Plots"); if not plots then plotCache[pn]=false;plotCacheTime[pn]=ct;return false end
    local plot=plots:FindFirstChild(pn); if not plot then plotCache[pn]=false;plotCacheTime[pn]=ct;return false end
    local sign=plot:FindFirstChild("PlotSign")
    if sign then local yb=sign:FindFirstChild("YourBase"); if yb and yb:IsA("BillboardGui") then plotCache[pn]=yb.Enabled;plotCacheTime[pn]=ct;return yb.Enabled end end
    plotCache[pn]=false;plotCacheTime[pn]=ct;return false
end

local function findNearestPrompt()
    local char=LP.Character; local root=char and char:FindFirstChild("HumanoidRootPart"); if not root then return nil end
    local ct=tick()
    if ct-promptCacheTime<PROMPT_CACHE_REFRESH and #cachedPrompts>0 then
        local np,nd=nil,math.huge
        for _,d in ipairs(cachedPrompts) do if d.spawn then local dist=(d.spawn.Position-root.Position).Magnitude; if dist<=AutoSteal.Radius and dist<nd then np=d.prompt;nd=dist end end end
        if np then return np end
    end
    cachedPrompts={};promptCacheTime=ct
    local plots=workspace:FindFirstChild("Plots"); if not plots then return nil end
    local np,nd=nil,math.huge
    for _,plot in ipairs(plots:GetChildren()) do
        if isMyPlotByName(plot.Name) then continue end
        local pods=plot:FindFirstChild("AnimalPodiums"); if not pods then continue end
        for _,pod in ipairs(pods:GetChildren()) do pcall(function()
            local base=pod:FindFirstChild("Base"); local sp=base and base:FindFirstChild("Spawn")
            if sp then local att=sp:FindFirstChild("PromptAttachment"); if att then
                for _,child in ipairs(att:GetChildren()) do if child:IsA("ProximityPrompt") then
                    local dist=(sp.Position-root.Position).Magnitude; table.insert(cachedPrompts,{prompt=child,spawn=sp})
                    if dist<=AutoSteal.Radius and dist<nd then np=child;nd=dist end; break
                end end
            end end
        end) end
    end
    return np
end

local function executeSteal(prompt)
    if AutoSteal.IsStealing then return end
    if not AutoSteal.Data[prompt] then
        AutoSteal.Data[prompt]={hold={},trigger={},ready=true}
        pcall(function() if getconnections then
            for _,c in ipairs(getconnections(prompt.PromptButtonHoldBegan)) do if c.Function then table.insert(AutoSteal.Data[prompt].hold,c.Function) end end
            for _,c in ipairs(getconnections(prompt.Triggered)) do if c.Function then table.insert(AutoSteal.Data[prompt].trigger,c.Function) end end
        else AutoSteal.Data[prompt].useFallback=true end end)
    end
    local data=AutoSteal.Data[prompt]; if not data.ready then return end
    data.ready=false; AutoSteal.IsStealing=true
    local startTime=tick()
    local conn; conn=RunService.Heartbeat:Connect(function()
        if not AutoSteal.IsStealing then conn:Disconnect();return end
        local prog=math.clamp((tick()-startTime)/AutoSteal.Duration,0,1)
        if AutoSteal.ProgressFill then AutoSteal.ProgressFill.Size=UDim2.new(prog,0,1,0) end
        if AutoSteal.ProgressText then AutoSteal.ProgressText.Text=math.floor(prog*100).."%" end
    end)
    task.spawn(function()
        local ok=false
        pcall(function() if not data.useFallback then for _,f in ipairs(data.hold) do task.spawn(f) end; task.wait(AutoSteal.Duration); for _,f in ipairs(data.trigger) do task.spawn(f) end; ok=true end end)
        if not ok and fireproximityprompt then pcall(function() fireproximityprompt(prompt);ok=true end) end
        if not ok then pcall(function() prompt:InputHoldBegin();task.wait(AutoSteal.Duration);prompt:InputHoldEnd() end) end
        AutoSteal.IsStealing=false; data.ready=true; task.wait(0.6)
        if not AutoSteal.IsStealing and AutoSteal.ProgressFill then TweenService:Create(AutoSteal.ProgressFill,TweenInfo.new(0.4),{Size=UDim2.new(0,0,1,0)}):Play() end
        if AutoSteal.ProgressText then AutoSteal.ProgressText.Text="0%" end
    end)
end

startAutoSteal=function()
    if autoStealConn then return end
    autoStealConn=RunService.Heartbeat:Connect(function()
        if AutoSteal.Enabled and not AutoSteal.IsStealing then local p=findNearestPrompt(); if p then executeSteal(p) end end
    end)
end

stopAutoSteal=function()
    if autoStealConn then autoStealConn:Disconnect();autoStealConn=nil end
    AutoSteal.IsStealing=false
    for _,v in pairs(AutoSteal.Data) do if v.ready~=nil then v.ready=true end end
    plotCache={};plotCacheTime={};cachedPrompts={}
end

-- ──────────────────────────────────────────────────────
--  INSTANT RESET
-- ──────────────────────────────────────────────────────
local resetPos=Vector3.new(0.076,99997.35,-0.517); local activeResetClone=nil
local function cleanupReset()
    if activeResetClone then activeResetClone:Destroy();activeResetClone=nil end
    workspace.CurrentCamera.CameraSubject=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
    pcall(function() local hGui=LP.PlayerGui:FindFirstChild("Health");if hGui then hGui.Enabled=true end end)
end
local function doInstantReset()
    local char=LP.Character; local hrp2=char and char:FindFirstChild("HumanoidRootPart"); local hum2=char and char:FindFirstChildOfClass("Humanoid"); if not hrp2 or not hum2 then return end
    hum2:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false); hum2:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false); cleanupReset()
    pcall(function() local hGui=LP.PlayerGui:FindFirstChild("Health");if hGui then hGui.Enabled=false end; local head=char:FindFirstChild("Head");if head then local died=head:FindFirstChild("Died");if died then died.Volume=0 end end end)
    char.Archivable=true; local clone=char:Clone();clone.Name="FakePlayer";clone.Parent=workspace;activeResetClone=clone
    for _,v in ipairs(clone:GetDescendants()) do if v:IsA("LuaSourceContainer") then v:Destroy() elseif v:IsA("BasePart") then v.Anchored=true;v.CanCollide=false end end
    workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable; local oldCamCF=workspace.CurrentCamera.CFrame
    local carpet=LP.Backpack:FindFirstChild("Flying Carpet");if carpet then carpet.Parent=char end
    task.spawn(function() for i=1,10 do if hrp2 and hrp2.Parent then hrp2.CFrame=CFrame.new(resetPos);hrp2.AssemblyLinearVelocity=Vector3.zero end; RunService.PreSimulation:Wait() end; hum2.Health=0 end)
    task.spawn(function() while activeResetClone and LP.Character==char do workspace.CurrentCamera.CFrame=oldCamCF;RunService.RenderStepped:Wait() end; cleanupReset() end)
end
LP.CharacterAdded:Connect(function() task.wait(0.5);cleanupReset() end)

-- ──────────────────────────────────────────────────────
--  ANIMATION PACK
-- ──────────────────────────────────────────────────────
local Anims={idle1="rbxassetid://133806214992291",idle2="rbxassetid://94970088341563",walk="rbxassetid://707897309",run="rbxassetid://707861613",jump="rbxassetid://116936326516985",fall="rbxassetid://116936326516985",climb="rbxassetid://116936326516985",swim="rbxassetid://116936326516985",swimidle="rbxassetid://116936326516985"}
task.spawn(function() pcall(function() ContentProvider:PreloadAsync(Anims) end) end)
local function isPackAnim(id) if not id then return false end; for _,v in pairs(Anims) do if v==id then return true end end; return false end
local function saveOriginalAnims(char) local a=char:FindFirstChild("Animate");if not a then return end; local function g(o) return o and o.AnimationId or nil end; local ids={idle1=g(a.idle and a.idle.Animation1),idle2=g(a.idle and a.idle.Animation2),walk=g(a.walk and a.walk.WalkAnim),run=g(a.run and a.run.RunAnim),jump=g(a.jump and a.jump.JumpAnim),fall=g(a.fall and a.fall.FallAnim),climb=g(a.climb and a.climb.ClimbAnim),swim=g(a.swim and a.swim.Swim),swimidle=g(a.swimidle and a.swimidle.SwimIdle)}; if not isPackAnim(ids.walk) then originalAnims=ids end end
local function applyAnimPack(char) local a=char:FindFirstChild("Animate");if not a then return end; local function s(o,id) if o then o.AnimationId=id end end; s(a.idle and a.idle.Animation1,Anims.idle1);s(a.idle and a.idle.Animation2,Anims.idle2);s(a.walk and a.walk.WalkAnim,Anims.walk);s(a.run and a.run.RunAnim,Anims.run);s(a.jump and a.jump.JumpAnim,Anims.jump);s(a.fall and a.fall.FallAnim,Anims.fall);s(a.climb and a.climb.ClimbAnim,Anims.climb);s(a.swim and a.swim.Swim,Anims.swim);s(a.swimidle and a.swimidle.SwimIdle,Anims.swimidle) end
local function restoreOriginalAnims(char) if not originalAnims then return end; local a=char:FindFirstChild("Animate");if not a then return end; local function s(o,id) if o and id then o.AnimationId=id end end; s(a.idle and a.idle.Animation1,originalAnims.idle1);s(a.idle and a.idle.Animation2,originalAnims.idle2);s(a.walk and a.walk.WalkAnim,originalAnims.walk);s(a.run and a.run.RunAnim,originalAnims.run);s(a.jump and a.jump.JumpAnim,originalAnims.jump);s(a.fall and a.fall.FallAnim,originalAnims.fall);s(a.climb and a.climb.ClimbAnim,originalAnims.climb);s(a.swim and a.swim.Swim,originalAnims.swim);s(a.swimidle and a.swimidle.SwimIdle,originalAnims.swimidle); local hum2=char:FindFirstChildOfClass("Humanoid");if hum2 then for _,t in ipairs(hum2:GetPlayingAnimationTracks()) do t:Stop(0) end;hum2:ChangeState(Enum.HumanoidStateType.Running) end end
local function startAnimToggle() if animHBConn then animHBConn:Disconnect();animHBConn=nil end; local char=LP.Character; if char then saveOriginalAnims(char);applyAnimPack(char); local hum2=char:FindFirstChildOfClass("Humanoid");if hum2 then for _,t in ipairs(hum2:GetPlayingAnimationTracks()) do t:Stop(0) end;hum2:ChangeState(Enum.HumanoidStateType.Running) end end; animHBConn=RunService.Heartbeat:Connect(function() if not State.animEnabled then return end; local c=LP.Character;if c then applyAnimPack(c) end end) end
local function stopAnimToggle() if animHBConn then animHBConn:Disconnect();animHBConn=nil end; local char=LP.Character;if char then restoreOriginalAnims(char) end end

-- ──────────────────────────────────────────────────────
--  PRESETS
-- ──────────────────────────────────────────────────────
local Presets={}; local PRESET_FILE="AnguishPresets.json"; local LAST_PRESET_FILE="AnguishLastPreset.json"; local CONFIG_FILE="AnguishConfig.json"
local function buildPresetSnapshot() return {normalSpeed=State.normalSpeed,carrySpeed=State.carrySpeed,laggerSpeed=State.laggerSpeed,laggerCarrySpeed=State.laggerCarrySpeed,speedType=State.speedType,laggerActive=State.laggerActive,laggerCarryActive=State.laggerCarryActive,stealRadius=AutoSteal.Radius,stealDuration=AutoSteal.Duration,infJump=State.infJumpEnabled,infJumpMode=State.infJumpMode,antiRagdoll=State.antiRagdollEnabled,fpsBoost=State.fpsBoostEnabled,medusaCounter=State.medusaCounterEnabled,batCounter=State.batCounterEnabled,autoSteal=AutoSteal.Enabled,animEnabled=State.animEnabled,autoTpDown=State.autoTpDownEnabled,autoTpDownY=State.autoTpDownY} end
local function savePresetsFile() local ok,e=pcall(function() return HttpService:JSONEncode(Presets) end);if ok then pcall(function() _writefile(PRESET_FILE,e) end) end end
local function loadPresetsFile() local h2=false;pcall(function() h2=_isfile(PRESET_FILE) end);if not h2 then return end; local r;pcall(function() r=_readfile(PRESET_FILE) end);if not r then return end; local ok,d=pcall(function() return HttpService:JSONDecode(r) end);if ok and d then Presets=d end end
local function saveLastPresetName(n) local ok,e=pcall(function() return HttpService:JSONEncode({lastPreset=n}) end);if ok then pcall(function() _writefile(LAST_PRESET_FILE,e) end) end end
local function loadLastPresetName() local h2=false;pcall(function() h2=_isfile(LAST_PRESET_FILE) end);if not h2 then return nil end; local r;pcall(function() r=_readfile(LAST_PRESET_FILE) end);if not r then return nil end; local ok,d=pcall(function() return HttpService:JSONDecode(r) end);if ok and d then return d.lastPreset end;return nil end

-- ── Destroy old GUIs ──
for _,name in pairs({"AgonyHubV1","AgonyHubV2","AnguishHub","VexulHubGUI","VexulDuelsButtons","VexHubV5_2","CursedHub"}) do
    pcall(function() local o=game:GetService("CoreGui"):FindFirstChild(name);if o then o:Destroy() end end)
    pcall(function() local o=LP:WaitForChild("PlayerGui"):FindFirstChild(name);if o then o:Destroy() end end)
end

-- ──────────────────────────────────────────────────────
--  COLORS
-- ──────────────────────────────────────────────────────
local C={bg=Color3.fromRGB(8,8,8),panel=Color3.fromRGB(14,14,14),row=Color3.fromRGB(18,18,18),rowHov=Color3.fromRGB(26,26,26),border=Color3.fromRGB(40,40,40),border2=Color3.fromRGB(60,60,60),header=Color3.fromRGB(10,10,10),accent=Color3.fromRGB(220,220,220),accent2=Color3.fromRGB(160,160,160),dim=Color3.fromRGB(90,90,90),white=Color3.fromRGB(255,255,255),onBg=Color3.fromRGB(55,55,55),offBg=Color3.fromRGB(22,22,22),keyBg=Color3.fromRGB(0,0,0)}

-- ──────────────────────────────────────────────────────
--  GUI
-- ──────────────────────────────────────────────────────
local gui=Instance.new("ScreenGui"); gui.Name="AnguishHub"; gui.ResetOnSpawn=false; gui.DisplayOrder=10; gui.IgnoreGuiInset=true; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.Parent=LP:WaitForChild("PlayerGui")

-- Steal progress bar
local stealBar=Instance.new("Frame",gui); stealBar.Size=UDim2.new(0,280,0,64); stealBar.Position=UDim2.new(0.5,-140,1,-80); stealBar.BackgroundColor3=Color3.fromRGB(0,0,0); stealBar.BorderSizePixel=0; stealBar.ZIndex=100; Instance.new("UICorner",stealBar).CornerRadius=UDim.new(0,10)
local pctLbl=Instance.new("TextLabel",stealBar); pctLbl.Size=UDim2.new(0.42,0,0,28); pctLbl.Position=UDim2.new(0,14,0,7); pctLbl.BackgroundTransparency=1; pctLbl.Text="0%"; pctLbl.TextColor3=C.white; pctLbl.Font=Enum.Font.GothamBlack; pctLbl.TextSize=24; pctLbl.TextXAlignment=Enum.TextXAlignment.Left; pctLbl.ZIndex=101
progressRadLbl=Instance.new("TextLabel",stealBar); progressRadLbl.Size=UDim2.new(0.58,-14,0,28); progressRadLbl.Position=UDim2.new(0.42,0,0,7); progressRadLbl.BackgroundTransparency=1; progressRadLbl.Text="Steal Radius: "..AutoSteal.Radius; progressRadLbl.TextColor3=C.white; progressRadLbl.Font=Enum.Font.GothamBlack; progressRadLbl.TextSize=18; progressRadLbl.TextXAlignment=Enum.TextXAlignment.Right; progressRadLbl.ZIndex=101
local barTrack=Instance.new("Frame",stealBar); barTrack.Size=UDim2.new(1,-28,0,14); barTrack.Position=UDim2.new(0,14,0,40); barTrack.BackgroundColor3=Color3.fromRGB(28,28,28); barTrack.BorderSizePixel=0; barTrack.ZIndex=101; Instance.new("UICorner",barTrack).CornerRadius=UDim.new(1,0)
local barFill=Instance.new("Frame",barTrack); barFill.Size=UDim2.new(0,0,1,0); barFill.BackgroundColor3=C.white; barFill.BorderSizePixel=0; barFill.ZIndex=102; Instance.new("UICorner",barFill).CornerRadius=UDim.new(1,0)
AutoSteal.ProgressFill=barFill; AutoSteal.ProgressText=pctLbl
do local drg,di,ds,sp=false,nil,nil,nil
    stealBar.InputBegan:Connect(function(i) if MobileButtons.Locked then return end; if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drg=true;ds=i.Position;sp=stealBar.Position; i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then drg=false end end) end end)
    stealBar.InputChanged:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then di=i end end)
    UIS.InputChanged:Connect(function(i) if i==di and drg and not MobileButtons.Locked then local dx=i.Position.X-ds.X;local dy=i.Position.Y-ds.Y; stealBar.Position=UDim2.new(sp.X.Scale,sp.X.Offset+dx,sp.Y.Scale,sp.Y.Offset+dy) end end)
end

local closeBtnRef=nil; local miniBtn=nil
local main=Instance.new("Frame",gui); main.Name="Main"; main.Size=UDim2.new(0,272,0,480); main.Position=UDim2.new(0,20,0,20); main.BackgroundColor3=C.bg; main.BorderSizePixel=0; main.Active=true; main.ClipsDescendants=true; Instance.new("UICorner",main).CornerRadius=UDim.new(0,16)
Instance.new("UIStroke",main).Color=C.border2

local function makeMainDraggable(frame)
    local drg,di,ds,sp=false,nil,nil,nil
    frame.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drg=true;ds=i.Position;sp=frame.Position; i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then drg=false end end) end end)
    frame.InputChanged:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then di=i end end)
    UIS.InputChanged:Connect(function(i) if i==di and drg then local dx=i.Position.X-ds.X;local dy=i.Position.Y-ds.Y; frame.Position=UDim2.new(sp.X.Scale,sp.X.Offset+dx,sp.Y.Scale,sp.Y.Offset+dy); if closeBtnRef then closeBtnRef.Position=UDim2.new(sp.X.Scale,sp.X.Offset+dx+272-34,sp.Y.Scale,sp.Y.Offset+dy+13) end end end)
end
makeMainDraggable(main)

local closeBtn=Instance.new("TextButton",gui); closeBtn.Size=UDim2.new(0,26,0,26); closeBtn.BackgroundColor3=Color3.fromRGB(35,35,35); closeBtn.BorderSizePixel=0; closeBtn.Text="X"; closeBtn.TextColor3=Color3.fromRGB(160,160,160); closeBtn.Font=Enum.Font.GothamBlack; closeBtn.TextSize=12; closeBtn.ZIndex=50; Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(1,0); Instance.new("UIStroke",closeBtn).Color=C.border; closeBtnRef=closeBtn
closeBtn.MouseEnter:Connect(function() TweenService:Create(closeBtn,TweenInfo.new(0.12),{BackgroundColor3=Color3.fromRGB(180,40,40),TextColor3=C.white}):Play() end)
closeBtn.MouseLeave:Connect(function() TweenService:Create(closeBtn,TweenInfo.new(0.12),{BackgroundColor3=Color3.fromRGB(40,40,40),TextColor3=Color3.fromRGB(200,200,200)}):Play() end)
closeBtn.MouseButton1Click:Connect(function() main.Visible=false;closeBtn.Visible=false;if miniBtn then miniBtn.Visible=true end end)

miniBtn=Instance.new("TextButton",gui); miniBtn.Name="AnguishMiniButton"; miniBtn.Size=UDim2.new(0,140,0,28); miniBtn.Position=UDim2.new(0,8,0,66); miniBtn.BackgroundColor3=Color3.fromRGB(0,0,0); miniBtn.BorderSizePixel=0; miniBtn.Text="ANGUISH"; miniBtn.TextColor3=C.white; miniBtn.Font=Enum.Font.GothamBlack; miniBtn.TextSize=11; miniBtn.AutoButtonColor=false; miniBtn.Visible=false; miniBtn.ZIndex=50; Instance.new("UICorner",miniBtn).CornerRadius=UDim.new(0,6)
miniBtn.MouseButton1Click:Connect(function() main.Visible=true;closeBtn.Visible=true;miniBtn.Visible=false end)
miniBtn.MouseEnter:Connect(function() TweenService:Create(miniBtn,TweenInfo.new(0.1),{BackgroundColor3=Color3.fromRGB(20,20,20)}):Play() end)
miniBtn.MouseLeave:Connect(function() TweenService:Create(miniBtn,TweenInfo.new(0.1),{BackgroundColor3=Color3.fromRGB(0,0,0)}):Play() end)
do local drg,di,ds,sp=false,nil,nil,nil
    miniBtn.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drg=true;ds=i.Position;sp=miniBtn.Position; i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then drg=false end end) end end)
    miniBtn.InputChanged:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then di=i end end)
    UIS.InputChanged:Connect(function(i) if i==di and drg then local dx=i.Position.X-ds.X;local dy=i.Position.Y-ds.Y; miniBtn.Position=UDim2.new(sp.X.Scale,sp.X.Offset+dx,sp.Y.Scale,sp.Y.Offset+dy) end end)
end

local function updateCloseBtnPos() if main.Visible then local p=main.Position; closeBtn.Position=UDim2.new(p.X.Scale,p.X.Offset+272-34,p.Y.Scale,p.Y.Offset+13) end end
main:GetPropertyChangedSignal("Position"):Connect(updateCloseBtnPos); main:GetPropertyChangedSignal("Visible"):Connect(updateCloseBtnPos)

local header=Instance.new("Frame",main); header.Size=UDim2.new(1,0,0,50); header.BackgroundColor3=C.header; header.BorderSizePixel=0; header.ZIndex=5; Instance.new("UICorner",header).CornerRadius=UDim.new(0,16)
Instance.new("Frame",header).Size=UDim2.new(1,0,0,1); local _hd=header:FindFirstChildOfClass("Frame"); _hd.Position=UDim2.new(0,0,1,-1); _hd.BackgroundColor3=C.border; _hd.BorderSizePixel=0; _hd.ZIndex=6
local titleLbl=Instance.new("TextLabel",header); titleLbl.Size=UDim2.new(1,-50,0,22); titleLbl.Position=UDim2.new(0,14,0.5,-11); titleLbl.BackgroundTransparency=1; titleLbl.Text="ANGUISH"; titleLbl.TextColor3=C.white; titleLbl.Font=Enum.Font.GothamBlack; titleLbl.TextSize=16; titleLbl.TextXAlignment=Enum.TextXAlignment.Left; titleLbl.ZIndex=6

local scroll=Instance.new("ScrollingFrame",main); scroll.Size=UDim2.new(1,0,1,-50); scroll.Position=UDim2.new(0,0,0,50); scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.ScrollBarThickness=2; scroll.ScrollBarImageColor3=C.border2; scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; scroll.CanvasSize=UDim2.new(0,0,0,0); scroll.ZIndex=2
local listLayout=Instance.new("UIListLayout",scroll); listLayout.SortOrder=Enum.SortOrder.LayoutOrder; listLayout.Padding=UDim.new(0,2)
local pad=Instance.new("UIPadding",scroll); pad.PaddingLeft=UDim.new(0,8); pad.PaddingRight=UDim.new(0,8); pad.PaddingTop=UDim.new(0,8); pad.PaddingBottom=UDim.new(0,10)

-- ──────────────────────────────────────────────────────
--  UI BUILDER HELPERS
-- ──────────────────────────────────────────────────────
local lo=0
local function LO() lo=lo+1; return lo end
local function makeGap(px) local f=Instance.new("Frame",scroll);f.Size=UDim2.new(1,0,0,px or 4);f.BackgroundTransparency=1;f.BorderSizePixel=0;f.LayoutOrder=LO() end
local function makeSectionLabel(txt)
    local row=Instance.new("Frame",scroll);row.Size=UDim2.new(1,0,0,22);row.BackgroundTransparency=1;row.BorderSizePixel=0;row.LayoutOrder=LO()
    local lbl=Instance.new("TextLabel",row);lbl.Size=UDim2.new(1,0,1,0);lbl.BackgroundTransparency=1;lbl.Text=txt:upper();lbl.TextColor3=C.dim;lbl.Font=Enum.Font.GothamBold;lbl.TextSize=10;lbl.TextXAlignment=Enum.TextXAlignment.Left
end
local function makeInputRow(label,default,onChange)
    local row=Instance.new("Frame",scroll);row.Size=UDim2.new(1,0,0,34);row.BackgroundColor3=C.row;row.BorderSizePixel=0;row.LayoutOrder=LO();Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local lbl=Instance.new("TextLabel",row);lbl.Size=UDim2.new(0.55,0,1,0);lbl.Position=UDim2.new(0,12,0,0);lbl.BackgroundTransparency=1;lbl.Text=label;lbl.TextColor3=C.accent;lbl.Font=Enum.Font.GothamBold;lbl.TextSize=12;lbl.TextXAlignment=Enum.TextXAlignment.Left;lbl.ZIndex=2
    local box=Instance.new("TextBox",row);box.Size=UDim2.new(0,80,0,26);box.Position=UDim2.new(1,-86,0.5,-13);box.BackgroundColor3=C.keyBg;box.BorderSizePixel=0;box.Text=tostring(default);box.TextColor3=C.accent;box.Font=Enum.Font.GothamBold;box.TextSize=14;box.ClearTextOnFocus=true;box.ZIndex=3
    Instance.new("UICorner",box).CornerRadius=UDim.new(0,6);local bs=Instance.new("UIStroke",box);bs.Color=C.border2;bs.Thickness=1
    box.Focused:Connect(function() TweenService:Create(bs,TweenInfo.new(0.15),{Color=C.accent2}):Play() end)
    box.FocusLost:Connect(function() TweenService:Create(bs,TweenInfo.new(0.15),{Color=C.border2}):Play(); local n=tonumber(box.Text); if n then local v=math.floor(math.clamp(n,0,500));box.Text=tostring(v);if onChange then onChange(tostring(v)) end;task.spawn(function() if saveConfig then pcall(saveConfig) end end) else box.Text=tostring(default) end end)
    row.MouseEnter:Connect(function() TweenService:Create(row,TweenInfo.new(0.1),{BackgroundColor3=C.rowHov}):Play() end)
    row.MouseLeave:Connect(function() TweenService:Create(row,TweenInfo.new(0.1),{BackgroundColor3=C.row}):Play() end)
    return box
end
local function makeStatusRow(label,valTxt)
    local row=Instance.new("Frame",scroll);row.Size=UDim2.new(1,0,0,28);row.BackgroundColor3=C.row;row.BorderSizePixel=0;row.LayoutOrder=LO();Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local lbl=Instance.new("TextLabel",row);lbl.Size=UDim2.new(0.5,0,1,0);lbl.Position=UDim2.new(0,12,0,0);lbl.BackgroundTransparency=1;lbl.Text=label;lbl.TextColor3=C.accent;lbl.Font=Enum.Font.GothamBold;lbl.TextSize=12;lbl.TextXAlignment=Enum.TextXAlignment.Left
    local val=Instance.new("TextLabel",row);val.Size=UDim2.new(0.45,-10,1,0);val.Position=UDim2.new(0.52,0,0,0);val.BackgroundTransparency=1;val.Text=valTxt;val.TextColor3=C.accent2;val.Font=Enum.Font.GothamBlack;val.TextSize=12;val.TextXAlignment=Enum.TextXAlignment.Right
    return val
end
local function makeActionBtn(label,onClick)
    local btn=Instance.new("TextButton",scroll);btn.Size=UDim2.new(1,0,0,30);btn.BackgroundColor3=C.panel;btn.BorderSizePixel=0;btn.LayoutOrder=LO();btn.Text=label;btn.TextColor3=C.white;btn.Font=Enum.Font.GothamBold;btn.TextSize=12
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,6);Instance.new("UIStroke",btn).Color=C.border2
    btn.MouseButton1Click:Connect(function() TweenService:Create(btn,TweenInfo.new(0.08),{BackgroundColor3=C.border2}):Play();task.delay(0.16,function() TweenService:Create(btn,TweenInfo.new(0.12),{BackgroundColor3=C.panel}):Play() end);if onClick then pcall(onClick) end end)
    btn.MouseEnter:Connect(function() TweenService:Create(btn,TweenInfo.new(0.1),{BackgroundColor3=C.rowHov}):Play() end)
    btn.MouseLeave:Connect(function() TweenService:Create(btn,TweenInfo.new(0.1),{BackgroundColor3=C.panel}):Play() end)
    return btn
end
local function makeToggleRow(label,defaultOn,onToggle,keybindStateKey)
    local row=Instance.new("Frame",scroll);row.Size=UDim2.new(1,0,0,30);row.BackgroundColor3=C.row;row.LayoutOrder=LO();Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local lblW=keybindStateKey and 0.40 or 0.60
    local lbl=Instance.new("TextLabel",row);lbl.Size=UDim2.new(lblW,-4,1,0);lbl.Position=UDim2.new(0,10,0,0);lbl.BackgroundTransparency=1;lbl.Text=label;lbl.TextColor3=C.accent;lbl.Font=Enum.Font.GothamBold;lbl.TextSize=11;lbl.TextXAlignment=Enum.TextXAlignment.Left
    local newKeyBtn=nil
    if keybindStateKey then
        local curK=State[keybindStateKey]; local kDisp=(curK and curK~=Enum.KeyCode.Unknown) and curK.Name or "-"
        newKeyBtn=Instance.new("TextButton",row);newKeyBtn.Size=UDim2.new(0,56,0,20);newKeyBtn.Position=UDim2.new(1,-106,0.5,-10);newKeyBtn.BackgroundColor3=C.keyBg;newKeyBtn.BorderSizePixel=0;newKeyBtn.Text=kDisp;newKeyBtn.TextColor3=Color3.fromRGB(200,200,200);newKeyBtn.Font=Enum.Font.GothamBold;newKeyBtn.TextSize=10;newKeyBtn.AutoButtonColor=false;newKeyBtn.ZIndex=7
        Instance.new("UICorner",newKeyBtn).CornerRadius=UDim.new(0,4);local nks=Instance.new("UIStroke",newKeyBtn);nks.Color=Color3.fromRGB(50,50,50);nks.Thickness=1
        local nkL=false;local nkConn=nil
        local function nkStop(key) nkL=false;if nkConn then nkConn:Disconnect();nkConn=nil end; TweenService:Create(nks,TweenInfo.new(0.12),{Color=Color3.fromRGB(50,50,50)}):Play();newKeyBtn.TextColor3=Color3.fromRGB(200,200,200); if key then State[keybindStateKey]=key;newKeyBtn.Text=key.Name;task.spawn(function() if saveConfig then pcall(saveConfig) end end) end end
        newKeyBtn.MouseButton1Click:Connect(function() if nkL then nkStop(nil);return end; nkL=true;newKeyBtn.Text="...";newKeyBtn.TextColor3=C.white;TweenService:Create(nks,TweenInfo.new(0.12),{Color=C.accent}):Play()
            nkConn=UIS.InputBegan:Connect(function(inp,gp) if not nkL then return end; if inp.UserInputType==Enum.UserInputType.Keyboard then if inp.KeyCode==Enum.KeyCode.Escape then nkStop(nil);return end;nkStop(inp.KeyCode) elseif inp.UserInputType==Enum.UserInputType.Gamepad1 then nkStop(inp.KeyCode) end end) end)
    end
    local pillBg=Instance.new("Frame",row);pillBg.Size=UDim2.new(0,40,0,20);pillBg.Position=UDim2.new(1,-46,0.5,-10);pillBg.BackgroundColor3=defaultOn and C.onBg or C.offBg;pillBg.BorderSizePixel=0;pillBg.ZIndex=5;Instance.new("UICorner",pillBg).CornerRadius=UDim.new(1,0)
    local pStroke=Instance.new("UIStroke",pillBg);pStroke.Color=defaultOn and C.accent2 or C.border;pStroke.Thickness=1
    local dot=Instance.new("Frame",pillBg);dot.Size=UDim2.new(0,14,0,14);dot.Position=defaultOn and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7);dot.BackgroundColor3=defaultOn and C.white or C.dim;dot.BorderSizePixel=0;dot.ZIndex=6;Instance.new("UICorner",dot).CornerRadius=UDim.new(1,0)
    local isOn=defaultOn or false
    local function setV(on) isOn=on; TweenService:Create(pillBg,TweenInfo.new(0.2,Enum.EasingStyle.Quad),{BackgroundColor3=on and C.onBg or C.offBg}):Play();TweenService:Create(pStroke,TweenInfo.new(0.2),{Color=on and C.accent2 or C.border}):Play();TweenService:Create(dot,TweenInfo.new(0.2,Enum.EasingStyle.Back),{Position=on and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7),BackgroundColor3=on and C.white or C.dim}):Play() end
    local clk=Instance.new("TextButton",row);clk.Size=UDim2.new(1,0,1,0);clk.BackgroundTransparency=1;clk.Text="";clk.ZIndex=3
    clk.MouseButton1Click:Connect(function() isOn=not isOn;setV(isOn);if onToggle then pcall(onToggle,isOn) end;task.spawn(function() if saveConfig then pcall(saveConfig) end end) end)
    clk.MouseEnter:Connect(function() TweenService:Create(row,TweenInfo.new(0.1),{BackgroundColor3=C.rowHov}):Play() end)
    clk.MouseLeave:Connect(function() TweenService:Create(row,TweenInfo.new(0.1),{BackgroundColor3=C.row}):Play() end)
    return setV,newKeyBtn
end
local function makeDualSelector(opt1,opt2,defaultSel,onChange)
    local wrap=Instance.new("Frame",scroll);wrap.Size=UDim2.new(1,0,0,32);wrap.BackgroundTransparency=1;wrap.BorderSizePixel=0;wrap.LayoutOrder=LO()
    local function makeBtn(txt,xScale,xOff,active) local b=Instance.new("TextButton",wrap);b.Size=UDim2.new(0.5-0.01,0,1,0);b.Position=UDim2.new(xScale,xOff,0,0);b.BackgroundColor3=active and C.onBg or C.offBg;b.BorderSizePixel=0;b.Text=txt;b.TextColor3=active and C.white or C.dim;b.Font=Enum.Font.GothamBold;b.TextSize=12;b.AutoButtonColor=false;b.ZIndex=5;Instance.new("UICorner",b).CornerRadius=UDim.new(0,8);Instance.new("UIStroke",b).Color=C.border2;return b end
    local b1=makeBtn(opt1,0,0,defaultSel==opt1); local b2=makeBtn(opt2,0.5,2,defaultSel==opt2)
    local function upd(sel) b1.BackgroundColor3=sel==opt1 and C.onBg or C.offBg;b1.TextColor3=sel==opt1 and C.white or C.dim;b2.BackgroundColor3=sel==opt2 and C.onBg or C.offBg;b2.TextColor3=sel==opt2 and C.white or C.dim end
    b1.MouseButton1Click:Connect(function() if onChange then onChange(opt1) end;upd(opt1) end)
    b2.MouseButton1Click:Connect(function() if onChange then onChange(opt2) end;upd(opt2) end)
    return upd
end
-- ──────────────────────────────────────────────────────
--  SCROLL CONTENT
-- ──────────────────────────────────────────────────────
makeSectionLabel("Speed")
normalBox      = makeInputRow("Normal Speed",    State.normalSpeed,      function(v) local n=tonumber(v);if n and n>0 then State.normalSpeed=n end end)
carryBox       = makeInputRow("Carry Speed",     State.carrySpeed,       function(v) local n=tonumber(v);if n and n>0 then State.carrySpeed=n end end)
laggerBox      = makeInputRow("Lagger Normal",   State.laggerSpeed,      function(v) local n=tonumber(v);if n and n>0 then State.laggerSpeed=n end end)
laggerCarryBox = makeInputRow("Lagger Carry Spd",State.laggerCarrySpeed, function(v) local n=tonumber(v);if n and n>0 then State.laggerCarrySpeed=n end end)
modeValLbl     = makeStatusRow("Mode","Normal")
makeGap(10)

makeSectionLabel("Combat")
setAutoBat    = makeToggleRow("Auto Bat",false,function(on) State.autoBatToggled=on; if MobileButtons.Buttons.autoBat then MobileButtons.Buttons.autoBat(on) end end,"keyAutoBat")
setBatCounter = makeToggleRow("Bat Counter",false,function(on) State.batCounterEnabled=on; if on then startBatCounter() else stopBatCounter() end end)
makeGap(10)

makeSectionLabel("Mechanics")
radiusBox   = makeInputRow("Grab Radius",AutoSteal.Radius,function(v) local n=tonumber(v);if n and n>=5 then AutoSteal.Radius=math.floor(n);if progressRadLbl then progressRadLbl.Text="Steal Radius: "..AutoSteal.Radius end end end)
setInstaGrab = makeToggleRow("Auto Grab",false,function(on) AutoSteal.Enabled=on; if on then startAutoSteal() else stopAutoSteal() end end)
setInfJump   = makeToggleRow("Infinite Jump",false,function(on) State.infJumpEnabled=on end)
local updateJumpModeUI = makeDualSelector("Manual","Hold","manual",function(sel) State.infJumpMode=sel; task.spawn(function() if saveConfig then pcall(saveConfig) end end) end)
setAutoTpDown = makeToggleRow("Auto TP Down",false,function(on) State.autoTpDownEnabled=on end)
makeInputRow("Y Trigger",State.autoTpDownY,function(v) local n=tonumber(v);if n then State.autoTpDownY=n end end)
setAntiRag    = makeToggleRow("Anti Ragdoll",false,function(on) State.antiRagdollEnabled=on; if on then startAntiRagdoll() else stopAntiRagdoll() end end)
setFps        = makeToggleRow("FPS Boost",false,function(on) State.fpsBoostEnabled=on; if on then pcall(applyFPSBoost) end end)
setMedusaCounter = makeToggleRow("Medusa Counter",false,function(on) State.medusaCounterEnabled=on; if on then setupMedusaCounter(LP.Character) else stopMedusaCounter() end end)
setUnwalkToggle  = makeToggleRow("Unwalk",false,function(on) if on then startUnwalk() else stopUnwalk() end end)
setAnimToggle    = makeToggleRow("Anim Pack",false,function(on) State.animEnabled=on; if on then startAnimToggle() else stopAnimToggle() end end)
makeGap(10)

makeSectionLabel("Teleport / Movement")
setMenuDropBR = makeToggleRow("Drop Brainrot",false,function(on) if on then runDropBrainrot(); task.delay(0.5,function() if setMenuDropBR then setMenuDropBR(false) end; if MobileButtons.Buttons.dropBR then MobileButtons.Buttons.dropBR(false) end end) end end,"keyDropBR")
setMenuTpDown = makeToggleRow("TP to Ground",false,function(on) if on then tpToGround(); task.delay(0.5,function() if setMenuTpDown then setMenuTpDown(false) end; if MobileButtons.Buttons.tpDown then MobileButtons.Buttons.tpDown(false) end end) end end,"keyTpDown")
makeActionBtn("Instant Reset",function() doInstantReset() end)
setAutoLeft  = makeToggleRow("Auto Left",false,function(on) State.autoLeftEnabled=on; if MobileButtons.Buttons.autoLeft then MobileButtons.Buttons.autoLeft(on) end; if on then startAutoLeft() else stopAutoLeft() end end,"keyAutoLeft")
setAutoRight = makeToggleRow("Auto Right",false,function(on) State.autoRightEnabled=on; if MobileButtons.Buttons.autoRight then MobileButtons.Buttons.autoRight(on) end; if on then startAutoRight() else stopAutoRight() end end,"keyAutoRight")
makeGap(10)

makeSectionLabel("Mobile Buttons")
setLockToggle = makeToggleRow("Lock Cubes",true,function(on) MobileButtons.Locked=on end)
setVisToggle  = makeToggleRow("Show Cubes",true,function(on) MobileButtons.Visible=on; for _,c in ipairs(MobileButtons.Containers) do c.Visible=on end end)
makeGap(10)

makeSectionLabel("Presets")
do
    local nameWrap=Instance.new("Frame",scroll);nameWrap.Size=UDim2.new(1,0,0,36);nameWrap.BackgroundTransparency=1;nameWrap.BorderSizePixel=0;nameWrap.LayoutOrder=LO()
    local nBoxWrap=Instance.new("Frame",nameWrap);nBoxWrap.Size=UDim2.new(1,0,0,28);nBoxWrap.Position=UDim2.new(0,0,0,4);nBoxWrap.BackgroundColor3=C.keyBg;nBoxWrap.BorderSizePixel=0;Instance.new("UICorner",nBoxWrap).CornerRadius=UDim.new(0,8)
    local nbs=Instance.new("UIStroke",nBoxWrap);nbs.Color=C.border;nbs.Thickness=1
    presetNameBox=Instance.new("TextBox",nBoxWrap);presetNameBox.Size=UDim2.new(1,-12,1,0);presetNameBox.Position=UDim2.new(0,6,0,0);presetNameBox.BackgroundTransparency=1;presetNameBox.PlaceholderText="Preset name...";presetNameBox.PlaceholderColor3=C.dim;presetNameBox.Text="";presetNameBox.TextColor3=C.white;presetNameBox.Font=Enum.Font.GothamBold;presetNameBox.TextSize=12;presetNameBox.ClearTextOnFocus=false;presetNameBox.ZIndex=9
    presetNameBox.Focused:Connect(function() TweenService:Create(nbs,TweenInfo.new(0.15),{Color=C.accent2}):Play() end)
    presetNameBox.FocusLost:Connect(function() TweenService:Create(nbs,TweenInfo.new(0.15),{Color=C.border}):Play() end)
end
makeActionBtn("+ Save Preset",function()
    local nm=(presetNameBox and presetNameBox.Text:match("^%s*(.-)%s*$")) or ""; if nm=="" then return end
    local found=false; for i,p in ipairs(Presets) do if p.name==nm then Presets[i].data=buildPresetSnapshot();found=true;break end end
    if not found then table.insert(Presets,{name=nm,data=buildPresetSnapshot()}) end
    savePresetsFile(); if presetNameBox then presetNameBox.Text="" end; rebuildPresetList()
end)
do
    local listWrap=Instance.new("Frame",scroll);listWrap.Size=UDim2.new(1,0,0,0);listWrap.AutomaticSize=Enum.AutomaticSize.Y;listWrap.BackgroundTransparency=1;listWrap.BorderSizePixel=0;listWrap.LayoutOrder=LO()
    Instance.new("UIListLayout",listWrap).Padding=UDim.new(0,4)
    local ep=Instance.new("TextLabel",listWrap);ep.Name="EmptyLabel";ep.Size=UDim2.new(1,0,0,24);ep.BackgroundTransparency=1;ep.Text="No presets saved yet.";ep.TextColor3=C.dim;ep.Font=Enum.Font.Gotham;ep.TextSize=11;ep.TextXAlignment=Enum.TextXAlignment.Center;ep.LayoutOrder=1
    presetListFrame=listWrap
end
makeGap(4)
local footerLbl=Instance.new("TextLabel",scroll);footerLbl.Size=UDim2.new(1,0,0,18);footerLbl.BackgroundTransparency=1;footerLbl.LayoutOrder=LO();footerLbl.Text="anguish  ·  v2.0";footerLbl.TextColor3=Color3.fromRGB(45,45,45);footerLbl.Font=Enum.Font.Gotham;footerLbl.TextSize=10;footerLbl.TextXAlignment=Enum.TextXAlignment.Center
-- ──────────────────────────────────────────────────────
--  PRESET REBUILD / APPLY
-- ──────────────────────────────────────────────────────
rebuildPresetList=function()
    if not presetListFrame then return end
    for _,ch in ipairs(presetListFrame:GetChildren()) do if ch.Name~="EmptyLabel" and not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then ch:Destroy() end end
    local ep=presetListFrame:FindFirstChild("EmptyLabel"); if ep then ep.Visible=(#Presets==0) end
    for i,preset in ipairs(Presets) do
        local row=Instance.new("Frame",presetListFrame);row.Name="Preset_"..i;row.Size=UDim2.new(1,0,0,34);row.BackgroundColor3=C.panel;row.BorderSizePixel=0;row.LayoutOrder=i+1
        Instance.new("UICorner",row).CornerRadius=UDim.new(0,10);Instance.new("UIStroke",row).Color=C.border
        local nm=Instance.new("TextLabel",row);nm.Size=UDim2.new(1,-96,1,0);nm.Position=UDim2.new(0,10,0,0);nm.BackgroundTransparency=1;nm.Text=preset.name;nm.TextColor3=C.accent;nm.Font=Enum.Font.GothamBold;nm.TextSize=12;nm.TextXAlignment=Enum.TextXAlignment.Left;nm.TextTruncate=Enum.TextTruncate.AtEnd
        local lb=Instance.new("TextButton",row);lb.Size=UDim2.new(0,42,0,24);lb.Position=UDim2.new(1,-92,0.5,-12);lb.BackgroundColor3=Color3.fromRGB(45,45,45);lb.BorderSizePixel=0;lb.Text="Load";lb.TextColor3=C.white;lb.Font=Enum.Font.GothamBold;lb.TextSize=11;lb.ZIndex=9;Instance.new("UICorner",lb).CornerRadius=UDim.new(0,12)
        lb.MouseButton1Click:Connect(function() applyPreset(preset.data);saveLastPresetName(preset.name);lb.Text="✓";task.delay(1.2,function() if lb and lb.Parent then lb.Text="Load" end end) end)
        local db=Instance.new("TextButton",row);db.Size=UDim2.new(0,32,0,24);db.Position=UDim2.new(1,-44,0.5,-12);db.BackgroundColor3=Color3.fromRGB(25,25,25);db.BorderSizePixel=0;db.Text="✕";db.TextColor3=Color3.fromRGB(140,140,140);db.Font=Enum.Font.GothamBold;db.TextSize=11;db.ZIndex=9;Instance.new("UICorner",db).CornerRadius=UDim.new(0,12);Instance.new("UIStroke",db).Color=C.border
        db.MouseButton1Click:Connect(function() table.remove(Presets,i);savePresetsFile();rebuildPresetList() end)
    end
end

applyPreset=function(data)
    if data.normalSpeed      then State.normalSpeed=data.normalSpeed;      if normalBox      then normalBox.Text=tostring(data.normalSpeed)           end end
    if data.carrySpeed       then State.carrySpeed=data.carrySpeed;        if carryBox       then carryBox.Text=tostring(data.carrySpeed)             end end
    if data.laggerSpeed      then State.laggerSpeed=data.laggerSpeed;      if laggerBox      then laggerBox.Text=tostring(data.laggerSpeed)           end end
    if data.laggerCarrySpeed then State.laggerCarrySpeed=data.laggerCarrySpeed; if laggerCarryBox then laggerCarryBox.Text=tostring(data.laggerCarrySpeed) end end
    if data.stealRadius      then AutoSteal.Radius=data.stealRadius;       if progressRadLbl then progressRadLbl.Text="Steal Radius: "..data.stealRadius end; if radiusBox then radiusBox.Text=tostring(data.stealRadius) end end
    if data.stealDuration    then AutoSteal.Duration=data.stealDuration end
    if data.infJump~=nil     and setInfJump        then State.infJumpEnabled=data.infJump;           setInfJump(data.infJump) end
    if data.infJumpMode      then State.infJumpMode=data.infJumpMode;      updateJumpModeUI(data.infJumpMode) end
    if data.antiRagdoll~=nil and setAntiRag        then State.antiRagdollEnabled=data.antiRagdoll;   setAntiRag(data.antiRagdoll);       if data.antiRagdoll then startAntiRagdoll()  else stopAntiRagdoll()  end end
    if data.fpsBoost~=nil    and setFps            then State.fpsBoostEnabled=data.fpsBoost;         setFps(data.fpsBoost);              if data.fpsBoost    then pcall(applyFPSBoost) end end
    if data.medusaCounter~=nil and setMedusaCounter then State.medusaCounterEnabled=data.medusaCounter; setMedusaCounter(data.medusaCounter); if data.medusaCounter then setupMedusaCounter(LP.Character) else stopMedusaCounter() end end
    if data.batCounter~=nil  and setBatCounter     then State.batCounterEnabled=data.batCounter;     setBatCounter(data.batCounter);     if data.batCounter  then startBatCounter()   else stopBatCounter()   end end
    if data.autoSteal~=nil   and setInstaGrab      then AutoSteal.Enabled=data.autoSteal;            setInstaGrab(data.autoSteal);       if data.autoSteal   then pcall(startAutoSteal) else stopAutoSteal() end end
    if data.animEnabled~=nil and setAnimToggle     then State.animEnabled=data.animEnabled;          setAnimToggle(data.animEnabled);    if data.animEnabled then startAnimToggle()   else stopAnimToggle()   end end
    if data.autoTpDown~=nil  and setAutoTpDown     then State.autoTpDownEnabled=data.autoTpDown;     setAutoTpDown(data.autoTpDown) end
    if data.autoTpDownY      then State.autoTpDownY=data.autoTpDownY end
    if data.speedType        then State.speedType=data.speedType end
    if data.laggerActive~=nil     then State.laggerActive=data.laggerActive end
    if data.laggerCarryActive~=nil then State.laggerCarryActive=data.laggerCarryActive end
    refreshUIToggles()
end
-- ──────────────────────────────────────────────────────
--  MOBILE PANEL
-- ──────────────────────────────────────────────────────
local function createMobilePanel()
    local panel=Instance.new("ScreenGui"); panel.Name="AnguishMobileButtons"; panel.Parent=LP:WaitForChild("PlayerGui"); panel.ResetOnSpawn=false; panel.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    local BTN_W=58; local BTN_H=58; local CORNER=14; local GAP=12
    local COL1_X=-(BTN_W+GAP+BTN_W+10); local COL2_X=-(BTN_W+10); local BASE_Y=0.30
    local ROW_Y={-((BTN_H*4+GAP*3)/2),-((BTN_H*4+GAP*3)/2)+(BTN_H+GAP),-((BTN_H*4+GAP*3)/2)+(BTN_H+GAP)*2,-((BTN_H*4+GAP*3)/2)+(BTN_H+GAP)*3}
    local function makeSepBtn(name,text,defPos,saveKey,cb)
        local cont=Instance.new("Frame"); cont.Name=name; cont.Parent=panel; cont.BackgroundColor3=Color3.fromRGB(0,0,0); cont.BackgroundTransparency=0; cont.BorderSizePixel=0; cont.Size=UDim2.new(0,BTN_W,0,BTN_H); cont.Position=defPos
        Instance.new("UICorner",cont).CornerRadius=UDim.new(0,CORNER)
        local btn=Instance.new("TextButton",cont); btn.Size=UDim2.new(1,0,1,0); btn.BackgroundTransparency=1; btn.BorderSizePixel=0; btn.Font=Enum.Font.GothamBlack; btn.Text=text; btn.TextColor3=C.white; btn.TextSize=12; btn.TextWrapped=true; btn.AutoButtonColor=false
        local function setActive(s) cont.BackgroundColor3=s and C.white or Color3.fromRGB(0,0,0); btn.TextColor3=s and Color3.fromRGB(0,0,0) or C.white end
        btn.MouseButton1Click:Connect(function() if cb then cb(setActive) end end)
        local drg,di,ds,sp2=false,nil,nil,nil
        cont.InputBegan:Connect(function(i) if MobileButtons.Locked then return end; if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drg=true;ds=i.Position;sp2=cont.Position; i.Changed:Connect(function() if i.UserInputState==Enum.UserInputState.End then drg=false end end) end end)
        cont.InputChanged:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then di=i end end)
        UIS.InputChanged:Connect(function(i) if i==di and drg and not MobileButtons.Locked then local dx=i.Position.X-ds.X; local dy=i.Position.Y-ds.Y; cont.Position=UDim2.new(sp2.X.Scale,sp2.X.Offset+dx,sp2.Y.Scale,sp2.Y.Offset+dy) end end)
        local sv=nil; pcall(function() sv=readfile(saveKey) end)
        if sv and sv~="" then local pts={}; for pt in sv:gmatch("[^,]+") do table.insert(pts,pt) end; if #pts>=4 then cont.Position=UDim2.new(tonumber(pts[1]),tonumber(pts[2]),tonumber(pts[3]),tonumber(pts[4])) end end
        local lastS=0; cont:GetPropertyChangedSignal("Position"):Connect(function() if tick()-lastS>0.5 then lastS=tick(); local p=cont.Position; local str=string.format("%.3f,%.1f,%.3f,%.1f",p.X.Scale,p.X.Offset,p.Y.Scale,p.Y.Offset); pcall(function() writefile(saveKey,str) end) end end)
        cont.Visible=MobileButtons.Visible; table.insert(MobileButtons.Containers,cont); return setActive
    end
    local dropSA =makeSepBtn("BtnDropBR",   "DROP\nBR",    UDim2.new(1,COL1_X,BASE_Y,ROW_Y[1]),"AnguishBtn_dropbr.txt",    function(sa) runDropBrainrot(); if setMenuDropBR then setMenuDropBR(true) end; task.delay(0.5,function() if setMenuDropBR then setMenuDropBR(false) end; sa(false) end) end)
    local autoLSA=makeSepBtn("BtnAutoLeft", "AUTO\nLEFT",  UDim2.new(1,COL2_X,BASE_Y,ROW_Y[1]),"AnguishBtn_autoleft.txt",  function(sa) State.autoLeftEnabled=not State.autoLeftEnabled; if setAutoLeft then setAutoLeft(State.autoLeftEnabled) end; if State.autoLeftEnabled then startAutoLeft();sa(true) else stopAutoLeft();sa(false) end end)
    local batSA  =makeSepBtn("BtnAutoBat",  "BAT\nAIMBOT", UDim2.new(1,COL1_X,BASE_Y,ROW_Y[2]),"AnguishBtn_autobat.txt",   function(sa) State.autoBatToggled=not State.autoBatToggled; if setAutoBat then setAutoBat(State.autoBatToggled) end; sa(State.autoBatToggled) end)
    local autoRSA=makeSepBtn("BtnAutoRight","AUTO\nRIGHT", UDim2.new(1,COL2_X,BASE_Y,ROW_Y[2]),"AnguishBtn_autoright.txt", function(sa) State.autoRightEnabled=not State.autoRightEnabled; if setAutoRight then setAutoRight(State.autoRightEnabled) end; if State.autoRightEnabled then startAutoRight();sa(true) else stopAutoRight();sa(false) end end)
    local tpSA   =makeSepBtn("BtnTpDown",   "TP\nDOWN",    UDim2.new(1,COL1_X,BASE_Y,ROW_Y[3]),"AnguishBtn_tpdown.txt",    function(sa) tpToGround(); if setMenuTpDown then setMenuTpDown(true) end; task.delay(0.5,function() if setMenuTpDown then setMenuTpDown(false) end; sa(false) end) end)
    local carrySA=makeSepBtn("BtnCarrySpd", "CARRY\nSPD",  UDim2.new(1,COL2_X,BASE_Y,ROW_Y[3]),"AnguishBtn_carryspd.txt",  function(sa) toggleSpeedType(); sa(State.speedType=="carry") end)
    local lagCSA =makeSepBtn("BtnLaggerCarry","LAGGER\nCARRY",UDim2.new(1,COL1_X,BASE_Y,ROW_Y[4]),"AnguishBtn_laggercarry.txt",function(sa) toggleLaggerCarry(); sa(State.laggerCarryActive) end)
    local lagSA  =makeSepBtn("BtnLaggerMode","LAGGER\nMODE",UDim2.new(1,COL2_X,BASE_Y,ROW_Y[4]),"AnguishBtn_laggermode.txt",function(sa) toggleLagger(); sa(State.laggerActive) end)
    MobileButtons.Buttons={autoLeft=autoLSA,autoRight=autoRSA,autoBat=batSA,carrySpeed=carrySA,lagger=lagSA,dropBR=dropSA,tpDown=tpSA,laggerCarry=lagCSA}
    setSpeedToggleUI=carrySA; setLaggerToggleUI=lagSA; setLaggerCarryUI=lagCSA
    task.spawn(function() task.wait(0.1); batSA(State.autoBatToggled); carrySA(State.speedType=="carry"); lagSA(State.laggerActive); lagCSA(State.laggerCarryActive); autoLSA(State.autoLeftEnabled); autoRSA(State.autoRightEnabled) end)
end
-- ──────────────────────────────────────────────────────
--  ANTI RAGDOLL  (Cash Hub x EclipseX)
-- ──────────────────────────────────────────────────────
startAntiRagdoll=function()
    if #AntiRagdollConns>0 then return end
    local char=LP.Character or LP.CharacterAdded:Wait()
    local humanoid=char:WaitForChild("Humanoid")
    local root=char:WaitForChild("HumanoidRootPart")
    local animator=humanoid:WaitForChild("Animator")
    local maxVelocity=40; local clampVelocity=25; local maxClamp=15
    local lastVelocity=Vector3.new(0,0,0)
    local function IsRagdollState()
        local s=humanoid:GetState()
        return s==Enum.HumanoidStateType.Physics or s==Enum.HumanoidStateType.Ragdoll or s==Enum.HumanoidStateType.FallingDown or s==Enum.HumanoidStateType.GettingUp
    end
    local function CleanRagdollEffects()
        for _,obj in pairs(char:GetDescendants()) do
            if obj:IsA("BallSocketConstraint") or obj:IsA("NoCollisionConstraint") or obj:IsA("HingeConstraint") or (obj:IsA("Attachment") and (obj.Name=="A" or obj.Name=="B")) then obj:Destroy()
            elseif obj:IsA("BodyVelocity") or obj:IsA("BodyPosition") or obj:IsA("BodyGyro") then obj:Destroy()
            elseif obj:IsA("Motor6D") then obj.Enabled=true end
        end
        for _,track in pairs(animator:GetPlayingAnimationTracks()) do
            local n=track.Animation and track.Animation.Name:lower() or ""
            if n:find("rag") or n:find("fall") or n:find("hurt") or n:find("down") then track:Stop(0) end
        end
    end
    local function ReEnableControls()
        pcall(function() require(LP:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls():Enable() end)
        workspace.CurrentCamera.CameraSubject=humanoid
    end
    table.insert(AntiRagdollConns,humanoid.StateChanged:Connect(function()
        if IsRagdollState() then humanoid:ChangeState(Enum.HumanoidStateType.Running);CleanRagdollEffects();workspace.CurrentCamera.CameraSubject=humanoid;ReEnableControls() end
    end))
    table.insert(AntiRagdollConns,RunService.Heartbeat:Connect(function()
        if not State.antiRagdollEnabled then return end
        if IsRagdollState() then
            CleanRagdollEffects()
            local vel=root.AssemblyLinearVelocity
            if (vel-lastVelocity).Magnitude>maxVelocity and vel.Magnitude>clampVelocity then root.AssemblyLinearVelocity=vel.Unit*math.min(vel.Magnitude,maxClamp) end
            lastVelocity=vel
        end
    end))
    table.insert(AntiRagdollConns,char.DescendantAdded:Connect(function() if IsRagdollState() then CleanRagdollEffects() end end))
    table.insert(AntiRagdollConns,LP.CharacterAdded:Connect(function(newChar)
        char=newChar; humanoid=newChar:WaitForChild("Humanoid"); root=newChar:WaitForChild("HumanoidRootPart"); animator=humanoid:WaitForChild("Animator"); lastVelocity=Vector3.new(0,0,0)
        ReEnableControls(); CleanRagdollEffects()
    end))
    ReEnableControls(); CleanRagdollEffects()
end

stopAntiRagdoll=function()
    for _,conn in pairs(AntiRagdollConns) do pcall(function() conn:Disconnect() end) end
    AntiRagdollConns={}
end

-- ──────────────────────────────────────────────────────
--  TP / DROP
-- ──────────────────────────────────────────────────────
local function tpToGround()
    local char=LP.Character; if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart"); if not root then return end
    local rot=root.CFrame.Rotation
    local rp=RaycastParams.new(); rp.FilterType=Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances={char}
    local res=workspace:Raycast(root.Position,Vector3.new(0,-500,0),rp)
    if res then root.CFrame=CFrame.new(res.Position+Vector3.new(0,3,0))*rot else root.CFrame=CFrame.new(root.Position+Vector3.new(0,-20,0))*rot end
end

local function runDropBrainrot()
    if State.dropBrainrotActive then return end
    local char=LP.Character; if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart"); if not root then return end
    State.dropBrainrotActive=true; local t0=tick(); local dc
    dc=RunService.Heartbeat:Connect(function()
        local r=char and char:FindFirstChild("HumanoidRootPart"); if not r then dc:Disconnect();State.dropBrainrotActive=false;return end
        if tick()-t0>=DROP_ASCEND_DURATION then
            dc:Disconnect()
            local rp=RaycastParams.new(); rp.FilterDescendantsInstances={char}; rp.FilterType=Enum.RaycastFilterType.Exclude
            local rr=workspace:Raycast(r.Position,Vector3.new(0,-2000,0),rp)
            if rr then local hum2=char:FindFirstChildOfClass("Humanoid"); local off=(hum2 and hum2.HipHeight or 2)+(r.Size.Y/2); r.CFrame=CFrame.new(r.Position.X,rr.Position.Y+off,r.Position.Z); r.AssemblyLinearVelocity=Vector3.zero end
            State.dropBrainrotActive=false; return
        end
        r.AssemblyLinearVelocity=Vector3.new(r.AssemblyLinearVelocity.X,DROP_ASCEND_SPEED,r.AssemblyLinearVelocity.Z)
    end)
end

-- ──────────────────────────────────────────────────────
--  AUTO LEFT / AUTO RIGHT  (original Agony 2-point)
-- ──────────────────────────────────────────────────────
startAutoLeft=function()
    if Conns.autoLeft then Conns.autoLeft:Disconnect() end; State.autoLeftPhase=1
    Conns.autoLeft=RunService.Heartbeat:Connect(function()
        if not State.autoLeftEnabled then return end
        local char=LP.Character; if not char then return end
        local root=char:FindFirstChild("HumanoidRootPart"); local hum2=char:FindFirstChildOfClass("Humanoid"); if not root or not hum2 then return end
        local spd=getAutoMoveSpeed()
        if State.autoLeftPhase==1 then
            local tgt=Vector3.new(POS_L1.X,root.Position.Y,POS_L1.Z)
            if (tgt-root.Position).Magnitude<1 then State.autoLeftPhase=2; return end
            local d=(POS_L1-root.Position); local mv=Vector3.new(d.X,0,d.Z).Unit; hum2:Move(mv,false); root.AssemblyLinearVelocity=Vector3.new(mv.X*spd,root.AssemblyLinearVelocity.Y,mv.Z*spd)
        elseif State.autoLeftPhase==2 then
            local tgt=Vector3.new(POS_L2.X,root.Position.Y,POS_L2.Z)
            if (tgt-root.Position).Magnitude<1 then
                hum2:Move(Vector3.zero,false); root.AssemblyLinearVelocity=Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
                State.autoLeftEnabled=false; if Conns.autoLeft then Conns.autoLeft:Disconnect();Conns.autoLeft=nil end; State.autoLeftPhase=1
                if setAutoLeft then setAutoLeft(false) end; if MobileButtons.Buttons.autoLeft then MobileButtons.Buttons.autoLeft(false) end; return
            end
            local d=(POS_L2-root.Position); local mv=Vector3.new(d.X,0,d.Z).Unit; hum2:Move(mv,false); root.AssemblyLinearVelocity=Vector3.new(mv.X*spd,root.AssemblyLinearVelocity.Y,mv.Z*spd)
        end
    end)
end
stopAutoLeft=function()
    if Conns.autoLeft then Conns.autoLeft:Disconnect();Conns.autoLeft=nil end; State.autoLeftPhase=1
    local char=LP.Character; if char then local hum2=char:FindFirstChildOfClass("Humanoid"); if hum2 then hum2:Move(Vector3.zero,false) end end
    if MobileButtons.Buttons.autoLeft then MobileButtons.Buttons.autoLeft(false) end
end

startAutoRight=function()
    if Conns.autoRight then Conns.autoRight:Disconnect() end; State.autoRightPhase=1
    Conns.autoRight=RunService.Heartbeat:Connect(function()
        if not State.autoRightEnabled then return end
        local char=LP.Character; if not char then return end
        local root=char:FindFirstChild("HumanoidRootPart"); local hum2=char:FindFirstChildOfClass("Humanoid"); if not root or not hum2 then return end
        local spd=getAutoMoveSpeed()
        if State.autoRightPhase==1 then
            local tgt=Vector3.new(POS_R1.X,root.Position.Y,POS_R1.Z)
            if (tgt-root.Position).Magnitude<1 then State.autoRightPhase=2; return end
            local d=(POS_R1-root.Position); local mv=Vector3.new(d.X,0,d.Z).Unit; hum2:Move(mv,false); root.AssemblyLinearVelocity=Vector3.new(mv.X*spd,root.AssemblyLinearVelocity.Y,mv.Z*spd)
        elseif State.autoRightPhase==2 then
            local tgt=Vector3.new(POS_R2.X,root.Position.Y,POS_R2.Z)
            if (tgt-root.Position).Magnitude<1 then
                hum2:Move(Vector3.zero,false); root.AssemblyLinearVelocity=Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
                State.autoRightEnabled=false; if Conns.autoRight then Conns.autoRight:Disconnect();Conns.autoRight=nil end; State.autoRightPhase=1
                if setAutoRight then setAutoRight(false) end; if MobileButtons.Buttons.autoRight then MobileButtons.Buttons.autoRight(false) end; return
            end
            local d=(POS_R2-root.Position); local mv=Vector3.new(d.X,0,d.Z).Unit; hum2:Move(mv,false); root.AssemblyLinearVelocity=Vector3.new(mv.X*spd,root.AssemblyLinearVelocity.Y,mv.Z*spd)
        end
    end)
end
stopAutoRight=function()
    if Conns.autoRight then Conns.autoRight:Disconnect();Conns.autoRight=nil end; State.autoRightPhase=1
    local char=LP.Character; if char then local hum2=char:FindFirstChildOfClass("Humanoid"); if hum2 then hum2:Move(Vector3.zero,false) end end
    if MobileButtons.Buttons.autoRight then MobileButtons.Buttons.autoRight(false) end
end
-- ──────────────────────────────────────────────────────
--  MEDUSA COUNTER
-- ──────────────────────────────────────────────────────
local function findMedusa()
    local char=LP.Character; if not char then return nil end
    for _,t in ipairs(char:GetChildren()) do if t:IsA("Tool") then local n=t.Name:lower(); if n:find("medusa") or n:find("head") or n:find("stone") then return t end end end
    local bp=LP:FindFirstChild("Backpack"); if bp then for _,t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then local n=t.Name:lower(); if n:find("medusa") or n:find("head") or n:find("stone") then return t end end end end
    return nil
end
local function useMedusaCounter()
    if State.medusaDebounce then return end; if tick()-State.medusaLastUsed<MEDUSA_COOLDOWN then return end
    local char=LP.Character; if not char then return end; State.medusaDebounce=true
    local med=findMedusa(); if not med then State.medusaDebounce=false; return end
    if med.Parent~=char then local hum2=char:FindFirstChildOfClass("Humanoid"); if hum2 then hum2:EquipTool(med) end end
    pcall(function() med:Activate() end); State.medusaLastUsed=tick(); State.medusaDebounce=false
end
local function onAnchorChanged(part) return part:GetPropertyChangedSignal("Anchored"):Connect(function() if part.Anchored and part.Transparency==1 then useMedusaCounter() end end) end
setupMedusaCounter=function(char)
    stopMedusaCounter(); if not char then return end
    for _,p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") then table.insert(Conns.anchor,onAnchorChanged(p)) end end
    table.insert(Conns.anchor,char.DescendantAdded:Connect(function(p) if p:IsA("BasePart") then table.insert(Conns.anchor,onAnchorChanged(p)) end end))
end
stopMedusaCounter=function() for _,c in pairs(Conns.anchor) do pcall(function() c:Disconnect() end) end; Conns.anchor={} end

-- ──────────────────────────────────────────────────────
--  FPS BOOST
-- ──────────────────────────────────────────────────────
applyFPSBoost=function()
    pcall(function() setfpscap(999999999) end)
    local function pO(v) pcall(function()
        if v:IsA("Model") then v.LevelOfDetail=Enum.ModelLevelOfDetail.Disabled; v.ModelStreamingMode=Enum.ModelStreamingMode.Nonatomic
        elseif v:IsA("MeshPart") then v.CastShadow=false; v.DoubleSided=false; v.RenderFidelity=Enum.RenderFidelity.Performance
        elseif v:IsA("BasePart") then v.CastShadow=false; v.Material=Enum.Material.Plastic; v.Reflectance=0
        elseif v:IsA("Decal") or v:IsA("Texture") then v.Transparency=1
        elseif v:IsA("SpecialMesh") then v.TextureId=""
        elseif v:IsA("Fire") or v:IsA("SpotLight") or v:IsA("Smoke") or v:IsA("Sparkles") or v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then v.Enabled=false
        elseif v:IsA("SurfaceAppearance") or v:IsA("MaterialVariant") then v:Destroy()
        elseif v:IsA("Attachment") then v.Visible=false end
    end) end
    for _,v in pairs(workspace:GetDescendants()) do pO(v) end
    pcall(function()
        local L=game:GetService("Lighting")
        for _,v in pairs(L:GetDescendants()) do pcall(function() if v:IsA("Sky") or v:IsA("Atmosphere") or v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("Clouds") or v:IsA("PostEffect") or v:IsA("ColorCorrectionEffect") then v:Destroy() end end) end
        pcall(function() sethiddenproperty(L,"Technology",Enum.Technology.Legacy) end)
        L.GlobalShadows=false; L.FogEnd=9e9; L.Brightness=0
        local ter=workspace:FindFirstChildOfClass("Terrain")
        if ter then pcall(function() sethiddenproperty(ter,"Decoration",false) end); ter.WaterReflectance=0; ter.WaterTransparency=0.7; ter.WaterWaveSize=0; ter.WaterWaveSpeed=0 end
    end)
    workspace.DescendantAdded:Connect(function(v) if State.fpsBoostEnabled then task.spawn(pO,v) end end)
end

-- ──────────────────────────────────────────────────────
--  UNWALK
-- ──────────────────────────────────────────────────────
startUnwalk=function()
    if State.unwalkEnabled then return end; State.unwalkEnabled=true
    local c=LP.Character; if not c then return end
    local hum2=c:FindFirstChildOfClass("Humanoid"); if hum2 then for _,t in ipairs(hum2:GetPlayingAnimationTracks()) do t:Stop() end end
    local anim=c:FindFirstChild("Animate"); if anim then savedAnimate=anim:Clone(); anim:Destroy() end
end
stopUnwalk=function()
    if not State.unwalkEnabled then return end; State.unwalkEnabled=false
    local c=LP.Character; if c and savedAnimate then savedAnimate.Parent=c; savedAnimate.Disabled=false; savedAnimate=nil end
    task.spawn(function() task.wait(0.15); local char=LP.Character; if not char then return end; if State.animEnabled then saveOriginalAnims(char); applyAnimPack(char) else restoreOriginalAnims(char) end end)
end

-- ──────────────────────────────────────────────────────
--  BAT AIMBOT
-- ──────────────────────────────────────────────────────
local function findAnyTool()
    local c=LP.Character; if c then for _,v in ipairs(c:GetChildren()) do if v:IsA("Tool") then return v end end end
    local bp=LP:FindFirstChildOfClass("Backpack"); if bp then for _,v in ipairs(bp:GetChildren()) do if v:IsA("Tool") then return v end end end
    return nil
end
local function getClosestPlayer()
    if not hrp then return nil,math.huge end; local cp,cd=nil,math.huge
    for _,p in pairs(Players:GetPlayers()) do if p~=LP and p.Character then local tr=p.Character:FindFirstChild("HumanoidRootPart"); if tr then local d=(hrp.Position-tr.Position).Magnitude; if d<cd then cd=d;cp=p end end end end
    return cp,cd
end
local function tryHitBat()
    if State.hittingCooldown then return end; State.hittingCooldown=true
    pcall(function()
        local char=LP.Character; if not char then return end
        local tool=findAnyTool(); if tool then
            if tool.Parent~=char then local hum2=char:FindFirstChildOfClass("Humanoid"); if hum2 then pcall(function() hum2:EquipTool(tool) end) end end
            local remote=tool:FindFirstChildOfClass("RemoteEvent")
            if remote then pcall(function() remote:FireServer() end) else pcall(function() tool:Activate() end) end
        end
    end)
    task.delay(SWING_COOLDOWN,function() State.hittingCooldown=false end)
end
RunService.Heartbeat:Connect(function()
    if not(State.autoBatToggled and h and hrp) then return end
    local target,dist=getClosestPlayer()
    if target and target.Character then
        local tr=target.Character:FindFirstChild("HumanoidRootPart")
        if tr then
            local tVel=tr.AssemblyLinearVelocity or tr.Velocity or Vector3.zero
            local predTime=math.clamp((hrp.Position-tr.Position).Magnitude/VYSE_AIMBOT_SPEED,0,0.4)
            local fp=tr.Position+tVel*predTime+tr.CFrame.LookVector*2
            local dir=(fp-hrp.Position).Unit
            hrp.AssemblyLinearVelocity=Vector3.new(dir.X*VYSE_AIMBOT_SPEED,dir.Y*VYSE_AIMBOT_SPEED,dir.Z*VYSE_AIMBOT_SPEED)
            if dist<=VYSE_HIT_DIST then tryHitBat() end
        end
    end
end)

-- ──────────────────────────────────────────────────────
--  BAT COUNTER
-- ──────────────────────────────────────────────────────
local BAT_SLAP_LIST={"Bat","Slap","Iron Slap","Gold Slap","Diamond Slap","Emerald Slap","Ruby Slap","Dark Matter Slap","Flame Slap","Nuclear Slap","Galaxy Slap","Glitched Slap"}
local function findBatForCounter()
    local c=LP.Character; if not c then return nil end; local bp=LP:FindFirstChildOfClass("Backpack")
    for _,n in ipairs(BAT_SLAP_LIST) do local t=c:FindFirstChild(n) or (bp and bp:FindFirstChild(n)); if t then return t end end
    for _,ch in ipairs(c:GetChildren()) do if ch:IsA("Tool") and ch.Name:lower():find("bat") then return ch end end
    if bp then for _,ch in ipairs(bp:GetChildren()) do if ch:IsA("Tool") and ch.Name:lower():find("bat") then return ch end end end
    return nil
end
local function swingBatForCounter(bat,char)
    local hum2=char:FindFirstChildOfClass("Humanoid")
    if bat.Parent~=char then if hum2 then pcall(function() hum2:EquipTool(bat) end) end; task.wait(0.05) end
    local remote=bat:FindFirstChildOfClass("RemoteEvent") or bat:FindFirstChildOfClass("RemoteFunction")
    if remote and remote:IsA("RemoteEvent") then pcall(function() remote:FireServer() end); task.wait(0.15); pcall(function() remote:FireServer() end)
    else pcall(function() bat:Activate() end); task.wait(0.15); pcall(function() bat:Activate() end) end
end
startBatCounter=function()
    if Conns.batCounter then return end
    Conns.batCounter=RunService.Heartbeat:Connect(function()
        if not State.batCounterEnabled or State.batCounterDebounce then return end
        local char=LP.Character; if not char then return end
        local hum2=char:FindFirstChildOfClass("Humanoid"); if not hum2 then return end
        local st=hum2:GetState()
        if st==Enum.HumanoidStateType.Physics or st==Enum.HumanoidStateType.Ragdoll or st==Enum.HumanoidStateType.FallingDown then
            State.batCounterDebounce=true
            task.spawn(function() local bat=findBatForCounter(); if bat then swingBatForCounter(bat,char) end; task.wait(0.5); State.batCounterDebounce=false end)
        end
    end)
end
stopBatCounter=function()
    if Conns.batCounter then Conns.batCounter:Disconnect(); Conns.batCounter=nil end
    State.batCounterDebounce=false
end
-- ──────────────────────────────────────────────────────
--  SAVE / LOAD CONFIG
-- ──────────────────────────────────────────────────────
saveConfig=function()
    local cfg={
        normalSpeed=State.normalSpeed, carrySpeed=State.carrySpeed,
        laggerSpeed=State.laggerSpeed, laggerCarrySpeed=State.laggerCarrySpeed,
        speedType=State.speedType, laggerActive=State.laggerActive, laggerCarryActive=State.laggerCarryActive,
        stealRadius=AutoSteal.Radius, stealDuration=AutoSteal.Duration,
        infJump=State.infJumpEnabled, infJumpMode=State.infJumpMode,
        antiRagdoll=State.antiRagdollEnabled, fpsBoost=State.fpsBoostEnabled,
        medusaCounter=State.medusaCounterEnabled, batCounter=State.batCounterEnabled,
        autoStealEnabled=AutoSteal.Enabled, animEnabled=State.animEnabled,
        autoTpDown=State.autoTpDownEnabled, autoTpDownY=State.autoTpDownY,
        mobileLocked=MobileButtons.Locked, mobileVisible=MobileButtons.Visible,
        keyAutoLeft=State.keyAutoLeft.Name, keyAutoRight=State.keyAutoRight.Name,
        keyDropBR=State.keyDropBR.Name,    keyTpDown=State.keyTpDown.Name,
        keyAutoBat=State.keyAutoBat.Name,  keyGuiHide=State.keyGuiHide.Name,
    }
    local ok,enc=pcall(function() return HttpService:JSONEncode(cfg) end)
    if ok then pcall(function() _writefile(CONFIG_FILE,enc) end) end
end

loadConfig=function()
    local has=false; pcall(function() has=_isfile(CONFIG_FILE) end); if not has then return end
    local raw; pcall(function() raw=_readfile(CONFIG_FILE) end); if not raw then return end
    local ok,cfg=pcall(function() return HttpService:JSONDecode(raw) end); if not ok or not cfg then return end
    if cfg.normalSpeed      then State.normalSpeed=cfg.normalSpeed;           if normalBox      then normalBox.Text=tostring(cfg.normalSpeed)           end end
    if cfg.carrySpeed       then State.carrySpeed=cfg.carrySpeed;             if carryBox       then carryBox.Text=tostring(cfg.carrySpeed)             end end
    if cfg.laggerSpeed      then State.laggerSpeed=cfg.laggerSpeed;           if laggerBox      then laggerBox.Text=tostring(cfg.laggerSpeed)           end end
    if cfg.laggerCarrySpeed then State.laggerCarrySpeed=cfg.laggerCarrySpeed; if laggerCarryBox then laggerCarryBox.Text=tostring(cfg.laggerCarrySpeed) end end
    if cfg.speedType=="normal" or cfg.speedType=="carry" then State.speedType=cfg.speedType end
    if type(cfg.laggerActive)=="boolean"      then State.laggerActive=cfg.laggerActive end
    if type(cfg.laggerCarryActive)=="boolean" then State.laggerCarryActive=cfg.laggerCarryActive end
    if cfg.stealRadius   then AutoSteal.Radius=cfg.stealRadius;   if progressRadLbl then progressRadLbl.Text="Steal Radius: "..cfg.stealRadius end; if radiusBox then radiusBox.Text=tostring(cfg.stealRadius) end end
    if cfg.stealDuration then AutoSteal.Duration=cfg.stealDuration end
    if cfg.infJump       then State.infJumpEnabled=true;     if setInfJump    then setInfJump(true)    end end
    if cfg.infJumpMode=="manual" or cfg.infJumpMode=="hold" then State.infJumpMode=cfg.infJumpMode; updateJumpModeUI(cfg.infJumpMode) end
    if cfg.autoTpDown    then State.autoTpDownEnabled=true;  if setAutoTpDown then setAutoTpDown(true) end end
    if cfg.autoTpDownY   then State.autoTpDownY=cfg.autoTpDownY end
    if cfg.antiRagdoll   then State.antiRagdollEnabled=true; if setAntiRag    then setAntiRag(true)    end; startAntiRagdoll() end
    if cfg.fpsBoost      then State.fpsBoostEnabled=true;    if setFps        then setFps(true)        end; pcall(applyFPSBoost) end
    if cfg.medusaCounter then State.medusaCounterEnabled=true; if setMedusaCounter then setMedusaCounter(true) end; setupMedusaCounter(LP.Character) end
    if cfg.batCounter    then State.batCounterEnabled=true;  if setBatCounter then setBatCounter(true) end; startBatCounter() end
    if cfg.autoStealEnabled then AutoSteal.Enabled=true;     if setInstaGrab  then setInstaGrab(true)  end; pcall(startAutoSteal) end
    if cfg.animEnabled   then State.animEnabled=true;        if setAnimToggle then setAnimToggle(true)  end; startAnimToggle() end
    if cfg.mobileLocked~=nil  then MobileButtons.Locked=cfg.mobileLocked;   if setLockToggle then setLockToggle(cfg.mobileLocked)  end end
    if cfg.mobileVisible~=nil then MobileButtons.Visible=cfg.mobileVisible; if setVisToggle  then setVisToggle(cfg.mobileVisible)  end; for _,c in ipairs(MobileButtons.Containers) do c.Visible=cfg.mobileVisible end end
    local function loadKey(cf,sk)
        if cfg[cf] and type(cfg[cf])=="string" then
            local ok2,kc=pcall(function() return Enum.KeyCode[cfg[cf]] end)
            if ok2 and kc then State[sk]=kc end
        end
    end
    loadKey("keyAutoLeft","keyAutoLeft"); loadKey("keyAutoRight","keyAutoRight")
    loadKey("keyDropBR","keyDropBR");     loadKey("keyTpDown","keyTpDown")
    loadKey("keyAutoBat","keyAutoBat");   loadKey("keyGuiHide","keyGuiHide")
    task.spawn(function()
        task.wait(0.6)
        if MobileButtons.Buttons.autoBat     then MobileButtons.Buttons.autoBat(State.autoBatToggled)       end
        if MobileButtons.Buttons.carrySpeed  then MobileButtons.Buttons.carrySpeed(State.speedType=="carry") end
        if MobileButtons.Buttons.lagger      then MobileButtons.Buttons.lagger(State.laggerActive)          end
        if MobileButtons.Buttons.laggerCarry then MobileButtons.Buttons.laggerCarry(State.laggerCarryActive) end
        if MobileButtons.Buttons.autoLeft    then MobileButtons.Buttons.autoLeft(State.autoLeftEnabled)      end
        if MobileButtons.Buttons.autoRight   then MobileButtons.Buttons.autoRight(State.autoRightEnabled)    end
        if State.laggerActive or State.laggerCarryActive then startAutoSteal() end
        if State.autoLeftEnabled  then startAutoLeft()  end
        if State.autoRightEnabled then startAutoRight() end
    end)
    refreshUIToggles()
end

-- ──────────────────────────────────────────────────────
--  CHARACTER SETUP
-- ──────────────────────────────────────────────────────
local function setupChar(char)
    task.wait(0.1); originalAnims=nil
    h=char:WaitForChild("Humanoid",5); hrp=char:WaitForChild("HumanoidRootPart",5)
    if not h or not hrp then return end
    local head=char:FindFirstChild("Head")
    if head then
        local old=head:FindFirstChild("SpeedBillboard"); if old then old:Destroy() end
        local bb=Instance.new("BillboardGui",head); bb.Name="SpeedBillboard"; bb.Size=UDim2.new(0,140,0,25); bb.StudsOffset=Vector3.new(0,3,0); bb.AlwaysOnTop=true
        speedLbl=Instance.new("TextLabel",bb); speedLbl.Size=UDim2.new(1,0,1,0); speedLbl.BackgroundTransparency=1
        speedLbl.TextColor3=C.accent2; speedLbl.Font=Enum.Font.GothamBold; speedLbl.TextScaled=true; speedLbl.TextStrokeTransparency=0
    end
    if State.antiRagdollEnabled then stopAntiRagdoll(); task.wait(0.5); startAntiRagdoll() end
    if State.medusaCounterEnabled then setupMedusaCounter(char) end
    if State.batCounterEnabled then task.wait(0.3); startBatCounter() end
    if State.animEnabled then task.wait(0.3); saveOriginalAnims(char); applyAnimPack(char) end
    if State.unwalkEnabled then State.unwalkEnabled=false; task.wait(0.3); startUnwalk() end
end
LP.CharacterAdded:Connect(setupChar)
if LP.Character then task.spawn(function() setupChar(LP.Character) end) end

-- ──────────────────────────────────────────────────────
--  GAME LOOPS
-- ──────────────────────────────────────────────────────
RunService.Stepped:Connect(function()
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=LP and p.Character then
            for _,part in ipairs(p.Character:GetChildren()) do if part:IsA("BasePart") then part.CanCollide=false end end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not State.infJumpEnabled and not State.autoTpDownEnabled then return end
    local char=LP.Character; if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart"); if not root then return end
    if State.infJumpEnabled then
        local hum2=char:FindFirstChildOfClass("Humanoid")
        if State.infJumpMode=="hold" then
            local jumpHeld=UIS:IsKeyDown(Enum.KeyCode.Space) or (hum2 and hum2.Jump==true)
            if jumpHeld and root.Velocity.Y<30 then root.Velocity=Vector3.new(root.Velocity.X,55,root.Velocity.Z) end
        end
        if root.Velocity.Y<-120 then root.Velocity=Vector3.new(root.Velocity.X,-120,root.Velocity.Z) end
    end
    if State.autoTpDownEnabled then
        if root.Position.Y>=State.autoTpDownY then
            local rot=root.CFrame.Rotation; root.CFrame=CFrame.new(root.Position.X,-8.80,root.Position.Z)*rot
        end
    end
end)

UIS.JumpRequest:Connect(function()
    if not State.infJumpEnabled or State.infJumpMode~="manual" then return end
    local char=LP.Character; if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart"); if root then root.Velocity=Vector3.new(root.Velocity.X,55,root.Velocity.Z) end
end)

RunService.RenderStepped:Connect(function()
    if not(h and hrp) then return end
    if State.autoLeftEnabled or State.autoRightEnabled then
        if speedLbl then speedLbl.Text="Speed: "..string.format("%.1f",Vector3.new(hrp.Velocity.X,0,hrp.Velocity.Z).Magnitude) end
        return
    end
    local md=h.MoveDirection; local spd=getCurrentSpeed(); local velY=hrp.Velocity.Y
    if md.Magnitude>0 then
        State.lastMoveDir=md; hrp.Velocity=Vector3.new(md.X*spd,velY,md.Z*spd)
    elseif State.antiRagdollEnabled and State.lastMoveDir.Magnitude>0 then
        local anyHeld=false
        for k in pairs(MOVE_KEYS) do if UIS:IsKeyDown(k) then anyHeld=true; break end end
        if anyHeld then hrp.Velocity=Vector3.new(State.lastMoveDir.X*spd,velY,State.lastMoveDir.Z*spd) end
    end
    if speedLbl then speedLbl.Text="Speed: "..string.format("%.1f",Vector3.new(hrp.Velocity.X,0,hrp.Velocity.Z).Magnitude) end
end)

task.spawn(function()
    while task.wait(0.5) do
        pcall(function() if progressRadLbl then progressRadLbl.Text="Steal Radius: "..AutoSteal.Radius end end)
    end
end)

-- ──────────────────────────────────────────────────────
--  KEYBINDS
-- ──────────────────────────────────────────────────────
local function handleKeybind(kc)
    if State.keyAutoLeft~=Enum.KeyCode.Unknown and kc==State.keyAutoLeft then
        State.autoLeftEnabled=not State.autoLeftEnabled
        if setAutoLeft then setAutoLeft(State.autoLeftEnabled) end
        if MobileButtons.Buttons.autoLeft then MobileButtons.Buttons.autoLeft(State.autoLeftEnabled) end
        if State.autoLeftEnabled then startAutoLeft() else stopAutoLeft() end
    end
    if State.keyAutoRight~=Enum.KeyCode.Unknown and kc==State.keyAutoRight then
        State.autoRightEnabled=not State.autoRightEnabled
        if setAutoRight then setAutoRight(State.autoRightEnabled) end
        if MobileButtons.Buttons.autoRight then MobileButtons.Buttons.autoRight(State.autoRightEnabled) end
        if State.autoRightEnabled then startAutoRight() else stopAutoRight() end
    end
    if State.keyDropBR~=Enum.KeyCode.Unknown and kc==State.keyDropBR then
        runDropBrainrot()
        if setMenuDropBR then setMenuDropBR(true) end; if MobileButtons.Buttons.dropBR then MobileButtons.Buttons.dropBR(true) end
        task.delay(0.5,function() if setMenuDropBR then setMenuDropBR(false) end; if MobileButtons.Buttons.dropBR then MobileButtons.Buttons.dropBR(false) end end)
    end
    if State.keyTpDown~=Enum.KeyCode.Unknown and kc==State.keyTpDown then
        tpToGround()
        if setMenuTpDown then setMenuTpDown(true) end; if MobileButtons.Buttons.tpDown then MobileButtons.Buttons.tpDown(true) end
        task.delay(0.5,function() if setMenuTpDown then setMenuTpDown(false) end; if MobileButtons.Buttons.tpDown then MobileButtons.Buttons.tpDown(false) end end)
    end
    if State.keyAutoBat~=Enum.KeyCode.Unknown and kc==State.keyAutoBat then
        State.autoBatToggled=not State.autoBatToggled
        if setAutoBat then setAutoBat(State.autoBatToggled) end
        if MobileButtons.Buttons.autoBat then MobileButtons.Buttons.autoBat(State.autoBatToggled) end
    end
    if State.keyGuiHide~=Enum.KeyCode.Unknown and kc==State.keyGuiHide then
        State.guiVisible=not State.guiVisible; main.Visible=State.guiVisible; closeBtn.Visible=State.guiVisible
        if not State.guiVisible then if miniBtn then miniBtn.Visible=true end else if miniBtn then miniBtn.Visible=false end end
    end
end

UIS.InputBegan:Connect(function(inp,gp)
    if gp then return end
    if inp.UserInputType==Enum.UserInputType.Keyboard or inp.UserInputType==Enum.UserInputType.Gamepad1 then
        handleKeybind(inp.KeyCode)
    end
end)

-- ──────────────────────────────────────────────────────
--  INIT
-- ──────────────────────────────────────────────────────
task.spawn(function() task.wait(0.5); createMobilePanel() end)
loadPresetsFile(); rebuildPresetList(); loadConfig()
task.spawn(function()
    task.wait(0.6)
    local lastPreset=loadLastPresetName()
    if lastPreset and lastPreset~="" then
        for _,preset in ipairs(Presets) do
            if preset.name==lastPreset then applyPreset(preset.data); print("[Anguish v2.0] Auto-loaded preset: "..lastPreset); break end
        end
    end
end)
task.delay(1,function() pcall(saveConfig) end)
print("[Anguish v2.0] Loaded — Cash Hub x EclipseX Anti Ragdoll")