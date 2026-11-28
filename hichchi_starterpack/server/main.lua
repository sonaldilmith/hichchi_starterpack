local activeClaims = {}
local validMoneyTypes = {
    cash = true,
    bank = true,
    crypto = true
}

local function getPlayer(source)
    return exports.qbx_core:GetPlayer(source)
end

local function getClaimKey(playerData)
    if Config.ClaimBy == 'license' then
        return playerData.license
    end

    return playerData.citizenid
end

local function isQbxVehiclesReady()
    return GetResourceState('qbx_vehicles') == 'started'
end

local function createStarterVehicle(playerData)
    if not Config.Vehicle.enabled then return nil, true end

    if Config.Vehicle.provider ~= 'qbx_vehicles' then
        return nil, false, ('Unsupported vehicle provider: %s'):format(tostring(Config.Vehicle.provider))
    end

    if not isQbxVehiclesReady() then
        return nil, false, Config.Messages.vehicleProviderMissing
    end

    local vehicleId = exports.qbx_vehicles:CreatePlayerVehicle({
        model = Config.Vehicle.model,
        citizenid = playerData.citizenid,
        garage = Config.Vehicle.garage,
        props = Config.Vehicle.props
    })

    if not vehicleId then
        return nil, false, Config.Messages.vehicleFailed
    end

    return vehicleId, true
end

local function deleteStarterVehicle(vehicleId)
    if not vehicleId or not isQbxVehiclesReady() then return end

    local ok, err = pcall(function()
        exports.qbx_vehicles:DeletePlayerVehicles('vehicleId', vehicleId)
    end)

    if not ok then
        print(('[%s] Failed to roll back starter vehicle %s: %s'):format(
            GetCurrentResourceName(),
            tostring(vehicleId),
            tostring(err)
        ))
    end
end

local function isNearStarterPed(source)
    if not Config.RequireNearPed then return true end
    if not Config.Ped.enabled then return false end

    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then return false end

    local playerCoords = GetEntityCoords(ped)
    local npcCoords = vector3(Config.Ped.coords.x, Config.Ped.coords.y, Config.Ped.coords.z)
    return #(playerCoords - npcCoords) <= (tonumber(Config.MaxClaimDistance) or 4.0)
end

local function getExistingClaim(claimKey)
    return MySQL.single.await(
        'SELECT id, status, vehicle_id, claimed_at FROM hichchi_starterpack_claims WHERE claim_key = ? LIMIT 1',
        { claimKey }
    )
end

local function rollbackRewards(source, claimId, addedItems, addedMoney, vehicleId)
    if vehicleId then
        deleteStarterVehicle(vehicleId)
    end

    for i = #addedMoney, 1, -1 do
        local reward = addedMoney[i]
        exports.qbx_core:RemoveMoney(source, reward.type, reward.amount, 'starter-pack-rollback')
    end

    for i = #addedItems, 1, -1 do
        local reward = addedItems[i]
        exports.ox_inventory:RemoveItem(source, reward.name, reward.count, reward.metadata)
    end

    if claimId then
        MySQL.update.await('DELETE FROM hichchi_starterpack_claims WHERE id = ?', { claimId })
    end
end

