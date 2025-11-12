fx_version 'cerulean'
game 'gta5'

author 'ASSIGN'
description 'Multi-Job Leveling System with UI (JSON-based)'
version '2.0.0'

shared_scripts {
    'config.lua'
}

server_scripts {
    '@ox_lib/init.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}
