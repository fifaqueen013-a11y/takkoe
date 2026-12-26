local ESX = exports['es_extended']:getSharedObject()

local function reply(src, msg, type)
    if src == 0 then
        print('[admin-items] ' .. msg)
    else
        TriggerClientEvent('admin-items:client:notify', src, msg, type or 'inform')
    end
end

local function mag(src)
    if src == 0 or Config.IedereenMag then return true end
    local xPlayer = ESX.GetPlayerFromId(src)
    return xPlayer ~= nil and Config.AdminGroepen[xPlayer.getGroup()] == true
end

-- Geeft het label terug als het item bestaat, anders nil
local function itemLabel(name)
    if GetResourceState('ox_inventory') == 'started' then
        local item = exports.ox_inventory:Items(name)
        return item and item.label or nil
    end
    return ESX.GetItemLabel(name)
end

local function giveItem(src, target, item, aantal)
    if not mag(src) then
        return reply(src, 'Je hebt geen toestemming. Zet je groep op admin (setgroup [id] admin in de server console).', 'error')
    end

    if not target or not item then
        return reply(src, 'Gebruik: /giveitem [id of me] [item] [aantal]', 'error')
    end

    local targetId = (target == 'me' and src ~= 0) and src or tonumber(target)
    local xTarget = targetId and ESX.GetPlayerFromId(targetId)
    if not xTarget then return reply(src, ('Speler %s is niet online.'):format(target), 'error') end

    item = item:lower()
    local label = itemLabel(item)
    if not label then return reply(src, ('Item "%s" bestaat niet.'):format(item), 'error') end

    local count = math.floor(tonumber(aantal) or 1)
    if count < 1 or count > Config.MaxAantal then
        return reply(src, ('Aantal moet tussen 1 en %d liggen.'):format(Config.MaxAantal), 'error')
    end

    if xTarget.canCarryItem and not xTarget.canCarryItem(item, count) then
        return reply(src, ('%s kan dit niet meer dragen.'):format(xTarget.getName()), 'error')
    end

    xTarget.addInventoryItem(item, count)
    reply(src, ('%dx %s gegeven aan %s.'):format(count, label, xTarget.getName()), 'success')
    if targetId ~= src then
        reply(targetId, ('Je hebt %dx %s gekregen.'):format(count, label), 'success')
    end
end

RegisterNetEvent('admin-items:server:giveItem', function(target, item, aantal)
    giveItem(source, target, item, aantal)
end)

-- Server console / txAdmin Live Console: gebruik "agiveitem [id] [item] [aantal]"
-- (ESX heeft zelf al een server-command "giveitem")
RegisterCommand('agiveitem', function(src, args)
    giveItem(src, args[1], args[2], args[3])
end, true)
