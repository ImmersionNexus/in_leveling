local QBCore = exports['qb-core']:GetCoreObject()
local playerData = {}
local allPlayerData = {}  -- JSON保存用の全プレイヤーデータ
local dataFilePath = 'data/player_leveling.json'
local isDirty = false  -- データ変更フラグ

-- JSONファイルからデータを読み込む
local function LoadDataFromFile()
    local file = LoadResourceFile(GetCurrentResourceName(), dataFilePath)
    if file then
        local success, data = pcall(json.decode, file)
        if success and data then
            allPlayerData = data
            local playerCount = 0
            for _ in pairs(allPlayerData) do
                playerCount = playerCount + 1
            end
            print('[in_leveling] プレイヤーデータをロードしました: ' .. playerCount .. ' 人')
            return true
        else
            print('[in_leveling] ⚠️ JSONデータの読み込みに失敗しました')
            print('[in_leveling] ⚠️ ファイルが破損している可能性があります')
        end
    else
        print('[in_leveling] ℹ️ データファイルが見つかりません')
        print('[in_leveling] ℹ️ 新規データファイルは、最初のプレイヤーログイン時に作成されます')
    end
    
    -- 空のデータで初期化（既存ファイルは上書きしない）
    allPlayerData = {}
    return false
end

-- JSONファイルにデータを保存
local function SaveDataToFile()
    if not isDirty then
        return  -- 変更がなければ保存しない
    end
    
    local jsonData = json.encode(allPlayerData, {indent = true})
    SaveResourceFile(GetCurrentResourceName(), dataFilePath, jsonData, -1)
    isDirty = false
    print('[in_leveling] プレイヤーデータを保存しました: ' .. #table.keys(allPlayerData) .. ' 人')
end

-- 初期化時にデータをロード
CreateThread(function()
    LoadDataFromFile()
    
    -- 定期的な自動保存（5分ごと）
    while true do
        Wait(Config.AutoSaveInterval or 300000)
        SaveDataToFile()
    end
end)

-- プレイヤーのデータをロード
function LoadPlayerData(source)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    local playerName = Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname
    
    -- 既存データがあればロード、なければ新規作成
    if allPlayerData[citizenid] and allPlayerData[citizenid].jobs then
        -- 既存プレイヤー：メモリからデータをコピー
        playerData[source] = {
            citizenid = citizenid,
            name = playerName,
            jobs = {}
        }
        
        -- 既存の職業データをコピー
        for job, jobData in pairs(allPlayerData[citizenid].jobs) do
            playerData[source].jobs[job] = {
                level = jobData.level,
                xp = jobData.xp,
                total_xp = jobData.total_xp
            }
        end
        
        -- 名前を更新
        allPlayerData[citizenid].name = playerName
        
        -- 新しい職業があれば初期化（Config.Jobsに追加された場合）
        for _, job in ipairs(Config.Jobs) do
            if not playerData[source].jobs[job] then
                playerData[source].jobs[job] = {
                    level = 1,
                    xp = 0,
                    total_xp = 0
                }
                allPlayerData[citizenid].jobs[job] = {
                    level = 1,
                    xp = 0,
                    total_xp = 0
                }
                isDirty = true
            end
        end
    else
        -- 新規プレイヤー：初期データを作成
        playerData[source] = {
            citizenid = citizenid,
            name = playerName,
            jobs = {}
        }
        
        allPlayerData[citizenid] = {
            name = playerName,
            jobs = {}
        }
        
        -- 全職業を初期化
        for _, job in ipairs(Config.Jobs) do
            playerData[source].jobs[job] = {
                level = 1,
                xp = 0,
                total_xp = 0
            }
            allPlayerData[citizenid].jobs[job] = {
                level = 1,
                xp = 0,
                total_xp = 0
            }
        end
        isDirty = true
    end
    
    -- クライアントにデータを送信
    for job, jobData in pairs(playerData[source].jobs) do
        TriggerClientEvent('in_leveling:updateJobData', source, job, jobData)
    end
    
    -- 全データを一度に送信
    TriggerClientEvent('in_leveling:receiveAllData', source, playerData[source].jobs)
end

-- データを保存（メモリとJSONストレージに）
function SavePlayerData(source, job)
    if not playerData[source] or not playerData[source].jobs[job] then return end
    
    local citizenid = playerData[source].citizenid
    local data = playerData[source].jobs[job]
    
    -- メモリ上のデータを更新
    if not allPlayerData[citizenid] then
        allPlayerData[citizenid] = {
            name = playerData[source].name,
            jobs = {}
        }
    end
    
    allPlayerData[citizenid].name = playerData[source].name
    allPlayerData[citizenid].jobs[job] = {
        level = data.level,
        xp = data.xp,
        total_xp = data.total_xp
    }
    
    isDirty = true
end

-- プレイヤーデータの自動ロード（遅延ロード）
local function EnsurePlayerDataLoaded(source)
    if not playerData[source] then
        LoadPlayerData(source)
    end
end

-- 経験値を追加 (Export用メイン関数)
function AddJobXP(source, job, amount)
    -- データがまだロードされていない場合は自動ロード
    EnsurePlayerDataLoaded(source)
    
    if not playerData[source] then
        print('[in_leveling] プレイヤーデータが見つかりません: ' .. source)
        return false
    end
    
    if not Config.JobSettings[job] then
        print('[in_leveling] 無効な職業: ' .. job)
        return false
    end
    
    if amount <= 0 then return false end
    
    local data = playerData[source].jobs[job]
    if not data then return false end
    
    data.xp = data.xp + amount
    data.total_xp = data.total_xp + amount
    
    local maxLevel = Config.JobSettings[job].maxLevel
    local jobName = Config.JobSettings[job].name
    local jobIcon = Config.JobSettings[job].icon
    local leveledUp = false
    local oldLevel = data.level
    
    while data.level < maxLevel do
        local requiredXP = Config.XPFormula(data.level, maxLevel, job)
        
        if data.xp >= requiredXP then
            data.xp = data.xp - requiredXP
            data.level = data.level + 1
            leveledUp = true
            
            -- ox_lib通知
            lib.notify(source, {
                title = '🎉 レベルアップ!',
                description = jobIcon .. ' ' .. jobName .. ' レベル ' .. data.level .. ' に到達しました！',
                type = 'success',
                duration = 5000
            })
            
            -- クライアントにサウンド再生を指示
            TriggerClientEvent('in_leveling:levelUp', source, {
                job = job,
                level = data.level
            })
            
            -- レベルアップイベントをトリガー（他のリソースが使用可能）
            TriggerEvent('in_leveling:onLevelUp', source, job, data.level)
        else
            break
        end
    end
    
    -- XP取得通知を各リソースに送信
    TriggerEvent('in_leveling:onXPGained', source, job, amount, leveledUp, data.level)
    
    -- データを保存
    SavePlayerData(source, job)
    
    -- クライアントに更新を送信
    TriggerClientEvent('in_leveling:updateJobData', source, job, data)
    
    return true
end

-- プレイヤーのレベルを取得 (Export用)
function GetJobLevel(source, job)
    EnsurePlayerDataLoaded(source)
    
    if not playerData[source] or not playerData[source].jobs[job] then
        return 1
    end
    return playerData[source].jobs[job].level
end

-- プレイヤーの経験値を取得 (Export用)
function GetJobXP(source, job)
    EnsurePlayerDataLoaded(source)
    
    if not playerData[source] or not playerData[source].jobs[job] then
        return 0
    end
    return playerData[source].jobs[job].xp
end

-- 全職業データを取得 (Export用)
function GetAllJobData(source)
    EnsurePlayerDataLoaded(source)
    
    if not playerData[source] then return nil end
    return playerData[source].jobs
end

-- ランキング取得（メモリから直接取得）
RegisterNetEvent('in_leveling:getRankings')
AddEventHandler('in_leveling:getRankings', function(job)
    local source = source
    
    -- 全プレイヤーデータからランキングを生成
    local rankings = {}
    for citizenid, data in pairs(allPlayerData) do
        if data.jobs and data.jobs[job] then
            local jobData = data.jobs[job]
            -- レベル1かつ経験値0のプレイヤーは除外
            if not (jobData.level == 1 and jobData.total_xp == 0) then
                table.insert(rankings, {
                    player_name = data.name or 'Unknown',
                    level = jobData.level or 1,
                    total_xp = jobData.total_xp or 0
                })
            end
        end
    end
    
    -- ランキングをソート（レベル降順、累計XP降順）
    table.sort(rankings, function(a, b)
        if a.level == b.level then
            return a.total_xp > b.total_xp
        end
        return a.level > b.level
    end)
    
    -- 上位50人のみ送信
    local topRankings = {}
    for i = 1, math.min(50, #rankings) do
        table.insert(topRankings, rankings[i])
    end
    
    TriggerClientEvent('in_leveling:receiveRankings', source, job, topRankings)
end)

-- 自分のデータ送信
RegisterNetEvent('in_leveling:requestData')
AddEventHandler('in_leveling:requestData', function()
    local src = source
    
    EnsurePlayerDataLoaded(src)
    
    if playerData[src] and playerData[src].jobs then
        local dataWithRequiredXP = {}
        for job, jobData in pairs(playerData[src].jobs) do
            dataWithRequiredXP[job] = {
                level = jobData.level,
                xp = jobData.xp,
                total_xp = jobData.total_xp,
                -- 職業キーを渡して正しい必要XPを取得
                required_xp = Config.XPFormula(jobData.level, Config.JobSettings[job].maxLevel, job)
            }
        end
        
        TriggerClientEvent('in_leveling:receiveAllData', src, dataWithRequiredXP)
    end
end)

-- QBCoreプレイヤーロード時にデータをロード
RegisterNetEvent('QBCore:Server:PlayerLoaded', function(Player)
    local src = Player.PlayerData.source
    Wait(1000)  -- QBCoreの初期化を待つ
    LoadPlayerData(src)
end)

-- 代替: qb-coreのOnPlayerLoadedイベント
RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function(Player)
    local src = Player.PlayerData.source
    Wait(1000)
    LoadPlayerData(src)
end)

-- プレイヤー切断時（QBCoreの正式イベント）
AddEventHandler('QBCore:Server:PlayerDropped', function(Player)
    if not Player or not Player.PlayerData then return end
    
    local src = Player.PlayerData.source
    
    if src and playerData[src] then
        for job, _ in pairs(playerData[src].jobs) do
            SavePlayerData(src, job)
        end
        playerData[src] = nil
    end
end)

-- バックアップ: playerDropped（QBCoreが動作しない場合用）
AddEventHandler('playerDropped', function(reason)
    local src = source
    
    if src and playerData[src] then
        for job, _ in pairs(playerData[src].jobs) do
            SavePlayerData(src, job)
        end
        playerData[src] = nil
    end
end)

-- サーバーシャットダウン時に保存
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        SaveDataToFile()
        print('[in_leveling] シャットダウン時にデータを保存しました')
    end
end)

