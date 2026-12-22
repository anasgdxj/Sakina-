const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const { test, before, after, beforeEach } = require("node:test");
const fs = require("node:fs");

let testEnv;
const PROJECT_ID = process.env.GCP_PROJECT || "demo-no-project";
const ALICE_UID = "alice_uid_001";
const BOB_UID = "bob_uid_002";

const [emulatorHost, emulatorPortStr] = (process.env.FIRESTORE_EMULATOR_HOST || "127.0.0.1:8085").split(":");
const emulatorPort = parseInt(emulatorPortStr, 10);

before(async () => {
  const rules = fs.readFileSync("./firestore.rules", "utf8");
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules,
      host: emulatorHost,
      port: emulatorPort,
    },
  });
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

beforeEach(async () => {
  if (testEnv) {
    await testEnv.clearFirestore();
  }
});

function validProfile(uid) {
  const now = new Date(Date.now() - 2000);
  return {
    userId: uid,
    displayName: "أنس",
    language: "ar",
    themeMode: "dark",
    calculationMethod: "UMM_AL_QURA",
    cityName: "Makkah",
    latitude: 21.4225,
    longitude: 39.8262,
    dailyQuranGoalPages: 4,
    lastReadSurah: 1,
    lastReadAyah: 1,
    tasbihTotalCount: 33,
    notificationsEnabled: true,
    createdAt: now,
    updatedAt: now,
  };
}

test("Unauthenticated users are denied all access", async () => {
  const unauth = testEnv.unauthenticatedContext().firestore();
  await assertFails(unauth.collection("users").doc(ALICE_UID).get());
  await assertFails(unauth.collection("users").doc(ALICE_UID).set(validProfile(ALICE_UID)));
  await assertFails(unauth.collection("users").doc(ALICE_UID).collection("bookmarks").get());
});

test("User profile create, partial update, shadow field & cross-user isolation", async () => {
  const alice = testEnv.authenticatedContext(ALICE_UID).firestore();
  const bob = testEnv.authenticatedContext(BOB_UID).firestore();

  await assertSucceeds(alice.collection("users").doc(ALICE_UID).set(validProfile(ALICE_UID)));
  await assertSucceeds(alice.collection("users").doc(ALICE_UID).get());

  // Partial update allowed
  await assertSucceeds(
    alice.collection("users").doc(ALICE_UID).update({
      lastReadSurah: 2,
      lastReadAyah: 255,
      updatedAt: new Date(Date.now() - 500),
    })
  );

  // Shadow field rejected
  await assertFails(
    alice.collection("users").doc(ALICE_UID).update({
      isAdmin: true,
      updatedAt: new Date(Date.now() - 500),
    })
  );

  // Future timestamp rejected
  await assertFails(
    alice.collection("users").doc(ALICE_UID).update({
      cityName: "Madinah",
      updatedAt: new Date(Date.now() + 60000),
    })
  );

  // Cross-user read & write rejected
  await assertFails(bob.collection("users").doc(ALICE_UID).get());
  await assertFails(bob.collection("users").doc(ALICE_UID).set(validProfile(ALICE_UID)));
});

test("Bookmarks create, list, update note, and reject id field or cross-user", async () => {
  const alice = testEnv.authenticatedContext(ALICE_UID).firestore();
  const bob = testEnv.authenticatedContext(BOB_UID).firestore();
  const now = new Date(Date.now() - 2000);

  await assertSucceeds(
    alice.collection("users").doc(ALICE_UID).collection("bookmarks").doc("bm_1").set({
      userId: ALICE_UID,
      itemType: "QURAN_AYAH",
      title: "سورة البقرة - آية ٢٥٥",
      subtitle: "آية الكرسي",
      surahNumber: 2,
      ayahNumber: 255,
      referenceId: "2:255",
      createdAt: now,
      updatedAt: now,
    })
  );

  await assertSucceeds(alice.collection("users").doc(ALICE_UID).collection("bookmarks").get());
  await assertSucceeds(
    alice.collection("users").doc(ALICE_UID).collection("bookmarks").doc("bm_1").update({
      note: "للتدبر اليومي",
      updatedAt: new Date(Date.now() - 500),
    })
  );

  // Reject redundant @DocumentId `id` field
  await assertFails(
    alice.collection("users").doc(ALICE_UID).collection("bookmarks").doc("bm_2").set({
      id: "bm_2",
      userId: ALICE_UID,
      itemType: "QURAN_AYAH",
      title: "الفاتحة",
      subtitle: "الآية ١",
      surahNumber: 1,
      ayahNumber: 1,
      referenceId: "1:1",
      createdAt: now,
      updatedAt: now,
    })
  );

  await assertFails(bob.collection("users").doc(ALICE_UID).collection("bookmarks").get());
});

test("Khatmah plans enforce progress bounds and terminal COMPLETED lock", async () => {
  const alice = testEnv.authenticatedContext(ALICE_UID).firestore();
  const now = new Date(Date.now() - 2000);

  await assertSucceeds(
    alice.collection("users").doc(ALICE_UID).collection("khatmahPlans").doc("plan_1").set({
      userId: ALICE_UID,
      title: "ختمة الشهر المبارك",
      planType: "KHATMAH",
      targetDays: 30,
      completedPages: 20,
      totalPages: 604,
      dailyTargetPages: 20,
      status: "ACTIVE",
      createdAt: now,
      updatedAt: now,
    })
  );

  await assertSucceeds(
    alice.collection("users").doc(ALICE_UID).collection("khatmahPlans").doc("plan_1").update({
      completedPages: 604,
      status: "COMPLETED",
      updatedAt: new Date(Date.now() - 500),
    })
  );

  // Terminal state lock prevents post-completion mutation
  await assertFails(
    alice.collection("users").doc(ALICE_UID).collection("khatmahPlans").doc("plan_1").update({
      completedPages: 100,
      status: "ACTIVE",
      updatedAt: new Date(Date.now() - 200),
    })
  );
});

