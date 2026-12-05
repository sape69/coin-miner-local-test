
"use strict";

// ============================================================
// 🐱 STELLURIINI - STELLA'S WEEKLY ADVENTURE
// ============================================================
//
// The Lost Galaxy - first weekly adventure.
//
// Each UTC day has one discovery. A discovery is unlocked only
// when the server finds a successful Mining Start or Power Boost
// history event created on that same UTC date.
//
// Progress and permanent collection items are written by the
// server. The client cannot claim discoveries by sending IDs.
//
// ============================================================

const {
  onCall,
  HttpsError,
} = require("firebase-functions/v2/https");

const {
  db,
  FieldValue,
} = require("../firebase/firebase");

const {
  getUserRef,
} = require("../utils/userUtils");

const DAY_MS = 24 * 60 * 60 * 1000;

const ADVENTURE_ID = "the_lost_galaxy";

const DISCOVERIES = Object.freeze([
  {
    id: "lost_galaxy_map",
    title: "Mysteerikartta",
    description: "Stella löytää vanhan kartan, joka näyttää tuntemattoman galaksin.",
    itemName: "Galaksikartta",
    itemType: "map",
  },
  {
    id: "first_planet",
    title: "Ensimmäinen planeetta",
    description: "Kartta johdattaa Stellan ensimmäiselle tutkimattomalle planeetalle.",
    itemName: "Ensimmäinen planeetta",
    itemType: "planet",
  },
  {
    id: "lost_crystal",
    title: "Kadonnut kristalli",
    description: "Planeetan pinnalta löytyy harvinainen tähtikristalli.",
    itemName: "Tähtikristalli",
    itemType: "crystal",
  },
  {
    id: "stardust_secret",
    title: "Tähtipölyn salaisuus",
    description: "Stella huomaa, että tähtipöly muodostaa karttaan salaisen kuvion.",
    itemName: "Tähtipöly",
    itemType: "stardust",
  },
  {
    id: "ancient_key",
    title: "Muinainen avain",
    description: "Salainen kuvio paljastaa muinaisen galaksiavaimen sijainnin.",
    itemName: "Galaksiavain",
    itemType: "key",
  },
  {
    id: "hidden_galaxy",
    title: "Piilotettu galaksi",
    description: "Avain avaa reitin galaksiin, jota ei ole merkitty yhteenkään tähtikarttaan.",
    itemName: "Piilotettu galaksi",
    itemType: "galaxy",
  },
  {
    id: "galaxy_treasure",
    title: "Viikon erikoisesine",
    description: "Stella löytää kadonneen galaksin sydämestä viikon erikoisesineen.",
    itemName: "Kadonneen galaksin tähti",
    itemType: "special",
  },
]);

function utcDateKey(date) {
  return date.toISOString().slice(0, 10);
}

function getUtcWeek(date) {
  const start = new Date(date);
  start.setUTCHours(0, 0, 0, 0);

  const weekday = start.getUTCDay();
  const daysSinceMonday = (weekday + 6) % 7;

  start.setUTCDate(start.getUTCDate() - daysSinceMonday);

  const end = new Date(start.getTime() + 7 * DAY_MS);

  return {
    weekId: utcDateKey(start),
    start,
    end,
  };
}

function getHistoryDate(value) {
  if (!value) {
    return null;
  }

  if (typeof value.toDate === "function") {
    const date = value.toDate();
    return Number.isFinite(date.getTime()) ? date : null;
  }

  if (value instanceof Date && Number.isFinite(value.getTime())) {
    return value;
  }

  return null;
}

function isAdventureActivity(entry) {
  if (!entry || typeof entry !== "object") {
    return false;
  }

  if (entry.type === "mining") {
    return true;
  }

  return (
    entry.type === "premium_power_boost" ||
    (
      entry.type === "ad_reward" &&
      entry.rewardPurpose === "power_boost"
    )
  );
}

