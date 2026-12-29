(() => {
  const REPO_API = "https://api.github.com/repos/jinsu-2005/tower-to-galaxy-android-game/releases/latest";

  // Mobile nav toggle
  const navToggle = document.querySelector(".nav-toggle");
  const navLinks = document.getElementById("nav-links");
  if (navToggle && navLinks) {
    navToggle.addEventListener("click", () => {
      const isOpen = navLinks.classList.toggle("open");
      navToggle.setAttribute("aria-expanded", String(isOpen));
    });
    navLinks.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => {
        navLinks.classList.remove("open");
        navToggle.setAttribute("aria-expanded", "false");
      });
    });
  }

  // Trailer playback & mute controls
  const video = document.getElementById("trailer-video");
  const playBtn = document.getElementById("btn-play-toggle");
  const muteBtn = document.getElementById("btn-mute-toggle");
  if (video && playBtn && muteBtn) {
    const syncVideoUI = () => {
      playBtn.textContent = video.paused ? "Play" : "Pause";
      playBtn.setAttribute("aria-label", video.paused ? "Play trailer" : "Pause trailer");
      muteBtn.textContent = video.muted ? "Unmute Sound" : "Mute Sound";
      muteBtn.setAttribute("aria-label", video.muted ? "Unmute trailer" : "Mute trailer");
    };

    playBtn.addEventListener("click", () => {
      if (video.paused) {
        video.play().catch(() => {});
      } else {
        video.pause();
      }
      syncVideoUI();
    });

    muteBtn.addEventListener("click", () => {
      video.muted = !video.muted;
      if (!video.muted && video.paused) {
        video.play().catch(() => {});
      }
      syncVideoUI();
    });

    video.addEventListener("play", syncVideoUI);
    video.addEventListener("pause", syncVideoUI);
    syncVideoUI();
  }

  // Upgrade Download APK CTA when a signed GitHub Release APK exists
  fetch(REPO_API, { headers: { Accept: "application/vnd.github+json" } })
    .then((res) => (res.ok ? res.json() : null))
    .then((release) => {
      if (!release || !Array.isArray(release.assets)) return;
      const apkAsset = release.assets.find(
        (asset) => typeof asset.name === "string" && asset.name.toLowerCase().endsWith(".apk")
      );
      if (!apkAsset || !apkAsset.browser_download_url) return;

      const sizeMB = (apkAsset.size / (1024 * 1024)).toFixed(1);
      const tag = release.tag_name || "v1.0.0";

      document.querySelectorAll("[data-download-link]").forEach((el) => {
        el.setAttribute("href", apkAsset.browser_download_url);
      });
      document.querySelectorAll("[data-download-label]").forEach((el) => {
        el.textContent = `Download ${tag} (${sizeMB} MB)`;
      });
      const meta = document.getElementById("release-meta");
      if (meta) {
        meta.textContent = `${tag} • ${sizeMB} MB ARM64 APK • Free, Offline & GPL-3.0`;
      }
    })
    .catch(() => {
      // Graceful fallback keeps the default Releases link intact
    });

  // Interactive Screenshot Lightbox
  const shots = Array.from(document.querySelectorAll(".shot"));
  const lightbox = document.getElementById("lightbox");
  const lbImg = document.getElementById("lb-img");
  const lbCaption = document.getElementById("lb-caption");
  const lbClose = document.getElementById("lb-close");
  const lbPrev = document.getElementById("lb-prev");
  const lbNext = document.getElementById("lb-next");

  let activeIndex = -1;

  const showShot = (idx) => {
    if (!lightbox || !lbImg || !lbCaption || shots.length === 0) return;
    activeIndex = (idx + shots.length) % shots.length;
    const btn = shots[activeIndex];
    const img = btn.querySelector("img");
    if (!img) return;
    lbImg.src = img.getAttribute("src") || "";
    lbImg.alt = img.getAttribute("alt") || "";
    lbCaption.textContent = btn.getAttribute("data-caption") || "";
    lightbox.hidden = false;
    document.body.style.overflow = "hidden";
  };

  const closeLightbox = () => {
    if (!lightbox) return;
    lightbox.hidden = true;
    document.body.style.overflow = "";
    activeIndex = -1;
  };

  shots.forEach((btn, idx) => {
    btn.addEventListener("click", () => showShot(idx));
  });

  if (lbClose) lbClose.addEventListener("click", closeLightbox);
  if (lbPrev) lbPrev.addEventListener("click", () => showShot(activeIndex - 1));
  if (lbNext) lbNext.addEventListener("click", () => showShot(activeIndex + 1));
  if (lightbox) {
    lightbox.addEventListener("click", (e) => {
      if (e.target === lightbox) closeLightbox();
    });
  }

  document.addEventListener("keydown", (e) => {
    if (!lightbox || lightbox.hidden) return;
    if (e.key === "Escape") closeLightbox();
    else if (e.key === "ArrowLeft") showShot(activeIndex - 1);
    else if (e.key === "ArrowRight") showShot(activeIndex + 1);
  });
})();
