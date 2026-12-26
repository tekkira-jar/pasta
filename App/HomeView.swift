import SwiftUI
import NetworkExtension
import PhotosUI

struct Home: View {
    @StateObject private var client = Client()
    @State private var photo: PhotosPickerItem?
    @State private var qrError = false
    @State private var readingQR = false
    @State private var input = ""
    @State private var removing: Feed?
    @Environment(\.scenePhase) private var phase
    @StateObject private var latency = Latency()
    @State private var refreshing = Set<UUID>()
    @AppStorage("volumeUnit") private var unit = "auto"
    @AppStorage("themeChoice") private var themeChoice = "dark"
    @State private var search = ""
    @State private var onlyFavorites = false
    @State private var collapsed = Set<UUID>()
    @State private var renameText = ""
    @State private var scanningQR = false

    // Одна презентация на экран: несколько .sheet на одном view SwiftUI не гарантирует.
    private enum SheetKind: Identifiable {
        case details(Feed), settings, diagnostics, rename(Feed), add
        var id: String {
            switch self {
            case .details(let f): return "details-\(f.id)"
            case .settings: return "settings"
            case .diagnostics: return "diagnostics"
            case .rename(let f): return "rename-\(f.id)"
            case .add: return "add"
            }
        }
    }
    @State private var sheet: SheetKind?

    private var locked: Bool { client.active || client.busy }
    private var connected: Bool { client.status == .connected }
    private var accent: Color {
        if connected { return Style.green }
        if !client.lastFailure.isEmpty && !client.active { return .red }
        return Style.ice
    }
    var label: String {
        switch client.status {
        case .connected: return "Подключено"
        case .connecting, .reasserting: return "Подключение…"
        case .disconnecting: return "Отключение…"
        default: return "Отключено"
        }
    }

