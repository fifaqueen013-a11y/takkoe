local bezig = false

RegisterNetEvent('jumpscare:client:start', function(opts)
    if bezig then return end
    bezig = true

    SendNUIMessage({ action = 'start', opts = opts })
    if opts.schudden then ShakeGameplayCam('LARGE_EXPLOSION_SHAKE', 0.8) end

    SetTimeout(opts.duur, function()
        SendNUIMessage({ action = 'stop' })
        StopGameplayCamShaking(true)
        bezig = false
    end)
end)
