import SwiftUI
import AuthenticationServices
import CryptoKit

// MARK: - Data

struct TZEntry: Identifiable, Hashable {
    let id: String
    let label: String
    let identifier: String
    let offset: Double
    let stdAbbr: String
    let dstAbbr: String?

    var timeZone: TimeZone { TimeZone(identifier: identifier) ?? .current }

    /// Returns the correct abbreviation for a given date (handles DST)
    func abbreviation(for date: Date) -> String {
        if let dst = dstAbbr, timeZone.isDaylightSavingTime(for: date) {
            return dst
        }
        return stdAbbr
    }
}

let timezones: [TZEntry] = [
    TZEntry(id: "honolulu", label: "Honolulu (HST)", identifier: "Pacific/Honolulu", offset: -10, stdAbbr: "HST", dstAbbr: nil),
    TZEntry(id: "anchorage", label: "Anchorage (AKST)", identifier: "America/Anchorage", offset: -9, stdAbbr: "AKST", dstAbbr: "AKDT"),
    TZEntry(id: "losangeles", label: "Los Angeles (PST)", identifier: "America/Los_Angeles", offset: -8, stdAbbr: "PST", dstAbbr: "PDT"),
    TZEntry(id: "denver", label: "Denver (MST)", identifier: "America/Denver", offset: -7, stdAbbr: "MST", dstAbbr: "MDT"),
    TZEntry(id: "slc", label: "Salt Lake City (MST)", identifier: "America/Denver", offset: -7, stdAbbr: "MST", dstAbbr: "MDT"),
    TZEntry(id: "phoenix", label: "Phoenix (MST)", identifier: "America/Phoenix", offset: -7, stdAbbr: "MST", dstAbbr: nil),
    TZEntry(id: "chicago", label: "Chicago (CST)", identifier: "America/Chicago", offset: -6, stdAbbr: "CST", dstAbbr: "CDT"),
    TZEntry(id: "minneapolis", label: "Minneapolis (CST)", identifier: "America/Chicago", offset: -6, stdAbbr: "CST", dstAbbr: "CDT"),
    TZEntry(id: "newyork", label: "New York (EST)", identifier: "America/New_York", offset: -5, stdAbbr: "EST", dstAbbr: "EDT"),
    TZEntry(id: "saopaulo", label: "São Paulo (BRT)", identifier: "America/Sao_Paulo", offset: -3, stdAbbr: "BRT", dstAbbr: nil),
    TZEntry(id: "london", label: "London (GMT)", identifier: "Europe/London", offset: 0, stdAbbr: "GMT", dstAbbr: "BST"),
    TZEntry(id: "warsaw", label: "Warsaw (CET)", identifier: "Europe/Warsaw", offset: 1, stdAbbr: "CET", dstAbbr: "CEST"),
    TZEntry(id: "sofia", label: "Sofia (EET)", identifier: "Europe/Sofia", offset: 2, stdAbbr: "EET", dstAbbr: "EEST"),
    TZEntry(id: "cairo", label: "Cairo / Alexandria (EET)", identifier: "Africa/Cairo", offset: 2, stdAbbr: "EET", dstAbbr: "EEST"),
    TZEntry(id: "johannesburg", label: "Johannesburg (SAST)", identifier: "Africa/Johannesburg", offset: 2, stdAbbr: "SAST", dstAbbr: nil),
    TZEntry(id: "istanbul", label: "Istanbul (TRT)", identifier: "Europe/Istanbul", offset: 3, stdAbbr: "TRT", dstAbbr: nil),
    TZEntry(id: "dubai", label: "Dubai (GST)", identifier: "Asia/Dubai", offset: 4, stdAbbr: "GST", dstAbbr: nil),
    TZEntry(id: "mumbai", label: "Mumbai (IST)", identifier: "Asia/Kolkata", offset: 5.5, stdAbbr: "IST", dstAbbr: nil),
    TZEntry(id: "bangkok", label: "Bangkok (ICT)", identifier: "Asia/Bangkok", offset: 7, stdAbbr: "ICT", dstAbbr: nil),
    TZEntry(id: "hongkong", label: "Hong Kong (HKT)", identifier: "Asia/Hong_Kong", offset: 8, stdAbbr: "HKT", dstAbbr: nil),
    TZEntry(id: "singapore", label: "Singapore (SGT)", identifier: "Asia/Singapore", offset: 8, stdAbbr: "SGT", dstAbbr: nil),
    TZEntry(id: "tokyo", label: "Tokyo (JST)", identifier: "Asia/Tokyo", offset: 9, stdAbbr: "JST", dstAbbr: nil),
    TZEntry(id: "adelaide", label: "Adelaide (ACST)", identifier: "Australia/Adelaide", offset: 9.5, stdAbbr: "ACST", dstAbbr: "ACDT"),
    TZEntry(id: "sydney", label: "Sydney (AEST)", identifier: "Australia/Sydney", offset: 10, stdAbbr: "AEST", dstAbbr: "AEDT"),
    TZEntry(id: "auckland", label: "Auckland (NZST)", identifier: "Pacific/Auckland", offset: 12, stdAbbr: "NZST", dstAbbr: "NZDT"),
]

// (#1) Auto-detect: find best matching entry for the device timezone
func detectLocalTzId() -> String {
    let current = TimeZone.current
    // Exact identifier match first
    if let match = timezones.first(where: { $0.identifier == current.identifier }) {
        return match.id
    }
    // Fallback: closest UTC offset
    let currentOffset = Double(current.secondsFromGMT()) / 3600.0
    let closest = timezones.min(by: { abs($0.offset - currentOffset) < abs($1.offset - currentOffset) })
    return closest?.id ?? "chicago"
}

// MARK: - Helpers

enum DayPeriod {
    case morning, afternoon, evening, night

    var label: String {
        switch self {
        case .morning: "morning"
        case .afternoon: "afternoon"
        case .evening: "evening"
        case .night: "night"
        }
    }