    private func visibleLinks(_ feed: Feed) -> [String] {
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return feed.links.filter { link in
            if onlyFavorites && !client.isFavorite(link) { return false }
            if needle.isEmpty { return true }
            return Feed.name(link).lowercased().contains(needle)
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { area in
                VStack(spacing: 0) {
                    header
                    if area.size.width >= 720 {
                        HStack(spacing: 0) {
                            ScrollView {
                                controls.frame(maxWidth: .infinity)
                                    .padding(.top, max(0, (area.size.height - 480) / 2))
                                    .padding(.horizontal, 20)
                            }.frame(width: min(415, area.size.width * 0.42))
                            Divider()
                            ScrollView { profiles.frame(maxWidth: 720).padding(20) }
                                .frame(maxWidth: .infinity)
                        }
                    } else {
                        ScrollView {
                            VStack(spacing: 24) {
                                controls
                                if !client.feeds.isEmpty { profiles }
                            }
                            .frame(maxWidth: 570).padding(.horizontal, 16).padding(.bottom, 30)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .background { background }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $sheet) { kind in
                switch kind {
                case .details(let feed):
                    PlanDetails(feed: feed, unit: $unit).presentationDetents([.medium, .large])
                case .settings:
                    SettingsView(client: client, themeChoice: $themeChoice)
                case .diagnostics:
                    DiagnosticsView(client: client, latency: latency)
                        .presentationDetents([.medium, .large])
                case .rename(let feed):
                    NavigationStack {
                        Form {
                            TextField("Название подписки", text: $renameText)
                        }
                        .navigationTitle("Переименовать")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            Button("Отмена") { sheet = nil }
                            Button("Сохранить") {
                                client.rename(feed, to: renameText)
                                sheet = nil
                            }.disabled(renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    .presentationDetents([.medium])
                case .add:
                    addSheet
                }
            }
            .alert("MoggVPN", isPresented: Binding(get: { !client.error.isEmpty }, set: { _ in client.error = "" })) {
                Button("OK") {}
            } message: { Text(client.error) }
            .confirmationDialog("Удалить подписку и её серверы?", isPresented: Binding(get: { removing != nil }, set: { _ in removing = nil }), presenting: removing) { item in
                Button("Удалить", role: .destructive) {
                    do { try client.save(client.feeds.filter { $0.id != item.id }) }
                    catch { client.error = "Не удалось сохранить изменения" }
                }
            }
        }
        .tint(Style.ice)
        .onChange(of: client.active) { _ in latency.reset() }
        .onChange(of: client.feeds.map(\.links)) { _ in latency.reset() }
        .onReceive(NotificationCenter.default.publisher(for: .NEVPNStatusDidChange)) { _ in client.sync() }
        .task { await client.setup(); await client.refreshIfNeeded() }
        .onChange(of: phase) { value in
            if value == .active { client.sync(); Task { await client.refreshIfNeeded() } }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            BrandMark().frame(width: 32, height: 28)
            (Text("Mogg").foregroundColor(.white) + Text("VPN").foregroundColor(Style.ice))
                .font(.system(size: 24, weight: .bold, design: .rounded))
            Spacer()
            if client.busy { ProgressView() }
            Button { sheet = .diagnostics } label: {
                Image(systemName: "info.circle").font(.system(size: 16, weight: .semibold))
                    .frame(width: 40, height: 40).background(.white.opacity(0.09), in: Circle())
            }.accessibilityLabel("Диагностика")
            Button { sheet = .settings } label: {
                Image(systemName: "gearshape").font(.system(size: 16, weight: .semibold))
                    .frame(width: 40, height: 40).background(.white.opacity(0.09), in: Circle())
            }.accessibilityLabel("Настройки")
            Button { sheet = .add } label: {
                Image(systemName: "plus").font(.system(size: 17, weight: .semibold))
                    .frame(width: 40, height: 40).background(.white.opacity(0.09), in: Circle())
            }.accessibilityLabel("Добавить подписку").disabled(locked)
        }.padding(.horizontal, 22).padding(.vertical, 10)
        .background(Color(red: 0.027, green: 0.043, blue: 0.086))
    }

    private var background: some View {
        ZStack {
            Color(red: 0.027, green: 0.043, blue: 0.086)
            RadialGradient(colors: [accent.opacity(0.13), .clear],
                           center: .top, startRadius: 0, endRadius: 520)
        }.ignoresSafeArea()
    }

    private var addSheet: some View {
        NavigationStack {
            Form {
                Section("HTTPS-подписка, список или ссылка сервера") {
                    TextEditor(text: $input).frame(minHeight: 125).autocorrectionDisabled().textInputAutocapitalization(.never)
                    Button { scanningQR = true } label: {
                        Label("Сканировать QR-код камерой", systemImage: "qrcode.viewfinder")
                    }
                    PhotosPicker(selection: $photo, matching: .images) {
                        Label("QR-код из фото", systemImage: "qrcode")
                    }
                    .disabled(readingQR)
                    .onChange(of: photo) { item in
                        guard let item else { return }
                        qrError = false
                        readingQR = true
                        Task {
                            defer { readingQR = false; photo = nil }
                            guard let data = try? await item.loadTransferable(type: Data.self),
                                  let decoded = await QRReader.read(data) else {
                                qrError = true
                                return
                            }
                            input = decoded
                        }
                    }
                    if readingQR { ProgressView() }
                    if qrError { Text("QR-код не найден. Выберите другое фото.").foregroundColor(.orange) }
                    PasteButton(payloadType: String.self) { input = $0.joined(separator: "\n") }
                }
                Text("VLESS · VMess · Trojan · Shadowsocks, plain-список, Base64, Clash YAML и Xray JSON.\nДобавляйте только доверенные источники. Для DNS используется Cloudflare, если не выбрано иное в настройках.")
                Button("Импортировать") {
                    let text = input
                    input = ""
                    sheet = nil
                    Task { await client.add(text) }
                }.disabled(input.isEmpty || readingQR)
            }
            .navigationTitle("Новая подписка")
            .toolbar { Button("Отмена") { sheet = nil } }
        }
        .sheet(isPresented: $scanningQR) {
            NavigationStack {
                QRScannerView { text in input = text }
            }
        }
        .onDisappear { input = ""; qrError = false }
    }

    private var controls: some View {
        VStack(spacing: 11) {
            PowerButton(color: accent, connected: connected, pending: client.active && !connected) {
                Task { await client.toggle() }
            }
            .disabled(client.busy || (!client.active && client.selected.isEmpty))
            .padding(.top, 8)
            HStack(spacing: 8) {
                Circle().fill(client.active ? accent : Color.secondary).frame(width: 7, height: 7)
                Text(label).font(.system(size: 23, weight: .bold, design: .rounded))
                if connected, let since = client.connectedSince {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text("· \(Self.duration(context.date.timeIntervalSince(since)))")
                            .font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                    }
                }
            }
            if !client.selected.isEmpty {
                HStack(spacing: 7) {
                    Text(FlagBook.flag(forName: Feed.name(client.selected)))
                    Text(Feed.name(client.selected)).lineLimit(1)
                    PingButton(latency: latency, link: client.selected) { Task { await client.startHUDForTest() } }
                }.font(.subheadline).foregroundStyle(.secondary)
            }
            if !client.lastFailure.isEmpty && !client.active {
                Text(client.lastFailure).font(.footnote.weight(.medium))
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled).foregroundColor(.orange).padding(12)
                    .background(.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            }
            if !client.refreshNotice.isEmpty {
                Text(client.refreshNotice).font(.footnote).foregroundColor(.orange)
            }
            if !client.hudStatus.isEmpty {
                Text(client.hudStatus).font(.footnote.weight(.medium)).foregroundStyle(.green)
            }
            if client.feeds.isEmpty {
                Text("Добавьте ссылку от провайдера, отсканируйте QR-код или выберите снимок с ним.")
                    .multilineTextAlignment(.center).foregroundStyle(.secondary).font(.subheadline)
                Button { sheet = .add } label: {
                    Label("Добавить подписку", systemImage: "plus").font(.headline).padding(6)
                }.buttonStyle(.borderedProminent).foregroundColor(.black).disabled(locked)
            } else if client.active {
                Text("Чтобы сменить сервер, отключите VPN.").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private static func duration(_ seconds: TimeInterval) -> String {
        var total = max(0, Int(seconds))
        let h = total / 3600; total %= 3600
        let m = total / 60; let s = total % 60
        return h > 0 ? "\(h):\(String(format: "%02d", m)):\(String(format: "%02d", s))"
                     : "\(m):\(String(format: "%02d", s))"
    }

    private var profiles: some View {
        LazyVStack(alignment: .leading, spacing: 15) {
            if client.feeds.isEmpty {
                Label("Здесь появятся серверы", systemImage: "network").foregroundStyle(.secondary)
            }
            if !client.feeds.isEmpty {
                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Поиск серверов", text: $search)
                            .autocorrectionDisabled().textInputAutocapitalization(.never)
                    }
                    .padding(.horizontal, 10).frame(minHeight: 40)
                    .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                    Button { onlyFavorites.toggle() } label: {
                        Image(systemName: onlyFavorites ? "star.fill" : "star")
                            .foregroundColor(onlyFavorites ? .yellow : .secondary)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.06), in: Circle())
                    }.accessibilityLabel("Только избранное")
                }
            }
            ForEach(client.feeds) { feed in section(feed) }
            if !client.feeds.isEmpty {
                Text(client.active ? "Пинг измеряется через VPN." : "Пинг показывает время TCP-подключения к серверу.")
                    .font(.caption).foregroundStyle(.secondary).padding(.horizontal, 6)
            }
        }
    }

    func section(_ feed: Feed) -> some View {
        let links = visibleLinks(feed)
        let isCollapsed = collapsed.contains(feed.id)
        return LazyVStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Button {
                    if isCollapsed { collapsed.remove(feed.id) } else { collapsed.insert(feed.id) }
                } label: {
                    Image(systemName: isCollapsed ? "chevron.down" : "chevron.up")
                        .font(.caption.weight(.bold)).foregroundColor(.secondary)
                        .frame(width: 28, height: 40)
                }.accessibilityLabel(isCollapsed ? "Развернуть подписку" : "Свернуть подписку")
                Text(feed.displayName).font(.headline).lineLimit(1)
                Spacer()
                if feed.source != nil {
                    Button {
                        refreshing.insert(feed.id)
                        Task { await client.refresh(feed); refreshing.remove(feed.id) }
                    } label: {
                        if refreshing.contains(feed.id) { ProgressView() }
                        else { Image(systemName: "arrow.clockwise").frame(width: 38, height: 40) }
                    }.disabled(client.busy || refreshing.contains(feed.id)).accessibilityLabel("Обновить подписку")
                }
                Menu {
                    if feed.source != nil {
                        Button { sheet = .details(feed) } label: { Label("Данные тарифа", systemImage: "chart.bar") }
                    }
                    Button {
                        renameText = feed.displayName
                        sheet = .rename(feed)
                    } label: { Label("Переименовать", systemImage: "pencil") }
                    Button(role: .destructive) { removing = feed } label: {
                        Label("Удалить подписку", systemImage: "trash")
                    }.disabled(locked)
                } label: { Image(systemName: "ellipsis").frame(width: 34, height: 40) }
                .accessibilityLabel("Действия с подпиской")
            }.padding(.horizontal, 16).padding(.top, 6)
            if !isCollapsed {
                if feed.source != nil {
                    Button {
                        sheet = .details(feed)
                    } label: {
                        PlanPanel(plan: feed.plan, unit: unit)
                    }.buttonStyle(.plain).padding(.horizontal, 14).padding(.top, 6)
                }
                HStack(spacing: 12) {
                    Text("Серверы · \(links.count)").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        // «Пинг всех» — тоже тест пинга: запускает HUD (Cheat/).
                        Task { await client.startHUDForTest() }
                        latency.measure(feed.links)
                    } label: {
                        Label("Пинг всех", systemImage: "waveform.path.ecg").font(.subheadline.weight(.medium))
                            .frame(minHeight: 40)
                    }.disabled(latency.checking)
                    Button {
                        Task { await client.startHUDForTest() }
                        latency.measure(feed.links) { best in
                            if let best { client.choose(best) }
                        }
                    } label: {
                        Label("Самый быстрый", systemImage: "bolt.fill").font(.subheadline.weight(.medium))
                            .frame(minHeight: 40)
                    }.disabled(latency.checking || locked)
                }.padding(.horizontal, 16).padding(.top, 7)
                if links.isEmpty {
                    Text("Ничего не найдено по текущему поиску.")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                }
                ForEach(links, id: \.self) { link in
                    serverRow(link)
                }
            }
        }.padding(.bottom, 7)
        .background(Style.panel, in: RoundedRectangle(cornerRadius: 23))
        .overlay(RoundedRectangle(cornerRadius: 23).stroke(.white.opacity(0.075)))
    }

