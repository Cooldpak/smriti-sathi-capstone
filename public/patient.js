const $ = (selector) => document.querySelector(selector);
const icon = (...codes) => String.fromCodePoint(...codes);
const authCard = $('#patient-auth');
const homeCard = $('#patient-home');
const gameScreen = $('#game-screen');
const authError = $('#patient-auth-error');
const gameArea = $('#game-area');
const gameMessage = $('#game-message');
let token = sessionStorage.getItem('smriti.patient.token') || '';
let patient = null;
let startedAt = 0;
let activeGame = '';
let saved = false;

async function api(path, options = {}) {
  const response = await fetch(location.origin + path, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(options.headers || {}),
    },
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(data.detail || `Request failed (${response.status})`);
  return data;
}

function showHome() {
  authCard.hidden = true;
  gameScreen.hidden = true;
  homeCard.hidden = false;
  $('#patient-welcome').textContent = `Hello, ${patient.name}`;
  drawGameList();
  refreshProgress();
}

async function finishGame(correct, attempts, errors = Math.max(0, attempts - correct)) {
  if (saved) return;
  saved = true;
  gameArea.querySelectorAll('button').forEach((button) => { button.disabled = true; });
  const accuracy = attempts ? Math.max(0, Math.min(1, correct / attempts)) : 0;
  const responseTime = Math.min(1, (performance.now() - startedAt) / 120000);
  const levelKey = `smriti.level.${patient.id}.${activeGame}`;
  const level = Number(localStorage.getItem(levelKey) || 1);
  try {
    const result = await api(`/patients/${patient.id}/sessions`, {
      method: 'POST',
      body: JSON.stringify({
        client_id: crypto.randomUUID(),
        game: activeGame,
        accuracy,
        response_time: responseTime,
        error_rate: attempts ? Math.min(1, errors / attempts) : 0,
        level,
      }),
    });
    const nextLevel = Number(result.next_level || Math.min(10, level + 1));
    localStorage.setItem(levelKey, String(nextLevel));
    gameMessage.textContent = `Great work! Score: ${Math.round(result.score * 100)}%. You completed level ${level}; next time you will play level ${nextLevel}.`;
    refreshProgress();
  } catch (error) {
    const nextLevel = Math.min(10, level + 1);
    localStorage.setItem(levelKey, String(nextLevel));
    gameMessage.textContent = `Level ${level} complete. Your score could not sync just now; next time starts at level ${nextLevel}.`;
  }
  gameArea.querySelectorAll('button').forEach((button) => { button.disabled = true; });
  const back = document.createElement('button');
  back.className = 'secondary';
  back.textContent = 'Choose another activity';
  back.addEventListener('click', showHome);
  gameArea.append(back);
}

