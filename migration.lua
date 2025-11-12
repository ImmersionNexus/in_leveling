-- ========================================
-- MySQL → JSON データ移行スクリプト
-- ========================================
-- このスクリプトは asi-leveling (MySQL) から in_leveling (JSON) への移行用です
--
-- 【使用方法】
-- 1. in_leveling をサーバーの resources フォルダに配置
-- 2. fxmanifest.lua に MySQL-async と migration.lua が追加されていることを確認
-- 3. server.cfg に ensure in_leveling を追加
-- 4. サーバーを起動（自動的に移行が実行されます）
-- 5. コンソールで移行完了メッセージを確認
-- 6. サーバーを停止し、fxmanifest.lua から MySQL と migration.lua を削除
-- 7. サーバーを再起動して通常運用を開始
-- ========================================

print('========================================')
print('[in_leveling] データ移行スクリプトを読み込みました')
print('========================================')

MySQL.ready(function()
    print('[in_leveling] MySQLに接続しました。移行を開始します...')
    print('[in_leveling] テーブル: asi_leveling からデータを取得中...')
    
    MySQL.Async.fetchAll('SELECT * FROM asi_leveling ORDER BY citizenid, job', {}, function(result)
        if not result then
            print('[in_leveling] ❌ エラー: データの取得に失敗しました')
            return
        end
        
        if #result == 0 then
            print('[in_leveling] ⚠️  警告: 移行するデータが見つかりませんでした')
            print('[in_leveling] asi_leveling テーブルが空か、テーブルが存在しません')
            return
        end
        
        print('[in_leveling] ✓ ' .. #result .. ' 件のレコードを取得しました')
        
        local jsonData = {}
        local playerCount = 0
        local jobCount = 0
        
        -- MySQLデータをJSON形式に変換
        for _, row in ipairs(result) do
            local citizenid = row.citizenid
            local job = row.job
            
            if not jsonData[citizenid] then
                jsonData[citizenid] = {
                    name = row.player_name or 'Unknown',
                    jobs = {}
                }
                playerCount = playerCount + 1
            end
            
            jsonData[citizenid].jobs[job] = {
                level = row.level or 1,
                xp = row.xp or 0,
                total_xp = row.total_xp or 0
            }
            jobCount = jobCount + 1
            
            -- 進行状況を表示（10件ごと）
            if jobCount % 10 == 0 then
                print('[in_leveling] 処理中... ' .. jobCount .. '/' .. #result)
            end
        end
        
        print('[in_leveling] ✓ データ変換完了')
        print('[in_leveling] - プレイヤー数: ' .. playerCount .. ' 人')
        print('[in_leveling] - 職業データ数: ' .. jobCount .. ' 件')
        
        -- JSONファイルに保存
        local encodedData = json.encode(jsonData, {indent = true})
        local success = SaveResourceFile(GetCurrentResourceName(), 'data/player_leveling.json', encodedData, -1)
        
        if success then
            print('========================================')
            print('[in_leveling] ✅ データ移行完了!')
            print('[in_leveling] 保存先: resources/in_leveling/data/player_leveling.json')
            print('[in_leveling] ')
            print('[in_leveling] 【次のステップ】')
            print('[in_leveling] 1. サーバーを停止')
            print('[in_leveling] 2. fxmanifest.lua から以下を削除:')
            print('[in_leveling]    - @mysql-async/lib/MySQL.lua')
            print('[in_leveling]    - migration.lua')
            print('[in_leveling] 3. migration.lua ファイルを削除（任意）')
            print('[in_leveling] 4. サーバーを再起動して通常運用開始')
            print('========================================')
        else
            print('[in_leveling] ❌ エラー: JSONファイルの保存に失敗しました')
            print('[in_leveling] data/ フォルダの書き込み権限を確認してください')
        end
    end)
end)
