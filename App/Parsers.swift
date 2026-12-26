import Foundation

// Дополнительные импортёры поверх построчного Feed.parse:
// Clash YAML (список proxies) и Xray JSON (outbounds).
// Это простые построчные/JSON-парсеры без внешней зависимости YAML:
// для Clash разбираются плоские записи proxies с вложенными reality-opts.

enum LinkBuilder {
    static func hostField(_ host: String) -> String {
        let h = host.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.contains(":"), !h.hasPrefix("["), !h.hasPrefix("]") { return "[\(h)]" }
        return h
    }

    static func fragment(_ name: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~!$&'()*+,;=:@/?"))
        return name.addingPercentEncoding(withAllowedCharacters: allowed) ?? name
    }

    static func query(_ pairs: [(String, String?)]) -> String {
        let parts = pairs.compactMap { key, value -> String? in
            guard let value, !value.isEmpty else { return nil }
            let enc = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
            return "\(key)=\(enc)"
        }
        return parts.isEmpty ? "" : "?" + parts.joined(separator: "&")
    }

    static func proxy(type: String, name: String, server: String, port: Int,
                      id: String, password: String, cipher: String,
                      network: String, tls: Bool, serverName: String,
                      flow: String, publicKey: String, shortId: String,
                      fingerprint: String) -> String? {
        guard !server.isEmpty, port > 0 else { return nil }
        let host = hostField(server)
        let security = tls ? "tls" : "none"
        switch type.lowercased() {
        case "vless":
            guard !id.isEmpty else { return nil }
            var q: [(String, String?)] = [("encryption", "none")]
            if tls || !publicKey.isEmpty {
                q.append(("security", publicKey.isEmpty ? security : "reality"))
            }
            q += [("type", network.isEmpty ? "tcp" : network), ("sni", serverName),
                  ("flow", flow), ("pbk", publicKey), ("sid", shortId),
                  ("fp", fingerprint.isEmpty ? "chrome" : fingerprint)]
            return "vless://\(id)@\(host):\(port)\(query(q))#\(fragment(name))"
        case "vmess":
            guard !id.isEmpty else { return nil }
            let obj: [String: Any] = [
                "v": "2", "ps": name, "add": server, "port": port, "id": id,
                "aid": 0, "scy": "auto", "net": network.isEmpty ? "tcp" : network,
                "tls": tls ? "tls" : "", "sni": serverName
            ]
            guard let data = try? JSONSerialization.data(withJSONObject: obj) else { return nil }
            return "vmess://" + data.base64EncodedString() + "#" + fragment(name)
        case "trojan":
            guard !password.isEmpty else { return nil }
            let q: [(String, String?)] = [("security", tls ? "tls" : "none"),
                                          ("type", network.isEmpty ? "tcp" : network),
                                          ("sni", serverName), ("fp", fingerprint)]
            return "trojan://\(password)@\(host):\(port)\(query(q))#\(fragment(name))"
        case "ss", "shadowsocks":
            let method = cipher.isEmpty ? "aes-128-gcm" : cipher
            guard !password.isEmpty else { return nil }
            let user = Data("\(method):\(password)".utf8).base64EncodedString()
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
            return "ss://\(user)@\(host):\(port)#\(fragment(name))"
        default:
            return nil
        }
    }
}

