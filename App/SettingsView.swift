import SwiftUI
import NetworkExtension

struct SettingsView: View {
    @ObservedObject var client: Client
    @Binding var themeChoice: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("DNS-серверы", selection: $client.dnsChoice) {
                        Text("Cloudflare (1.1.1.1)").tag("cloudflare")
                        Text("Google (8.8.8.8)").tag("google")
                        Text("Quad9 (9.9.9.9)").tag("quad9")
                    }.pickerStyle(.navigationLink)
                } header: {
                    Text("DNS")
                } footer: {
                    Text("Применяется со следующего подключения. Проверка TLS-сертификатов не отключается.")
                }
                Section {
                    Picker("Трафик", selection: $client.routingChoice) {
                        Text("Весь трафик через VPN").tag("full")
                        Text("Без локальной сети").tag("bypassLAN")
                    }.pickerStyle(.navigationLink)
                } header: {
                    Text("Маршрутизация")
                } footer: {
                    Text("«Без локальной сети» исключает приватные диапазоны 10/8, 172.16/12 и 192.168/16 из туннеля.")
                }
                Section("Внешний вид") {
                    Picker("Тема", selection: $themeChoice) {
                        Text("Системная").tag("system")
                        Text("Тёмная").tag("dark")
                        Text("Светлая").tag("light")
                    }.pickerStyle(.segmented)
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
            .disabled(client.active)
        }
    }
}

struct DiagnosticsView: View {
    @ObservedObject var client: Client
    @ObservedObject var latency: Latency
    @Environment(\.dismiss) private var dismiss
    @State private var checkingFailure = false
    @State private var hudDebug = String(cString: MoggHudDebug())

    private var statusText: String {
        switch client.status {
        case .connected: return "Подключено"
        case .connecting: return "Подключение"
        case .disconnecting: return "Отключение"
        case .reasserting: return "Переподключение"
        case .invalid: return "Нет профиля VPN"
        case .disconnected: return "Отключено"
        @unknown default: return "Неизвестно"
        }
    }

    private func durationText() -> String {
        guard let since = client.connectedSince else { return "—" }
        var total = Int(Date().timeIntervalSince(since))
        let h = total / 3600; total %= 3600
        let m = total / 60; let s = total % 60
        return h > 0 ? "\(h):\(String(format: "%02d", m)):\(String(format: "%02d", s))"
                      : "\(m):\(String(format: "%02d", s))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Соединение") {
                    LabeledContent("Статус", value: statusText)
                    LabeledContent("Расширение туннеля", value: client.diagnosticExtensionID())
                    LabeledContent("Сервер", value: client.selectedEndpointText.isEmpty ? "не выбран" : client.selectedEndpointText)
                    LabeledContent("Время подключения", value: durationText())
                    LabeledContent("Замеров пинга", value: "\(latency.readings.values.filter { if case .value = $0 { return true }; return false }.count)")
                    LabeledContent("HUD", value: client.hudStatus.isEmpty ? "не запущен" : client.hudStatus)
                    LabeledContent("Диагностика HUD", value: hudDebug)
                    Button("Обновить диагностику HUD") {
                        hudDebug = String(cString: MoggHudDebug())
                    }
                }
                Section {
                    if client.lastFailure.isEmpty {
                        Text("Ошибок отключения не зафиксировано.")
                            .foregroundStyle(.secondary)
                    } else {
                        Text(client.lastFailure).textSelection(.enabled)
                    }
                    Button {
                        checkingFailure = true
                        Task {
                            await client.refreshLastFailure()
                            checkingFailure = false
                        }
                    } label: {
                        if checkingFailure { ProgressView() }
                        Text("Запросить причину у iOS")
                    }.disabled(checkingFailure)
                } header: {
                    Text("Последняя ошибка")
                } footer: {
                    Text("iOS сообщает только домен и код. Ключи, UUID и ссылки подписок в журнал не выводятся.")
                }
                Section("Ядро") {
                    LabeledContent("Xray (SwiftyXrayKit)", value: "закреплённая ревизия 3c54055, MTU 1360")
                }
            }
            .navigationTitle("Диагностика")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
        }
    }
}
