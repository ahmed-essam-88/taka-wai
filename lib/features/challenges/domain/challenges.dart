enum ChallengeKind { daily, weekly, monthly }

/// How a challenge is completed.
/// manual: the user confirms they did it (honest self-report, no sensor).
/// auto: evaluated from the app's own data.
enum Verify { manual, autoUnderTarget, autoDevicesAdded, autoLessonDone }

class Challenge {
  final String id;
  final ChallengeKind kind;
  final int points;
  final Verify verify;
  const Challenge(this.id, this.kind, this.points, this.verify);
}

const challengeList = <Challenge>[
  Challenge('d_lights', ChallengeKind.daily, 10, Verify.manual),
  Challenge('d_standby', ChallengeKind.daily, 10, Verify.manual),
  Challenge('d_ac', ChallengeKind.daily, 15, Verify.manual),
  Challenge('d_lesson', ChallengeKind.daily, 10, Verify.autoLessonDone),
  Challenge('w_devices', ChallengeKind.weekly, 40, Verify.autoDevicesAdded),
  Challenge('w_unplug', ChallengeKind.weekly, 40, Verify.manual),
  Challenge('w_laundry', ChallengeKind.weekly, 30, Verify.manual),
  Challenge('m_target', ChallengeKind.monthly, 150, Verify.autoUnderTarget),
  Challenge('m_led', ChallengeKind.monthly, 100, Verify.manual),
];

class BadgeDef {
  final String id;
  final int needPoints; // 0 = other rule
  const BadgeDef(this.id, this.needPoints);
}

const badgeList = <BadgeDef>[
  BadgeDef('b_first', 0), // first completed challenge
  BadgeDef('b_50', 50),
  BadgeDef('b_150', 150),
  BadgeDef('b_300', 300),
  BadgeDef('b_quiz', 0), // first perfect quiz
  BadgeDef('b_streak3', 0), // 3 distinct days with a completion
];
