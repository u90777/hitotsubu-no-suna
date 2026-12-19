/* ==========================================================================
   ひとつぶのすな ～こまどりのいかり～ — Official Site Interactions
   ========================================================================== */

(function () {
  "use strict";

  /* ------------------------------------------------------------------------
     1. Navigation: Scroll state, Mobile Drawer & Active Section Highlight
     ------------------------------------------------------------------------ */
  const siteNav = document.getElementById("site-nav");
  const navToggle = document.getElementById("nav-toggle");
  const navMenu = document.getElementById("nav-menu");
  const navLinks = document.querySelectorAll(".nav-links a");

  window.addEventListener(
    "scroll",
    () => {
      if (window.scrollY > 40) {
        siteNav.classList.add("is-scrolled");
      } else {
        siteNav.classList.remove("is-scrolled");
      }
    },
    { passive: true }
  );

  if (navToggle && navMenu) {
    navToggle.addEventListener("click", () => {
      const open = navMenu.classList.toggle("is-open");
      navToggle.setAttribute("aria-expanded", String(open));
      navToggle.setAttribute("aria-label", open ? "メニューを閉じる" : "メニューを開く");
    });

    navMenu.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => {
        navMenu.classList.remove("is-open");
        navToggle.setAttribute("aria-expanded", "false");
      });
    });
  }

  // Reveal on scroll + active nav link
  const revealEls = document.querySelectorAll(".reveal");
  if ("IntersectionObserver" in window) {
    const revealObs = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible");
            revealObs.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.08, rootMargin: "0px 0px -40px 0px" }
    );
    revealEls.forEach((el) => revealObs.observe(el));

    const sectionObs = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            const id = entry.target.getAttribute("id");
            navLinks.forEach((a) => {
              a.classList.toggle("is-active", a.getAttribute("data-nav") === id);
            });
          }
        });
      },
      { rootMargin: "-40% 0px -50% 0px" }
    );
    document.querySelectorAll("main section[id]").forEach((s) => sectionObs.observe(s));
  } else {
    revealEls.forEach((el) => el.classList.add("is-visible"));
  }

  /* ------------------------------------------------------------------------
     2. Subtle Falling Sand Particles in Hero (respects reduced motion)
     ------------------------------------------------------------------------ */
  const sandCanvas = document.getElementById("sand-canvas");
  const prefersReduced =
    window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  if (sandCanvas && !prefersReduced) {
    const ctx = sandCanvas.getContext("2d");
    let width = 0;
    let height = 0;
    const grains = [];
    const GRAIN_COUNT = 46;

    function resizeCanvas() {
      width = sandCanvas.width = sandCanvas.offsetWidth;
      height = sandCanvas.height = sandCanvas.offsetHeight;
    }

    function initGrains() {
      grains.length = 0;
      for (let i = 0; i < GRAIN_COUNT; i++) {
        grains.push({
          x: Math.random() * width,
          y: Math.random() * height,
          r: Math.random() * 1.45 + 0.45,
          vy: Math.random() * 0.35 + 0.14,
          vx: (Math.random() - 0.5) * 0.18,
          alpha: Math.random() * 0.42 + 0.12,
          phase: Math.random() * Math.PI * 2,
        });
      }
    }

    let rafId = null;
    function drawSand() {
      ctx.clearRect(0, 0, width, height);
      for (let i = 0; i < grains.length; i++) {
        const g = grains[i];
        g.y += g.vy;
        g.x += g.vx + Math.sin(g.phase) * 0.08;
        g.phase += 0.012;

        if (g.y > height + 4) {
          g.y = -4;
          g.x = Math.random() * width;
        }
        if (g.x < -4) g.x = width + 4;
        if (g.x > width + 4) g.x = -4;

        ctx.beginPath();
        ctx.arc(g.x, g.y, g.r, 0, Math.PI * 2);
        ctx.fillStyle = "rgba(218, 190, 130, " + g.alpha.toFixed(2) + ")";
        ctx.fill();
      }
      rafId = window.requestAnimationFrame(drawSand);
    }

    resizeCanvas();
    initGrains();
    drawSand();

    window.addEventListener("resize", () => {
      resizeCanvas();
      initGrains();
    });

    document.addEventListener("visibilitychange", () => {
      if (document.hidden && rafId) {
        cancelAnimationFrame(rafId);
        rafId = null;
      } else if (!document.hidden && !rafId) {
        drawSand();
      }
    });
  }

  /* ------------------------------------------------------------------------
     3. Interactive Characters Dossier
     ------------------------------------------------------------------------ */
  const CHARACTERS = {
    beni: {
      img: "assets/chars/face_beni.png",
      join: "加入：序章（最初から）",
      en: "BENI — ROBIN REDBREAST",
      name: "ベニ",
      quote: "「ガラスの蓋の向こう側へ。怒りの色をした空を、この目で確かめに行く。」",
      desc: "はこにわに閉じ込められていた赤い胸のコマドリ。素早い動きと「天のうた」を操る主人公。傷つくほど、また仲間が傷つけられるほどに胸の「いかりゲージ」が高まり、強大な一撃を解き放つ。",
      species: "コマドリ（主人公）",
      element: "天（Heaven）",
      role: "攻撃と天のうた ／ いかりゲージ所持",
    },
    rou: {
      img: "assets/chars/face_rou.png",
      join: "加入：第1章・糸の作業所",
      en: "PROLE — THE LABORER",
      name: "プロレ",
      quote: "「回し続けろ、糸車を。……だが、誰のために回しているんだ？」",
      desc: "糸の作業所で黙々と働き続けていた打たれ強い力役。高い体力と守りで群れを支え、低く響く「ブルース」のうたで戦場を揺さぶる。ベニと同じく「いかりゲージ」を秘めている。",
      species: "労働者",
      element: "鉄・労働（Blues）",
      role: "前衛・耐久とブルースのうた ／ いかりゲージ所持",
    },
    koorogi: {
      img: "assets/chars/face_koorogi.png",
      join: "加入：第2章・震える鳩舎",
      en: "NAMEKUJI — THE CRICKET",
      name: "なめくじ",
      quote: "「疑うことは、まだ世界を諦めていない証拠かもしれないね。」",
      desc: "奇妙な名を持つコオロギ。揺れる鳩舎と地底の闇の中でベニたちと出会い、群れに加わる。「疑いへの答え」となる鋭い観察眼と、敵の理を乱す「羽音」のうたを得意とする。",
      species: "コオロギ",
      element: "音・羽音（Stridulation）",
      role: "補助・状態変化と羽音のうた",
    },
    kami: {
      img: "assets/chars/face_kami.png",
      join: "加入：第3章・天国の門",
      en: "GOD — THE STRAY DEITY",
      name: "神",
      quote: "「祈る声が聞こえたから降りてきたのに、誰も私を見分けられない。」",
      desc: "天国の門のほとりで迷子になっていた、ふたつの姿を持つ不思議な存在。攻撃の代わりに「讃美歌」だけで戦い、回復と天の加護によって傷ついた仲間たちを優しく包み込む。",
      species: "神（迷子）",
      element: "天・讃美歌（Hymn）",
      role: "回復・支援特化 ／ ふたつの姿を持つ",
    },
  };

  const charTabs = document.querySelectorAll(".char-tab");
  const charImg = document.getElementById("char-img");
  const charJoin = document.getElementById("char-join");
  const charEn = document.getElementById("char-en");
  const charName = document.getElementById("char-name");
  const charQuote = document.getElementById("char-quote");
  const charDesc = document.getElementById("char-desc");
  const charSpecies = document.getElementById("char-species");
  const charElement = document.getElementById("char-element");
  const charRole = document.getElementById("char-role");

  charTabs.forEach((tab) => {
    tab.addEventListener("click", () => {
      const key = tab.getAttribute("data-char");
      const data = CHARACTERS[key];
      if (!data) return;

      charTabs.forEach((t) => {
        const active = t === tab;
        t.classList.toggle("is-active", active);
        t.setAttribute("aria-selected", String(active));
      });

      charImg.src = data.img;
      charImg.alt = data.name + "の肖像";
      charJoin.textContent = data.join;
      charEn.textContent = data.en;
      charName.textContent = data.name;
      charQuote.textContent = data.quote;
      charDesc.textContent = data.desc;
      charSpecies.textContent = data.species;
      charElement.textContent = data.element;
      charRole.textContent = data.role;
    });
  });

  /* ------------------------------------------------------------------------
     4. Interactive World / Chapter Viewer
     ------------------------------------------------------------------------ */
  const WORLDS = {
    ch1: {
      img: "assets/world/bg_battle_ch1.png",
      chapter: "CHAPTER I — 全 4 マップ",
      name: "野の草原・糸の作業所・風車の丘・ガラスの温室",
      desc: "はこにわの外に広がる最初の地。止まらぬ糸車と監督官の鞭が響く作業所、回り続ける巨大な風車の丘、そして枯れない植物が閉じ込められたガラスの温室が点在する。",
    },
    ch2: {
      img: "assets/world/bg_battle_ch2.png",
      chapter: "CHAPTER II — 全 4 マップ",
      name: "震える鳩舎・地獄の底・闘鶏場・さびた鐘楼",
      desc: "無数の鳩がひしめく二層構造の鳩舎と、その地下に広がる暗い闘鶏場・地獄の底。鳴らぬ鐘が佇むさびた鐘楼の奥には、古き王冠を戴く皇帝が待ち受ける。",
    },
    ch3: {
      img: "assets/world/bg_battle_ch3.png",
      chapter: "CHAPTER III — 全 4 マップ",
      name: "天国の門・回廊・玉座・まばたきの天文台",
      desc: "パンくずを求める巡礼者たちが列をなす天国の門。星を逆さに覗く天文台と長い回廊の果てで、すべての信仰を量る「疑う者」が立ちはだかる。",
    },
    ch4: {
      img: "assets/world/bg_battle_ch4.png",
      chapter: "FINAL CHAPTER — 全 4 マップ",
      name: "天の岸辺・果ての灯台・沈んだ聖歌隊の島・鳥籠のふち",
      desc: "世界の端を洗う静かな岸辺と、闇を照らす灯台、水底の聖歌隊。鳥籠のふちで七種の異形を退けた先、右奥の玉座に偽りの創造主ヤルダバオトが座す。",
    },
    ch5: {
      img: "assets/world/bg_battle_ch5.png",
      chapter: "POST-GAME — やりこみ外伝",
      name: "砂の底（クリア後解放エリア）",
      desc: "ヤルダバオト撃破後も物語は終わらない。砂時計の底に沈んだ記憶の残骸を巡り、記憶を量る天秤や「名もなき製作者の影」へと挑む高難度エリア。",
    },
    kouhaku: {
      img: "assets/world/bg_battle_kouhaku.png",
      chapter: "SPECIAL STAGE — 特別会場",
      name: "紅白歌合戦会場",
      desc: "白組・ウィトゲンシュタイン一人、紅組ゼロ人、司会者・ヘーゲル。奇妙な祝祭空間で『共産主義という幽霊』と遭遇しながら、言語と弁証法の歌合戦を目撃する特別マップ。",
    },
  };

  const worldThumbs = document.querySelectorAll(".world-thumb");
  const worldImg = document.getElementById("world-img");
  const worldChapter = document.getElementById("world-chapter");
  const worldName = document.getElementById("world-name");
  const worldDesc = document.getElementById("world-desc");

  worldThumbs.forEach((btn) => {
    btn.addEventListener("click", () => {
      const key = btn.getAttribute("data-world");
      const w = WORLDS[key];
      if (!w) return;

      worldThumbs.forEach((b) => {
        const active = b === btn;
        b.classList.toggle("is-active", active);
        b.setAttribute("aria-selected", String(active));
      });

      worldImg.src = w.img;
      worldImg.alt = w.name;
      worldChapter.textContent = w.chapter;
      worldName.textContent = w.name;
      worldDesc.textContent = w.desc;
    });
  });

  /* ------------------------------------------------------------------------
     5. Interactive System Tabs
     ------------------------------------------------------------------------ */
  const SYSTEMS = {
    battle: {
      kicker: "COMBAT MECHANICS",
      title: "「かんじょう」で糸を紡ぎ、「うたう」で解き放つ",
      desc: "本作のターン制コマンドバトルには MP がありません。代わりに「かんじょう」で喜びや哀しみの糸を場に紡ぎ、溜まった感情を「うたう」ことで強力な旋律を発動します。ベニとプロレはダメージに応じて「いかりゲージ」が上昇し、窮地ほど鋭い反撃が可能になります。",
      points: [
        "<strong>バランスの良い自動戦闘（ON/OFF）：</strong>うたう・かんじょう・回復を状況に応じて使い分けるオートバトルを搭載。",
        "<strong>戦闘 BGM モード切替：</strong>「ことわり」設定から、通常戦もフィールド BGM のまま浸る設定やボスのみ切替が可能。",
        "<strong>敵限定レアドロップ：</strong>全 68 体の被造物の半数以上に固有ドロップを実装。図鑑と装備の両面で収集を楽しめます。",
      ],
      stats: [
        { num: "Lv 60", label: "レベル上限" },
        { num: "68", label: "登場する被造物" },
        { num: "14", label: "固有ボス（全再戦可）" },
        { num: "46", label: "専用楽曲数" },
      ],
    },
    explore: {
      kicker: "EXPLORATION & ARCHIVES",
      title: "32冊の蔵書、40種のふしぎ図鑑、108連の詩句",
      desc: "序章を除くすべての章が広大な 4 マップ構成（全 21 マップ）。章を進めても過去のマップへ自由に帰還でき、道端に落ちた奇妙なオブジェや看板、哲学的な蔵書をじっくり収集できます。",
      points: [
        "<strong>90% 達成で残り座標を案内：</strong>各やりこみ要素が 9 割に到達すると、未回収の残りがどのマップ・座標にあるかを表示。",
        "<strong>サイドクエスト一覧：</strong>メニューのクエスト欄から進行状況と達成条件をいつでも確認できます。",
        "<strong>野菜の大きさで効果が変化：</strong>拾える野菜は大・中・小のサイズによって回復量や効果が変動します。",
      ],
      stats: [
        { num: "21", label: "収録マップ数" },
        { num: "32", label: "読める蔵書" },
        { num: "40", label: "ふしぎ図鑑" },
        { num: "108", label: "収集詩句" },
      ],
    },
    endgame: {
      kicker: "POST-GAME & BOSS REMATCH",
      title: "全14体のボス再戦と、クリア後の深淵",
      desc: "本編クリア後に強制終了することなく、そのまま『砂の底』や各地の任意ボス、全ボス再戦へと挑めます。さらに「はこにわ」に浮かぶ謎の『メタいふうせん』へ特定の 4 桁コードを入力すると、隠された概念装備やデバッグ機能が解放されます。",
      points: [
        "<strong>とりのす試練・全ボス再戦：</strong>本編ボス・任意ボス・外伝ボスを含む全 14 体＋ボスラッシュに何度でも挑戦可能。",
        "<strong>ボス部屋の特別装飾：</strong>各ボスの主題に合わせた固有の空間演出が、対峙の緊張感を高めます。",
        "<strong>メタいふうせんの秘密：</strong>最深部の影を倒した先に示される数字が、最後の概念装備への鍵となります。",
      ],
      stats: [
        { num: "15", label: "とりのす試練数" },
        { num: "7", label: "鳥籠のふち専用敵" },
        { num: "4桁", label: "秘密のパスコード" },
        { num: "∞", label: "クリア後周回探索" },
      ],
    },
    mobile: {
      kicker: "ANDROID & AUTO-UPDATE",
      title: "タッチ操作の快適さと、ワンタップ自動データ更新",
      desc: "Android スマートフォンでも快適に遊べるよう、画面のどこでも動かせる「ぷにこん」操作と「矢印ボタン」操作の両方を搭載。さらに GitHub と連動した OTA 自動更新機能を備えています。",
      points: [
        "<strong>タイトル画面「データこうしん」：</strong>シナリオ・画像・楽曲・プログラム修正まで、APK を入れ直さず最新化可能。",
        "<strong>自作 MP3 BGM 差し替え対応：</strong>好きな MP3 ファイルを配置するだけで、ゲーム内楽曲を自由に差し替えられます。",
        "<strong>誤入力防止と快適 UI：</strong>マップ移動直後のスティック暴走防止や、戻るボタン・ページめくりもスマホ向けに最適化。",
      ],
      stats: [
        { num: "APK", label: "Android 直接導入" },
        { num: "OTA", label: "自動データ更新" },
        { num: "MP3", label: "楽曲差し替え対応" },
        { num: "FREE", label: "完全無料配布" },
      ],
    },
  };

  const sysTabs = document.querySelectorAll(".sys-tab");
  const sysKicker = document.getElementById("sys-kicker");
  const sysTitle = document.getElementById("sys-title");
  const sysDesc = document.getElementById("sys-desc");
  const sysPoints = document.getElementById("sys-points");
  const sysStats = document.getElementById("sys-stats");

  sysTabs.forEach((tab) => {
    tab.addEventListener("click", () => {
      const key = tab.getAttribute("data-sys");
      const s = SYSTEMS[key];
      if (!s) return;

      sysTabs.forEach((t) => {
        const active = t === tab;
        t.classList.toggle("is-active", active);
        t.setAttribute("aria-selected", String(active));
      });

      sysKicker.textContent = s.kicker;
      sysTitle.textContent = s.title;
      sysDesc.textContent = s.desc;
      sysPoints.innerHTML = s.points.map((p) => "<li>" + p + "</li>").join("");
      sysStats.innerHTML = s.stats
        .map(
          (st) =>
            '<div class="stat-metric"><span class="metric-num">' +
            st.num +
            '</span><span class="metric-label">' +
            st.label +
            "</span></div>"
        )
        .join("");
    });
  });

  /* ------------------------------------------------------------------------
     6. Modals: Boss Art Lightbox & Lore Excerpt Modal
     ------------------------------------------------------------------------ */
  const artModal = document.getElementById("art-modal");
  const modalArtImg = document.getElementById("modal-art-img");
  const modalArtSub = document.getElementById("modal-art-sub");
  const modalArtTitle = document.getElementById("modal-art-title");
  const modalArtCaption = document.getElementById("modal-art-caption");

  const loreModal = document.getElementById("lore-modal");
  const openLoreBtn = document.getElementById("open-lore-modal");

  function openModal(modal) {
    if (!modal) return;
    modal.hidden = false;
    document.body.style.overflow = "hidden";
  }

  function closeAllModals() {
    [artModal, loreModal].forEach((m) => {
      if (m) m.hidden = true;
    });
    document.body.style.overflow = "";
  }

  document.querySelectorAll(".art-card").forEach((card) => {
    card.addEventListener("click", () => {
      if (card.classList.contains("is-spoiler")) {
        card.classList.remove("is-spoiler");
        const veil = card.querySelector(".spoiler-veil");
        if (veil) veil.remove();
        return;
      }
      modalArtImg.src = card.getAttribute("data-art") || "";
      modalArtImg.alt = card.getAttribute("data-title") || "";
      modalArtSub.textContent = card.getAttribute("data-sub") || "";
      modalArtTitle.textContent = card.getAttribute("data-title") || "";
      modalArtCaption.textContent = card.getAttribute("data-caption") || "";
      openModal(artModal);
    });
  });

  if (openLoreBtn) {
    openLoreBtn.addEventListener("click", () => openModal(loreModal));
  }

  document.querySelectorAll("[data-close-modal]").forEach((el) => {
    el.addEventListener("click", closeAllModals);
  });

  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") closeAllModals();
  });

  /* ------------------------------------------------------------------------
     7. HTML5 Soundtrack Preview Player (Synced with Hero Quick Toggle)
     ------------------------------------------------------------------------ */
  const TRACKS = [
    {
      id: "bgm_title",
      title: "ひとつぶのすな（タイトル）",
      note: "Title Theme — 無垢と不吉の序曲",
      mp3: "assets/audio/bgm_title.mp3",
      ogg: "assets/audio/bgm_title.ogg",
    },
    {
      id: "bgm_hakoniwa",
      title: "ガラスの蓋のはこにわ",
      note: "Field — 静謐な序章の箱庭",
      mp3: "assets/audio/bgm_hakoniwa.mp3",
      ogg: "assets/audio/bgm_hakoniwa.ogg",
    },
    {
      id: "bgm_battle",
      title: "赤い胸のいかり",
      note: "Battle — 弦楽と鼓動の通常戦闘",
      mp3: "assets/audio/bgm_battle.mp3",
      ogg: "assets/audio/bgm_battle.ogg",
    },
    {
      id: "bgm_boss_koutei",
      title: "月桂冠の皇帝",
      note: "Boss — 地底の玉座に響く壮大な狂気",
      mp3: "assets/audio/bgm_boss_koutei.mp3",
      ogg: "assets/audio/bgm_boss_koutei.ogg",
    },
    {
      id: "bgm_yaldabaoth",
      title: "偽りの創造主・ヤルダバオト",
      note: "Final Boss — 鳥籠のふちの決戦",
      mp3: "assets/audio/bgm_yaldabaoth.mp3",
      ogg: "assets/audio/bgm_yaldabaoth.ogg",
    },
    {
      id: "bgm_kouhaku_wittgenstein",
      title: "圧縮されたウィトゲンシュタイン",
      note: "Special — 紅白歌合戦会場テーマ",
      mp3: "assets/audio/bgm_kouhaku_wittgenstein.mp3",
      ogg: "assets/audio/bgm_kouhaku_wittgenstein.ogg",
    },
  ];

  const audio = document.getElementById("bgm-audio");
  const playBtn = document.getElementById("btn-play-pause");
  const prevBtn = document.getElementById("btn-prev-track");
  const nextBtn = document.getElementById("btn-next-track");
  const seekBar = document.getElementById("seek-bar");
  const volBar = document.getElementById("volume-bar");
  const timeCurrent = document.getElementById("time-current");
  const timeDuration = document.getElementById("time-duration");
  const playerStatus = document.getElementById("player-status");
  const playerTrackTitle = document.getElementById("player-track-title");
  const playerTrackNote = document.getElementById("player-track-note");
  const playerError = document.getElementById("player-error");
  const trackBtns = document.querySelectorAll(".track-btn");
  const heroBgmToggle = document.getElementById("hero-bgm-toggle");
  const heroBgmLabel = document.getElementById("hero-bgm-label");

  let currentIndex = 0;
  let isSeeking = false;
  let _loadSeq = 0;

  if (audio) {
    audio.volume = 0.7;

    function fmtTime(sec) {
      if (!isFinite(sec) || sec < 0) return "0:00";
      const m = Math.floor(sec / 60);
      const s = Math.floor(sec % 60);
      return m + ":" + (s < 10 ? "0" + s : s);
    }

    function updateUIState(playing) {
      playBtn.textContent = playing ? "❚❚" : "▶";
      playerStatus.textContent = playing ? "NOW PLAYING" : "PAUSED";
      if (heroBgmToggle && heroBgmLabel) {
        heroBgmToggle.classList.toggle("is-playing", playing);
        heroBgmToggle.setAttribute("aria-pressed", String(playing));
        heroBgmLabel.textContent = playing
          ? "BGM 再生中：" + TRACKS[currentIndex].title.slice(0, 10)
          : "BGM 試聴：OFF";
      }
      trackBtns.forEach((btn, idx) => {
        const active = idx === currentIndex;
        btn.classList.toggle("is-active", active);
        const badge = btn.querySelector(".track-badge");
        if (badge) {
          badge.textContent = active && playing ? "PLAYING" : "PLAY";
        }
      });
    }

    async function resolveTrackUrl(t) {
      if (t._resolved) return t._resolved;
      try {
        const res = await fetch(t.mp3, { method: "HEAD" });
        if (res.ok) {
          t._resolved = t.mp3;
          return t.mp3;
        }
      } catch (_e) {
        // Fallback to ogg
      }
      t._resolved = t.ogg;
      return t.ogg;
    }

    function loadTrack(index, autoplay) {
      currentIndex = (index + TRACKS.length) % TRACKS.length;
      const t = TRACKS[currentIndex];
      const seq = ++_loadSeq;
      playerTrackTitle.textContent = t.title;
      playerTrackNote.textContent = t.note;
      playerError.hidden = true;
      seekBar.value = 0;
      timeCurrent.textContent = "0:00";
      timeDuration.textContent = "0:00";

      resolveTrackUrl(t).then((url) => {
        if (seq !== _loadSeq) return;
        audio.src = url;
        if (autoplay) {
          audio
            .play()
            .then(() => updateUIState(true))
            .catch(() => {
              playerError.textContent =
                "お使いのブラウザでは音声の自動再生がブロックされたか、形式に対応していません。";
              playerError.hidden = false;
              updateUIState(false);
            });
        } else {
          updateUIState(false);
          playerStatus.textContent = "READY TO PLAY";
        }
      });
    }

    function togglePlay() {
      if (!audio.src) {
        loadTrack(currentIndex, true);
        return;
      }
      if (audio.paused) {
        audio
          .play()
          .then(() => updateUIState(true))
          .catch(() => {
            playerError.textContent =
              "お使いのブラウザでは OGG 形式の再生に対応していないか、再生がブロックされました。";
            playerError.hidden = false;
          });
      } else {
        audio.pause();
        updateUIState(false);
      }
    }

    playBtn.addEventListener("click", togglePlay);
    prevBtn.addEventListener("click", () => loadTrack(currentIndex - 1, true));
    nextBtn.addEventListener("click", () => loadTrack(currentIndex + 1, true));

    if (heroBgmToggle) {
      heroBgmToggle.addEventListener("click", togglePlay);
    }

    trackBtns.forEach((btn) => {
      btn.addEventListener("click", () => {
        const idx = parseInt(btn.getAttribute("data-index") || "0", 10);
        if (idx === currentIndex && !audio.paused) {
          audio.pause();
          updateUIState(false);
        } else {
          loadTrack(idx, true);
        }
      });
    });

    audio.addEventListener("loadedmetadata", () => {
      timeDuration.textContent = fmtTime(audio.duration);
    });

    audio.addEventListener("timeupdate", () => {
      if (!isSeeking && isFinite(audio.duration) && audio.duration > 0) {
        seekBar.value = String((audio.currentTime / audio.duration) * 100);
        timeCurrent.textContent = fmtTime(audio.currentTime);
      }
    });

    audio.addEventListener("ended", () => {
      loadTrack(currentIndex + 1, true);
    });

    seekBar.addEventListener("input", () => {
      isSeeking = true;
      if (isFinite(audio.duration)) {
        timeCurrent.textContent = fmtTime((Number(seekBar.value) / 100) * audio.duration);
      }
    });

    seekBar.addEventListener("change", () => {
      if (isFinite(audio.duration)) {
        audio.currentTime = (Number(seekBar.value) / 100) * audio.duration;
      }
      isSeeking = false;
    });

    volBar.addEventListener("input", () => {
      audio.volume = Number(volBar.value);
    });

    // Initialize first track metadata without autoplaying
    loadTrack(0, false);
  }
})();
