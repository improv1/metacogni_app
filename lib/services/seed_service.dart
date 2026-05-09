import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/game_models.dart';
import 'firestore_service.dart';

class SeedService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------------------------------------------------------------------------
  // RESET — wipes ALL Firestore content except (optionally) one preserved user.
  // Does NOT delete Firebase Auth accounts (client SDK cannot do that).
  // After reset, only the preserved user's doc + subcollections remain.
  // ---------------------------------------------------------------------------
  static Future<void> resetDatabase({String? preserveUid}) async {
    // Top-level collections to clear entirely.
    const topLevel = [
      'subjects',
      'questions',
      'lessons',
      'missions',
      'game_configs',
      'game_items',
      'leaderboards',
    ];

    for (final name in topLevel) {
      await _wipeCollection(_db.collection(name));
    }

    // settings/global
    try {
      await FirestoreService.settingsRef.delete();
    } catch (_) {}

    // Users (and all subcollections) — preserve `preserveUid` if given.
    final userSnap = await FirestoreService.usersRef.get();
    for (final userDoc in userSnap.docs) {
      if (userDoc.id == preserveUid) {
        // Wipe the preserved user's progress/history but keep the user doc
        // itself so they can still log in and manage things.
        for (final sub in [
          'progress',
          'quizHistory',
          'badges',
          'missionProgress',
          'dailyState',
        ]) {
          await _wipeCollection(userDoc.reference.collection(sub));
        }
        // Reset XP/level/streak on the preserved user too.
        try {
          await userDoc.reference.update({
            'xp': 0,
            'level': 1,
            'currentStreak': 0,
            'bestStreak': 0,
          });
        } catch (_) {}
        continue;
      }

      for (final sub in [
        'progress',
        'quizHistory',
        'badges',
        'missionProgress',
        'dailyState',
      ]) {
        await _wipeCollection(userDoc.reference.collection(sub));
      }
      try {
        await userDoc.reference.delete();
      } catch (_) {}
    }
  }

  // Helper: deletes every doc in a collection in 400-doc batches.
  static Future<void> _wipeCollection(CollectionReference ref) async {
    while (true) {
      final snap = await ref.limit(400).get();
      if (snap.docs.isEmpty) return;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
      if (snap.docs.length < 400) return;
    }
  }

  // ---------------------------------------------------------------------------
  // PROMOTE — change an existing user's role by email. Requires the user has
  // already registered (so a Firestore users/{uid} doc exists).
  // ---------------------------------------------------------------------------
  static Future<bool> promoteByEmail(
    String email, {
    required String role,
  }) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return false;
    final snap = await FirestoreService.usersRef
        .where('email', isEqualTo: trimmed)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return false;
    await snap.docs.first.reference.update({'role': role});
    return true;
  }

  // ---------------------------------------------------------------------------
  // (Legacy) full demo seed — only seeds if subjects collection is empty.
  // Kept for fresh installs so the app isn't blank for early demos.
  // ---------------------------------------------------------------------------
  static Future<void> seedInitialData() async {
    final subjectsSnap = await FirestoreService.subjectsRef.limit(1).get();
    if (subjectsSnap.docs.isNotEmpty) return;

    final batch = FirebaseFirestore.instance.batch();

    final subjects = {
      'pre_calculus': {
        'name': 'Pre-Calculus',
        'icon': 'calculate',
        'description':
            'Master factorials, functions, and algebraic simplification to build your math foundation.',
        'order': 1,
        'createdAt': FieldValue.serverTimestamp(),
      },
      'gen_chem': {
        'name': 'General Chemistry 1',
        'icon': 'science',
        'description':
            'Explore atomic structure, chemical formulas, and the building blocks of matter.',
        'order': 2,
        'createdAt': FieldValue.serverTimestamp(),
      },
      'gen_bio': {
        'name': 'General Biology 1',
        'icon': 'biotech',
        'description':
            'Discover cell biology, DNA, and the processes that drive living organisms.',
        'order': 3,
        'createdAt': FieldValue.serverTimestamp(),
      },
      'earth_sci': {
        'name': 'Earth Science',
        'icon': 'public',
        'description':
            'Study Earth\'s layers, tectonic forces, tides, and the dynamic planet we live on.',
        'order': 4,
        'createdAt': FieldValue.serverTimestamp(),
      },
    };

    for (final entry in subjects.entries) {
      batch.set(FirestoreService.subjectsRef.doc(entry.key), entry.value);
    }

    batch.set(FirestoreService.settingsRef, {
      'quizQuestionCount': 5,
      'xpPerCorrectAnswer': 10,
      'xpPerMissionComplete': 20,
      'attemptsPerGameComplete': 1,
      'startingDailyAttempts': 0,
      'maxAttemptsPerDay': 0,
    });

    batch.set(
      FirestoreService.leaderboardsRef.doc('global'),
      {'rankings': <Map<String, dynamic>>[]},
    );

    await batch.commit();
  }

  // ---------------------------------------------------------------------------
  // DEMO CONTENT — enables 2 interactive games per subject (Geometry Run +
  // Self-Check Sort, both playable without any item data) and seeds a short
  // lesson + Memory Match items for the four default subjects. Idempotent:
  // re-running overwrites the seeded docs in place via deterministic IDs.
  // ---------------------------------------------------------------------------
  static Future<int> seedDemoContent({String? createdBy}) async {
    // If no subjects exist yet, run the legacy initial seed first so we have
    // something to attach lessons/games to.
    final initial = await FirestoreService.subjectsRef.limit(1).get();
    if (initial.docs.isEmpty) {
      await seedInitialData();
    }

    final subjectsSnap = await FirestoreService.subjectsRef.get();
    int touched = 0;

    for (final subjectDoc in subjectsSnap.docs) {
      final subjectId = subjectDoc.id;

      // 2 baseline interactive games on every subject — both work without
      // requiring any seeded item data.
      await _db.collection('game_configs').doc(subjectId).set({
        GameType.geometryRun:
            const GameConfig(enabled: true, timeLimit: 60).toMap(),
        GameType.selfCheckSort:
            const GameConfig(enabled: true, rounds: 5).toMap(),
      }, SetOptions(merge: true));

      // Lessons + Memory Match items only for subjects we have content for.
      final pack = _seedPacks[subjectId];
      if (pack == null) {
        touched += 1;
        continue;
      }

      // Bonus game on subjects with seeded items.
      await _db.collection('game_configs').doc(subjectId).set({
        GameType.memoryMatch:
            const GameConfig(enabled: true, rounds: 6).toMap(),
      }, SetOptions(merge: true));

      // Memory Match items — deterministic IDs make the seed idempotent.
      for (var i = 0; i < pack.memoryItems.length; i++) {
        final pair = pack.memoryItems[i];
        final id = 'seed_mm_${subjectId}_${i + 1}';
        await _db.collection('game_items').doc(id).set({
          'subjectId': subjectId,
          'gameType': GameType.memoryMatch,
          'primary': pair[0],
          'secondary': pair[1],
          'createdBy': createdBy,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Short lesson, ~10–15 min with reading + highlight + TTS interaction.
      final lessonId = 'seed_${subjectId}_intro';
      await FirestoreService.lessonsRef.doc(lessonId).set({
        'subjectId': subjectId,
        'title': pack.lessonTitle,
        'description': pack.lessonDescription,
        'body': pack.lessonBody,
        'imageUrls': <String>[],
        'links': <String>[],
        'xpReward': 30,
        'order': 1,
        'createdBy': createdBy,
        'createdAt': FieldValue.serverTimestamp(),
      });

      touched += 1;
    }

    return touched;
  }

  static final Map<String, _SeedPack> _seedPacks = {
    'pre_calculus': _SeedPack(
      lessonTitle: 'Functions: The Building Blocks of Pre-Calculus',
      lessonDescription:
          'A 10-minute warm-up on functions, domain & range, slope, '
          'quadratics, and factorials — with quick reflection prompts.',
      lessonBody: _preCalcLesson,
      memoryItems: [
        ['Function', 'A rule pairing every input with exactly one output'],
        ['Domain', 'The set of all valid inputs of a function'],
        ['Range', 'The set of all possible outputs of a function'],
        ['Slope', 'The rate of change between two points on a line'],
        ['Linear function', 'A function whose graph is a straight line'],
        ['Quadratic', 'A polynomial of degree 2 (graph is a parabola)'],
        ['Factorial (n!)', 'Product of all positive integers from 1 up to n'],
        ['Polynomial', 'A sum of terms with non-negative integer exponents'],
      ],
    ),
    'gen_chem': _SeedPack(
      lessonTitle: 'Atoms, Elements, and the Building Blocks of Matter',
      lessonDescription:
          'A 10-minute primer on atomic structure, elements vs compounds, '
          'and the mole — with reflection prompts.',
      lessonBody: _genChemLesson,
      memoryItems: [
        ['Atom', 'Smallest unit of an element that retains its properties'],
        ['Element', 'A pure substance made of only one type of atom'],
        ['Compound', 'A substance formed from two or more bonded elements'],
        ['Molecule', 'A group of atoms held together by chemical bonds'],
        ['Proton', 'Positively charged particle in the atom\'s nucleus'],
        ['Electron', 'Negatively charged particle orbiting the nucleus'],
        ['Ion', 'An atom or molecule with a net electrical charge'],
        ['Mole', 'A unit equal to 6.022 × 10²³ particles of a substance'],
      ],
    ),
    'gen_bio': _SeedPack(
      lessonTitle: 'Cells: The Building Blocks of Life',
      lessonDescription:
          'A 10-minute tour of cell structure, organelles, DNA, and how '
          'cells divide — with reflection prompts.',
      lessonBody: _genBioLesson,
      memoryItems: [
        ['Cell', 'The smallest unit of life'],
        ['DNA', 'The molecule that carries an organism\'s genetic instructions'],
        ['Mitosis', 'Cell division producing two identical daughter cells'],
        [
          'Meiosis',
          'Cell division producing four genetically varied gametes',
        ],
        [
          'Photosynthesis',
          'Process plants use to make food from sunlight',
        ],
        ['Mitochondria', 'Organelle that produces ATP energy'],
        ['Ribosome', 'The site of protein synthesis in a cell'],
        ['Nucleus', 'Organelle that contains the cell\'s DNA'],
      ],
    ),
    'earth_sci': _SeedPack(
      lessonTitle: 'Earth\'s Layers and the Forces That Shape It',
      lessonDescription:
          'A 10-minute look at Earth\'s interior, plate tectonics, '
          'earthquakes, volcanoes, and tides — with reflection prompts.',
      lessonBody: _earthSciLesson,
      memoryItems: [
        ['Crust', 'The outermost solid layer of the Earth'],
        ['Mantle', 'Hot, semi-fluid layer below the crust'],
        ['Core', 'Dense iron–nickel center of the Earth'],
        [
          'Tectonic plate',
          'A massive slab of rock that makes up Earth\'s surface',
        ],
        ['Earthquake', 'Sudden shaking caused by movement in Earth\'s crust'],
        ['Volcano', 'An opening where magma reaches Earth\'s surface'],
        ['Tide', 'Periodic rise and fall of sea levels'],
        ['Erosion', 'The wearing away of land by wind, water, or ice'],
      ],
    ),
  };
}

class _SeedPack {
  final String lessonTitle;
  final String lessonDescription;
  final String lessonBody;
  final List<List<String>> memoryItems;

  const _SeedPack({
    required this.lessonTitle,
    required this.lessonDescription,
    required this.lessonBody,
    required this.memoryItems,
  });
}

const String _preCalcLesson = '''
WHAT IS A FUNCTION?

A function is a rule that pairs every input with exactly one output. Think of it like a vending machine: you put in a number, the machine follows its rule, and out comes a single result. If pressing the same button could give you two different snacks, it wouldn't be a function — the rule has to be predictable.

In math we write a function as f(x). The "x" is the input and "f(x)" is whatever the rule produces from x. So if f(x) = 2x + 3, then f(4) = 2(4) + 3 = 11. Pause for a second — what would f(0) be? Long-press this paragraph if you want to mark it for later.

DOMAIN AND RANGE

Every function has a domain (the inputs you're allowed to use) and a range (the outputs the function can produce). For f(x) = √x the domain is x ≥ 0, because the square root of a negative number isn't a real number. The range is also y ≥ 0 because square roots are never negative.

When you sketch a graph, the domain is everything along the x-axis the graph touches, and the range is everything along the y-axis. Spotting domain restrictions matters most for fractions (denominators can't be zero) and for even-root functions.

LINEAR FUNCTIONS

The simplest non-trivial functions are linear: f(x) = mx + b. The graph is a straight line. The number m is the slope (steepness), and b is the y-intercept (where the line crosses the y-axis). Slope is "rise over run" — it tells you how much y changes for every 1 you add to x.

Try this without scrolling: a line has slope 2 and y-intercept −1. What's f(3)? (2 × 3 − 1 = 5.) If the slope were negative the line would lean the other way. If the slope were 0 you'd have a flat horizontal line.

QUADRATIC FUNCTIONS

Next come quadratics: f(x) = ax² + bx + c. Their graph is a parabola — a U-shape, or an upside-down U if a is negative. The "vertex" is the lowest or highest point. Quadratics show up everywhere: the path of a thrown ball, the area of a square as its side grows, the cross-section of a satellite dish.

Two key tools for quadratics are factoring and the quadratic formula. Both find the x-values where f(x) = 0 — the "roots" or "x-intercepts." A quadratic can have two real roots, one repeated root, or no real roots at all (in which case the parabola never touches the x-axis).

POLYNOMIALS AND BEYOND

A polynomial is a sum of terms like aₙxⁿ + aₙ₋₁xⁿ⁻¹ + … + a₀, where the exponents are non-negative integers. Linear functions are degree 1, quadratics are degree 2, cubics are degree 3, and so on. The degree controls how many "wiggles" a graph can have at most: a degree-n polynomial has at most n − 1 turning points.

FACTORIALS — THE OTHER BUILDING BLOCK

Factorials don't look like functions at first, but they're a key tool in pre-calc. The factorial of a positive integer n, written n!, is the product of every integer from 1 up to n. So 5! = 1 × 2 × 3 × 4 × 5 = 120. By convention 0! = 1.

Factorials grow incredibly fast. Compare 5! = 120, 10! = 3,628,800, and 15! = over a trillion. They show up when counting arrangements ("how many ways can I order 5 books?"), in probability formulas, and later in calculus when you build power series.

REFLECT BEFORE MOVING ON

Could you explain "function" to a younger student in two sentences? Could you compute f(2) for f(x) = x² − 3 in your head? (Answer: 4 − 3 = 1.) Could you describe the difference between domain and range without peeking?

If you hesitated on any of those, scroll back and re-read the section that felt fuzzy. Tap the speaker button at the top to listen to this lesson while you walk around. When you're confident, tap "Mark complete" to lock in the XP and unlock the games for this subject.
''';

const String _genChemLesson = '''
WHAT IS MATTER MADE OF?

Everything around you — air, water, your phone, your skin — is made of matter, and all matter is built from atoms. An atom is the smallest piece of an element that still behaves like that element. A single atom of gold still has the chemistry of gold. Break it apart further and you don't get gold any more, you get the building blocks all atoms share: protons, neutrons, and electrons.

INSIDE THE ATOM

A proton is a positively charged particle. A neutron carries no charge. Together they pack tightly into the nucleus at the center of the atom. Whirling around the nucleus in cloud-like regions are electrons — tiny, negatively charged particles that account for almost all of an atom's chemical behavior.

The number of protons in the nucleus is called the atomic number, and it's the atom's identity card. Six protons? Carbon. Eight protons? Oxygen. If you change the number of protons, you change the element. The number of neutrons can vary, producing isotopes (same element, different mass). The number of electrons usually equals the number of protons, but if it doesn't, you've got an ion — an atom with a net positive or negative charge.

ELEMENTS, COMPOUNDS, AND MOLECULES

An element is a pure substance made of only one type of atom. Hydrogen, oxygen, gold, iron — all elements. The periodic table is a giant catalog of every known element, organized by atomic number and chemical behavior.

A compound is what you get when atoms of different elements bond together in a fixed ratio. Water is the classic example: every water molecule is exactly two hydrogen atoms bonded to one oxygen atom (H₂O). Notice the words "molecule" and "compound" both apply here. A molecule is any group of atoms held together by chemical bonds; a compound is a molecule made from at least two different elements.

Pause: is O₂ a molecule? Is it a compound? (Yes to molecule, no to compound — both atoms are oxygen.) This is exactly the kind of distinction that trips students up early on.

THE LANGUAGE OF CHEMICAL FORMULAS

A formula like CO₂ tells you exactly what's in a molecule: one carbon atom bonded to two oxygen atoms. The little subscript number applies only to the symbol it follows. In a balanced reaction like 2H₂ + O₂ → 2H₂O, the big number in front (the "coefficient") tells you how many copies of each molecule are involved. Counting atoms on each side of the arrow is a key skill — and a constant source of arithmetic mistakes, so go slow.

THE MOLE — CHEMISTRY'S COUNTING UNIT

Atoms are tiny, so chemists rarely deal with single atoms. Instead they use the mole, which is just a name for a particular huge number: 6.022 × 10²³ particles. That number — Avogadro's number — was chosen so that one mole of carbon-12 weighs exactly 12 grams.

Why bother? Because the mole lets you connect two scales: the invisible world of atoms and the lab-bench world of grams. If a recipe needs 2 moles of hydrogen and 1 mole of oxygen to make 2 moles of water, you can convert that to grams using each element's atomic mass — and now you can actually weigh out the right amounts.

REFLECT BEFORE MOVING ON

In your own words: what's the difference between an atom and a molecule? Between a molecule and a compound? Why does an ion have a charge while a normal atom doesn't? If you can answer those three, you're set up for the rest of General Chemistry 1.

Use the speaker button at the top if you want to hear the lesson read aloud while you walk around the room — sometimes hearing the words helps the ideas click. When you're ready, tap "Mark complete" to earn the XP and unlock the games for this subject.
''';

const String _genBioLesson = '''
WHAT IS A CELL?

A cell is the smallest unit of life. Every living thing on Earth — bacteria, mushrooms, redwood trees, blue whales, you — is made of one or more cells. A cell is small enough that most of them are invisible to the naked eye, but big enough that a single one contains an extraordinary little factory of molecules cooperating to keep itself alive.

Three things make something a cell: it's enclosed by a membrane, it has its own genetic material, and it can carry out its own metabolism (breaking down fuel, building new molecules, responding to its environment).

PROKARYOTES VS EUKARYOTES

Cells come in two big flavors. Prokaryotes (bacteria and archaea) are simpler and smaller — their DNA floats freely in the cell, with no separate compartment for it. Eukaryotes (plants, animals, fungi, protists) are bigger and more complex, and their DNA lives inside a special compartment called the nucleus.

The word "eukaryote" literally means "true nucleus." If you're a plant or animal, you're made of eukaryotic cells. If you're a bacterium, you're a single prokaryote.

THE KEY ORGANELLES

Inside a eukaryotic cell are tiny structures called organelles, each with a job. A few you should know:

The nucleus stores the cell's DNA — the master copy of the instructions for building and running the cell. Nothing leaves or enters the nucleus by accident; it's wrapped in its own double membrane.

The mitochondria are the "power plants." They take in fuel (often glucose) and oxygen, and produce a molecule called ATP — the energy currency every other process in the cell spends. Cells that work hard, like muscle cells, have lots of mitochondria.

Ribosomes are tiny machines that build proteins by reading instructions copied from the DNA. Some float free in the cell, others are attached to a network of folded membranes called the endoplasmic reticulum.

Plant cells also have chloroplasts, where photosynthesis happens — the process of using sunlight to turn water and CO₂ into glucose and oxygen. That's the green coloring you see in leaves.

DNA — THE INSTRUCTION MANUAL

DNA is a long molecule shaped like a twisted ladder (the famous "double helix"). The rungs of the ladder are made of four chemical "letters": A, T, C, G. The order of those letters spells out genes, and genes are the instructions for making proteins. Proteins, in turn, do almost everything in your body — from carrying oxygen in your blood to digesting your lunch to detecting light in your eyes.

When a cell divides, it has to copy all of its DNA so each daughter cell gets a complete instruction manual. That's where cell division comes in.

MITOSIS VS MEIOSIS

Mitosis is the everyday cell division. One cell becomes two genetically identical daughter cells. Your skin cells, blood cells, and most other body cells use mitosis to grow, repair injuries, and replace worn-out cells.

Meiosis is special — it's how the body makes sex cells (sperm and egg). It produces four daughter cells, each with half the normal number of chromosomes, and shuffles the genes along the way. That shuffle is why siblings look similar but never identical (unless they're identical twins).

REFLECT BEFORE MOVING ON

Without scrolling: what's the difference between a prokaryote and a eukaryote? Where does a cell store its DNA? What does ATP do? If a cell needs to repair a cut on your skin, would it use mitosis or meiosis?

If any of those felt shaky, scroll back. The TTS button at the top will read the whole lesson out loud — useful while you're commuting or doing dishes. When you're ready, tap "Mark complete" for XP and unlock the games for this subject.
''';

const String _earthSciLesson = '''
EARTH IS A LAYERED PLANET

If you could slice Earth in half, you'd see distinct layers stacked from the surface down to the center. They formed billions of years ago, while the young Earth was still hot and molten — denser materials sank to the middle, lighter ones floated upward. The result is the structure we live on top of today.

THE CRUST, MANTLE, AND CORE

The crust is the thin, brittle outer shell — the part you walk on. Under continents it's roughly 30–50 km thick; under the oceans it can be as thin as 5–10 km. The crust is solid rock, but compared to what's underneath it's barely a skin on an apple.

Below the crust is the mantle, a thick layer (about 2,900 km deep) of hot, dense rock. The upper mantle behaves rigidly with the crust above it; the deeper mantle is so hot that, on geological timescales, it flows slowly like extremely thick honey. That slow flow is the engine that drives most of the dramatic things that happen on Earth's surface.

At the very center is the core, made mostly of iron and nickel. The outer core is liquid — its swirling motion is what generates Earth's magnetic field. The inner core, despite being the hottest part of the planet (around 5,000°C), is solid because the pressure on it is so enormous it can't melt.

PLATE TECTONICS

The crust isn't a single sheet — it's broken into giant slabs called tectonic plates. There are about a dozen major ones, plus many smaller ones, and they slowly move on top of the flowing mantle below. They drift only a few centimeters per year — about as fast as your fingernails grow — but over millions of years that's enough to rearrange continents.

Where two plates meet, things get interesting. They can pull apart (a "divergent" boundary, where new crust forms — like the mid-Atlantic ridge). They can crash into each other (a "convergent" boundary — building mountains like the Himalayas, or shoving one plate down beneath the other to create deep ocean trenches). Or they can grind past each other (a "transform" boundary — like California's San Andreas fault).

EARTHQUAKES AND VOLCANOES

Most earthquakes happen where plates meet. Stress builds up as the plates push against each other. When the rock finally fractures, it releases energy as seismic waves — that's the shaking you feel. The point underground where the rupture starts is the "focus"; the point on the surface directly above is the "epicenter."

Volcanoes also tend to cluster along plate boundaries — especially where one plate dives beneath another. As the descending plate heats up, it releases water and other compounds that lower the melting point of the surrounding rock, producing magma. When magma reaches the surface, it erupts as lava.

The "Ring of Fire" around the Pacific is a giant arc of plate boundaries — and consequently the most volcanically and seismically active region on Earth.

TIDES AND THE MOON

Earth's surface is shaped from below by tectonics, but it's also nudged from above by the Moon. The Moon's gravity pulls on Earth's oceans, and because Earth rotates underneath that pull, most coastlines see two high tides and two low tides each day. The Sun also contributes, but the Moon is closer, so it dominates.

When the Sun, Moon, and Earth line up (during full moons and new moons), their pulls add together and tides reach their largest swing — "spring tides." When the Sun and Moon pull at right angles to each other (during quarter moons), the tides are gentlest — "neap tides."

REFLECT BEFORE MOVING ON

Without scrolling: what are the three main layers of Earth, in order from outside to inside? Why is the inner core solid even though it's hotter than the liquid outer core? Why does the Pacific see so many earthquakes and volcanoes? Why are some tides bigger than others?

If any answer felt shaky, scroll back. Use the speaker button at the top to hear the lesson read aloud, and tap "Mark complete" when you're ready to claim the XP and unlock the games for this subject.
''';
