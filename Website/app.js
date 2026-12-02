import { initializeApp } from "https://www.gstatic.com/firebasejs/11.6.0/firebase-app.js";
import { getAuth, GoogleAuthProvider, signInWithPopup } from "https://www.gstatic.com/firebasejs/11.6.0/firebase-auth.js";
import { getFirestore, doc, getDoc, serverTimestamp, setDoc, updateDoc } from "https://www.gstatic.com/firebasejs/11.6.0/firebase-firestore.js";
import { firebaseConfig } from "/firebase-config.js";

const $ = (selector) => document.querySelector(selector);
const dialog = $("#consent-dialog");
const consent = $("#consent-checkbox");
const signInButton = $("#google-sign-in");
const status = $("#download-status");
const results = $("#download-results");
const githubReleases = "https://github.com/ShakespeareChabungbam/ArtoryMoviesApp/releases";
const githubApiReleases = "https://api.github.com/repos/ShakespeareChabungbam/ArtoryMoviesApp/releases?per_page=50";
const downloadManifestUrl = "/downloads/manifest.json";
const platformNames = {
  android: "Android", windows: "Windows", macos: "macOS", ios: "iPhone & iPad",
};
const matchesAsset = {
  android: (name) => /\.apk$/i.test(name),
  windows: (name) => /windows.*\.zip$/i.test(name),
  macos: (name) => /\.dmg$/i.test(name),
};

let auth;
let db;
let selectedPlatform = "android";
let releaseListPromise;
let downloadManifestPromise;

function isFirebaseConfigured() {
  return Boolean(firebaseConfig.apiKey && firebaseConfig.authDomain && firebaseConfig.projectId && firebaseConfig.appId);
}

function showConsent() {
  $("#dialog-error").textContent = "";
  consent.checked = false;
  signInButton.disabled = true;
  if (!dialog.open) dialog.showModal();
}

function makeLink(label, href, detail) {
  const row = document.createElement("div");
  row.className = "download-result";
  const info = document.createElement("div");
  const title = document.createElement("strong");
  title.textContent = label;
  info.append(title);
  if (detail) {
    const note = document.createElement("small");
    note.textContent = detail;
    info.append(note);
  }
  const link = document.createElement("a");
  link.href = href;
  link.download = label;
  link.textContent = `Download ${label} ↗`;
  row.append(info, link);
  return row;
}

async function getDownloadManifest() {
  if (!downloadManifestPromise) {
    downloadManifestPromise = fetch(downloadManifestUrl, { cache: "no-store" })
      .then((response) => response.ok ? response.json() : {})
      .catch(() => ({}));
  }
  return downloadManifestPromise;
}

function getHostedAsset(manifest, platform) {
  const asset = manifest?.[platform];
  if (!asset || typeof asset.name !== "string" || typeof asset.url !== "string") return null;
  const url = new URL(asset.url, window.location.origin);
  if (url.origin !== window.location.origin || !url.pathname.startsWith("/downloads/")) return null;
  return { ...asset, url: url.href };
}

function getReleaseAsset(releases, platform) {
  if (!matchesAsset[platform]) return null;
  return releases
    .filter((release) => !release.draft && !release.prerelease)
    .flatMap((release) => (release.assets || [])
      .filter((asset) => matchesAsset[platform](asset.name))
      .map((asset) => ({
        ...asset,
        url: asset.browser_download_url,
        publishedAt: release.published_at,
      })))
    .sort((first, second) => Date.parse(second.publishedAt) - Date.parse(first.publishedAt))[0] || null;
}

function showReleasePage(platformName) {
  status.textContent = `The ${platformName} package has not been published yet.`;
  results.replaceChildren(makeLink("View all Artory releases", githubReleases, "Check again for a newly published build."));
  results.hidden = false;
  results.scrollIntoView({ behavior: "smooth", block: "nearest" });
}

async function getReleases() {
  if (!releaseListPromise) {
    releaseListPromise = fetch(githubApiReleases, {
      headers: { Accept: "application/vnd.github+json" },
    }).then((response) => {
      if (!response.ok) throw new Error("Release list is temporarily unavailable.");
      return response.json();
    }).catch((error) => {
      releaseListPromise = null;
      throw error;
    });
  }
  return releaseListPromise;
}

async function showDownloads(platform) {
  selectedPlatform = platform || selectedPlatform;
  const platformName = platformNames[selectedPlatform] || "your device";
  if (!matchesAsset[selectedPlatform]) {
    status.textContent = "Artory for iPhone and iPad isn’t available yet. We’re working on iOS and iPadOS versions.";
    results.replaceChildren();
    results.hidden = true;
    return;
  }
  status.textContent = `Looking for the latest ${platformName} build…`;
  results.replaceChildren();
  results.hidden = true;
  const [manifestResult, releaseResult] = await Promise.allSettled([getDownloadManifest(), getReleases()]);
  const manifest = manifestResult.status === "fulfilled" ? manifestResult.value : {};
  const localAsset = getHostedAsset(manifest, selectedPlatform);
  const releaseAsset = releaseResult.status === "fulfilled"
    ? getReleaseAsset(releaseResult.value, selectedPlatform)
    : null;
  const releaseIsNewer = releaseAsset && (!localAsset
    || Date.parse(releaseAsset.publishedAt) > Date.parse(localAsset.builtAt || "1970-01-01T00:00:00Z"));
  const asset = releaseIsNewer ? releaseAsset : localAsset || releaseAsset;

  if (!asset) {
    if (releaseResult.status === "rejected") {
      status.textContent = `${platformName} availability could not be checked just now. Please try again.`;
      results.append(makeLink("View all Artory releases", githubReleases, "Check again for a newly published build."));
    } else {
      showReleasePage(platformName);
    }
    results.hidden = false;
    results.scrollIntoView({ behavior: "smooth", block: "nearest" });
    return;
  }

  const downloadDetails = {
    android: "Android phones and tablets · APK · Open the file to install",
    windows: "Windows 10 and 11 · ZIP · Extract, then run artory_movies.exe",
    macos: "Mac · DMG · Open the image and drag Artory Movies to Applications",
  };
  results.append(makeLink(asset.name, asset.url, downloadDetails[selectedPlatform]));
  status.textContent = `Your ${platformName} download is starting. If it doesn’t, use the direct link below.`;
  results.hidden = false;
  window.location.assign(asset.url);
  results.scrollIntoView({ behavior: "smooth", block: "nearest" });
}

