local chatActive = false
local displayDL = false
local chatHidden = false

local commandHistory = {}
local registeredCommands = {}
local playerBubbles = {}

local nextCommandUpdate = 0

local function SetTypingIndicator(isTyping)
    if Config.EnableTypingIndicator then
        TriggerEvent("dvn-typing:input", isTyping)
    end
end

function DrawText3D(x, y, z, text)
    local onScreen, _x, _y = World3dToScreen2d(x, y, z)

    if onScreen then
        SetTextScale(0.35, 0.35)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextColour(255, 255, 255, 215)
        SetTextOutline()
        SetTextEntry("STRING")
        SetTextCentre(1)

        AddTextComponentString(text)

        DrawText(_x, _y)
    end
end

function SetPlayerChatBubble(playerId, text, color, range, duration)
    local ped = GetPlayerPed(playerId)

    if not DoesEntityExist(ped) then
        return
    end

    local bubbleId = GetPlayerServerId(playerId)
    local endTime = GetGameTimer() + (duration or 5000)
    local range = range or 15.0
    local color = color or
    {
        r = 255,
        g = 255,
        b = 255, 
        a = 255
    }

    if playerBubbles[bubbleId] then
        SendNUIMessage(
        {
            action = "removeChatBubble",
            serverId = bubbleId
        })

        playerBubbles[bubbleId] = nil
    end

    playerBubbles[bubbleId] = true

    CreateThread(function()
        while GetGameTimer() < endTime and playerBubbles[bubbleId] do
            local myPed = PlayerPedId()
            local myCoords = GetEntityCoords(myPed)
            local pedCoords = GetPedBoneCoords(ped, 0x796E)

            myCoords = vector3(myCoords.x, myCoords.y, myCoords.z)

            pedCoords = vector3(pedCoords.x, pedCoords.y, pedCoords.z)

            local dist = #(myCoords - pedCoords)

            if dist <= range then
                local onScreen, screenX, screenY = World3dToScreen2d(pedCoords.x, pedCoords.y, pedCoords.z + 0.4)

                if onScreen then
                    SendNUIMessage(
                    {
                        action = "showChatBubble",
                        serverId = bubbleId,
                        text = text,
                        color = color,
                        screen =
                        {
                            x = screenX,
                            y = screenY
                        },
                        time = duration or 5000
                    })
                end
            end

            Wait(0)
        end

        SendNUIMessage(
        {
            action = "removeChatBubble",
            serverId = bubbleId
        })

        playerBubbles[bubbleId] = nil
    end)
end

function SendClientMessage(msg)
    TriggerEvent('custom-chat:addMessage', msg)
end

RegisterCommand('toggleChat', function()
    if chatActive or chatHidden then
        return
    end

    if not IsPauseMenuActive() then
        chatActive = true

        SetTypingIndicator(true)

        SetNuiFocus(true, true)

        SendNUIMessage(
        {
            action = 'enableInput'
        })

        SendNUIMessage(
        {
            action = "setMaxCharacters",
            max = Config.MaxCharacters
        })
    end
end)

RegisterCommand('toggleChatVisibility', function()
    local hidden = not chatHidden

    TriggerEvent('custom-chat:setHidden', hidden)

    lib.notify(
    {
        title = 'Chat',
        description = hidden and 'Đã ẩn Chat Box' or 'Đã bật hiển thị Chat Box',
        type = hidden and 'info' or 'success'
    })
end, false)

--# Change Vehicle Liveries
RegisterCommand('livery', function(source, args)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)

    if veh == 0 then
        SendClientMessage("{FFFFFF}Bạn {FF6347}không ở trên phương tiện{FFFFFF} để có thể sử dụng lệnh này")
        return
    end

    local totalLiveries = GetVehicleLiveryCount(veh)

    if totalLiveries == -1 or totalLiveries == 0 then
        SendClientMessage("{FFFFFF}Phương tiện này {FF6347}không có Livery")
        return
    end

    local liveryIndex = tonumber(args[1])

    if not liveryIndex then
        liveryIndex = 0
    end

    if liveryIndex < 0 or liveryIndex >= totalLiveries then
        return
    end

    SetVehicleLivery(veh, liveryIndex)
end)

--# /dl Command (Display Label) Inspired By SA-MP
RegisterCommand('dl', function()
    displayDL = not displayDL
end)

RegisterKeyMapping('toggleChat', 'Dong/Mo Chat Box', 'keyboard', Config.ToggleChatBoxKey)
RegisterKeyMapping('toggleChatVisibility', 'An/Hien Chat Box', 'keyboard', Config.ToggleChatVisibilityKey)

