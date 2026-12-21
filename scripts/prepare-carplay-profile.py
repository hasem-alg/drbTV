import json
import os
import pathlib
import re
import shutil
import subprocess

def run(args, input=None):
    result = subprocess.run(args, input=input, capture_output=True, check=True)
    return result.stdout

def cli(*args):
    return json.loads(run(["app-store-connect", *args, "--json"]))

bundle = os.environ["BUNDLE_ID"]
ids = cli("bundle-ids", "list", "--bundle-id-identifier", bundle, "--strict-match-identifier")
if not isinstance(ids, list) or len(ids) != 1:
    raise SystemExit("Could not identify the exact App ID")
bundle_id = ids[0]["id"]

identities = run(["security", "find-identity", "-v", "-p", "codesigning"]).decode()
fingerprints = {m.group(1).upper() for m in re.finditer(
    r'([0-9A-Fa-f]{40})\s+"(?:Apple Distribution|iPhone Distribution):', identities)}
if not fingerprints:
    raise SystemExit("No installed distribution signing identity")

pem = run(["security", "find-certificate", "-a", "-p"])
serials = set()
for certificate in re.findall(rb"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", pem, re.S):
    try:
        details = run(["openssl", "x509", "-noout", "-serial", "-fingerprint", "-sha1"], certificate).decode()
        fingerprint = re.search(r"Fingerprint=([0-9A-Fa-f:]+)", details, re.I)
        serial = re.search(r"serial=([0-9A-Fa-f]+)", details, re.I)
        if fingerprint and serial and fingerprint.group(1).replace(":", "").upper() in fingerprints:
            serials.add(serial.group(1).upper().lstrip("0"))
    except subprocess.CalledProcessError:
        continue

certificates = cli("certificates", "list")
matching = [c for c in certificates if
    c["attributes"].get("certificateType") in ("DISTRIBUTION", "IOS_DISTRIBUTION") and
    c["attributes"].get("serialNumber", "").upper().lstrip("0") in serials]
if not matching:
    raise SystemExit("Installed distribution identity was not found in Apple certificates")
matching.sort(key=lambda c: c["attributes"].get("expirationDate", ""), reverse=True)
certificate_id = matching[0]["id"]

out = pathlib.Path("build/carplay-profiles").resolve()
out.mkdir(parents=True, exist_ok=True)
existing = cli("profiles", "list", "--type", "IOS_APP_STORE", "--state", "ACTIVE",
               "--name", "drbTV CarPlay Video 39")
existing = [p for p in existing if p["attributes"].get("name") == "drbTV CarPlay Video 39"]
if existing:
    run(["app-store-connect", "profiles", "get", existing[0]["id"],
         "--save", "--profiles-dir", str(out)])
else:
    name = "drbTV CarPlay Video " + os.environ.get("PROJECT_BUILD_NUMBER", "build")
    run(["app-store-connect", "profiles", "create", bundle_id,
         "--certificate-ids", certificate_id, "--type", "IOS_APP_STORE",
         "--name", name, "--save", "--profiles-dir", str(out)])

import plistlib
profiles = list(out.glob("*.mobileprovision"))
if not profiles:
    raise SystemExit("Apple did not return a provisioning profile")
valid = False
for profile in profiles:
    data = plistlib.loads(run(["security", "cms", "-D", "-i", str(profile)]))
    ent = data.get("Entitlements", {})
    if (ent.get("com.apple.developer.carplay-video") is True and
            ent.get("application-identifier", "").endswith("." + bundle)):
        valid = True
        for install_dir in (
            pathlib.Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles",
            pathlib.Path.home() / "Library/MobileDevice/Provisioning Profiles",
        ):
            install_dir.mkdir(parents=True, exist_ok=True)
            shutil.copy2(profile, install_dir / (data["UUID"] + ".mobileprovision"))
if not valid:
    raise SystemExit("New profile lacks CarPlay Video. Verify the App ID capability in Apple Developer.")

for root in (pathlib.Path.home() / "Library/MobileDevice/Provisioning Profiles",
             pathlib.Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"):
    for profile in root.glob("*.mobileprovision"):
        try:
            data = plistlib.loads(run(["security", "cms", "-D", "-i", str(profile)]))
            app_id = data.get("Entitlements", {}).get("application-identifier", "")
            if app_id.endswith("." + bundle + ".broadcast"):
                shutil.copy2(profile, out / profile.name)
        except (subprocess.CalledProcessError, plistlib.InvalidFileException):
            continue
print("CarPlay Video provisioning profile verified.")