const getWeeklyAdventure = onCall(
  {
    region: "us-central1",
    timeoutSeconds: 60,
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Kirjaudu sisään nähdäksesi Stella's Weekly Adventuren."
        );
      }

      const uid = request.auth.uid;
      const now = new Date();
      const { weekId, start, end } = getUtcWeek(now);

      const userRef = getUserRef(uid);

      const progressRef = userRef
        .collection("weeklyAdventureProgress")
        .doc(weekId);

      const collectionRef = userRef.collection("cosmicCollection");

      const badgeRef = userRef
        .collection("weeklyBadges")
        .doc(weekId);

      const historyQuery = userRef
        .collection("transactions")
        .where("createdAt", ">=", start)
        .where("createdAt", "<", end);

      const result = await db.runTransaction(async (transaction) => {
        // All reads are completed before any writes.
        const [historySnapshot, progressSnapshot] = await Promise.all([
          transaction.get(historyQuery),
          transaction.get(progressRef),
        ]);

        const activeDays = new Set();

        for (const doc of historySnapshot.docs) {
          const entry = doc.data() || {};

          if (!isAdventureActivity(entry)) {
            continue;
          }

          const createdAt = getHistoryDate(entry.createdAt);

          if (!createdAt) {
            continue;
          }

          const dayKey = utcDateKey(createdAt);

          if (dayKey >= weekId && dayKey < utcDateKey(end)) {
            activeDays.add(dayKey);
          }
        }

        const existingProgress = progressSnapshot.exists
          ? progressSnapshot.data() || {}
          : {};

        const unlockedIds = new Set(
          Array.isArray(existingProgress.unlockedDiscoveryIds)
            ? existingProgress.unlockedDiscoveryIds
            : []
        );

        const unlockedDays = [];
        const newlyUnlocked = [];

        for (let index = 0; index < DISCOVERIES.length; index += 1) {
          const discovery = DISCOVERIES[index];

          const dayDate = new Date(
            start.getTime() + index * DAY_MS
          );

          const dayKey = utcDateKey(dayDate);

          const alreadyUnlocked = unlockedIds.has(discovery.id);
          const activityFound = activeDays.has(dayKey);

          const isUnlocked = alreadyUnlocked || activityFound;

          if (isUnlocked) {
            unlockedIds.add(discovery.id);
            unlockedDays.push(index + 1);

            if (!alreadyUnlocked) {
              newlyUnlocked.push(discovery);

              const itemRef = collectionRef.doc(discovery.id);

              transaction.set(
                itemRef,
                {
                  itemId: discovery.id,
                  adventureId: ADVENTURE_ID,
                  itemName: discovery.itemName,
                  itemType: discovery.itemType,
                  discoveredAt: FieldValue.serverTimestamp(),
                  sourceWeek: weekId,
                },
                { merge: true }
              );
            }
          }
        }

        const allDiscovered =
          unlockedIds.size >= DISCOVERIES.length;

        transaction.set(
          progressRef,
          {
            adventureId: ADVENTURE_ID,
            weekId,
            unlockedDiscoveryIds: Array.from(unlockedIds),
            unlockedDays,
            completed: allDiscovered,
            updatedAt: FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

        if (allDiscovered) {
          transaction.set(
            badgeRef,
            {
              badgeId: "the_lost_galaxy",
              title: "The Lost Galaxy",
              weekId,
              earnedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );
        }

        const currentDay = Math.min(
          7,
          Math.max(
            1,
            Math.floor(
              (now.getTime() - start.getTime()) / DAY_MS
            ) + 1
          )
        );

        return {
          success: true,
          adventureId: ADVENTURE_ID,
          title: "The Lost Galaxy",
          weekId,
          weekStartsAt: start.toISOString(),
          weekEndsAt: end.toISOString(),
          currentDay,
          unlockedDiscoveryIds: Array.from(unlockedIds),
          unlockedDays,
          completed: allDiscovered,

          discoveries: DISCOVERIES.map((discovery, index) => ({
            id: discovery.id,
            day: index + 1,
            title: discovery.title,
            description: discovery.description,
            itemName: discovery.itemName,
            unlocked: unlockedIds.has(discovery.id),
            activityRecordedForDay: activeDays.has(
              utcDateKey(
                new Date(start.getTime() + index * DAY_MS)
              )
            ),
          })),

          newlyUnlocked: newlyUnlocked.map((item) => item.id),
          badgeEarned: allDiscovered,
          rewardType: "cosmetic_collection_only",
        };
      });

      return result;
    } catch (error) {
      console.error("getWeeklyAdventure error:", error);

      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        "internal",
        "Stella's Weekly Adventuren tietojen hakeminen epäonnistui."
      );
    }
  }
);

module.exports = {
  getWeeklyAdventure,
};
