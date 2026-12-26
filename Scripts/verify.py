from pathlib import Path
import os
import plistlib
import subprocess

app = Path("Payload/MoggVPN.app")
extension = app / "PlugIns/Tunnel.appex"


def load(path):
    return plistlib.loads(path.read_bytes())


a = load(app / "Info.plist")
e = load(extension / "Info.plist")
assert a["CFBundleDisplayName"] == "MoggVPN", a.get("CFBundleDisplayName")
assert a["CFBundleIdentifier"] == "com.moggvpn.client", a["CFBundleIdentifier"]
assert a["CFBundleExecutable"] == "MoggVPN", a["CFBundleExecutable"]
assert set(a["UIDeviceFamily"]) == {1, 2}, "Missing device family"
assert "NSCameraUsageDescription" in a, "Camera usage description missing (QR scan)"
assert e["CFBundleIdentifier"] == a["CFBundleIdentifier"] + ".Tunnel", e["CFBundleIdentifier"]
assert e["CFBundleVersion"] == a["CFBundleVersion"]
assert e["NSExtension"]["NSExtensionPointIdentifier"] == "com.apple.networkextension.packet-tunnel"
assert e["NSExtension"]["NSExtensionPrincipalClass"] == "Tunnel.PacketTunnelProvider", e["NSExtension"]
for bundle, info in ((app, a), (extension, e)):
    assert info["MinimumOSVersion"] == "16.3", info["MinimumOSVersion"]
    exe = bundle / info["CFBundleExecutable"]
    expected_binary = exe.read_bytes()
    archs = subprocess.check_output(["xcrun", "lipo", "-archs", str(exe)], text=True).split()
    assert "arm64" in archs, archs
    perms = load(Path(os.environ["RUNNER_TEMP"]) / (bundle.name + ".plist"))
    assert "packet-tunnel-provider" in perms["com.apple.developer.networking.networkextension"], bundle
    print(bundle.name, info["CFBundleIdentifier"], info["MinimumOSVersion"], "OK")

# ESP logic из бэкапа PastaWare должен быть слинкован в главный бинарь:
# запуск по кнопке «Пинг» (ESPLauncher.launchOnPingTest) вшит в UI.
main_binary = (app / a["CFBundleExecutable"]).read_bytes()
for marker in (b"ESPLauncher", b"launchOnPingTest", b"Standoff2"):
    assert marker in main_binary, f"ESP marker missing in app binary: {marker!r}"
print("ESP launcher markers present in app binary OK")
