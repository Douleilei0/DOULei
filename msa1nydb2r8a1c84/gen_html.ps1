$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$jsonPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\questions.json"
$htmlPath = Join-Path $env:USERPROFILE ".qwenworkcn\workspace\msa1nydb2r8a1c84\outputs\quiz.html"

# Ensure outputs directory exists
$outDir = Split-Path $htmlPath
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }

# Read JSON
$jsonText = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8)
$data = $jsonText | ConvertFrom-Json

# Fix option text that contains merged questions (truncate at next question number pattern)
function Fix-OptionText($text) {
    # Remove patterns like "44.多模..." or "72.多模..." that are start of next question
    $text = $text -replace '\s*\d+\.[\u4e00-\u9fff].*$', ''
    # Remove section headers
    $text = $text -replace '\s*[\u4e00\u4e8c\u4e09][\u3001].*$', ''
    $text = $text.Trim()
    return $text
}

# Fix single choice options
foreach ($q in $data.singleChoice) {
    $keys = @($q.options.PSObject.Properties.Name)
    foreach ($key in $keys) {
        $q.options.$key = Fix-OptionText $q.options.$key
    }
}

# Fix multi choice options
foreach ($q in $data.multiChoice) {
    $keys = @($q.options.PSObject.Properties.Name)
    foreach ($key in $keys) {
        $q.options.$key = Fix-OptionText $q.options.$key
    }
}

# Add missing single choice questions
$missingQuestions = @(
    @{id=44; question="多模光纤的纤芯直径，通常为( )。"; options=[ordered]@{A="10-50 um";B="10-100 um";C="100-150 um";D="50-100 um"}; answer="D"}
    @{id=72; question="多模光纤收发器的典型传输距离范围为( )。"; options=[ordered]@{A="2km-5km";B="20km-50km";C="12km-15km";D="120km-150km"}; answer="A"}
    @{id=133; question="选择卫星通信频段时，除考虑传输衰耗和外部噪声外，一个至关重要的原则是确保( )。"; options=[ordered]@{A="衰耗尽可能大";B="内部噪声尽可能少";C="与其他通信系统之间的干扰尽可能小";D="频带尽可能宽的通信业务"}; answer="C"}
    @{id=160; question="0-5V 或0-10V 的模拟电压信号在楼宇自控系统中常用于设备室和控制柜内部等( )场合，进行设备间的信号传递。"; options=[ordered]@{A="传输距离长且损耗干扰小";B="传输距离短且损耗干扰小";C="传输距离短且损耗干扰大";D="传输距离长且损耗干扰大"}; answer="B"}
)

# Insert missing questions in order
$singleList = [System.Collections.ArrayList]@($data.singleChoice)
foreach ($mq in $missingQuestions) {
    $inserted = $false
    for ($i = 0; $i -lt $singleList.Count; $i++) {
        if ($singleList[$i].id -gt $mq.id) {
            $singleList.Insert($i, [PSCustomObject]$mq)
            $inserted = $true
            break
        }
    }
    if (-not $inserted) {
        $singleList.Add([PSCustomObject]$mq)
    }
}

# Rebuild data object
$fixedData = [ordered]@{
    singleChoice = $singleList
    multiChoice = $data.multiChoice
    trueFalse = $data.trueFalse
}

$fixedJson = $fixedData | ConvertTo-Json -Depth 5 -Compress

Write-Host "Single: $($singleList.Count), Multi: $($data.multiChoice.Count), TrueFalse: $($data.trueFalse.Count)"