RegisterNUICallback('sendMessage', function(data, cb)
    local msg = data.message or ""

    chatActive = false

    SetTypingIndicator(false)

    SetNuiFocus(false, false)

    if msg ~= "" then
        table.insert(commandHistory, msg)

        historyIndex = #commandHistory + 1

        if string.sub(msg,1,1) ~= '/' then
            SendClientMessage("{FF6347}[!]{FFFFFF} Bạn cần phải thêm {F5DEB3}/{FFFFFF} trước mỗi câu lệnh")
        else
            if msg == '/clear' then
                SendNUIMessage(
                {
                    action= 'clearChat'
                })
            else
                ExecuteCommand(string.sub(msg, 2))
            end
        end
    end

    SendNUIMessage(
    {
        action = 'disableInput',
        clear = true
    })

    cb('ok')
end)

RegisterNUICallback('closeInput', function(_, cb)
    chatActive = false

    SetTypingIndicator(false)

    SetNuiFocus(false, false)

    SendNUIMessage(
    {
        action = 'disableInput',
        clear = true
    })

    cb('ok')
end)

RegisterNUICallback('getSuggestions', function(data, cb)
    local suggestions = {}
    local now = GetGameTimer()

    if now > nextCommandUpdate then
        registeredCommands = GetRegisteredCommands()
        nextCommandUpdate = now + 10000
    end

    local count = 0

    for _, cmd in ipairs(registeredCommands) do
        if string.find(cmd.name, data.input, 1, true) then
            if string.match(cmd.name, "^[a-zA-Z0-9]") then
                table.insert(suggestions, '/' .. cmd.name)
                
                count = count + 1
                
                if count >= 15 then
                    break
                end
            end
        end
    end

    SendNUIMessage(
    {
        action = 'updateSuggestions',
        suggestions = suggestions
    })

    cb('ok')
end)

AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    chatActive = false

    SetNuiFocus(false, false)

    SendNUIMessage(
    {
        action= 'disableInput'
    })
end)

RegisterNetEvent('custom-chat:setHidden', function(hidden)
    chatHidden = hidden == true

    if chatHidden then
        chatActive = false
        
        SetTypingIndicator(false)

        SetNuiFocus(false, false)

        SendNUIMessage(
        {
            action = 'disableInput',
            clear = true
        })
        SendNUIMessage(
        {
            action = 'hideChatMessages'
        })
    else
        SendNUIMessage(
        {
            action = 'showChatMessages'
        })
    end
end)

RegisterNetEvent('custom-chat:addMessage', function(msg)
    SendNUIMessage(
    {
        action = 'addMessage',
        message = msg
    })
end)

RegisterNetEvent('custom-chat:showBubble', function(playerSrc, text, color, range, duration)
    local playerId = GetPlayerFromServerId(playerSrc)
    
    if playerId == -1 then
        return
    end

    SetPlayerChatBubble(playerId, text, color, range, duration)
end)

CreateThread(function()
    local nearbyVehicles = {}
    local nextVehicleScan = 0

    while true do
        local sleep = 1000

        if displayDL then
            sleep = 0

            local playerPed = PlayerPedId()
            local pCoords = GetEntityCoords(playerPed)
            local now = GetGameTimer()

            if now >= nextVehicleScan then
                local vehicles = GetGamePool('CVehicle')
                local refreshedVehicles = {}

                for i = 1, #vehicles do
                    local vehicle = vehicles[i]

                    if DoesEntityExist(vehicle) and #(pCoords - GetEntityCoords(vehicle)) < 20.0 then
                        refreshedVehicles[#refreshedVehicles + 1] = vehicle
                    end
                end

                nearbyVehicles = refreshedVehicles

                nextVehicleScan = now + 500
            end

            for i = 1, #nearbyVehicles do
                local vehicle = nearbyVehicles[i]

                if DoesEntityExist(vehicle) then
                    local vCoords = GetEntityCoords(vehicle)
                    local dist = #(pCoords - vCoords)

                    if dist < 15.0 and HasEntityClearLosToEntity(playerPed, vehicle, 17) then
                        local vehId = vehicle
                        local modelName = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))
                        local plate = GetVehicleNumberPlateText(vehicle)
                        local body = GetVehicleBodyHealth(vehicle)
                        local engine = GetVehicleEngineHealth(vehicle)

                        local text = string.format("~b~[ID: %s | Model: %s | Plate: %s]~n~[Body: %.2f | Engine: %.2f]",
                            vehId, modelName, plate, body, engine
                        )

                        DrawText3D(vCoords.x, vCoords.y, vCoords.z + 0.2, text)
                    end
                end
            end
        elseif #nearbyVehicles > 0 then
            nearbyVehicles = {}
            nextVehicleScan = 0
        end

        Wait(sleep)
    end
end)

-- # Hide Chat Box When In Pause Menu
CreateThread(function()
    local wasPaused = false

    while true do
        Wait(500)

        local paused = IsPauseMenuActive()

        if paused and not wasPaused then
            SendNUIMessage(
            {
                action = 'hideChatMessages'
            })

            wasPaused = true
        elseif not paused and wasPaused then
            SendNUIMessage(
            {
                action = 'showChatMessages'
            })

            wasPaused = false
        end
    end
end)
