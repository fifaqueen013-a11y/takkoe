local ESX = GetResourceState('es_extended') ~= 'missing' and exports['es_extended']:getSharedObject() or nil

local function reply(src, msg)
    if src == 0 then
        print('[jumpscare] ' .. msg)
    else
        TriggerClientEvent('chat:addMessage', src, { args = { 'Jumpscare', msg } })
    end
end

local function mag(src)
    if src == 0 then return true end -- server console / txAdmin Live Console
    if IsPlayerAceAllowed(src, 'command.js') then return true end
    if ESX then
        local xPlayer = ESX.GetPlayerFromId(src)
        return xPlayer ~= nil and Config.AdminGroepen[xPlayer.getGroup()] == true
    end
    return false
end

local function scare(target)
    TriggerClientEvent('jumpscare:client:start', target, {
        duur = Config.Duur,
        volume = Config.Volume,
        schudden = Config.Schudden,
        afbeelding = Config.Afbeelding,
        geluid = Config.Geluid,
    })
end

-- Gebruik: js [id]   of   js all
RegisterCommand('js', function(src, args)
    if not mag(src) then return reply(src, 'Geen toestemming.') end

    local arg = args[1]
    if not arg then return reply(src, 'Gebruik: js [id]  of  js all') end

    if arg == 'all' then
        for _, id in ipairs(GetPlayers()) do scare(tonumber(id)) end
        return reply(src, ('Jumpscare gestuurd naar %d speler(s).'):format(#GetPlayers()))
    end

    local target = tonumber(arg)
    if not target or not GetPlayerName(target) then
        return reply(src, ('Speler %s is niet online.'):format(arg))
    end

    scare(target)
    reply(src, ('Jumpscare gestuurd naar %s (%d).'):format(GetPlayerName(target), target))
end, false)
