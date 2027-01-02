fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'jumpscare'
description 'Jumpscare een speler met: js [id] (server console / txAdmin Live Console of als admin in het spel)'
version '1.0.0'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/*.png',
    'html/*.jpg',
    'html/*.ogg',
    'html/*.mp3',
}

shared_script 'config.lua'
client_script 'client.lua'
server_script 'server.lua'
