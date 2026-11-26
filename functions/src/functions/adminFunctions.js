
"use strict";

// ============================================================
// 🐱 STELLURIINI - ADMIN DASHBOARD FUNCTIONS
// ============================================================
//
// Hallintatiedot haetaan palvelimelta.
//
// Pääsynhallinta:
// - Firebase Authentication vaaditaan.
// - Firebase Custom Claim: admin === true vaaditaan.
// - Firestore-sääntöjä ei avata Flutter-sovellukselle.
//
// Sisältää:
// - Käyttäjätilastot
// - Premium Plus -tilastot
// - Aktiiviset louhijat
// - Guild Management
// - Referral Management
//
// Sähköpostiosoitteita ei palauteta hallintanäkymään.
//
// ============================================================

const {
  onCall,
  HttpsError,
} = require("firebase-functions/v2/https");

const {
  Timestamp,
} = require("firebase-admin/firestore");

const {
  db,
  auth,
} = require("../firebase/firebase");

const REGION = "us-central1";

const DEFAULT_PAGE_SIZE = 50;
const MAX_PAGE_SIZE = 100;

const GUILD_PAGE_SIZE = 50;
const REFERRAL_PAGE_SIZE = 100;

const ENDING_SOON_MS = 60 * 60 * 1000;

// ============================================================
// DATE HELPERS
// ============================================================

function toDate(value) {
  if (!value) return null;

  try {
    if (value instanceof Date) {
      return Number.isFinite(value.getTime())
        ? value
        : null;
    }

    if (typeof value.toDate === "function") {
      const date = value.toDate();

      return date instanceof Date &&
          Number.isFinite(date.getTime())
        ? date
        : null;
    }

    if (
      typeof value === "number" ||
      typeof value === "string"
    ) {
      const date = new Date(value);

      return Number.isFinite(date.getTime())
        ? date
        : null;
    }
  } catch (_) {
    return null;
  }

  return null;
}

function toIso(value) {
  const date = toDate(value);

  return date ? date.toISOString() : null;
}

// ============================================================
// NUMBER HELPERS
// ============================================================

function safeNumber(value, fallback = 0) {
  const parsed = Number(value);

  return Number.isFinite(parsed) && parsed >= 0
    ? parsed
    : fallback;
}

// ============================================================
// ADMIN ACCESS
// ============================================================

function requireAdmin(request) {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Kirjautuminen vaaditaan."
    );
  }

  if (request.auth.token?.admin !== true) {
    throw new HttpsError(
      "permission-denied",
      "Sinulla ei ole oikeutta käyttää hallintanäkymää."
    );
  }
}

// ============================================================
// USERNAME HELPERS
// ============================================================

function cleanName(value) {
  if (typeof value !== "string") {
    return "";
  }

  return value.trim().slice(0, 40);
}

function fallbackUsername(uid) {
  const shortUid = String(uid || "")
    .replace(/[^a-zA-Z0-9]/g, "")
    .slice(0, 6)
    .toUpperCase();

  return shortUid
    ? `Käyttäjä ${shortUid}`
    : "Tuntematon käyttäjä";
}

// ============================================================
// USER PROFILE CACHE
// ============================================================

const userInfoCache = new Map();

async function getUserInfo(uid) {
  if (
    typeof uid !== "string" ||
    !uid.trim()
  ) {
    return {
      uid: "",
      username: "Tuntematon käyttäjä",
    };
  }

  const safeUid = uid.trim();

  if (userInfoCache.has(safeUid)) {
    return userInfoCache.get(safeUid);
  }

  const promise = (async () => {
    const userSnapshot = await db
      .collection("users")
      .doc(safeUid)
      .get();

    const data = userSnapshot.exists
      ? userSnapshot.data() || {}
      : {};

    let username =
      cleanName(data.username) ||
      cleanName(data.displayName) ||
      cleanName(data.name);

    if (!username) {
      try {
        const userRecord = await auth.getUser(safeUid);

        username = cleanName(
          userRecord.displayName
        );
      } catch (error) {
        console.warn(
          `Could not read Auth displayName for user ${safeUid}:`,
          error.code || error.message
        );
      }
    }

    if (!username) {
      username = fallbackUsername(safeUid);
    }

    return {
      uid: safeUid,
      username,
    };
  })();

  userInfoCache.set(safeUid, promise);

  return promise;
}