function beginGame(id, title, instructions) {
  activeGame = id;
  saved = false;
  startedAt = performance.now();
  homeCard.hidden = true;
  gameScreen.hidden = false;
  $('#game-title').textContent = title;
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.${id}`) || 1);
  $('#game-level').textContent = `Level ${level} of 10`;
  $('#game-instructions').textContent = instructions;
  gameArea.replaceChildren();
  gameMessage.textContent = '';
}

function drawGameList() {
  const games = [
    ['memory-match', 'Picture pairs', 'Find matching picture pairs.', icon(0x1F9E9)],
    ['sequence-recall', 'Remember the sequence', 'Look at a short sequence, then repeat it.', icon(0x1F522)],
    ['object-recall', 'Remember the objects', 'Remember a small group of everyday objects.', icon(0x1F34E)],
    ['word-recall', 'Remember the word', 'Look at a word, then find it again.', icon(0x1F4D6)],
    ['number-recall', 'Number echo', 'Remember the digits and repeat them in order.', icon(0x1F522)],
    ['location-recall', 'Location memory', 'Remember which tile lights up.', icon(0x1F4CD)],
    ['change-detect', 'Find what changed', 'Look at the pictures and spot the one that changed.', icon(0x1F50D)],
    ['name-pairs', 'Name and picture pairs', 'Remember which name belongs with each picture.', icon(0x1F465)],
    ['routine-order', 'Put the day in order', 'Choose daily activities in a sensible order.', icon(0x1F4C5)],
    ['color-pattern', 'Color pattern', 'Look at the pattern and choose what comes next.', icon(0x1F3A8)],
  ];
  const list = $('#game-list');
  list.replaceChildren();
  for (const [id, title, detail, graphic] of games) {
    const card = document.createElement('article');
    card.className = 'game-card';
    const picture = document.createElement('div'); picture.className = 'game-icon'; picture.textContent = graphic; picture.setAttribute('aria-hidden', 'true');
    const heading = document.createElement('h3');
    heading.textContent = title;
    const text = document.createElement('p');
    text.textContent = detail;
    const button = document.createElement('button');
    button.textContent = 'Play';
    button.addEventListener('click', () => startGame(id));
    card.append(picture, heading, text, button);
    list.append(card);
  }
}

function addButton(label, onClick, className = '') {
  const button = document.createElement('button');
  button.textContent = label;
  if (className) button.className = className;
  button.addEventListener('click', onClick);
  gameArea.append(button);
  return button;
}

function shuffle(items) {
  const result = [...items];
  for (let i = result.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [result[i], result[j]] = [result[j], result[i]];
  }
  return result;
}

function startGame(id) {
  if (id === 'memory-match') startPairs();
  if (id === 'sequence-recall') startSequence();
  if (id === 'object-recall') startObjects();
  if (id === 'word-recall') startWords();
  if (id === 'number-recall') startNumbers();
  if (id === 'location-recall') startLocation();
  if (id === 'change-detect') startChangeDetect();
  if (id === 'name-pairs') startNamePairs();
  if (id === 'routine-order') startRoutineOrder();
  if (id === 'color-pattern') startColorPattern();
}

function startPairs() {
  beginGame('memory-match', 'Picture pairs', 'Find every matching pair. Each level adds more pairs.');
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.memory-match`) || 1);
  const pool = [icon(0x1F33C), icon(0x1F34E), icon(0x1F426), icon(0x1F388), icon(0x1F319), icon(0x1F511), icon(0x2615), icon(0x1F4D6), icon(0x1F337), icon(0x1F34B)];
  const pairCount = Math.min(pool.length, 2 + level);
  const faces = shuffle(pool).slice(0, pairCount).flatMap((face) => [face, face]);
  const open = new Set();
  const matched = new Set();
  let moves = 0;
  function render() {
    gameArea.replaceChildren();
    faces.forEach((face, index) => {
      const button = document.createElement('button');
      button.className = 'game-tile';
      button.textContent = matched.has(index) || open.has(index) ? face : '?';
      button.setAttribute('aria-label', matched.has(index) || open.has(index) ? `Picture ${face}` : 'Hidden picture');
      button.disabled = matched.has(index) || open.has(index) || open.size === 2;
      button.addEventListener('click', () => {
        open.add(index);
        if (open.size === 2) {
          moves++;
          render();
          const pair = [...open];
          window.setTimeout(() => {
            if (faces[pair[0]] === faces[pair[1]]) pair.forEach((n) => matched.add(n));
            open.clear();
            if (matched.size === faces.length) finishGame(pairCount, moves, Math.max(0, moves - pairCount));
            else render();
          }, 600);
        } else render();
      });
      gameArea.append(button);
    });
  }
  render();
}