    var color: Color {
        switch self {
        case .morning: Color(red: 1.0, green: 0.6, blue: 0.35)
        case .afternoon: Color(red: 0.4, green: 0.85, blue: 0.9)
        case .evening: Color(red: 0.8, green: 0.478, blue: 0.941)    // #CC7AF0
        case .night: Color(red: 0.647, green: 0.6, blue: 0.871)      // #A599DE
        }
    }

    var bgOpacity: Double { 0.18 }
}

func hour24(for date: Date, in tz: TimeZone) -> Int {
    var cal = Calendar.current
    cal.timeZone = tz
    return cal.component(.hour, from: date)
}

func dayPeriod(for date: Date, in tz: TimeZone) -> DayPeriod {
    let h = hour24(for: date, in: tz)
    if h >= 6 && h < 12 { return .morning }
    if h >= 12 && h < 17 { return .afternoon }
    if h >= 17 && h < 21 { return .evening }
    return .night
}

func formatTime(_ date: Date, tz: TimeZone) -> String {
    let f = DateFormatter()
    f.timeZone = tz
    f.dateFormat = "h:mm:ss a"
    return f.string(from: date)
}

func formatTimeShort(_ date: Date, tz: TimeZone) -> String {
    let f = DateFormatter()
    f.timeZone = tz
    f.dateFormat = "h:mm a"
    return f.string(from: date)
}

func formatDate(_ date: Date, tz: TimeZone) -> String {
    let f = DateFormatter()
    f.timeZone = tz
    f.dateFormat = "EEE, MMM d"
    return f.string(from: date)
}

func offsetDiff(from tz1: TimeZone, to tz2: TimeZone, at date: Date) -> String {
    let s1 = tz1.secondsFromGMT(for: date)
    let s2 = tz2.secondsFromGMT(for: date)
    let diffSeconds = s2 - s1
    let diffHours = Double(diffSeconds) / 3600.0
    let sign = diffHours >= 0 ? "+" : ""
    let absH = abs(diffHours)
    let h = Int(absH)
    let m = Int((absH - Double(h)) * 60)
    if m > 0 {
        return "\(sign)\(Int(diffHours < 0 ? -1 : 1) * h):\(String(format: "%02d", m))h"
    }
    return "\(sign)\(diffSeconds / 3600)h"
}

func dayDiff(from tz1: TimeZone, to tz2: TimeZone, at date: Date) -> String? {
    var cal = Calendar.current
    cal.timeZone = tz1
    let d1 = cal.component(.day, from: date)
    cal.timeZone = tz2
    let d2 = cal.component(.day, from: date)
    if d1 == d2 { return nil }
    if d2 > d1 || (d1 > 25 && d2 < 5) { return "+1 day" }
    if d2 < d1 || (d2 > 25 && d1 < 5) { return "-1 day" }
    return nil
}

// MARK: - Colors

let bgColor = Color(red: 0.047, green: 0.039, blue: 0.078)         // #0C0A14
let cardBorder = Color(red: 0.5, green: 0.35, blue: 0.7).opacity(0.2)
let subtleText = Color.white.opacity(0.6)
let dimText = Color.white.opacity(0.5)
let accentCyan = Color(red: 0.21, green: 0.98, blue: 0.96)        // #36F9F6
let accentPink = Color(red: 1.0, green: 0.49, blue: 0.86)         // #FF7EDB
let cardSurface = Color(red: 0.14, green: 0.11, blue: 0.18)       // #241B2F

// MARK: - Google Calendar Integration

private let googleClientID = "443070189720-f7aula1ap00s2jk9ulu8h5jl2shslpmd.apps.googleusercontent.com"
private let googleRedirectScheme = "com.googleusercontent.apps.443070189720-f7aula1ap00s2jk9ulu8h5jl2shslpmd"
private let googleRedirectURI = "com.googleusercontent.apps.443070189720-f7aula1ap00s2jk9ulu8h5jl2shslpmd:/oauthredirect"
private let oauthScopes = "https://www.googleapis.com/auth/calendar.events https://www.googleapis.com/auth/contacts.readonly https://www.googleapis.com/auth/contacts.other.readonly"

private enum TokenStore {
    static func save(_ key: String, _ value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: key, kSecValueData as String: data]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    static func load(_ key: String) -> String? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: key, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func delete(_ key: String) {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: key]
        SecItemDelete(query as CFDictionary)
    }
}

@MainActor
class GoogleAuthManager: NSObject, ObservableObject, ASWebAuthenticationPresentationContextProviding {
    @Published var isSignedIn = false
    @Published var isLoading = false

    private var accessToken: String?
    private var refreshToken: String?
    private var tokenExpiry = Date.distantPast
    private var session: ASWebAuthenticationSession?

    override init() {
        super.init()
        if let rt = TokenStore.load("tb_refresh_token") {
            refreshToken = rt
            isSignedIn = true
        }
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first else { return ASPresentationAnchor() }
        return window
    }