// ============================================================
// USER ROW
// ============================================================

function buildUserRow(
  document,
  nowMs,
  authDisplayName = ""
) {
  const data = document.data() || {};

  const startedAt = toDate(data.miningStartedAt);
  const endsAt = toDate(data.miningEndsAt);

  const miningActive = Boolean(
    startedAt &&
    endsAt &&
    startedAt.getTime() <= nowMs &&
    endsAt.getTime() > nowMs
  );

  const endsInMs = endsAt
    ? endsAt.getTime() - nowMs
    : null;

  const username =
    cleanName(data.username) ||
    cleanName(data.displayName) ||
    cleanName(data.name) ||
    cleanName(authDisplayName) ||
    fallbackUsername(document.id);

  return {
    uid: document.id,

    username,
    displayName: username,

    miningActive,

    miningStartedAt: toIso(data.miningStartedAt),
    miningEndsAt: toIso(data.miningEndsAt),

    hashRate: safeNumber(data.miningHashRate, 0),
    miningBalance: safeNumber(data.miningBalance, 0),

    premium: data.premium === true,
    premiumVerified: data.premiumVerified === true,

    premiumTier:
      typeof data.premiumTier === "string"
        ? data.premiumTier
        : "free",

    premiumExpiryTime: toIso(data.premiumExpiryTime),

    endingSoon: Boolean(
      miningActive &&
      endsInMs !== null &&
      endsInMs <= ENDING_SOON_MS
    ),
  };
}

// ============================================================
// RESOLVE USER ROWS BY UID
// ============================================================

async function buildUserRowsByUid(documents, nowMs) {
  const uniqueDocuments = new Map();

  for (const document of documents) {
    uniqueDocuments.set(document.id, document);
  }

  const rowsByUid = new Map();

  const lookups = [];

  for (const [uid, document] of uniqueDocuments.entries()) {
    const data = document.data() || {};

    const firestoreName =
      cleanName(data.username) ||
      cleanName(data.displayName) ||
      cleanName(data.name);

    lookups.push(
      (async () => {
        let authDisplayName = "";

        if (!firestoreName) {
          try {
            const userRecord = await auth.getUser(uid);

            authDisplayName = cleanName(
              userRecord.displayName
            );
          } catch (error) {
            console.warn(
              `Could not read Auth displayName for user ${uid}:`,
              error.code || error.message
            );
          }
        }

        const row = buildUserRow(
          document,
          nowMs,
          authDisplayName
        );

        rowsByUid.set(uid, row);
      })()
    );
  }

  await Promise.all(lookups);

  return rowsByUid;
}

// ============================================================
// GUILD MANAGEMENT
// ============================================================

async function buildGuildManagement() {
  const guildsCollection = db.collection("guilds");

  const [
    guildCountResult,
    guildsSnapshot,
  ] = await Promise.all([
    guildsCollection.count().get(),

    guildsCollection
      .orderBy("createdAt", "desc")
      .limit(GUILD_PAGE_SIZE)
      .get(),
  ]);

  const guilds = await Promise.all(
    guildsSnapshot.docs.map(async (guildDocument) => {
      const guildData = guildDocument.data() || {};

      const guildId = guildDocument.id;

      const leaderUid =
        typeof guildData.leaderUid === "string"
          ? guildData.leaderUid.trim()
          : "";

      const membersSnapshot = await guildsCollection
        .doc(guildId)
        .collection("members")
        .limit(20)
        .get();

      const memberRows = await Promise.all(
        membersSnapshot.docs.map(async (memberDocument) => {
          const memberData =
            memberDocument.data() || {};

          const uid =
            typeof memberData.uid === "string" &&
            memberData.uid.trim()
              ? memberData.uid.trim()
              : memberDocument.id;

          const userInfo = await getUserInfo(uid);

          return {
            uid,
            username: userInfo.username,

            role:
              typeof memberData.role === "string"
                ? memberData.role
                : "member",

            joinedAt: toIso(memberData.joinedAt),
            lastActiveAt: toIso(memberData.lastActiveAt),
          };
        })
      );

      const leaderInfo = leaderUid
        ? await getUserInfo(leaderUid)
        : {
            uid: "",
            username: "Tuntematon käyttäjä",
          };

      return {
        guildId,

        name:
          typeof guildData.name === "string"
            ? guildData.name
            : "Nimetön Guild",

        leaderUid,
        leaderUsername: leaderInfo.username,

        inviteCode:
          typeof guildData.inviteCode === "string"
            ? guildData.inviteCode
            : "",

        memberCount: safeNumber(
          guildData.memberCount,
          membersSnapshot.size
        ),

        createdAt: toIso(guildData.createdAt),
        updatedAt: toIso(guildData.updatedAt),

        members: memberRows,
      };
    })
  );

  return {
    totalGuilds: guildCountResult.data().count,

    returnedGuilds: guilds.length,

    pageSize: GUILD_PAGE_SIZE,

    hasMore: guildCountResult.data().count > guilds.length,

    guilds,
  };
}