function startSequence() {
  beginGame('sequence-recall', 'Remember the sequence', 'Look carefully. After it disappears, tap the pictures in the same order.');
  const symbols = [icon(0x2600, 0xFE0F), icon(0x1F34E), icon(0x1F426), icon(0x1F33C), icon(0x1F388), icon(0x1F319), icon(0x1F511), icon(0x2615), icon(0x1F4D6), icon(0x1F337)];
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.sequence-recall`) || 1);
  const sequence = Array.from({ length: Math.min(10, level + 1) }, () => symbols[Math.floor(Math.random() * symbols.length)]);
  let position = 0;
  let mistakes = 0;
  const preview = document.createElement('p');
  preview.className = 'sequence-preview';
  preview.textContent = sequence.join('   ');
  gameArea.append(preview);
  window.setTimeout(() => {
    if (gameScreen.hidden) return;
    preview.textContent = 'Now repeat the sequence';
    symbols.forEach((symbol) => addButton(symbol, () => {
      if (symbol === sequence[position]) {
        position++;
        preview.textContent = `Good! ${position} of ${sequence.length}`;
        if (position === sequence.length) finishGame(sequence.length, sequence.length + mistakes, mistakes);
      } else {
        mistakes++;
        position = 0;
        preview.textContent = 'That’s okay. Try the sequence again.';
      }
    }, 'choice-tile'));
  }, 3000);
}

function startObjects() {
  beginGame('object-recall', 'Remember the objects', 'Remember the objects shown. Then choose one that was in the group.');
  const objects = [icon(0x1F34E), icon(0x1F511), icon(0x2615), icon(0x1F4D6), icon(0x1F337), icon(0x1F9F8), icon(0x1F570, 0xFE0F), icon(0x1F34B), icon(0x1FA91), icon(0x1F9C3), icon(0x1F950), icon(0x1F9C0)];
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.object-recall`) || 1);
  const itemCount = Math.min(8, 3 + Math.ceil(level / 2));
  const targets = shuffle(objects).slice(0, Math.min(8, 3 + level));
  let round = 0;
  let errors = 0;
  const prompt = document.createElement('p');
  prompt.className = 'sequence-preview';
  gameArea.append(prompt);
  function showRound() {
    if (round >= targets.length) {
      finishGame(targets.length, targets.length + errors, errors);
      return;
    }
    gameArea.querySelectorAll('button').forEach((button) => button.remove());
    const seen = shuffle(objects).slice(0, itemCount);
    const target = seen[0];
    prompt.textContent = seen.join('   ');
    window.setTimeout(() => {
      if (gameScreen.hidden) return;
      prompt.textContent = 'Which object did you see?';
      const options = shuffle([target, ...shuffle(objects.filter((item) => !seen.includes(item))).slice(0, 3)]);
      options.forEach((item) => addButton(item, () => {
        if (item === target) {
          round++;
          showRound();
        } else {
          errors++;
          prompt.textContent = 'Try another one.';
        }
      }, 'choice-tile'));
    }, 3000);
  }
  showRound();
}

function startWords() {
  beginGame('word-recall', 'Remember the word', 'Look at the word. When it disappears, choose the same word.');
  const words = ['MANGO', 'GARDEN', 'CHAIR', 'RIVER', 'LANTERN', 'MARKET', 'BASKET', 'WINDOW', 'ORANGE', 'FLOWER', 'MORNING', 'PENCIL'];
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.word-recall`) || 1);
  const targets = shuffle(words).slice(0, Math.min(words.length, 4 + level));
  let round = 0;
  let errors = 0;
  const prompt = document.createElement('p');
  prompt.className = 'word-preview';
  gameArea.append(prompt);
  function showRound() {
    if (round >= targets.length) {
      finishGame(targets.length, targets.length + errors, errors);
      return;
    }
    gameArea.querySelectorAll('button').forEach((button) => button.remove());
    const target = targets[round];
    prompt.textContent = target;
    window.setTimeout(() => {
      if (gameScreen.hidden) return;
      prompt.textContent = 'Which word did you see?';
      const options = shuffle([target, ...shuffle(words.filter((word) => !targets.includes(word))).slice(0, 3)]);
      options.forEach((word) => addButton(word, () => {
        if (word === target) {
          round++;
          showRound();
        } else {
          errors++;
          prompt.textContent = 'Try another word.';
        }
      }, 'word-choice'));
    }, Math.max(1200, 2800 - (level - 1) * 160));
  }
  showRound();
}


function startNumbers() {
  beginGame('number-recall', 'Number echo', 'Remember the digits. When they disappear, tap them in the same order.');
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.number-recall`) || 1);
  const digits = Array.from({length: 10}, (_, i) => String(i));
  const sequence = Array.from({length: Math.min(10, level + 2)}, () => digits[Math.floor(Math.random() * digits.length)]);
  let position = 0, mistakes = 0;
  const prompt = document.createElement('p'); prompt.className = 'sequence-preview'; prompt.textContent = sequence.join('   '); gameArea.append(prompt);
  window.setTimeout(() => {
    if (gameScreen.hidden) return;
    prompt.textContent = 'Repeat the digits in order';
    digits.forEach((digit) => addButton(digit, () => {
      if (digit === sequence[position]) { position++; prompt.textContent = `${position} of ${sequence.length}`; if (position === sequence.length) finishGame(sequence.length, sequence.length + mistakes, mistakes); }
      else { mistakes++; position = 0; prompt.textContent = 'Try the sequence again from the beginning.'; }
    }, 'choice-tile'));
  }, Math.max(900, 2600 - (level - 1) * 130));
}

