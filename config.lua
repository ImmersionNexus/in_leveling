Config = {}

-- UIを開くコマンド
Config.OpenCommand = 'levels'

-- 職業リスト
Config.Jobs = {
    'crafting',   -- クラフト
    'hotdog',     -- ホットドッグ
    'taxi',       -- タクシー
    'mining',     -- 採掘
    'recycle',    -- リサイクル
}

-- 職業別の設定
Config.JobSettings = {
    crafting = {
        name = 'クラフト',
        icon = '🔨',
        maxLevel = 100,
        color = '#FF6B6B'
    },
    hotdog = {
        name = 'ホットドッグ販売',
        icon = '🌭',
        maxLevel = 50,
        color = '#FFD93D'
    },
    taxi = {
        name = 'タクシー運転手',
        icon = '🚕',
        maxLevel = 50,
        color = '#6BCB77'
    },
    mining = {
        name = '採掘',
        icon = '⛏️',
        maxLevel = 50,
        color = '#A594F9'
    },
    recycle = {
        name = 'リサイクル',
        icon = '♻️',
        maxLevel = 100,
        color = '#4ECB71'
    }
}

-- 自動保存間隔（ミリ秒）
Config.AutoSaveInterval = 300000  -- 5分ごとに自動保存

-- 釣りスクリプトの経験値テーブルをインポート（レベル60まで）
local FishingXPTable = {
	[1] = 1000,
	[2] = 2000,
	[3] = 3000,
	[4] = 4000,
	[5] = 5000,
	[6] = 6000,
	[7] = 7000,
	[8] = 8000,
	[9] = 9000,
	[10] = 10000,
	[11] = 11000,
	[12] = 12000,
	[13] = 13000,
	[14] = 14000,
	[15] = 16000,
	[16] = 18000,
	[17] = 20000,
	[18] = 22000,
	[19] = 24000,
	[20] = 26000,
	[21] = 28000,
	[22] = 30000,
	[23] = 35000,
	[24] = 40000,
	[25] = 45000,
	[26] = 50000,
	[27] = 55000,
	[28] = 60000,
	[29] = 65000,
	[30] = 70000,
	[31] = 75000,
	[32] = 80000,
	[33] = 85000,
	[34] = 90000,
	[35] = 95000,
	[36] = 100000,
	[37] = 110000,
	[38] = 120000,
	[39] = 130000,
	[40] = 140000,
	[41] = 150000,
	[42] = 160000,
	[43] = 170000,
	[44] = 180000,
	[45] = 190000,
	[46] = 200000,
	[47] = 220000,
	[48] = 240000,
	[49] = 260000,
	[50] = 280000,
	[51] = 300000,
	[52] = 325000,
	[53] = 350000,
	[54] = 375000,
	[55] = 400000,
	[56] = 430000,
	[57] = 460000,
	[58] = 490000,
	[59] = 520000,
	[60] = 550000
}

-- 経験値テーブル生成（職業別に対応）
local function GenerateXPTable(maxLevel, jobKey)
    -- 釣りの場合は専用テーブルを使用
    if jobKey == 'fishing' then
        return FishingXPTable
    end
    
    -- 他の職業用のデフォルト生成ロジック
    local xpTable = {}
    local startXP = 500
    local endXP = 25000000
    
    -- レベル帯ごとの成長係数
    local growthFactors = {
        [1] = 1.03,   -- レベル 1-10
        [11] = 1.05,  -- レベル 11-20
        [21] = 1.07,  -- レベル 21-30
        [31] = 1.09,  -- レベル 31-40
        [41] = 1.11,  -- レベル 41-50
        [51] = 1.13,  -- レベル 51-60
        [61] = 1.15,  -- レベル 61-70
        [71] = 1.17,  -- レベル 71-80
        [81] = 1.19,  -- レベル 81-90
        [91] = 1.21   -- レベル 91-98
    }
    
    for level = 1, maxLevel do
        if level == 1 then
            xpTable[level] = startXP
        elseif level >= 2 and level <= 98 then
            local growthFactor = 1.03
            for threshold, factor in pairs(growthFactors) do
                if level >= threshold then
                    growthFactor = factor
                end
            end
            xpTable[level] = math.floor(xpTable[level - 1] * growthFactor)
        elseif level == 99 then
            xpTable[level] = endXP
        elseif level == 100 then
            xpTable[level] = endXP
        end
    end
    
    return xpTable
end

-- 経験値取得関数（職業ごとに対応）
Config.XPFormula = function(level, maxLevel, jobKey)
    maxLevel = maxLevel or 100
    local xpTable = GenerateXPTable(maxLevel, jobKey)
    return xpTable[level] or xpTable[maxLevel]
end
