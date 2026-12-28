local ESX = exports['es_extended']:getSharedObject()

local SantaById = {}
for _, santa in ipairs(Config.Kerstmannen) do SantaById[santa.id] = santa end

local state = { active = false, claimed = {}, santas = {} }
local points = {}       -- santaId -> lib.point
local textUiOwner = nil -- welke kerstman de [E]-melding toont
local busy = false
local announced = false
local warnedModel = false

---------------------------------------------------------------------
-- Kerstman spawnen / verwijderen
---------------------------------------------------------------------
local function hideTextUi(id)
    if textUiOwner and (id == nil or textUiOwner == id) then
        lib.hideTextUI()
        textUiOwner = nil
    end
end

local function resolveModel(models)
    if type(models) ~= 'table' then models = { models } end
    for _, name in ipairs(models) do
        if IsModelInCdimage(joaat(name)) and IsModelAPed(joaat(name)) then return name end
    end
end

local function getModel(santa)
    local name = resolveModel(santa.model or Config.Model)
    if not name then
        if not warnedModel then
            warnedModel = true
            print(('[kerst-hunt] Geen kerstman-model gevonden, %s wordt gebruikt. Zet de addon ped in kerst-hunt/stream.'):format(Config.ReserveModel))
        end
        name = Config.ReserveModel
    end
    return joaat(name)
end

-- Zoek de echte grond onder de kerstman (dak, galerij, perron, ...)
local function findGround(c)
    local fallback = Config.CoordsZijnSpelerPositie and (c.z - 1.0) or c.z
    RequestCollisionAtCoord(c.x, c.y, c.z)
    for _ = 1, 20 do
        local found, z = GetGroundZFor_3dCoord(c.x, c.y, c.z + 0.5, false)
        -- Alleen accepteren als de grond dicht bij de opgegeven hoogte ligt
        if found and math.abs(z - fallback) < 3.0 then return z end
        Wait(50)
    end
    return fallback
end

local function spawnSanta(point)
    local santa = point.santa
    local size = Config.Groottes[santa.grootte]
    local model = getModel(santa)
    lib.requestModel(model, 10000)

    -- Punt kan verwijderd zijn terwijl het model laadde
    if point.removed or point.ped then
        SetModelAsNoLongerNeeded(model)
        return
    end

    local c = santa.coords
    local ground = findGround(c)
    if point.removed or point.ped then
        SetModelAsNoLongerNeeded(model)
        return
    end

    local ped = CreatePed(4, model, c.x, c.y, ground, c.w, false, true)
    SetModelAsNoLongerNeeded(model)

    SetEntityHeading(ped, c.w)
    SetEntityInvincible(ped, true)
    SetEntityCanBeDamaged(ped, false)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    SetPedDiesWhenInjured(ped, false)
    SetPedCanBeTargetted(ped, false)

    -- Precies met de voeten op de grond zetten (werkt voor elk model)
    SetEntityCoordsNoOffset(ped, c.x, c.y, ground + 1.0, false, false, false)
    Wait(0)
    local feet = GetPedBoneCoords(ped, 0x3779, 0.0, 0.0, 0.0) -- SKEL_L_Foot
    local feetOffset = GetEntityCoords(ped).z - feet.z + 0.08 -- afstand van ped-midden tot zool
    if feetOffset < 0.5 or feetOffset > 1.5 then feetOffset = 1.0 end
    SetEntityCoordsNoOffset(ped, c.x, c.y, ground + feetOffset, false, false, false)
    FreezeEntityPosition(ped, true)

    if Config.Scenario then TaskStartScenarioInPlace(ped, Config.Scenario, 0, true) end

    point.ped = ped
    point.scale = Config.Vergroten and size.schaal or 1.0
    point.ground = ground

    if point.scale ~= 1.0 then
        -- Collision schaalt niet mee, dus uitzetten zodat spelers niet tegen een onzichtbare ped lopen
        SetEntityCollision(ped, false, false)
        -- Richting uitrekenen uit de heading
        local h = math.rad(c.w)
        point.matrix = {
            vec3(-math.sin(h), math.cos(h), 0.0), -- forward
            vec3(math.cos(h), math.sin(h), 0.0),  -- right
            vec3(0.0, 0.0, 1.0),                  -- up
        }
        -- Voeten blijven op de grond als de kerstman groter of kleiner wordt
        point.matrixPos = vec3(c.x, c.y, ground + feetOffset * point.scale)
    end
end

