let currentData = {};
let configData = {};
let currentView = 'levels';
let currentRankingJob = null;
let rankingsCache = {};

window.addEventListener('message', (event) => {
  const data = event.data;

  if (data.type === 'toggle') {
    const app = document.getElementById('app');
    app.style.display = data.show ? 'flex' : 'none';
    if (data.show) {
      showLevels();
    }
  } else if (data.type === 'updateData') {
    currentData = data.data;
    configData = data.config;
    document.getElementById('app').dataset.playerName = data.playerName || '';
    if (currentView === 'levels') {
      renderLevels();
    }
  } else if (data.type === 'updateRankings') {
    rankingsCache[data.job] = data.rankings;
    if (currentView === 'rankings' && currentRankingJob === data.job) {
      renderRankings(data.job, data.rankings);
    }
    if (currentView === 'levels') {
      renderLevels();
    }
  }
});

function showLevels() {
  currentView = 'levels';

  const menuItems = document.querySelectorAll('.sidebar-menu .menu-item');
  menuItems.forEach((item) => item.classList.remove('active'));
  if (menuItems[0]) {
    menuItems[0].classList.add('active');
  }

  const levelsView = document.getElementById('levels-view');
  const rankingsView = document.getElementById('rankings-view');

  if (levelsView) levelsView.style.display = 'block';
  if (rankingsView) rankingsView.style.display = 'none';

  renderLevels();
}

function showRankings() {
  currentView = 'rankings';

  const menuItems = document.querySelectorAll('.sidebar-menu .menu-item');
  menuItems.forEach((item) => item.classList.remove('active'));
  if (menuItems[1]) {
    menuItems[1].classList.add('active');
  }

  const levelsView = document.getElementById('levels-view');
  const rankingsView = document.getElementById('rankings-view');

  if (levelsView) levelsView.style.display = 'none';
  if (rankingsView) rankingsView.style.display = 'block';

  renderJobTabs();

  if (!currentRankingJob && Object.keys(configData).length > 0) {
    currentRankingJob = Object.keys(configData)[0];
  }

  if (currentRankingJob) {
    loadRankings(currentRankingJob);
  }
}

function renderLevels() {
  const jobList = document.getElementById('job-list');
  if (!jobList) return;

  jobList.innerHTML = '';

  for (const [jobKey, jobData] of Object.entries(currentData)) {
    const config = configData[jobKey];
    if (!config) continue;

    const maxLevel = config.maxLevel || 100;
    let requiredXP;

    if (jobData.level >= maxLevel) {
      // 最大レベル到達
      requiredXP = 0;
    } else {
      // サーバーから送られた必要XPを使用（計算不要）
      requiredXP = jobData.required_xp || 500;
    }

    const progress = requiredXP > 0 ? (jobData.xp / requiredXP) * 100 : 100;
    const remainingXP = requiredXP > 0 ? requiredXP - jobData.xp : 0;

    let rankInfo = '';
    const rankings = rankingsCache[jobKey];
    if (rankings) {
      const playerName = getCurrentPlayerName();
      if (playerName) {
        const myRank = rankings.findIndex((r) => r.player_name === playerName);
        if (myRank !== -1) {
          const rankNumber = myRank + 1;
          const medal = myRank === 0 ? '🥇' : myRank === 1 ? '🥈' : myRank === 2 ? '🥉' : '🏅';
          rankInfo = `<div class="job-rank-info">${medal} ${rankNumber}位</div>`;
        }
      }
    } else {
      loadRankings(jobKey);
    }

    const card = document.createElement('div');
    card.className = 'job-card';
    card.style.borderLeft = `5px solid ${config.color}`;

    if (jobData.level >= maxLevel) {
      // 最大レベル到達
      card.innerHTML = `
                <div class="job-header">
                    <div class="job-name">
                        <span style="font-size: 28px;">${config.icon}</span>
                        <span>${config.name}</span>
                    </div>
                    <div style="display: flex; align-items: center;">
                        <div class="job-level">MAX Lv.${jobData.level}</div>
                        ${rankInfo}
                    </div>
                </div>
                <div class="job-xp-info">
                    <span>累計: ${jobData.total_xp.toLocaleString()} XP</span>
                    <span style="color: #ffd700;">✨ 最大レベル到達!</span>
                </div>
                <div class="progress-bar">
                    <div class="progress-fill" style="width: 100%; background: ${config.color};">
                    </div>
                    <div class="progress-text">100%</div>
                </div>
            `;
    } else {
      card.innerHTML = `
                <div class="job-header">
                    <div class="job-name">
                        <span style="font-size: 28px;">${config.icon}</span>
                        <span>${config.name}</span>
                    </div>
                    <div style="display: flex; align-items: center;">
                        <div class="job-level">Lv.${jobData.level}</div>
                        ${rankInfo}
                    </div>
                </div>
                <div class="job-xp-info">
                    <span>現在: ${jobData.xp.toLocaleString()} XP</span>
                    <span>次まで: ${remainingXP.toLocaleString()} XP</span>
                </div>
                <div class="progress-bar">
                    <div class="progress-fill" style="width: ${progress}%; background: ${
        config.color
      };">
                    </div>
                    <div class="progress-text">${progress.toFixed(1)}%</div>
                </div>
            `;
    }

    jobList.appendChild(card);
  }
}

function renderJobTabs() {
  const container = document.getElementById('job-tabs-container');
  if (!container) return;

  container.innerHTML = '';

  for (const [jobKey, config] of Object.entries(configData)) {
    const tab = document.createElement('button');
    tab.className = 'job-tab';
    if (currentRankingJob === jobKey) {
      tab.classList.add('active');
    }
    tab.textContent = `${config.icon} ${config.name}`;
    tab.onclick = () => selectRankingJob(jobKey);
    container.appendChild(tab);
  }
}

function selectRankingJob(jobKey) {
  currentRankingJob = jobKey;
  renderJobTabs();
  loadRankings(jobKey);
}

function renderRankings(job, rankings) {
  const list = document.getElementById('rankings-list');
  if (!list) return;

  list.innerHTML = '';

  if (!rankings || rankings.length === 0) {
    list.innerHTML =
      '<div style="color: white; text-align: center; padding: 40px; font-size: 18px;">📊 ランキングデータがありません</div>';
    return;
  }

  rankings.forEach((rank, index) => {
    const item = document.createElement('div');
    item.className = 'rank-item';

    if (index === 0) item.classList.add('top1');
    else if (index === 1) item.classList.add('top2');
    else if (index === 2) item.classList.add('top3');

    const medal = index === 0 ? '🥇' : index === 1 ? '🥈' : index === 2 ? '🥉' : '';

    item.innerHTML = `
            <div class="rank-number">${medal} #${index + 1}</div>
            <div class="rank-info">
                <div class="rank-name">${rank.player_name}</div>
                <div class="rank-level">Lv.${rank.level}</div>
            </div>
        `;
    list.appendChild(item);
  });
}

function loadRankings(job) {
  if (!job) return;

  $.post('https://in_leveling/getRankings', JSON.stringify({ job: job }));
}

function getCurrentPlayerName() {
  const app = document.getElementById('app');
  return app ? app.dataset.playerName || '' : '';
}

function closeUI() {
    fetch(`https://${GetParentResourceName()}/close`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
}

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') {
    closeUI();
  }
});
