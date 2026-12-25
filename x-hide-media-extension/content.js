let isHidden = true;
let scheduled = false;

const LEGACY_MEDIA_SELECTOR = [
  '[data-testid="tweetPhoto"]',
  '[data-testid="videoPlayer"]',
  '[data-testid="videoComponent"]',
  '[data-testid="placementTracking"]',
  '[data-testid="previewInterstitial"]',
  '[data-testid="card.layoutLarge.media"]',
  '[data-testid="card.layoutSmall.media"]',
  '[data-testid="card.wrapper"]'
].join(", ");

const MODERN_MEDIA_SELECTOR = [
  'article a[href*="/status/"][href*="/photo/"]',
  'article a[href*="/posts/"][href*="/photo/"]',
  'article a[href*="/i/status/"][href*="/photo/"]',
  'article a[href*="/status/"][href*="/video/"]',
  'article a[href*="/posts/"][href*="/video/"]',
  'article a[href*="/i/broadcasts/"]',
  'article a[href^="https://t.co/"][class*="border"]',
  'article a[href^="https://t.co/"][class*="overflow-hidden"]',
  'article a[href*="/article/"][class*="border"]',
  "article video",
  "article iframe",
  "article canvas",
  'article img[src*="pbs.twimg.com/media"]',
  'article img[srcset*="pbs.twimg.com/media"]',
  'article img[src*="pbs.twimg.com/card_img"]',
  'article img[srcset*="pbs.twimg.com/card_img"]',
  'article img[src*="pbs.twimg.com/ad_img"]',
  'article img[src*="video_thumb"]',
  'article div[aria-label="Video"][role="group"]',
  'article source[srcset*="pbs.twimg.com/"]',
  'article source[src*="video.twimg.com"]',
  'article div[style*="pbs.twimg.com/media"]',
  'article div[style*="pbs.twimg.com/card_img"]',
  'article div[style*="video_thumb"]',
  'article div[style*="aspect-ratio"]',
  'article div[style*="padding-bottom"]',
  'article div[class*="aspect-video"]',
  'article div[class*="aspect-square"]',
  'article div[class*="aspect-["]',
  "article .x-image-shimmer",
  "article .jetfuel-style-root"
].join(", ");

const COMBINED_MEDIA_SELECTOR = `${LEGACY_MEDIA_SELECTOR}, ${MODERN_MEDIA_SELECTOR}`;

// ÖNEMLİ MİMARİ KURAL:
// `.x-avatar` veya `time` tek başına buraya KOYULMAZ! Çünkü yayın kartları, X makale kartları ve
// "Kaynak: @kullanıcı" video/foto etiketleri medya kutusunun içinde küçük bir `.x-avatar` taşır;
// onları buraya koymak dış 290px siyah kutunun daraltılmasını engeller!
// Gerçek tweet/alıntı yazar başlıkları zaten `[data-post-avatar]`, `.x-middot-group` ve `[data-testid="User-Name"]` ile %100 korunur.
const PROTECTED_POST_SELECTOR = [
  '[data-testid="tweetText"]',
  '[data-testid="tweet-text-show-more-link"]',
  '[data-testid="User-Name"]',
  '[data-testid="Tweet-User-Avatar"]',
  '[data-testid="UserAvatar-Container-unknown"]',
  '[data-testid="reply"]',
  '[data-testid="retweet"]',
  '[data-testid="like"]',
  '[data-testid="bookmark"]',
  '[data-testid="caret"]',
  '[data-testid="socialContext"]',
  '[data-testid="birdwatch-pivot"]',
  '[data-testid="cardPoll"]',
  '[data-testid="quoteTweet"]',
  '[role="radiogroup"]',
  'a[href*="/analytics"]',
  ".letterforms-chirp",
  "[data-post-avatar]",
  "[data-post-text]",
  ".x-middot-group",
  '[data-engagement-action="reply"]',
  '[data-engagement-action="retweet"]',
  '[data-engagement-action="like"]',
  '[data-engagement-action="bookmark"]',
  '[data-engagement-action="share"]',
  '[data-slot="embedded-tweet-frame"]',
  ".embedded-tweet",
  "article"
].join(", ");

