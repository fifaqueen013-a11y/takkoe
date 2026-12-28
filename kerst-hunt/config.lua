Config = {}

---------------------------------------------------------------------
-- EVENT
---------------------------------------------------------------------
-- Tijden in de tijdzone van de SERVER (formaat: 'JJJJ-MM-DD UU:MM').
-- Het event sluit op 'einde'. 27 dec 00:00 = 26 december om middernacht.
Config.Event = {
    start = '2026-12-23 00:00',
    einde = '2026-12-27 00:00',
    -- true = kerstmannen staan ALTIJD aan, de datums hierboven worden genegeerd.
    -- false = alleen tussen start en einde.
    altijdAan = true,
}

-- 'persoonlijk' = iedere speler kan iedere kerstman 1x claimen (aanbevolen)
-- 'globaal'     = de eerste speler die hem vindt krijgt het cadeau, daarna verdwijnt hij voor iedereen
Config.Modus = 'persoonlijk'

-- Persoonlijke modus: kerstman verdwijnt voor de speler die hem gevonden heeft.
-- false = hij blijft staan, maar kan niet nog een keer geclaimd worden.
Config.VerbergGevonden = true

-- Geld gaat naar dit ESX-account: 'money' (contant) of 'bank'
Config.GeldAccount = 'money'

-- ESX-groepen die de admin-commands mogen gebruiken
Config.AdminGroepen = { admin = true, superadmin = true }

-- Discord webhook voor logs (claims, complete verzamelingen). Leeg = uit.
Config.Webhook = ''

---------------------------------------------------------------------
-- KERSTMAN MODEL
---------------------------------------------------------------------
-- Naam van de kerstman-ped. GTA heeft ZELF GEEN kerstman: je hebt een addon ped nodig.
-- Zet de bestanden van de addon ped in de map kerst-hunt/stream (zie README) en zet de modelnaam hieronder.
-- Bestaat het model niet, dan wordt Config.ReserveModel gebruikt (een gewone oude man).
-- Je mag meerdere namen opgeven: de eerste die bestaat wordt gebruikt.
-- Sleep de addon-bestanden in kerst-hunt/stream en zet hier de bestandsnaam (zonder .ydd/.yft) bij als die er niet tussen staat.
Config.Model = { 'santaclaus', 'santa_claus', 'santa', 'Santa', 'SantaClaus', 'hitmansanta', 'papanoel' }
Config.ReserveModel = 'a_m_o_genstreet_01'

-- Rode pijl boven elke event-kerstman, zodat je hem niet verwart met gewone voorbijgangers.
-- Vooral nodig als je (nog) geen kerstman-addon ped hebt.
Config.Markering = true

-- Animatie/scenario van de kerstman (nil = stilstaan)
Config.Scenario = 'WORLD_HUMAN_STAND_IMPATIENT'

-- De coords hieronder zijn speler-posities (zoals /coords ze geeft): de kerstman wordt 1.0 lager op de grond gezet.
Config.CoordsZijnSpelerPositie = true

-- Kerstmannen echt groter/kleiner maken volgens hun grootte (klein/groot/mega).
-- false = alle kerstmannen normaal formaat (grootte bepaalt dan alleen de kansen en zichtafstand).
Config.Vergroten = true

-- Hoe lang het uitpakken duurt (ms)
Config.UitpakTijd = 4000

---------------------------------------------------------------------
-- GROOTTES
---------------------------------------------------------------------
-- schaal       = grootte van de kerstman
-- bereik       = afstand waarop je [E] kunt drukken
-- zichtAfstand = afstand waarop de kerstman verschijnt
-- kans         = kans op elk soort cadeau (hoeft niet op 100 uit te komen)
--   De grootte bepaalt NIET vast de beloning: een kleine kerstman kan ook een zeldzaam cadeau hebben.
Config.Groottes = {
    klein   = { label = 'Kleine kerstman',  schaal = 0.6, bereik = 1.5, zichtAfstand = 60,
                kans = { klein = 35, middel = 30, groot = 17, speciaal = 10, zeldzaam = 8 } },
    normaal = { label = 'Normale kerstman', schaal = 1.0, bereik = 2.0, zichtAfstand = 100,
                kans = { klein = 40, middel = 30, groot = 15, speciaal = 10, zeldzaam = 5 } },
    groot   = { label = 'Grote kerstman',   schaal = 1.8, bereik = 3.0, zichtAfstand = 150,
                kans = { klein = 30, middel = 30, groot = 22, speciaal = 10, zeldzaam = 8 } },
    mega    = { label = 'Mega kerstman',    schaal = 3.5, bereik = 5.0, zichtAfstand = 250,
                kans = { klein = 10, middel = 25, groot = 30, speciaal = 20, zeldzaam = 15 } },
}