local function drawMarker(point)
    local c = point.santa.coords
    local z = point.ground + 2.3 * point.scale + math.sin(GetGameTimer() / 400) * 0.15
    DrawMarker(2, c.x, c.y, z, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0,
        0.35 * point.scale, 0.35 * point.scale, 0.35 * point.scale, 220, 30, 30, 200, false, true, 2, false, nil, nil, false)
end

local function applyScale(point)
    local s, m, p = point.scale, point.matrix, point.matrixPos
    SetEntityMatrix(point.ped,
        m[1].x * s, m[1].y * s, m[1].z * s,
        m[2].x * s, m[2].y * s, m[2].z * s,
        m[3].x * s, m[3].y * s, m[3].z * s,
        p.x, p.y, p.z)
end

local function despawnSanta(point)
    if point.ped and DoesEntityExist(point.ped) then DeleteEntity(point.ped) end
    point.ped = nil
    hideTextUi(point.santa.id)
end

local function removeSanta(id)
    local point = points[id]
    if not point then return end
    point.removed = true
    despawnSanta(point)
    point:remove()
    points[id] = nil
end

local function clearAll()
    for id in pairs(points) do removeSanta(id) end
    hideTextUi()
end

---------------------------------------------------------------------
-- Claimen
---------------------------------------------------------------------
local function isClaimed(id)
    return state.claimed[tostring(id)] ~= nil
end

