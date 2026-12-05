
"use strict";

// ============================================================
// 🐱 STELLURIINI CLOUD FUNCTIONS
// ============================================================

// ⛏️ MINING
const {
  getMiningStatus,
  claimMining,
  powerBoost,
} = require("./src/functions/miningFunctions");

// 🤖 PREMIUM PLUS AUTO MINING
const {
  premiumPlusAutoMiningScheduler,
} = require("./src/functions/autoMining/autoMiningScheduler");

// 🎁 DAILY CHECK-IN
const {
  dailyCheckIn,
} = require("./src/functions/dailyFunctions");

// 🌌 STELLA'S WEEKLY ADVENTURE
const {
  getWeeklyAdventure,
} = require("./src/functions/weeklyAdventureFunctions");

// 📺 ADMOB SSV
const {
  adMobReward,
} = require("./src/functions/adFunctions");

// 📜 TRANSACTION HISTORY
const {
  getTransactionHistory,
} = require("./src/functions/historyFunctions");

// 🏆 ACHIEVEMENTS
const {
  getAchievements,
  getAchievementsCompleted,
} = require("./src/functions/achievementFunctions");

// 👤 USER PROFILE
const {
  ensureUserProfile,
  getUserProfile,
} = require("./src/functions/userFunctions");

// 🗑️ ACCOUNT
const {
  deleteAccount,
} = require("./src/functions/accountFunctions");

// 🌐 ACCOUNT DELETION REQUEST
const {
  requestAccountDeletion,
} = require("./src/functions/accountDeletionRequestFunctions");

// 🔗 REFERRAL
const {
  getReferralProfile,
  applyReferralCode,
  getReferredUsers,
  getReferralStatus,
  getReferralDashboard,
} = require("./src/functions/referralFunctions");

// 🔍 REFERRAL CODE VALIDATION
const {
  validateReferralCode,
} = require("./src/functions/validateReferralCode");

// ⭐ GOOGLE PLAY SUBSCRIPTIONS
const {
  verifyPlaySubscription,
  expirePremiumSubscriptions,
} = require("./src/functions/subscriptionFunctions");

// 🛡️ ADMIN DASHBOARD
const {
  getAdminDashboard,
} = require("./src/functions/adminFunctions");

// 🐱 GUILD
const {
  createGuild,
  joinGuild,
} = require("./src/functions/guildFunctions");

const {
  leaveGuild,
  kickGuildMember,
  transferGuildLeadership,
} = require("./src/functions/guildMemberFunctions");

// 🐱 GUILD READ
const {
  getGuildData,
} = require("./src/functions/guildReadFunctions");

// 🐱 GUILD NAME MIGRATION
const {
  migrateGuildNames,
} = require("./src/functions/guildNameMigration");

// ============================================================
// ⛏️ MINING EXPORTS
// ============================================================

exports.getMiningStatus = getMiningStatus;
exports.claimMining = claimMining;
exports.powerBoost = powerBoost;

// ============================================================
// 🤖 PREMIUM PLUS AUTO MINING EXPORT
// ============================================================

exports.premiumPlusAutoMiningScheduler =
  premiumPlusAutoMiningScheduler;

// ============================================================
// 🎁 DAILY CHECK-IN EXPORT
// ============================================================

exports.dailyCheckIn = dailyCheckIn;

// ============================================================
// 🌌 STELLA'S WEEKLY ADVENTURE EXPORT
// ============================================================

exports.getWeeklyAdventure = getWeeklyAdventure;

// ============================================================
// 📺 ADMOB SSV EXPORT
// ============================================================

exports.adMobReward = adMobReward;

// ============================================================
// 📜 TRANSACTION HISTORY EXPORT
// ============================================================

exports.getTransactionHistory = getTransactionHistory;

// ============================================================
// 🏆 ACHIEVEMENT EXPORTS
// ============================================================

exports.getAchievements = getAchievements;
exports.getAchievementsCompleted = getAchievementsCompleted;

// ============================================================
// 👤 USER PROFILE EXPORTS
// ============================================================

exports.ensureUserProfile = ensureUserProfile;
exports.getUserProfile = getUserProfile;

// ============================================================
// 🗑️ ACCOUNT EXPORT
// ============================================================

exports.deleteAccount = deleteAccount;

// ============================================================
// 🌐 ACCOUNT DELETION REQUEST EXPORT
// ============================================================

exports.requestAccountDeletion = requestAccountDeletion;

// ============================================================
// 🔗 REFERRAL EXPORTS
// ============================================================

exports.getReferralProfile = getReferralProfile;
exports.applyReferralCode = applyReferralCode;
exports.getReferredUsers = getReferredUsers;
exports.getReferralStatus = getReferralStatus;
exports.getReferralDashboard = getReferralDashboard;
exports.validateReferralCode = validateReferralCode;

// ============================================================
// ⭐ GOOGLE PLAY SUBSCRIPTION EXPORTS
// ============================================================

exports.verifyPlaySubscription = verifyPlaySubscription;
exports.expirePremiumSubscriptions = expirePremiumSubscriptions;

// ============================================================
// 🛡️ ADMIN DASHBOARD EXPORT
// ============================================================

exports.getAdminDashboard = getAdminDashboard;

// ============================================================
// 🐱 GUILD EXPORTS
// ============================================================

exports.createGuild = createGuild;
exports.joinGuild = joinGuild;

exports.leaveGuild = leaveGuild;
exports.kickGuildMember = kickGuildMember;
exports.transferGuildLeadership = transferGuildLeadership;

// ============================================================
// 🐱 GUILD READ EXPORT
// ============================================================

exports.getGuildData = getGuildData;

// ============================================================
// 🐱 GUILD NAME MIGRATION EXPORT
// ============================================================

exports.migrateGuildNames = migrateGuildNames;