// ============================================================
// REFERRAL MANAGEMENT
// ============================================================
//
// Varsinaiset referral-suhteet tallennetaan:
//
// referrals/{referredUid}
//
// Bonuskäsittelyn dokumentit tallennetaan samaan
// kokoelmaan, mutta niissä ei ole
// referralBonusTotalInitialized-kenttää.
//
// Tällä ehdolla erotellaan varsinaiset kutsusuhteet.
//
// ============================================================

async function buildReferralManagement() {
  const referralsCollection = db.collection("referrals");

  const relationshipQuery = referralsCollection
    .where(
      "referralBonusTotalInitialized",
      "==",
      true
    );

  const [
    referralCountResult,
    referralsSnapshot,
  ] = await Promise.all([
    relationshipQuery.count().get(),

    relationshipQuery
      .orderBy("createdAt", "desc")
      .limit(REFERRAL_PAGE_SIZE)
      .get(),
  ]);

  const referralRows = await Promise.all(
    referralsSnapshot.docs.map(async (relationshipDocument) => {
      const data = relationshipDocument.data() || {};

      const referredUid =
        typeof data.referredUid === "string" &&
        data.referredUid.trim()
          ? data.referredUid.trim()
          : relationshipDocument.id;

      const referrerUid =
        typeof data.referrerUid === "string"
          ? data.referrerUid.trim()
          : "";

      const [
        referredUser,
        referrerUser,
      ] = await Promise.all([
        getUserInfo(referredUid),
        getUserInfo(referrerUid),
      ]);

      return {
        referredUid,
        referredUsername: referredUser.username,

        referrerUid,
        referrerUsername: referrerUser.username,

        referralCode:
          typeof data.referralCode === "string"
            ? data.referralCode
            : "",

        createdAt: toIso(data.createdAt),

        referralBonusTotal: safeNumber(
          data.referralBonusTotal,
          0
        ),

        referralBonusTotalInitialized:
          data.referralBonusTotalInitialized === true,
      };
    })
  );

  const referrerCounts = new Map();

  for (const referral of referralRows) {
    if (!referral.referrerUid) {
      continue;
    }

    const currentCount =
      referrerCounts.get(referral.referrerUid) || 0;

    referrerCounts.set(
      referral.referrerUid,
      currentCount + 1
    );
  }

  const referrals = referralRows.map((referral) => ({
    ...referral,

    referrerReferralCount:
      referrerCounts.get(referral.referrerUid) || 0,
  }));

  const uniqueReferrers = new Set(
    referralRows
      .map((referral) => referral.referrerUid)
      .filter(Boolean)
  );

  return {
    totalReferrals: referralCountResult.data().count,

    returnedReferrals: referrals.length,

    totalReferrersInReturnedPage: uniqueReferrers.size,

    pageSize: REFERRAL_PAGE_SIZE,

    hasMore:
      referralCountResult.data().count > referrals.length,

    referrals,
  };
}

// ============================================================
// ADMIN DASHBOARD CALLABLE FUNCTION
// ============================================================