---------------------------------------------------------------------
-- CADEAUS
---------------------------------------------------------------------
-- Iedere speler krijgt per kerstman een eigen, willekeurige beloning.
-- Zo kan er niet onderling besproken worden wat in welke kerstman zit.
-- Per cadeau wordt 1 optie gekozen. Een optie kan geld, items of allebei geven.
-- Let op: de itemnamen moeten bestaan in je inventory (ESX items / ox_inventory)!
Config.Cadeaus = {
    klein = {
        label = 'Klein cadeau',
        opties = {
            { geld = { 2500, 5000 } },
            { items = { { naam = 'repairkit', aantal = 1 } } },
        },
    },
    middel = {
        label = 'Middel cadeau',
        opties = {
            { geld = { 5000, 10000 } },
            { items = { { naam = 'lucky_ticket', aantal = 1 } } },
        },
    },
    groot = {
        label = 'Groot cadeau',
        opties = {
            { geld = { 15000, 20000 } },
        },
    },
    speciaal = {
        label = 'Speciaal cadeau',
        opties = {
            { items = { { naam = 'kerst_muts', aantal = 1 } } },
            { items = { { naam = 'kerst_trui', aantal = 1 } } },
        },
    },
    zeldzaam = {
        label = 'Zeldzaam cadeau',
        opties = {
            { geld = { 30000, 30000 }, items = { { naam = 'mysterybox', aantal = 1 } } },
        },
    },
}

-- Bonus voor wie ALLE kerstmannen heeft gevonden (alleen in persoonlijke modus)
Config.CompleetBonus = {
    geld = 50000,
    items = { { naam = 'kerst_accessoire', aantal = 1 } },
    titel = 'Ultieme Christmas Hunter', -- zie README: koppel dit aan je eigen titelsysteem
    aankondigen = true,                 -- server-brede melding
}

---------------------------------------------------------------------
-- VERZAMELBOEK & LEADERBOARD
---------------------------------------------------------------------
Config.BoekCommand = 'kerstboek'
Config.ToonGebiedInBoek = true -- toon het gebied van nog niet gevonden kerstmannen

Config.Leaderboard = {
    command = 'kerstleaderboard', -- false = geen command
    top = 15,                     -- hoeveel spelers tonen
    cacheSeconden = 30,
    -- Plekken waar je met [E] het leaderboard opent. Voeg hier je coords toe:
    locaties = {
        -- { coords = vec3(0.0, 0.0, 0.0), label = 'Christmas Hunt Leaderboard' },
    },
    marker = true,
}

---------------------------------------------------------------------
-- AANKONDIGING
---------------------------------------------------------------------
Config.Aankondiging = {
    titel = '🎅 THE GREAT CHRISTMAS HUNT 🎄',
    tekst = 'Er zijn %d kerstmannen verstopt over de hele map! Vind ze allemaal voor een speciale bonus. Bekijk je voortgang met /kerstboek.',
}

-- Automatische hints: op 'tijd' krijgt iedereen de hint van kerstman 'id' te zien.
Config.AutoHints = {
    { tijd = '2026-12-24 20:00', id = 3 },
    { tijd = '2026-12-25 20:00', id = 10 },
    { tijd = '2026-12-26 18:00', id = 19 },
}