function startLocation() {
  beginGame('location-recall', 'Location memory', 'Remember the highlighted tile, then tap its location.');
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.location-recall`) || 1);
  const side = Math.min(6, 2 + Math.floor((level - 1) / 2));
  const rounds = Math.min(8, 2 + level); let round = 0, errors = 0;
  const prompt = document.createElement('p'); prompt.className = 'sequence-preview'; gameArea.append(prompt);
  function showRound() {
    if (round >= rounds) { finishGame(rounds, rounds + errors, errors); return; }
    gameArea.querySelectorAll('button').forEach((button) => button.remove());
    const target = Math.floor(Math.random() * side * side);
    prompt.textContent = `Remember the lit tile (${round + 1} of ${rounds})`;
    for (let i = 0; i < side * side; i++) {
      const cell = addButton(i === target ? '?' : '', () => {
        if (i === target) { round++; showRound(); }
        else { errors++; prompt.textContent = 'Not that tile. Try again.'; }
      }, 'location-tile');
      cell.disabled = true;
      if (i === target) cell.classList.add('memory-highlight');
    }
    window.setTimeout(() => {
      if (gameScreen.hidden || saved) return;
      prompt.textContent = `Tap the tile (${round + 1} of ${rounds})`;
      gameArea.querySelectorAll('.location-tile').forEach((button) => { button.disabled = false; button.classList.remove('memory-highlight'); });
    }, Math.max(650, 1500 - (level - 1) * 80));
  }
  showRound();
}

function startChangeDetect() {
  beginGame('change-detect', 'Find what changed', 'Study the pictures. One picture will change; tap its location.');
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.change-detect`) || 1);
  const pool = [icon(0x1F34E), icon(0x1F426), icon(0x1F33C), icon(0x1F388), icon(0x1F319), icon(0x1F511), icon(0x2615), icon(0x1F4D6), icon(0x1F337), icon(0x1F34B), icon(0x1FA91), icon(0x1F9C0)];
  const count = Math.min(10, 4 + level); const rounds = Math.min(8, 2 + level); let round = 0, errors = 0;
  const prompt = document.createElement('p'); prompt.className = 'sequence-preview'; gameArea.append(prompt);
  function render(items, selectable, target = -1) {
    gameArea.querySelectorAll('button').forEach((button) => button.remove());
    items.forEach((item, i) => {
      const button = addButton(item, () => {
        if (i === target) { round++; showRound(); }
        else { errors++; prompt.textContent = 'Look again. Which picture changed?'; }
      }, 'change-tile');
      button.disabled = !selectable;
    });
  }
  function showRound() {
    if (round >= rounds) { finishGame(rounds, rounds + errors, errors); return; }
    const before = shuffle(pool).slice(0, count), changedAt = Math.floor(Math.random() * count);
    const after = [...before];
    const alternatives = pool.filter((item) => !before.includes(item));
    after[changedAt] = alternatives[Math.floor(Math.random() * alternatives.length)];
    prompt.textContent = `Remember these pictures (${round + 1} of ${rounds})`;
    render(before, false);
    window.setTimeout(() => {
      if (gameScreen.hidden || saved) return;
      prompt.textContent = 'Which position changed?'; render(after, true, changedAt);
    }, Math.max(800, 1900 - (level - 1) * 90));
  }
  showRound();
}