# Generate HTML
$html = @"
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<title>理论题库练习</title>
<style>
*{margin:0;padding:0;box-sizing:border-box;-webkit-tap-highlight-color:transparent}
body{font-family:-apple-system,BlinkMacSystemFont,"Segoe UI","PingFang SC","Microsoft YaHei",sans-serif;background:#f0f2f5;color:#333;min-height:100vh;font-size:16px}
:root{--primary:#1677ff;--success:#52c41a;--error:#ff4d4f;--warning:#faad14;--bg:#f0f2f5;--card:#fff}
.app{max-width:640px;margin:0 auto;min-height:100vh;display:flex;flex-direction:column}
.header{background:linear-gradient(135deg,#1677ff,#0958d9);color:#fff;padding:16px 20px;text-align:center;position:sticky;top:0;z-index:100;box-shadow:0 2px 8px rgba(0,0,0,.15)}
.header h1{font-size:18px;font-weight:600;margin-bottom:4px}
.header .subtitle{font-size:12px;opacity:.85}
.progress-bar{height:4px;background:rgba(255,255,255,.3);border-radius:2px;margin-top:10px;overflow:hidden}
.progress-bar .fill{height:100%;background:#fff;transition:width .3s ease;border-radius:2px}
.main{flex:1;padding:16px;padding-bottom:80px}
.q-type-badge{display:inline-block;padding:2px 10px;border-radius:12px;font-size:12px;font-weight:600;margin-bottom:12px}
.q-type-badge.single{background:#e6f4ff;color:#1677ff}
.q-type-badge.multi{background:#f6ffed;color:#52c41a}
.q-type-badge.judge{background:#fff7e6;color:#fa8c16}
.question-card{background:var(--card);border-radius:12px;padding:20px;margin-bottom:16px;box-shadow:0 1px 3px rgba(0,0,0,.08)}
.q-number{font-size:13px;color:#999;margin-bottom:8px}
.q-text{font-size:16px;line-height:1.7;margin-bottom:20px;color:#1a1a1a}
.options{display:flex;flex-direction:column;gap:10px}
.option{display:flex;align-items:flex-start;padding:14px 16px;border:2px solid #e8e8e8;border-radius:10px;cursor:pointer;transition:all .2s ease;font-size:15px;line-height:1.5;-webkit-user-select:none;user-select:none}
.option:active{background:#f5f5f5}
.option.selected{border-color:var(--primary);background:#e6f4ff}
.option.correct{border-color:var(--success);background:#f6ffed}
.option.wrong{border-color:var(--error);background:#fff2f0}
.option .letter{display:inline-flex;align-items:center;justify-content:center;width:28px;height:28px;border-radius:50%;background:#f0f0f0;font-weight:600;font-size:14px;margin-right:12px;flex-shrink:0;transition:all .2s}
.option.selected .letter{background:var(--primary);color:#fff}
.option.correct .letter{background:var(--success);color:#fff}
.option.wrong .letter{background:var(--error);color:#fff}
.option .text{flex:1;padding-top:3px}
.answer-explain{margin-top:16px;padding:12px 16px;background:#f5f5f5;border-radius:8px;font-size:14px;color:#666;display:none}
.answer-explain.show{display:block}
.answer-explain .label{font-weight:600;color:#333}
.actions{display:flex;gap:10px;margin-top:20px}
.btn{flex:1;padding:12px 20px;border:none;border-radius:10px;font-size:15px;font-weight:600;cursor:pointer;transition:all .2s}
.btn-primary{background:var(--primary);color:#fff}
.btn-primary:active{background:#0958d9}
.btn-outline{background:transparent;border:2px solid #e8e8e8;color:#666}
.btn-outline:active{background:#f5f5f5}
.btn:disabled{opacity:.5;cursor:not-allowed}
.home-screen{padding:20px}
.home-screen .title{text-align:center;font-size:22px;font-weight:700;margin-bottom:6px;color:#1a1a1a}
.home-screen .desc{text-align:center;font-size:14px;color:#999;margin-bottom:30px}
.mode-grid{display:grid;grid-template-columns:1fr;gap:14px;margin-bottom:24px}
.mode-card{background:#fff;border-radius:14px;padding:24px 20px;box-shadow:0 1px 3px rgba(0,0,0,.08);cursor:pointer;transition:all .2s;border:2px solid transparent}
.mode-card:active{transform:scale(.98)}
.mode-card .icon{font-size:32px;margin-bottom:10px}
.mode-card .name{font-size:17px;font-weight:600;margin-bottom:4px}
.mode-card .info{font-size:13px;color:#999}
.mode-card.single{border-left:4px solid #1677ff}
.mode-card.multi{border-left:4px solid #52c41a}
.mode-card.judge{border-left:4px solid #fa8c16}
.mode-card.all{border-left:4px solid #722ed1}
.settings-row{display:flex;gap:12px;margin-bottom:20px}
.setting-item{flex:1;background:#fff;border-radius:10px;padding:14px;text-align:center;box-shadow:0 1px 3px rgba(0,0,0,.08)}
.setting-item .label{font-size:12px;color:#999;margin-bottom:6px}
.setting-item .toggle{display:inline-flex;align-items:center;cursor:pointer}
.toggle-switch{width:40px;height:22px;background:#ccc;border-radius:11px;position:relative;transition:all .2s}
.toggle-switch.on{background:var(--primary)}
.toggle-switch .knob{width:18px;height:18px;background:#fff;border-radius:50%;position:absolute;top:2px;left:2px;transition:all .2s;box-shadow:0 1px 3px rgba(0,0,0,.2)}
.toggle-switch.on .knob{left:20px}
.result-screen{text-align:center;padding:40px 20px}
.result-screen .score{font-size:48px;font-weight:700;color:var(--primary);margin-bottom:8px}
.result-screen .score-label{font-size:16px;color:#999;margin-bottom:30px}
.result-stats{display:flex;justify-content:center;gap:30px;margin-bottom:30px}
.result-stat{text-align:center}
.result-stat .num{font-size:24px;font-weight:700}
.result-stat .num.right{color:var(--success)}
.result-stat .num.wrong{color:var(--error)}
.result-stat .label{font-size:13px;color:#999;margin-top:4px}
.footer{position:fixed;bottom:0;left:50%;transform:translateX(-50%);width:100%;max-width:640px;background:#fff;padding:12px 16px;box-shadow:0 -2px 8px rgba(0,0,0,.08);display:flex;gap:10px;z-index:100}
.footer .btn{flex:1}
.stats-bar{display:flex;justify-content:space-around;background:#fff;border-radius:10px;padding:12px;margin-bottom:16px;box-shadow:0 1px 3px rgba(0,0,0,.08)}
.stats-bar .stat{text-align:center}
.stats-bar .stat .num{font-size:18px;font-weight:700}
.stats-bar .stat .label{font-size:11px;color:#999;margin-top:2px}
.hidden{display:none!important}
.judge-options{display:flex;gap:12px}
.judge-options .option{flex:1;justify-content:center;align-items:center;text-align:center;padding:16px}
.judge-options .option .letter{margin-right:0;margin-bottom:8px}
.judge-options .option .text{padding-top:0}
.wrong-list{background:#fff;border-radius:12px;padding:16px;margin-bottom:16px;box-shadow:0 1px 3px rgba(0,0,0,.08)}
.wrong-list .wrong-item{padding:12px 0;border-bottom:1px solid #f0f0f0;font-size:14px}
.wrong-list .wrong-item:last-child{border-bottom:none}
.wrong-list .wrong-item .q{color:#333;margin-bottom:4px}
.wrong-list .wrong-item .a{color:#999;font-size:13px}
.wrong-list .wrong-item .a .correct{color:var(--success);font-weight:600}
.wrong-list .wrong-item .a .yours{color:var(--error);font-weight:600}
</style>
</head>
<body>
<div class="app" id="app">
<div id="homeView">
<div class="home-screen">
<div class="title">理论题库练习</div>
<div class="desc">2026年全国行业职业技能竞赛 - 智能楼宇管理员</div>
<div class="mode-grid">
<div class="mode-card single" onclick="startQuiz('single')">
<div class="icon">&#128221;</div>
<div class="name">单选题</div>
<div class="info" id="singleCount">200题</div>
</div>
<div class="mode-card multi" onclick="startQuiz('multi')">
<div class="icon">&#128221;</div>
<div class="name">多选题</div>
<div class="info" id="multiCount">100题</div>
</div>
<div class="mode-card judge" onclick="startQuiz('judge')">
<div class="icon">&#128221;</div>
<div class="name">判断题</div>
<div class="info" id="judgeCount">100题</div>
</div>
<div class="mode-card all" onclick="startQuiz('all')">
<div class="icon">&#128218;</div>
<div class="name">全部题目</div>
<div class="info" id="allCount">400题</div>
</div>
</div>
<div class="settings-row">
<div class="setting-item">
<div class="label">乱序出题</div>
<div class="toggle" onclick="toggleShuffle(this)">
<div class="toggle-switch" id="shuffleToggle"><div class="knob"></div></div>
</div>
</div>
<div class="setting-item">
<div class="label">即时反馈</div>
<div class="toggle" onclick="toggleInstant(this)">
<div class="toggle-switch on" id="instantToggle"><div class="knob"></div></div>
</div>
</div>
</div>
<div id="historyStats"></div>
</div>
</div>

<div id="quizView" class="hidden">
<div class="header">
<h1 id="quizTitle">单选题练习</h1>
<div class="subtitle" id="quizSubtitle">第 1 / 200 题</div>
<div class="progress-bar"><div class="fill" id="progressFill" style="width:0%"></div></div>
</div>
<div class="main">
<div class="stats-bar">
<div class="stat"><div class="num" style="color:#52c41a" id="statRight">0</div><div class="label">答对</div></div>
<div class="stat"><div class="num" style="color:#ff4d4f" id="statWrong">0</div><div class="label">答错</div></div>
<div class="stat"><div class="num" style="color:#faad14" id="statSkip">0</div><div class="label">跳过</div></div>
</div>
<div id="questionContainer"></div>
<div class="actions">
<button class="btn btn-outline" id="prevBtn" onclick="prevQuestion()">上一题</button>
<button class="btn btn-primary" id="nextBtn" onclick="nextQuestion()">下一题</button>
</div>
</div>
<div class="footer">
<button class="btn btn-outline" onclick="quitQuiz()">退出</button>
<button class="btn btn-primary" onclick="submitQuiz()">交卷</button>
</div>
</div>

<div id="resultView" class="hidden">
<div class="result-screen">
<div class="score" id="resultScore">0</div>
<div class="score-label">总分</div>
<div class="result-stats">
<div class="result-stat"><div class="num right" id="resultRight">0</div><div class="label">答对</div></div>
<div class="result-stat"><div class="num wrong" id="resultWrong">0</div><div class="label">答错</div></div>
<div class="result-stat"><div class="num" id="resultSkip">0</div><div class="label">未答</div></div>
<div class="result-stat"><div class="num" id="resultRate">0%</div><div class="label">正确率</div></div>
</div>
<div id="wrongListContainer"></div>
<div class="actions">
<button class="btn btn-outline" onclick="goHome()">返回首页</button>
<button class="btn btn-primary" onclick="retryQuiz()">再做一次</button>
</div>
</div>
</div>
</div>

<script>
const QUESTIONS = $fixedJson;

let state = {
  mode: 'single',
  questions: [],
  currentIdx: 0,
  answers: [],
  shuffle: false,
  instant: true,
  answered: false,
  stats: { right: 0, wrong: 0, skip: 0 }
};

function init() {
  document.getElementById('singleCount').textContent = QUESTIONS.singleChoice.length + '题';
  document.getElementById('multiCount').textContent = QUESTIONS.multiChoice.length + '题';
  document.getElementById('judgeCount').textContent = QUESTIONS.trueFalse.length + '题';
  document.getElementById('allCount').textContent = (QUESTIONS.singleChoice.length + QUESTIONS.multiChoice.length + QUESTIONS.trueFalse.length) + '题';
  loadHistory();
}

function loadHistory() {
  try {
    const h = JSON.parse(localStorage.getItem('quizHistory') || '[]');
    if (h.length > 0) {
      const last = h[h.length - 1];
      const el = document.getElementById('historyStats');
      if (el) {
        el.innerHTML = '<div style="text-align:center;font-size:13px;color:#999;margin-top:20px;padding:12px;background:#fff;border-radius:10px;">上次成绩：' + last.score + '分 / 正确率' + last.rate + '%<br>' + new Date(last.date).toLocaleString('zh-CN') + '</div>';
      }
    }
  } catch(e) {}
}

function toggleShuffle(el) {
  state.shuffle = !state.shuffle;
  el.querySelector('.toggle-switch').classList.toggle('on');
}

function toggleInstant(el) {
  state.instant = !state.instant;
  el.querySelector('.toggle-switch').classList.toggle('on');
}

function shuffleArray(arr) {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

function startQuiz(mode) {
  state.mode = mode;
  let qs = [];
  let title = '';
  if (mode === 'single') {
    qs = QUESTIONS.singleChoice.map((q, i) => ({...q, type: 'single', displayId: i + 1}));
    title = '单选题练习';
  } else if (mode === 'multi') {
    qs = QUESTIONS.multiChoice.map((q, i) => ({...q, type: 'multi', displayId: i + 1}));
    title = '多选题练习';
  } else if (mode === 'judge') {
    qs = QUESTIONS.trueFalse.map((q, i) => ({...q, type: 'judge', displayId: i + 1}));
    title = '判断题练习';
  } else if (mode === 'all') {
    qs = [
      ...QUESTIONS.singleChoice.map((q, i) => ({...q, type: 'single', displayId: i + 1})),
      ...QUESTIONS.multiChoice.map((q, i) => ({...q, type: 'multi', displayId: i + 1})),
      ...QUESTIONS.trueFalse.map((q, i) => ({...q, type: 'judge', displayId: i + 1}))
    ];
    title = '全部题目';
  }
  state.questions = state.shuffle ? shuffleArray(qs) : qs;
  state.currentIdx = 0;
  state.answers = new Array(state.questions.length).fill(null);
  state.stats = { right: 0, wrong: 0, skip: 0 };
  
  document.getElementById('quizTitle').textContent = title;
  document.getElementById('homeView').classList.add('hidden');
  document.getElementById('resultView').classList.add('hidden');
  document.getElementById('quizView').classList.remove('hidden');
  
  renderQuestion();
}

function renderQuestion() {
  const q = state.questions[state.currentIdx];
  const total = state.questions.length;
  
  document.getElementById('quizSubtitle').textContent = `第 ${state.currentIdx + 1} / ${total} 题`;
  document.getElementById('progressFill').style.width = ((state.currentIdx + 1) / total * 100) + '%';
  
  document.getElementById('statRight').textContent = state.stats.right;
  document.getElementById('statWrong').textContent = state.stats.wrong;
  document.getElementById('statSkip').textContent = state.stats.skip;
  
  const container = document.getElementById('questionContainer');
  
  const typeMap = { single: '单选题', multi: '多选题', judge: '判断题' };
  const typeClass = { single: 'single', multi: 'multi', judge: 'judge' };
  
  let html = '<div class="question-card">';
  html += `<div class="q-type-badge ${typeClass[q.type]}">${typeMap[q.type]}</div>`;
  html += `<div class="q-number">第 ${q.displayId} 题</div>`;
  html += `<div class="q-text">${escapeHtml(q.question)}</div>`;
  
  const userAnswer = state.answers[state.currentIdx];
  state.answered = userAnswer !== null;
  
  if (q.type === 'judge') {
    html += '<div class="judge-options">';
    html += renderJudgeOption('true', '正确', q, userAnswer);
    html += renderJudgeOption('false', '错误', q, userAnswer);
    html += '</div>';
  } else {
    const isMulti = q.type === 'multi';
    html += '<div class="options">';
    const letters = Object.keys(q.options).sort();
    for (const letter of letters) {
      html += renderOption(letter, q.options[letter], q, userAnswer, isMulti);
    }
    html += '</div>';
  }
  
  if (state.answered && state.instant) {
    const isCorrect = checkAnswer(q, userAnswer);
    html += `<div class="answer-explain show">`;
    html += `<div class="label">${isCorrect ? '✅ 回答正确' : '❌ 回答错误'}</div>`;
    html += `<div style="margin-top:4px">正确答案：<b>${q.answer}</b></div>`;
    html += `</div>`;
  }
  
  html += '</div>';
  
  container.innerHTML = html;
  
  document.getElementById('prevBtn').disabled = state.currentIdx === 0;
  document.getElementById('nextBtn').textContent = state.currentIdx === total - 1 ? '完成' : '下一题';
}

function renderOption(letter, text, q, userAnswer, isMulti) {
  let classes = 'option';
  const selected = userAnswer && userAnswer.includes(letter);
  const correct = q.answer.includes(letter);
  
  if (state.answered && state.instant) {
    if (correct) classes += ' correct';
    else if (selected) classes += ' wrong';
  } else if (selected) {
    classes += ' selected';
  }
  
  const onclick = state.answered && state.instant ? '' : `onclick="selectOption('${letter}')"`;
  return `<div class="${classes}" ${onclick}>
    <div class="letter">${letter}</div>
    <div class="text">${escapeHtml(text)}</div>
  </div>`;
}

function renderJudgeOption(val, label, q, userAnswer) {
  let classes = 'option';
  const selected = userAnswer === val;
  const correct = q.answer === val;
  
  if (state.answered && state.instant) {
    if (correct) classes += ' correct';
    else if (selected) classes += ' wrong';
  } else if (selected) {
    classes += ' selected';
  }
  
  const onclick = state.answered && state.instant ? '' : `onclick="selectOption('${val}')"`;
  const icon = val === 'true' ? '✓' : '✗';
  return `<div class="${classes}" ${onclick}>
    <div class="letter">${icon}</div>
    <div class="text">${label}</div>
  </div>`;
}

function selectOption(val) {
  const q = state.questions[state.currentIdx];
  
  if (q.type === 'multi') {
    if (state.answers[state.currentIdx] === null) {
      state.answers[state.currentIdx] = [];
    }
    const arr = state.answers[state.currentIdx];
    const idx = arr.indexOf(val);
    if (idx > -1) {
      arr.splice(idx, 1);
    } else {
      arr.push(val);
    }
    arr.sort();
  } else {
    state.answers[state.currentIdx] = val;
    
    if (state.instant) {
      const isCorrect = checkAnswer(q, val);
      if (state.answers[state.currentIdx] !== null && !state.answered) {
        if (isCorrect) state.stats.right++;
        else state.stats.wrong++;
      }
      state.answered = true;
    }
  }
  
  renderQuestion();
}

function checkAnswer(q, answer) {
  if (q.type === 'multi') {
    if (!answer || !Array.isArray(answer)) return false;
    const a1 = [...answer].sort().join('');
    const a2 = [...q.answer].sort().join('');
    return a1 === a2;
  } else {
    return answer === q.answer;
  }
}

function prevQuestion() {
  if (state.currentIdx > 0) {
    state.currentIdx--;
    state.answered = state.answers[state.currentIdx] !== null;
    renderQuestion();
  }
}

function nextQuestion() {
  if (state.currentIdx < state.questions.length - 1) {
    // If not answered and not instant mode, mark as answered for stats
    if (!state.instant && state.answers[state.currentIdx] !== null && !state.answered) {
      const q = state.questions[state.currentIdx];
      if (checkAnswer(q, state.answers[state.currentIdx])) state.stats.right++;
      else state.stats.wrong++;
      state.answered = true;
    }
    state.currentIdx++;
    state.answered = state.answers[state.currentIdx] !== null;
    renderQuestion();
  } else {
    submitQuiz();
  }
}

function submitQuiz() {
  // Count unanswered
  let unanswered = 0;
  for (let i = 0; i < state.questions.length; i++) {
    if (state.answers[i] === null || (Array.isArray(state.answers[i]) && state.answers[i].length === 0)) {
      unanswered++;
    } else if (!state.instant && !state.answered) {
      // In non-instant mode, check answers at submission
      const q = state.questions[i];
      if (checkAnswer(q, state.answers[i])) state.stats.right++;
      else state.stats.wrong++;
    }
  }
  
  state.stats.skip = unanswered;
  const total = state.questions.length;
  const score = Math.round(state.stats.right / total * 100);
  const rate = Math.round(state.stats.right / (total - unanswered) * 100) || 0;
  
  // Save history
  try {
    const h = JSON.parse(localStorage.getItem('quizHistory') || '[]');
    h.push({ date: new Date().toISOString(), mode: state.mode, score, rate, right: state.stats.right, wrong: state.stats.wrong, skip: unanswered });
    if (h.length > 20) h.shift();
    localStorage.setItem('quizHistory', JSON.stringify(h));
  } catch(e) {}
  
  // Show result
  document.getElementById('quizView').classList.add('hidden');
  document.getElementById('resultView').classList.remove('hidden');
  document.getElementById('resultScore').textContent = score;
  document.getElementById('resultRight').textContent = state.stats.right;
  document.getElementById('resultWrong').textContent = state.stats.wrong;
  document.getElementById('resultSkip').textContent = unanswered;
  document.getElementById('resultRate').textContent = rate + '%';
  
  // Show wrong answers
  const wrongContainer = document.getElementById('wrongListContainer');
  let wrongHtml = '';
  let hasWrong = false;
  for (let i = 0; i < state.questions.length; i++) {
    const q = state.questions[i];
    const a = state.answers[i];
    if (a === null || (Array.isArray(a) && a.length === 0)) continue;
    if (!checkAnswer(q, a)) {
      if (!hasWrong) {
        wrongHtml = '<div style="margin-top:20px;text-align:left"><div style="font-size:16px;font-weight:600;margin-bottom:12px">错题回顾</div><div class="wrong-list">';
        hasWrong = true;
      }
      const userAns = Array.isArray(a) ? a.join('') : a;
      wrongHtml += `<div class="wrong-item"><div class="q">${i+1}. ${escapeHtml(q.question)}</div>`;
      wrongHtml += `<div class="a">你的答案：<span class="yours">${userAns}</span> | 正确答案：<span class="correct">${q.answer}</span></div></div>`;
    }
  }
  if (hasWrong) wrongHtml += '</div></div>';
  wrongContainer.innerHTML = wrongHtml;
}

function goHome() {
  document.getElementById('quizView').classList.add('hidden');
  document.getElementById('resultView').classList.add('hidden');
  document.getElementById('homeView').classList.remove('hidden');
  loadHistory();
}

function retryQuiz() {
  document.getElementById('resultView').classList.add('hidden');
  state.currentIdx = 0;
  state.answers = new Array(state.questions.length).fill(null);
  state.stats = { right: 0, wrong: 0, skip: 0 };
  document.getElementById('quizView').classList.remove('hidden');
  renderQuestion();
}

function quitQuiz() {
  if (confirm('确定要退出本次练习吗？')) {
    goHome();
  }
}

function escapeHtml(str) {
  if (!str) return '';
  return String(str).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}

init();
</script>
</body>
</html>
"@

[System.IO.File]::WriteAllText($htmlPath, $html, [System.Text.Encoding]::UTF8)
Write-Host "HTML generated at: $htmlPath"
Write-Host "File size: $((Get-Item $htmlPath).Length) bytes"
