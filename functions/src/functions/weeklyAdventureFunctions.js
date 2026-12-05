
"use strict";

// ============================================================
// STELLURIINI - STELLA'S WEEKLY ADVENTURE
// ============================================================
// The Lost Galaxy
//
// One discovery per UTC day.
// A successful Mining Start OR Power Boost unlocks that day.
// All progress and collection items are written server-side.
// No STL or financial rewards are granted.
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

const VALID_DISCOVERY_IDS = new Set(
  DISCOVERIES.map((discovery) => discovery.id)
);

// ------------------------------------------------------------
// UTC DATE HELPERS
// ------------------------------------------------------------

function utcDateKey(date) {
  return date.toISOString().slice(0, 10);
}

function getUtcWeek(date) {
  const start = new Date(date);
  start.setUTCHours(0, 0, 0, 0);

  const weekday = start.getUTCDay();
  const daysSinceMonday = (weekday + 6) % 7;

  start.setUTCDate(start.getUTCDate() - daysSinceMonday);

  const end = new Date(
    start.getTime() + 7 * DAY_MS
  );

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

    return Number.isFinite(date.getTime())
      ? date
      : null;
  }

  if (
    value instanceof Date &&
    Number.isFinite(value.getTime())
  ) {
    return value;
  }

  return null;
}

// ------------------------------------------------------------
// QUALIFYING ACTIVITY
// ------------------------------------------------------------
// A successful Mining Start qualifies.
// A successful regular or Premium Power Boost qualifies.
// Multiple activities on one UTC day still unlock one clue.
// ------------------------------------------------------------

function isAdventureActivity(entry) {
  if (!entry || typeof entry !== "object") {
    return false;
  }

  if (entry.type === "mining") {
    return true;
  }

  if (entry.type === "premium_power_boost") {
    return entry.rewardPurpose === "power_boost";
  }

  if (entry.type === "ad_reward") {
    return entry.rewardPurpose === "power_boost";
  }

  return false;
}

// ------------------------------------------------------------
// GET WEEKLY ADVENTURE
// ------------------------------------------------------------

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

      const {
        weekId,
        start,
        end,
      } = getUtcWeek(now);

      const userRef = getUserRef(uid);

      const progressRef = userRef
        .collection("weeklyAdventureProgress")
        .doc(weekId);

      const collectionRef = userRef.collection(
        "cosmicCollection"
      );

      const badgeRef = userRef
        .collection("weeklyBadges")
        .doc(weekId);

      const historyQuery = userRef
        .collection("transactions")
        .where("createdAt", ">=", start)
        .where("createdAt", "<", end);

      const itemRefs = DISCOVERIES.map((discovery) =>
        collectionRef.doc(discovery.id)
      );

      const result = await db.runTransaction(
        async (transaction) => {
          // Complete every read before writing.
          const [
            historySnapshot,
            progressSnapshot,
            badgeSnapshot,
            ...itemSnapshots
          ] = await Promise.all([
            transaction.get(historyQuery),
            transaction.get(progressRef),
            transaction.get(badgeRef),
            ...itemRefs.map((ref) => transaction.get(ref)),
          ]);

          // Find UTC dates with qualifying activity.
          const activeDays = new Set();

          for (const doc of historySnapshot.docs) {
            const entry = doc.data() || {};

            if (!isAdventureActivity(entry)) {
              continue;
            }

            const createdAt = getHistoryDate(
              entry.createdAt
            );

            if (!createdAt) {
              continue;
            }

            const dayKey = utcDateKey(createdAt);

            if (
              dayKey >= weekId &&
              dayKey < utcDateKey(end)
            ) {
              activeDays.add(dayKey);
            }
          }

          // Accept only IDs belonging to this adventure.
          const existingProgress = progressSnapshot.exists
            ? progressSnapshot.data() || {}
            : {};

          const previousIds = Array.isArray(
            existingProgress.unlockedDiscoveryIds
          )
            ? existingProgress.unlockedDiscoveryIds
            : [];

          const unlockedIdSet = new Set(
            previousIds.filter((id) =>
              VALID_DISCOVERY_IDS.has(id)
            )
          );

          const newlyUnlocked = [];
          const unlockedDays = [];

          // Process the seven daily discoveries.
          for (
            let index = 0;
            index < DISCOVERIES.length;
            index += 1
          ) {
            const discovery = DISCOVERIES[index];

            const dayDate = new Date(
              start.getTime() + index * DAY_MS
            );

            const dayKey = utcDateKey(dayDate);

            const alreadyUnlocked = unlockedIdSet.has(
              discovery.id
            );

            const activityFound = activeDays.has(dayKey);

            const isUnlocked =
              alreadyUnlocked || activityFound;

            if (!isUnlocked) {
              continue;
            }

            unlockedIdSet.add(discovery.id);
            unlockedDays.push(index + 1);

            if (!alreadyUnlocked) {
              newlyUnlocked.push(discovery.id);
            }

            // Repair a missing collection item without
            // overwriting an existing item's discovery date.
            const itemSnapshot = itemSnapshots[index];

            if (!itemSnapshot.exists) {
              transaction.set(
                itemRefs[index],
                {
                  itemId: discovery.id,
                  adventureId: ADVENTURE_ID,
                  itemName: discovery.itemName,
                  itemType: discovery.itemType,
                  discoveredAt: FieldValue.serverTimestamp(),
                  sourceWeek: weekId,
                }
              );
            }
          }

          // Keep IDs in the official story order.
          const unlockedDiscoveryIds = DISCOVERIES
            .filter((discovery) =>
              unlockedIdSet.has(discovery.id)
            )
            .map((discovery) => discovery.id);

          const completed =
            unlockedDiscoveryIds.length ===
            DISCOVERIES.length;

          transaction.set(
            progressRef,
            {
              adventureId: ADVENTURE_ID,
              weekId,
              unlockedDiscoveryIds,
              unlockedDays,
              completed,
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
          );

          // Create the permanent weekly badge once.
          if (completed && !badgeSnapshot.exists) {
            transaction.set(
              badgeRef,
              {
                badgeId: ADVENTURE_ID,
                title: "The Lost Galaxy",
                weekId,
                earnedAt: FieldValue.serverTimestamp(),
              }
            );
          }

          const currentDay = Math.min(
            7,
            Math.max(
              1,
              Math.floor(
                (now.getTime() - start.getTime()) /
                DAY_MS
              ) + 1
            )
          );

          const discoveries = DISCOVERIES.map(
            (discovery, index) => {
              const dayDate = new Date(
                start.getTime() + index * DAY_MS
              );

              const dayKey = utcDateKey(dayDate);

              return {
                id: discovery.id,
                day: index + 1,
                title: discovery.title,
                description: discovery.description,
                itemName: discovery.itemName,
                unlocked: unlockedIdSet.has(discovery.id),
                activityRecordedForDay: activeDays.has(dayKey),
              };
            }
          );

          return {
            success: true,
            adventureId: ADVENTURE_ID,
            title: "The Lost Galaxy",
            weekId,
            weekStartsAt: start.toISOString(),
            weekEndsAt: end.toISOString(),
            currentDay,
            unlockedDiscoveryIds,
            unlockedDays,
            completed,
            discoveries,
            newlyUnlocked,
            badgeEarned: completed,
            rewardType: "cosmetic_collection_only",
          };
        }
      );

      return result;
    } catch (error) {
      console.error(
        "getWeeklyAdventure error:",
        error
      );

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
