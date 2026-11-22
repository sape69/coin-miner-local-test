
"use strict";

// ============================================================
// 🐱 STELLURIINI - GUILD ACTIVITY SERVICE
// ============================================================
//
// Features:
// - Server-verified mining activity
// - Active mining detection during the full mining cycle
// - Recent activity detection (30 minutes)
// - Guild mining bonus calculation
// - Transaction-safe Guild bonus snapshot
// - Transaction-safe membership validation
//
// Active member:
// - Currently active mining cycle, OR
// - Verified activity within the last 30 minutes
//
// Guild bonus increases mining power.
// It does NOT award direct STL.
//
// ============================================================


// ============================================================
// FIREBASE
// ============================================================

const {
  db,
  FieldValue,
} = require("../firebase/firebase");


// ============================================================
// GUILD CONFIG
// ============================================================

const {
  GUILD_ACTIVE_WINDOW_MS,
  GUILD_BONUS_TIERS,
} = require("../config/guildConfig");


// ============================================================
// REFERENCES
// ============================================================

function getUserRef(uid) {
  return db.collection("users").doc(uid);
}

function getGuildRef(guildId) {
  return db.collection("guilds").doc(guildId);
}

function getGuildMemberRef(guildId, uid) {
  return getGuildRef(guildId)
    .collection("members")
    .doc(uid);
}


// ============================================================
// TIMESTAMP HELPERS
// ============================================================

function timestampToMillis(value) {
  if (!value) return null;

  if (typeof value.toMillis === "function") {
    return value.toMillis();
  }

  if (typeof value.toDate === "function") {
    return value.toDate().getTime();
  }

  if (value instanceof Date) {
    return value.getTime();
  }

  if (
    typeof value === "number" &&
    Number.isFinite(value)
  ) {
    return value;
  }

  if (typeof value === "string") {
    const parsed = Date.parse(value);

    return Number.isFinite(parsed)
      ? parsed
      : null;
  }

  return null;
}


// ============================================================
// CURRENT MINING DETECTION
// ============================================================

function isMiningCurrentlyActive(userData, nowMs) {
  if (!userData) return false;

  const startMs = timestampToMillis(
    userData.miningStartedAt,
  );

  const endMs = timestampToMillis(
    userData.miningEndsAt,
  );

  return (
    startMs !== null &&
    endMs !== null &&
    startMs > 0 &&
    endMs > startMs &&
    nowMs >= startMs &&
    nowMs < endMs
  );
}


// ============================================================
// ACTIVE MEMBER DETECTION
// ============================================================

function isGuildMemberActive(
  memberData,
  userData,
  nowMs,
) {
  const activeThreshold =
    nowMs - GUILD_ACTIVE_WINDOW_MS;

  const lastActiveMs = timestampToMillis(
    memberData?.lastActiveAt,
  );

  const recentlyActive =
    lastActiveMs !== null &&
    lastActiveMs >= activeThreshold;

  const currentlyMining =
    isMiningCurrentlyActive(
      userData,
      nowMs,
    );

  return recentlyActive || currentlyMining;
}


// ============================================================
// RECORD VERIFIED MINING ACTIVITY
// ============================================================
//
// Called ONLY from trusted server-side code after verified
// mining activity.
//
// Never expose this function directly to clients.
//
// ============================================================

async function recordGuildMiningActivity(uid) {
  if (
    typeof uid !== "string" ||
    !uid.trim() ||
    uid.length > 128
  ) {
    return {
      success: false,
      reason: "invalid_uid",
    };
  }

  const cleanUid = uid.trim();
  const userRef = getUserRef(cleanUid);

  return db.runTransaction(
    async (transaction) => {
      const userSnapshot = await transaction.get(
        userRef,
      );

      if (!userSnapshot.exists) {
        return {
          success: false,
          reason: "user_not_found",
        };
      }

      const userData =
        userSnapshot.data() || {};

      const guildId = userData.guildId;

      if (
        typeof guildId !== "string" ||
        !guildId.trim()
      ) {
        return {
          success: false,
          reason: "not_in_guild",
        };
      }

      const cleanGuildId = guildId.trim();

      const guildRef = getGuildRef(
        cleanGuildId,
      );

      const memberRef = getGuildMemberRef(
        cleanGuildId,
        cleanUid,
      );

      const guildSnapshot = await transaction.get(
        guildRef,
      );

      const memberSnapshot = await transaction.get(
        memberRef,
      );

      if (!guildSnapshot.exists) {
        return {
          success: false,
          reason: "guild_not_found",
        };
      }

      if (!memberSnapshot.exists) {
        return {
          success: false,
          reason: "guild_membership_not_found",
        };
      }

      transaction.update(
        memberRef,
        {
          lastActiveAt:
            FieldValue.serverTimestamp(),

          updatedAt:
            FieldValue.serverTimestamp(),
        },
      );

      return {
        success: true,
        guildId: cleanGuildId,
      };
    },
  );
}


