Config = {}

-- Hoe lang de jumpscare duurt (ms)
Config.Duur = 2500

-- Volume van het geluid (0.0 - 1.0)
Config.Volume = 0.9

-- Scherm laten schudden tijdens de jumpscare
Config.Schudden = true

-- Eigen plaatje/geluid? Zet ze in de map html/ en vul de bestandsnaam in.
-- Leeg = ingebouwd eng gezicht en gegenereerde schreeuw.
Config.Afbeelding = '' -- bijv. 'scare.png'
Config.Geluid = ''     -- bijv. 'scream.ogg'

-- ESX-groepen die /js in het spel mogen gebruiken (de server console mag altijd)
Config.AdminGroepen = { admin = true, superadmin = true }
