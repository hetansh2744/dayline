import SwiftUI
import EventKit
import EventKitUI
import Combine

@main
struct DaylineApp: App {
    var body: some Scene { WindowGroup { DayBoard() } }
}

@MainActor
final class CalendarModel: ObservableObject {
    let store = EKEventStore()
    @Published var authorized = false
    @Published var events: [EKEvent] = []
    @Published var calendars: [EKCalendar] = []
    @Published var selectedCalendar: String? = nil
    @Published var day = Date()
    @Published var error: String?
    func refresh() {
        authorized = EKEventStore.authorizationStatus(for: .event) == .fullAccess
        guard authorized else { events = []; calendars = []; return }
        calendars = store.calendars(for: .event).sorted { $0.title < $1.title }
        if let id = selectedCalendar, !calendars.contains(where: { $0.calendarIdentifier == id }) { selectedCalendar = nil }
        let start = Calendar.current.startOfDay(for: day)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return }
        let chosen = selectedCalendar.map { id in calendars.filter { $0.calendarIdentifier == id } }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: chosen)
        events = store.events(matching: predicate).sorted {
            if $0.isAllDay != $1.isAllDay { return $0.isAllDay }
            return $0.startDate < $1.startDate
        }
    }
    func connect() async {
        do { _ = try await store.requestFullAccessToEvents(); refresh() }
        catch { self.error = error.localizedDescription }
    }
    func newEvent() -> EKEvent {
        let event = EKEvent(eventStore: store)
        let date = Calendar.current.isDateInToday(day) ? Date() : Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day)!
        event.startDate = date
        event.endDate = date.addingTimeInterval(3600)
        event.calendar = calendars.first(where: { $0.calendarIdentifier == selectedCalendar && $0.allowsContentModifications }) ?? store.defaultCalendarForNewEvents
        return event
    }
}

struct EventSelection: Identifiable {
    let id = UUID()
    let event: EKEvent
    let isNew: Bool
}