function startNamePairs() {
  beginGame('name-pairs', 'Name and picture pairs', 'Remember each picture with its name, then match them.');
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.name-pairs`) || 1);
  const icons = [icon(0x1F33C), icon(0x1F34E), icon(0x1F426), icon(0x1F388), icon(0x1F319), icon(0x1F511), icon(0x2615), icon(0x1F4D6)];
  const names = ['Asha', 'Ravi', 'Meera', 'Arun', 'Leela', 'Kiran', 'Nila', 'Dev'];
  const count = Math.min(icons.length, 2 + level); const pairs = shuffle(icons).slice(0, count).map((symbol, i) => ({symbol, name: names[i]}));
  let round = 0, errors = 0; const order = shuffle(pairs);
  const prompt = document.createElement('p'); prompt.className = 'sequence-preview'; gameArea.append(prompt);
  function ask() {
    if (round >= order.length) { finishGame(order.length, order.length + errors, errors); return; }
    gameArea.querySelectorAll('button').forEach((button) => button.remove());
    const pair = order[round]; prompt.textContent = `${pair.symbol}  Who was with this picture? (${round + 1} of ${order.length})`;
    shuffle([pair.name, ...shuffle(names.filter((name) => !pairs.some((entry) => entry.name === name))).slice(0, 3)]).forEach((name) => addButton(name, () => {
      if (name === pair.name) { round++; ask(); }
      else { errors++; prompt.textContent = `${pair.symbol}  Try another name.`; }
    }, 'word-choice'));
  }
  prompt.textContent = pairs.map((pair) => `${pair.symbol} ${pair.name}`).join('     ');
  window.setTimeout(() => { if (!gameScreen.hidden) { prompt.textContent = 'Now match each picture to its name.'; ask(); } }, Math.max(1200, 3000 - (level - 1) * 160));
}

function startRoutineOrder() {
  beginGame('routine-order', 'Put the day in order', 'Choose the daily activities in a sensible order.');
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.routine-order`) || 1);
  const steps = ['Wake up', 'Wash and dress', 'Have breakfast', 'Take a walk', 'Have lunch', 'Rest', 'Have dinner', 'Get ready for bed'].slice(0, Math.min(8, 2 + Math.ceil(level / 2)));
  let position = 0, attempts = 0, errors = 0; const prompt = document.createElement('p'); prompt.className = 'sequence-preview'; gameArea.append(prompt);
  function showOptions() {
    if (position >= steps.length) { finishGame(steps.length, attempts, errors); return; }
    gameArea.querySelectorAll('button').forEach((button) => button.remove());
    prompt.textContent = `Choose activity ${position + 1} of ${steps.length}`;
    shuffle(steps.filter((_, i) => i >= position)).forEach((step) => addButton(step, () => {
      attempts++;
      if (step === steps[position]) position++;
      else errors++;
      showOptions();
    }, 'routine-choice'));
  }
  showOptions();
}

function startColorPattern() {
  beginGame('color-pattern', 'Color pattern', 'Study the pattern and choose which color comes next.');
  const level = Number(localStorage.getItem(`smriti.level.${patient.id}.color-pattern`) || 1);
  const colors = [icon(0x1F534), icon(0x1F535), icon(0x1F7E2), icon(0x1F7E1)];
  const cycleLength = Math.min(colors.length, 2 + Math.floor((level - 1) / 3));
  const cycle = colors.slice(0, cycleLength); const shownCount = Math.min(10, level + 3);
  const pattern = Array.from({length: shownCount}, (_, i) => cycle[i % cycleLength]);
  const answer = cycle[shownCount % cycleLength];
  const prompt = document.createElement('p'); prompt.className = 'sequence-preview'; prompt.textContent = `${pattern.join('   ')}   ?`; gameArea.append(prompt);
  shuffle(colors).forEach((color) => addButton(color, () => {
    const correct = color === answer; finishGame(correct ? 1 : 0, 1, correct ? 0 : 1);
    prompt.textContent = correct ? 'Correct pattern.' : `The next color was ${answer}.`;
  }, 'choice-tile'));
}