const getAdminDashboard = onCall(
  {
    region: REGION,
    timeoutSeconds: 120,
    memory: "512MiB",
  },
  async (request) => {
    requireAdmin(request);

    const requestedLimit = Number(request.data?.pageSize);

    const pageSize = Number.isInteger(requestedLimit)
      ? Math.min(
          Math.max(requestedLimit, 1),
          MAX_PAGE_SIZE
        )
      : DEFAULT_PAGE_SIZE;

    const now = Timestamp.now();
    const nowMs = now.toMillis();

    const endingSoonAt = Timestamp.fromMillis(
      nowMs + ENDING_SOON_MS
    );

    try {
      // ------------------------------------------------------
      // ALL USERS
      // ------------------------------------------------------

      const usersQuery = db
        .collection("users")
        .orderBy("updatedAt", "desc")
        .limit(pageSize);

      // ------------------------------------------------------
      // PREMIUM PLUS USERS
      // ------------------------------------------------------

      const premiumPlusQuery = db
        .collection("users")
        .where("premium", "==", true)
        .where("premiumVerified", "==", true)
        .where("premiumTier", "==", "premium_plus")
        .where("premiumExpiryTime", ">", now);

      // ------------------------------------------------------
      // ACTIVE MINERS
      // ------------------------------------------------------

      const activeMiningQuery = db
        .collection("users")
        .where("miningStartedAt", "<=", now)
        .where("miningEndsAt", ">", now);

      // ------------------------------------------------------
      // MINING ENDING WITHIN ONE HOUR
      // ------------------------------------------------------

      const endingSoonQuery = db
        .collection("users")
        .where("miningStartedAt", "<=", now)
        .where("miningEndsAt", ">", now)
        .where("miningEndsAt", "<=", endingSoonAt);

      // ------------------------------------------------------
      // LOAD DASHBOARD DATA
      // ------------------------------------------------------

      const [
        usersSnapshot,
        totalUsersResult,
        premiumPlusResult,
        activeMinersResult,
        activeMinersSnapshot,
        endingSoonResult,
        guildManagement,
        referralManagement,
      ] = await Promise.all([
        usersQuery.get(),

        db.collection("users").count().get(),

        premiumPlusQuery.count().get(),

        activeMiningQuery.count().get(),

        activeMiningQuery
          .limit(MAX_PAGE_SIZE)
          .get(),

        endingSoonQuery.count().get(),

        buildGuildManagement(),

        buildReferralManagement(),
      ]);

      // ------------------------------------------------------
      // RESOLVE USER ROWS BY UID
      // ------------------------------------------------------

      const allDocuments = [
        ...usersSnapshot.docs,
        ...activeMinersSnapshot.docs,
      ];

      const rowsByUid = await buildUserRowsByUid(
        allDocuments,
        nowMs
      );

      // ------------------------------------------------------
      // USERS LIST
      // ------------------------------------------------------

      const users = usersSnapshot.docs
        .map((document) =>
          rowsByUid.get(document.id)
        )
        .filter(Boolean);

      // ------------------------------------------------------
      // ACTIVE MINERS LIST
      // ------------------------------------------------------

      const activeMinerList = activeMinersSnapshot.docs
        .map((document) =>
          rowsByUid.get(document.id)
        )
        .filter(
          (user) => user && user.miningActive
        );

      // ------------------------------------------------------
      // RESPONSE
      // ------------------------------------------------------

      return {
        success: true,

        generatedAt: now.toDate().toISOString(),

        totalUsers: totalUsersResult.data().count,

        premiumPlusUsers: premiumPlusResult.data().count,

        activeMiners: activeMinersResult.data().count,

        endingSoon: endingSoonResult.data().count,

        activeMinerList,

        pageSize,

        users,

        // ----------------------------------------------------
        // GUILD MANAGEMENT
        // ----------------------------------------------------

        guildManagement,

        // ----------------------------------------------------
        // REFERRAL MANAGEMENT
        // ----------------------------------------------------

        referralManagement,
      };
    } catch (error) {
      console.error(
        "getAdminDashboard failed:",
        error
      );

      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        "internal",
        "Hallintanäkymän tietojen hakeminen epäonnistui."
      );
    }
  }
);

// ============================================================
// EXPORTS
// ============================================================

module.exports = {
  getAdminDashboard,
};