const PROTECTED_LEAF_SELECTOR = [
  ".letterforms-chirp",
  '[data-testid="tweetText"]',
  "[data-post-text]",
  "[data-post-avatar]",
  '[data-testid="Tweet-User-Avatar"]',
  ".x-middot-group",
  '[data-testid="User-Name"]',
  '[data-engagement-action="reply"]',
  '[data-engagement-action="retweet"]',
  '[data-engagement-action="like"]',
  '[data-engagement-action="bookmark"]',
  '[data-engagement-action="share"]',
  '[role="radiogroup"]',
  '[data-testid="cardPoll"]',
  '[data-testid="birdwatch-pivot"]'
].join(", ");

document.documentElement.classList.add("x-hide-media-active");

chrome.storage.sync.get({ hideMedia: true }, (data) => {
  isHidden = data.hideMedia;
  applyState();
});

chrome.storage.onChanged.addListener((changes) => {
  if (changes.hideMedia) {
    isHidden = changes.hideMedia.newValue;
    applyState();
  }
});

function applyState() {
  if (isHidden) {
    document.documentElement.classList.add("x-hide-media-active");
    scheduleProcess();
  } else {
    document.documentElement.classList.remove("x-hide-media-active");
    document.querySelectorAll(".x-media-placeholder").forEach((el) => el.remove());
    document.querySelectorAll("[data-x-media-state]").forEach((el) => {
      el.removeAttribute("data-x-media-state");
    });
    document.querySelectorAll("[data-x-ancestor-reset]").forEach((el) => {
      el.removeAttribute("data-x-ancestor-reset");
    });
    document.querySelectorAll("[data-x-media-ignore]").forEach((el) => {
      el.removeAttribute("data-x-media-ignore");
    });
  }
}

function scheduleProcess() {
  if (scheduled || !isHidden) return;
  scheduled = true;
  requestAnimationFrame(() => {
    scheduled = false;
    processTweets();
  });
}

function isOutsideFeedContext(el) {
  // Fotoğraf büyütme (lightbox) modallarında medyayı gizleme; ancak yanıt/alıntı yazma modalı içindeki article varsa ona dokunma
  const dialog = el.closest('[role="dialog"], [aria-modal="true"]');
  if (dialog && !el.closest("article")) {
    return true;
  }
  if (
    el.closest(
      '[data-testid="swipe-to-dismiss"], [data-testid="mask"], nav, header, [data-testid="sidebarColumn"], a[href$="/header_photo"], [data-testid="UserProfileHeader_Items"]'
    )
  ) {
    return true;
  }
  return false;
}

function isTweetEngagementBar(groupEl) {
  if (groupEl.querySelector('video, img[src*="pbs.twimg.com/"], a[href*="/photo/"], a[href*="/video/"]')) {
    return false;
  }
  if (
    groupEl.querySelector(
      '[data-testid="reply"], [data-testid="retweet"], [data-testid="like"], [data-testid="bookmark"], [data-engagement-action="reply"], [data-engagement-action="retweet"], [data-engagement-action="like"], [data-engagement-action="bookmark"], a[href*="/analytics"]'
    )
  ) {
    return true;
  }
  const aria = (groupEl.getAttribute("aria-label") || "").toLowerCase();
  return (
    aria.includes("yanıt") ||
    aria.includes("beğen") ||
    aria.includes("görüntülenme") ||
    aria.includes("reply") ||
    aria.includes("repost") ||
    aria.includes("like") ||
    aria.includes("views")
  );
}

function isUnsafeAncestor(el) {
  if (el.matches(PROTECTED_POST_SELECTOR)) return true;
  if (el.querySelector(PROTECTED_POST_SELECTOR)) return true;

  const groups = el.querySelectorAll('[role="group"]');
  for (let i = 0; i < groups.length; i++) {
    if (isTweetEngagementBar(groups[i])) return true;
  }

  return false;
}

