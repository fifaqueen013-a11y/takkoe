fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'kerst-hunt'
description 'The Great Christmas Hunt - verstopte kerstmannen met persoonlijke beloningen (ESX)'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

dependencies {
    'es_extended',
    'ox_lib',
    'oxmysql',
}

-- Kerstman addon ped (bestanden staan in stream/)
files { 'peds.meta' }
data_file 'PED_METADATA_FILE' 'peds.meta'
