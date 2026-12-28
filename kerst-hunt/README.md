# 🎅 kerst-hunt: The Great Christmas Hunt (ESX)

Een kerstevent waarbij kerstmannen over de hele map verstopt staan. Iedere speler kan iedere kerstman één keer vinden en krijgt een **eigen, willekeurige beloning**. Zo kunnen spelers onderling niet bespreken wat in welke kerstman zit.

## Benodigd
- `es_extended` (ESX Legacy)
- `ox_lib`
- `oxmysql`

## Installatie
1. Zet de map `kerst-hunt` in je `resources`-map.
2. Zet in `server.cfg`, ná de benodigde resources:
   ```
   ensure kerst-hunt
   ```
3. De databasetabellen worden automatisch aangemaakt: `kersthunt_claims`, `kersthunt_global` en `kersthunt_completed`.
4. Maak de items aan die in `Config.Cadeaus` en `Config.CompleetBonus` staan, of verander de namen naar items die je al hebt: `repairkit`, `lucky_ticket`, `kerst_muts`, `kerst_trui`, `mysterybox` en `kerst_accessoire`.
5. Zet `Config.Model` op jullie kerstman-ped. GTA heeft zelf geen kerstman, dus je hebt een addon ped nodig. Zonder addon ped wordt `Config.ReserveModel` gebruikt.

## Functies
| Functie | Uitleg |
|---|---|
| 19 kerstmannen | Op de opgegeven coords, met verschillende groottes: klein, normaal, groot en mega |
| Persoonlijke voortgang | Iedere speler kan elke kerstman 1x claimen (`Config.Modus = 'persoonlijk'`) |
| Willekeurige beloning | Per speler per kerstman. De grootte geeft andere kansen, maar ook een kleine kerstman kan een zeldzaam cadeau bevatten |
| Verzamelboek | `/kerstboek`: voortgangsbalk, gevonden kerstmannen met beloning, gebied van de rest |
| Leaderboard | `/kerstleaderboard`, of met [E] op de locaties in `Config.Leaderboard.locaties` |
| Compleet-bonus | €50.000, een item en een server-brede melding als iemand alles heeft gevonden |
| Automatisch aan/uit | Start en stopt op de tijden in `Config.Event` en verwijdert dan alle kerstmannen |
| Verrassingskerstman | Geef een kerstman `vanaf = '2026-12-25 00:00'` en hij verschijnt pas op dat moment |
| Hints | Automatisch via `Config.AutoHints`, of handmatig met `/kersthint [id]` |
| Anti-cheat | De server controleert de afstand en de database voorkomt dubbel claimen |
| Discord logs | Vul `Config.Webhook` in |

## Kerstman-model (belangrijk!)
GTA heeft zelf geen kerstman. Zonder addon ped zie je een gewone oude man (`Config.ReserveModel`).

1. Download een **Santa Claus add-on ped**, bijvoorbeeld [Santa Claus [Add-On Ped]](https://www.gta5-mods.com/player/santa-claus) of [Hitman Santa Claus [Add-On Ped]](https://www.gta5-mods.com/player/hitman-santa-claus-add-on-ped).
2. Zet de modelbestanden (`.ydd`, `.yft`, `.ymt`, `.ytd`) in de map `kerst-hunt/stream/`.
3. Zit er een `peds.meta` bij? Zet die in `kerst-hunt/` en voeg dit toe aan `fxmanifest.lua`:
   ```lua
   files { 'peds.meta' }
   data_file 'PED_METADATA_FILE' 'peds.meta'
   ```
4. Het script probeert zelf bekende namen (`santaclaus`, `santa`, ...). Heet het bestand anders, bijv. `kerstman.ydd`? Zet die naam dan vooraan in de lijst:
   ```lua
   Config.Model = { 'kerstman', 'santaclaus', 'santa' }
   ```
5. Herstart de server.

## Zweven of door de grond?
Het script zoekt zelf de grond onder elke kerstman. Staat een grote of mega kerstman toch niet goed, zet dan `Config.Vergroten = false`: dan hebben alle kerstmannen normaal formaat.

## Admin commands (ESX-groep admin/superadmin)
| Command | Wat het doet |
|---|---|
| `/kersthint [id]` | Stuurt de hint van een kerstman naar iedereen |
| `/kerststatus` | Toont statistieken: actieve kerstmannen, spelers, claims en complete verzamelingen |
| `/kerstreset [server id]` | Reset de voortgang van een speler (handig bij testen) |
| `/kersttp [id]` | Teleporteert je naar een kerstman |
| `/kerstdebug` | Laat blips van alle kerstmannen zien, alleen voor jou |

## Testen
Zet `Config.Event.altijdAan = true` om het event buiten de datums te testen. Gebruik dan `/kerstdebug` en `/kersttp 1` en zet de waarde daarna terug op `false`.

## Titel koppelen
Wie alles vindt, triggert dit server-event. Koppel daar je eigen titel- of badgesysteem aan:
```lua
AddEventHandler('kersthunt:server:completed', function(src, identifier, titel)
    -- bijv. exports['mijn-titels']:GiveTitle(identifier, titel)
end)
```

## Leaderboard-locatie toevoegen
```lua
Config.Leaderboard.locaties = {
    { coords = vec3(215.0, -810.0, 30.7), label = 'Christmas Hunt Leaderboard' },
}
```

---

## Aankondiging voor Discord

```
🎅 THE GREAT CHRISTMAS HUNT 🎄
Ho ho ho! De kerstman is langs geweest in Los Santos, maar er is iets misgegaan...

Er zijn maar liefst 19 kerstmannen verspreid over de volledige map verstopt! Iedere kerstman heeft een cadeautje bij zich en het is aan jullie om ze allemaal te vinden.

🎁 Wat moet je doen?
• Zoek de 19 verborgen kerstmannen.
• Verzamel de cadeautjes die ze bij zich hebben.
• Ontdek verschillende verstopplekken door de hele stad.
• Verzamel alle kerstmannen voor een speciale bonusbeloning!
• Bekijk je voortgang met /kerstboek en de ranglijst met /kerstleaderboard.

📅 Wanneer?
23 december t/m 26 december.

🎅 Let op:
• Iedere speler kan iedere kerstman één keer vinden.
• Iedereen krijgt zijn eigen, willekeurige cadeau.
• De kerstmannen verschillen in grootte.
• Sommige kerstmannen zijn makkelijker te vinden dan andere.
• Er zullen gedurende het event hints verschijnen.

Wie weet alle kerstmannen te vinden en wordt de ultieme Christmas Hunter?
Veel succes en fijne feestdagen! 🎄
```
