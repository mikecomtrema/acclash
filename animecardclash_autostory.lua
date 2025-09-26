local player = game.Players.LocalPlayer
local rs = game:GetService("ReplicatedStorage")
local fightBoss = rs:WaitForChild("shared/network@eventDefinitions"):WaitForChild("fightStoryBoss")
local playerGui = player:WaitForChild("PlayerGui")
local reactGui = playerGui:WaitForChild("react")

------ AUTO STORY BOSS FIGHTER ------
-- This script automatically fights all story bosses in all difficulties.
-- Boss IDs
local bossIDs = {
    308,---311,309,307,310,306,
    381,---379,380,378,377,376,
    330,---333,332,331,328,329,
    355,---354,353,356,357,358,
    458,---454,455,456,457,453,
    348,---350,349,351,347,346,
    322,---321,320,319,318,317,
    300,---301,302,303,304,305,
    366,---367,368,365,364,363,
    343,---341,342,340,344,345,

}

-- Difficulties
local difficulties = {"normal", "medium", "hard", "extreme"}

-- Globals
getgenv().FightRunning = false
getgenv().LastBossId = nil
getgenv().LastDifficulty = nil

-- Functions
local function markFightComplete(bossId, difficulty)
    print("Fight completed:", bossId, difficulty)
end

local function markFightSkipped(bossId, difficulty)
    print("Fight skipped (cooldown/failed to start):", bossId, difficulty)
end

-- Emulate mouse click
local function clickScreen(times)
    times = times or 3
    for i = 1, times do
        game:GetService("VirtualInputManager"):SendMouseButtonEvent(0,0,0,true,game,0)
        task.wait(0.2)
        game:GetService("VirtualInputManager"):SendMouseButtonEvent(0,0,0,false,game,0)
        task.wait(0.2)
    end
end

-- Listener for battleEndScreen (fight ended)
playerGui.ChildAdded:Connect(function(gui)
    if gui == reactGui:FindFirstChild("battleEndScreen") then
        if getgenv().LastBossId and getgenv().LastDifficulty then
            markFightComplete(getgenv().LastBossId, getgenv().LastDifficulty)
        end
        getgenv().FightRunning = false
        task.wait(0.3)
        clickScreen(3)
    end
end)

-- Main loop
task.spawn(function()
    for _, bossId in ipairs(bossIDs) do
        for _, difficulty in ipairs(difficulties) do
            getgenv().LastBossId = bossId
            getgenv().LastDifficulty = difficulty
            getgenv().FightRunning = true

            -- Fire fight
            fightBoss:FireServer(bossId, difficulty)
            print("Requested fight:", bossId, difficulty)

            -- Wait for fight to start (check react["1"]["4"]) with 5s timeout
            local startTime = tick()
            local fightStarted = false
            while tick() - startTime < 3 do
                if reactGui:FindFirstChild("1") and reactGui["1"]:FindFirstChild("4") then
                    fightStarted = true
                    break
                end
                task.wait(0.1)
            end

            if not fightStarted then
                markFightSkipped(bossId, difficulty)
                getgenv().FightRunning = false
                task.wait(1)
                continue
            end

            -- Wait for fight to end (battleEndScreen) or failsafe timeout 60s
            local fightStartTime = tick()
            while getgenv().FightRunning do
                if reactGui:FindFirstChild("battleEndScreen") then
                    -- fightEnd will trigger ChildAdded listener
                    break
                end
                if tick() - fightStartTime >= 60 then
                    print("Fight timed out, moving to next:", bossId, difficulty)
                    getgenv().FightRunning = false
                    clickScreen(3)
                    break
                end
                task.wait(0.5)
            end

            task.wait(1) -- safe delay before next fight
        end
    end
    print("All fights processed.")
end)
