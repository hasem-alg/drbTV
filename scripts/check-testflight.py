import base64
import json
import os
import pathlib
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

def b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()

def der_signature(data):
    pos = 2
    if data[1] & 128:
        pos = 2 + (data[1] & 127)
    values = []
    for _ in range(2):
        if data[pos] != 2:
            raise ValueError("Invalid ECDSA signature")
        size = data[pos + 1]
        pos += 2
        values.append(int.from_bytes(data[pos:pos + size], "big").to_bytes(32, "big"))
        pos += size
    return b"".join(values)

def token():
    key = os.environ["APP_STORE_CONNECT_PRIVATE_KEY"]
    if "BEGIN PRIVATE KEY" not in key:
        key = base64.b64decode(key).decode()
    header = {"alg": "ES256", "kid": os.environ["APP_STORE_CONNECT_KEY_IDENTIFIER"], "typ": "JWT"}
    now = int(time.time())
    payload = {"iss": os.environ["APP_STORE_CONNECT_ISSUER_ID"], "iat": now,
               "exp": now + 600, "aud": "appstoreconnect-v1"}
    message = (b64(json.dumps(header, separators=(",", ":")).encode()) + "." +
               b64(json.dumps(payload, separators=(",", ":")).encode()))
    with tempfile.NamedTemporaryFile(mode="w", suffix=".p8") as f:
        f.write(key.replace("\\n", "\n"))
        f.flush()
        signature = subprocess.run(["openssl", "dgst", "-sha256", "-sign", f.name],
                                   input=message.encode(), capture_output=True, check=True).stdout
    return message + "." + b64(der_signature(signature))

def request(path, data=None):
    url = path if path.startswith("https://api.appstoreconnect.apple.com/") else "https://api.appstoreconnect.apple.com" + path
    req = urllib.request.Request(url, data=json.dumps(data).encode() if data else None,
        headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"},
        method="POST" if data else "GET")
    with urllib.request.urlopen(req, timeout=30) as response:
        body = response.read()
        return json.loads(body) if body else {}

def collection(path):
    result = []
    while path:
        page = request(path)
        result.extend(page.get("data", []))
        path = page.get("links", {}).get("next")
    return result

report = []
try:
    app_id = os.environ["APP_STORE_APP_ID"]
    app = request("/v1/apps/" + app_id)["data"]
    if app["attributes"].get("bundleId") != "com.hasem.waslah":
        raise ValueError("App ID does not match drbTV")
    query = urllib.parse.urlencode({"filter[app]": app_id, "filter[version]": "40", "limit": "200"})
    builds = collection("/v1/builds?" + query)
    report.append("Matching builds: " + str(len(builds)))
    if builds:
        build = builds[0]
        state = build["attributes"].get("processingState")
        report.append("Build processing state: " + str(state))
        groups = collection("/v1/apps/" + app_id + "/betaGroups?limit=200")
        internal = [g for g in groups if g["attributes"].get("isInternalGroup") is True]
        report.append("Internal groups: " + str(len(internal)))
        previous_query = urllib.parse.urlencode({"filter[app]": app_id, "filter[version]": "34", "limit": "200"})
        previous = collection("/v1/builds?" + previous_query)
        prior_groups = set()
        if previous:
            prior_groups = {g["id"] for g in collection("/v1/builds/" + previous[0]["id"] + "/betaGroups?limit=200")}
        targets = [g for g in internal if g["id"] in prior_groups]
        if not targets and len(internal) == 1:
            targets = internal
        if state == "VALID" and targets:
            linked = {g["id"] for g in collection("/v1/builds/" + build["id"] + "/betaGroups?limit=200")}
            for group in targets:
                if group["id"] not in linked:
                    request("/v1/betaGroups/" + group["id"] + "/relationships/builds",
                            {"data": [{"type": "builds", "id": build["id"]}]})
                    report.append("Added build to existing internal group.")
                else:
                    report.append("Build already linked to existing internal group.")
        elif not targets:
            report.append("No unambiguous existing internal group found.")
except Exception as error:
    report.append("Check failed: " + type(error).__name__ + ((" HTTP " + str(error.code)) if isinstance(error, urllib.error.HTTPError) else ""))
path = pathlib.Path("build/diagnostics/testflight.txt")
path.parent.mkdir(parents=True, exist_ok=True)
path.write_text("\n".join(report) + "\n")
print("\n".join(report))
