import { initializeApp } from "https://www.gstatic.com/firebasejs/11.6.0/firebase-app.js";
import { getAuth, GoogleAuthProvider, onAuthStateChanged, signInWithPopup, signOut } from "https://www.gstatic.com/firebasejs/11.6.0/firebase-auth.js";
import { getFirestore, collection, getDocs, orderBy, query } from "https://www.gstatic.com/firebasejs/11.6.0/firebase-firestore.js";
import { firebaseConfig } from "/firebase-config.js";

const message = document.querySelector("#admin-message");
const signInButton = document.querySelector("#admin-sign-in");
const account = document.querySelector("#admin-account");
const table = document.querySelector("#table-scroll");
const rows = document.querySelector("#enrollment-rows");
const count = document.querySelector("#record-count");
const configured = Boolean(firebaseConfig.apiKey && firebaseConfig.authDomain && firebaseConfig.projectId && firebaseConfig.appId);
let auth;
let db;

function displayDate(value) {
  if (!value || typeof value.toDate !== "function") return "—";
  return new Intl.DateTimeFormat(undefined, { dateStyle: "medium" }).format(value.toDate());
}

function addCell(row, content) {
  const cell = document.createElement("td");
  cell.textContent = content || "—";
  row.append(cell);
  return cell;
}

async function loadEnrollments() {
  message.textContent = "Loading account list…";
  rows.replaceChildren();
  try {
    const snapshot = await getDocs(query(collection(db, "enrollments"), orderBy("enrolledAt", "desc")));
    snapshot.forEach((item) => {
      const profile = item.data();
      const row = document.createElement("tr");
      const accountCell = document.createElement("td");
      const accountWrap = document.createElement("div");
      accountWrap.className = "account-cell";
      if (profile.photoURL) {
        const image = document.createElement("img");
        image.className = "account-photo";
        image.src = profile.photoURL;
        image.alt = "";
        image.referrerPolicy = "no-referrer";
        accountWrap.append(image);
      }
      const name = document.createElement("span");
      name.textContent = profile.name || "Google account";
      accountWrap.append(name);
      accountCell.append(accountWrap);
      row.append(accountCell);
      addCell(row, profile.email);
      addCell(row, displayDate(profile.enrolledAt));
      addCell(row, displayDate(profile.lastSignInAt));
      rows.append(row);
    });
    count.textContent = `${snapshot.size} ${snapshot.size === 1 ? "record" : "records"}`;
    message.textContent = snapshot.empty ? "No enrollments yet." : "Account list loaded.";
    table.hidden = false;
  } catch {
    message.textContent = "This Google account is not authorized to view the enrollment list. Ask the publisher to add your account to the admin access rules.";
    table.hidden = true;
  }
}

if (!configured) {
  message.textContent = "Firebase setup is required before the admin console can be used.";
  signInButton.hidden = true;
} else {
  try {
    const app = initializeApp(firebaseConfig);
    auth = getAuth(app);
    db = getFirestore(app);
    onAuthStateChanged(auth, async (user) => {
      if (!user) {
        account.hidden = true;
        signInButton.hidden = false;
        table.hidden = true;
        message.textContent = "Sign in with an authorized Google account to continue.";
        return;
      }
      document.querySelector("#admin-email").textContent = user.email || "Signed in";
      account.hidden = false;
      signInButton.hidden = true;
      await loadEnrollments();
    });
  } catch {
    message.textContent = "Firebase could not be initialized. Check the web app configuration.";
    signInButton.hidden = true;
  }
}

signInButton.addEventListener("click", async () => {
  if (!auth) return;
  signInButton.disabled = true;
  try {
    await signInWithPopup(auth, new GoogleAuthProvider());
  } catch {
    message.textContent = "Sign-in did not complete. Please try again.";
  } finally {
    signInButton.disabled = false;
  }
});

document.querySelector("#admin-sign-out").addEventListener("click", () => {
  if (auth) signOut(auth).catch(() => { message.textContent = "Sign-out could not be completed."; });
});
