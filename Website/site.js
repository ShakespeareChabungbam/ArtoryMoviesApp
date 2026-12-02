const prefersReducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
const saveData = navigator.connection?.saveData === true;
const parallaxItems = [...document.querySelectorAll("[data-parallax]")];
let frameQueued = false;

document.documentElement.classList.add("js-reveal");
document.querySelectorAll("[data-year]").forEach((element) => { element.textContent = new Date().getFullYear(); });

const menuToggle = document.querySelector(".menu-toggle");
if (menuToggle) {
  menuToggle.addEventListener("click", () => {
    const open = menuToggle.getAttribute("aria-expanded") !== "true";
    menuToggle.setAttribute("aria-expanded", String(open));
    menuToggle.setAttribute("aria-label", open ? "Close menu" : "Open menu");
    document.body.classList.toggle("menu-open", open);
  });
  document.querySelectorAll(".main-nav a").forEach((link) => link.addEventListener("click", () => {
    document.body.classList.remove("menu-open");
    menuToggle.setAttribute("aria-expanded", "false");
    menuToggle.setAttribute("aria-label", "Open menu");
  }));
}

const currentPath = window.location.pathname.replace(/\/$/, "") || "/";
document.querySelectorAll(".main-nav a").forEach((link) => {
  if (link.pathname === currentPath) link.setAttribute("aria-current", "page");
});

const revealItems = document.querySelectorAll("[data-reveal]");
if ("IntersectionObserver" in window) {
  const revealObserver = new IntersectionObserver((entries, observer) => {
    entries.forEach((entry) => {
      if (!entry.isIntersecting) return;
      entry.target.classList.add("is-visible");
      observer.unobserve(entry.target);
    });
  }, { threshold: 0.12, rootMargin: "0px 0px -40px 0px" });
  revealItems.forEach((item) => revealObserver.observe(item));
} else {
  revealItems.forEach((item) => item.classList.add("is-visible"));
}

function updateScrollEffects() {
  frameQueued = false;
  const height = window.innerHeight || 1;
  document.querySelector(".site-header")?.classList.toggle("is-scrolled", window.scrollY > 32);
  const scrollable = document.documentElement.scrollHeight - height;
  const progress = scrollable > 0 ? window.scrollY / scrollable : 0;
  const progressBar = document.querySelector(".scroll-progress");
  if (progressBar) progressBar.style.transform = `scaleX(${progress})`;
  if (prefersReducedMotion.matches) return;
  const values = parallaxItems.map((item) => {
    const rect = item.getBoundingClientRect();
    const speed = Number(item.dataset.parallax) || 0;
    const offset = (rect.top + rect.height / 2 - height / 2) * speed;
    return [item, Math.max(-90, Math.min(90, offset))];
  });
  values.forEach(([item, offset]) => item.style.setProperty("--parallax-offset", `${offset}px`));
}

function requestScrollEffects() {
  if (frameQueued) return;
  frameQueued = true;
  window.requestAnimationFrame(updateScrollEffects);
}

window.addEventListener("scroll", requestScrollEffects, { passive: true });
window.addEventListener("resize", requestScrollEffects, { passive: true });
requestScrollEffects();

const videos = [...document.querySelectorAll("video[data-showreel]")];
const videoButtons = [...document.querySelectorAll("[data-video-toggle]")];
const isVideoActive = new WeakSet();

function loadAndPlay(video, play) {
  const source = video.querySelector("source[data-src]");
  if (source && !source.src) {
    source.src = source.dataset.src;
    video.load();
  }
  if (play) video.play().catch(() => {});
}

function setVideoButton(video) {
  const button = video.parentElement.querySelector("[data-video-toggle]")
    || video.closest(".hero")?.querySelector("[data-video-toggle]")
    || video.closest(".app-story-video")?.querySelector("[data-video-toggle]");
  if (!button) return;
  const paused = video.paused;
  button.setAttribute("aria-pressed", String(!paused));
  button.setAttribute("aria-label", paused ? "Play cinematic preview" : "Pause cinematic background");
  button.querySelector(".reel-toggle-icon").textContent = paused ? "▶" : "Ⅱ";
  button.querySelector(".reel-toggle-copy").textContent = paused ? "Play the scene" : "Pause the scene";
}

videos.forEach((video) => {
  video.addEventListener("play", () => setVideoButton(video));
  video.addEventListener("pause", () => setVideoButton(video));
});

videoButtons.forEach((button) => button.addEventListener("click", () => {
  const video = button.closest(".reel-video-wrap")?.querySelector("video[data-showreel]")
    || button.closest(".hero")?.querySelector("video[data-showreel]")
    || button.closest(".app-story-video")?.querySelector("video[data-showreel]");
  if (!video) return;
  if (video.paused) loadAndPlay(video, true);
  else video.pause();
}));

if ("IntersectionObserver" in window && !prefersReducedMotion.matches && !saveData) {
  const videoObserver = new IntersectionObserver((entries) => {
    entries.forEach((entry) => {
      const video = entry.target;
      if (entry.isIntersecting) {
        if (!isVideoActive.has(video)) {
          isVideoActive.add(video);
          loadAndPlay(video, true);
        }
      } else if (!video.paused) video.pause();
    });
  }, { rootMargin: "120px 0px", threshold: 0.1 });
  videos.forEach((video) => videoObserver.observe(video));
}

document.querySelectorAll("[data-drag-rail]").forEach((rail) => {
  let startX = 0;
  let startScroll = 0;
  let dragging = false;
  rail.addEventListener("pointerdown", (event) => {
    if (event.pointerType === "touch") return;
    dragging = true;
    startX = event.clientX;
    startScroll = rail.scrollLeft;
    rail.classList.add("is-dragging");
    rail.setPointerCapture(event.pointerId);
  });
  rail.addEventListener("pointermove", (event) => {
    if (dragging) rail.scrollLeft = startScroll - (event.clientX - startX);
  });
  const stop = () => { dragging = false; rail.classList.remove("is-dragging"); };
  rail.addEventListener("pointerup", stop);
  rail.addEventListener("pointercancel", stop);
});
