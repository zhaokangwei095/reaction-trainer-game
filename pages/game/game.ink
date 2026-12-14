<script def>
{
  "navigationBarTitleText": "Reaction Trainer"
}
</script>

<script setup>
import wx from 'wx';

const W = 480;
const H = 352;

const GREEN = '#40ff5e';
const GREEN_DIM = 'rgba(64,255,94,0.72)';
const GREEN_MID = 'rgba(64,255,94,0.48)';
const GREEN_LOW = 'rgba(64,255,94,0.24)';

function clamp(v, a, b) { return v < a ? a : (v > b ? b : v); }
function rand(a, b) { return a + Math.random() * (b - a); }
function pad(n, len) { let s = '' + n; while (s.length < len) s = '0' + s; return s; }
function rgba(a) { return 'rgba(64,255,94,' + a + ')'; }

export default {
  data: {
    phase: 'idle',
    showHud: false,
    countdown: 3,
    score: 0,
    streak: 0,
    level: 1,
    lives: 3,
    scoreText: '00000',
    livesDots: '●●●',
    bestText: '0',
    avgText: '--',
    verdict: '',
    reactText: '',
    finalScore: '00000',
    finalStreak: 0,
    finalAvg: '--'
  },

  onLoad() {
    this._ctx = null;
    this._phase = 'idle';
    this._running = false;
    this._rafId = 0;
    this._lastTs = 0;
    this._paused = false;
    this._countdownTimer = 0;
    this._initStars();
    this._resetState();
  },

  onReady() {
    this._ctx = wx.createCanvasContext('gameCanvas');
    this.render(0);
  },

  onShow() {
    if (this._phase === 'playing' && this._paused) { this._paused = false; this.startLoop(); }
  },

  onHide() { this._paused = true; this.stopLoop(); },

  onUnload() {
    this.stopLoop();
    if (this._countdownTimer) { clearTimeout(this._countdownTimer); this._countdownTimer = 0; }
  },

  onKeyDown(event) {
    const code = event && event.code;
    if (code === 'Enter') {
      if (this._phase === 'idle' || this._phase === 'over') { this.startGame(); }
      return;
    }
    if (this._phase === 'playing') {
      if (code === 'ArrowUp') { this.handleDir('up'); }
      else if (code === 'ArrowDown') { this.handleDir('down'); }
    }
  },

  onKeyUp(event) {
    const code = event && event.code;
    if ((code === 'Enter' || code === 'ArrowUp' || code === 'ArrowDown') && event && typeof event.preventDefault === 'function') {
      event.preventDefault();
    }
  },

  _initStars() {
    this._stars = [];
    for (let i = 0; i < 44; i++) {
      this._stars.push({ x: Math.random() * W, y: Math.random() * H, z: Math.random(), sp: rand(14, 58) });
    }
  },

  _resetState() {
    this._t = 0;
    this._score = 0;
    this._streak = 0;
    this._bestStreak = this._bestStreak || 0;
    this._level = 1;
    this._lives = 3;
    this._hits = 0;
    this._rtSum = 0;
    this._rtCount = 0;
    this._best = this._best || 0;
    this._roundState = 'wait';
    this._waitTimer = 1.0;
    this._cueStartT = 0;
    this._cueTimeout = 1.6;
    this._cueDir = 'up';
    this._resultTimer = 0;
    this._particles = [];
    this._rings = [];
    this._flash = 0;
  },

  startGame() {
    this._resetState();
    this._phase = 'countdown';
    this.setData({
      phase: 'countdown',
      showHud: true,
      countdown: 3,
      score: 0,
      streak: 0,
      level: 1,
      lives: this._lives,
      scoreText: '00000',
      livesDots: this.buildDots(this._lives),
      bestText: '' + this._bestStreak,
      avgText: '--',
      verdict: '',
      reactText: ''
    });
    this.render(0);
    this.runCountdown(3);
  },

  runCountdown(n) {
    this.setData({ countdown: n });
    if (n <= 0) { this.beginPlay(); return; }
    this._countdownTimer = setTimeout(() => this.runCountdown(n - 1), 550);
  },

  beginPlay() {
    this._phase = 'playing';
    this._t = 0;
    this._lastTs = 0;
    this._roundState = 'wait';
    this._waitTimer = rand(0.7, 1.1);
    this.setData({ phase: 'playing' });
    this.startLoop();
  },

  endGame() {
    this.stopLoop();
    this._phase = 'over';
    if (this._score > this._best) { this._best = this._score; }
    this.render(0);
    this.setData({
      phase: 'over',
      showHud: false,
      verdict: '',
      reactText: '',
      finalScore: pad(this._score, 5),
      finalStreak: this._bestStreak,
      finalAvg: this._rtCount > 0 ? (Math.round(this._rtSum / this._rtCount) + 'ms') : '--'
    });
  },

  startLoop() {
    if (this._running) { return; }
    this._running = true;
    this._lastTs = 0;
    const loop = (ts) => {
      if (!this._running) { return; }
      if (!this._lastTs) { this._lastTs = ts; }
      let dt = (ts - this._lastTs) / 1000;
      this._lastTs = ts;
      if (!(dt > 0)) { dt = 0; }
      if (dt > 0.05) { dt = 0.05; }
      this.update(dt);
      this.render(ts);
      if (this._running) { this._rafId = requestAnimationFrame(loop); }
    };
    this._rafId = requestAnimationFrame(loop);
  },

  stopLoop() {
    this._running = false;
    if (this._rafId) { cancelAnimationFrame(this._rafId); this._rafId = 0; }
  },

  update(dt) {
    this._t += dt;
    for (let i = 0; i < this._stars.length; i++) {
      const s = this._stars[i];
      s.x -= s.sp * dt * (0.4 + s.z);
      if (s.x < 0) { s.x += W; s.y = Math.random() * H; }
    }
    if (this._roundState === 'wait') {
      this._waitTimer -= dt;
      if (this._waitTimer <= 0) { this.startCue(); }
    } else if (this._roundState === 'cue') {
      if (this._t - this._cueStartT > this._cueTimeout) { this.resolveTimeout(); }
    } else if (this._roundState === 'result') {
      this._resultTimer -= dt;
      if (this._resultTimer <= 0) { this.beginWait(); }
    }
    if (this._flash > 0) { this._flash = Math.max(0, this._flash - dt * 4); }
    this.updateEffects(dt);
  },

  beginWait() {
    this._roundState = 'wait';
    const lv = this._level;
    const wmin = Math.max(0.3, 0.6 - lv * 0.025);
    const wmax = Math.max(0.65, 1.35 - lv * 0.06);
    this._waitTimer = rand(wmin, wmax);
    this.setData({ verdict: '', reactText: '' });
  },

  startCue() {
    this._roundState = 'cue';
    this._cueDir = Math.random() < 0.5 ? 'up' : 'down';
    this._cueStartT = this._t;
    this._cueTimeout = Math.max(0.7, 1.6 - this._level * 0.1);
  },

  handleDir(dir) {
    if (this._roundState === 'wait') { this.falseStart(); return; }
    if (this._roundState === 'cue') {
      if (dir === this._cueDir) { this.resolveHit(); }
      else { this.resolveWrong(); }
    }
  },

  resolveHit() {
    const rt = Math.max(1, Math.round((this._t - this._cueStartT) * 1000));
    this._hits += 1;
    let grade, base;
    if (rt < 220) { grade = 'PERFECT'; base = 120; }
    else if (rt < 320) { grade = 'FAST'; base = 90; }
    else if (rt < 450) { grade = 'GOOD'; base = 60; }
    else { grade = 'SLOW'; base = 30; }
    this._score += base + Math.min(this._streak, 20) * 3;
    this._streak += 1;
    if (this._streak > this._bestStreak) { this._bestStreak = this._streak; }
    this._rtSum += rt;
    this._rtCount += 1;
    const lv = 1 + Math.floor(this._hits / 8);
    if (lv !== this._level) { this._level = lv; }
    this.explode(W / 2, H / 2, 24);
    this._flash = 0.5;
    if (grade === 'PERFECT') { this.speak('好'); }
    this.syncHud();
    this.toResult(grade, rt + 'ms');
  },

  resolveWrong() {
    this._streak = 0;
    this._lives -= 1;
    this.speak('错');
    this.syncHud();
    this.toResult('方向错了', '');
    if (this._lives <= 0) { this.endGame(); return; }
  },

  resolveTimeout() {
    this._streak = 0;
    this._lives -= 1;
    this.speak('错');
    this.syncHud();
    this.toResult('超时', '');
    if (this._lives <= 0) { this.endGame(); }
  },

  falseStart() {
    this._streak = 0;
    this._score = Math.max(0, this._score - 30);
    this.syncHud();
    this.toResult('抢跑', '-30');
  },

  toResult(verdict, reactText) {
    this._roundState = 'result';
    this._resultTimer = 0.5;
    this.setData({ verdict: verdict, reactText: reactText });
  },

  syncHud() {
    const avg = this._rtCount > 0 ? (Math.round(this._rtSum / this._rtCount) + 'ms') : '--';
    this.setData({
      score: this._score,
      streak: this._streak,
      level: this._level,
      lives: Math.max(0, this._lives),
      scoreText: pad(this._score, 5),
      livesDots: this.buildDots(Math.max(0, this._lives)),
      bestText: '' + this._bestStreak,
      avgText: avg
    });
  },

  buildDots(v) {
    let s = '';
    for (let i = 0; i < 3; i++) { s += i < v ? '●' : '○'; }
    return s;
  },

  explode(x, y, r) {
    const n = 10 + Math.floor(r / 3);
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = rand(50, 220);
      this._particles.push({ x: x, y: y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, life: rand(0.25, 0.6), max: 0.6, size: rand(1.5, 3.5) });
    }
    this._rings.push({ x: x, y: y, r: r * 0.4, vr: 260, life: 0.45, max: 0.45 });
  },

  updateEffects(dt) {
    const ps = [];
    for (let i = 0; i < this._particles.length; i++) {
      const p = this._particles[i];
      p.life -= dt;
      if (p.life <= 0) { continue; }
      p.x += p.vx * dt; p.y += p.vy * dt;
      p.vx *= (1 - 1.6 * dt); p.vy *= (1 - 1.6 * dt);
      ps.push(p);
    }
    this._particles = ps;
    const rs = [];
    for (let i = 0; i < this._rings.length; i++) {
      const r = this._rings[i];
      r.life -= dt;
      if (r.life <= 0) { continue; }
      r.r += r.vr * dt;
      rs.push(r);
    }
    this._rings = rs;
  },

  speak(text) {
    try {
      if (typeof speechSynthesis !== 'undefined' && typeof SpeechSynthesisUtterance !== 'undefined') {
        const u = new SpeechSynthesisUtterance(text);
        try { u.voice = 'female-tianmei'; } catch (e) {}
        speechSynthesis.speak(u, 'immediate');
      }
    } catch (e) {}
  },

  render(ts) {
    const ctx = this._ctx;
    if (!ctx) { return; }
    ctx.clearRect(0, 0, W, H);
    this.drawStars(ctx);
    if (this._phase === 'playing' || this._phase === 'countdown') {
      if (this._roundState === 'cue' && this._phase === 'playing') {
        this.drawCue(ctx, this._cueDir, this._t);
      } else {
        this.drawRing(ctx, this._t);
      }
    }
    this.drawEffects(ctx);
    if (this._flash > 0) {
      ctx.strokeStyle = rgba((this._flash * 0.5).toFixed(2));
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.arc(W / 2, H / 2, 90, 0, Math.PI * 2);
      ctx.stroke();
    }
    ctx.flush();
  },

  drawStars(ctx) {
    for (let i = 0; i < this._stars.length; i++) {
      const s = this._stars[i];
      const a = 0.16 + s.z * 0.55;
      ctx.fillStyle = rgba(a.toFixed(2));
      const sz = 0.8 + s.z * 1.8;
      ctx.fillRect(s.x, s.y, sz, sz);
    }
  },

  drawRing(ctx, t) {
    const cy = H / 2;
    const cx = W / 2;
    const pulse = 0.5 + 0.5 * Math.sin(t * 4);
    ctx.strokeStyle = rgba((0.18 + 0.22 * pulse).toFixed(2));
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(cx, cy, 30 + pulse * 10, 0, Math.PI * 2);
    ctx.stroke();
    ctx.fillStyle = GREEN_MID;
    ctx.beginPath();
    ctx.arc(cx, cy, 4, 0, Math.PI * 2);
    ctx.fill();
  },

  drawCue(ctx, dir, t) {
    const s = 52;
    const sign = dir === 'up' ? 1 : -1;
    const pulse = 0.92 + 0.08 * Math.sin(t * 16);
    ctx.save();
    ctx.translate(W / 2, H / 2);
    ctx.scale(pulse, sign * pulse);
    ctx.shadowColor = GREEN;
    ctx.shadowBlur = 28;
    ctx.fillStyle = GREEN;
    ctx.beginPath();
    ctx.moveTo(0, -s);
    ctx.lineTo(-s * 0.72, -s * 0.12);
    ctx.lineTo(-s * 0.26, -s * 0.12);
    ctx.lineTo(-s * 0.26, s);
    ctx.lineTo(s * 0.26, s);
    ctx.lineTo(s * 0.26, -s * 0.12);
    ctx.lineTo(s * 0.72, -s * 0.12);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  },

  drawEffects(ctx) {
    for (let i = 0; i < this._particles.length; i++) {
      const p = this._particles[i];
      const a = clamp(p.life / p.max, 0, 1);
      ctx.fillStyle = rgba(a.toFixed(2));
      ctx.fillRect(p.x, p.y, p.size, p.size);
    }
    for (let i = 0; i < this._rings.length; i++) {
      const r = this._rings[i];
      const a = clamp(r.life / r.max, 0, 1);
      ctx.strokeStyle = rgba((a * 0.8).toFixed(2));
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.arc(r.x, r.y, r.r, 0, Math.PI * 2);
      ctx.stroke();
    }
  }
};
</script>