local function claimStarterPack(source)
    local player = getPlayer(source)
    if not player then
        return { success = false, message = Config.Messages.genericError }
    end

    local playerData = player.PlayerData
    local claimKey = getClaimKey(playerData)

    if not isNearStarterPed(source) then
        return { success = false, message = Config.Messages.notNearPed }
    end

    if not claimKey or claimKey == '' then
        return { success = false, message = Config.Messages.genericError }
    end

    if activeClaims[claimKey] then
        return { success = false, message = 'Your starter pack claim is already being processed.' }
    end

    activeClaims[claimKey] = true

    local ok, result = xpcall(function()
        if getExistingClaim(claimKey) then
            return {
                success = false,
                alreadyClaimed = true,
                message = Config.Messages.alreadyClaimed
            }
        end

        for i = 1, #Config.Items do
            local reward = Config.Items[i]
            local count = math.floor(tonumber(reward.count) or 0)

            if reward.name and count > 0 then
                if not exports.ox_inventory:Items(reward.name) then
                    return {
                        success = false,
                        message = Config.Messages.invalidItem:format(reward.name)
                    }
                end
            end
        end

        local claimId = MySQL.insert.await([[
            INSERT IGNORE INTO hichchi_starterpack_claims
                (claim_key, citizenid, license, status)
            VALUES (?, ?, ?, 'processing')
        ]], {
            claimKey,
            playerData.citizenid,
            playerData.license
        })

        if not claimId or claimId == 0 then
            return {
                success = false,
                alreadyClaimed = true,
                message = Config.Messages.alreadyClaimed
            }
        end

        local addedItems = {}
        local addedMoney = {}
        local vehicleId

        for i = 1, #Config.Items do
            local reward = Config.Items[i]
            local count = math.floor(tonumber(reward.count) or 0)

            if reward.name and count > 0 then
                local metadata = reward.metadata
                local canCarry = exports.ox_inventory:CanCarryItem(source, reward.name, count, metadata)
                if not canCarry then
                    rollbackRewards(source, claimId, addedItems, addedMoney, vehicleId)
                    return { success = false, message = Config.Messages.inventoryFull }
                end

                local added, response = exports.ox_inventory:AddItem(source, reward.name, count, metadata)
                if not added then
                    rollbackRewards(source, claimId, addedItems, addedMoney, vehicleId)
                    local message = response == 'inventory_full' and Config.Messages.inventoryFull or Config.Messages.genericError
                    return { success = false, message = message }
                end

                addedItems[#addedItems + 1] = {
                    name = reward.name,
                    count = count,
                    metadata = metadata
                }
            end
        end

        for moneyType, amount in pairs(Config.Money) do
            amount = math.floor(tonumber(amount) or 0)

            if validMoneyTypes[moneyType] and amount > 0 then
                local added = exports.qbx_core:AddMoney(source, moneyType, amount, 'starter-pack')
                if not added then
                    rollbackRewards(source, claimId, addedItems, addedMoney, vehicleId)
                    return { success = false, message = Config.Messages.genericError }
                end

                addedMoney[#addedMoney + 1] = {
                    type = moneyType,
                    amount = amount
                }
            end
        end

        if Config.Vehicle.enabled then
            local created
            local vehicleMessage
            vehicleId, created, vehicleMessage = createStarterVehicle(playerData)

            if not created then
                rollbackRewards(source, claimId, addedItems, addedMoney, vehicleId)
                return { success = false, message = vehicleMessage or Config.Messages.vehicleFailed }
            end
        end

        MySQL.update.await([[
            UPDATE hichchi_starterpack_claims
            SET status = 'claimed', vehicle_id = ?, claimed_at = CURRENT_TIMESTAMP
            WHERE id = ?
        ]], { vehicleId, claimId })

        local successMessage = Config.Messages.claimSuccess
        if Config.Vehicle.enabled then
            successMessage = ('%s Your %s is stored in %s.'):format(
                successMessage,
                Config.Vehicle.label or Config.Vehicle.model,
                Config.Vehicle.garage
            )
        end

        return {
            success = true,
            message = successMessage,
            vehicleId = vehicleId
        }
    end, debug.traceback)

    activeClaims[claimKey] = nil

    if not ok then
        print(('[%s] Claim error for %s: %s'):format(GetCurrentResourceName(), claimKey, result))
        return { success = false, message = Config.Messages.genericError }
    end

    return result
end

lib.callback.register('hichchi_starterpack:getStatus', function(source)
    local player = getPlayer(source)
    if not player then return nil end

    local claimKey = getClaimKey(player.PlayerData)
    return {
        claimed = claimKey and getExistingClaim(claimKey) ~= nil or false
    }
end)

lib.callback.register('hichchi_starterpack:claim', claimStarterPack)

lib.addCommand(Config.AdminResetCommand, {
    help = 'Reset a starter pack claim. This does not remove rewards already received.',
    restricted = 'group.admin',
    params = {
        {
            name = 'target',
            type = 'string',
            help = 'Online server ID, citizen ID, license, or stored claim key'
        }
    }
}, function(source, args)
    local input = tostring(args.target)
    local claimKey = input
    local targetId = tonumber(input)

    if targetId then
        local targetPlayer = getPlayer(targetId)
        if targetPlayer then
            claimKey = getClaimKey(targetPlayer.PlayerData)
        end
    elseif Config.ClaimBy == 'license' then
        local row = MySQL.single.await(
            'SELECT license FROM players WHERE citizenid = ? OR license = ? LIMIT 1',
            { input, input }
        )
        claimKey = row and row.license or input
    end

    local affected = MySQL.update.await(
        'DELETE FROM hichchi_starterpack_claims WHERE claim_key = ? OR citizenid = ? OR license = ?',
        { claimKey, input, input }
    )

    local message
    local notifyType
    if affected and affected > 0 then
        message = Config.Messages.resetSuccess:format(input)
        notifyType = 'success'
    else
        message = Config.Messages.resetNotFound:format(input)
        notifyType = 'warning'
    end

    if source == 0 then
        print(('[%s] %s'):format(GetCurrentResourceName(), message))
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Starter Pack Admin',
            description = message,
            type = notifyType
        })
    end
end)

CreateThread(function()
    Wait(0)
    if Config.Vehicle.enabled and not isQbxVehiclesReady() then
        print(('[%s] WARNING: Vehicle rewards are enabled, but qbx_vehicles is not started. The resource will still start; vehicle claims will be blocked until it is available.'):format(GetCurrentResourceName()))
    end
end)

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hichchi_starterpack_claims` (
            `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
            `claim_key` VARCHAR(100) NOT NULL,
            `citizenid` VARCHAR(50) NOT NULL,
            `license` VARCHAR(100) NOT NULL,
            `status` ENUM('processing', 'claimed') NOT NULL DEFAULT 'processing',
            `vehicle_id` INT UNSIGNED NULL DEFAULT NULL,
            `claimed_at` TIMESTAMP NULL DEFAULT NULL,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`),
            UNIQUE KEY `uq_hichchi_starterpack_claim_key` (`claim_key`),
            KEY `idx_hichchi_starterpack_citizenid` (`citizenid`),
            KEY `idx_hichchi_starterpack_license` (`license`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    ]])

    print(('[%s] Database table is ready.'):format(GetCurrentResourceName()))
end)