function hasVisualMediaSignature(el, allowGeometricFallback = false) {
  if (el.shadowRoot) return true;

  const style = el.getAttribute("style") || "";
  const cls = typeof el.className === "string" ? el.className : "";
  if (
    style.includes("aspect-ratio") ||
    style.includes("padding-bottom") ||
    style.includes("pbs.twimg.com/") ||
    cls.includes("aspect-video") ||
    cls.includes("aspect-square") ||
    cls.includes("aspect-[") ||
    cls.includes("x-image-shimmer") ||
    cls.includes("jetfuel-style-root")
  ) {
    return true;
  }

  if (el.tagName === "A") {
    const href = el.getAttribute("href") || "";
    if (
      href.includes("/photo/") ||
      href.includes("/video/") ||
      href.includes("/i/broadcasts/") ||
      ((href.startsWith("https://t.co/") || href.includes("/article/")) &&
        (cls.includes("border") || cls.includes("overflow-hidden")))
    ) {
      return true;
    }
  }

  if (
    el.querySelector(
      [
        "video",
        "canvas",
        "picture",
        "iframe",
        'img:not([src*="emoji"]):not([src*="hashflags"])',
        'a[href*="/photo/"]',
        'a[href*="/video/"]',
        'a[href*="/i/broadcasts/"]',
        'a[href^="https://t.co/"][class*="border"]',
        'a[href^="https://t.co/"][class*="overflow-hidden"]',
        'a[href*="/article/"][class*="border"]',
        'div[aria-label="Video"][role="group"]',
        ".x-image-shimmer",
        ".jetfuel-style-root",
        '[data-testid="tweetPhoto"]',
        '[data-testid="videoPlayer"]',
        '[data-testid="videoComponent"]',
        '[data-testid="card.wrapper"]',
        '[data-testid="card.layoutLarge.media"]',
        '[data-testid="card.layoutSmall.media"]',
        '[style*="aspect-ratio"]',
        '[style*="padding-bottom"]',
        '[class*="aspect-video"]',
        '[class*="aspect-square"]',
        '[class*="aspect-["]'
      ].join(", ")
    )
  ) {
    return true;
  }

  const divs = el.querySelectorAll("div");
  for (let i = 0; i < divs.length; i++) {
    if (divs[i].shadowRoot) return true;
  }

  // Geometrik emniyet ağı: >=120px genişlik ve >=90px yüksekliğe sahip olup
  // Topluluk Notu olmayan tüm boş siyah kart / kapalı Shadow DOM / video iskelet kutularını yakala.
  // (Genişlik >=120px şartı sol sütundaki 2px'lik dikey thread çizgisini asla yakalamamasını garanti eder.)
  if (allowGeometricFallback) {
    const rect = el.getBoundingClientRect();
    if (rect.width >= 120 && rect.height >= 90) {
      const txt = (el.innerText || "").trim();
      const isCommunityNote =
        txt.includes("Okuyucular") || txt.includes("bağlam ekledi") || txt.includes("Readers added");
      if (!isCommunityNote && txt.length < 180) {
        return true;
      }
    }
  }

  return false;
}

function isExcludedElement(mediaEl) {
  if (isOutsideFeedContext(mediaEl)) return true;

  if (
    mediaEl.closest(
      '.x-avatar, [data-post-avatar], [data-testid="Tweet-User-Avatar"], [data-testid^="UserAvatar"], [data-testid="tweet-text-show-more-link"], .letterforms-chirp, [data-testid="tweetText"], [data-post-text], .x-middot-group, [data-testid="User-Name"], [data-engagement-action="reply"], [data-engagement-action="retweet"], [data-engagement-action="like"], [data-engagement-action="bookmark"], [data-engagement-action="share"], [data-testid="cardPoll"], [role="radiogroup"], [data-testid="reply"], [data-testid="retweet"], [data-testid="like"], [data-testid="bookmark"]'
    ) ||
    mediaEl.querySelector('[data-testid="tweet-text-show-more-link"]')
  ) {
    return true;
  }

  if (mediaEl.tagName === "IMG") {
    const src = (mediaEl.getAttribute("src") || "") + " " + (mediaEl.getAttribute("srcset") || "");
    if (
      src.includes("profile_images") ||
      src.includes("profile_banners") ||
      src.includes("/emoji/") ||
      src.includes("abs-0.twimg.com/emoji") ||
      src.includes("hashflags")
    ) {
      return true;
    }
    const w = mediaEl.naturalWidth || mediaEl.width || 0;
    const h = mediaEl.naturalHeight || mediaEl.height || 0;
    if ((w > 0 && w <= 36) || (h > 0 && h <= 36)) {
      return true;
    }
  }

  if (mediaEl.getAttribute("data-testid") === "card.wrapper") {
    const hasVisualMedia = mediaEl.querySelector(
      'img, video, iframe, [data-testid="tweetPhoto"], [data-testid="videoPlayer"], [data-testid="videoComponent"], [data-testid="card.layoutLarge.media"], [data-testid="card.layoutSmall.media"]'
    );
    if (!hasVisualMedia) return true;
  }

  if (
    mediaEl.tagName === "DIV" &&
    !mediaEl.hasAttribute("data-testid") &&
    !mediaEl.classList.contains("x-image-shimmer") &&
    !mediaEl.classList.contains("jetfuel-style-root") &&
    !(mediaEl.getAttribute("style") || "").includes("pbs.twimg.com/")
  ) {
    const isAttachmentSlot = (node) =>
      node &&
      ((node.classList && node.classList.contains("empty:hidden")) ||
        (typeof node.id === "string" && node.id.endsWith("-attachments")));

    const isDirectAttachmentChild =
      isAttachmentSlot(mediaEl.parentElement) &&
      !mediaEl.matches('[data-slot="embedded-tweet-frame"], .embedded-tweet, [data-testid="quoteTweet"], article') &&
      !mediaEl.querySelector('[data-slot="embedded-tweet-frame"], .embedded-tweet, [data-testid="quoteTweet"], article, [role="radiogroup"], [data-testid="cardPoll"], [data-testid="birdwatch-pivot"]');

    if (!isDirectAttachmentChild && isUnsafeAncestor(mediaEl)) return true;
    const inMediaSlot =
      isDirectAttachmentChild ||
      mediaEl.closest('[class*="empty:hidden"], [id$="-attachments"], .embedded-tweet, [data-slot="embedded-tweet-frame"]') !==
        null;
    if (!inMediaSlot && !hasVisualMediaSignature(mediaEl, false)) return true;
  }

  return false;
}

