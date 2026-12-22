"""Availability probe for the fault-recovery and rolling-update experiments.

Usage: probe.py BASE_URL SECONDS
Logs in, then lists appointments every 0.2 s (auth -> appointment -> MySQL) and reports failures.
"""
import json
import sys
import time
import urllib.request

base, seconds = sys.argv[1], int(sys.argv[2])
body = json.dumps({"username": "user", "password": "user123"}).encode()
login = urllib.request.Request(base + "/api/auth/login", body, {"Content-Type": "application/json"})
token = json.load(urllib.request.urlopen(login, timeout=10))["token"]
request = urllib.request.Request(base + "/api/appointments", headers={"Authorization": "Bearer " + token})

print("probe started", flush=True)
start, results = time.time(), []
while time.time() - start < seconds:
    t = time.time() - start
    try:
        with urllib.request.urlopen(request, timeout=6) as r:
            r.read()
            results.append((t, None))
    except Exception as error:  # any failure counts as downtime
        results.append((t, str(error)[:80]))
    time.sleep(0.2)
bad = [r for r in results if r[1]]
print(f"requests={len(results)} ok={len(results) - len(bad)} failed={len(bad)}")
if bad:
    print(f"failures from t={bad[0][0]:.1f}s to t={bad[-1][0]:.1f}s; first error: {bad[0][1]}")