    // PKCE helpers
    private func makeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
    private func makeChallenge(from verifier: String) -> String {
        let hash = SHA256.hash(data: Data(verifier.utf8))
        return Data(hash).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    func signIn() {
        let verifier = makeVerifier()
        let challenge = makeChallenge(from: verifier)

        var comps = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        comps.queryItems = [
            URLQueryItem(name: "client_id", value: googleClientID),
            URLQueryItem(name: "redirect_uri", value: googleRedirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: oauthScopes),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent"),
        ]

        let authSession = ASWebAuthenticationSession(url: comps.url!, callbackURLScheme: googleRedirectScheme) { [weak self] url, error in
            guard let self, let url, error == nil,
                  let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                      .queryItems?.first(where: { $0.name == "code" })?.value
            else { return }
            Task { @MainActor in await self.exchangeCode(code, verifier: verifier) }
        }
        authSession.presentationContextProvider = self
        authSession.prefersEphemeralWebBrowserSession = false
        session = authSession
        authSession.start()
    }

    func signOut() {
        accessToken = nil
        refreshToken = nil
        tokenExpiry = .distantPast
        isSignedIn = false
        TokenStore.delete("tb_refresh_token")
    }

    func getValidToken() async -> String? {
        if let at = accessToken, tokenExpiry > Date() { return at }
        if await refreshAccessToken() { return accessToken }
        return nil
    }

    private func exchangeCode(_ code: String, verifier: String) async {
        isLoading = true
        defer { isLoading = false }

        let body = [
            "code": code,
            "client_id": googleClientID,
            "redirect_uri": googleRedirectURI,
            "grant_type": "authorization_code",
            "code_verifier": verifier,
        ].map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
         .joined(separator: "&")

        var req = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Data(body.utf8)

        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let at = json["access_token"] as? String else { return }

        accessToken = at
        if let rt = json["refresh_token"] as? String {
            refreshToken = rt
            TokenStore.save("tb_refresh_token", rt)
        }
        if let exp = json["expires_in"] as? Double {
            tokenExpiry = Date().addingTimeInterval(exp - 60)
        }
        isSignedIn = true
    }

    private func refreshAccessToken() async -> Bool {
        guard let rt = refreshToken else { return false }
        let body = "client_id=\(googleClientID)&refresh_token=\(rt)&grant_type=refresh_token"
        var req = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Data(body.utf8)

        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let at = json["access_token"] as? String else {
            signOut()
            return false
        }
        accessToken = at
        if let exp = json["expires_in"] as? Double {
            tokenExpiry = Date().addingTimeInterval(exp - 60)
        }
        return true
    }

    func createMeetEvent(summary: String, start: Date, durationMinutes: Int, timeZoneId: String, attendeeEmail: String?) async throws -> String {
        guard let token = await getValidToken() else {
            throw URLError(.userAuthenticationRequired)
        }
        let end = start.addingTimeInterval(Double(durationMinutes) * 60)
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        var event: [String: Any] = [
            "summary": summary,
            "start": ["dateTime": iso.string(from: start), "timeZone": timeZoneId],
            "end": ["dateTime": iso.string(from: end), "timeZone": timeZoneId],
            "conferenceData": [
                "createRequest": [
                    "requestId": UUID().uuidString,
                    "conferenceSolutionKey": ["type": "hangoutsMeet"],
                ]
            ],
        ]
        if let email = attendeeEmail, !email.isEmpty {
            event["attendees"] = [["email": email]]
        }

        var req = URLRequest(url: URL(string: "https://www.googleapis.com/calendar/v3/calendars/primary/events?conferenceDataVersion=1")!)
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: event)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let msg = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["error"] as? [String: Any]
            let detail = msg?["message"] as? String ?? "Request failed"
            throw NSError(domain: "CalendarAPI", code: 0, userInfo: [NSLocalizedDescriptionKey: detail])
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let link = json["hangoutLink"] as? String else {
            throw URLError(.cannotParseResponse)
        }
        return link
    }

    struct ContactSuggestion: Identifiable {
        let id = UUID()
        let name: String
        let email: String
    }

    func searchContacts(query: String) async -> [ContactSuggestion] {
        guard !query.isEmpty, let token = await getValidToken() else { return [] }
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query

        // Search saved contacts and "other contacts" (Gmail interactions) in parallel
        async let saved = fetchPeople(
            url: "https://people.googleapis.com/v1/people:searchContacts?query=\(encoded)&readMask=names,emailAddresses&pageSize=4",
            token: token, key: "results", personKey: "person"
        )
        async let other = fetchPeople(
            url: "https://people.googleapis.com/v1/otherContacts:search?query=\(encoded)&readMask=names,emailAddresses&pageSize=4",
            token: token, key: "results", personKey: "person"
        )

        let all = await saved + other
        // Deduplicate by email
        var seen = Set<String>()
        return all.filter { seen.insert($0.email.lowercased()).inserted }
    }

    private func fetchPeople(url: String, token: String, key: String, personKey: String) async -> [ContactSuggestion] {
        guard let url = URL(string: url) else { return [] }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        guard let (data, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = json[key] as? [[String: Any]] else { return [] }

        var suggestions: [ContactSuggestion] = []
        for result in results {
            let person = (result[personKey] as? [String: Any]) ?? result
            guard let emails = person["emailAddresses"] as? [[String: Any]],
                  let email = emails.first?["value"] as? String else { continue }
            let name = (person["names"] as? [[String: Any]])?.first?["displayName"] as? String ?? ""
            suggestions.append(ContactSuggestion(name: name, email: email))
        }
        return suggestions
    }
}

// MARK: - Schedule Meet Sheet

struct ScheduleMeetSheet: View {
    let date: Date
    let myEntry: TZEntry
    let targetEntry: TZEntry
    @ObservedObject var auth: GoogleAuthManager
    @Environment(\.dismiss) private var dismiss

    @State private var duration = 30
    @State private var attendeeEmail = ""
    @State private var subject = "Meeting"
    @State private var isCreating = false
    @State private var meetLink: String?
    @State private var errorMsg: String?
    @State private var linkCopied = false
    @State private var contactSuggestions: [GoogleAuthManager.ContactSuggestion] = []
    @State private var searchTask: Task<Void, Never>?
    @State private var showCustomDuration = false

    var body: some View {
        NavigationStack {
            Group {
                if !auth.isSignedIn {
                    signInView
                } else if let link = meetLink {
                    successView(link: link)
                } else {
                    formView
                }
            }
            .background(bgColor)
            .scrollContentBackground(.hidden)
        }
        .preferredColorScheme(.dark)
    }

