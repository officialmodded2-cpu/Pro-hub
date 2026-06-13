-- ☄️ ASTEROID HUB FINAL (REWRITTEN - CORRECT TEAM CHECK + FAST MELEE)

repeat task.wait() until game:IsLoaded()

-------------------------------------------------
-- LOAD UI
-------------------------------------------------

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "Asteroid Hub ☄️",
    LoadingTitle = "Asteroid Hub",
    LoadingSubtitle = "Combat Enhancement Suite",
    ConfigurationSaving = {Enabled = false}
})

-------------------------------------------------
-- SERVICES
-------------------------------------------------

local rs = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lplr = players.LocalPlayer
local camera = workspace.CurrentCamera

-------------------------------------------------
-- MODULES
-------------------------------------------------

local enums = require(rs.Modules.EnumLibrary)
local fighter = require(lplr.PlayerScripts.Controllers.FighterController)
local Items = require(rs.Modules.ItemLibrary).Items

-------------------------------------------------
-- TABS
-------------------------------------------------

local CombatTab = Window:CreateTab("☄️ Combat")
local TPacksTab = Window:CreateTab("🛰️ TP Packs")
local MeleeTab = Window:CreateTab("⚔️ Melee")
local ControlsTab = Window:CreateTab("🎮 Controls")
local InfoTab = Window:CreateTab("📘 Info")

-------------------------------------------------
-- SETTINGS
-------------------------------------------------

local Settings = {
    Aim = false,
    RapidFire = false,
    VisibilityCheck = false,
    AutoCombo = false,
    TeleportUnder = false,
    TeleportFront = false,
    TeleportBehind = false,
    TeleportAbove = false,
    TeleportLeft = false,
    TeleportRight = false,
    TeleportOrbit = false,
    OrbitSpeed = 3,
    OrbitRadius = 6,
    FrontDistance = 3,
    BehindDistance = 3,
    SideDistance = 3,
    AboveDistance = 8,
    ComboSpeed = 0.12,
    UnderDistance = 6,
    FOV = 150,
    FastMelee = false,
    MeleeCooldown = 0.1
}

-------------------------------------------------
-- CORRECT TEAM CHECK (FIXED)
-------------------------------------------------

-- Check if player is an enemy (CORRECT LOGIC)
local function isEnemy(player)
    if not player then return false end
    if player == lplr then return false end
    
    local myChar = lplr.Character
    local theirChar = player.Character
    
    if not myChar or not theirChar then return false end
    
    -- Method 1: Check EnvironmentID (different environment = enemy)
    local myEnv = lplr:GetAttribute("EnvironmentID")
    local theirEnv = player:GetAttribute("EnvironmentID")
    
    if myEnv and theirEnv then
        if myEnv ~= theirEnv then
            return true  -- Different environment = ENEMY
        end
    end
    
    -- Method 2: Check TeamID (different team = enemy)
    local myTeam = lplr:GetAttribute("TeamID")
    local theirTeam = player:GetAttribute("TeamID")
    
    if myTeam and theirTeam then
        if myTeam ~= theirTeam then
            return true  -- Different team = ENEMY
        end
    end
    
    -- Method 3: Check Team object (fallback)
    if lplr.Team and player.Team then
        if lplr.Team ~= player.Team then
            return true  -- Different team object = ENEMY
        end
    end
    
    return false  -- Same team/environment = NOT enemy
end

-------------------------------------------------
-- VALID PLAYER CHECK
-------------------------------------------------

local function validPlayer(p)
    if not p then return false end
    if not isEnemy(p) then return false end  -- Only target enemies
    
    local char = p.Character
    if not char then return false end
    
    local hum = char:FindFirstChildOfClass("Humanoid")
    local head = char:FindFirstChild("Head")
    
    if not hum then return false end
    if hum.Health <= 0 then return false end
    if not head then return false end
    
    return true
end

-------------------------------------------------
-- GET TARGET
-------------------------------------------------

local function getTarget()
    local char = lplr.Character
    if not char then return nil end
    
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    
    local bestTarget = nil
    local closestDist = Settings.FOV
    
    for _, p in ipairs(players:GetPlayers()) do
        if validPlayer(p) then
            local head = p.Character and p.Character:FindFirstChild("Head")
            if head then
                local dist = (root.Position - head.Position).Magnitude
                if dist < closestDist then
                    closestDist = dist
                    bestTarget = head
                end
            end
        end
    end
    
    return bestTarget
end

