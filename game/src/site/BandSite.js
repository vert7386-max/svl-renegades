import {
  BAND_META,
  MEMBERS,
  TRACKS,
  TWIN_WORLDS,
  SUPPORTING_CAST,
  INITIAL_BBS_POSTS,
  CLASSIFIED_137_FILES,
} from './bandData.js';

const STORAGE_BBS_KEY = 'svl_bbs_posts_v1';
const STORAGE_UNLOCK_KEY = 'svl_137_unlocked_v1';

function escapeHtml(str) {
  return String(str)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function formatAudioTime(sec) {
  if (!Number.isFinite(sec) || sec < 0) return '00:00';
  const m = String(Math.floor(sec / 60)).padStart(2, '0');
  const s = String(Math.floor(sec % 60)).padStart(2, '0');
  return `${m}:${s}`;
}

export class BandSite {
  constructor({ audio, onLaunchGame }) {
    this.audio = audio;
    this.onLaunchGame = onLaunchGame;
    this.root = document.getElementById('band-site');
    this.theme = 'all'; // all | skyler | luna | velvet
    this.uvMode = false;
    this.activeMemberId = 'skyler';
    this.memberViewMode = 'main'; // main | 3view | extra
    this.activeTrackId = TRACKS[0].id;
    this.worldMode = 'reality'; // reality | evernight
    this.bbsFilter = '全部';
    this.unlocked137 = false;
    this.customPosts = [];
    try {
      this.unlocked137 = localStorage.getItem(STORAGE_UNLOCK_KEY) === '1';
      const saved = localStorage.getItem(STORAGE_BBS_KEY);
      if (saved) this.customPosts = JSON.parse(saved);
    } catch {
      this.customPosts = [];
    }
    this.siteToastTimer = 0;
  }

  init() {
    if (!this.root) return;
    this.renderShell();
    this.bindGlobalEvents();
    this.applyTheme('all');
    this.renderMemberDetail();
    this.renderTrackSection();
    this.renderWorldSection();
    this.renderBbsPosts();
    this.renderArchiveState();
    this.syncAudioUI();
  }

  showToast(msg) {
    const el = document.getElementById('site-toast');
    if (!el) return;
    el.textContent = msg;
    el.classList.add('show');
    clearTimeout(this.siteToastTimer);
    this.siteToastTimer = setTimeout(() => el.classList.remove('show'), 2600);
  }

  renderShell() {
    const navHtml = `
      <header class="svl-header">
        <div class="svl-header-inner">
          <a href="#top" class="svl-brand" title="SVL 秩序外叛逃">
            <svg class="butterfly-svg" viewBox="0 0 64 44" aria-hidden="true">
              <defs>
                <linearGradient id="g-wing-l" x1="0" y1="0" x2="1" y2="1">
                  <stop offset="0%" stop-color="#00e6a8"/>
                  <stop offset="100%" stop-color="#ed70a7"/>
                </linearGradient>
                <linearGradient id="g-wing-r" x1="1" y1="0" x2="0" y2="1">
                  <stop offset="0%" stop-color="#3b82f6"/>
                  <stop offset="100%" stop-color="#a855f7"/>
                </linearGradient>
              </defs>
              <path d="M30 22 C18 4, 4 6, 6 19 C7 27, 17 29, 27 25 C17 31, 12 39, 20 41 C26 42, 29 33, 30 27" fill="none" stroke="url(#g-wing-l)" stroke-width="2.4" stroke-linejoin="round"/>
              <path d="M34 22 C46 4, 60 6, 58 19 C57 27, 47 29, 37 25 C47 31, 52 39, 44 41 C38 42, 35 33, 34 27" fill="none" stroke="url(#g-wing-r)" stroke-width="2.4" stroke-linejoin="round"/>
              <circle cx="32" cy="18" r="3.2" fill="#f8fafc"/>
              <path d="M32 10 L32 36 M27 24 L37 24" stroke="#f8fafc" stroke-width="1.8" stroke-linecap="round"/>
            </svg>
            <div class="brand-text">
              <strong>S.V.L <span class="brand-cn">秩序外叛逃</span></strong>
              <small>OUT OF ORDER RENEGADES</small>
            </div>
          </a>

          <nav class="svl-nav">
            <a href="#members">成员档案</a>
            <a href="#music">代表曲目</a>
            <a href="#worlds">双生世界</a>
            <a href="#bbs">学区BBS · 137SVL</a>
            <a href="#game-hub">3D 动作游戏</a>
          </nav>

          <div class="svl-controls">
            <div class="theme-pills" role="group" aria-label="三色应援共振切换">
              <button class="theme-pill active" data-theme="all" title="SVL 三色合奏主题">ALL</button>
              <button class="theme-pill" data-theme="skyler" title="斯凯勒 故障绿 #009999">S</button>
              <button class="theme-pill" data-theme="velvet" title="薇洛蒂 星轨蓝 #1A73E8">V</button>
              <button class="theme-pill" data-theme="luna" title="露娜 荆棘粉 #ED70A7">L</button>
            </div>
            <button id="btn-uv-toggle" class="uv-btn" title="开启紫外线笔：照射隐藏裂隙密语">
              🔦 UV 验光
            </button>
            <button id="btn-share-site" class="ghost-btn" title="复制官网公开分享链接">
              🔗 分享给朋友
            </button>
            <button id="btn-header-play" class="cta-play-btn">
              ⚔️ 立即游玩 3D 游戏
            </button>
          </div>
        </div>
      </header>
    `;

    const heroHtml = `
      <section id="top" class="svl-hero">
        <div class="hero-grid">
          <div class="hero-copy">
            <div class="hero-badge">DEBUT PROJECT // CODE 137SVL</div>
            <div class="uv-secret hero-uv">[UV 已破译：舞台应援灯 = 永夜防御结界供能矩阵]</div>
            <h1 class="hero-title">
              <span class="t-glitch">OUT OF ORDER</span>
              <span class="t-sub">
                <span class="c-green">S</span>.<span class="c-blue">V</span>.<span class="c-pink">L</span>
                秩序外叛逃
              </span>
            </h1>
            <blockquote class="hero-manifesto">${BAND_META.manifesto}</blockquote>
            <p class="hero-essence">${BAND_META.essence}</p>

            <div class="hero-actions">
              <button id="btn-hero-play-s1" class="cta-hero-primary">
                ⚔️ 游玩 3D 动作游戏（第一层：暴雨天台）
              </button>
              <button id="btn-hero-play-s2" class="cta-hero-secondary">
                ⛪ 直入第二层：倒悬齿轮圣所
              </button>
              <button id="btn-hero-listen" class="cta-hero-audio">
                ♪ 试听《绷带与蝴蝶》LIVE BGM
              </button>
            </div>

            <div class="hero-stats-strip">
              <div><b>3</b><span>跨次元少女</span></div>
              <div><b>137:1</b><span>双生世界流速</span></div>
              <div><b>2 层</b><span>完整 3D 舞台关卡</span></div>
              <div><b>6 位</b><span>关联核心人物</span></div>
            </div>
          </div>

          <div class="hero-visual">
            <div class="lineup-frame" id="hero-lineup-trigger" title="点击放大查看高清三视图合影">
              <div class="lineup-top-bar">
                <span>SVL // FULL TRIO LINEUP</span>
                <span>SKYLER · VELVET · LUNA</span>
              </div>
              <img src="/gallery/svl_trio_lineup.webp" alt="SVL Trio Lineup" />
              <div class="lineup-tags">
                <span class="tag-s">NO.01 SKYLER</span>
                <span class="tag-v">NO.03 VELVET</span>
                <span class="tag-l">NO.02 LUNA</span>
              </div>
            </div>
            <div class="uv-secret lineup-uv">
              UV 显影：故障蝴蝶三重共振已校准 · 点击右上「立即游玩 3D 游戏」直接操控三人小队实机战斗
            </div>
          </div>
        </div>
      </section>
    `;

    const membersHtml = `
      <section id="members" class="svl-section">
        <div class="section-head">
          <div class="sec-kicker">CORE TRIO // 核心铁三角全维度档案</div>
          <h2>SKYLER · LUNA · VELVET</h2>
          <p>切换成员查看定稿视觉大片、官方三视图设定卡、签名武装道具与实战作战方式</p>
        </div>

        <div class="member-tabs" id="member-tabs">
          ${MEMBERS.map((m) => `
            <button class="member-tab ${m.id === this.activeMemberId ? 'active' : ''}" data-member="${m.id}">
              <img src="${m.portrait}" alt="${m.nameCn}" />
              <div>
                <span class="m-no">${m.no}</span>
                <strong>${m.nameCn}</strong>
                <small>${m.codename}</small>
              </div>
            </button>
          `).join('')}
        </div>

        <div id="member-detail" class="member-detail"></div>
      </section>
    `;

    const musicHtml = `
      <section id="music" class="svl-section">
        <div class="section-head">
          <div class="sec-kicker">DISCOGRAPHY // 声波共鸣终端</div>
          <h2>代表曲目 & 舞台原词</h2>
          <p>真实接入《SVL 秩序外叛逃》实机演出摇滚音源 · 开启 UV 验光可读取隐藏频谱密语</p>
        </div>

        <div id="music-theater" class="music-theater"></div>
      </section>
    `;

    const worldsHtml = `
      <section id="worlds" class="svl-section">
        <div class="section-head">
          <div class="sec-kicker">TWIN WORLDS & ALLIES // 180° 镜像世界观</div>
          <h2>现实学区 ↔ 永夜镇 · 关键人物名录</h2>
          <p>白天在圣托马斯学区排练与喝番茄汁，穿过苏格兰高地的齿轮裂隙便是倒悬百三十七座塔尖的永夜镇</p>
        </div>

        <div class="world-switch-wrap">
          <button id="btn-world-flip" class="world-flip-btn">
            🔄 180° 裂隙翻转：切换「现实学区 / 永夜镇」视角
          </button>
        </div>
        <div id="world-panel" class="world-panel"></div>

        <div class="cast-grid">
          ${SUPPORTING_CAST.map((c) => `
            <article class="cast-card">
              <div class="cast-head">
                <span class="cast-code">${escapeHtml(c.code)}</span>
                <div>
                  <h3>${escapeHtml(c.name)}</h3>
                  <small>${escapeHtml(c.role)}</small>
                </div>
              </div>
              <p class="cast-look"><b>特征：</b>${escapeHtml(c.look)}</p>
              <p class="cast-bond"><b>羁绊：</b>${escapeHtml(c.bond)}</p>
            </article>
          `).join('')}
        </div>
      </section>
    `;

    const bbsHtml = `
      <section id="bbs" class="svl-section">
        <div class="section-head">
          <div class="sec-kicker">ST. THOMAS CAMPUS BBS × CIPHER 137SVL</div>
          <h2>圣托马斯学区匿名论坛 & 永夜暗号终端</h2>
          <p>在校园八卦贴里寻找真相，或在下方输入星轨便利店 WiFi 暗号解锁黑石忏悔室绝密档案</p>
        </div>

        <div class="community-grid">
          <div class="bbs-board">
            <div class="bbs-toolbar">
              <div class="bbs-filters" id="bbs-filters">
                <button class="bbs-filter-btn active" data-tag="全部">全部情报</button>
                <button class="bbs-filter-btn" data-tag="天台目击">天台目击</button>
                <button class="bbs-filter-btn" data-tag="八卦闲聊">八卦闲聊</button>
                <button class="bbs-filter-btn" data-tag="番茄神教">番茄神教</button>
              </div>
            </div>
            <div id="bbs-list" class="bbs-list"></div>
            <form id="bbs-form" class="bbs-form">
              <input id="bbs-author" type="text" maxlength="24" placeholder="匿名代号（例如：Auckland_Guitarist）" />
              <input id="bbs-title" type="text" maxlength="60" placeholder="标题：你在学区或天台目击了什么？" required />
              <textarea id="bbs-body" rows="2" maxlength="240" placeholder="写下你的校园情报或给 SVL 应援留言..." required></textarea>
              <button type="submit" class="cta-hero-primary">发送匿名帖到 BBS</button>
            </form>
          </div>

          <aside class="cipher-terminal">
            <div class="term-top">
              <span class="term-dot red"></span>
              <span class="term-dot amber"></span>
              <span class="term-dot green"></span>
              <strong>STAR-TRACK CONVENIENCE // 137 TERMINAL</strong>
            </div>
            <div id="cipher-body" class="cipher-body"></div>
          </aside>
        </div>
      </section>
    `;

    const gameHubHtml = `
      <section id="game-hub" class="svl-section game-hub-section">
        <div class="game-hub-card">
          <div class="gh-left">
            <div class="sec-kicker">WEBGL 3D ACTION ROGUELIKE // 内置可玩完整游戏站</div>
            <h2>直接在网页开启 3D 立体演出战斗</h2>
            <p class="gh-desc">
              无须下载客户端！支持 <b>1/2/3 三人切人连携轰炸</b>、<b>SPACE 极限闪避子弹时间</b>、<b>DMC 风格 C → SSS 狂潮评分</b>、<b>Q 三人同台合奏大招</b> 与自定义 <code>.glb / Mixamo .fbx</code> 换装！
            </p>
            <div class="gh-stages">
              <div class="gh-stage-box">
                <span class="s-tag s1">LAYER 01</span>
                <strong>暴雨霓虹天台 · 永夜齿轮裂隙</strong>
                <p>抗击五波夜影袭扰与暴雨裂隙相位翻转，迎战最终 BOSS「夜影虹吸领主」。</p>
                <button class="cta-play-btn" data-launch-stage="1">启动第一层 →</button>
              </div>
              <div class="gh-stage-box">
                <span class="s-tag s2">LAYER 02</span>
                <strong>倒悬齿轮城 · 黑石圣所</strong>
                <p>夺取地面「✦ 星轨共鸣区」加速充能，迎战二阶段全屏圣裁 BOSS「黑石钟楼仲裁者」。</p>
                <button class="cta-play-btn s2-btn" data-launch-stage="2">突入第二层 →</button>
              </div>
            </div>
          </div>

          <div class="gh-right">
            <div class="keys-guide">
              <h4>极速操作清单 · KEYBOARD / MOUSE</h4>
              <ul>
                <li><kbd>W A S D</kbd> <span>自由移动 / 视角相对走位</span></li>
                <li><kbd>鼠标左/右键拖拽</kbd> <span>360° 丝滑旋转视角</span></li>
                <li><kbd>滚轮</kbd> <span>拉近/拉远赏鉴 3D 角色细节</span></li>
                <li><kbd>SPACE</kbd> <span>冲刺 · 擦弹触发「极限闪避」子弹时间</span></li>
                <li><kbd>1 / 2 / 3</kbd> <span>无缝切换露娜 / 斯凯勒 / 薇洛蒂并释放连携技</span></li>
                <li><kbd>E</kbd> <span>成员专属主动技（震荡 / 定格 / 贴纸瞬移落雷）</span></li>
                <li><kbd>Q</kbd> <span>全员同台释放《绷带与蝴蝶》终极合奏！</span></li>
              </ul>
            </div>
          </div>
        </div>
      </section>
    `;

    const footerHtml = `
      <footer class="svl-footer">
        <div class="footer-inner">
          <div>
            <strong>S.V.L // 秩序外叛逃 OUT OF ORDER RENEGADES</strong>
            <p>跨次元少女乐队企划官方站点 × Three.js WebGL 双关卡 3D 动作游戏</p>
          </div>
          <div class="footer-links">
            <button class="ghost-btn" data-launch-stage="1">⚔️ 游玩 3D 游戏</button>
            <button id="btn-footer-copy" class="ghost-btn">🔗 复制网站链接</button>
          </div>
        </div>
      </footer>

      <!-- Sticky Mini Music Bar -->
      <div class="mini-player" id="mini-player">
        <img src="/gallery/velvet_nocturne.jpg" alt="SVL BGM Cover" class="mini-cover" id="mini-cover" />
        <div class="mini-meta">
          <strong>《绷带与蝴蝶》 SVL LIVE</strong>
          <small id="mini-time">00:00 / --:--</small>
        </div>
        <button id="mini-play-btn" class="mini-play-btn" title="播放 / 暂停官网 BGM">▶</button>
        <input id="mini-seek" type="range" min="0" max="100" value="0" class="mini-seek" aria-label="音频进度条" />
      </div>

      <!-- High-Res Lightbox -->
      <div id="site-lightbox" class="site-lightbox hidden">
        <button id="lightbox-close" class="lightbox-close">✕ 关闭</button>
        <img id="lightbox-img" src="" alt="" />
        <div id="lightbox-caption" class="lightbox-caption"></div>
      </div>

      <!-- Cursor UV Spotlight Layer + Site Toast -->
      <div id="uv-cursor-glow" class="uv-cursor-glow"></div>
      <div id="site-toast" class="site-toast"></div>
    `;

    this.root.innerHTML = `${navHtml}<main class="svl-main">${heroHtml}${membersHtml}${musicHtml}${worldsHtml}${bbsHtml}${gameHubHtml}</main>${footerHtml}`;
  }

  bindGlobalEvents() {
    // Theme resonance pills
    this.root.querySelectorAll('.theme-pill').forEach((btn) => {
      btn.addEventListener('click', () => {
        this.applyTheme(btn.dataset.theme);
        const label = btn.dataset.theme === 'all' ? 'SVL 三色合奏'
          : btn.dataset.theme === 'skyler' ? '斯凯勒 · 故障绿共鸣'
          : btn.dataset.theme === 'velvet' ? '薇洛蒂 · 星轨蓝共鸣' : '露娜 · 荆棘粉共鸣';
        this.showToast(`🎨 主题已切换至：${label}`);
      });
    });

    // UV flashlight toggle + pointer follow
    const uvBtn = document.getElementById('btn-uv-toggle');
    uvBtn?.addEventListener('click', () => {
      this.uvMode = !this.uvMode;
      document.body.classList.toggle('uv-active', this.uvMode);
      uvBtn.classList.toggle('active', this.uvMode);
      uvBtn.textContent = this.uvMode ? '🔦 UV 验光: 开' : '🔦 UV 验光';
      this.showToast(this.uvMode ? '🔦 已打开 365nm 紫外线灯！整站隐藏密语已显影' : '🔦 已关闭紫外线验光模式');
    });

    const uvGlow = document.getElementById('uv-cursor-glow');
    window.addEventListener('pointermove', (e) => {
      if (!this.uvMode || !uvGlow) return;
      uvGlow.style.left = `${e.clientX}px`;
      uvGlow.style.top = `${e.clientY}px`;
    });

    // Launch 3D game buttons
    const launchS1 = () => this.onLaunchGame({ stage: 1, startImmediately: true, heroId: 'luna' });
    const launchS2 = () => this.onLaunchGame({ stage: 2, startImmediately: true, heroId: 'luna' });
    document.getElementById('btn-header-play')?.addEventListener('click', () => this.onLaunchGame({ stage: 1, startImmediately: false, heroId: 'luna' }));
    document.getElementById('btn-hero-play-s1')?.addEventListener('click', launchS1);
    document.getElementById('btn-hero-play-s2')?.addEventListener('click', launchS2);
    this.root.querySelectorAll('[data-launch-stage]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const st = Number(btn.dataset.launchStage) === 2 ? 2 : 1;
        this.onLaunchGame({ stage: st, startImmediately: true, heroId: 'luna' });
      });
    });

    // Copy share URL
    const copyLink = async () => {
      const url = window.location.href.split('#')[0];
      try {
        await navigator.clipboard.writeText(url);
        this.showToast(`✅ 链接已复制，可直接微信/QQ发给朋友：${url}`);
      } catch {
        this.showToast(`🔗 请直接复制浏览器地址栏分享给朋友：${url}`);
      }
    };
    document.getElementById('btn-share-site')?.addEventListener('click', copyLink);
    document.getElementById('btn-footer-copy')?.addEventListener('click', copyLink);

    // Lineup click -> Lightbox
    document.getElementById('hero-lineup-trigger')?.addEventListener('click', () => {
      this.openLightbox('/gallery/svl_trio_lineup.webp', 'S.V.L 全员立绘合集 · 斯凯勒 / 薇洛蒂 / 露娜（统一比例定稿）');
    });

    // Member tabs
    this.root.querySelectorAll('.member-tab').forEach((btn) => {
      btn.addEventListener('click', () => {
        this.activeMemberId = btn.dataset.member;
        this.memberViewMode = 'main';
        this.root.querySelectorAll('.member-tab').forEach((b) => b.classList.toggle('active', b === btn));
        this.renderMemberDetail();
      });
    });

    // World flip button
    document.getElementById('btn-world-flip')?.addEventListener('click', () => {
      this.worldMode = this.worldMode === 'reality' ? 'evernight' : 'reality';
      this.renderWorldSection();
    });

    // BBS filters & form
    this.root.querySelectorAll('.bbs-filter-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        this.bbsFilter = btn.dataset.tag;
        this.root.querySelectorAll('.bbs-filter-btn').forEach((b) => b.classList.toggle('active', b === btn));
        this.renderBbsPosts();
      });
    });

    document.getElementById('bbs-form')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const authorInp = document.getElementById('bbs-author');
      const titleInp = document.getElementById('bbs-title');
      const bodyInp = document.getElementById('bbs-body');
      const title = titleInp.value.trim();
      const body = bodyInp.value.trim();
      if (!title || !body) return;
      const newPost = {
        id: `bbs-u-${Date.now()}`,
        tag: this.bbsFilter === '全部' ? '天台目击' : this.bbsFilter,
        author: authorInp.value.trim() || 'St_Thomas_Guest',
        time: '刚刚',
        title,
        body,
        uvHint: 'UV 批注 [SVL]：收到你的电波共鸣了，今晚演出见！',
        replies: 1,
      };
      this.customPosts = [newPost, ...this.customPosts].slice(0, 12);
      try { localStorage.setItem(STORAGE_BBS_KEY, JSON.stringify(this.customPosts)); } catch {}
      titleInp.value = '';
      bodyInp.value = '';
      this.renderBbsPosts();
      this.showToast('📡 校园匿名帖已发布至圣托马斯 BBS！');
    });

    // Audio bindings
    const el = this.audio.getBgmElement();
    const toggleAudio = () => {
      const nextOn = el.paused;
      this.audio.toggleBgm(nextOn);
      this.syncAudioUI();
    };
    document.getElementById('btn-hero-listen')?.addEventListener('click', () => {
      toggleAudio();
      document.getElementById('music')?.scrollIntoView({ behavior: 'smooth' });
    });
    document.getElementById('mini-play-btn')?.addEventListener('click', toggleAudio);

    const seek = document.getElementById('mini-seek');
    seek?.addEventListener('input', () => {
      if (Number.isFinite(el.duration) && el.duration > 0) {
        el.currentTime = (Number(seek.value) / 100) * el.duration;
      }
    });

    el.addEventListener('timeupdate', () => this.syncAudioProgress());
    el.addEventListener('play', () => this.syncAudioUI());
    el.addEventListener('pause', () => this.syncAudioUI());
    el.addEventListener('loadedmetadata', () => this.syncAudioProgress());

    // Lightbox close
    const lb = document.getElementById('site-lightbox');
    document.getElementById('lightbox-close')?.addEventListener('click', () => lb.classList.add('hidden'));
    lb?.addEventListener('click', (e) => {
      if (e.target === lb) lb.classList.add('hidden');
    });
    window.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && lb && !lb.classList.contains('hidden')) {
        lb.classList.add('hidden');
      }
    });
  }

  applyTheme(themeId) {
    this.theme = themeId;
    document.body.dataset.svlTheme = themeId;
    this.root.querySelectorAll('.theme-pill').forEach((b) => {
      b.classList.toggle('active', b.dataset.theme === themeId);
    });
  }

  openLightbox(src, caption) {
    const lb = document.getElementById('site-lightbox');
    const img = document.getElementById('lightbox-img');
    const cap = document.getElementById('lightbox-caption');
    if (!lb || !img) return;
    img.src = src;
    cap.textContent = caption || '';
    lb.classList.remove('hidden');
  }

  renderMemberDetail() {
    const wrap = document.getElementById('member-detail');
    if (!wrap) return;
    const m = MEMBERS.find((x) => x.id === this.activeMemberId) || MEMBERS[0];
    const currentImg = this.memberViewMode === '3view'
      ? m.artwork3View
      : (this.memberViewMode === 'extra' && m.artworkExtra) ? m.artworkExtra : m.artworkMain;
    const currentCap = this.memberViewMode === '3view'
      ? `${m.no} ${m.nameCn} · 官方三视图设定卡`
      : (this.memberViewMode === 'extra' && m.artworkExtra) ? `${m.no} ${m.nameCn} · ${m.artworkExtraLabel}` : `${m.no} ${m.nameCn} · ${m.artworkMainLabel}`;

    wrap.innerHTML = `
      <div class="md-grid" style="--member-accent:${m.neonHex}; --member-sub:${m.subColorHex}">
        <div class="md-art-col">
          <div class="md-view-tabs">
            <button class="md-view-btn ${this.memberViewMode === 'main' ? 'active' : ''}" data-view="main">视觉大片</button>
            <button class="md-view-btn ${this.memberViewMode === '3view' ? 'active' : ''}" data-view="3view">三视图设定</button>
            ${m.artworkExtra ? `<button class="md-view-btn ${this.memberViewMode === 'extra' ? 'active' : ''}" data-view="extra">${escapeHtml(m.artworkExtraLabel)}</button>` : ''}
          </div>
          <div class="md-art-frame" id="md-art-zoom" title="点击查看大图">
            <img src="${currentImg}" alt="${escapeHtml(currentCap)}" />
            <span class="zoom-hint">🔍 点击放大鉴赏</span>
          </div>
          <div class="md-art-caption">${escapeHtml(currentCap)}</div>
        </div>

        <div class="md-info-col">
          <div class="md-header">
            <span class="md-no">${m.no} // ${m.codename}</span>
            <h3>${m.nameCn} <small>${m.nameEn}</small></h3>
            <div class="md-tags">
              <span>${m.role}</span>
              <span>MBTI: ${m.mbti}</span>
              <span>应援色: ${m.colorName}</span>
            </div>
          </div>

          <div class="md-block">
            <h4>人物视觉定稿 & 故障蝴蝶共振</h4>
            <p>${m.appearance}</p>
            <p class="wing-note">🦋 共振形态：<b>${m.wingNote}</b></p>
          </div>

          <div class="md-block">
            <h4>标志道具与灵魂武装</h4>
            <ul class="prop-list">
              ${m.props.map((p) => `<li>${escapeHtml(p)}</li>`).join('')}
            </ul>
          </div>

          <div class="md-block">
            <h4>成员经典语录</h4>
            <div class="quotes-list">
              ${m.quotes.map((q) => `<blockquote>${escapeHtml(q)}</blockquote>`).join('')}
            </div>
          </div>

          <div class="md-block combat-callout">
            <h4>⚔️ 3D 动作游戏实战特性</h4>
            <p>${m.combatSummary}</p>
            <div class="md-actions">
              <button id="btn-play-as-member" class="cta-play-btn">以 ${m.nameCn} 出战第一层 →</button>
            </div>
          </div>

          <div class="uv-secret md-uv">${m.uvSecret}</div>
        </div>
      </div>
    `;

    wrap.querySelectorAll('.md-view-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        this.memberViewMode = btn.dataset.view;
        this.renderMemberDetail();
      });
    });
    document.getElementById('md-art-zoom')?.addEventListener('click', () => {
      this.openLightbox(currentImg, currentCap);
    });
    document.getElementById('btn-play-as-member')?.addEventListener('click', () => {
      this.onLaunchGame({ stage: 1, startImmediately: true, heroId: m.id });
    });
  }

  renderTrackSection() {
    const wrap = document.getElementById('music-theater');
    if (!wrap) return;
    const t = TRACKS.find((x) => x.id === this.activeTrackId) || TRACKS[0];
    const el = this.audio.getBgmElement();
    const isPlaying = !el.paused;

    wrap.innerHTML = `
      <div class="music-grid">
        <div class="track-list-col">
          ${TRACKS.map((tr) => `
            <button class="track-item ${tr.id === t.id ? 'active' : ''}" data-track="${tr.id}">
              <img src="${tr.cover}" alt="${escapeHtml(tr.title)}" />
              <div>
                <span class="tr-code">${tr.code}</span>
                <strong>${escapeHtml(tr.title)}</strong>
                <small>${escapeHtml(tr.vocals)}</small>
              </div>
              <span class="tr-badge">${tr.durationTag}</span>
            </button>
          `).join('')}

          <div class="vinyl-deck">
            <div class="vinyl-disc ${isPlaying ? 'spinning' : ''}" id="vinyl-disc">
              <img src="${t.cover}" alt="Vinyl Cover" />
              <div class="vinyl-hole"></div>
            </div>
            <div class="vinyl-ctrl">
              <strong>官方实体黑胶音源 // LIVE MIX</strong>
              <div class="eq-bars ${isPlaying ? 'active' : ''}" id="music-eq-bars">
                <span></span><span></span><span></span><span></span><span></span><span></span><span></span><span></span>
              </div>
              <button id="btn-track-play" class="cta-hero-primary">
                ${isPlaying ? '⏸ 暂停乐队音源' : '▶ 播放《绷带与蝴蝶》BGM'}
              </button>
            </div>
          </div>
        </div>

        <div class="lyrics-stage">
          <div class="ls-head">
            <span class="tr-code">${t.code}</span>
            <h3>${escapeHtml(t.title)}</h3>
            <p>${escapeHtml(t.subtitle)}</p>
          </div>
          <div class="ls-body">
            ${t.lyrics.map((sec) => `
              <div class="lyric-block">
                <div class="lyric-sec-label">${sec.section}</div>
                ${sec.lines.map((ln) => `
                  <div class="lyric-line">
                    <span class="singer-tag s-${ln.color}">${ln.singer}</span>
                    <span class="lyric-text">${escapeHtml(ln.text)}</span>
                  </div>
                `).join('')}
              </div>
            `).join('')}
          </div>
          <div class="uv-secret ls-uv">${t.uvNote}</div>
        </div>
      </div>
    `;

    wrap.querySelectorAll('.track-item').forEach((btn) => {
      btn.addEventListener('click', () => {
        this.activeTrackId = btn.dataset.track;
        this.renderTrackSection();
      });
    });

    document.getElementById('btn-track-play')?.addEventListener('click', () => {
      const nextOn = el.paused;
      this.audio.toggleBgm(nextOn);
      this.syncAudioUI();
    });
  }

  renderWorldSection() {
    const panel = document.getElementById('world-panel');
    if (!panel) return;
    const w = TWIN_WORLDS[this.worldMode];
    panel.classList.toggle('evernight-mode', this.worldMode === 'evernight');
    panel.innerHTML = `
      <div class="world-banner">
        <div>
          <span class="w-badge">${w.badge}</span>
          <h3>${w.title}</h3>
        </div>
        <span class="w-ratio">${w.ratio}</span>
      </div>
      <p class="world-desc">${w.desc}</p>
      <div class="world-spots">
        ${w.spots.map((s) => `
          <div class="spot-card">
            <h4>${s.name}</h4>
            <p>${s.detail}</p>
          </div>
        `).join('')}
      </div>
    `;
  }

  renderBbsPosts() {
    const list = document.getElementById('bbs-list');
    if (!list) return;
    const all = [...this.customPosts, ...INITIAL_BBS_POSTS];
    const filtered = this.bbsFilter === '全部'
      ? all
      : all.filter((p) => p.tag === this.bbsFilter);

    list.innerHTML = filtered.map((p) => `
      <article class="bbs-post">
        <div class="bp-top">
          <span class="bp-tag">${escapeHtml(p.tag)}</span>
          <strong>${escapeHtml(p.author)}</strong>
          <small>${escapeHtml(p.time)}</small>
          <span class="bp-replies">💬 ${p.replies}</span>
        </div>
        <h4>${escapeHtml(p.title)}</h4>
        <p>${escapeHtml(p.body)}</p>
        <div class="uv-secret bp-uv">${escapeHtml(p.uvHint)}</div>
      </article>
    `).join('');
  }

  renderArchiveState() {
    const body = document.getElementById('cipher-body');
    if (!body) return;
    if (!this.unlocked137) {
      body.innerHTML = `
        <div class="cipher-locked">
          <div class="lock-icon">🔐 ENCRYPTED // ACCESS DENIED</div>
          <h4>星轨便利店秘密暗号验证</h4>
          <p>提示：埃迪·陈在收银台抄录的三位数字 + 三人代号（也是黑石倒悬塔的数量与薇洛蒂血族代数：<code>137SVL</code>）。</p>
          <form id="cipher-form" class="cipher-form">
            <input id="cipher-input" type="text" placeholder="输入暗号（例：137SVL）" autocomplete="off" />
            <button type="submit" class="cta-play-btn">解密档案</button>
          </form>
        </div>
      `;
      document.getElementById('cipher-form')?.addEventListener('submit', (e) => {
        e.preventDefault();
        const val = document.getElementById('cipher-input')?.value.trim().toUpperCase();
        if (val === '137SVL') {
          this.unlocked137 = true;
          try { localStorage.setItem(STORAGE_UNLOCK_KEY, '1'); } catch {}
          this.renderArchiveState();
          this.showToast('🔓 暗号 137SVL 校验通过！已解锁永夜镇机密档案与忏悔室录音！');
        } else {
          this.showToast('❌ 暗号错误：试试提示里的「137SVL」');
        }
      });
    } else {
      body.innerHTML = `
        <div class="cipher-unlocked">
          <div class="unlock-head">
            <span>🔓 VERIFIED // CODE 137SVL</span>
            <button id="btn-relock-137" class="ghost-btn">重新锁定</button>
          </div>
          ${CLASSIFIED_137_FILES.map((f) => `
            <div class="classified-item">
              <span class="c-stamp">${f.stamp}</span>
              <h5>${f.title}</h5>
              <p>${f.body}</p>
            </div>
          `).join('')}
          <div class="classified-actions">
            <button id="btn-secret-s2" class="cta-hero-primary">⚡ 通过秘密通道直达第二层 · 黑石圣所</button>
          </div>
        </div>
      `;
      document.getElementById('btn-relock-137')?.addEventListener('click', () => {
        this.unlocked137 = false;
        try { localStorage.removeItem(STORAGE_UNLOCK_KEY); } catch {}
        this.renderArchiveState();
      });
      document.getElementById('btn-secret-s2')?.addEventListener('click', () => {
        this.onLaunchGame({ stage: 2, startImmediately: true, heroId: 'velvet' });
      });
    }
  }

  syncAudioUI() {
    const el = this.audio.getBgmElement();
    const playing = !el.paused;
    const miniBtn = document.getElementById('mini-play-btn');
    const trackBtn = document.getElementById('btn-track-play');
    const disc = document.getElementById('vinyl-disc');
    const eq = document.getElementById('music-eq-bars');

    if (miniBtn) miniBtn.textContent = playing ? '⏸' : '▶';
    if (trackBtn) trackBtn.textContent = playing ? '⏸ 暂停乐队音源' : '▶ 播放《绷带与蝴蝶》BGM';
    if (disc) disc.classList.toggle('spinning', playing);
    if (eq) eq.classList.toggle('active', playing);
    this.syncAudioProgress();
  }

  syncAudioProgress() {
    const el = this.audio.getBgmElement();
    const timeEl = document.getElementById('mini-time');
    const seek = document.getElementById('mini-seek');
    if (timeEl) {
      const dur = Number.isFinite(el.duration) ? formatAudioTime(el.duration) : '--:--';
      timeEl.textContent = `${formatAudioTime(el.currentTime)} / ${dur}`;
    }
    if (seek && Number.isFinite(el.duration) && el.duration > 0) {
      seek.value = String((el.currentTime / el.duration) * 100);
    }
  }
}
