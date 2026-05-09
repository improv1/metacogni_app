/**
 * Seed script: Creates the first super_admin account in Firebase.
 *
 * Usage:
 *   cd scripts
 *   npm install firebase-admin
 *   node seed_admin.js
 *
 * This script:
 *   1. Creates a Firebase Auth user with the email/password below
 *   2. Creates a Firestore user document with role: super_admin
 *   3. Seeds initial app data (subjects, questions, lessons, settings, missions)
 *
 * Edit the email/password below before running.
 */

const admin = require("firebase-admin");

// ===== EDIT THESE =====
const ADMIN_EMAIL = "admin@metacogni.app";
const ADMIN_PASSWORD = "Admin123!";
// =======================

const PROJECT_ID = "learning-game-app-efc57";

admin.initializeApp({ projectId: PROJECT_ID });
const db = admin.firestore();
const auth = admin.auth();

async function createAdmin() {
  console.log("Creating super_admin account...");

  // Check if user already exists
  let uid;
  try {
    const existing = await auth.getUserByEmail(ADMIN_EMAIL);
    uid = existing.uid;
    console.log(`User already exists: ${uid}`);
  } catch (e) {
    if (e.code === "auth/user-not-found") {
      const user = await auth.createUser({
        email: ADMIN_EMAIL,
        password: ADMIN_PASSWORD,
      });
      uid = user.uid;
      console.log(`Created auth user: ${uid}`);
    } else {
      throw e;
    }
  }

  // Create/update Firestore user document
  await db.collection("users").doc(uid).set({
    email: ADMIN_EMAIL,
    displayName: "Super Admin",
    role: "super_admin",
    xp: 0,
    level: 1,
    currentStreak: 0,
    bestStreak: 0,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    lastLogin: admin.firestore.FieldValue.serverTimestamp(),
  });
  console.log("Created Firestore user document with role: super_admin");

  return uid;
}