// Alıntı tweet varsa kendi iç article/frame'ini, yoksa ana article'ı sınır kabul et.
// Medya veya yayın kartlarını ASLA boundary sanma!
function getNearestScopeBoundary(mediaEl) {
  let el = mediaEl.parentElement;
  while (el && el !== document.body && el !== document.documentElement) {
    if (el.tagName === "ARTICLE") {
      return el;
    }
    if (el.matches('[data-slot="embedded-tweet-frame"], .embedded-tweet, [data-testid="quoteTweet"]')) {
      return el;
    }
    const role = el.getAttribute("role");
    const testId = el.getAttribute("data-testid") || "";
    if (
      role === "link" &&
      el.querySelector('[data-testid="tweetText"], [data-testid="User-Name"], .x-middot-group') !== null
    ) {
      return el;
    }
    if (testId.includes("quote")) {
      return el;
    }
    el = el.parentElement;
  }
  return null;
}

function findMediaWrapper(mediaEl, boundary) {
  let current = mediaEl.tagName === "SOURCE" ? mediaEl.parentElement?.parentElement : mediaEl.parentElement;
  let outerWrapper = null;

  for (let i = 0; i < 24 && current && current !== boundary && current !== document.body; i++) {
    if (
      (current.classList && current.classList.contains("empty:hidden")) ||
      (typeof current.id === "string" && current.id.endsWith("-attachments"))
    ) {
      break;
    }
    if (isUnsafeAncestor(current)) {
      break;
    }
    if (!["A", "PICTURE", "SOURCE", "IMG", "VIDEO", "IFRAME", "CANVAS"].includes(current.tagName)) {
      outerWrapper = current;
    }
    current = current.parentElement;
  }

  if (
    !outerWrapper &&
    mediaEl !== boundary &&
    !["A", "IMG", "VIDEO", "PICTURE", "SOURCE", "IFRAME", "CANVAS"].includes(mediaEl.tagName)
  ) {
    outerWrapper = mediaEl;
  }

  if (!outerWrapper && mediaEl.parentElement && mediaEl.parentElement !== boundary) {
    outerWrapper = mediaEl.parentElement;
  }

  return outerWrapper;
}

function resetSafeMediaAncestors(wrapper, boundary) {
  let p = wrapper.parentElement;
  for (let i = 0; i < 6 && p && p !== boundary && p !== document.body; i++) {
    if (
      (p.classList && p.classList.contains("empty:hidden")) ||
      (typeof p.id === "string" && p.id.endsWith("-attachments"))
    ) {
      break;
    }
    if (isUnsafeAncestor(p)) break;
    p.setAttribute("data-x-ancestor-reset", "true");
    p = p.parentElement;
  }
}

function restoreMediaAncestors(wrapper, boundary) {
  let p = wrapper.parentElement;
  for (let i = 0; i < 6 && p && p !== boundary && p !== document.body; i++) {
    p.removeAttribute("data-x-ancestor-reset");
    p = p.parentElement;
  }
}

