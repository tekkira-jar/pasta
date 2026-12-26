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
assert a["CFBundleIdentifier"] == "app.lumaclient.ios", a["CFBundleIdentifier"]
assert a["CFBundleExecutable"] == "MoggVPN", a["CFBundleExecutable"]
assert set(a["UIDeviceFamily"]) == {1, 2}, "Missing device family"
assert "NSCameraUsageDescription" in a, "Camera usage description missing (QR scan)"
assert "UIApplicationSceneManifest" not in a, "Scene manifest breaks legacy AppDelegate window (black screen)"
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

# TrollStore-зависимости из pasta: приложению нужны платформенные права
# HUD-воркера (persona-spawn, task_for_pid, SpringBoard window hosting).
app_perms = load(Path(os.environ["RUNNER_TEMP"]) / (app.name + ".plist"))
for key in ("platform-application", "task_for_pid-allow", "com.apple.springboard.accessibility-window-hosting"):
    assert app_perms.get(key) is True, f"missing TrollStore entitlement: {key}"
print("TrollStore entitlements OK")

# Cheat/HUD из pasta должен быть слинкован в главный бинарь:
# маркеры — строковые литералы (ready-notify и имя процесса игры).
main_binary = (app / a["CFBundleExecutable"]).read_bytes()
for marker in (b"dev.metaware.external.pid", b"SBSpringBoardDidLaunchNotification", b"spawnErr=%d stage=%d"):
    assert marker in main_binary, f"HUD marker missing in app binary: {marker!r}"
print("HUD markers present in app binary OK")