local function claim(santa)
    if busy then return end
    busy = true
    hideTextUi()

    local ok = lib.progressCircle({
        duration = Config.UitpakTijd,
        label = 'Cadeau uitpakken...',
        position = 'bottom',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'amb@prop_human_bum_bin@idle_b', clip = 'idle_d' },
    })

    if ok then
        local success, msg, cadeauLabel, gevonden, totaal = lib.callback.await('kersthunt:server:claim', false, santa.id)

        if success then
            state.claimed[tostring(santa.id)] = msg
            PlaySoundFrontend(-1, 'PICK_UP', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            lib.notify({
                title = ('🎁 %s gevonden!'):format(cadeauLabel),
                description = ('Je kreeg: %s\nVoortgang: %d/%d kerstmannen'):format(msg, gevonden, totaal),
                type = 'success', duration = 10000, position = 'top',
            })
            if Config.Modus == 'globaal' or Config.VerbergGevonden then removeSanta(santa.id) end
        else
            lib.notify({ title = 'Christmas Hunt', description = msg, type = 'error' })
            -- derde waarde = al geclaimd
            if cadeauLabel == true then
                state.claimed[tostring(santa.id)] = state.claimed[tostring(santa.id)] or '?'
                if Config.Modus == 'globaal' or Config.VerbergGevonden then removeSanta(santa.id) end
            end
        end
    end

    busy = false
end

---------------------------------------------------------------------
-- Punten
---------------------------------------------------------------------
local function createPoint(santa)
    local size = Config.Groottes[santa.grootte]
    local point = lib.points.new({
        coords = santa.coords.xyz,
        distance = size.zichtAfstand,
        santa = santa,
    })

    function point:onEnter()
        spawnSanta(self)
    end

    function point:onExit()
        despawnSanta(self)
    end

    function point:nearby()
        if not self.ped then return end
        if self.matrix then applyScale(self) end
        if Config.Markering then drawMarker(self) end

        local id = self.santa.id
        local canClaim = not busy and not isClaimed(id) and self.currentDistance <= size.bereik

        if canClaim then
            if textUiOwner ~= id then
                lib.showTextUI('[E] Cadeau ophalen', { icon = 'gift' })
                textUiOwner = id
            end
            if IsControlJustReleased(0, 38) then
                CreateThread(function() claim(self.santa) end)
            end
        else
            hideTextUi(id)
        end
    end

    points[santa.id] = point
end

---------------------------------------------------------------------
-- Status ophalen
---------------------------------------------------------------------
local function refresh()
    local data = lib.callback.await('kersthunt:server:getState', false) or { active = false }
    clearAll()

    state = data
    state.claimed = state.claimed or {}
    if not state.active then return end

    local weg = {}
    for _, id in ipairs(state.weg or {}) do weg[id] = true end

    for _, id in ipairs(state.santas) do
        local santa = SantaById[id]
        local hide = weg[id] or (isClaimed(id) and Config.VerbergGevonden)
        if santa and not hide then createPoint(santa) end
    end

    if not announced then
        announced = true
        lib.notify({
            title = Config.Aankondiging.titel,
            description = Config.Aankondiging.tekst:format(#Config.Kerstmannen),
            duration = 20000, position = 'top',
        })
    end
end

---------------------------------------------------------------------
-- Verzamelboek
---------------------------------------------------------------------
local function openBoek()
    local data = lib.callback.await('kersthunt:server:getState', false)
    if not data or not data.active then
        return lib.notify({ title = 'Christmas Hunt', description = 'Het event is op dit moment niet actief.', type = 'error' })
    end

    local actief = {}
    for _, id in ipairs(data.santas) do actief[id] = true end

    local claimed = data.claimed or {}
    local gevonden = 0
    for _ in pairs(claimed) do gevonden = gevonden + 1 end
    local totaal = #Config.Kerstmannen

    local options = {
        {
            title = ('Gevonden: %d / %d'):format(gevonden, totaal),
            description = data.compleet and ('🏆 Verzameling compleet! Je bent een %s.'):format(Config.CompleetBonus.titel)
                or ('Nog %d te gaan voor de bonus!'):format(totaal - gevonden),
            icon = 'gifts',
            progress = math.floor(gevonden / totaal * 100),
            colorScheme = 'red',
            readOnly = true,
        },
    }

    for _, santa in ipairs(Config.Kerstmannen) do
        local reward = claimed[tostring(santa.id)]
        local option = { readOnly = true }

        if reward then
            option.title = ('#%d  %s'):format(santa.id, santa.gebied)
            option.description = ('%s - %s'):format(Config.Groottes[santa.grootte].label, reward)
            option.icon = 'circle-check'
            option.iconColor = '#2ecc71'
        elseif not actief[santa.id] then
            option.title = ('#%d  🔒 Verrassing'):format(santa.id)
            option.description = 'Deze kerstman verschijnt later...'
            option.icon = 'lock'
        else
            option.title = ('#%d  ???'):format(santa.id)
            option.description = Config.ToonGebiedInBoek and ('Ergens in: %s'):format(santa.gebied) or 'Nog niet gevonden'
            option.icon = 'circle-question'
            option.iconColor = '#e74c3c'
        end

        options[#options + 1] = option
    end

    lib.registerContext({ id = 'kersthunt_boek', title = '🎅 Kerstmannen verzamelboek', options = options })
    lib.showContext('kersthunt_boek')
end

---------------------------------------------------------------------
-- Leaderboard
---------------------------------------------------------------------
local medailles = { '🥇', '🥈', '🥉' }

local function openLeaderboard()
    local data = lib.callback.await('kersthunt:server:getLeaderboard', false)
    if not data then return end

    local options = {
        {
            title = data.mijnPositie and ('Jouw positie: #%d'):format(data.mijnPositie) or 'Je staat nog niet op het leaderboard',
            description = ('%d / %d kerstmannen gevonden  |  %d deelnemers'):format(data.mijnGevonden, data.totaal, data.deelnemers),
            icon = 'user',
            readOnly = true,
        },
    }

    if #data.top == 0 then
        options[#options + 1] = { title = 'Nog niemand heeft een kerstman gevonden...', icon = 'snowflake', readOnly = true }
    end

    for i, entry in ipairs(data.top) do
        local klaar = entry.gevonden >= data.totaal
        options[#options + 1] = {
            title = ('%s  %s'):format(medailles[i] or ('#' .. i), entry.naam),
            description = ('%d / %d kerstmannen%s'):format(entry.gevonden, data.totaal, klaar and '  🏆' or ''),
            progress = math.floor(entry.gevonden / data.totaal * 100),
            colorScheme = klaar and 'yellow' or 'red',
            readOnly = true,
        }
    end

    lib.registerContext({ id = 'kersthunt_leaderboard', title = '🏆 Christmas Hunt Leaderboard', options = options })
    lib.showContext('kersthunt_leaderboard')
end

for _, loc in ipairs(Config.Leaderboard.locaties) do
    local point = lib.points.new({ coords = loc.coords, distance = 15.0 })
    local label = loc.label or 'Christmas Hunt Leaderboard'
    local shown = false

    function point:nearby()
        if Config.Leaderboard.marker then
            DrawMarker(29, self.coords.x, self.coords.y, self.coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                0.8, 0.8, 0.8, 200, 30, 30, 180, true, true, 2, false, nil, nil, false)
        end

        if self.currentDistance < 1.5 then
            if not shown then lib.showTextUI(('[E] %s'):format(label), { icon = 'trophy' }); shown = true end
            if IsControlJustReleased(0, 38) then openLeaderboard() end
        elseif shown then
            lib.hideTextUI(); shown = false
        end
    end

    function point:onExit()
        if shown then lib.hideTextUI(); shown = false end
    end
end

---------------------------------------------------------------------
-- Admin debug blips
---------------------------------------------------------------------
local debugBlips = nil

RegisterNetEvent('kersthunt:client:toggleDebug', function()
    if debugBlips then
        for _, blip in ipairs(debugBlips) do RemoveBlip(blip) end
        debugBlips = nil
        return lib.notify({ title = 'Christmas Hunt', description = 'Debug blips uit' })
    end

    debugBlips = {}
    for _, santa in ipairs(Config.Kerstmannen) do
        local blip = AddBlipForCoord(santa.coords.x, santa.coords.y, santa.coords.z)
        SetBlipSprite(blip, 781)
        SetBlipColour(blip, isClaimed(santa.id) and 2 or 1)
        SetBlipScale(blip, 0.8)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(('Kerstman #%d (%s)'):format(santa.id, santa.grootte))
        EndTextCommandSetBlipName(blip)
        debugBlips[#debugBlips + 1] = blip
    end
    lib.notify({ title = 'Christmas Hunt', description = 'Debug blips aan (alleen voor jou zichtbaar)' })
end)

---------------------------------------------------------------------
-- Events & commands
---------------------------------------------------------------------
RegisterNetEvent('kersthunt:client:refresh', refresh)

RegisterNetEvent('kersthunt:client:removeSanta', function(id)
    state.weg = state.weg or {}
    state.weg[#state.weg + 1] = id
    removeSanta(id)
end)

RegisterNetEvent('esx:playerLoaded', function()
    Wait(2000)
    refresh()
end)

RegisterNetEvent('esx:onPlayerLogout', function()
    clearAll()
    state = { active = false, claimed = {}, santas = {} }
end)

-- Controle: laat zien wat het script bij jou doet (F8 of chat: /kerstcheck)
RegisterCommand('kerstcheck', function()
    local data = lib.callback.await('kersthunt:server:getState', false) or {}
    local pos = GetEntityCoords(PlayerPedId())
    local aantal, gespawnd, dichtstbij, afstand = 0, 0, nil, math.huge
    for id, point in pairs(points) do
        aantal = aantal + 1
        if point.ped and DoesEntityExist(point.ped) then gespawnd = gespawnd + 1 end
        local d = #(pos - point.santa.coords.xyz)
        if d < afstand then dichtstbij, afstand = id, d end
    end
    local model = resolveModel(Config.Model) or (Config.ReserveModel .. ' (reserve: geen kerstman-addon gevonden)')
    local regels = {
        ('Event actief: %s'):format(data.active and 'JA' or 'NEE (zet altijdAan = true in config.lua)'),
        ('Kerstmannen geladen: %d, nu zichtbaar: %d'):format(aantal, gespawnd),
        ('Model: %s'):format(model),
        dichtstbij and ('Dichtstbijzijnde: #%d (%s) op %.0f meter'):format(dichtstbij, SantaById[dichtstbij].gebied, afstand) or 'Geen kerstmannen geladen',
    }
    for _, r in ipairs(regels) do print('[kerst-hunt] ' .. r) end
    lib.notify({ title = 'Kerst check', description = table.concat(regels, '\n'), duration = 15000 })
end, false)

RegisterCommand(Config.BoekCommand, openBoek, false)
if Config.Leaderboard.command then
    RegisterCommand(Config.Leaderboard.command, openLeaderboard, false)
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    clearAll()
    if debugBlips then for _, blip in ipairs(debugBlips) do RemoveBlip(blip) end end
end)

-- Zorg dat het kerstman-model (en het reservemodel) nooit als gewone voorbijganger rondloopt
CreateThread(function()
    local names = type(Config.Model) == 'table' and { table.unpack(Config.Model) } or { Config.Model }
    names[#names + 1] = Config.ReserveModel
    for _, name in ipairs(names) do
        local hash = joaat(name)
        if IsModelInCdimage(hash) then SetPedModelIsSuppressed(hash, true) end
    end
end)

-- Bij (her)starten van de resource terwijl je al in de server zit
CreateThread(function()
    while not ESX.IsPlayerLoaded() do Wait(1000) end
    refresh()
end)