struct DayBoard: View {
    @StateObject private var model = CalendarModel()
    @Environment(\.scenePhase) private var scenePhase
    @State private var selection: EventSelection?
    @State private var settings = false
    private let amber = Color(red: 0.96, green: 0.83, blue: 0.30)
    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.07, green: 0.08, blue: 0.075).ignoresSafeArea()
                if model.authorized { board }
                else {
                    VStack(spacing: 22) {
                        Image(systemName: "tram.fill").font(.system(size: 54)).foregroundStyle(amber)
                        Text("Your day, on track.").font(.largeTitle.bold())
                        Text("Connect the calendars on your iPhone to see your day as a live arrivals board. Your events stay in Apple’s calendar system.")
                            .multilineTextAlignment(.center).foregroundStyle(.secondary)
                        Button("Connect Apple Calendar") { Task { await model.connect() } }
                            .buttonStyle(.borderedProminent).tint(amber).foregroundStyle(.black)
                        if EKEventStore.authorizationStatus(for: .event) == .denied || EKEventStore.authorizationStatus(for: .event) == .writeOnly {
                            Text("Allow Full Access in Settings to display your events.").font(.footnote)
                            Button("Open Settings") { openSettings() }
                        }
                    }.padding(30)
                }
            }
            .foregroundStyle(.white)
            .navigationTitle("dayline ↗")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { settings = true } label: { Image(systemName: "gearshape") }.accessibilityLabel("Calendar settings") }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { selection = EventSelection(event: model.newEvent(), isNew: true) } label: { Image(systemName: "plus") }
                        .disabled(!model.authorized || !model.calendars.contains(where: { $0.allowsContentModifications }))
                        .accessibilityLabel("Add event")
                }
            }
            .sheet(item: $selection, onDismiss: { model.refresh() }) { item in
                if item.isNew {
                    EventEditor(store: model.store, event: item.event) { selection = nil; model.refresh() }.ignoresSafeArea()
                } else {
                    EventDetails(event: item.event) { selection = nil; model.refresh() }.ignoresSafeArea()
                }
            }
            .sheet(isPresented: $settings) { settingsView }
            .alert("Calendar access", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) { Button("OK") { model.error = nil } } message: { Text(model.error ?? "") }
            .task { model.refresh() }
            .onChange(of: scenePhase) { _, phase in if phase == .active { model.refresh() } }
            .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in model.refresh() }
            .onChange(of: model.day) { _, _ in model.refresh() }
            .onChange(of: model.selectedCalendar) { _, _ in model.refresh() }
        }.preferredColorScheme(.dark).tint(amber)
    }
    private var board: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Button { moveDay(-1) } label: { Image(systemName: "chevron.left").padding(8) }.accessibilityLabel("Previous day")
                    DatePicker("Date", selection: $model.day, displayedComponents: .date).labelsHidden()
                    Button { moveDay(1) } label: { Image(systemName: "chevron.right").padding(8) }.accessibilityLabel("Next day")
                    Spacer()
                    Button("Today") { model.day = Date() }
                }.font(.footnote)
                Rectangle().fill(.white).frame(height: 4)
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(Calendar.current.isDateInToday(model.day) ? "Today’s arrivals" : "Your day ahead").font(.largeTitle.bold())
                        Text(model.day.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased()).font(.caption.monospaced()).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "arrow.down.right").font(.largeTitle)
                }
                HStack { Text("LN   DESTINATION / EVENT"); Spacer(); Text(Calendar.current.isDateInToday(model.day) ? "MIN" : "TIME") }
                    .font(.caption2.monospaced()).foregroundStyle(.secondary)
                if model.events.isEmpty {
                    ContentUnavailableView("No arrivals", systemImage: "calendar", description: Text("Tap + to add an event, or choose another calendar."))
                }
                TimelineView(.periodic(from: .now, by: 15)) { timeline in
                    LazyVStack(spacing: 0) {
                        ForEach(Array(model.events.enumerated()), id: \.offset) { _, event in
                            Button { selection = EventSelection(event: event, isNew: false) } label: {
                                eventRow(event, now: timeline.date)
                            }.buttonStyle(.plain)
                            Divider().overlay(Color.white.opacity(0.1))
                        }
                    }
                }
                HStack {
                    Circle().fill(.green).frame(width: 6, height: 6)
                    Text("APPLE CALENDAR").font(.caption2.monospaced())
                    Spacer()
                    Text("\(model.events.count) stops").font(.caption2.monospaced())
                }.foregroundStyle(.secondary)
            }.padding(22)
        }.refreshable { model.refresh() }
    }
    private func eventRow(_ event: EKEvent, now: Date) -> some View {
        HStack(spacing: 13) {
            Text(String((event.calendar.title).prefix(1)).uppercased())
                .font(.caption.bold()).frame(width: 29, height: 29)
                .background(Color(cgColor: event.calendar.cgColor), in: Circle())
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title ?? "Untitled event").font(.system(.body, design: .monospaced).bold()).foregroundStyle(amber)
                Text(event.isAllDay ? "ALL DAY" : event.startDate.formatted(date: .omitted, time: .shortened) + " · " + event.calendar.title)
                    .font(.caption2).foregroundStyle(.secondary)
                if let location = event.location, !location.isEmpty { Text(location).font(.caption2).foregroundStyle(.secondary).lineLimit(2) }
            }
            Spacer(minLength: 8)
            Text(arrival(event, now: now)).font(.system(.title3, design: .monospaced).bold()).foregroundStyle(amber)
                .minimumScaleFactor(0.7).lineLimit(1)
        }.padding(.vertical, 22).opacity(event.endDate < now && !event.isAllDay ? 0.5 : 1)
    }
    private func arrival(_ event: EKEvent, now: Date) -> String {
        if event.isAllDay { return "ALL" }
        if !Calendar.current.isDateInToday(model.day) { return event.startDate.formatted(date: .omitted, time: .shortened) }
        if event.endDate <= now { return "DONE" }
        if event.startDate <= now { return "LIVE" }
        return String(Int(ceil(event.startDate.timeIntervalSince(now) / 60)))
    }
    private var settingsView: some View {
        NavigationStack {
            Form {
                Section("Visible calendar") {
                    Picker("Calendar", selection: $model.selectedCalendar) {
                        Text("All calendars").tag(String?.none)
                        ForEach(model.calendars, id: \.calendarIdentifier) { calendar in
                            Text(calendar.title).tag(Optional(calendar.calendarIdentifier))
                        }
                    }
                }
                Section("Apple Calendar connection") {
                    Text("Dayline uses the calendars already configured on this iPhone. Changes use Apple’s calendar store; iCloud sync follows your device’s account settings.")
                    Text("Add recurrence and alerts in the event editor. Calendar alerts are delivered by iOS, subject to your Calendar notification and Focus settings.")
                    Button("Open Dayline permissions") { openSettings() }
                }
                Section("About this build") {
                    Text("Native calendar app · iOS 17+\nNo analytics or external server. No Home Screen widget in this version. Existing web-app sample events are not imported.")
                }
            }.navigationTitle("Your lines").toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { settings = false } } }
        }
    }
    private func moveDay(_ n: Int) { if let d = Calendar.current.date(byAdding: .day, value: n, to: model.day) { model.day = d } }
    private func openSettings() { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
}

struct EventEditor: UIViewControllerRepresentable {
    let store: EKEventStore
    let event: EKEvent
    let done: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let vc = EKEventEditViewController()
        vc.eventStore = store; vc.event = event; vc.editViewDelegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ vc: EKEventEditViewController, context: Context) {}
    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let done: () -> Void
        init(done: @escaping () -> Void) { self.done = done }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) { done() }
    }
}
struct EventDetails: UIViewControllerRepresentable {
    let event: EKEvent
    let done: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> UINavigationController {
        let vc = EKEventViewController()
        vc.event = event; vc.allowsEditing = event.calendar.allowsContentModifications
        vc.allowsCalendarPreview = false; vc.delegate = context.coordinator
        return UINavigationController(rootViewController: vc)
    }
    func updateUIViewController(_ vc: UINavigationController, context: Context) {}
    final class Coordinator: NSObject, EKEventViewDelegate {
        let done: () -> Void
        init(done: @escaping () -> Void) { self.done = done }
        func eventViewController(_ controller: EKEventViewController, didCompleteWith action: EKEventViewAction) { done() }
    }
}
