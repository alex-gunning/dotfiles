"""Talk to the same wpa_supplicant control socket as wpa_cli."""
import json
import re
import socket
import sys
import tempfile
import time


def request(command):
    control.send(command.encode())
    reply = control.recv(65536).decode().rstrip("\n")
    if reply.startswith("FAIL") or reply == "UNKNOWN COMMAND":
        raise RuntimeError("Wi-Fi service rejected the request.")
    return reply


def status():
    return dict(line.split("=", 1) for line in request("STATUS").splitlines() if "=" in line)


def decode_ssid(name):
    # wpa_supplicant prints non-ASCII bytes as hex escapes.
    escapes = {"n": b"\n", "r": b"\r", "t": b"\t", "e": b"\x1b"}
    def unescape(match):
        char = match[1].decode()
        if len(char) == 3:
            return bytes.fromhex(char[1:])
        return escapes.get(char, char.encode())
    return re.sub(rb'\\(x[0-9a-fA-F]{2}|.)', unescape, name.encode())


def profiles():
    for line in request("LIST_NETWORKS").splitlines()[1:]:
        ident, name, _, flags = line.split("\t")
        yield ident, decode_ssid(name), flags


def scan():
    with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as events:
        events.bind(control.getsockname() + ".events")
        events.connect(control.getpeername())
        events.settimeout(3)
        events.send(b"ATTACH")
        if events.recv(64).strip() != b"OK":
            raise RuntimeError("Cannot monitor Wi-Fi scans.")
        control.send(b"SCAN")
        if control.recv(64).strip() not in (b"OK", b"FAIL-BUSY"):
            raise RuntimeError("Scan failed. Check whether Wi-Fi is enabled.")
        deadline = time.monotonic() + 12
        while time.monotonic() < deadline:
            events.settimeout(max(0.1, deadline - time.monotonic()))
            if b"CTRL-EVENT-SCAN-RESULTS" in events.recv(4096):
                break

    saved = [(ident, name, request(f"GET_NETWORK {ident} key_mgmt").split())
             for ident, name, _ in profiles()]
    current = status().get("bssid")
    results = {}
    for line in request("SCAN_RESULTS").splitlines()[1:]:
        addr, freq, level, flags, name = line.split("\t", 4)
        raw = decode_ssid(name)
        if not raw.strip(b"\0") or "[ESS]" not in flags:
            continue
        if "PSK" in flags:
            mode = "WPA2" if "WPA2" in flags else "WPA"
        elif "SAE" in flags:
            mode = "WPA3"
        elif "OWE" in flags:
            mode = "OWE"
        elif flags.replace("[WPS]", "") == "[ESS]":
            mode = "Open"
        else:
            mode = "Enterprise" if "EAP" in flags else "Other"
        key = (raw, mode)
        active = addr == current
        old = results.get(key)
        if old and not active and (old["active"] or old["level"] >= int(level)):
            continue
        compatible = {"WPA": "WPA-PSK", "WPA2": "WPA-PSK", "WPA3": "SAE",
                      "Open": "NONE", "OWE": "OWE", "Enterprise": "WPA-EAP"}
        profile = next((i for i, ssid, methods in saved
                        if raw == ssid and compatible.get(mode) in methods), "")
        results[key] = dict(name=raw.decode(errors="replace"), ssid=raw.hex(), mode=mode,
                            active=active, level=int(level), frequency=int(freq), profile=profile)
    return sorted(results.values(), key=lambda n: (not n["active"], -n["level"]))


def join(network):
    raw = bytes.fromhex(network["ssid"])
    mode = network["mode"]
    password = network.get("password", "")
    if not 1 <= len(raw) <= 32 or any(c in password for c in "\r\n\0"):
        raise RuntimeError("Invalid network details.")
    before = list(profiles())
    previous = status().get("id")
    ident = network.get("profile")
    new = not ident
    if not new and not any(i == ident and raw == name for i, name, _ in before):
        raise RuntimeError("Saved profile changed. Scan again.")
    if new:
        if mode in ("WPA", "WPA2", "WPA3"):
            if not (1 if mode == "WPA3" else 8) <= len(password.encode()) <= 63:
                raise RuntimeError("Check the Wi-Fi password length.")
        elif mode not in ("Open", "OWE"):
            raise RuntimeError("Set up this network with your system Wi-Fi tools first.")
        ident = request("ADD_NETWORK")
    selected = False
    success = False
    try:
        if new:
            def setting(key, value):
                request(f"SET_NETWORK {ident} {key} {value}")
            setting("ssid", raw.hex())
            if mode in ("WPA", "WPA2"):
                setting("key_mgmt", "WPA-PSK")
                setting("proto", "RSN" if mode == "WPA2" else "WPA")
                setting("psk", f'"{password}"')
            elif mode in ("WPA3", "OWE"):
                setting("key_mgmt", "SAE" if mode == "WPA3" else "OWE")
                setting("ieee80211w", "2")
                if mode == "WPA3":
                    setting("sae_password", f'"{password}"')
            else:
                setting("key_mgmt", "NONE")
        request(f"SELECT_NETWORK {ident}")
        selected = True
        for _ in range(60):
            time.sleep(0.4)
            state = status()
            if state.get("id") == ident and state.get("wpa_state") == "COMPLETED":
                success = True
                return "Connected"
        raise RuntimeError("Could not connect. Check the password and signal.")
    finally:
        if not success:
            if new:
                request(f"REMOVE_NETWORK {ident}")
            if selected and previous and previous != ident:
                request(f"SELECT_NETWORK {previous}")
        # SELECT_NETWORK disables other profiles. Restore the ones that were enabled.
        if selected:
            for i, _, flags in before:
                if i == ident and not success and "[DISABLED]" in flags:
                    request(f"DISABLE_NETWORK {i}")
                if i != ident and "[DISABLED]" not in flags:
                    request(f"ENABLE_NETWORK {i} no-connect")


if __name__ == "__main__":
    try:
        with tempfile.TemporaryDirectory() as directory, socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as control:
            control.bind(directory + "/client")
            control.settimeout(4)
            control.connect("/run/wpa_supplicant/" + sys.argv[1])
            if sys.argv[2] == "scan":
                result = {"networks": scan()}
            else:
                result = {"message": join(json.loads(sys.stdin.readline()))}
    except RuntimeError as error:
        result = {"error": str(error)}
    except TimeoutError:
        result = {"error": "Wi-Fi timed out. Try again."}
    except (OSError, ValueError, KeyError):
        result = {"error": "Cannot access Wi-Fi. Check wpa_supplicant and adapter permissions."}
    print(json.dumps(result))