-------------------------------------------------
-- VISIBILITY CHECK
-------------------------------------------------

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function isVisible(targetPart)
    if not targetPart or not camera then return true end
    
    rayParams.FilterDescendantsInstances = {lplr.Character}
    
    local origin = camera.CFrame.Position
    local direction = targetPart.Position - origin
    
    if direction.Magnitude <= 0 then return true end
    
    local result = workspace:Raycast(origin, direction, rayParams)
    
    if not result then return true end
    
    local hit = result.Instance
    if not hit then return true end
    
    -- Hit is the target or part of target's character
    if hit:IsDescendantOf(targetPart.Parent) then
        return true
    end
    
    return false
end

-------------------------------------------------
-- FAST MELEE (ONLY MELEE WEAPONS)
-------------------------------------------------

local function applyFastMelee()
    if not Items then return end
    
    for name, data in pairs(Items) do
        if type(data) == "table" then
            -- Check if melee weapon (has melee properties)
            local isMelee = data.AttackCooldown or data.SwingCooldown or data.MeleeCooldown or data.Cooldown
            
            -- Check if gun (has gun properties)
            local isGun = data.ShootSpread or data.ShootAccuracy or data.ShootRecoil or data.ShootCooldown
            
            -- Only modify melee, skip guns
            if isMelee and not isGun then
                if data.AttackCooldown then data.AttackCooldown = Settings.MeleeCooldown end
                if data.SwingCooldown then data.SwingCooldown = Settings.MeleeCooldown end
                if data.MeleeCooldown then data.MeleeCooldown = Settings.MeleeCooldown end
                if data.Cooldown then data.Cooldown = Settings.MeleeCooldown end
                if data.RecoveryTime then data.RecoveryTime = Settings.MeleeCooldown end
                if data.ResetTime then data.ResetTime = Settings.MeleeCooldown end
                if data.SwingTime then data.SwingTime = 0.05 end
                if data.HitboxDuration then data.HitboxDuration = 0.05 end
            end
        end
    end
    
    print("Fast melee applied to melee weapons only")
end

-------------------------------------------------
-- AIM DATA BUILDER
-------------------------------------------------

local function buildAimData(origin, targetPart)
    if not origin or not targetPart then return {} end
    
    local predicted = targetPart.Position + (targetPart.Velocity * 0.04)
    local look = CFrame.lookAt(origin, predicted)
    local x, y, z = look:ToOrientation()
    
    local data = {
        [string.char(0)] = origin.X,
        [string.char(1)] = origin.Y,
        [string.char(2)] = origin.Z,
        [string.char(3)] = x,
        [string.char(4)] = y,
        [string.char(5)] = z
    }
    
    return {
        [string.char(1)] = {
            [string.char(0)] = data,
            [string.char(1)] = data,
            [string.char(2)] = targetPart
        }
    }
end

-------------------------------------------------
-- COMBAT TAB UI
-------------------------------------------------

CombatTab:CreateToggle({Name = "Enable Aim", Callback = function(v) Settings.Aim = v end})
CombatTab:CreateToggle({Name = "Rapid Fire", Callback = function(v) Settings.RapidFire = v end})
CombatTab:CreateToggle({Name = "Visibility Check", Callback = function(v) Settings.VisibilityCheck = v end})
CombatTab:CreateToggle({Name = "Auto Kill Combo", Callback = function(v) Settings.AutoCombo = v end})
CombatTab:CreateToggle({Name = "Teleport Under Enemy", Callback = function(v) Settings.TeleportUnder = v end})

CombatTab:CreateSlider({
    Name = "Combo Speed",
    Range = {0.05, 0.5},
    Increment = 0.05,
    CurrentValue = 0.12,
    Callback = function(v) Settings.ComboSpeed = v end
})

CombatTab:CreateSlider({
    Name = "Aim FOV",
    Range = {50, 300},
    Increment = 10,
    CurrentValue = 150,
    Callback = function(v) Settings.FOV = v end
})

-------------------------------------------------
-- MELEE TAB UI
-------------------------------------------------

MeleeTab:CreateToggle({
    Name = "⚔️ Fast Melee (No Gun Changes)",
    Callback = function(v)
        Settings.FastMelee = v
        if v then
            applyFastMelee()
            Rayfield:Notify({
                Title = "Fast Melee",
                Content = "Melee weapons now attack faster!",
                Duration = 3
            })
        else
            Rayfield:Notify({
                Title = "Fast Melee",
                Content = "Disabled - Rejoin to fully reset",
                Duration = 3
            })
        end
    end
})

MeleeTab:CreateSlider({
    Name = "Melee Cooldown (Seconds)",
    Range = {0.01, 0.3},
    Increment = 0.01,
    CurrentValue = 0.1,
    Callback = function(v)
        Settings.MeleeCooldown = v
        if Settings.FastMelee then
            applyFastMelee()
        end
    end
})

