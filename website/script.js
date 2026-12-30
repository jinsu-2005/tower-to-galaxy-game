(() => {
  const REPO_API = "https://api.github.com/repos/jinsu-2005/tower-to-galaxy-game/releases/latest";
  const MS_STORE_URL = "https://apps.microsoft.com/detail/9NX315PCD798";

  // Keep Microsoft Store buttons synced
  if (MS_STORE_URL) {
    document.querySelectorAll("[data-ms-store]").forEach((el) => {
      el.setAttribute("href", MS_STORE_URL);
    });
    const msKicker = document.getElementById("ms-store-kicker");
    if (msKicker) msKicker.textContent = "Get it from";
  }

  // Video playback & sound toggle
  const video = document.getElementById("trailer-video");
  const playBtn = document.getElementById("btn-play-toggle");
  const muteBtn = document.getElementById("btn-mute-toggle");
  if (video && playBtn && muteBtn) {
    const syncVideo = () => {
      playBtn.textContent = video.paused ? "Play" : "Pause";
      playBtn.setAttribute("aria-label", video.paused ? "Play video" : "Pause video");
      muteBtn.textContent = video.muted ? "Sound Off" : "Sound On";
      muteBtn.setAttribute("aria-label", video.muted ? "Unmute video" : "Mute video");
    };

    playBtn.addEventListener("click", () => {
      if (video.paused) video.play().catch(() => {});
      else video.pause();
      syncVideo();
    });

    muteBtn.addEventListener("click", () => {
      video.muted = !video.muted;
      if (!video.muted && video.paused) video.play().catch(() => {});
      syncVideo();
    });

    video.addEventListener("play", syncVideo);
    video.addEventListener("pause", syncVideo);
    syncVideo();
  }

  // Keep direct download links synced automatically whenever a newer release ships
  fetch(REPO_API, { headers: { Accept: "application/vnd.github+json" } })
    .then((res) => (res.ok ? res.json() : null))
    .then((release) => {
      if (!release || !Array.isArray(release.assets)) return;
      const tag = release.tag_name || "v2.0.0";

      const winSetup = release.assets.find((a) => /setup\.exe$/i.test(a.name || ""));
      const winPortable = release.assets.find((a) => /portable.*\.zip$/i.test(a.name || ""));
      const androidArm64 =
        release.assets.find((a) => /arm64\.apk$/i.test(a.name || "")) ||
        release.assets.find((a) => /\.apk$/i.test(a.name || ""));
      const androidUniversal = release.assets.find((a) => /(release|universal)\.apk$/i.test(a.name || ""));

      if (winSetup && winSetup.browser_download_url) {
        const mb = Math.round(winSetup.size / (1024 * 1024));
        document.querySelectorAll("[data-win-installer]").forEach((el) => {
          el.setAttribute("href", winSetup.browser_download_url);
        });
        document.querySelectorAll("[data-win-label]").forEach((el) => {
          el.textContent = `Windows Installer (${mb} MB)`;
        });
      }

      if (winPortable && winPortable.browser_download_url) {
        const mb = Math.round(winPortable.size / (1024 * 1024));
        document.querySelectorAll("[data-win-portable]").forEach((el) => {
          el.setAttribute("href", winPortable.browser_download_url);
        });
        document.querySelectorAll("[data-portable-label]").forEach((el) => {
          el.textContent = `Portable ZIP (${mb} MB)`;
        });
      }

      if (release.zipball_url) {
        document.querySelectorAll("[data-source-zip]").forEach((el) => {
          el.setAttribute("href", `https://github.com/jinsu-2005/tower-to-galaxy-game/archive/refs/tags/${tag}.zip`);
        });
      }

      if (androidArm64 && androidArm64.browser_download_url) {
        const mb = Math.round(androidArm64.size / (1024 * 1024));
        document.querySelectorAll("[data-android-apk]").forEach((el) => {
          el.setAttribute("href", androidArm64.browser_download_url);
        });
        document.querySelectorAll("[data-android-label]").forEach((el) => {
          el.textContent = `Android APK (${mb} MB)`;
        });
      }

      if (androidUniversal && androidUniversal.browser_download_url) {
        const mb = Math.round(androidUniversal.size / (1024 * 1024));
        document.querySelectorAll("[data-android-universal]").forEach((el) => {
          el.setAttribute("href", androidUniversal.browser_download_url);
          el.textContent = `Android Universal (${mb} MB)`;
        });
        document.querySelectorAll("[data-android-universal-short]").forEach((el) => {
          el.setAttribute("href", androidUniversal.browser_download_url);
        });
      }

      const meta = document.getElementById("release-meta");
      if (meta) meta.textContent = `${tag} · Offline · Free`;
    })
    .catch(() => {});

  // Lightbox with keyboard + touch swipe support + live counter
  const shots = Array.from(document.querySelectorAll(".shot"));
  const lightbox = document.getElementById("lightbox");
  const lbImg = document.getElementById("lb-img");
  const lbCaption = document.getElementById("lb-caption");
  const lbCount = document.getElementById("lb-count");
  const lbClose = document.getElementById("lb-close");
  const lbPrev = document.getElementById("lb-prev");
  const lbNext = document.getElementById("lb-next");

  let activeIdx = -1;
  let touchStartX = 0;

  const openShot = (idx) => {
    if (!lightbox || !lbImg || !lbCaption || shots.length === 0) return;
    activeIdx = (idx + shots.length) % shots.length;
    const btn = shots[activeIdx];
    const img = btn.querySelector("img");
    if (!img) return;
    lbImg.src = img.getAttribute("src") || "";
    lbImg.alt = img.getAttribute("alt") || "";
    lbCaption.textContent = btn.getAttribute("data-caption") || "";
    if (lbCount) lbCount.textContent = `${activeIdx + 1} / ${shots.length}`;
    lightbox.hidden = false;
    document.body.style.overflow = "hidden";
  };

  const closeBox = () => {
    if (!lightbox) return;
    lightbox.hidden = true;
    document.body.style.overflow = "";
    activeIdx = -1;
  };

  shots.forEach((btn, idx) => btn.addEventListener("click", () => openShot(idx)));
  if (lbClose) lbClose.addEventListener("click", closeBox);
  if (lbPrev) lbPrev.addEventListener("click", () => openShot(activeIdx - 1));
  if (lbNext) lbNext.addEventListener("click", () => openShot(activeIdx + 1));
  if (lightbox) {
    lightbox.addEventListener("click", (e) => {
      if (e.target === lightbox) closeBox();
    });
    lightbox.addEventListener("touchstart", (e) => {
      touchStartX = e.changedTouches[0].clientX;
    }, { passive: true });
    lightbox.addEventListener("touchend", (e) => {
      const dx = e.changedTouches[0].clientX - touchStartX;
      if (Math.abs(dx) > 48) openShot(activeIdx + (dx < 0 ? 1 : -1));
    }, { passive: true });
  }

  document.addEventListener("keydown", (e) => {
    if (!lightbox || lightbox.hidden) return;
    if (e.key === "Escape") closeBox();
    else if (e.key === "ArrowLeft") openShot(activeIdx - 1);
    else if (e.key === "ArrowRight") openShot(activeIdx + 1);
  });
})();