---------------------------------------------------------------------
-- KERSTMANNEN
---------------------------------------------------------------------
-- id      = vast nummer (NIET veranderen tijdens het event, de voortgang hangt eraan)
-- grootte = klein / normaal / groot / mega
-- vanaf   = (optioneel) kerstman verschijnt pas vanaf dit moment, bijv. verrassing op 1e kerstdag
Config.Kerstmannen = {
    { id = 1,  coords = vec4(-3413.2808, 965.0436, 11.9110, 3.1985),     grootte = 'klein',   gebied = 'Chumash',
      hint = 'Hij geniet van het uitzicht op de galerij aan de westkust.' },
    { id = 2,  coords = vec4(-1128.0944, 2695.4231, 18.8004, 82.5244),   grootte = 'groot',   gebied = 'Route 68',
      hint = 'Ergens waar de rivier onder de weg door stroomt.' },
    { id = 3,  coords = vec4(501.8115, 5603.7949, 797.9095, 193.4616),   grootte = 'mega',    gebied = 'Mount Chiliad',
      hint = 'Hoger dan hier kom je in San Andreas niet.' },
    { id = 4,  coords = vec4(2110.4321, 2930.2993, 50.9321, 333.9966),   grootte = 'normaal', gebied = 'Grand Senora woestijn',
      hint = 'Midden in de woestijn, tussen het zand en de stilte.' },
    { id = 5,  coords = vec4(3493.4702, 3736.9231, 37.6317, 117.5863),   grootte = 'groot',   gebied = 'Humane Labs',
      hint = 'Hij doet geheim onderzoek naar de perfecte kerstkoekjes.' },
    { id = 6,  coords = vec4(166.3643, 6632.1089, 31.5250, 130.7218),    grootte = 'normaal', gebied = 'Paleto Bay',
      hint = 'Even tanken in het noorden voordat de slee weer verder kan.' },
    { id = 7,  coords = vec4(-331.0679, 6152.5029, 32.3132, 88.4404),    grootte = 'klein',   gebied = 'Paleto Bay',
      hint = 'Klein en verstopt in het stadje in het noorden.' },
    { id = 8,  coords = vec4(-442.6857, 1592.0574, 358.4680, 209.1705),  grootte = 'mega',    gebied = 'Vinewood heuvels',
      hint = 'Hoog in de heuvels boven Vinewood kijkt hij uit over de stad.' },
    { id = 9,  coords = vec4(2794.4700, 1663.7690, 20.7874, 270.2466),   grootte = 'normaal', gebied = 'Palmer-Taylor centrale',
      hint = 'Hij zorgt ervoor dat de kerstverlichting stroom heeft.' },
    { id = 10, coords = vec4(-1068.1129, -2696.9854, -7.4101, 228.4460), grootte = 'klein',   gebied = 'LSIA metrostation',
      hint = 'Hij wacht op het perron op de trein naar het vliegveld.' },
    { id = 11, coords = vec4(-1071.6709, 9.7043, 52.2774, 76.7524),      grootte = 'normaal', gebied = 'Rockford Hills',
      hint = 'Tussen de villa\'s van de rijken.' },
    { id = 12, coords = vec4(189.2623, -960.8275, 31.5311, 130.3623),    grootte = 'groot',   gebied = 'Legion Square',
      hint = 'In het hart van de stad, waar iedereen samenkomt.' },
    { id = 13, coords = vec4(124.0241, -1301.1143, 29.2327, 225.1591),   grootte = 'klein',   gebied = 'Strawberry',
      hint = 'Ook de kerstman gaat weleens uit in Strawberry.' },
    { id = 14, coords = vec4(-919.2861, -771.2841, 18.0120, 103.1059),   grootte = 'normaal', gebied = 'Little Seoul',
      hint = 'Ergens in Little Seoul, net van de hoofdweg af.' },
    { id = 15, coords = vec4(1119.4626, 43.3488, 80.8903, 314.3865),     grootte = 'groot',   gebied = 'Vinewood racebaan',
      hint = 'Hij gokt op het snelste rendier.' },
    { id = 16, coords = vec4(1240.9213, -3309.3052, 8.2601, 259.4468),   grootte = 'normaal', gebied = 'Haven',
      hint = 'Tussen de containers in de haven.' },
    { id = 17, coords = vec4(-354.1875, -125.8748, 39.4349, 82.0153),    grootte = 'klein',   gebied = 'Burton',
      hint = 'Hij laat zijn slee opknappen in Burton.' },
    { id = 18, coords = vec4(-523.9070, -240.4924, 36.0790, 264.9476),   grootte = 'normaal', gebied = 'Stadhuis Rockford Hills',
      hint = 'Hij vraagt een vergunning aan voor zijn slee.' },
    { id = 19, coords = vec4(-2284.5002, 373.4549, 174.6013, 19.6042),   grootte = 'mega',    gebied = 'Kortz Center',
      hint = 'Hij bewondert de kunst hoog boven de stad.' },

    -- Voorbeeld: verrassingskerstman op eerste kerstdag (vul coords in en haal de -- weg)
    -- { id = 20, coords = vec4(0.0, 0.0, 0.0, 0.0), grootte = 'mega', gebied = 'Verrassing',
    --   hint = '...', vanaf = '2026-12-25 00:00' },
}