enum ClashParser {
    static func links(from body: String) -> [String]? {
        guard body.contains("\nproxies:") || body.hasPrefix("proxies:") else { return nil }
        var items: [[String: String]] = []
        var current: [String: String]?
        // Ключ в записи: "key: value" на глубине >= 2 пробелов; item начинается с "- ".
        for rawLine in body.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(rawLine)
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("- ") || trimmed == "-" {
                if let current { items.append(current) }
                current = [:]
                let rest = String(trimmed.dropFirst(1)).trimmingCharacters(in: .whitespaces)
                if let pair = parsePair(rest) { current?[pair.0] = pair.1 }
                continue
            }
            guard current != nil else { continue }
            if let pair = parsePair(trimmed) {
                current?[pair.0] = pair.1
            }
        }
        if let current { items.append(current) }
        guard !items.isEmpty else { return nil }
        let links = items.compactMap { item -> String? in
            let reality = item.filter { $0.key.hasPrefix("reality-opts.") }
            return LinkBuilder.proxy(
                type: item["type"] ?? "",
                name: item["name"] ?? item["server"] ?? "",
                server: item["server"] ?? "",
                port: Int(item["port"] ?? "") ?? 0,
                id: item["uuid"] ?? item["id"] ?? "",
                password: item["password"] ?? "",
                cipher: item["cipher"] ?? "",
                network: item["network"] ?? "",
                tls: item["tls"] == "true" || !(item["public-key"] ?? "").isEmpty || !(reality["reality-opts.public-key"] ?? "").isEmpty,
                serverName: item["servername"] ?? item["sni"] ?? "",
                flow: item["flow"] ?? "",
                publicKey: item["public-key"] ?? reality["reality-opts.public-key"] ?? "",
                shortId: item["short-id"] ?? reality["reality-opts.short-id"] ?? "",
                fingerprint: item["client-fingerprint"] ?? item["fingerprint"] ?? "")
        }
        return links.isEmpty ? nil : links
    }

    private static func parsePair(_ text: String) -> (String, String)? {
        guard let colon = text.firstIndex(of: ":") else { return nil }
        let key = String(text[..<colon]).trimmingCharacters(in: .whitespaces).lowercased()
        var value = String(text[text.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
        if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 {
            value = String(value.dropFirst().dropLast())
        } else if value.hasPrefix("'") && value.hasSuffix("'") && value.count >= 2 {
            value = String(value.dropFirst().dropLast())
        }
        return (key, value)
    }
}

enum XrayJSONParser {
    static func links(from body: String) -> [String]? {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{"), let data = trimmed.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let outbounds = root["outbounds"] as? [[String: Any]] else { return nil }
        let links = outbounds.compactMap { outbound -> String? in
            let protocolName = outbound["protocol"] as? String ?? ""
            if ["freedom", "blackhole", "direct", "block"].contains(protocolName) { return nil }
            let settings = outbound["settings"] as? [String: Any] ?? [:]
            let stream = outbound["streamSettings"] as? [String: Any] ?? [:]
            let network = stream["network"] as? String ?? "tcp"
            let security = stream["security"] as? String ?? ""
            let tlsSettings = stream["tlsSettings"] as? [String: Any] ?? [:]
            let reality = stream["realitySettings"] as? [String: Any] ?? [:]
            let serverName = (tlsSettings["serverName"] as? String)
                ?? (reality["serverName"] as? String) ?? ""
            let publicKey = reality["publicKey"] as? String ?? ""
            let shortId = (reality["shortId"] as? String) ?? ""
            let fingerprint = (reality["fingerprint"] as? String)
                ?? (tlsSettings["fingerprint"] as? String) ?? ""
            let tag = outbound["tag"] as? String ?? ""
            let tls = security == "tls" || security == "reality" || !publicKey.isEmpty

            func firstServer() -> (String, Int)? {
                if let vnext = settings["vnext"] as? [[String: Any]], let first = vnext.first {
                    let addr = first["address"] as? String ?? ""
                    let port = number(first["port"])
                    return (addr, port)
                }
                if let servers = settings["servers"] as? [[String: Any]], let first = servers.first {
                    let addr = first["address"] as? String ?? ""
                    let port = number(first["port"])
                    return (addr, port)
                }
                return nil
            }
            guard let (server, port) = firstServer() else { return nil }

            switch protocolName {
            case "vless":
                let vnext = settings["vnext"] as? [[String: Any]]
                let user = vnext?.first?["users"] as? [[String: Any]]
                let id = user?.first?["id"] as? String ?? ""
                let flow = user?.first?["flow"] as? String ?? ""
                return LinkBuilder.proxy(type: "vless", name: tag.isEmpty ? server : tag,
                                         server: server, port: port, id: id, password: "",
                                         cipher: "", network: network, tls: tls,
                                         serverName: serverName, flow: flow,
                                         publicKey: publicKey, shortId: shortId,
                                         fingerprint: fingerprint)
            case "vmess":
                let vnext = settings["vnext"] as? [[String: Any]]
                let user = vnext?.first?["users"] as? [[String: Any]]
                let id = user?.first?["id"] as? String ?? ""
                return LinkBuilder.proxy(type: "vmess", name: tag.isEmpty ? server : tag,
                                         server: server, port: port, id: id, password: "",
                                         cipher: "", network: network, tls: tls,
                                         serverName: serverName, flow: "",
                                         publicKey: "", shortId: "", fingerprint: "")
            case "trojan":
                let srv = (settings["servers"] as? [[String: Any]])?.first
                let password = srv?["password"] as? String ?? ""
                return LinkBuilder.proxy(type: "trojan", name: tag.isEmpty ? server : tag,
                                         server: server, port: port, id: "", password: password,
                                         cipher: "", network: network, tls: tls,
                                         serverName: serverName, flow: "",
                                         publicKey: "", shortId: "", fingerprint: fingerprint)
            case "shadowsocks":
                let srv = (settings["servers"] as? [[String: Any]])?.first
                let password = srv?["password"] as? String ?? ""
                let method = srv?["method"] as? String ?? ""
                return LinkBuilder.proxy(type: "ss", name: tag.isEmpty ? server : tag,
                                         server: server, port: port, id: "", password: password,
                                         cipher: method, network: network, tls: false,
                                         serverName: "", flow: "",
                                         publicKey: "", shortId: "", fingerprint: "")
            default:
                return nil
            }
        }
        return links.isEmpty ? nil : links
    }

    private static func number(_ value: Any?) -> Int {
        if let n = value as? Int { return n }
        if let n = value as? NSNumber { return n.intValue }
        if let s = value as? String { return Int(s) ?? 0 }
        return 0
    }
}
