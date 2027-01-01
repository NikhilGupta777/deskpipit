"""Validate a private Linux host and prepare MyDesk. Default is check only."""
from ipaddress import IPv4Address, IPv4Network
from pathlib import Path
import argparse
import json
import os
import subprocess
import time

ROOT = Path(__file__).resolve().parent


def private_ip(value):
    ip = IPv4Address(value)
    if not any(ip in IPv4Network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")):
        raise ValueError("Choose a dedicated RFC 1918 address on the connector host")
    return str(ip)


def check(address):
    os.environ["MYDESK_BIND_IP"] = private_ip(address)
    cmd = ["docker", "compose", "-f", str(ROOT / "compose.yml")]
    data = json.loads(subprocess.check_output(cmd + ["config", "--format", "json"]))
    services = data["services"]
    if set(services) != {"hbbs", "hbbr"}:
        raise ValueError("Unexpected services")
    for name, service in services.items():
        expected = {(21117, "tcp")} if name == "hbbr" else {
            (21115, "tcp"), (21116, "tcp"), (21116, "udp")}
        ports = service["ports"]
        if len(ports) != len(expected) or any(
            p.get("host_ip") != address or p["published"] != str(p["target"])
            or (p["target"], p["protocol"]) not in expected for p in ports
        ):
            raise ValueError("Unexpected port mapping")
        if "@sha256:" not in service["image"] or service.get("network_mode") == "host":
            raise ValueError("Check the pinned image and network settings")
    return cmd


def start(cmd, address):
    interfaces = json.loads(subprocess.check_output(["ip", "-j", "-4", "addr"]))
    if not any(i["local"] == address for dev in interfaces for i in dev["addr_info"]):
        raise ValueError("Address is not assigned to this host")
    data = ROOT / "data"
    os.umask(0o077)
    if data.is_symlink():
        raise ValueError("Refusing a linked data directory")
    data.mkdir(exist_ok=True, mode=0o700)
    if data.stat().st_mode & 0o077:
        raise ValueError("Restrict data directory permissions to its owner first")
    secret, public = data / "id_ed25519", data / "id_ed25519.pub"
    if secret.is_symlink() or public.is_symlink() or secret.exists() != public.exists():
        raise ValueError("Check existing key files before starting")
    if any(data.iterdir()) and not secret.exists():
        raise ValueError("Existing data has no keys. Restore the original key pair first.")
    subprocess.run(cmd + ["up", "-d", "hbbs"], check=True)
    for _ in range(60):
        if all(p.is_file() and p.stat().st_size > 0 for p in (secret, public)):
            break
        time.sleep(1)
    else:
        raise RuntimeError("Server keys not ready. Check hbbs locally before starting hbbr.")
    subprocess.run(cmd + ["up", "-d", "hbbr"], check=True)
    subprocess.run(cmd + ["ps"], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("address", type=private_ip)
    parser.add_argument("--start", action="store_true")
    args = parser.parse_args()
    command = check(args.address)
    print("Compose bindings validated. Runtime connectivity still needs testing.")
    if args.start:
        start(command, args.address)
