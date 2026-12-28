local ESX = exports['es_extended']:getSharedObject()

---------------------------------------------------------------------
-- Hulpfuncties
---------------------------------------------------------------------
local function parseTime(str)
    local y, m, d, h, mi = str:match('(%d+)-(%d+)-(%d+)%s+(%d+):(%d+)')
    assert(y, ('[kerst-hunt] Ongeldige tijd in config: %s'):format(str))
    return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = tonumber(h), min = tonumber(mi), sec = 0 })
end

local function formatMoney(n)
    local s = tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1.'):reverse()
    return '€' .. s:gsub('^%.', '')
end

local function notify(target, data)
    data.duration = data.duration or 7000
    data.position = data.position or 'top'
    TriggerClientEvent('ox_lib:notify', target, data)
end

local function webhook(title, description, color)
    if Config.Webhook == '' then return end
    PerformHttpRequest(Config.Webhook, function() end, 'POST', json.encode({
        username = 'Christmas Hunt',
        embeds = { { title = title, description = description, color = color or 15158332,
                     footer = { text = os.date('%d-%m-%Y %H:%M:%S') } } },
    }), { ['Content-Type'] = 'application/json' })
end

local function weightedPick(weights)
    local total = 0
    for _, w in pairs(weights) do total = total + w end
    local r = math.random() * total
    local last
    for key, w in pairs(weights) do
        last = key
        r = r - w
        if r <= 0 then return key end
    end
    return last
end

local function isAdmin(src)
    if src == 0 then return true end
    local xPlayer = ESX.GetPlayerFromId(src)
    if xPlayer and Config.AdminGroepen[xPlayer.getGroup()] == true then return true end
    TriggerClientEvent('ox_lib:notify', src, { title = 'Christmas Hunt', type = 'error',
        description = 'Geen toestemming. Maak jezelf admin: setgroup [id] admin (in de server console).' })
    return false
end

---------------------------------------------------------------------
-- Event status
---------------------------------------------------------------------
local eventStart = parseTime(Config.Event.start)
local eventEinde = parseTime(Config.Event.einde)

local SantaById = {}
local TotaalSantas = #Config.Kerstmannen
for _, santa in ipairs(Config.Kerstmannen) do
    assert(not SantaById[santa.id], ('[kerst-hunt] Dubbel kerstman-id: %s'):format(santa.id))
    assert(Config.Groottes[santa.grootte], ('[kerst-hunt] Onbekende grootte bij kerstman %s'):format(santa.id))
    santa.vanafTijd = santa.vanaf and parseTime(santa.vanaf) or nil
    SantaById[santa.id] = santa
end

local function isEventActive()
    if Config.Event.testModus then return true end
    local now = os.time()
    return now >= eventStart and now < eventEinde
end

local function isSantaActive(santa)
    return isEventActive() and (not santa.vanafTijd or os.time() >= santa.vanafTijd)
end