    private var signInView: some View {
        VStack(spacing: 20) {
            Image(systemName: "video.fill")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.5))
            Text("Sign in with Google to create\nMeet events from TimeBridge")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            Button { auth.signIn() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "person.crop.circle.badge.checkmark")
                    Text("Sign in with Google")
                }
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(accentPink.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Schedule Meet")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        }
    }

    private func successView(link: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)
            Text("Meet Created!")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
            Text(link)
                .font(.system(size: 14, design: .monospaced))
                .foregroundStyle(accentCyan)
                .multilineTextAlignment(.center)
            Button {
                UIPasteboard.general.string = link
                linkCopied = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: linkCopied ? "checkmark" : "doc.on.doc")
                        .contentTransition(.symbolEffect(.replace))
                    Text(linkCopied ? "Copied!" : "Copy Meet Link")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(linkCopied ? .green : .white)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(linkCopied ? Color.green.opacity(0.15) : accentPink)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Schedule Meet")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
        }
    }

    private var formView: some View {
        Form {
            Section {
                TextField("Subject", text: $subject)
                TextField("Attendee email (optional)", text: $attendeeEmail)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .onChange(of: attendeeEmail) { _, query in
                        searchTask?.cancel()
                        if query.count < 2 { contactSuggestions = []; return }
                        searchTask = Task {
                            try? await Task.sleep(for: .milliseconds(300))
                            guard !Task.isCancelled else { return }
                            let results = await auth.searchContacts(query: query)
                            if !Task.isCancelled { contactSuggestions = results }
                        }
                    }
                if !contactSuggestions.isEmpty {
                    ForEach(contactSuggestions) { contact in
                        Button {
                            attendeeEmail = contact.email
                            contactSuggestions = []
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                if !contact.name.isEmpty {
                                    Text(contact.name)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(.white)
                                }
                                Text(contact.email)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                        }
                    }
                }
            }
            Section("Duration") {
                let presets = [15, 30, 45, 60, 90]
                Picker("Duration", selection: Binding(
                    get: { presets.contains(duration) && !showCustomDuration ? duration : -1 },
                    set: { if $0 != -1 { duration = $0; showCustomDuration = false } else { showCustomDuration.toggle() } }
                )) {
                    Text("15m").tag(15)
                    Text("30m").tag(30)
                    Text("45m").tag(45)
                    Text("1h").tag(60)
                    Text("90m").tag(90)
                    Text(showCustomDuration ? durationLabel(duration) : "Custom").tag(-1)
                }
                .pickerStyle(.segmented)
                if showCustomDuration {
                    Picker("Minutes", selection: $duration) {
                        ForEach(Array(stride(from: 5, through: 480, by: 5)), id: \.self) { m in
                            Text(durationLabel(m)).tag(m)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 120)
                }
            }
            Section("Meeting Time") {
                let tf = DateFormatter()
                let _ = (tf.dateFormat = "h:mm a", tf.timeZone = myEntry.timeZone)
                let ttf = DateFormatter()
                let _ = (ttf.dateFormat = "h:mm a", ttf.timeZone = targetEntry.timeZone)
                HStack {
                    Text("You")
                    Spacer()
                    Text("\(tf.string(from: date)) \(myEntry.abbreviation(for: date))")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Target")
                    Spacer()
                    Text("\(ttf.string(from: date)) \(targetEntry.abbreviation(for: date))")
                        .foregroundStyle(.secondary)
                }
            }
            if let errorMsg {
                Section {
                    Text(errorMsg).foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Schedule Meet")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                if isCreating {
                    ProgressView()
                } else {
                    Button("Create") { Task { await createEvent() } }
                }
            }
        }
    }

    private func durationLabel(_ m: Int) -> String {
        let h = m / 60, r = m % 60
        if h > 0 && r > 0 { return "\(h)h \(r)m" }
        if h > 0 { return "\(h)h" }
        return "\(m)m"
    }

    private func createEvent() async {
        isCreating = true
        errorMsg = nil
        do {
            let link = try await auth.createMeetEvent(
                summary: subject,
                start: date,
                durationMinutes: duration,
                timeZoneId: myEntry.timeZone.identifier,
                attendeeEmail: attendeeEmail.isEmpty ? nil : attendeeEmail
            )
            meetLink = link
        } catch {
            errorMsg = error.localizedDescription
        }
        isCreating = false
    }
}

// MARK: - (#4) Searchable Timezone Picker Sheet

struct TimezonePicker: View {
    let title: String
    @Binding var selectedId: String
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filtered: [TZEntry] {
        if searchText.isEmpty { return timezones }
        let q = searchText.lowercased()
        return timezones.filter { $0.label.lowercased().contains(q) || $0.identifier.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { tz in
                Button {
                    selectedId = tz.id
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tz.label)
                                .font(.system(size: 15))
                                .foregroundStyle(.white)
                            Text(tz.identifier)
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer()
                        if tz.id == selectedId {
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(accentCyan)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .listRowBackground(cardSurface.opacity(0.5))
            }
            .listStyle(.plain)
            .searchable(text: $searchText, prompt: "Search cities or timezones")
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(accentCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Clock Face

struct ClockFaceView: View {
    let date: Date
    let snappedDate: Date
    let entry: TZEntry
    let isTarget: Bool
    let isScrubbing: Bool

    var body: some View {
        let tz = entry.timeZone
        let period = dayPeriod(for: date, in: tz)
        let h = hour24(for: date, in: tz)
        let icon = (h >= 6 && h < 18) ? "sun.max.fill" : "moon.fill"
        let displayTime = isScrubbing ? formatTimeShort(snappedDate, tz: tz) : formatTime(date, tz: tz)

        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(isTarget ? "TARGET" : "YOU")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(subtleText)
                Spacer()
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.7))
                    .contentTransition(.symbolEffect(.replace))
            }

            Text(entry.label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))

            Text(displayTime)
                .font(.system(size: 32, weight: .light, design: .default))
                .monospacedDigit()
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .animation(.easeInOut(duration: 0.3), value: displayTime)
                .padding(.top, 2)

            HStack(spacing: 8) {
                Text(formatDate(date, tz: tz))
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.65))

                // (#5) Animate period badge changes
                Text(period.label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(period.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(period.color.opacity(0.22), in: Capsule())
                    .animation(.easeInOut(duration: 0.4), value: period.label)
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(period.color.opacity(period.bgOpacity))
        .animation(.easeInOut(duration: 0.4), value: period.label)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isTarget ? period.color.opacity(0.5) : cardBorder, lineWidth: 1)
        )
    }
}

