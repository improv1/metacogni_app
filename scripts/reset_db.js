/**
 * Reset script: wipes all Firestore content for the project.
 *
 * Relies on GOOGLE_APPLICATION_CREDENTIALS pointing at a service-account JSON
 * (the Makefile sets this for you).
 *
 * What it does:
 *   - Deletes every doc in the top-level content collections
 *   - Deletes settings/global
 *   - Deletes every user doc and its subcollections
 *
 * What it does NOT do:
 *   - Delete Firebase Auth accounts. Those persist; rerun seed_admin.js after
 *     reset and the super_admin's Firestore doc will be recreated against
 *     the same Auth uid.
 */

const admin = require("firebase-admin");

const PROJECT_ID = "learning-game-app-efc57";

admin.initializeApp({ projectId: PROJECT_ID });
const db = admin.firestore();

const TOP_LEVEL = [
  "subjects",
  "questions",
  "lessons",
  "missions",
  "game_configs",
  "game_items",
  "leaderboards",
];

const USER_SUBCOLLECTIONS = [
  "progress",
  "quizHistory",
  "badges",
  "missionProgress",
  "dailyState",
];

async function deleteCollection(ref, batchSize = 400) {
  let total = 0;
  while (true) {
    const snap = await ref.limit(batchSize).get();
    if (snap.empty) return total;
    const batch = db.batch();
    snap.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
    total += snap.size;
    if (snap.size < batchSize) return total;
  }
}

async function main() {
  console.log(`Resetting Firestore for project: ${PROJECT_ID}`);

  for (const c of TOP_LEVEL) {
    const n = await deleteCollection(db.collection(c));
    console.log(`  cleared ${c.padEnd(14)} (${n} docs)`);
  }

  try {
    await db.doc("settings/global").delete();
    console.log("  cleared settings/global");
  } catch (_) {
    // already absent
  }

  const users = await db.collection("users").get();
  let userCount = 0;
  for (const u of users.docs) {
    for (const sub of USER_SUBCOLLECTIONS) {
      await deleteCollection(u.ref.collection(sub));
    }
    await u.ref.delete();
    userCount += 1;
  }
  console.log(`  cleared users         (${userCount} docs, Auth accounts preserved)`);

  console.log("Reset complete.");
  process.exit(0);
}

main().catch((e) => {
  console.error("Reset failed:", e.message || e);
  process.exit(1);
});
