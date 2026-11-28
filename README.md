# hichchi_starterpack v1.1.1

NPC-only one-time starter pack for QBox.

Players must visit the configured NPC and use ox_target to claim. The old `/starterpack` command and NUI have been removed. The server also verifies that the player is physically near the NPC before granting rewards.

## Requirements

- qbx_core
- qbx_vehicles
- qbx_garages
- ox_lib
- ox_target
- ox_inventory
- oxmysql

## Installation

1. Put `hichchi_starterpack` in your resources folder.
2. Edit `shared/config.lua`.
3. Set `Config.Ped.coords` to the NPC location.
4. Confirm `Config.Vehicle.garage` matches a valid qbx_garages garage ID.
5. Confirm every configured item exists in ox_inventory.
6. Add `ensure hichchi_starterpack` after its dependencies in `server.cfg`.

The database table creates automatically. The SQL file is also included for manual installation.

## NPC configuration

```lua
Config.Ped = {
    enabled = true,
    model = 's_m_m_highsec_01',
    coords = vec4(-268.83, -956.28, 31.22, 205.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    targetDistance = 2.0,
    targetLabel = 'Claim Starter Pack',
    targetIcon = 'fa-solid fa-gift'
}
```

`Config.RequireNearPed = true` keeps server-side distance protection enabled.

## Admin command

```text
/resetstarterpack [server id/citizenid/license]
```

This resets only the claim record. It does not remove rewards already received.