// MARK: - Scrubber

struct ScrubberView: View {
    @Binding var offsetMinutes: Double

    @State private var lastSnappedValue: Double = 0
    @State private var isDragging = false

    private let tickFeedback = UISelectionFeedbackGenerator()
    private let centerFeedback = UIImpactFeedbackGenerator(style: .medium)

    private let maxMinutes: Double = 24 * 60

    private var label: String {
        if offsetMinutes == 0 { return "now" }
        let sign = offsetMinutes >= 0 ? "+" : "-"
        let abs = Swift.abs(offsetMinutes)
        let h = Int(abs) / 60
        let m = Int(abs) % 60
        return "\(sign)\(h)h\(m > 0 ? " \(m)m" : "")"
    }

    private var pct: Double {
        (offsetMinutes + maxMinutes) / (2 * maxMinutes)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Scrub time")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(subtleText)
                Spacer()
                Text(label)
                    .font(.system(size: 14, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(offsetMinutes == 0 ? subtleText : accentCyan)
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.15), value: label)
            }

            GeometryReader { geo in
                let w = geo.size.width
                let thumbX = pct * w

                ZStack(alignment: .leading) {
                    // Tick marks
                    HStack(spacing: 0) {
                        ForEach(0..<49, id: \.self) { i in
                            Rectangle()
                                .fill(i == 24 ? Color.white.opacity(0.4) : Color.white.opacity(0.15))
                                .frame(width: 1, height: i % 4 == 0 ? 14 : i % 2 == 0 ? 8 : 4)
                            if i < 48 { Spacer(minLength: 0) }
                        }
                    }

                    // Track
                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .frame(height: 3)

                    // Active region
                    let center = w / 2
                    let activeLeft = offsetMinutes >= 0 ? center : thumbX
                    let activeWidth = offsetMinutes >= 0 ? (thumbX - center) : (center - thumbX)
                    Capsule()
                        .fill(accentCyan)
                        .frame(width: max(0, activeWidth), height: 3)
                        .offset(x: activeLeft)

                    // Thumb
                    Circle()
                        .fill(accentCyan)
                        .frame(width: 22, height: 22)
                        .shadow(color: accentCyan.opacity(0.4), radius: 6)
                        .offset(x: thumbX - 11)
                }
                .frame(height: 40)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if !isDragging {
                                isDragging = true
                                tickFeedback.prepare()
                                centerFeedback.prepare()
                            }

                            let raw = value.location.x / w
                            let clamped = min(max(raw, 0), 1)
                            let rawOffset = clamped * 2 * maxMinutes - maxMinutes

                            let nowMins = Calendar.current.component(.minute, from: Date())
                            let minsIntoSlot = Double(nowMins % 15)
                            let aligned = (((rawOffset + minsIntoSlot) / 15).rounded()) * 15 - minsIntoSlot
                            let newValue = min(max(aligned, -maxMinutes), maxMinutes)

                            if newValue != lastSnappedValue {
                                if (lastSnappedValue < 0 && newValue >= 0) || (lastSnappedValue > 0 && newValue <= 0) {
                                    centerFeedback.impactOccurred()
                                } else {
                                    tickFeedback.selectionChanged()
                                }
                                lastSnappedValue = newValue
                            }

                            offsetMinutes = newValue
                        }
                        .onEnded { _ in
                            isDragging = false
                        }
                )
            }
            .frame(height: 40)

            HStack {
                Text("-24h")
                Spacer()
                Text("now")
                Spacer()
                Text("+24h")
            }
            .font(.system(size: 10))
            .foregroundStyle(Color.white.opacity(0.35))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .background(cardSurface.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(cardBorder, lineWidth: 1))
    }
}

// MARK: - Quick Offsets

struct QuickOffsetsView: View {
    let onSelect: (Double) -> Void

    private let tapFeedback = UIImpactFeedbackGenerator(style: .light)

    private let presets: [(String, Double)] = [
        ("-6h", -360), ("-3h", -180), ("-1h", -60),
        ("Now", 0),
        ("+1h", 60), ("+3h", 180), ("+6h", 360),
    ]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(presets, id: \.0) { label, mins in
                Button {
                    tapFeedback.impactOccurred()
                    onSelect(mins)
                } label: {
                    Text(label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(mins == 0 ? cardSurface : Color.white.opacity(0.04))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.white.opacity(0.14), lineWidth: 1)
                        )
                }
            }
        }
    }
}

// MARK: - Working Hours Bar

struct WorkingHoursBar: View {
    let myTz: TimeZone
    let targetTz: TimeZone
    let simulated: Date

    private var offsetHours: Double {
        let s1 = myTz.secondsFromGMT(for: simulated)
        let s2 = targetTz.secondsFromGMT(for: simulated)
        return Double(s2 - s1) / 3600.0
    }

    private var theirStartInMyTz: Double {
        ((8.0 - offsetHours).truncatingRemainder(dividingBy: 24) + 24).truncatingRemainder(dividingBy: 24)
    }

    private var theirEndInMyTz: Double {
        ((18.0 - offsetHours).truncatingRemainder(dividingBy: 24) + 24).truncatingRemainder(dividingBy: 24)
    }

    private let myStart: Double = 8
    private let myEnd: Double = 18

