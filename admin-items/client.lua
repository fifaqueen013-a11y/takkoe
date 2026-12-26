-- Client command, zodat /giveitem in de chat en giveitem in F8 allebei werken
RegisterCommand('giveitem', function(_, args)
    TriggerServerEvent('admin-items:server:giveItem', args[1], args[2], args[3])
end, false)

TriggerEvent('chat:addSuggestion', '/giveitem', 'Geef een item aan een speler', {
    { name = 'id', help = 'Server ID van de speler, of "me" voor jezelf' },
    { name = 'item', help = 'Naam van het item, bijv. repairkit' },
    { name = 'aantal', help = 'Aantal (standaard 1)' },
})

RegisterNetEvent('admin-items:client:notify', function(msg, type)
    if GetResourceState('ox_lib') == 'started' then
        exports.ox_lib:notify({ title = 'Give item', description = msg, type = type })
    else
        TriggerEvent('chat:addMessage', { args = { 'Give item', msg } })
    end
end)
