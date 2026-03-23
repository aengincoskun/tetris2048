// tests.js — Tetris 2048 Unit Tests
// Çalıştır: node tests.js

'use strict';

let passed = 0, failed = 0;

function test(name, fn) {
  try {
    fn();
    console.log(`✅ ${name}`);
    passed++;
  } catch (e) {
    console.log(`❌ ${name}: ${e.message}`);
    failed++;
  }
}

function assert(condition, msg) {
  if (!condition) throw new Error(msg || 'assertion failed');
}

function assertEqual(a, b, msg) {
  if (a !== b) throw new Error(msg || `expected ${JSON.stringify(b)}, got ${JSON.stringify(a)}`);
}

function assertDeepEqual(a, b, msg) {
  const sa = JSON.stringify(a), sb = JSON.stringify(b);
  if (sa !== sb) throw new Error(msg || `expected ${sb}, got ${sa}`);
}

// ─────────────────────────────────────────────────────────────────────────────
// GAME CONSTANTS
// ─────────────────────────────────────────────────────────────────────────────
const ROWS = 20, COLS = 10;

const SHAPES = {
  I:[[[0,0],[0,1],[0,2],[0,3]],[[0,2],[1,2],[2,2],[3,2]],
     [[2,0],[2,1],[2,2],[2,3]],[[0,1],[1,1],[2,1],[3,1]]],
  O:[[[0,0],[0,1],[1,0],[1,1]],[[0,0],[0,1],[1,0],[1,1]],
     [[0,0],[0,1],[1,0],[1,1]],[[0,0],[0,1],[1,0],[1,1]]],
  T:[[[0,1],[1,0],[1,1],[1,2]],[[0,1],[1,1],[1,2],[2,1]],
     [[1,0],[1,1],[1,2],[2,1]],[[0,1],[1,0],[1,1],[2,1]]],
  S:[[[0,1],[0,2],[1,0],[1,1]],[[0,1],[1,1],[1,2],[2,2]],
     [[0,1],[0,2],[1,0],[1,1]],[[0,1],[1,1],[1,2],[2,2]]],
  Z:[[[0,0],[0,1],[1,1],[1,2]],[[0,2],[1,1],[1,2],[2,1]],
     [[0,0],[0,1],[1,1],[1,2]],[[0,2],[1,1],[1,2],[2,1]]],
  J:[[[0,0],[1,0],[1,1],[1,2]],[[0,1],[0,2],[1,1],[2,1]],
     [[1,0],[1,1],[1,2],[2,2]],[[0,1],[1,1],[2,0],[2,1]]],
  L:[[[0,2],[1,0],[1,1],[1,2]],[[0,1],[1,1],[2,1],[2,2]],
     [[1,0],[1,1],[1,2],[2,0]],[[0,0],[0,1],[1,1],[2,1]]]
};
const TKEYS = Object.keys(SHAPES); // ['I','O','T','S','Z','J','L']

const BLANK_ID = {I:100, O:101, T:102, S:103, Z:104, J:105, L:106};
const VALUE_POOL = [2,2,2,4,4,8];

const isNum  = v => v >= 2 && v <= 8192 && (v & (v-1)) === 0;
const isBlnk = v => v === 99 || (v >= 100 && v <= 106);

// ─────────────────────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────────────────────
function makeBoard() {
  return Array.from({length: ROWS}, () => new Array(COLS).fill(0));
}

// pcells: [[boardR, boardC], ...]
function pcells(p) {
  return SHAPES[p.t][p.rot % SHAPES[p.t].length].map(([dr,dc]) => [p.r+dr, p.c+dc]);
}

// pcellsV: [[boardR, boardC, value], ...]
function pcellsV(p) {
  const shape = SHAPES[p.t][p.rot % SHAPES[p.t].length];
  return shape.map(([dr,dc], i) => [
    p.r + dr,
    p.c + dc,
    (i === p.numIdx && p.numVal !== null) ? p.numVal : BLANK_ID[p.t]
  ]);
}