    private func inRange(_ h: Double, _ s: Double, _ e: Double) -> Bool {
        if e > s { return h >= s && h < e }
        return h >= s || h < e
    }

    private var overlapHours: Double {
        var count: Double = 0
        var h: Double = 0
        while h < 24 {
            if inRange(h, myStart, myEnd) && inRange(h, theirStartInMyTz, theirEndInMyTz) {
                count += 0.5
            }
            h += 0.5
        }
        return count
    }

    private var overlapSegments: [(start: Double, end: Double)] {
        var segments: [(Double, Double)] = []
        var segStart: Double? = nil
        var h: Double = 0
        while h <= 24 {
            let hMod = h.truncatingRemainder(dividingBy: 24)
            let inBoth = inRange(hMod, myStart, myEnd) && inRange(hMod, theirStartInMyTz, theirEndInMyTz)
            if inBoth && segStart == nil { segStart = h }
            if (!inBoth || h == 24), let s = segStart {
                segments.append((s, h))
                segStart = nil
            }
            h += 0.25
        }
        return segments
    }

    private var currentHour: Double {
        var cal = Calendar.current
        cal.timeZone = myTz
        let h = cal.component(.hour, from: simulated)
        let m = cal.component(.minute, from: simulated)
        return Double(h) + Double(m) / 60.0
    }

    var body: some View {
        VStack(spacing: 4) {
            Text("WORKING HOURS OVERLAP")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(Color.white.opacity(0.45))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 4)

            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.06))

                    rangeRect(start: myStart, end: myEnd, width: w, color: accentCyan.opacity(0.4), yOffset: 0, height: 18)
                    rangeRect(start: theirStartInMyTz, end: theirEndInMyTz, width: w, color: accentPink.opacity(0.35), yOffset: 18, height: 18)

                    ForEach(Array(overlapSegments.enumerated()), id: \.offset) { _, seg in
                        let x = seg.start / 24 * w
                        let segW = (seg.end - seg.start) / 24 * w
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.green.opacity(0.25))
                            .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.green.opacity(0.4), lineWidth: 1))
                            .frame(width: segW, height: 36)
                            .offset(x: x)
                    }

                    Rectangle()
                        .fill(.white)
                        .frame(width: 2, height: 40)
                        .shadow(color: .white.opacity(0.4), radius: 3)
                        .offset(x: currentHour / 24 * w - 1, y: -2)
                }
            }
            .frame(height: 36)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            HStack {
                Text("12a"); Spacer(); Text("6a"); Spacer(); Text("12p"); Spacer(); Text("6p"); Spacer(); Text("12a")
            }
            .font(.system(size: 9))
            .foregroundStyle(Color.white.opacity(0.3))
            .padding(.top, 2)

            HStack(spacing: 16) {
                legendDot(color: accentCyan.opacity(0.7), text: "You (8a–6p)")
                legendDot(color: accentPink.opacity(0.7), text: "Target (8a–6p)")
                legendDot(
                    color: overlapHours > 0 ? Color.green.opacity(0.6) : Color.white.opacity(0.15),
                    text: overlapHours > 0 ? "\(Int(overlapHours))h overlap" : "No overlap"
                )
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(cardSurface.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(cardBorder, lineWidth: 1))
    }

    @ViewBuilder
    private func rangeRect(start: Double, end: Double, width: Double, color: Color, yOffset: CGFloat, height: CGFloat) -> some View {
        let wraps = end <= start
        if wraps {
            Rectangle()
                .fill(LinearGradient(colors: [color, color.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                .frame(width: (24 - start) / 24 * width, height: height)
                .offset(x: start / 24 * width, y: yOffset)
            Rectangle()
                .fill(LinearGradient(colors: [color, color.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                .frame(width: end / 24 * width, height: height)
                .offset(y: yOffset)
        } else {
            Rectangle()
                .fill(LinearGradient(colors: [color, color.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                .frame(width: (end - start) / 24 * width, height: height)
                .offset(x: start / 24 * width, y: yOffset)
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 8, height: 8)
            Text(text)
                .font(.system(size: 10))
                .foregroundStyle(dimText)
        }
    }
}

// MARK: - Horizon Path

struct HorizonPath: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let cy = rect.midY
        let amplitude = rect.height * 0.45
        let steps = 200
        let baseHalf: Double = 0.5  // half-thickness at edges
        let peakHalf: Double = 0.75 // half-thickness at center (50% thicker)

        // Top edge (going left to right)
        for i in 0...steps {
            let pct = Double(i) / Double(steps)
            let x = pct * w
            let centerY = cy - amplitude * sin(pct * .pi)
            let half = baseHalf + (peakHalf - baseHalf) * sin(pct * .pi)
            let y = centerY - half
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        // Bottom edge (going right to left)
        for i in stride(from: steps, through: 0, by: -1) {
            let pct = Double(i) / Double(steps)
            let x = pct * w
            let centerY = cy - amplitude * sin(pct * .pi)
            let half = baseHalf + (peakHalf - baseHalf) * sin(pct * .pi)
            path.addLine(to: CGPoint(x: x, y: centerY + half))
        }
        path.closeSubpath()
        return path
    }
}

// Returns (x, y) normalized 0–1 for a given progress along the horizon path
func horizonPoint(at pct: Double, height: Double) -> (x: Double, y: Double) {
    let amplitude = 0.45
    let cy = 0.5
    let y = cy - amplitude * sin(pct * .pi)
    return (pct, y)
}

struct CrescentMoonView: View {
    let size: CGFloat
    let color: Color

    var body: some View {
        Canvas { context, canvasSize in
            let r = canvasSize.width / 2
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)

            // Outer moon circle
            let moonCircle = Path(ellipseIn: CGRect(
                x: center.x - r, y: center.y - r,
                width: r * 2, height: r * 2
            ))

            // Inner bite circle — offset to carve the crescent
            let biteR = r * 0.82
            let biteCenter = CGPoint(x: center.x + r * 0.5, y: center.y - r * 0.1)
            let biteCircle = Path(ellipseIn: CGRect(
                x: biteCenter.x - biteR, y: biteCenter.y - biteR,
                width: biteR * 2, height: biteR * 2
            ))

            // Subtract bite from moon
            var crescent = moonCircle
            crescent = crescent.subtracting(biteCircle)

            context.fill(crescent, with: .color(color))
        }
        .frame(width: size, height: size)
    }
}

struct SunHorizonView: View {
    private let halfCycle: Double = 12
    @State private var startDate = Date()

    private let sunColor = Color(red: 1.0, green: 0.55, blue: 0.35)
    private let moonColor = Color(red: 0.7, green: 0.55, blue: 0.95)

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = timeline.date.timeIntervalSince(startDate)
            let fullCycle = halfCycle * 2
            let cyclePos = elapsed.truncatingRemainder(dividingBy: fullCycle)
            let isSun = cyclePos < halfCycle
            let progress = isSun
                ? cyclePos / halfCycle
                : (cyclePos - halfCycle) / halfCycle

            // Brightness peaks at midpoint, fades to zero at ends
            let edgeFade = sin(progress * .pi)
            // Sharp flare peak — only at apex
            let rawFlare = pow(sin(progress * .pi), 16)
            let flarePeak = isSun ? rawFlare : rawFlare * 0.2
            let orbColor = isSun ? sunColor : moonColor

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let pt = horizonPoint(at: progress, height: h)
                let orbX = pt.x * w
                let orbY = pt.y * h
                // Moon flare offset — shift to illuminated crescent edge (left side)
                let flareX = isSun ? orbX : orbX - 3
                let flareY = isSun ? orbY : orbY + 0.5
                let glowRadius = 14.0 * edgeFade

                ZStack {
                    // The path ribbon — tints toward sun or moon color
                    HorizonPath()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.04),
                                    orbColor.opacity(0.12),
                                    orbColor.opacity(0.18),
                                    orbColor.opacity(0.12),
                                    Color.white.opacity(0.04),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    // Glow (outer)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    orbColor.opacity(0.25 * edgeFade),
                                    orbColor.opacity(0.0),
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: glowRadius
                            )
                        )
                        .frame(width: glowRadius * 2, height: glowRadius * 2)
                        .position(x: flareX, y: flareY)

                    // Lens flare — 4-point star streaks
                    ForEach([0.0, 90.0, 45.0, -45.0], id: \.self) { angle in
                        let isPrimary = angle == 0.0 || angle == 90.0
                        Ellipse()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        .clear,
                                        orbColor.opacity(0.2 * flarePeak),
                                        .white.opacity((isPrimary ? 0.6 : 0.3) * flarePeak),
                                        orbColor.opacity(0.2 * flarePeak),
                                        .clear,
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(
                                width: isPrimary ? 140 : 90,
                                height: isPrimary ? 2.5 : 1.5
                            )
                            .rotationEffect(.degrees(angle))
                            .position(x: flareX, y: flareY)
                    }

                    // Lens flare — soft bloom
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    .white.opacity(0.7 * flarePeak),
                                    orbColor.opacity(0.3 * flarePeak),
                                    orbColor.opacity(0.08 * flarePeak),
                                    .clear,
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 20
                            )
                        )
                        .frame(width: 40, height: 40)
                        .position(x: flareX, y: flareY)

                    // Lens flare — chromatic spots
                    Circle()
                        .fill(accentCyan.opacity(0.25 * flarePeak))
                        .frame(width: 4, height: 4)
                        .blur(radius: 1.5)
                        .position(x: flareX - 18, y: flareY + 3)
                    Circle()
                        .fill(accentPink.opacity(0.25 * flarePeak))
                        .frame(width: 3, height: 3)
                        .blur(radius: 1)
                        .position(x: flareX + 22, y: flareY - 2)

                    if isSun {
                        // Sun dot
                        Circle()
                            .fill(Color(red: 1.0, green: 0.65, blue: 0.45))
                            .frame(width: 6, height: 6)
                            .shadow(color: sunColor.opacity(0.6 * edgeFade), radius: 4 * edgeFade)
                            .opacity(edgeFade)
                            .position(x: orbX, y: orbY)
                    } else {
                        // Crescent moon
                        CrescentMoonView(size: 8, color: moonColor.opacity(0.9))
                            .shadow(color: moonColor.opacity(0.5 * edgeFade), radius: 4 * edgeFade)
                            .opacity(edgeFade)
                            .position(x: orbX, y: orbY)
                    }
                }
                .compositingGroup()
            }
        }
    }
}