local function activeSantaIds()
    local ids = {}
    for _, santa in ipairs(Config.Kerstmannen) do
        if isSantaActive(santa) then ids[#ids + 1] = santa.id end
    end
    return ids
end

---------------------------------------------------------------------
-- Database
---------------------------------------------------------------------
local claimsCache = {}   -- identifier -> { [santaId] = beloningLabel }
local globalClaimed = {} -- santaId -> identifier (alleen globale modus)

MySQL.ready(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `kersthunt_claims` (
            `identifier` VARCHAR(60) NOT NULL,
            `santa_id` INT NOT NULL,
            `reward` VARCHAR(255) NULL,
            `claimed_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`identifier`, `santa_id`)
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `kersthunt_global` (
            `santa_id` INT NOT NULL PRIMARY KEY,
            `identifier` VARCHAR(60) NOT NULL,
            `claimed_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `kersthunt_completed` (
            `identifier` VARCHAR(60) NOT NULL PRIMARY KEY,
            `completed_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
        )
    ]])

    if Config.Modus == 'globaal' then
        local rows = MySQL.query.await('SELECT santa_id, identifier FROM kersthunt_global')
        for _, row in ipairs(rows or {}) do globalClaimed[row.santa_id] = row.identifier end
    end
end)

local function getClaims(identifier)
    if claimsCache[identifier] then return claimsCache[identifier] end
    local claims = {}
    local rows = MySQL.query.await('SELECT santa_id, reward FROM kersthunt_claims WHERE identifier = ?', { identifier })
    for _, row in ipairs(rows or {}) do claims[row.santa_id] = row.reward or '?' end
    claimsCache[identifier] = claims
    return claims
end

local function countTable(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

---------------------------------------------------------------------
-- Beloningen
---------------------------------------------------------------------
local function itemLabel(name)
    return (ESX.GetItemLabel and ESX.GetItemLabel(name)) or name
end

local function rollReward(santa)
    local soort = weightedPick(Config.Groottes[santa.grootte].kans)
    local cadeau = Config.Cadeaus[soort]
    local optie = cadeau.opties[math.random(#cadeau.opties)]

    local reward = { soort = soort, cadeauLabel = cadeau.label, geld = 0, items = optie.items or {} }
    if optie.geld then
        local min, max = optie.geld[1], optie.geld[2]
        reward.geld = min == max and min or math.floor(math.random(min, max) / 100) * 100
    end

    local delen = {}
    if reward.geld > 0 then delen[#delen + 1] = formatMoney(reward.geld) end
    for _, item in ipairs(reward.items) do
        delen[#delen + 1] = ('%dx %s'):format(item.aantal, itemLabel(item.naam))
    end
    reward.label = table.concat(delen, ' + ')
    return reward
end

local function canCarry(xPlayer, items)
    if not xPlayer.canCarryItem then return true end
    for _, item in ipairs(items) do
        if not xPlayer.canCarryItem(item.naam, item.aantal) then return false end
    end
    return true
end

local function giveReward(xPlayer, geld, items, reden)
    if geld and geld > 0 then
        xPlayer.addAccountMoney(Config.GeldAccount, geld, reden)
    end
    for _, item in ipairs(items or {}) do
        xPlayer.addInventoryItem(item.naam, item.aantal)
    end
end

local function checkComplete(src, xPlayer, claims)
    if Config.Modus ~= 'persoonlijk' then return end
    if countTable(claims) < TotaalSantas then return end

    local inserted = MySQL.update.await('INSERT IGNORE INTO kersthunt_completed (identifier) VALUES (?)', { xPlayer.identifier })
    if inserted == 0 then return end

    local bonus = Config.CompleetBonus
    giveReward(xPlayer, bonus.geld, bonus.items, 'Christmas Hunt compleet')

    notify(src, {
        title = '🏆 ' .. bonus.titel,
        description = ('Je hebt alle %d kerstmannen gevonden! Bonus: %s'):format(TotaalSantas, formatMoney(bonus.geld)),
        type = 'success', duration = 15000,
    })

    if bonus.aankondigen then
        notify(-1, {
            title = '🎅 Christmas Hunt',
            description = ('%s heeft alle kerstmannen gevonden en is een %s!'):format(xPlayer.getName(), bonus.titel),
            type = 'inform', duration = 12000,
        })
    end

    -- Koppel hier je eigen titelsysteem aan:
    -- AddEventHandler('kersthunt:server:completed', function(src, identifier, titel) ... end)
    TriggerEvent('kersthunt:server:completed', src, xPlayer.identifier, bonus.titel)
    webhook('🏆 Verzameling compleet', ('**%s** (%s) heeft alle kerstmannen gevonden.'):format(xPlayer.getName(), xPlayer.identifier), 15844367)
end

---------------------------------------------------------------------
-- Callbacks
---------------------------------------------------------------------
lib.callback.register('kersthunt:server:getState', function(src)
    if not isEventActive() then return { active = false } end

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return { active = false } end

    local weg = {}
    if Config.Modus == 'globaal' then
        for id in pairs(globalClaimed) do weg[#weg + 1] = id end
    end

    -- Keys als string, zodat de tabel altijd goed over het netwerk gaat
    local claimed = {}
    for id, label in pairs(getClaims(xPlayer.identifier)) do claimed[tostring(id)] = label end

    return {
        active = true,
        santas = activeSantaIds(),
        claimed = claimed,
        weg = weg,
        compleet = MySQL.scalar.await('SELECT 1 FROM kersthunt_completed WHERE identifier = ?', { xPlayer.identifier }) ~= nil,
    }
end)

local cooldown = {}

lib.callback.register('kersthunt:server:claim', function(src, santaId)
    if not isEventActive() then return false, 'Het event is afgelopen.' end

    local now = GetGameTimer()
    if cooldown[src] and now - cooldown[src] < 2000 then return false, 'Rustig aan!' end
    cooldown[src] = now

    local santa = SantaById[tonumber(santaId)]
    if not santa or not isSantaActive(santa) then return false, 'Deze kerstman bestaat niet (meer).' end

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return false, 'Speler niet geladen.' end

    -- Afstand controleren (anti-cheat)
    local size = Config.Groottes[santa.grootte]
    local dist = #(GetEntityCoords(GetPlayerPed(src)) - santa.coords.xyz)
    if dist > size.bereik + 5.0 then
        webhook('⚠️ Verdachte claim', ('**%s** (%s) probeerde kerstman #%d te claimen op %.1fm afstand.'):format(
            GetPlayerName(src), xPlayer.identifier, santa.id, dist), 15105570)
        return false, 'Je bent te ver weg.'
    end

    local identifier = xPlayer.identifier
    local claims = getClaims(identifier)
    if claims[santa.id] then return false, 'Je hebt deze kerstman al gevonden.', true end
    if Config.Modus == 'globaal' and globalClaimed[santa.id] then return false, 'Iemand anders was je voor!', true end

    local reward = rollReward(santa)
    if not canCarry(xPlayer, reward.items) then
        return false, 'Je zakken zitten vol! Maak ruimte en probeer het opnieuw.'
    end

    -- De database voorkomt dubbel claimen, ook bij gelijktijdige verzoeken
    if Config.Modus == 'globaal' then
        local ok = MySQL.update.await('INSERT IGNORE INTO kersthunt_global (santa_id, identifier) VALUES (?, ?)', { santa.id, identifier })
        if ok == 0 then return false, 'Iemand anders was je voor!', true end
    end

    local inserted = MySQL.update.await('INSERT IGNORE INTO kersthunt_claims (identifier, santa_id, reward) VALUES (?, ?, ?)',
        { identifier, santa.id, reward.label })
    if inserted == 0 then
        claims[santa.id] = claims[santa.id] or '?'
        return false, 'Je hebt deze kerstman al gevonden.', true
    end

    claims[santa.id] = reward.label
    giveReward(xPlayer, reward.geld, reward.items, ('Christmas Hunt kerstman #%d'):format(santa.id))

    if Config.Modus == 'globaal' then
        globalClaimed[santa.id] = identifier
        TriggerClientEvent('kersthunt:client:removeSanta', -1, santa.id)
    end

    webhook('🎁 Kerstman gevonden', ('**%s** (%s) vond kerstman #%d (%s, %s)\n%s: %s\nVoortgang: %d/%d'):format(
        xPlayer.getName(), identifier, santa.id, santa.gebied, size.label, reward.cadeauLabel, reward.label,
        countTable(claims), TotaalSantas), 3066993)

    SetTimeout(500, function() checkComplete(src, xPlayer, claims) end)

    return true, reward.label, reward.cadeauLabel, countTable(claims), TotaalSantas
end)

---------------------------------------------------------------------
-- Leaderboard
---------------------------------------------------------------------
local leaderboardCache, leaderboardTime = nil, 0

local function loadLeaderboard()
    if leaderboardCache and os.time() - leaderboardTime < Config.Leaderboard.cacheSeconden then
        return leaderboardCache
    end

    local rows = MySQL.query.await([[
        SELECT c.identifier,
               COUNT(*) AS gevonden,
               UNIX_TIMESTAMP(MAX(c.claimed_at)) AS laatste,
               MAX(u.firstname) AS firstname,
               MAX(u.lastname) AS lastname
        FROM kersthunt_claims c
        LEFT JOIN users u ON u.identifier = c.identifier
        GROUP BY c.identifier
        ORDER BY gevonden DESC, laatste ASC
    ]]) or {}

    local list = {}
    for i, row in ipairs(rows) do
        local naam = row.firstname and (row.firstname .. ' ' .. (row.lastname or '')) or 'Onbekend'
        list[i] = { identifier = row.identifier, naam = naam, gevonden = row.gevonden }
    end

    leaderboardCache, leaderboardTime = list, os.time()
    return list
end

lib.callback.register('kersthunt:server:getLeaderboard', function(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    local list = loadLeaderboard()

    local top, mijnPositie, mijnGevonden = {}, nil, 0
    for i, entry in ipairs(list) do
        if i <= Config.Leaderboard.top then
            top[i] = { naam = entry.naam, gevonden = entry.gevonden }
        end
        if xPlayer and entry.identifier == xPlayer.identifier then
            mijnPositie, mijnGevonden = i, entry.gevonden
        end
    end

    return { top = top, totaal = TotaalSantas, deelnemers = #list, mijnPositie = mijnPositie, mijnGevonden = mijnGevonden }
end)

---------------------------------------------------------------------
-- Status loop: opening, sluiting, nieuwe kerstmannen en auto-hints
---------------------------------------------------------------------
local function broadcastHint(santa)
    notify(-1, {
        title = ('🎅 Hint: kerstman #%d'):format(santa.id),
        description = santa.hint,
        type = 'inform', duration = 15000,
    })
end

local autoHints = {}
for i, h in ipairs(Config.AutoHints) do autoHints[i] = { tijd = parseTime(h.tijd), id = h.id } end

CreateThread(function()
    local lastKey
    local sentHints = {}

    while true do
        local active = isEventActive()
        local ids = active and activeSantaIds() or {}
        local key = active and table.concat(ids, ',') or 'uit'

        if lastKey and key ~= lastKey then
            TriggerClientEvent('kersthunt:client:refresh', -1)

            if lastKey == 'uit' then
                notify(-1, { title = Config.Aankondiging.titel,
                    description = Config.Aankondiging.tekst:format(TotaalSantas), duration = 20000 })
            elseif key == 'uit' then
                notify(-1, { title = '🎄 Christmas Hunt', type = 'inform', duration = 15000,
                    description = 'Het event is afgelopen! Bedankt voor het zoeken en fijne feestdagen.' })
            else
                notify(-1, { title = '🎅 Christmas Hunt', type = 'inform', duration = 15000,
                    description = 'Er is een extra kerstman verschenen! Kijk snel in je /' .. Config.BoekCommand })
            end
        end
        lastKey = key

        if active then
            local now = os.time()
            for i, h in ipairs(autoHints) do
                -- Alleen binnen 2 minuten na het tijdstip, zodat een herstart geen oude hints opnieuw stuurt
                if not sentHints[i] and now >= h.tijd and now < h.tijd + 120 and SantaById[h.id] then
                    sentHints[i] = true
                    broadcastHint(SantaById[h.id])
                end
            end
        end

        Wait(30000)
    end
end)

-- Status in de server console bij het starten
CreateThread(function()
    Wait(2000)
    print(('[kerst-hunt] Event %s | %d kerstmannen | start %s, einde %s | servertijd nu %s%s'):format(
        isEventActive() and '^2ACTIEF^7' or '^1NIET ACTIEF^7', TotaalSantas, Config.Event.start, Config.Event.einde,
        os.date('%Y-%m-%d %H:%M'), Config.Event.testModus and ' | testModus AAN' or ''))
end)

AddEventHandler('playerDropped', function()
    cooldown[source] = nil
end)

---------------------------------------------------------------------
-- Admin commands
---------------------------------------------------------------------
local function reply(src, msg)
    if src == 0 then print('[kerst-hunt] ' .. msg) else notify(src, { title = 'Christmas Hunt', description = msg }) end
end

RegisterCommand('kersthint', function(src, args)
    if not isAdmin(src) then return end
    local santa = SantaById[tonumber(args[1] or '')]
    if not santa then return reply(src, 'Gebruik: /kersthint [id]') end
    broadcastHint(santa)
end, false)

RegisterCommand('kerststatus', function(src)
    if not isAdmin(src) then return end
    local spelers = MySQL.scalar.await('SELECT COUNT(DISTINCT identifier) FROM kersthunt_claims') or 0
    local claims = MySQL.scalar.await('SELECT COUNT(*) FROM kersthunt_claims') or 0
    local compleet = MySQL.scalar.await('SELECT COUNT(*) FROM kersthunt_completed') or 0
    reply(src, ('Actief: %s | Kerstmannen: %d/%d actief | Spelers: %d | Claims: %d | Compleet: %d'):format(
        isEventActive() and 'ja' or 'nee', #activeSantaIds(), TotaalSantas, spelers, claims, compleet))
end, false)

RegisterCommand('kerstreset', function(src, args)
    if not isAdmin(src) then return end
    local target = tonumber(args[1] or '')
    local xTarget = target and ESX.GetPlayerFromId(target)
    if not xTarget then return reply(src, 'Gebruik: /kerstreset [server id]') end

    MySQL.update.await('DELETE FROM kersthunt_claims WHERE identifier = ?', { xTarget.identifier })
    MySQL.update.await('DELETE FROM kersthunt_completed WHERE identifier = ?', { xTarget.identifier })
    claimsCache[xTarget.identifier] = nil
    leaderboardCache = nil
    TriggerClientEvent('kersthunt:client:refresh', target)
    reply(src, ('Voortgang van %s is gereset.'):format(xTarget.getName()))
end, false)

RegisterCommand('kersttp', function(src, args)
    if src == 0 then return print('[kerst-hunt] Dit command werkt alleen in het spel.') end
    if not isAdmin(src) then return end
    local santa = SantaById[tonumber(args[1] or '')]
    if not santa then return reply(src, 'Gebruik: /kersttp [id]') end
    SetEntityCoords(GetPlayerPed(src), santa.coords.x + 1.5, santa.coords.y, santa.coords.z, false, false, false, false)
end, false)

RegisterCommand('kerstdebug', function(src)
    if src == 0 then return print('[kerst-hunt] Dit command werkt alleen in het spel.') end
    if not isAdmin(src) then return end
    TriggerClientEvent('kersthunt:client:toggleDebug', src)
end, false)
