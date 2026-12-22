#!/usr/bin/env python3
"""Publish a signed APK so every phone's update button (and the 3-minute
pop-up) finds it. Signs in as the release robot, uploads the APK to the
database in ~700 KB pieces, points config/app at it and frees the previous
APK's space.

Usage:
  python3 tools/publish_release.py APK VERSION_CODE VERSION_NAME [NOTES]
The robot's sign-in details are read from the file in $ROBOT_PROPERTIES
(default /mnt/project-files/yasin-app/signing/release-robot.properties).
Nothing secret is stored in the repository.
"""
import base64
import json
import os
import secrets
import string
import sys
import urllib.request

CHUNK = 700 * 1024
PER_COMMIT = 8  # keeps each request well under 10 MB


def load_props(path):
    out = {}
    for line in open(path, encoding="utf-8"):
        if "=" in line:
            k, v = line.strip().split("=", 1)
            out[k] = v
    return out


def call(url, body=None, token=None, method=None):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(url, data=data, method=method or ("POST" if data else "GET"))
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", "Bearer " + token)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        if e.code == 404 and method == "GET":
            return None
        raise SystemExit(f"HTTP {e.code} for {url.split('?')[0]}: {e.read()[:300]!r}")


def main():
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    apk, code, name = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    notes = sys.argv[4] if len(sys.argv) > 4 else ""
    p = load_props(os.environ.get(
        "ROBOT_PROPERTIES", "/mnt/project-files/yasin-app/signing/release-robot.properties"))
    project = p["project"]
    root = f"projects/{project}/databases/(default)/documents"
    base = f"https://firestore.googleapis.com/v1/{root}"

    auth = call("https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + p["apiKey"],
                {"email": p["email"], "password": p["password"], "returnSecureToken": True})
    token, uid = auth["idToken"], auth["localId"]

    def commit(writes):
        call(f"{base}:commit", {"writes": writes}, token)

    current = call(f"{base}/config/app", token=token, method="GET") or {}
    cur = current.get("fields", {})
    cur_code = int(cur.get("versionCode", {}).get("integerValue", 0))
    if cur_code >= code:
        print(f"Already published: version {cur_code} >= {code}. Nothing to do.")
        return
    old_url = cur.get("apkUrl", {}).get("stringValue", "")

    data = open(apk, "rb").read()
    size = len(data)
    total = max(1, -(-size // CHUNK))
    # RESUME_FID=<id> RESUME_FROM=<n>: continue an upload that was cut off.
    fid = os.environ.get("RESUME_FID") or "".join(
        secrets.choice(string.ascii_letters + string.digits) for _ in range(20))
    fdoc = f"{root}/files/{fid}"
    first = int(os.environ.get("RESUME_FROM", "0"))
    if not os.environ.get("RESUME_FID"):
        commit([{
            "update": {"name": fdoc, "fields": {
                "name": {"stringValue": f"yasin-college-{code}.apk"},
                "size": {"integerValue": str(size)},
                "chunks": {"integerValue": str(total)},
                "uploadedBy": {"stringValue": uid},
            }},
            "updateTransforms": [{"fieldPath": "createdAt", "setToServerValue": "REQUEST_TIME"}],
        }])
    print(f"  file id {fid}", flush=True)
    for start in range(first, total, PER_COMMIT):
        writes = []
        for i in range(start, min(total, start + PER_COMMIT)):
            piece = data[i * CHUNK:(i + 1) * CHUNK]
            writes.append({"update": {"name": f"{fdoc}/chunks/{i}", "fields": {
                "i": {"integerValue": str(i)},
                "data": {"bytesValue": base64.b64encode(piece).decode()},
            }}})
        commit(writes)
        print(f"  uploaded {min(total, start + PER_COMMIT)}/{total} pieces", flush=True)

    commit([
        {"transform": {"document": f"{root}/stats/storage", "fieldTransforms": [
            {"fieldPath": "fileBytes", "increment": {"integerValue": str(size)}}]}},
        {"update": {"name": f"{root}/config/app", "fields": {
            "versionCode": {"integerValue": str(code)},
            "versionName": {"stringValue": name},
            "apkUrl": {"stringValue": f"fsfile://{fid}"},
            "notesBn": {"stringValue": notes},
            "notesEn": {"stringValue": ""},
        }}, "updateTransforms": [{"fieldPath": "publishedAt", "setToServerValue": "REQUEST_TIME"}]},
    ])
    print(f"Published {name} ({code}), {size / 1048576:.1f} MB")

    # Free the previous APK.
    if old_url.startswith("fsfile://"):
        oid = old_url[len("fsfile://"):]
        meta = call(f"{base}/files/{oid}", token=token, method="GET")
        if meta:
            f = meta["fields"]
            n = int(f.get("chunks", {}).get("integerValue", 0))
            osize = int(f.get("size", {}).get("integerValue", 0))
            for start in range(0, n, 400):
                commit([{"delete": f"{root}/files/{oid}/chunks/{i}"}
                        for i in range(start, min(n, start + 400))])
            commit([{"delete": f"{root}/files/{oid}"},
                    {"transform": {"document": f"{root}/stats/storage", "fieldTransforms": [
                        {"fieldPath": "fileBytes", "increment": {"integerValue": str(-osize)}}]}}])
            print(f"Removed previous APK ({osize / 1048576:.1f} MB)")


if __name__ == "__main__":
    main()