async function seedData() {
  // Check if already seeded
  const existing = await db.collection("subjects").limit(1).get();
  if (!existing.empty) {
    console.log("Data already seeded — skipping.");
    return;
  }

  console.log("Seeding initial data...");
  const batch = db.batch();

  // SUBJECTS
  const subjects = {
    pre_calculus: {
      name: "Pre-Calculus",
      icon: "calculate",
      description: "Master factorials, functions, and algebraic simplification to build your math foundation.",
      order: 1,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    gen_chem: {
      name: "General Chemistry 1",
      icon: "science",
      description: "Explore atomic structure, chemical formulas, and the building blocks of matter.",
      order: 2,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    gen_bio: {
      name: "General Biology 1",
      icon: "biotech",
      description: "Discover cell biology, DNA, and the processes that drive living organisms.",
      order: 3,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    earth_sci: {
      name: "Earth Science",
      icon: "public",
      description: "Study Earth's layers, tectonic forces, tides, and the dynamic planet we live on.",
      order: 4,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
  };

  for (const [id, data] of Object.entries(subjects)) {
    batch.set(db.collection("subjects").doc(id), data);
  }

  // QUESTIONS
  const questions = [
    { subjectId: "pre_calculus", question: "What is the value of 5! (5 factorial)?", answers: ["60", "120", "24", "720"], correctIndex: 1 },
    { subjectId: "pre_calculus", question: "Simplify: (x^2 - 9) / (x - 3)", answers: ["x + 3", "x - 3", "x^2 - 3", "x + 9"], correctIndex: 0 },
    { subjectId: "gen_chem", question: "What is the chemical formula of water?", answers: ["CO2", "H2O", "O2", "NaCl"], correctIndex: 1 },
    { subjectId: "gen_chem", question: "What is the atomic number of Carbon?", answers: ["8", "6", "12", "14"], correctIndex: 1 },
    { subjectId: "gen_bio", question: "What is the powerhouse of the cell?", answers: ["Nucleus", "Mitochondria", "Ribosome", "Golgi Body"], correctIndex: 1 },
    { subjectId: "gen_bio", question: "DNA stands for?", answers: ["Deoxyribonucleic Acid", "Dinitrogen Acid", "Deoxyribose Nucleic Atom", "Dynamic Nuclear Acid"], correctIndex: 0 },
    { subjectId: "earth_sci", question: "What layer of Earth do we live on?", answers: ["Mantle", "Core", "Crust", "Asthenosphere"], correctIndex: 2 },
    { subjectId: "earth_sci", question: "What causes tides?", answers: ["Wind", "Moon's gravity", "Earth's rotation", "Sunlight"], correctIndex: 1 },
  ];

  for (const q of questions) {
    q.createdAt = admin.firestore.FieldValue.serverTimestamp();
    batch.set(db.collection("questions").doc(), q);
  }

  // LESSONS
  const lessons = [
    { subjectId: "pre_calculus", title: "Pre-Calculus Basics", description: "Factorials, functions, and simplification", body: "In this lesson, you will learn the fundamentals of pre-calculus including factorials, polynomial functions, and algebraic simplification techniques.", imageUrls: [], links: [], xpReward: 20, order: 1 },
    { subjectId: "gen_chem", title: "Chemical Formulas", description: "Elements, compounds, and bonding", body: "Learn about the periodic table, chemical formulas, molecular structures, and the types of chemical bonds that hold matter together.", imageUrls: [], links: [], xpReward: 20, order: 1 },
    { subjectId: "gen_bio", title: "Cell Biology", description: "Organelles, DNA, and cell processes", body: "Explore the structure of cells, their organelles, how DNA encodes genetic information, and the processes of mitosis and meiosis.", imageUrls: [], links: [], xpReward: 20, order: 1 },
    { subjectId: "earth_sci", title: "Earth's Layers", description: "Crust, mantle, core, and tectonic activity", body: "Study the layers of the Earth from the thin crust to the molten core, and understand how tectonic plates drive earthquakes and volcanoes.", imageUrls: [], links: [], xpReward: 20, order: 1 },
  ];

  for (const l of lessons) {
    l.createdAt = admin.firestore.FieldValue.serverTimestamp();
    batch.set(db.collection("lessons").doc(), l);
  }

  // SETTINGS
  batch.set(db.doc("settings/global"), {
    quizQuestionCount: 2,
    xpPerCorrectAnswer: 10,
    xpPerMissionComplete: 20,
  });

  // DAILY MISSIONS
  const now = new Date();
  const today = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}-${String(now.getDate()).padStart(2, "0")}`;

  const missions = [
    { title: "Complete Pre-Calculus Quiz", type: "quiz", subjectId: "pre_calculus", date: today, xpReward: 20 },
    { title: "Complete Chemistry Quiz", type: "quiz", subjectId: "gen_chem", date: today, xpReward: 20 },
    { title: "Complete Biology Quiz", type: "quiz", subjectId: "gen_bio", date: today, xpReward: 20 },
    { title: "Complete Earth Science Quiz", type: "quiz", subjectId: "earth_sci", date: today, xpReward: 20 },
  ];

  for (const m of missions) {
    batch.set(db.collection("missions").doc(), m);
  }

  // LEADERBOARD
  batch.set(db.collection("leaderboards").doc("global"), { rankings: [] });

  await batch.commit();
  console.log("Seeded: 4 subjects, 8 questions, 4 lessons, settings, 4 missions, leaderboard");
}

async function main() {
  try {
    await createAdmin();
    await seedData();
    console.log("\nDone! You can now login with:");
    console.log(`  Email: ${ADMIN_EMAIL}`);
    console.log(`  Password: ${ADMIN_PASSWORD}`);
    process.exit(0);
  } catch (e) {
    console.error("Error:", e.message);
    process.exit(1);
  }
}

main();
