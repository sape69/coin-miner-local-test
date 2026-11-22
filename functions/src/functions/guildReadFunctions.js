"use strict";

// ============================================================
// 🐱 STELLURIINI - GUILD READ FUNCTIONS
// ============================================================
// Callable:
// - getGuildData
// Returns Guild information, members, roles, activity, bonus, invite code.
// Authenticated users only; server-side reads.
// ============================================================

const {
  onCall,
  HttpsError,
} = require("firebase-functions/v2/https");


const {
  db,
  auth,
} = require("../firebase/firebase");


const {
  getGuildActivity,
  GUILD_ACTIVE_WINDOW_MS,
} = require("../services/guildActivityService");


function requireAuthenticatedUid(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Kirjautuminen vaaditaan.");
  }
  return request.auth.uid;
}


function validateUid(uid) {
  if (
    typeof uid !== "string" ||
    !uid.trim() ||
    uid.trim().length > 128 ||
    !/^[A-Za-z0-9._-]+$/.test(uid.trim())
  ) {
    throw new HttpsError("invalid-argument", "Virheellinen käyttäjätunniste.");
  }
  return uid.trim();
}


function getUserRef(uid) {
  return db.collection("users").doc(validateUid(uid));
}


function getGuildRef(guildId) {
  return db.collection("guilds").doc(guildId);
}


// Profile names take priority. Firebase Auth displayName is used as an
// additional fallback before the generated Miner + UID name.
function getMemberDisplayName(userData, authDisplayName, uid) {
  const username = typeof userData.username === "string"
    ? userData.username.trim()
    : "";
  const displayName = typeof userData.displayName === "string"
    ? userData.displayName.trim()
    : "";
  const trustedAuthName = typeof authDisplayName === "string"
    ? authDisplayName.trim()
    : "";

  if (username) return username;
  if (displayName) return displayName;
  if (trustedAuthName) return trustedAuthName;
  return `Miner ${uid.substring(0, 6)}`;
}


async function buildGuildMemberList(guildId, membersSnapshot) {
  const now = Date.now();
  const activeThreshold = now - GUILD_ACTIVE_WINDOW_MS;
  const memberDocuments = membersSnapshot.docs || [];

  const memberDataList = await Promise.all(
    memberDocuments.map(async (memberDocument) => {
      const memberData = memberDocument.data() || {};
      const uid = memberDocument.id;
      let userData = {};
      let authDisplayName = "";

      // Fetch Firestore profile and Auth profile concurrently.
      const [profileResult, authResult] = await Promise.allSettled([
        getUserRef(uid).get(),
        auth.getUser(uid),
      ]);

      if (profileResult.status === "fulfilled") {
        const userSnapshot = profileResult.value;
        if (userSnapshot.exists) userData = userSnapshot.data() || {};
      } else {
        console.error("Guild member profile read failed:", uid, profileResult.reason);
      }

      if (authResult.status === "fulfilled") {
        authDisplayName = authResult.value.displayName || "";
      } else {
        // A missing Auth display name is normal; do not fail the Guild read.
        console.warn("Guild member Auth displayName unavailable:", uid);
      }

      const lastActiveAt = memberData.lastActiveAt || null;
      let lastActiveAtMs = 0;
      if (lastActiveAt && typeof lastActiveAt.toMillis === "function") {
        lastActiveAtMs = lastActiveAt.toMillis();
      }
      const isActive = lastActiveAtMs >= activeThreshold;

      return {
        uid,
        username: getMemberDisplayName(userData, authDisplayName, uid),
        role: memberData.role || "member",
        joinedAt: memberData.joinedAt || null,
        lastActiveAt,
        active: isActive,
      };
    }),
  );


  // Leader first, then active members, then username.
  memberDataList.sort((a, b) => {
    if (a.role === "leader" && b.role !== "leader") return -1;
    if (b.role === "leader" && a.role !== "leader") return 1;
    if (a.active !== b.active) return a.active ? -1 : 1;
    return a.username.localeCompare(b.username);
  });


  return memberDataList;
}


const getGuildData = onCall(
  { region: "us-central1" },
  async (request) => {
    try {
      const uid = requireAuthenticatedUid(request);
      const userRef = getUserRef(uid);
      const userSnapshot = await userRef.get();
      if (!userSnapshot.exists) {
        throw new HttpsError("not-found", "Käyttäjäprofiilia ei löytynyt.");
      }
      const userData = userSnapshot.data() || {};
      const guildId = userData.guildId;

      if (typeof guildId !== "string" || !guildId.trim()) {
        return {
          success: true,
          inGuild: false,
          guild: null,
          members: [],
          activeMembers: 0,
          totalMembers: 0,
          bonusPercent: 0,
          message: "Et kuulu vielä Guildiin.",
        };
      }

      const cleanGuildId = guildId.trim();
      const guildRef = getGuildRef(cleanGuildId);
      const guildSnapshot = await guildRef.get();
      if (!guildSnapshot.exists) {
        throw new HttpsError("not-found", "Guildia ei löytynyt.");
      }
      const guildData = guildSnapshot.data() || {};
      const membersSnapshot = await guildRef.collection("members").get();
      const activity = await getGuildActivity(cleanGuildId);
      if (!activity.success) {
        throw new HttpsError("internal", "Guildin aktiivisuuden tarkistaminen epäonnistui.");
      }

      const members = await buildGuildMemberList(cleanGuildId, membersSnapshot);
      const currentMember = members.find((member) => member.uid === uid);
      if (!currentMember) {
        throw new HttpsError(
          "failed-precondition",
          "Guild-jäsenyyttä ei löytynyt. Päivitä käyttäjäprofiilisi.",
        );
      }

      return {
        success: true,
        inGuild: true,
        guild: {
          id: cleanGuildId,
          name: guildData.name || "Guild",
          leaderUid: guildData.leaderUid || "",
          inviteCode: guildData.inviteCode || "",
          memberCount: members.length,
          maxMembers: 20,
          createdAt: guildData.createdAt || null,
          updatedAt: guildData.updatedAt || null,
        },
        members,
        activeMembers: activity.activeMembers,
        totalMembers: activity.totalMembers,
        bonusPercent: activity.bonusPercent,
        activeWindowMinutes: GUILD_ACTIVE_WINDOW_MS / 60000,
        currentUserRole: currentMember.role,
        checkedAt: activity.checkedAt,
        message: "Guild tiedot haettu onnistuneesti.",
      };
    } catch (error) {
      console.error("getGuildData error:", error);
      if (error instanceof HttpsError) throw error;
      throw new HttpsError("internal", "Guildin tietojen hakeminen epäonnistui.");
    }
  },
);


module.exports = {
  getGuildData,
};