-- Exports
exports('AddJobXP', AddJobXP)
exports('GetJobLevel', GetJobLevel)
exports('GetJobXP', GetJobXP)
exports('GetAllJobData', GetAllJobData)
exports('GetRequiredXP', function(job, level)
    if not job or not level then
        return 500
    end
    
    local jobSettings = Config.JobSettings[job]
    if not jobSettings then
        return 500
    end
    
    local maxLevel = jobSettings.maxLevel or 100
    -- 職業キーを渡す
    return Config.XPFormula(level, maxLevel, job) or 500
end)

-- Helper: テーブルのキー数を取得
function table.keys(t)
    local keys = {}
    for k, _ in pairs(t) do
        table.insert(keys, k)
    end
    return keys
end

-- デバッグコマンド: データ状態を確認
RegisterCommand('levels_debug', function(source, args, rawCommand)
    if source == 0 then
        -- コンソールから実行
        print('========================================')
        print('[in_leveling] データ状態')
        print('========================================')
        local playerCount = 0
        local totalJobs = 0
        for citizenid, data in pairs(allPlayerData) do
            playerCount = playerCount + 1
            if data.jobs then
                for job, jobData in pairs(data.jobs) do
                    totalJobs = totalJobs + 1
                end
            end
        end
        print('プレイヤー総数: ' .. playerCount)
        print('職業データ総数: ' .. totalJobs)
        print('オンラインプレイヤー: ' .. #table.keys(playerData))
        print('isDirty: ' .. tostring(isDirty))
        print('========================================')
    else
        -- プレイヤーから実行
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            local citizenid = Player.PlayerData.citizenid
            print('========================================')
            print('[in_leveling] プレイヤーデータ: ' .. GetPlayerName(source))
            print('CitizenID: ' .. citizenid)
            if playerData[source] then
                print('メモリ上のデータ: あり')
                for job, jobData in pairs(playerData[source].jobs) do
                    print(string.format('  %s: Lv.%d XP:%d Total:%d', job, jobData.level, jobData.xp, jobData.total_xp))
                end
            else
                print('メモリ上のデータ: なし')
            end
            if allPlayerData[citizenid] then
                print('JSONデータ: あり')
            else
                print('JSONデータ: なし')
            end
            print('========================================')
        end
    end
end, true)

-- デバッグコマンド: 手動保存
RegisterCommand('levels_save', function(source, args, rawCommand)
    if source == 0 then
        SaveDataToFile()
        print('[in_leveling] データを手動保存しました')
    end
end, true)