<page>
  <view class="stage">
    <canvas id="gameCanvas" width="480" height="352" class="game-canvas"></canvas>

    <view class="hud" ink:if="{{showHud}}">
      <view class="hud-top">
        <text class="hud-score">SCORE {{scoreText}}</text>
        <text class="hud-level">LV {{level}}</text>
      </view>
      <view class="cue-text" ink:if="{{verdict}}">
        <text class="verdict">{{verdict}}</text>
        <text class="react" ink:if="{{reactText}}">{{reactText}}</text>
      </view>
      <view class="hud-bottom">
        <text class="hud-label">LIVES</text>
        <text class="hud-dots">{{livesDots}}</text>
        <text class="hud-label hud-gap">BEST</text>
        <text class="hud-dots">{{bestText}}</text>
        <text class="hud-avg">AVG {{avgText}}</text>
      </view>
    </view>

    <view class="overlay" ink:if="{{phase === 'idle'}}">
      <text class="ov-title">REACTION TRAINER</text>
      <text class="ov-sub">反应训练 · 反应速度测试</text>
      <text class="rule">看到屏幕中央出现 ▲ 或 ▼ 箭头，尽快按对应方向键</text>
      <text class="rule">向前滑动 = 上（▲），向后滑动 = 下（▼）</text>
      <text class="rule">按错 / 超时扣命，抢跑断连击；共 3 条命</text>
      <text class="prompt">按 ENTER 开始</text>
    </view>

    <view class="overlay" ink:if="{{phase === 'countdown'}}">
      <text class="ov-sub">准备</text>
      <text class="countdown-num">{{countdown}}</text>
    </view>

    <view class="overlay" ink:if="{{phase === 'over'}}">
      <text class="ov-title">GAME OVER</text>
      <text class="result-score">{{finalScore}}</text>
      <text class="result-line">最高连击 {{finalStreak}}</text>
      <text class="result-line">平均反应 {{finalAvg}}</text>
      <text class="prompt">按 ENTER 再来</text>
    </view>
  </view>
