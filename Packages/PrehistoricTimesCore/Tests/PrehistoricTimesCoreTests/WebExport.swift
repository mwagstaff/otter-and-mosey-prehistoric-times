import Foundation
import Testing

@testable import PrehistoricTimesCore

@Test func exportWebAdventure() throws {
  guard let folder = ProcessInfo.processInfo.environment["WEB_EXPORT"] else { return }
  let dir = URL(fileURLWithPath: folder)
  func lines(_ list: [DialogueLine]) -> [[String: String]] {
    list.map { ["speaker": $0.speaker.rawValue, "text": $0.text, "voice": $0.audioKey ?? ""] }
  }
  var ending = [DialogueLine]()
  if let finale = Catalog.shared.finale {
    ending = finale.opening
    ending += Catalog.shared.islands.compactMap { finale.guardians[$0.id] }
    ending += finale.thanks
    ending += finale.photo
    ending += finale.countdown ?? []
    ending += finale.after
  }
  var levels = [[String: Any]]()
  for zone in Catalog.shared.islands {
    for level in zone.levels {
      let rounds = (1...12).map { seed in
        var session = ChallengeSession(level: level, learner: LearnerModel(), seed: UInt64(seed))
        var questions = [[String: Any]]()
        while let q = session.next() {
          questions.append([
            "key": q.key, "prompt": q.prompt, "answer": q.answer, "choices": q.choices,
            "help": [q.hint], "speech": [q.audioKey ?? ""], "kind": level.mode.rawValue,
          ])
          _ = session.complete(q, firstTry: true, seconds: 3, usedHint: false)
        }
        return questions
      }
      try JSONSerialization.data(withJSONObject: rounds, options: .sortedKeys).write(
        to: dir.appendingPathComponent(level.id + ".json"))
      levels.append([
        "id": level.id, "room": zone.name, "bg": zone.id, "title": level.title,
        "blurb": level.blurb, "roar": zone.roar, "partArt": zone.part,
        "phases": lines(zone.guardian.phases),
        "intro": lines(level.intro), "boss": zone.guardian.kind, "reward": level.reward ?? "",
        "outro": lines(
          (level.mode == .guardian ? zone.guardian.befriended : []) + level.outro),
        "fact": level.fact?.text ?? "",
        "factVoice": level.fact?.audioKey ?? "",
        "part": level.mode == .guardian ? zone.partName : "",
      ])
    }
  }
  try JSONSerialization.data(
    withJSONObject: [
      "ending": lines(ending), "levels": levels, "windUpAt": Catalog.shared.intro.count,
      "opening": lines(Catalog.shared.intro + Catalog.shared.introAfter),
    ], options: .sortedKeys
  ).write(to: dir.appendingPathComponent("game.json"))
}