async function refreshProgress() {
  const container = $('#patient-progress');
  if (!container || !patient) return;
  try {
    const analytics = await api(`/patients/${patient.id}/analytics`);
    const latest = new Map();
    for (const item of analytics.trend) latest.set(item.game, item);
    const games = [
      ['memory-match', 'Picture pairs'],
      ['sequence-recall', 'Remember the sequence'],
      ['object-recall', 'Remember the objects'],
      ['word-recall', 'Remember the word'],
      ['number-recall', 'Number echo'],
      ['location-recall', 'Location memory'],
      ['change-detect', 'Find what changed'],
      ['name-pairs', 'Name and picture pairs'],
      ['routine-order', 'Put the day in order'],
      ['color-pattern', 'Color pattern'],
    ];
    container.replaceChildren();
    for (const [id, title] of games) {
      const last = latest.get(id);
      const savedLevel = Number(localStorage.getItem(`smriti.level.${patient.id}.${id}`) || 1);
      const nextLevel = last ? Math.max(savedLevel, Math.min(10, last.level + 1)) : savedLevel;
      localStorage.setItem(`smriti.level.${patient.id}.${id}`, String(nextLevel));
      const card = document.createElement('article');
      card.className = 'game-card progress-card';
      const heading = document.createElement('h3'); heading.textContent = title;
      const levelText = document.createElement('p'); levelText.textContent = `Next level: ${nextLevel} of 10`;
      const score = document.createElement('p'); score.textContent = last ? `Most recent score: ${Math.round(last.score * 100)}%` : 'Score: Play a game to begin';
      card.append(heading, levelText, score); container.append(card);
    }
  } catch (error) {
    container.textContent = 'Progress and scores will appear after your first game syncs.';
  }
}

$('#patient-login-form').addEventListener('submit', async (event) => {
  event.preventDefault();
  authError.textContent = '';
  const form = new FormData(event.currentTarget);
  try {
    const result = await api('/auth/login', { method: 'POST', body: JSON.stringify({ email: form.get('email'), password: form.get('password') }) });
    if (result.role !== 'patient') throw new Error('This is the patient portal. Use the caregiver dashboard for caregiver accounts.');
    token = result.access_token;
    patient = await api('/my/patient');
    sessionStorage.setItem('smriti.patient.token', token);
    showHome();
  } catch (error) { authError.textContent = error.message; }
});

$('#patient-claim-form').addEventListener('submit', async (event) => {
  event.preventDefault();
  authError.textContent = '';
  const form = new FormData(event.currentTarget);
  try {
    const result = await api('/patients/claim', { method: 'POST', body: JSON.stringify({ name: form.get('name'), code: form.get('code'), email: form.get('email'), password: form.get('password') }) });
    token = result.access_token;
    patient = await api('/my/patient');
    sessionStorage.setItem('smriti.patient.token', token);
    showHome();
  } catch (error) { authError.textContent = error.message; }
});

$('#patient-logout').addEventListener('click', () => {
  sessionStorage.removeItem('smriti.patient.token');
  token = '';
  patient = null;
  gameScreen.hidden = true;
  homeCard.hidden = true;
  authCard.hidden = false;
});
$('#game-back').addEventListener('click', showHome);

if (token) {
  api('/my/patient').then((profile) => { patient = profile; showHome(); }).catch(() => {
    sessionStorage.removeItem('smriti.patient.token');
    token = '';
  });
}