</page>

<style>
.stage {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  background-color: #000000;
  overflow: hidden;
}
.game-canvas {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
}
.hud {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
}
.hud-top {
  position: absolute;
  top: 10px;
  left: 16px;
  right: 16px;
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.hud-score {
  font-family: monospace;
  font-size: 14px;
  font-weight: 500;
  color: #40ff5e;
}
.hud-level {
  font-family: monospace;
  font-size: 12px;
  color: rgba(64,255,94,0.72);
}
.cue-text {
  position: absolute;
  top: 236px;
  left: 0;
  width: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
}
.verdict {
  font-family: monospace;
  font-size: 16px;
  font-weight: 500;
  color: #40ff5e;
}
.react {
  font-family: monospace;
  font-size: 12px;
  color: rgba(64,255,94,0.72);
  margin-top: 2px;
}
.hud-bottom {
  position: absolute;
  bottom: 10px;
  left: 16px;
  right: 16px;
  display: flex;
  align-items: center;
}
.hud-label {
  font-family: sans-serif;
  font-size: 10px;
  font-weight: 500;
  color: rgba(64,255,94,0.48);
  margin-right: 6px;
}
.hud-gap {
  margin-left: 16px;
}
.hud-dots {
  font-family: sans-serif;
  font-size: 13px;
  color: #40ff5e;
}
.hud-avg {
  margin-left: auto;
  font-family: monospace;
  font-size: 11px;
  color: rgba(64,255,94,0.72);
}
.overlay {
  position: absolute;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 0 24px;
  box-sizing: border-box;
}
.ov-title {
  font-family: sans-serif;
  font-size: 25px;
  font-weight: 500;
  color: #40ff5e;
  text-align: center;
}
.ov-sub {
  font-family: sans-serif;
  font-size: 12px;
  color: rgba(64,255,94,0.48);
  margin-top: 8px;
  text-align: center;
}
.rule {
  font-family: sans-serif;
  font-size: 13px;
  line-height: 1.5;
  color: rgba(64,255,94,0.72);
  margin-top: 10px;
  text-align: center;
}
.prompt {
  font-family: sans-serif;
  font-size: 12px;
  font-weight: 500;
  color: #40ff5e;
  margin-top: 22px;
  text-align: center;
}
.countdown-num {
  font-family: monospace;
  font-size: 64px;
  font-weight: 500;
  color: #40ff5e;
  margin-top: 8px;
}
.result-score {
  font-family: monospace;
  font-size: 46px;
  font-weight: 500;
  color: #40ff5e;
  margin-top: 6px;
}
.result-line {
  font-family: monospace;
  font-size: 12px;
  color: rgba(64,255,94,0.72);
  margin-top: 8px;
  text-align: center;
}
</style>