MeleeTab:CreateParagraph({
    Title = "⚔️ Fast Melee Info",
    Content = [[
- Only affects MELEE weapons
- Does NOT affect guns (no rapid fire)
- Knives, Swords, Fists only
- Adjust cooldown for speed
    ]]
})

-------------------------------------------------
-- TP PACKS TAB
-------------------------------------------------

TPacksTab:CreateToggle({Name = "Teleport Front", Callback = function(v) Settings.TeleportFront = v end})
TPacksTab:CreateToggle({Name = "Teleport Behind", Callback = function(v) Settings.TeleportBehind = v end})
TPacksTab:CreateToggle({Name = "Teleport Above", Callback = function(v) Settings.TeleportAbove = v end})
TPacksTab:CreateToggle({Name = "Teleport Left", Callback = function(v) Settings.TeleportLeft = v end})
TPacksTab:CreateToggle({Name = "Teleport Right", Callback = function(v) Settings.TeleportRight = v end})
TPacksTab:CreateToggle({Name = "Orbit Enemy", Callback = function(v) Settings.TeleportOrbit = v end})

TPacksTab:CreateSlider({
    Name = "Orbit Speed",
    Range = {1, 10},
    Increment = 0.5,
    CurrentValue = 3,
    Callback = function(v) Settings.OrbitSpeed = v end
})

TPacksTab:CreateSlider({
    Name = "Orbit Radius",
    Range = {3, 12},
    Increment = 0.5,
    CurrentValue = 6,
    Callback = function(v) Settings.OrbitRadius = v end
})

-------------------------------------------------
-- ORBIT ENGINE
-------------------------------------------------

local orbitAngle = 0

RunService.RenderStepped:Connect(function()
    local char = lplr.Character
    if not char then return end
    
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local target = getTarget()
    if not target then return end
    
    local enemyHRP = target.Parent and target.Parent:FindFirstChild("HumanoidRootPart")
    if not enemyHRP then return end
    
    if Settings.TeleportOrbit then
        orbitAngle = orbitAngle + (Settings.OrbitSpeed * 0.05)
        local x = math.cos(orbitAngle) * Settings.OrbitRadius
        local z = math.sin(orbitAngle) * Settings.OrbitRadius
        local newPos = enemyHRP.Position + Vector3.new(x, 2, z)
        hrp.CFrame = CFrame.new(newPos, enemyHRP.Position)
    elseif Settings.TeleportFront then
        hrp.CFrame = enemyHRP.CFrame * CFrame.new(0, 0, -Settings.FrontDistance)
    elseif Settings.TeleportBehind then
        hrp.CFrame = enemyHRP.CFrame * CFrame.new(0, 0, Settings.BehindDistance)
    elseif Settings.TeleportAbove then
        hrp.CFrame = enemyHRP.CFrame * CFrame.new(0, Settings.AboveDistance, 0)
    elseif Settings.TeleportLeft then
        hrp.CFrame = enemyHRP.CFrame * CFrame.new(-Settings.SideDistance, 0, 0)
    elseif Settings.TeleportRight then
        hrp.CFrame = enemyHRP.CFrame * CFrame.new(Settings.SideDistance, 0, 0)
    end
end)

-------------------------------------------------
-- AUTO COMBO LOOP
-------------------------------------------------

local comboStep = 1
local lastComboTime = 0

RunService.RenderStepped:Connect(function()
    if not Settings.AutoCombo then return end
    
    local char = lplr.Character
    if not char then return end
    
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local target = getTarget()
    if not target then return end
    
    local enemyHRP = target.Parent and target.Parent:FindFirstChild("HumanoidRootPart")
    if not enemyHRP then return end
    
    local now = tick()
    if now - lastComboTime >= Settings.ComboSpeed then
        comboStep = (comboStep % 5) + 1
        lastComboTime = now
    end
    
    local positions = {
        enemyHRP.CFrame * CFrame.new(0, 3, Settings.BehindDistance),
        enemyHRP.CFrame * CFrame.new(0, 2, -Settings.FrontDistance),
        enemyHRP.CFrame * CFrame.new(0, -Settings.UnderDistance, Settings.BehindDistance),
        enemyHRP.CFrame * CFrame.new(0, -Settings.UnderDistance, -Settings.FrontDistance),
        enemyHRP.CFrame * CFrame.new(0, Settings.AboveDistance, 0)
    }
    
    local targetPos = positions[comboStep]
    if targetPos then
        hrp.CFrame = CFrame.new(targetPos.Position, enemyHRP.Position)
    end
end)

-------------------------------------------------
-- TELEPORT UNDER LOOP
-------------------------------------------------