test("Habit logs enforce dateKey format and custom dhikrs enforce limits", async () => {
  const alice = testEnv.authenticatedContext(ALICE_UID).firestore();
  const now = new Date(Date.now() - 2000);

  await assertSucceeds(
    alice.collection("users").doc(ALICE_UID).collection("habitLogs").doc("2026-12-13").set({
      userId: ALICE_UID,
      dateKey: "2026-12-13",
      fajrDone: true,
      dhuhrDone: true,
      asrDone: false,
      maghribDone: false,
      ishaDone: false,
      quranPagesRead: 4,
      morningAdhkarDone: true,
      eveningAdhkarDone: false,
      tasbihCount: 99,
      charityOrGoodDeed: true,
      createdAt: now,
      updatedAt: now,
    })
  );

  // Invalid dateKey rejected
  await assertFails(
    alice.collection("users").doc(ALICE_UID).collection("habitLogs").doc("bad_key").set({
      userId: ALICE_UID,
      dateKey: "bad_key",
      fajrDone: true,
      dhuhrDone: false,
      asrDone: false,
      maghribDone: false,
      ishaDone: false,
      quranPagesRead: 0,
      morningAdhkarDone: false,
      eveningAdhkarDone: false,
      tasbihCount: 0,
      charityOrGoodDeed: false,
      createdAt: now,
      updatedAt: now,
    })
  );

  await assertSucceeds(
    alice.collection("users").doc(ALICE_UID).collection("customDhikrs").doc("d_1").set({
      userId: ALICE_UID,
      arabicText: "سبحان الله وبحمده",
      sourceNote: "متفق عليه",
      targetCount: 100,
      currentCount: 33,
      createdAt: now,
      updatedAt: now,
    })
  );
});


test("Habit log updates preserve owner/date identity and reject cross-user writes", async () => {
  const alice = testEnv.authenticatedContext(ALICE_UID).firestore();
  const bob = testEnv.authenticatedContext(BOB_UID).firestore();
  const ref = alice.collection("users").doc(ALICE_UID)
      .collection("habitLogs").doc("2026-12-13");
  const now = new Date(Date.now() - 2000);

  await assertSucceeds(ref.set({
    userId: ALICE_UID,
    dateKey: "2026-12-13",
    fajrDone: true,
    dhuhrDone: true,
    asrDone: false,
    maghribDone: false,
    ishaDone: false,
    quranPagesRead: 4,
    morningAdhkarDone: true,
    eveningAdhkarDone: false,
    tasbihCount: 99,
    charityOrGoodDeed: true,
    createdAt: now,
    updatedAt: now,
  }));

  await assertSucceeds(ref.update({
    quranPagesRead: 5,
    updatedAt: new Date(Date.now() - 500),
  }));

  await assertFails(ref.update({
    dateKey: "2026-12-14",
    updatedAt: new Date(Date.now() - 400),
  }));

  await assertFails(ref.update({
    userId: BOB_UID,
    updatedAt: new Date(Date.now() - 300),
  }));

  await assertFails(
    bob.collection("users").doc(ALICE_UID)
      .collection("habitLogs").doc("2026-12-13")
      .update({ quranPagesRead: 6, updatedAt: new Date(Date.now() - 200) })
  );
});

test("Custom dhikr bounds, immutable identity and cross-user isolation", async () => {
  const alice = testEnv.authenticatedContext(ALICE_UID).firestore();
  const bob = testEnv.authenticatedContext(BOB_UID).firestore();
  const ref = alice.collection("users").doc(ALICE_UID)
      .collection("customDhikrs").doc("d_1");
  const now = new Date(Date.now() - 2000);

  await assertSucceeds(ref.set({
    userId: ALICE_UID,
    arabicText: "سبحان الله وبحمده",
    sourceNote: "متفق عليه",
    targetCount: 100,
    currentCount: 33,
    createdAt: now,
    updatedAt: now,
  }));

  await assertSucceeds(ref.update({
    currentCount: 34,
    updatedAt: new Date(Date.now() - 500),
  }));

  await assertFails(ref.update({
    targetCount: 0,
    updatedAt: new Date(Date.now() - 400),
  }));

  await assertFails(ref.update({
    targetCount: 10001,
    updatedAt: new Date(Date.now() - 350),
  }));

  await assertFails(ref.update({
    currentCount: -1,
    updatedAt: new Date(Date.now() - 300),
  }));

  await assertFails(ref.update({
    currentCount: 100001,
    updatedAt: new Date(Date.now() - 250),
  }));

  await assertFails(ref.update({
    userId: BOB_UID,
    updatedAt: new Date(Date.now() - 200),
  }));

  await assertFails(ref.update({
    createdAt: new Date(Date.now() - 1000),
    updatedAt: new Date(Date.now() - 150),
  }));

  await assertFails(ref.update({
    isAdmin: true,
    updatedAt: new Date(Date.now() - 100),
  }));

  await assertFails(
    bob.collection("users").doc(ALICE_UID)
      .collection("customDhikrs").doc("d_1").get()
  );

  await assertFails(
    bob.collection("users").doc(ALICE_UID)
      .collection("customDhikrs").doc("d_1")
      .update({ currentCount: 35, updatedAt: new Date(Date.now() - 50) })
  );

  await assertSucceeds(ref.delete());
});