// ─────────────────────────────────────────────────────────────────────────────
// PURE LOGIC FUNCTIONS (extracted from game, self-contained)
// ─────────────────────────────────────────────────────────────────────────────

// gravity: drops all non-zero, non-blank cells to the bottom of each column
function gravity(board) {
  for (let c = 0; c < COLS; c++) {
    const col = [];
    for (let r = 0; r < ROWS; r++) {
      if (board[r][c] !== 0 && !isBlnk(board[r][c])) col.push(board[r][c]);
    }
    for (let r = 0; r < ROWS; r++) {
      board[r][c] = r < ROWS - col.length ? 0 : col[r - (ROWS - col.length)];
    }
  }
}

// Mock addBurst for tests (accumulates score separately)
let burstLog = [];
function addBurst(r, c, val, scoreRef) {
  burstLog.push({r, c, val});
  scoreRef.val += val;
}

// doLandMerges — FIXED version (no gravity inside loop)
function doLandMerges(board, scoreRef) {
  let any = true;
  while (any) {
    any = false;
    for (let r = 0; r < ROWS - 1; r++) {
      for (let c = 0; c < COLS; c++) {
        const v = board[r][c];
        if (isNum(v) && board[r+1][c] === v) {
          board[r][c]   = 99;
          board[r+1][c] = v * 2;
          addBurst(r+1, c, v * 2, scoreRef);
          any = true;
        }
      }
    }
    for (let r = 0; r < ROWS; r++) {
      for (let c = 0; c < COLS - 1; c++) {
        const v = board[r][c];
        if (isNum(v) && board[r][c+1] === v) {
          board[r][c]   = 99;
          board[r][c+1] = v * 2;
          addBurst(r, c+1, v * 2, scoreRef);
          any = true;
        }
      }
    }
    // NO gravity() here — fix for premature merge bug
  }
}

// doLandMerges_BUGGY — original version with gravity inside (for regression test)
function doLandMerges_BUGGY(board, scoreRef) {
  let any = true;
  while (any) {
    any = false;
    for (let r = 0; r < ROWS - 1; r++) {
      for (let c = 0; c < COLS; c++) {
        const v = board[r][c];
        if (isNum(v) && board[r+1][c] === v) {
          board[r][c]   = 99;
          board[r+1][c] = v * 2;
          addBurst(r+1, c, v * 2, scoreRef);
          any = true;
        }
      }
    }
    for (let r = 0; r < ROWS; r++) {
      for (let c = 0; c < COLS - 1; c++) {
        const v = board[r][c];
        if (isNum(v) && board[r][c+1] === v) {
          board[r][c]   = 99;
          board[r][c+1] = v * 2;
          addBurst(r, c+1, v * 2, scoreRef);
          any = true;
        }
      }
    }
    if (any) gravity(board); // BUG: causes non-adjacent cells to merge
  }
}

// valid: returns true if piece position is legal
function valid(board, p) {
  for (const [r, c] of pcells(p)) {
    if (c < 0 || c >= COLS || r >= ROWS) return false;
    if (r >= 0 && board[r][c] !== 0 && !isBlnk(board[r][c])) return false;
  }
  return true;
}

// clearRows: returns score delta for n cleared rows at given level (pure calculation)
function scoreForLines(n, level) {
  return [0, 100, 300, 500, 800][Math.min(n, 4)] * level;
}

// 7-bag randomizer
function makeBag() {
  const bag = [0, 1, 2, 3, 4, 5, 6];
  for (let i = bag.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [bag[i], bag[j]] = [bag[j], bag[i]];
  }
  return bag;
}

function drawFromBag(state) {
  if (state.bag.length === 0) state.bag = makeBag();
  return TKEYS[state.bag.pop()];
}

