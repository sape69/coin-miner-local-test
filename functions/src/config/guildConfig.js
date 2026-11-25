
"use strict";

// ============================================================
// 🐱 STELLURIINI - GUILDS CONFIG
// ============================================================

const GUILD_MAX_MEMBERS = 20;
const GUILD_MIN_MEMBERS = 1;

const GUILD_LEADER_ROLE = "leader";
const GUILD_MEMBER_ROLE = "member";

// Verified activity within the last 30 minutes.
const GUILD_ACTIVE_WINDOW_MS = 30 * 60 * 1000;

// ============================================================
// ⚡ GUILD MINING BONUS TIERS
// ============================================================
//
// 1 active member    = 0%
// 2-5 active members = 5%
// 6-10 active members = 10%
// 11-16 active members = 15%
// 17-20 active members = 20%
//
// ============================================================

const GUILD_BONUS_TIERS = [
  {
    minActiveMembers: 1,
    bonusPercent: 0,
  },
  {
    minActiveMembers: 2,
    bonusPercent: 5,
  },
  {
    minActiveMembers: 6,
    bonusPercent: 10,
  },
  {
    minActiveMembers: 11,
    bonusPercent: 15,
  },
  {
    minActiveMembers: 17,
    bonusPercent: 20,
  },
];

// ============================================================
// 🎟️ INVITE CODE
// ============================================================

const GUILD_INVITE_CODE_LENGTH = 8;

const GUILD_INVITE_CODE_CHARACTERS =
  "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

// ============================================================
// 🔄 GUILD SWITCHING
// ============================================================

const GUILD_SWITCH_COOLDOWN_MS =
  24 * 60 * 60 * 1000;

// ============================================================
// 🛡️ SECURITY LIMITS
// ============================================================

const GUILD_CREATION_COOLDOWN_MS =
  24 * 60 * 60 * 1000;

// ============================================================
// 📦 EXPORTS
// ============================================================

module.exports = {
  GUILD_MAX_MEMBERS,
  GUILD_MIN_MEMBERS,

  GUILD_LEADER_ROLE,
  GUILD_MEMBER_ROLE,

  GUILD_ACTIVE_WINDOW_MS,

  GUILD_BONUS_TIERS,

  GUILD_INVITE_CODE_LENGTH,
  GUILD_INVITE_CODE_CHARACTERS,

  GUILD_SWITCH_COOLDOWN_MS,
  GUILD_CREATION_COOLDOWN_MS,
};