// ============================================================
// TRANSACTION-SAFE GUILD MINING BONUS SNAPSHOT
// ============================================================
//
// Intended for existing Firestore transactions.
//
// Active members are counted using:
// 1. Currently running mining cycle
// 2. Verified activity within 30 minutes
//
// All reads are completed before caller transaction writes.
//
// ============================================================

async function getGuildMiningBonusSnapshot(
  transaction,
  userSnapshot,
  nowMs = Date.now(),
  activeUid = null,
) {
  if (
    !transaction ||
    typeof transaction.get !== "function"
  ) {
    return {
      success: false,
      reason: "invalid_transaction",
      guildId: null,
      activeMembers: 0,
      totalMembers: 0,
      bonusPercent: 0,
    };
  }

  if (
    !userSnapshot ||
    !userSnapshot.exists
  ) {
    return {
      success: false,
      reason: "user_not_found",
      guildId: null,
      activeMembers: 0,
      totalMembers: 0,
      bonusPercent: 0,
    };
  }

  const safeNowMs = Number.isFinite(nowMs)
    ? nowMs
    : Date.now();

  const userData =
    userSnapshot.data() || {};

  const guildId = userData.guildId;

  if (
    typeof guildId !== "string" ||
    !guildId.trim()
  ) {
    return {
      success: true,
      inGuild: false,
      guildId: null,
      activeMembers: 0,
      totalMembers: 0,
      bonusPercent: 0,
      checkedAt:
        new Date(safeNowMs).toISOString(),
    };
  }

  const cleanGuildId = guildId.trim();

  const guildRef = getGuildRef(
    cleanGuildId,
  );

  const membersRef =
    guildRef.collection("members");

  // ----------------------------------------------------------
  // TRANSACTION READS
  // ----------------------------------------------------------

  const guildSnapshot = await transaction.get(
    guildRef,
  );

  const membersSnapshot = await transaction.get(
    membersRef,
  );

  if (!guildSnapshot.exists) {
    return {
      success: false,
      inGuild: true,
      reason: "guild_not_found",
      guildId: cleanGuildId,
      activeMembers: 0,
      totalMembers: 0,
      bonusPercent: 0,
    };
  }

  const memberDocuments =
    membersSnapshot.docs || [];

  // ----------------------------------------------------------
  // READ MEMBER USER PROFILES
  // ----------------------------------------------------------
  //
  // User profiles contain the actual mining start/end times.
  // These are read inside the same transaction.
  //
  // ----------------------------------------------------------

  const memberUserSnapshots = await Promise.all(
    memberDocuments.map((memberDocument) =>
      transaction.get(
        getUserRef(memberDocument.id),
      ),
    ),
  );

  // ----------------------------------------------------------
  // COUNT ACTIVE MEMBERS
  // ----------------------------------------------------------

  let activeMembers = 0;
  let totalMembers = 0;
  let currentUserIsMember = false;

  for (let index = 0; index < memberDocuments.length; index++) {
    const memberDocument =
      memberDocuments[index];

    const memberData =
      memberDocument.data() || {};

    const memberUid =
      memberDocument.id;

    const memberUserSnapshot =
      memberUserSnapshots[index];

    const memberUserData =
      memberUserSnapshot.exists
        ? memberUserSnapshot.data() || {}
        : {};

    totalMembers++;

    const isCurrentUser =
      typeof activeUid === "string" &&
      activeUid.trim() === memberUid;

    if (isCurrentUser) {
      currentUserIsMember = true;
    }

    const active =
      isGuildMemberActive(
        memberData,
        memberUserData,
        safeNowMs,
      );

    // The miner starting a new verified cycle is counted
    // immediately in the bonus snapshot.
    if (active || isCurrentUser) {
      activeMembers++;
    }
  }

  // ----------------------------------------------------------
  // VALIDATE CURRENT USER MEMBERSHIP
  // ----------------------------------------------------------

  if (
    typeof activeUid === "string" &&
    activeUid.trim() &&
    !currentUserIsMember
  ) {
    return {
      success: false,
      inGuild: true,
      reason: "guild_membership_not_found",
      guildId: cleanGuildId,
      activeMembers: 0,
      totalMembers,
      bonusPercent: 0,
    };
  }

  // ----------------------------------------------------------
  // CALCULATE BONUS
  // ----------------------------------------------------------

  const bonusPercent =
    calculateGuildBonus(activeMembers);

  // ----------------------------------------------------------
  // RESULT
  // ----------------------------------------------------------

  return {
    success: true,
    inGuild: true,

    guildId:
      cleanGuildId,

    activeMembers,

    totalMembers,

    bonusPercent,

    checkedAt:
      new Date(safeNowMs).toISOString(),
  };
}