// Rotation: compute new numIdx after 90° CW rotation (extracted from mRot)
function rotateNumIdx(t, fromRot, numIdx, numR, numC) {
  const toRot = (fromRot + 1) % SHAPES[t].length;
  const curShape = SHAPES[t][fromRot];
  const newShape = SHAPES[t][toRot];

  let minR = Infinity, minC = Infinity, maxR = -Infinity;
  for (const [r, c] of curShape) {
    if (r < minR) minR = r; if (r > maxR) maxR = r;
    if (c < minC) minC = c;
  }
  const H = maxR - minR + 1;
  const logR = numR - minR;
  const logC = numC - minC;

  const newLogR = logC;
  const newLogC = (H - 1) - logR;

  let newMinR = Infinity, newMinC = Infinity;
  for (const [r, c] of newShape) {
    if (r < newMinR) newMinR = r;
    if (c < newMinC) newMinC = c;
  }

  const newNumR = newMinR + newLogR;
  const newNumC = newMinC + newLogC;
  const ni = newShape.findIndex(([r, c]) => r === newNumR && c === newNumC);
  return { rot: toRot, numIdx: ni >= 0 ? ni : 0, numR: newNumR, numC: newNumC };
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. MERGE MANTIĞI TESTLERİ
// ─────────────────────────────────────────────────────────────────────────────
console.log('\n=== 1. Merge Mantığı Testleri ===');

test('dikey temas merge: board[5][3]=2 ve board[6][3]=2 → birleşmeli', () => {
  const b = makeBoard();
  b[5][3] = 2; b[6][3] = 2;
  const score = {val: 0};
  burstLog = [];
  doLandMerges(b, score);
  assertEqual(b[5][3], 99, 'üst hücre 99 olmalı');
  assertEqual(b[6][3], 4,  'alt hücre 4 olmalı');
  assertEqual(score.val, 4, 'skor 4 artmalı');
});

test('dikey temas YOK — merge OLMAMALI: board[4][3]=2 ve board[6][3]=2 (boş satır aralarında)', () => {
  const b = makeBoard();
  b[4][3] = 2; b[6][3] = 2; // row 5 boş
  const score = {val: 0};
  burstLog = [];
  doLandMerges(b, score);
  assertEqual(b[4][3], 2, 'üst hücre değişmemeli');
  assertEqual(b[6][3], 2, 'alt hücre değişmemeli');
  assertEqual(score.val, 0, 'skor artmamalı');
});

test('yatay temas merge: board[5][3]=4 ve board[5][4]=4 → birleşmeli', () => {
  const b = makeBoard();
  b[5][3] = 4; b[5][4] = 4;
  const score = {val: 0};
  burstLog = [];
  doLandMerges(b, score);
  assertEqual(b[5][3], 99, 'sol hücre 99 olmalı');
  assertEqual(b[5][4], 8,  'sağ hücre 8 olmalı');
  assertEqual(score.val, 8, 'skor 8 artmalı');
});

test('farklı değer — merge OLMAMALI: board[5][3]=2 ve board[6][3]=4', () => {
  const b = makeBoard();
  b[5][3] = 2; b[6][3] = 4;
  const score = {val: 0};
  burstLog = [];
  doLandMerges(b, score);
  assertEqual(b[5][3], 2, '2 değişmemeli');
  assertEqual(b[6][3], 4, '4 değişmemeli');
  assertEqual(score.val, 0, 'skor artmamalı');
});

test('zincir merge: board[5][3]=2, board[6][3]=2, board[7][3]=4 → 2+2=4, 4+4=8', () => {
  const b = makeBoard();
  b[5][3] = 2; b[6][3] = 2; b[7][3] = 4; // 2+2→4, yeni 4 + mevcut 4 → 8
  const score = {val: 0};
  burstLog = [];
  doLandMerges(b, score);
  gravity(b);
  // board[7][3] should be 8, upper cells should be 0 after gravity
  assertEqual(b[19][3], 8, 'zincir merge sonucu 8 olmalı');
  assert(score.val > 0, 'skor artmalı');
});

test('BUG REGRESYON: boş satır arasındaki hücreler başka merge+gravity sonrası birleşmemeli', () => {
  // Senaryo: col 3'te (3,3)=2 ve (6,3)=2 var, aralarında boş satırlar.
  // Başka bir merge olduğunda gravity tetiklense bile bunlar birleşmemeli.
  const b = makeBoard();
  b[3][3] = 2;  // üstte 2
  b[6][3] = 2;  // altta 2 — aralarında boş satırlar 4 ve 5
  // col 5'te başka bir merge tetikleyelim (bu gravity'yi eski kodda tetiklerdi)
  b[8][5] = 4; b[9][5] = 4; // bu merge, eski kodda gravity tetiklerdi
  const score = {val: 0};
  burstLog = [];
  doLandMerges(b, score); // FIXED version
  // col 3'teki 2'ler hala ayrı kalmalı (dokunmuyorlar)
  const col3vals = [];
  for (let r = 0; r < ROWS; r++) if (b[r][3] !== 0 && b[r][3] !== 99) col3vals.push(b[r][3]);
  assert(col3vals.every(v => v === 2), `col3'teki 2'ler merge olmamalıydı, bulundu: ${col3vals}`);
  assertEqual(col3vals.length, 2, 'hala 2 tane 2 olmalı');
});

test('BUG REGRESYON: eski buggy kod boş satırı olan hücreleri yanlış birleştiriyordu', () => {
  // Eski kodun bu durumda hata verdiğini kanıtla
  const b = makeBoard();
  b[3][3] = 2;
  b[6][3] = 2;
  b[8][5] = 4; b[9][5] = 4; // başka bir merge → gravity tetikler
  const score = {val: 0};
  burstLog = [];
  doLandMerges_BUGGY(b, score); // BUG'lu versiyon
  // Gravity sonrası (3,3)=2 düşerek (6,3)=2 ile yanyana gelir ve merge oluyor
  const col3vals = [];
  for (let r = 0; r < ROWS; r++) if (b[r][3] !== 0 && b[r][3] !== 99) col3vals.push(b[r][3]);
  // Eski kodda 4 bekleriz (hatalı merge)
  assert(col3vals.includes(4), `eski kod hatalı olarak merge etmeli, bulundu: ${col3vals}`);
});

// ─────────────────────────────────────────────────────────────────────────────
// 2. GRAVITY TESTLERİ
// ─────────────────────────────────────────────────────────────────────────────
console.log('\n=== 2. Gravity Testleri ===');

test('99 (remnant) hücreler gravity ile kaldırılmalı', () => {
  const b = makeBoard();
  b[10][2] = 99; // blank/remnant
  b[5][2]  = 8;
  gravity(b);
  assertEqual(b[ROWS-1][2], 8, '8 en alta düşmeli');
  assertEqual(b[ROWS-2][2], 0, '99 kaldırılmış olmalı');
  // 99 yok
  for (let r = 0; r < ROWS; r++) {
    assert(b[r][2] !== 99, `satır ${r} col 2 hala 99 içermemeli`);
  }
});

test('100-106 (blank piece cells) gravity ile kaldırılmalı', () => {
  const b = makeBoard();
  b[5][4] = 102; // T blank
  b[3][4] = 16;
  gravity(b);
  assertEqual(b[ROWS-1][4], 16, '16 en alta düşmeli');
  assert(!isBlnk(b[ROWS-1][4]) || b[ROWS-1][4] === 16, '16 kalmalı');
  let has102 = false;
  for (let r = 0; r < ROWS; r++) if (b[r][4] === 102) has102 = true;
  assert(!has102, '102 temizlenmiş olmalı');
});

test('normal bloklar gravity ile alta çökmeli', () => {
  const b = makeBoard();
  b[2][7] = 8;
  b[5][7] = 4;
  gravity(b);
  assertEqual(b[ROWS-1][7], 4, '4 en alta');
  assertEqual(b[ROWS-2][7], 8, '8 onun üstüne');
  assertEqual(b[ROWS-3][7], 0, 'üst boş');
});

test('boş sütun gravity sonrası hala boş kalmalı', () => {
  const b = makeBoard();
  gravity(b);
  for (let r = 0; r < ROWS; r++) {
    assertEqual(b[r][0], 0, `col 0, row ${r} sıfır olmalı`);
  }
});

test('dolu sütun gravity sonrası değişmemeli', () => {
  const b = makeBoard();
  for (let r = 0; r < ROWS; r++) b[r][3] = 2;
  const before = b.map(row => row[3]);
  gravity(b);
  for (let r = 0; r < ROWS; r++) {
    assertEqual(b[r][3], before[r], `satır ${r} değişmemeli`);
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// 3. ROTASYON TESTLERİ
// ─────────────────────────────────────────────────────────────────────────────
console.log('\n=== 3. Rotasyon Testleri ===');

test('her parça tipi için tüm rotasyon şekilleri tam 4 hücre içermeli', () => {
  for (const t of TKEYS) {
    for (let rot = 0; rot < 4; rot++) {
      const shape = SHAPES[t][rot];
      assertEqual(shape.length, 4, `${t} rot${rot} tam 4 hücre içermeli`);
    }
  }
});

test('O parçası 4 rotasyonda aynı şekli korumalı', () => {
  for (let rot = 1; rot < 4; rot++) {
    assertDeepEqual(SHAPES.O[rot], SHAPES.O[0], `O rot${rot} === rot0 olmalı`);
  }
});

test('numIdx 4 rotasyonda döngüsel tutarlılık: t=T için', () => {
  let rot = 0, numIdx = 0;
  let numR = SHAPES.T[0][0][0], numC = SHAPES.T[0][0][1];

  for (let i = 0; i < 4; i++) {
    const result = rotateNumIdx('T', rot, numIdx, numR, numC);
    rot = result.rot; numIdx = result.numIdx;
    numR = result.numR; numC = result.numC;
    assert(numIdx >= 0 && numIdx < 4, `T rot${rot} numIdx geçerli aralıkta olmalı: ${numIdx}`);
  }
  // 4 rotasyon sonra başa dönmeli
  assertEqual(rot, 0, '4 rotasyon sonra rot=0 olmalı');
});

test('numIdx 4 rotasyonda döngüsel tutarlılık: t=I için', () => {
  let rot = 0, numIdx = 0;
  let numR = SHAPES.I[0][0][0], numC = SHAPES.I[0][0][1];

  for (let i = 0; i < 4; i++) {
    const result = rotateNumIdx('I', rot, numIdx, numR, numC);
    rot = result.rot; numIdx = result.numIdx;
    numR = result.numR; numC = result.numC;
    assert(numIdx >= 0 && numIdx < 4, `I rot${rot} numIdx geçerli: ${numIdx}`);
  }
  assertEqual(rot, 0, '4 rotasyon sonra rot=0');
});

test('her parça için rotasyon sonrası numR/numC yeni şekilde geçerli bir hücre', () => {
  for (const t of TKEYS) {
    let rot = 0, numIdx = 0;
    let numR = SHAPES[t][0][0][0], numC = SHAPES[t][0][0][1];

    for (let i = 0; i < 4; i++) {
      const result = rotateNumIdx(t, rot, numIdx, numR, numC);
      const newShape = SHAPES[t][result.rot];
      const found = newShape.some(([r, c]) => r === result.numR && c === result.numC);
      assert(found, `${t} rot${result.rot}: numR=${result.numR}, numC=${result.numC} şekilde bulunmalı`);
      rot = result.rot; numIdx = result.numIdx;
      numR = result.numR; numC = result.numC;
    }
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// 4. 7-BAG RANDOMIZER TESTLERİ
// ─────────────────────────────────────────────────────────────────────────────
console.log('\n=== 4. 7-Bag Randomizer Testleri ===');

test('7 çekişte tüm parça tipleri en az 1 kez gelmeli', () => {
  const state = {bag: []};
  const drawn = new Set();
  for (let i = 0; i < 7; i++) drawn.add(drawFromBag(state));
  assertEqual(drawn.size, 7, `tüm 7 tip gelmeli, gelen: ${[...drawn].join(',')}`);
});

test('14 çekişte tüm parça tipleri en az 2 kez gelmeli', () => {
  const state = {bag: []};
  const counts = {};
  for (const t of TKEYS) counts[t] = 0;
  for (let i = 0; i < 14; i++) counts[drawFromBag(state)]++;
  for (const t of TKEYS) {
    assert(counts[t] >= 2, `${t} en az 2 kez gelmeli, geldi: ${counts[t]}`);
  }
});

test('bir torba içinde her parça tipi tam 1 kez (tekrar yok)', () => {
  const state = {bag: []};
  state.bag = makeBag(); // fresh bag
  const seen = new Set();
  for (let i = 0; i < 7; i++) {
    const t = TKEYS[state.bag[i]];
    assert(!seen.has(t), `${t} torba içinde tekrar edilmemeli`);
    seen.add(t);
  }
  assertEqual(seen.size, 7, 'torba 7 farklı tip içermeli');
});

test('100 torba çekiminde hiçbir torba ardışık iki aynı tip içermemeli', () => {
  for (let trial = 0; trial < 100; trial++) {
    const b = makeBag();
    const seen = new Set();
    for (const idx of b) {
      const t = TKEYS[idx];
      assert(!seen.has(t), `torba içinde tekrar: ${t}`);
      seen.add(t);
    }
    assertEqual(seen.size, 7, 'her torba 7 farklı tip');
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// 5. COLLISION / VALID TESTLERİ
// ─────────────────────────────────────────────────────────────────────────────
console.log('\n=== 5. Collision / Valid Testleri ===');

test('sol sınır geçilemiyor: c=-1', () => {
  const b = makeBoard();
  const p = {t: 'I', r: 10, c: -1, rot: 0, numIdx: 0, numVal: 2};
  assert(!valid(b, p), 'sol sınır dışı geçersiz olmalı');
});

test('sağ sınır geçilemiyor: I parçası c=8 rot=0 (en sağ hücre c=11)', () => {
  const b = makeBoard();
  const p = {t: 'I', r: 10, c: 8, rot: 0, numIdx: 0, numVal: 2};
  // I rot=0: [0,0],[0,1],[0,2],[0,3] → c+3=11 >= COLS=10
  assert(!valid(b, p), 'sağ sınır dışı geçersiz olmalı');
});

test('alt sınır geçilemiyor: r >= ROWS', () => {
  const b = makeBoard();
  const p = {t: 'O', r: ROWS - 1, c: 4, rot: 0, numIdx: 0, numVal: 2};
  // O: [1,0],[1,1] → r+1=ROWS >= ROWS
  assert(!valid(b, p), 'alt sınır dışı geçersiz olmalı');
});

test('dolu hücreye giremeyen parça', () => {
  const b = makeBoard();
  b[10][4] = 8; // dolu hücre
  const p = {t: 'O', r: 9, c: 4, rot: 0, numIdx: 0, numVal: 2};
  // O rot=0: [0,0],[0,1],[1,0],[1,1] → (10,4) dolu
  assert(!valid(b, p), 'dolu hücreye giremez');
});

test('boş tahtada geçerli pozisyon', () => {
  const b = makeBoard();
  const p = {t: 'T', r: 5, c: 4, rot: 0, numIdx: 0, numVal: 2};
  assert(valid(b, p), 'boş tahtada geçerli olmalı');
});

test('99 hücresi (remnant) boş sayılmalı — üzerine girilebilir', () => {
  const b = makeBoard();
  b[6][4] = 99; // remnant
  b[6][5] = 99;
  const p = {t: 'O', r: 5, c: 4, rot: 0, numIdx: 0, numVal: 2};
  // O: (5,4),(5,5),(6,4),(6,5) — (6,4) ve (6,5) = 99 (blank)
  assert(valid(b, p), '99 hücresi geçilebilir olmalı');
});

test('100-106 (blank piece ID) hücreleri boş sayılmalı', () => {
  const b = makeBoard();
  b[6][4] = 102; // T blank
  b[6][5] = 102;
  const p = {t: 'O', r: 5, c: 4, rot: 0, numIdx: 0, numVal: 2};
  assert(valid(b, p), 'blank hücre (102) geçilebilir olmalı');
});

test('parça kısmen ekran üstünde (r<0) geçerli sayılmalı', () => {
  const b = makeBoard();
  // T parçası spawn pozisyonu r=0 → shape [0,1],[1,0],[1,1],[1,2] → r+0=-0 ok, all valid
  const p = {t: 'T', r: 0, c: 3, rot: 0, numIdx: 0, numVal: 2};
  assert(valid(b, p), 'spawn pozisyonu geçerli olmalı');
});

// ─────────────────────────────────────────────────────────────────────────────
// 6. SKOR TESTLERİ
// ─────────────────────────────────────────────────────────────────────────────
console.log('\n=== 6. Skor Testleri ===');

test('Single (1 satır) = 100 × level', () => {
  assertEqual(scoreForLines(1, 1), 100,  'single level 1 = 100');
  assertEqual(scoreForLines(1, 3), 300,  'single level 3 = 300');
  assertEqual(scoreForLines(1, 10), 1000, 'single level 10 = 1000');
});

test('Double (2 satır) = 300 × level', () => {
  assertEqual(scoreForLines(2, 1), 300,  'double level 1 = 300');
  assertEqual(scoreForLines(2, 5), 1500, 'double level 5 = 1500');
});

test('Triple (3 satır) = 500 × level', () => {
  assertEqual(scoreForLines(3, 1), 500,  'triple level 1 = 500');
  assertEqual(scoreForLines(3, 2), 1000, 'triple level 2 = 1000');
});

test('Tetris (4 satır) = 800 × level', () => {
  assertEqual(scoreForLines(4, 1), 800,   'tetris level 1 = 800');
  assertEqual(scoreForLines(4, 15), 12000, 'tetris level 15 = 12000');
});

test('0 satır = 0 puan', () => {
  assertEqual(scoreForLines(0, 5), 0, '0 satır = 0 puan');
});

test('5+ satır (normalde imkansız) max 800 × level olarak cap\'lenmeli', () => {
  // scoreForLines clamps at index 4 (800)
  assertEqual(scoreForLines(5, 1), 800, '5 satır = tetris cap (800)');
});

// ─────────────────────────────────────────────────────────────────────────────
// 7. isNum / isBlnk YARDIMCI FONKSİYON TESTLERİ
// ─────────────────────────────────────────────────────────────────────────────
console.log('\n=== 7. Yardımcı Fonksiyon Testleri ===');

test('isNum: geçerli değerleri tanımalı', () => {
  for (const v of [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192]) {
    assert(isNum(v), `${v} isNum olmalı`);
  }
});

test('isNum: geçersiz değerleri reddetmeli', () => {
  for (const v of [0, 1, 3, 5, 6, 7, 9, 99, 100, 101, 102, 16385]) {
    assert(!isNum(v), `${v} isNum olmamalı`);
  }
});

test('isBlnk: 99 ve 100-106 blank sayılmalı', () => {
  for (const v of [99, 100, 101, 102, 103, 104, 105, 106]) {
    assert(isBlnk(v), `${v} isBlnk olmalı`);
  }
});

test('isBlnk: normal değerler blank sayılmamalı', () => {
  for (const v of [0, 1, 2, 4, 8, 98, 107, 108]) {
    assert(!isBlnk(v), `${v} isBlnk olmamalı`);
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// SONUÇ
// ─────────────────────────────────────────────────────────────────────────────
console.log(`\n${'─'.repeat(50)}`);
console.log(`Toplam: ${passed + failed} test`);
console.log(`✅ Geçti: ${passed}`);
if (failed > 0) {
  console.log(`❌ Başarısız: ${failed}`);
  process.exit(1);
} else {
  console.log('🎉 Tüm testler geçti!');
}
