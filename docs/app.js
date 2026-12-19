/* ==========================================================================
   ひとつぶのすな ～こまどりのいかり～ — Official Site Interactions (V2)
   ========================================================================== */

(function () {
  "use strict";

  const prefersReduced =
    window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  /* ------------------------------------------------------------------------
     1. Navigation, Scroll Progress Brass Thread, Back-to-Top & Hero Parallax
     ------------------------------------------------------------------------ */
  const siteNav = document.getElementById("site-nav");
  const navToggle = document.getElementById("nav-toggle");
  const navMenu = document.getElementById("nav-menu");
  const navLinks = document.querySelectorAll(".nav-links a");
  const scrollProgress = document.getElementById("scroll-progress");
  const backToTop = document.getElementById("back-to-top");
  const heroBg = document.getElementById("hero-bg");

  function onScroll() {
    const y = window.scrollY;
    if (siteNav) {
      siteNav.classList.toggle("is-scrolled", y > 40);
    }
    if (scrollProgress) {
      const docH = document.documentElement.scrollHeight - window.innerHeight;
      const pct = docH > 0 ? Math.min(100, Math.max(0, (y / docH) * 100)) : 0;
      scrollProgress.style.width = pct.toFixed(2) + "%";
    }
    if (backToTop) {
      backToTop.hidden = y < 520;
    }
    if (heroBg && !prefersReduced && y < window.innerHeight * 1.2) {
      heroBg.style.transform = "scale(1.04) translateY(" + (y * 0.14).toFixed(1) + "px)";
    }
  }

  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  if (backToTop) {
    backToTop.addEventListener("click", () => {
      window.scrollTo({ top: 0, behavior: prefersReduced ? "auto" : "smooth" });
    });
  }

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

  if (sandCanvas && !prefersReduced) {
    const ctx = sandCanvas.getContext("2d");
    let width = 0;
    let height = 0;
    const grains = [];
    const GRAIN_COUNT = 52;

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
          alpha: Math.random() * 0.44 + 0.12,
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

  const charStage = document.getElementById("char-stage");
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

      if (charStage) charStage.classList.add("is-fading");
      setTimeout(() => {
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
        if (charStage) charStage.classList.remove("is-fading");
      }, 90);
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
      desc: "白組・ウィトゲンシュタイン一人、紅組ゼロ人、司会者・ヘーゲル。奇妙な祝祭空間で『共産主義という幽霊』と遭遇しながら、短編小説『闇石鹸売りの少年』や『論理哲学歌合戦論考』に出会う特別マップ。",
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

      worldImg.classList.add("is-fading");
      setTimeout(() => {
        worldImg.src = w.img;
        worldImg.alt = w.name;
        worldChapter.textContent = w.chapter;
        worldName.textContent = w.name;
        worldDesc.textContent = w.desc;
        worldImg.classList.remove("is-fading");
      }, 90);
    });
  });

  /* ------------------------------------------------------------------------
     5. Interactive System Tabs (Updated with v64–v68 features)
     ------------------------------------------------------------------------ */
  const SYSTEMS = {
    battle: {
      kicker: "COMBAT MECHANICS",
      title: "「かんじょう」で糸を紡ぎ、「きょうめい」で解き放つ",
      desc: "本作のターン制コマンドバトルには MP がありません。「かんじょう」で喜びや哀しみの糸を紡ぎ、「うたう」で強力な旋律を放ちます。同ラウンド内で仲間が連続して歌や感情を繋げると『♪ きょうめいチェイン』が発生し、最大 4 連携の大合唱で全体回復＆いかり上昇が発動します。",
      points: [
        "<strong>じゃくてんブレイク＆画面シェイク：</strong>弱点属性を突くと自動で糸 +1＆迫力のヒット演出が発生。",
        "<strong>すなチェイン（連勝ボーナス）：</strong>最大 10 連勝で経験値・びろびろ +30%、敵限定レアドロップ率も大幅上昇。",
        "<strong>2倍速＆自動戦闘（ON/OFF）：</strong>戦闘画面右上のボタンからいつでも 2 倍速やオート戦闘を切り替え可能。",
      ],
      stats: [
        { num: "Lv 60", label: "レベル上限" },
        { num: "68", label: "登場する被造物" },
        { num: "14", label: "固有ボス（全再戦可）" },
        { num: "46", label: "専用楽曲数" },
      ],
    },
    explore: {
      kicker: "EXPLORATION & DISCOVERY",
      title: "みちびきの蝶、まなざしレーダー、マップ制覇報酬",
      desc: "序章を除くすべての章が広大な 4 マップ構成（全 21 マップ）。未回収の秘宝へ導く『みちびきの蝶』、方角と歩数を示す『まなざし探索レーダー』、踏むと嬉しいハプニングが起きる『ひかりのすなだまり』など、歩くほどに発見が連鎖します。",
      points: [
        "<strong>マップ制覇ボーナス：</strong>各エリアの収集物を 100% 回収すると『すなつぶ +1 ＆ びろびろ報酬』を獲得。ミニマップで世界制覇数も一覧できます。",
        "<strong>90% 達成座標ガイド＆ダウジング：</strong>近づくと光る気配センサーに加え、9 割集めると残りの座標を案内。",
        "<strong>全 33 冊の蔵書＆仲間トーク：</strong>新収録の短編小説『闇石鹸売りの少年』をはじめ、道中の仲間ひとこと会話も充実。",
      ],
      stats: [
        { num: "21", label: "収録マップ数" },
        { num: "33", label: "読める蔵書" },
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
      desc: "Android スマートフォンでも快適に遊べるよう、画面のどこでも動かせる「ぷにこん」操作と「矢印ボタン」操作の両方を搭載。さらに「じどうダッシュ」設定や GitHub 連動の OTA 自動更新機能を備えています。",
      points: [
        "<strong>タイトル画面「データこうしん」：</strong>シナリオ・画像・楽曲・プログラム修正まで、APK を入れ直さず最新化可能。",
        "<strong>自作 MP3 BGM 差し替え対応：</strong>好きな MP3 ファイルを配置するだけで、ゲーム内楽曲を自由に差し替えられます。",
        "<strong>じどうダッシュ＆快適 UI：</strong>常時かけあし切替や誤入力防止、戻るボタン・ページめくりもスマホ向けに最適化。",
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
     6. Gallery Mode Switch (Bosses <-> Oddities) & Lightbox Modal
     ------------------------------------------------------------------------ */
  const galTabs = document.querySelectorAll(".gal-tab");
  const galBosses = document.getElementById("gallery-bosses");
  const galOddities = document.getElementById("gallery-oddities");

  galTabs.forEach((tab) => {
    tab.addEventListener("click", () => {
      const mode = tab.getAttribute("data-gal");
      galTabs.forEach((t) => {
        const active = t === tab;
        t.classList.toggle("is-active", active);
        t.setAttribute("aria-selected", String(active));
      });
      if (galBosses) galBosses.hidden = mode !== "bosses";
      if (galOddities) galOddities.hidden = mode !== "oddities";
    });
  });

  const artModal = document.getElementById("art-modal");
  const modalArtImg = document.getElementById("modal-art-img");
  const modalArtSub = document.getElementById("modal-art-sub");
  const modalArtTitle = document.getElementById("modal-art-title");
  const modalArtCaption = document.getElementById("modal-art-caption");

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

  /* ------------------------------------------------------------------------
     7. Multi-Page Book Reader Modal (4 Selected Books from the 33-Book Archive)
     ------------------------------------------------------------------------ */
  const BOOKS_PREVIEW = {
    gensouki: {
      kicker: "BOOK 01 — SELECTED ARCHIVE",
      title: "言創期（第1章〜第2章 抜粋）",
      author: "著：真理の代弁者 ソフィスト・ディオニュソス",
      pages: [
        [
          "はじめに人が現れた。意味もなく無限に続く回転の中、名もなき力のあふれる森の中。人は暗闇にいた、すべてのものは同じものだからである。",
          "この創造的な生き物は、光を持った。世界を区別する理性、言葉という創造である。始まりも終わりもない永遠に、人が時間を流し込んだ。時間の流入が空間に意味を持たせた。",
        ],
        [
          "人は、世界を説明したいと欲した。暗闇と恐怖を夜と名付け、明かりと恵みを昼と名付けた。人は、世界を変えたいと欲した。人の理想、充足された世界を、神と名付けた。",
          "人が何千年、何万年の時間を費やすことでこの世界を生み出した。",
        ],
        [
          "ある時、人は、人の生み出した楽園の中で、リンゴが落ちるのを見た。その瞬間、不意に世界の理に達した。生は、種として永遠でも、個体として有限であると知った。",
          "言は、人が生み出しながら、人を裏切った。――全 25 ページの全文はゲーム本編にてお読みいただけます。",
        ],
      ],
    },
    kouhaku: {
      kicker: "BOOK 31 — SPECIAL VENUE ARCHIVE",
      title: "論理哲学歌合戦論考（抜粋）",
      author: "著：L・ウィトゲンシュタイン（司会注：G・W・F・ヘーゲル）",
      pages: [
        [
          "1. 紅白歌合戦会場とは、生起しているすべてのものである。",
          "2. 白組にはウィトゲンシュタインただ一人が存在し、紅組には零人が存在する。この非対称こそが、今宵の弁証法的な出発点である（司会注）。",
        ],
        [
          "7. 語りえぬことについては、歌うことも沈黙するほかない。――それでもなお、客席の奥からは『共産主義という幽霊』のアンコールが響き続けている。",
          "※全 7 ページの全文は、ゲーム内の特別マップ『紅白歌合戦会場』にてお読みいただけます。",
        ],
      ],
    },
    wine: {
      kicker: "BOOK 32 — CAGE RIM ARCHIVE",
      title: "空飛ぶ鶏が光るときに葡萄酒をグラスに注ぐ。（抜粋）",
      author: "著：匿名光学醸造学派（無許可抄訳・改訂第零版）",
      pages: [
        [
          "およそ飛翔する家禽が可視光域の臨界を超えて燐光を帯びる刹那、観測者の手首における傾角と硝子杯の曲率とは、もはやユークリッド的な整合を放棄する。",
          "注がれる葡萄酒は液体であることを一時的に猶予され、赤い幾何学として空中に静止したのち、遅れて杯底へ落下する。",
        ],
        [
          "この異質な書物は、鳥籠のふちの右奥――偽りの創造主の格子のすぐそばに、まるで別の宇宙の書棚から滑り落ちたかのように置かれている。",
          "※約 2,500 字におよぶ全文は、終章マップ『鳥籠のふち』にてお読みいただけます。",
        ],
      ],
    },
    soap: {
      kicker: "BOOK 33 · NEW — SELECTED NOVEL",
      title: "闇石鹸売りの少年（冒頭試読）",
      author: "著：ソフィスト・ディオニュソス（Мальчик, торговавший мылом из-под полы）",
      pages: [
        [
          "一九一八年の冬、モスクワのある通りに――どの通りかは言わないでおこう。ヘラクレイトスの相の下、今日の名称が翌朝には変わっているのだから。変わらないのは変わり続けることだけであるから。――若きひとりの少年が住んでいた。",
          "名はアレクサンドル、姓は……姓も言わないでおこう。いま語ったところで、姓はのちに持ち主自身の手で随分と短く削ることになるものだから。",
        ],
        [
          "床も壁もひどく冷え込んでいる。かつては、サモワールがコポコポと音を出し、ピアノの音色の中で、客間の詩人と聖人が夜明けまで神の存在を語り合っていた。いまは、そのどれも鳴ることなく、窓に吹雪が当たる音だけが響く。",
          "残ったのは、母の遺品のフランス石鹸と、空腹と、少年の聡明な頭脳だけだ。",
        ],
        [
          "空腹はフランス石鹸を小さなナイフで八等分する。一欠片の交換価値は、一日のパンだ。千切った『プラウダ』に、「今日のパン」の原料を包み、泥と雪と血で固まったスハレフカへ行く。",
          "「石鹸はいかが！フランス製の上物です！もう、ここにしかありません！」――全 20 ページの全文は、ゲーム内『紅白歌合戦会場』にてお読みいただけます。",
        ],
      ],
    },
  };

  const loreModal = document.getElementById("lore-modal");
  const loreKicker = document.getElementById("lore-modal-kicker");
  const loreTitle = document.getElementById("lore-modal-title");
  const loreAuthor = document.getElementById("lore-modal-author");
  const loreContent = document.getElementById("lore-modal-content");
  const bookPrevBtn = document.getElementById("book-prev-btn");
  const bookNextBtn = document.getElementById("book-next-btn");
  const bookPageInd = document.getElementById("book-page-ind");

  let activeBook = null;
  let activeBookPage = 0;

  function renderBookPage() {
    if (!activeBook) return;
    const total = activeBook.pages.length;
    activeBookPage = Math.max(0, Math.min(total - 1, activeBookPage));
    loreKicker.textContent = activeBook.kicker;
    loreTitle.textContent = activeBook.title;
    loreAuthor.textContent = activeBook.author;
    const paras = activeBook.pages[activeBookPage];
    loreContent.innerHTML = paras.map((p) => "<p>" + p + "</p>").join("");
    bookPageInd.textContent = (activeBookPage + 1) + " / " + total;
    bookPrevBtn.disabled = activeBookPage === 0;
    bookNextBtn.disabled = activeBookPage >= total - 1;
  }

  document.querySelectorAll("[data-open-book]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const key = btn.getAttribute("data-open-book");
      if (!BOOKS_PREVIEW[key]) return;
      activeBook = BOOKS_PREVIEW[key];
      activeBookPage = 0;
      renderBookPage();
      openModal(loreModal);
    });
  });

  if (bookPrevBtn) {
    bookPrevBtn.addEventListener("click", () => {
      if (activeBookPage > 0) {
        activeBookPage -= 1;
        renderBookPage();
      }
    });
  }

  if (bookNextBtn) {
    bookNextBtn.addEventListener("click", () => {
      if (activeBook && activeBookPage < activeBook.pages.length - 1) {
        activeBookPage += 1;
        renderBookPage();
      }
    });
  }

  document.querySelectorAll("[data-close-modal]").forEach((el) => {
    el.addEventListener("click", closeAllModals);
  });

  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") {
      closeAllModals();
    } else if (loreModal && !loreModal.hidden) {
      if (e.key === "ArrowLeft" && activeBookPage > 0) {
        activeBookPage -= 1;
        renderBookPage();
      } else if (e.key === "ArrowRight" && activeBook && activeBookPage < activeBook.pages.length - 1) {
        activeBookPage += 1;
        renderBookPage();
      }
    }
  });

  /* ------------------------------------------------------------------------
     8. URL Copy Button
     ------------------------------------------------------------------------ */
  const copyUrlBtn = document.getElementById("btn-copy-url");
  if (copyUrlBtn) {
    copyUrlBtn.addEventListener("click", () => {
      const url = "https://u90777.github.io/hitotsubu-no-suna/";
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(url).then(() => {
          const orig = copyUrlBtn.textContent;
          copyUrlBtn.textContent = "コピーしました！";
          setTimeout(() => {
            copyUrlBtn.textContent = orig;
          }, 1800);
        });
      }
    });
  }

  /* ------------------------------------------------------------------------
     9. HTML5 Soundtrack Player + Live Audio Visualizer + Floating Mini-Player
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
  const miniPlayer = document.getElementById("mini-player");
  const miniPlayBtn = document.getElementById("mini-play-btn");
  const miniNextBtn = document.getElementById("mini-next-btn");
  const miniTitle = document.getElementById("mini-title");
  const soundSection = document.getElementById("sound");
  const vizCanvas = document.getElementById("audio-visualizer");

  let currentIndex = 0;
  let isSeeking = false;
  let _loadSeq = 0;
  let soundInView = false;
  let audioCtx = null;
  let analyser = null;
  let freqData = null;

  if (soundSection && "IntersectionObserver" in window) {
    const sObs = new IntersectionObserver(
      (entries) => {
        soundInView = entries[0].isIntersecting;
        syncMiniPlayer();
      },
      { threshold: 0.15 }
    );
    sObs.observe(soundSection);
  }

  function syncMiniPlayer() {
    if (!miniPlayer || !audio) return;
    const shouldShow = !audio.paused && !soundInView;
    miniPlayer.hidden = !shouldShow;
  }

  function initWebAudioVisualizer() {
    if (audioCtx || !audio || !vizCanvas) return;
    try {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      audioCtx = new AC();
      const src = audioCtx.createMediaElementSource(audio);
      analyser = audioCtx.createAnalyser();
      analyser.fftSize = 64;
      src.connect(analyser);
      analyser.connect(audioCtx.destination);
      freqData = new Uint8Array(analyser.frequencyBinCount);
    } catch (_e) {
      analyser = null;
    }
  }

  // Visualizer render loop
  if (vizCanvas) {
    const vctx = vizCanvas.getContext("2d");
    let vizPhase = 0;
    function drawViz() {
      const w = vizCanvas.width;
      const h = vizCanvas.height;
      vctx.clearRect(0, 0, w, h);
      const bars = 32;
      const gap = 3;
      const bw = (w - gap * (bars - 1)) / bars;
      const playing = audio && !audio.paused;

      if (playing && analyser && freqData) {
        analyser.getByteFrequencyData(freqData);
      }
      vizPhase += playing ? 0.08 : 0.015;

      for (let i = 0; i < bars; i++) {
        let ratio = 0.08;
        if (playing) {
          if (analyser && freqData) {
            ratio = Math.max(0.08, freqData[i] / 255);
          } else {
            ratio = 0.18 + 0.52 * Math.abs(Math.sin(vizPhase + i * 0.42));
          }
        } else {
          ratio = 0.08 + 0.05 * Math.sin(vizPhase + i * 0.35);
        }
        const bh = Math.max(3, ratio * (h - 6));
        const x = i * (bw + gap);
        const y = h - bh;
        const grad = vctx.createLinearGradient(0, y, 0, h);
        grad.addColorStop(0, playing ? "#dfc389" : "rgba(201, 170, 110, 0.35)");
        grad.addColorStop(1, playing ? "#a62f38" : "rgba(166, 47, 56, 0.2)");
        vctx.fillStyle = grad;
        vctx.fillRect(x, y, bw, bh);
      }
      window.requestAnimationFrame(drawViz);
    }
    drawViz();
  }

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
      if (miniPlayBtn) miniPlayBtn.textContent = playing ? "❚❚" : "▶";
      if (miniTitle) miniTitle.textContent = TRACKS[currentIndex].title;
      playerStatus.textContent = playing ? "NOW PLAYING · MP3" : "PAUSED";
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
      syncMiniPlayer();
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
          initWebAudioVisualizer();
          if (audioCtx && audioCtx.state === "suspended") {
            audioCtx.resume();
          }
          audio
            .play()
            .then(() => updateUIState(true))
            .catch(() => {
              playerError.textContent =
                "お使いのブラウザでは音声の再生がブロックされたか、形式に対応していません。";
              playerError.hidden = false;
              updateUIState(false);
            });
        } else {
          updateUIState(false);
          playerStatus.textContent = "READY TO PLAY · MP3";
        }
      });
    }

    function togglePlay() {
      if (!audio.src) {
        loadTrack(currentIndex, true);
        return;
      }
      initWebAudioVisualizer();
      if (audioCtx && audioCtx.state === "suspended") {
        audioCtx.resume();
      }
      if (audio.paused) {
        audio
          .play()
          .then(() => updateUIState(true))
          .catch(() => {
            playerError.textContent =
              "お使いのブラウザでは音声の再生がブロックされたか、形式に対応していません。";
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

    if (miniPlayBtn) miniPlayBtn.addEventListener("click", togglePlay);
    if (miniNextBtn) miniNextBtn.addEventListener("click", () => loadTrack(currentIndex + 1, true));
    if (heroBgmToggle) heroBgmToggle.addEventListener("click", togglePlay);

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

    loadTrack(0, false);
  }
})();
