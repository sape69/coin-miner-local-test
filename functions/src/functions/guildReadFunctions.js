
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
  isGuildMemberActive,
  GUILD_ACTIVE_WINDOW_MS,
} = require("../services/guildActivityService");

// ============================================================
// AUTHENTICATION
// ============================================================

function requireAuthenticatedUid(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Kirjautuminen vaaditaan.");
  }

  return request.auth.uid;
}

// ============================================================
// VALIDATION
// ============================================================

function validateUid(uid) {
  if (
    typeof uid !== "string" ||
    !uid.trim() ||
    uid.trim().length > 128 ||
    !/^[A-Za-z0-9._-]+$/.test(uid.trim())
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Virheellinen käyttäjätunniste."
    );
  }

  return uid.trim();
}

// ============================================================
// REFERENCES
// ============================================================

function getUserRef(uid) {
  return db.collection("users").doc(validateUid(uid));
}

function getGuildRef(guildId) {
  return db.collection("guilds").doc(guildId);
}

// ============================================================
// MEMBER DISPLAY NAME
// ============================================================

function getMemberDisplayName(userData, authDisplayName, uid) {
  const username =
    typeof userData.username === "string"
      ? userData.username.trim()
      : "";

  const displayName =
    typeof userData.displayName === "string"
      ? userData.displayName.trim()
      : "";

  const trustedAuthName =
    typeof authDisplayName === "string"
      ? authDisplayName.trim()
      : "";

  if (username) return username;
  if (displayName) return displayName;
  if (trustedAuthName) return trustedAuthName;

  return `Miner ${uid.substring(0, 6)}`;
}

// ============================================================
// BUILD MEMBER LIST
// ============================================================
//
// IMPORTANT:
// Member-card activity now uses the SAME server-side
// activity check as the Guild active-member counter.
//
// Active means:
// 1. Verified activity within the configured active window, OR
// 2. A currently running mining cycle.
//
// ============================================================

async function buildGuildMemberList(
  guildId,
  membersSnapshot,
  referenceNowMs = Date.now()
) {
  const memberDocuments = membersSnapshot.docs || [];

  const memberDataList = await Promise.all(
    memberDocuments.map(async (memberDocument) => {
      const memberData = memberDocument.data() || {};
      const uid = memberDocument.id;

      let userData = {};
      let authDisplayName = "";

      const [profileResult, authResult] = await Promise.allSettled([
        getUserRef(uid).get(),
        auth.getUser(uid),
      ]);

      if (profileResult.status === "fulfilled") {
        const userSnapshot = profileResult.value;

        if (userSnapshot.exists) {
          userData = userSnapshot.data() || {};
        }
      } else {
        console.error(
          "Guild member profile read failed:",
          uid,
          profileResult.reason
        );
      }

      if (authResult.status === "fulfilled") {
        authDisplayName =
          authResult.value.displayName || "";
      } else {
        console.warn(
          "Guild member Auth displayName unavailable:",
          uid
        );
      }

      const lastActiveAt =
        memberData.lastActiveAt || null;

      // Use the shared activity service.
      // This includes recent activity AND current mining.
      const isActive = isGuildMemberActive(
        memberData,
        userData,
        referenceNowMs
      );

      return {
        uid,
        username: getMemberDisplayName(
          userData,
          authDisplayName,
          uid
        ),
        role: memberData.role || "member",
        joinedAt: memberData.joinedAt || null,
        lastActiveAt,
        active: isActive,
      };
    })
  );

  // Leader first, then active members, then username.
  memberDataList.sort((a, b) => {
    if (a.role === "leader" && b.role !== "leader") {
      return -1;
    }

    if (b.role === "leader" && a.role !== "leader") {
      return 1;
    }

    if (a.active !== b.active) {
      return a.active ? -1 : 1;
    }

    return a.username.localeCompare(b.username);
  });

  return memberDataList;
}

// ============================================================
// GET GUILD DATA
// ============================================================

const getGuildData = onCall(
  { region: "us-central1" },
  async (request) => {
    try {
      const uid = requireAuthenticatedUid(request);

      const userRef = getUserRef(uid);
      const userSnapshot = await userRef.get();

      if (!userSnapshot.exists) {
        throw new HttpsError(
          "not-found",
          "Käyttäjäprofiilia ei löytynyt."
        );
      }

      const userData = userSnapshot.data() || {};
      const guildId = userData.guildId;

      // --------------------------------------------------------
      // USER WITHOUT GUILD
      // --------------------------------------------------------

      if (
        typeof guildId !== "string" ||
        !guildId.trim()
      ) {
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

      // --------------------------------------------------------
      // GUILD
      // --------------------------------------------------------

      const cleanGuildId = guildId.trim();
      const guildRef = getGuildRef(cleanGuildId);
      const guildSnapshot = await guildRef.get();

      if (!guildSnapshot.exists) {
        throw new HttpsError(
          "not-found",
          "Guildia ei löytynyt."
        );
      }

      const guildData = guildSnapshot.data() || {};

      const membersSnapshot = await guildRef
        .collection("members")
        .get();

      // --------------------------------------------------------
      // SHARED ACTIVITY CHECK
      // --------------------------------------------------------

      const activity = await getGuildActivity(
        cleanGuildId
      );

      if (!activity.success) {
        throw new HttpsError(
          "internal",
          "Guildin aktiivisuuden tarkistaminen epäonnistui."
        );
      }

      // Use the same reference timestamp for the member cards
      // and the activity result to avoid boundary mismatches.
      const referenceNowMs = activity.checkedAt
        ? Date.parse(activity.checkedAt)
        : Date.now();

      // --------------------------------------------------------
      // MEMBER LIST
      // --------------------------------------------------------

      const members = await buildGuildMemberList(
        cleanGuildId,
        membersSnapshot,
        referenceNowMs
      );

      const currentMember = members.find(
        (member) => member.uid === uid
      );

      if (!currentMember) {
        throw new HttpsError(
          "failed-precondition",
          "Guild-jäsenyyttä ei löytynyt. Päivitä käyttäjäprofiilisi."
        );
      }

      // --------------------------------------------------------
      // RESPONSE
      // --------------------------------------------------------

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

        // Active counter from shared activity service
        activeMembers: activity.activeMembers,
        totalMembers: activity.totalMembers,
        bonusPercent: activity.bonusPercent,

        activeWindowMinutes:
          GUILD_ACTIVE_WINDOW_MS / 60000,

        currentUserRole: currentMember.role,

        checkedAt: activity.checkedAt,

        message:
          "Guild tiedot haettu onnistuneesti.",
      };
    } catch (error) {
      console.error("getGuildData error:", error);

      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        "internal",
        "Guildin tietojen hakeminen epäonnistui."
      );
    }
  }
);

// ============================================================
// EXPORTS
// ============================================================

module.exports = {
  getGuildData,
};