function getMediaSummary(wrapper, triggerEl) {
  const rawLegacyItems = Array.from(wrapper.querySelectorAll(LEGACY_MEDIA_SELECTOR)).filter(
    (el) => !isExcludedElement(el)
  );
  const legacyItems = rawLegacyItems.filter(
    (el) => !rawLegacyItems.some((other) => other !== el && other.contains(el))
  );

  if (legacyItems.length > 0) {
    const trigTestId = triggerEl ? triggerEl.getAttribute("data-testid") : null;
    const hasVideo =
      trigTestId === "videoPlayer" ||
      trigTestId === "videoComponent" ||
      trigTestId === "placementTracking" ||
      wrapper.querySelector(
        '[data-testid="videoPlayer"], [data-testid="videoComponent"], [data-testid="placementTracking"], video, iframe'
      ) !== null;
    const isCard =
      !hasVideo &&
      wrapper.querySelector('[data-testid="tweetPhoto"]') === null &&
      wrapper.querySelector(
        '[data-testid="card.wrapper"], [data-testid="card.layoutLarge.media"], [data-testid="card.layoutSmall.media"]'
      ) !== null;
    return {
      count: legacyItems.length,
      hasVideo,
      isGif: wrapper.querySelector('video[loop], img[src*="tweet_video_thumb"]') !== null,
      isCard
    };
  }

  const photoHrefs = new Set();
  wrapper.querySelectorAll('a[href*="/photo/"]').forEach((a) => {
    if (!isExcludedElement(a)) {
      photoHrefs.add(a.getAttribute("href") || "");
    }
  });

  let photoCount = photoHrefs.size;
  if (photoCount === 0) {
    const mediaImgs = Array.from(
      wrapper.querySelectorAll('img[src*="pbs.twimg.com/media"], img[srcset*="pbs.twimg.com/media"]')
    ).filter((img) => !isExcludedElement(img));
    const uniqueSrcs = new Set(
      mediaImgs.map((img) => img.getAttribute("src") || img.getAttribute("srcset"))
    );
    photoCount = uniqueSrcs.size;
  }

  const videoNodes = wrapper.querySelectorAll("video, iframe");
  let videoCount = videoNodes.length;
  if (videoCount === 0) {
    const videoLinks = Array.from(
      wrapper.querySelectorAll('a[href*="/video/"], a[href*="/i/broadcasts/"]')
    ).filter((a) => !isExcludedElement(a));
    if (videoLinks.length > 0) {
      videoCount = new Set(videoLinks.map((a) => a.getAttribute("href"))).size;
    } else if (
      wrapper.matches('[class*="aspect-video"]') ||
      wrapper.querySelector(
        'img[src*="video_thumb"], img[src*="amplify_video_thumb"], img[src*="ext_tw_video_thumb"], [class*="aspect-video"]'
      )
    ) {
      videoCount = 1;
    }
  }

  const isGif = wrapper.querySelector('video[loop], img[src*="tweet_video_thumb"]') !== null;
  const hasVideo = videoCount > 0 || isGif;
  const isCard =
    photoCount === 0 &&
    !hasVideo &&
    (wrapper.matches('a[href^="https://t.co/"], a[href*="/article/"]') ||
      wrapper.querySelector(
        'img[src*="pbs.twimg.com/card_img"], img[srcset*="pbs.twimg.com/card_img"], .x-image-shimmer, .jetfuel-style-root, a[href^="https://t.co/"], a[href*="/article/"]'
      ) !== null);

  let shadowCount = 0;
  if (photoCount === 0 && !hasVideo && !isCard) {
    wrapper.querySelectorAll("div").forEach((d) => {
      if (d.shadowRoot) shadowCount++;
    });
  }

  const totalCount = Math.max(1, photoCount + videoCount + (isCard ? 1 : 0) + shadowCount);

  return {
    count: totalCount,
    hasVideo,
    isGif,
    isCard
  };
}

function formatPlaceholderLabel(summary) {
  if (summary.count > 1) {
    return summary.hasVideo
      ? `▶ ${summary.count} medya gizlendi · Göster`
      : `🖼 ${summary.count} görsel gizlendi · Göster`;
  }
  if (summary.isGif) return "▶ GIF gizlendi · Göster";
  if (summary.hasVideo) return "▶ Video gizlendi · Göster";
  if (summary.isCard) return "🔗 Kart gizlendi · Göster";
  return "🖼 Görsel gizlendi · Göster";
}

