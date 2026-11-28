local starterPed
local starterBlip
local claiming = false

local function notify(description, notifyType)
    lib.notify({
        title = 'Starter Pack',
        description = description,
        type = notifyType or 'inform'
    })
end

local function claimFromNpc()
    if claiming then return end

    local status = lib.callback.await('hichchi_starterpack:getStatus', false)
    if not status then
        return notify(Config.Messages.genericError, 'error')
    end

    if status.claimed then
        return notify(Config.Messages.alreadyClaimed, 'warning')
    end

    local confirmation = lib.alertDialog({
        header = Config.Confirmation.header,
        content = Config.Confirmation.content,
        centered = true,
        cancel = true,
        labels = {
            confirm = Config.Confirmation.confirm,
            cancel = Config.Confirmation.cancel
        }
    })

    if confirmation ~= 'confirm' then return end

    claiming = true

    local completed = lib.progressCircle({
        duration = Config.ClaimDuration,
        position = 'bottom',
        label = Config.Messages.claiming,
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = true,
            car = true,
            combat = true
        }
    })

    if not completed then
        claiming = false
        return notify(Config.Messages.cancelled, 'warning')
    end

    local result = lib.callback.await('hichchi_starterpack:claim', false)
    claiming = false

    if not result then
        return notify(Config.Messages.genericError, 'error')
    end

    notify(
        result.message or Config.Messages.genericError,
        result.success and 'success' or (result.alreadyClaimed and 'warning' or 'error')
    )
end

local function createPed()
    if not Config.Ped.enabled or starterPed then return end

    local model = joaat(Config.Ped.model)
    lib.requestModel(model)

    starterPed = CreatePed(
        0,
        model,
        Config.Ped.coords.x,
        Config.Ped.coords.y,
        Config.Ped.coords.z - 1.0,
        Config.Ped.coords.w,
        false,
        false
    )

    SetEntityInvincible(starterPed, true)
    SetBlockingOfNonTemporaryEvents(starterPed, true)
    FreezeEntityPosition(starterPed, true)
    SetPedCanRagdoll(starterPed, false)

    if Config.Ped.scenario and Config.Ped.scenario ~= '' then
        TaskStartScenarioInPlace(starterPed, Config.Ped.scenario, 0, true)
    end

    exports.ox_target:addLocalEntity(starterPed, {
        {
            name = 'hichchi_starterpack:claim',
            icon = Config.Ped.targetIcon,
            label = Config.Ped.targetLabel,
            distance = Config.Ped.targetDistance,
            canInteract = function()
                return not claiming
            end,
            onSelect = claimFromNpc
        }
    })

    SetModelAsNoLongerNeeded(model)
end

local function createBlip()
    if not Config.Blip.enabled or starterBlip or not Config.Ped.enabled then return end

    starterBlip = AddBlipForCoord(Config.Ped.coords.x, Config.Ped.coords.y, Config.Ped.coords.z)
    SetBlipSprite(starterBlip, Config.Blip.sprite)
    SetBlipDisplay(starterBlip, 4)
    SetBlipScale(starterBlip, Config.Blip.scale)
    SetBlipColour(starterBlip, Config.Blip.colour)
    SetBlipAsShortRange(starterBlip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(Config.Blip.label)
    EndTextCommandSetBlipName(starterBlip)
end

CreateThread(function()
    createPed()
    createBlip()
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    if starterPed and DoesEntityExist(starterPed) then
        exports.ox_target:removeLocalEntity(starterPed, 'hichchi_starterpack:claim')
        DeleteEntity(starterPed)
    end

    if starterBlip then
        RemoveBlip(starterBlip)
    end
end)