// ============================================================
// GET GUILD ACTIVITY
// ============================================================
//
// Counts members who are:
// - Currently mining, OR
// - Recently active within the configured active window.
//
// Read-only.
// ============================================================

async function getGuildActivity(guildId) {
  if (
    typeof guildId !== "string" ||
    !guildId.trim() ||
    guildId.length > 128
  ) {
    throw new Error("Invalid guildId");
  }

  const cleanGuildId = guildId.trim();

  const guildRef = getGuildRef(
    cleanGuildId,
  );

  const guildSnapshot = await guildRef.get();

  if (!guildSnapshot.exists) {
    return {
      success: false,
      reason: "guild_not_found",
      activeMembers: 0,
      totalMembers: 0,
      bonusPercent: 0,
    };
  }

  const membersSnapshot = await guildRef
    .collection("members")
    .get();

  const memberDocuments =
    membersSnapshot.docs || [];

  const now = Date.now();

  // ----------------------------------------------------------
  // READ MEMBER USER PROFILES
  // ----------------------------------------------------------

  const memberUserSnapshots = await Promise.all(
    memberDocuments.map((memberDocument) =>
      getUserRef(memberDocument.id).get(),
    ),
  );

  // ----------------------------------------------------------
  // COUNT MEMBERS
  // ----------------------------------------------------------

  let activeMembers = 0;
  let totalMembers = 0;

  for (let index = 0; index < memberDocuments.length; index++) {
    const memberDocument =
      memberDocuments[index];

    const memberData =
      memberDocument.data() || {};

    const memberUserSnapshot =
      memberUserSnapshots[index];

    const userData =
      memberUserSnapshot.exists
        ? memberUserSnapshot.data() || {}
        : {};

    totalMembers++;

    if (
      isGuildMemberActive(
        memberData,
        userData,
        now,
      )
    ) {
      activeMembers++;
    }
  }

  // ----------------------------------------------------------
  // CALCULATE BONUS
  // ----------------------------------------------------------

  const bonusPercent =
    calculateGuildBonus(activeMembers);

  // ----------------------------------------------------------
  // RESULT
  // ----------------------------------------------------------

  return {
    success: true,

    guildId:
      cleanGuildId,

    activeMembers,

    totalMembers,

    bonusPercent,

    checkedAt:
      new Date(now).toISOString(),
  };
}


// ============================================================
// GUILD BONUS CALCULATION
// ============================================================

function calculateGuildBonus(activeMembers) {
  const count = Math.max(
    0,
    Math.floor(
      Number(activeMembers) || 0,
    ),
  );

  let bonusPercent = 0;

  for (const tier of GUILD_BONUS_TIERS) {
    if (count >= tier.minActiveMembers) {
      bonusPercent = tier.bonusPercent;
    }
  }

  return bonusPercent;
}


// ============================================================
// EXPORTS
// ============================================================

module.exports = {
  recordGuildMiningActivity,
  getGuildActivity,
  getGuildMiningBonusSnapshot,
  calculateGuildBonus,
  isMiningCurrentlyActive,
  isGuildMemberActive,
  GUILD_ACTIVE_WINDOW_MS,
};