function createPlaceholder(wrapper, boundary, labelText) {
  const placeholder = document.createElement("div");
  placeholder.className = "x-media-placeholder";
  placeholder.setAttribute("role", "button");
  placeholder.setAttribute("tabindex", "0");
  placeholder.setAttribute("data-navigation-stop", "");
  placeholder.textContent = labelText;

  const stopNav = (e) => {
    e.stopPropagation();
  };

  const reveal = (e) => {
    e.stopPropagation();
    e.preventDefault();

    restoreMediaAncestors(wrapper, boundary);
    wrapper.setAttribute("data-x-media-state", "revealed");
    placeholder.remove();

    requestAnimationFrame(() => {
      window.dispatchEvent(new Event("resize"));
    });
  };

  placeholder.addEventListener("pointerdown", stopNav);
  placeholder.addEventListener("mousedown", stopNav);
  placeholder.addEventListener("click", reveal);
  placeholder.addEventListener("keydown", (e) => {
    if (e.key === "Enter" || e.key === " ") {
      reveal(e);
    }
  });

  if (wrapper.tagName === "A" && !wrapper.dataset.xAnchorGuard) {
    wrapper.dataset.xAnchorGuard = "true";
    wrapper.addEventListener(
      "click",
      (e) => {
        if (wrapper.getAttribute("data-x-media-state") === "collapsed") {
          e.preventDefault();
          e.stopPropagation();
        }
      },
      true
    );
  }

  return placeholder;
}

function pauseVideosInside(wrapper) {
  wrapper.querySelectorAll("video").forEach((v) => {
    try {
      if (!v.paused) v.pause();
    } catch (_) {
      // ignore
    }
  });
}

function syncCollapsedWrapper(wrapper, boundary, triggerEl) {
  pauseVideosInside(wrapper);
  resetSafeMediaAncestors(wrapper, boundary);
  const labelText = formatPlaceholderLabel(getMediaSummary(wrapper, triggerEl));
  let existingPlaceholder = wrapper.querySelector(":scope > .x-media-placeholder");
  if (!existingPlaceholder) {
    existingPlaceholder = createPlaceholder(wrapper, boundary, labelText);
    wrapper.appendChild(existingPlaceholder);
  } else if (existingPlaceholder.textContent !== labelText) {
    existingPlaceholder.textContent = labelText;
  }
}

// Yukarıdan aşağıya (Top-Down) Ağaç Bölümleyici:
// Her <article>'ı (ana post ve alıntı postlar ayrı ayrı) kökünden tarayarak metin, yazar başlığı ve
// etkileşim çubuğunu korur; medya/kart/siyah iskelet barındıran EN ÜST dalı tek parça halinde yakalar.
function collectArticleMediaBlocks(rootEl, out) {
  const children = rootEl.children;
  for (let i = 0; i < children.length; i++) {
    const child = children[i];
    if (child.classList && child.classList.contains("x-media-placeholder")) continue;
    if (child.getAttribute("data-x-media-state") === "revealed") continue;

    if (
      child.matches(
        '[data-slot="embedded-tweet-frame"], .embedded-tweet, [data-testid="quoteTweet"], article'
      )
    ) {
      continue;
    }

    if (
      (child.classList && child.classList.contains("empty:hidden")) ||
      (typeof child.id === "string" && child.id.endsWith("-attachments"))
    ) {
      // empty:hidden doğrudan tweetin ekler (medya/kart/alıntı/anket) yuvasıdır!
      // İçindeki doğrudan çocuklardan alıntı tweet, anket veya topluluk notu OLMAYAN tüm görsel/kart kutularını
      // içlerinde Grok butonu veya rozet olsa bile doğrudan en dıştan yakala!
      const slotItems = child.children;
      for (let s = 0; s < slotItems.length; s++) {
        const slotItem = slotItems[s];
        if (slotItem.classList && slotItem.classList.contains("x-media-placeholder")) continue;
        if (slotItem.getAttribute("data-x-media-state") === "revealed") continue;
        if (
          slotItem.matches(
            '[data-slot="embedded-tweet-frame"], .embedded-tweet, [data-testid="quoteTweet"], article'
          ) ||
          slotItem.querySelector(
            '[data-slot="embedded-tweet-frame"], .embedded-tweet, [data-testid="quoteTweet"], article'
          )
        ) {
          continue;
        }
        if (
          slotItem.matches('[role="radiogroup"], [data-testid="cardPoll"], [data-testid="birdwatch-pivot"]') ||
          slotItem.querySelector('[role="radiogroup"], [data-testid="cardPoll"], [data-testid="birdwatch-pivot"]')
        ) {
          continue;
        }
        if (hasVisualMediaSignature(slotItem, true)) {
          out.push(slotItem);
        }
      }
      continue;
    }

    if (isUnsafeAncestor(child)) {
      if (!child.matches(PROTECTED_LEAF_SELECTOR)) {
        collectArticleMediaBlocks(child, out);
      }
      continue;
    }

    if (hasVisualMediaSignature(child, true)) {
      out.push(child);
    }
  }
}