async function refreshAvailability() {
  const [manifestResult, releaseResult] = await Promise.allSettled([getDownloadManifest(), getReleases()]);
  const manifest = manifestResult.status === "fulfilled" ? manifestResult.value : {};
  const releases = releaseResult.status === "fulfilled" ? releaseResult.value : [];

  document.querySelectorAll("[data-platform-state]").forEach((element) => {
    const platform = element.dataset.platformState;
    if (platform === "ios") {
      element.textContent = "In development";
      element.dataset.availability = "upcoming";
      return;
    }
    const localAsset = getHostedAsset(manifest, platform);
    const releaseAsset = getReleaseAsset(releases, platform);
    if (localAsset || releaseAsset) {
      element.textContent = "Available now";
      element.dataset.availability = "available";
    } else if (releaseResult.status === "rejected") {
      element.textContent = "Check releases";
      element.dataset.availability = "unknown";
    } else {
      element.textContent = "In preparation";
      element.dataset.availability = "upcoming";
    }
  });
}

async function saveEnrollment(user, consentGiven = false) {
  const enrollment = doc(db, "enrollments", user.uid);
  const existing = await getDoc(enrollment);
  if (existing.exists()) {
    await updateDoc(enrollment, { lastSignInAt: serverTimestamp() });
    return;
  }
  if (!consentGiven) throw new Error("Please review the enrollment notice before continuing.");
  await setDoc(enrollment, {
    uid: user.uid,
    name: user.displayName || "",
    email: user.email || "",
    photoURL: user.photoURL || "",
    consentedAt: serverTimestamp(),
    enrolledAt: serverTimestamp(),
    lastSignInAt: serverTimestamp(),
  });
}

function startEnrollment() {
  if (!isFirebaseConfigured() || !auth || !db) {
    status.textContent = "Google sign-in is being set up. Please try again soon.";
    return;
  }
  showConsent();
}

if (isFirebaseConfigured()) {
  try {
    const app = initializeApp(firebaseConfig);
    auth = getAuth(app);
    db = getFirestore(app);
  } catch {
    status.textContent = "Sign-in is temporarily unavailable. Please try again later.";
  }
} else {
  status.textContent = "Google sign-in setup is required before downloads can be accessed.";
}

consent.addEventListener("change", () => { signInButton.disabled = !consent.checked; });
signInButton.addEventListener("click", async () => {
  if (!consent.checked || !auth) return;
  signInButton.disabled = true;
  signInButton.setAttribute("aria-busy", "true");
  $("#dialog-error").textContent = "";
  try {
    const provider = new GoogleAuthProvider();
    provider.setCustomParameters({ prompt: "select_account" });
    const { user } = await signInWithPopup(auth, provider);
    await saveEnrollment(user, true);
    dialog.close();
    await showDownloads(selectedPlatform);
  } catch (error) {
    const message = error?.code === "auth/popup-blocked"
      ? "Your browser blocked Google sign-in. Allow pop-ups for this site, then press Continue with Google again. If you opened this page inside another app, open it in your browser first."
      : error?.code === "auth/network-request-failed"
        ? "Google sign-in couldn’t connect. Check your connection and try again."
        : error?.code === "auth/popup-closed-by-user"
      ? "Sign-in was closed before it finished."
      : error?.code === "auth/operation-not-allowed" || error?.code === "auth/configuration-not-found"
        ? "Google sign-in still needs to be enabled for this Firebase project. No enrollment was saved."
        : error?.code === "auth/unauthorized-domain"
          ? "This site needs to be added to Firebase Authentication’s authorized domains."
          : error?.message === "Please review the enrollment notice before continuing."
            ? error.message
            : "We couldn’t save your enrollment. Please try again in a moment.";
    $("#dialog-error").textContent = message;
    signInButton.disabled = !consent.checked;
  } finally {
    signInButton.removeAttribute("aria-busy");
  }
});

document.querySelectorAll(".download-trigger").forEach((button) => button.addEventListener("click", startEnrollment));
document.querySelectorAll(".platform-card, .download-device").forEach((button) => button.addEventListener("click", () => {
  selectedPlatform = button.dataset.platform;
  if (button.matches(".platform-card")) {
    document.querySelector("#download")?.scrollIntoView({ behavior: "smooth" });
  }
  if (selectedPlatform === "ios") {
    status.textContent = "Artory for iPhone and iPad isn’t available yet. We’re working on iOS and iPadOS versions.";
    results.replaceChildren();
    results.hidden = true;
    return;
  }
  const platformState = button.querySelector(`[data-platform-state="${selectedPlatform}"]`);
  if (platformState?.dataset.availability === "upcoming") {
    showReleasePage(platformNames[selectedPlatform]);
    return;
  }
  startEnrollment();
}));
refreshAvailability();
