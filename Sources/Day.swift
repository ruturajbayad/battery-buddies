import EventKit
import Foundation

/// Your next meeting, from the Mac's calendar. Only looks after you say yes, and only reads.
final class Day {
    static let shared = Day()
    struct Meeting: Equatable { var name: String, start: Date, end: Date, link: URL? }
    private let store = EKEventStore()
    private(set) var next: Meeting?
    var changed: () -> Void = {}
    private var watch: NSObjectProtocol?

    static var status: EKAuthorizationStatus { EKEventStore.authorizationStatus(for: .event) }
    static var allowed: Bool { if #available(macOS 14, *) { return status == .fullAccess }; return status.rawValue == 3 }
    static var refused: Bool { !allowed && status != .notDetermined }

    func start() {
        guard Day.allowed else { return }
        if watch == nil { watch = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in self?.look() } }
        look()
    }
    func ask(_ then: @escaping (Bool) -> Void) {
        let done: (Bool, Error?) -> Void = { ok, _ in DispatchQueue.main.async { if ok { self.start() }; then(ok) } }
        if #available(macOS 14, *) { store.requestFullAccessToEvents(completion: done) } else { store.requestAccess(to: .event, completion: done) }
    }
    func look() {
        guard Day.allowed else { return }
        let now = Date(), list = store.events(matching: store.predicateForEvents(withStart: now, end: now.addingTimeInterval(6*3600), calendars: nil))
        let was = next
        next = list.filter { e in
            !e.isAllDay && e.status != .canceled && e.endDate > now && e.endDate.timeIntervalSince(e.startDate) <= 6*3600
                && e.attendees?.first { $0.isCurrentUser }?.participantStatus != .declined
        }.min { $0.startDate < $1.startDate }.map { e in
            Meeting(name: (e.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Meeting" : e.title!, start: e.startDate, end: e.endDate, link: Day.link([e.url?.absoluteString, e.location, e.notes]))
        }
        if next != was { changed() }
    }
    private static let hosts = ["zoom.us", "zoom.com", "meet.google.com", "teams.microsoft.com", "teams.live.com", "webex.com", "facetime.apple.com", "whereby.com", "around.co", "meet.jit.si"]
    /// The first link that is really a video call. Anything else in an invitation is ignored.
    static func link(_ texts: [String?]) -> URL? {
        let find = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        for t in texts.compactMap({ $0 }) { for m in find?.matches(in: t, range: NSRange(t.startIndex..., in: t)) ?? [] {
            if let u = m.url, u.scheme == "https", u.user == nil, let h = u.host?.lowercased(), hosts.contains(where: { h == $0 || h.hasSuffix("." + $0) }) { return u }
        } }
        return nil
    }
}
