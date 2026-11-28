Config = {}

Config.Debug = false
Config.ClaimBy = 'citizenid' -- 'citizenid' = once per character, 'license' = once per Rockstar license
Config.AdminResetCommand = 'resetstarterpack'

-- Players must be close to the configured NPC when the server processes the claim.
Config.RequireNearPed = true
Config.MaxClaimDistance = 4.0
Config.ClaimDuration = 2500

Config.Ped = {
    enabled = true,
    model = 's_m_m_highsec_01',
    coords = vec4(-269.68, -958.2, 31.22, 158.02),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    targetDistance = 2.0,
    targetLabel = 'Claim Starter Pack',
    targetIcon = 'fa-solid fa-gift'
}

Config.Blip = {
    enabled = false,
    sprite = 280,
    colour = 3,
    scale = 0.75,
    label = 'Starter Pack NPC'
}

Config.Confirmation = {
    header = 'Claim Starter Pack',
    content = 'This reward can only be claimed once. Do you want to claim it now?',
    confirm = 'Claim Pack',
    cancel = 'Not Now'
}

Config.Money = {
    cash = 20000,
    bank = 50000,
    -- crypto = 0,
}

Config.Items = {
    { name = 'burger-mshake', count = 10, label = 'Burger' },
    { name = 'burger-moneyshot', count = 10, label = 'Milkshake' },
    { name = 'phone', count = 1, label = 'Mobile Phone' },
    { name = 'lockpick', count = 5, label = 'Lockpick' },
    { name = 'bandage', count = 10, label = 'Bandage' },
    { name = 'repair_kit', count = 5, label = 'Water' },
}

Config.Vehicle = {

    enabled = true,
    provider = 'qbx_vehicles',
    model = 'faggio2',
    label = 'Scooter',
    garage = 'apartmentparking', -- Must match a garage ID from qbx_garages
    description = 'Your first personal vehicle, stored safely in the garage.',
}

Config.Messages = {
    alreadyClaimed = 'You have already claimed your starter pack.',
    claimSuccess = 'Starter pack claimed successfully.',
    claiming = 'The starter pack is being prepared...',
    cancelled = 'Starter pack claim cancelled.',
    notNearPed = 'You must speak to the starter pack NPC to claim this reward.',
    inventoryFull = 'Your inventory does not have enough space.',
    invalidItem = 'Starter pack item "%s" is not registered in ox_inventory.',
    vehicleProviderMissing = 'Starter vehicle support is enabled, but qbx_vehicles is not running.',
    vehicleFailed = 'The starter vehicle could not be registered.',
    genericError = 'The starter pack could not be claimed. Please contact staff.',
    resetSuccess = 'Starter pack claim reset for %s.',
    resetNotFound = 'No starter pack claim was found for %s.',
}