    @ViewBuilder
    private func serverRow(_ link: String) -> some View {
        let selected = client.selected == link
        let name = Feed.name(link)
        HStack(spacing: 6) {
            Button { client.choose(link) } label: {
                HStack(spacing: 10) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 19)).foregroundColor(selected ? accent : .white.opacity(0.25))
                    Text(FlagBook.flag(forName: name))
                        .font(.system(size: 18))
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(name).font(.subheadline.weight(.semibold)).lineLimit(2)
                            .foregroundColor(.white)
                        Text(String(link.prefix { $0 != ":" }).uppercased())
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(0.9).foregroundColor(.secondary)
                    }
                    Spacer(minLength: 0)
                }.contentShape(Rectangle()).frame(minHeight: 50)
            }.buttonStyle(.plain).disabled(locked)
            Button { client.toggleFavorite(link) } label: {
                Image(systemName: client.isFavorite(link) ? "star.fill" : "star")
                    .foregroundColor(client.isFavorite(link) ? .yellow : .secondary)
                    .font(.system(size: 15))
                    .frame(width: 36, height: 44)
            }.accessibilityLabel(client.isFavorite(link) ? "Убрать из избранного" : "В избранное")
            PingButton(latency: latency, link: link) { Task { await client.startHUDForTest() } }
        }
        .padding(.vertical, 5).padding(.horizontal, 10)
        .background(selected ? accent.opacity(0.10) : .clear, in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(selected ? accent.opacity(0.27) : .clear))
        .padding(.horizontal, 7).padding(.vertical, 2)
    }
}