RunService.Heartbeat:Connect(function()
    if not Settings.TeleportUnder or Settings.AutoCombo then return end
    
    local char = lplr.Character
    if not char then return end
    
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local target = getTarget()
    if not target then return end
    
    local enemyHRP = target.Parent and target.Parent:FindFirstChild("HumanoidRootPart")
    if not enemyHRP then return end
    
    local underPos = enemyHRP.CFrame * CFrame.new(0, -Settings.UnderDistance, Settings.BehindDistance)
    hrp.CFrame = CFrame.new(underPos.Position, enemyHRP.Position)
end)

-------------------------------------------------
-- AIM LOOP
-------------------------------------------------

task.spawn(function()
    while task.wait(0.05) do
        if not Settings.Aim then 
            task.wait()
            goto continue
        end
        
        local f = fighter.LocalFighter
        if not f then 
            task.wait()
            goto continue
        end
        
        local equipped = f.EquippedItem
        if not equipped or not equipped.Info then 
            task.wait()
            goto continue
        end
        
        local ammo = equipped:Get("Ammo")
        if ammo and ammo <= 0 then 
            task.wait()
            goto continue
        end
        
        -- Rapid fire (only if enabled)
        if Settings.RapidFire then
            for _, itemData in pairs(Items) do
                if type(itemData) == "table" and itemData.ShootCooldown then
                    itemData.ShootCooldown = 0.05
                end
            end
        end
        
        local targetPart = getTarget()
        if not targetPart then 
            task.wait()
            goto continue
        end
        
        if Settings.VisibilityCheck and not isVisible(targetPart) then 
            task.wait()
            goto continue
        end
        
        -- Update camera
        if camera then
            camera.CFrame = CFrame.new(camera.CFrame.Position, targetPart.Position)
        end
        
        -- Fire weapon
        local objectID = equipped:Get("ObjectID")
        local shootEnum = enums:ToEnum("StartShooting")
        
        if objectID and shootEnum then
            local aimData = buildAimData(camera.CFrame.Position, targetPart)
            rs.Remotes.Replication.Fighter.UseItem:FireServer(objectID, shootEnum, aimData, nil)
        end
        
        ::continue::
    end
end)

-------------------------------------------------
-- FAST MELEE MONITOR
-------------------------------------------------

task.spawn(function()
    while task.wait(2) do
        if Settings.FastMelee then
            applyFastMelee()
        end
    end
end)

-------------------------------------------------
-- CONTROLS TAB
-------------------------------------------------

local function SetControl(controlType)
    local remote = rs.Remotes.Replication.Fighter.SetControls
    if not remote then return end
    
    remote:FireServer(controlType)
    
    Rayfield:Notify({
        Title = "Controls Changed",
        Content = "Switched to " .. controlType,
        Duration = 3
    })
end

ControlsTab:CreateDropdown({
    Name = "Select Control Type",
    Options = {"Mobile", "PC", "Controller", "VR"},
    CurrentOption = {"PC"},
    Callback = function(option)
        local map = {
            Mobile = "Touch",
            PC = "MouseKeyboard",
            Controller = "Gamepad",
            VR = "VR"
        }
        SetControl(map[option[1]])
    end
})

-------------------------------------------------
-- INFO TAB
-------------------------------------------------

InfoTab:CreateParagraph({
    Title = "Asteroid Hub ☄️",
    Content = [[
Developer: rblxrivalsscript
Controller: asteroidhubOwner

Fixed Features:

✓ Aim Assist (Predictive)
✓ Teleport Packs (Front/Behind/Orbit)
✓ Auto Kill Combo
✓ Fast Melee (No Gun Changes!)
✓ Control Switcher
✓ CORRECT TEAM CHECK
]]
})

InfoTab:CreateParagraph({
    Title = "Team Check Logic",
    Content = [[
Enemy detection works by:
1. Different EnvironmentID = ENEMY
2. Different TeamID = ENEMY
3. Different Team object = ENEMY

Same team/environment = NOT enemy
]]
})

InfoTab:CreateButton({
    Name = "Join Support Discord",
    Callback = function()
        setclipboard("https://discord.gg/RMZPVTzZKT")
        Rayfield:Notify({
            Title = "Discord Copied",
            Content = "Invite copied to clipboard",
            Duration = 4
        })
    end
})

-------------------------------------------------
-- STARTUP NOTIFICATION
-------------------------------------------------

Rayfield:Notify({
    Title = "Asteroid Hub ☄️",
    Content = "Loaded Successfully | Team Check Fixed | Fast Melee Ready",
    Duration = 5
})

print("=== ASTEROID HUB LOADED ===")
print("Team check: CORRECTED - Different environment/team = enemy")
print("Fast melee: Only affects melee weapons, guns unchanged")