function collectTopDownBlocks() {
  const out = [];
  document.querySelectorAll("article").forEach((art) => {
    if (isOutsideFeedContext(art)) return;
    collectArticleMediaBlocks(art, out);
  });
  return out;
}

function collectShadowMediaHosts() {
  const hosts = [];
  const candidates = document.querySelectorAll(
    'article div[style*="aspect-ratio"], article div[style*="padding-bottom"], article div[class*="h-full"]'
  );
  candidates.forEach((el) => {
    if (el.shadowRoot) hosts.push(el);
  });
  return hosts;
}

function processTweets() {
  if (!isHidden) return;

  if (!document.documentElement.classList.contains("x-hide-media-active")) {
    document.documentElement.classList.add("x-hide-media-active");
  }

  const candidates = new Set([
    ...collectTopDownBlocks(),
    ...document.querySelectorAll(COMBINED_MEDIA_SELECTOR),
    ...collectShadowMediaHosts()
  ]);

  candidates.forEach((media) => {
    if (!media.isConnected) return;

    const existingStateHost = media.closest("[data-x-media-state]");
    if (existingStateHost) {
      if (existingStateHost.getAttribute("data-x-media-state") === "collapsed") {
        const boundary = getNearestScopeBoundary(existingStateHost);
        if (boundary) {
          syncCollapsedWrapper(existingStateHost, boundary, media);
        }
      }
      return;
    }

    if (isExcludedElement(media)) {
      if (!media.hasAttribute("data-x-media-ignore")) {
        media.setAttribute("data-x-media-ignore", "true");
      }
      return;
    }

    const boundary = getNearestScopeBoundary(media);
    if (!boundary || boundary.getAttribute("data-x-media-state") === "revealed") return;

    const wrapper = findMediaWrapper(media, boundary);
    if (!wrapper || wrapper === boundary || wrapper === document.body) return;

    const wrapperState = wrapper.getAttribute("data-x-media-state");
    if (wrapperState === "revealed") return;

    // Eğer daha önce daha içteki bir katman daraltıldıysa onu temizleyip en dış sarmalayıcıya yükselt
    wrapper.querySelectorAll('[data-x-media-state="collapsed"]').forEach((inner) => {
      if (inner !== wrapper) {
        inner.querySelectorAll(":scope > .x-media-placeholder").forEach((p) => p.remove());
        inner.removeAttribute("data-x-media-state");
      }
    });

    if (wrapperState === "collapsed") {
      syncCollapsedWrapper(wrapper, boundary, media);
      return;
    }

    wrapper.setAttribute("data-x-media-state", "collapsed");
    syncCollapsedWrapper(wrapper, boundary, media);
  });
}

const observer = new MutationObserver((mutations) => {
  if (!isHidden) return;
  for (let i = 0; i < mutations.length; i++) {
    const m = mutations[i];
    if (m.type === "attributes") {
      if (m.target && m.target.nodeType === 1 && !m.target.classList.contains("x-media-placeholder")) {
        scheduleProcess();
        return;
      }
      continue;
    }
    for (let j = 0; j < m.addedNodes.length; j++) {
      const node = m.addedNodes[j];
      if (node.nodeType === 1 && !node.classList.contains("x-media-placeholder")) {
        scheduleProcess();
        return;
      }
    }
  }
});

observer.observe(document.documentElement, {
  childList: true,
  subtree: true,
  attributes: true,
  attributeFilter: ["src", "srcset", "href"]
});

window.addEventListener("scroll", scheduleProcess, { passive: true });

setInterval(() => {
  if (isHidden && document.visibilityState === "visible") {
    scheduleProcess();
  }
}, 500);

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", scheduleProcess, { once: true });
} else {
  scheduleProcess();
}