// MARK: - Main Content View

struct ContentView: View {
    @AppStorage("myTzId") private var myTzId = detectLocalTzId()
    @AppStorage("targetTzId") private var targetTzId = "adelaide"
    @State private var offsetMinutes: Double = 0
    @State private var now = Date()

    @State private var showMyTzPicker = false
    @State private var showTargetTzPicker = false
    @State private var swapRotation: Double = 0
    @State private var showCopied = false
    @State private var showScheduleMeet = false
    @StateObject private var googleAuth = GoogleAuthManager()

    private let swapFeedback = UIImpactFeedbackGenerator(style: .medium)
    private let copyFeedback = UIImpactFeedbackGenerator(style: .light)
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var myEntry: TZEntry { timezones.first { $0.id == myTzId } ?? timezones[0] }
    private var targetEntry: TZEntry { timezones.first { $0.id == targetTzId } ?? timezones[0] }

    private var simulated: Date {
        now.addingTimeInterval(offsetMinutes * 60)
    }

    /// Simulated time snapped to the nearest 15-min mark, seconds zeroed — for scheduling/copying
    private var meetingTime: Date {
        let sim = simulated
        let cal = Calendar.current
        let minute = cal.component(.minute, from: sim)
        let snapped = ((minute + 7) / 15) * 15  // round to nearest 15
        var comps = cal.dateComponents([.year, .month, .day, .hour], from: sim)
        comps.minute = snapped % 60
        if snapped == 60 { comps.hour = (comps.hour ?? 0) + 1 }
        comps.second = 0
        return cal.date(from: comps) ?? sim
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header with sun horizon
                ZStack {
                    SunHorizonView()
                        .frame(height: 72)
                        .allowsHitTesting(false)

                    Text("Time Bridge")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.top, 12)
                }
                .padding(.top, 0)

