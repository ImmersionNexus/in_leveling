local jobData = {}
local isUIOpen = false

-- サーバーからのデータ更新
RegisterNetEvent('in_leveling:updateJobData')
AddEventHandler('in_leveling:updateJobData', function(job, data)
    jobData[job] = data
end)

RegisterNetEvent('in_leveling:receiveAllData')
AddEventHandler('in_leveling:receiveAllData', function(data)
    jobData = data
    
    -- UIが開いている場合のみデータを送信
    if isUIOpen then
        SendNUIMessage({
            type = 'updateData',
            data = data,
            config = Config.JobSettings,
            playerName = GetPlayerName(PlayerId())
        })
    end
end)

RegisterNetEvent('in_leveling:receiveRankings')
AddEventHandler('in_leveling:receiveRankings', function(job, rankings)
    SendNUIMessage({
        type = 'updateRankings',
        job = job,
        rankings = rankings
    })
end)

-- レベルアップ通知（サウンドのみ）
RegisterNetEvent('in_leveling:levelUp')
AddEventHandler('in_leveling:levelUp', function(data)
    -- サウンドエフェクト再生
    PlaySoundFrontend(-1, "RANK_UP", "HUD_AWARDS", true)
end)

-- UI開閉
function ToggleUI()
    isUIOpen = not isUIOpen
    SetNuiFocus(isUIOpen, isUIOpen)
    
    SendNUIMessage({
        type = 'toggle',
        show = isUIOpen
    })
    
    if isUIOpen then
        TriggerServerEvent('in_leveling:requestData')
    end
end

-- コマンド登録
RegisterCommand(Config.OpenCommand, function()
    ToggleUI()
end)

-- デバッグコマンド（データの再読み込み）
RegisterCommand('levels_reload', function()
    print('[in_leveling] データを再読み込みします...')
    TriggerServerEvent('in_leveling:requestData')
end)

-- NUIコールバック
RegisterNUICallback('close', function(data, cb)
    isUIOpen = false
    SetNuiFocus(false, false)
    
    SendNUIMessage({
        type = 'toggle',
        show = false
    })
    
    cb('ok')
end)

RegisterNUICallback('getRankings', function(data, cb)
    TriggerServerEvent('in_leveling:getRankings', data.job)
    cb('ok')
end)

-- 初期化
Citizen.CreateThread(function()
    -- QBCoreの読み込みを待つ
    while not LocalPlayer.state.isLoggedIn do
        Wait(500)
    end
    
    Wait(2000)  -- サーバー側の処理を待つ
    
    -- データをリクエスト
    TriggerServerEvent('in_leveling:requestData')
    
    -- データが届いているか確認（デバッグ用）
    Wait(1000)
    print('[in_leveling] クライアント初期化完了')
    if next(jobData) == nil then
        print('[in_leveling] ⚠️ 警告: データが空です。再リクエストします...')
        TriggerServerEvent('in_leveling:requestData')
    end
end)

-- 職業データを取得（Export用）
function GetJobData(job)
    return jobData[job] or {level = 1, xp = 0, total_xp = 0}
end

-- 全職業データを取得（Export用）
function GetAllJobData()
    return jobData
end

-- レベルを取得（Export用）
function GetJobLevel(job)
    if jobData[job] then
        return jobData[job].level or 1
    end
    return 1
end

-- 経験値を取得（Export用）
function GetJobXP(job)
    if jobData[job] then
        return jobData[job].xp or 0
    end
    return 0
end

-- 累計経験値を取得（Export用）
function GetJobTotalXP(job)
    if jobData[job] then
        return jobData[job].total_xp or 0
    end
    return 0
end

-- Exports
exports('GetJobData', GetJobData)
exports('GetAllJobData', GetAllJobData)
exports('GetJobLevel', GetJobLevel)
exports('GetJobXP', GetJobXP)
exports('GetJobTotalXP', GetJobTotalXP)