                // Timezone pickers with inline swap
                HStack(spacing: 8) {
                    tzButton(title: "YOU", tzId: myTzId) {
                        showMyTzPicker = true
                    }

                    // Swap button between pickers
                    Button {
                        swapFeedback.impactOccurred()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            let tmp = myTzId
                            myTzId = targetTzId
                            targetTzId = tmp
                            swapRotation += 180
                        }
                    } label: {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(accentPink)
                            .rotationEffect(.degrees(swapRotation))
                            .frame(width: 36, height: 36)
                            .background(cardSurface)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(accentPink.opacity(0.25), lineWidth: 1))
                    }
                    .padding(.top, 14) // align with picker buttons (below labels)

                    tzButton(title: "TARGET", tzId: targetTzId) {
                        showTargetTzPicker = true
                    }
                }

                // Offset badge (no swap icon anymore)
                HStack {
                    Spacer()
                    HStack(spacing: 6) {
                        Text("Offset:")
                            .foregroundStyle(.white.opacity(0.6))
                        Text(offsetDiff(from: myEntry.timeZone, to: targetEntry.timeZone, at: simulated))
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                        if let dd = dayDiff(from: myEntry.timeZone, to: targetEntry.timeZone, at: simulated) {
                            Text(dd)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(accentPink)
                        }
                    }
                    .font(.system(size: 13))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                    .background(cardSurface.opacity(0.5), in: Capsule())
                    .overlay(Capsule().stroke(cardBorder, lineWidth: 1))
                    Spacer()
                }

                // Clocks
                HStack(spacing: 10) {
                    ClockFaceView(date: simulated, snappedDate: meetingTime, entry: myEntry, isTarget: false, isScrubbing: offsetMinutes != 0)
                    ClockFaceView(date: simulated, snappedDate: meetingTime, entry: targetEntry, isTarget: true, isScrubbing: offsetMinutes != 0)
                }

                // Working hours (grouped with clocks)
                WorkingHoursBar(
                    myTz: myEntry.timeZone,
                    targetTz: targetEntry.timeZone,
                    simulated: simulated
                )

                // Scrubber (bottom)
                ScrubberView(offsetMinutes: $offsetMinutes)

                // Quick offsets (bottom)
                QuickOffsetsView { mins in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        offsetMinutes = mins
                    }
                }
                .frame(maxWidth: .infinity)

                // Copy meeting time
                Button {
                    let myTz = myEntry.timeZone
                    let targetTz = targetEntry.timeZone
                    let tf = DateFormatter()
                    tf.dateFormat = "h:mm a"
                    tf.timeZone = myTz
                    let myTime = tf.string(from: meetingTime)
                    tf.timeZone = targetTz
                    let targetTime = tf.string(from: meetingTime)

                    let df = DateFormatter()
                    df.dateFormat = "EEE, MMM d"
                    df.timeZone = myTz
                    let myDate = df.string(from: meetingTime)
                    df.timeZone = targetTz
                    let targetDate = df.string(from: meetingTime)

                    let datePart = myDate == targetDate
                        ? myDate
                        : "\(myDate) / \(targetDate)"

                    let myAbbr = myEntry.abbreviation(for: meetingTime)
                    let targetAbbr = targetEntry.abbreviation(for: meetingTime)
                    let text = "\(datePart) — \(myTime) \(myAbbr) (\(myTz.identifier)) / \(targetTime) \(targetAbbr) (\(targetTz.identifier))"
                    UIPasteboard.general.string = text
                    copyFeedback.impactOccurred()
                    withAnimation(.easeInOut(duration: 0.2)) { showCopied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation(.easeInOut(duration: 0.3)) { showCopied = false }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 12))
                            .contentTransition(.symbolEffect(.replace))
                        Text(showCopied ? "Copied!" : "Copy meeting time")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(showCopied ? .green : .white.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(cardSurface.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(showCopied ? Color.green.opacity(0.4) : cardBorder, lineWidth: 1)
                    )
                }

                // Schedule Google Meet
                Button { showScheduleMeet = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "video.fill")
                            .font(.system(size: 12))
                        Text(googleAuth.isSignedIn ? "Schedule Google Meet" : "Sign in & Schedule Meet")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(accentPink.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(accentPink.opacity(0.3), lineWidth: 1)
                    )
                }

                // Sign out link
                if googleAuth.isSignedIn {
                    Button { googleAuth.signOut() } label: {
                        Text("Sign out of Google")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(bgColor.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onReceive(timer) { _ in
            now = Date()
        }
        .sheet(isPresented: $showMyTzPicker) {
            TimezonePicker(title: "Your Timezone", selectedId: $myTzId)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showTargetTzPicker) {
            TimezonePicker(title: "Target Timezone", selectedId: $targetTzId)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showScheduleMeet) {
            ScheduleMeetSheet(date: meetingTime, myEntry: myEntry, targetEntry: targetEntry, auth: googleAuth)
                .presentationDetents([.medium, .large])
        }
    }

    private func tzButton(title: String, tzId: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .tracking(0.6)
                .foregroundStyle(dimText)

            Button(action: action) {
                HStack(spacing: 4) {
                    Text(timezones.first { $0.id == tzId }?.label ?? "")
                        .font(.system(size: 12))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(cardSurface.opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(cardBorder, lineWidth: 1)
                )
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    ContentView()
}
