#!/usr/bin/env python3
# tools/ecs-ci.py - ephemeral CI runner on Aliyun ECS via raw RESTful OpenAPI.
#
# D-126. No Aliyun CLI dependency: signs requests with ACS3-HMAC-SHA256 using
# python3 stdlib only. Region is pinned to cn-shanghai (the account default
# profile points at cn-hongkong — always pass --region explicitly).
#
# Model (D-124/D-126): the instance is a per-round ephemeral broker host.
# Lifecycle: create (spot, same VPC/SG as the template instance) -> wait
# (Running + :22 reachable) -> exec (one-shot command over ssh) -> destroy.
#
# Credentials: env ALIBABA_CLOUD_ACCESS_KEY_ID / ALIBABA_CLOUD_ACCESS_KEY_SECRET
# first; fallback: ~/.aliyun/config.json (current_profile access_key_id /
# access_key_secret). No new secret storage.
#
# Usage:
#   ecs-ci.py template                 # show template instance + VPC/SG plan
#   ecs-ci.py dry-run [--type T]       # plan a create without calling RunInstances
#   ecs-ci.py create  [--type T] [--name N] [--userdata-file F]
#   ecs-ci.py wait    --id ID [--timeout 600]
#   ecs-ci.py exec    --id ID -- CMD...   # ssh one-shot; needs the template keypair
#   ecs-ci.py destroy --id ID [--force]
#   ecs-ci.py status  [--id ID]
#
# Exit codes: 0 ok, 1 any red, 2 usage/config problem.

import base64
import hashlib
import hmac
import json
import os
import socket
import subprocess
import sys
import time
import urllib.parse
import urllib.request
import uuid

REGION_DEFAULT = "cn-shanghai"
ENDPOINT = "ecs.aliyuncs.com"
API_VERSION = "2014-05-26"
TEMPLATE_INSTANCE = os.environ.get("ECS_CI_TEMPLATE", "i-uf6275hb2pbccm79dl0b")
SPOT_TYPE_DEFAULT = os.environ.get("ECS_CI_TYPE", "ecs.e-c1m2.large")  # 2vCPU/4GiB
IMAGE_DEFAULT = os.environ.get(
    "ECS_CI_IMAGE", "debian_12_15_x64_20G_alibase_20261123.vhd")  # Debian 12 = dash+glibc+gcc-12，同 gcc:12 底座方言
KEYPAIR_DEFAULT = os.environ.get("ECS_CI_KEYPAIR", "ct-ci-runner")  # D-127: 专用密钥对，不复用模板 pinguang
NAME_DEFAULT = "ct-ci-ephemeral"


def die(msg, code=1):
    print(f"ecs-ci: FAIL: {msg}", file=sys.stderr)
    sys.exit(code)


def load_credentials():
    kid = os.environ.get("ALIBABA_CLOUD_ACCESS_KEY_ID")
    ksec = os.environ.get("ALIBABA_CLOUD_ACCESS_KEY_SECRET")
    if kid and ksec:
        return kid, ksec
    cfg = os.path.expanduser("~/.aliyun/config.json")
    try:
        with open(cfg) as f:
            data = json.load(f)
        profiles = data.get("profiles", [])
        current = data.get("current_profile", "")
        for p in profiles:
            if p.get("name") == current or (not current and p):
                kid = p.get("access_key_id")
                ksec = p.get("access_key_secret")
                if kid and ksec:
                    return kid, ksec
    except FileNotFoundError:
        pass
    die("no credentials: set ALIBABA_CLOUD_ACCESS_KEY_ID/SECRET or ~/.aliyun/config.json", 2)


def pct(s):
    # RFC3986 unreserved + ~ per Aliyun ACS3 spec
    safe = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    return urllib.parse.quote(str(s), safe=safe)


def api_call(action, params=None, region=REGION_DEFAULT):
    kid, ksec = load_credentials()
    query = {"Action": action, "Version": API_VERSION, "Format": "JSON",
             "RegionId": region}
    if params:
        query.update(params)
    encoded = sorted((pct(k), pct(v)) for k, v in query.items())
    canonical = "&".join(f"{k}={v}" for k, v in encoded)
    hashed_body = hashlib.sha256(b"").hexdigest()
    headers = {
        "host": ENDPOINT,
        "x-acs-action": action,
        "x-acs-version": API_VERSION,
        "x-acs-date": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "x-acs-signature-nonce": str(uuid.uuid4()),
        "x-acs-content-sha256": hashed_body,
    }
    signed = sorted((k.lower(), v) for k, v in headers.items())
    signed_headers = ";".join(k for k, _ in signed)
    canonical_headers = "".join(f"{k}:{v}\n" for k, v in signed)
    cr = f"GET\n/\n{canonical}\n{canonical_headers}\n{signed_headers}\n{hashed_body}"
    sts = f"ACS3-HMAC-SHA256\n{hashlib.sha256(cr.encode()).hexdigest()}"
    sig = hmac.new(ksec.encode(), sts.encode(), hashlib.sha256).hexdigest()
    auth = (f"ACS3-HMAC-SHA256 Credential={kid},SignedHeaders={signed_headers},"
            f"Signature={sig}")
    hdr_list = {k: v for k, v in headers.items()}
    hdr_list["Authorization"] = auth
    url = f"https://{ENDPOINT}/?{canonical}"
    req = urllib.request.Request(url, headers=hdr_list, method="GET")
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read().decode())
    except urllib.error.HTTPError as e:
        body = e.read().decode(errors="replace")
        try:
            err = json.loads(body)
            die(f"{action}: {err.get('Code')} {err.get('Message')} (http {e.code})")
        except json.JSONDecodeError:
            die(f"{action}: http {e.code}: {body[:300]}")


def get_template():
    r = api_call("DescribeInstances", {"InstanceIds": json.dumps([TEMPLATE_INSTANCE])})
    insts = r.get("Instances", {}).get("Instance", [])
    if not insts:
        die(f"template instance {TEMPLATE_INSTANCE} not found in {REGION_DEFAULT}")
    t = insts[0]
    sg = r["Instances"]["Instance"][0].get("SecurityGroupIds", {}).get(
        "SecurityGroupId", [])
    return {
        "instance_id": t["InstanceId"],
        "vpc_id": t.get("VpcAttributes", {}).get("VpcId", ""),
        "vswitch_id": t.get("VpcAttributes", {}).get("VSwitchId", ""),
        "security_group_ids": sg,
        "key_pair": t.get("KeyPairName", ""),
        "zone": t.get("ZoneId", ""),
    }


def instance_ip(iid):
    r = api_call("DescribeInstances", {"InstanceIds": json.dumps([iid])})
    insts = r.get("Instances", {}).get("Instance", [])
    if not insts:
        return None, "missing"
    s = insts[0].get("Status", "?")
    ip = (insts[0].get("PublicIpAddress", {}).get("IpAddress") or [None])[0]
    if not ip:
        ip = (insts[0].get("VpcAttributes", {}).get("PrivateIpAddress", {})
              .get("IpAddress") or [None])[0]
    return ip, s


def tcp_open(ip, port=22, timeout=4):
    try:
        with socket.create_connection((ip, port), timeout=timeout):
            return True
    except OSError:
        return False


def cmd_template(args=None):
    t = get_template()
    print(json.dumps(t, indent=2, ensure_ascii=False))


def cmd_dry_run(args):
    t = get_template()
    plan = {
        "region": args.region, "image": IMAGE_DEFAULT,
        "type": args.type or SPOT_TYPE_DEFAULT,
        "vswitch_id": t["vswitch_id"], "security_group_ids": t["security_group_ids"],
        "zone_id": t["zone"], "spot": True,
        "internet_max_bandwidth_out": 5, "auto_release_time_hours": None,
        "key_pair": t["key_pair"] or "(password auth — set ECS_CI_KEYPAIR)",
        "note": "dry-run: no RunInstances call made",
    }
    print(json.dumps(plan, indent=2, ensure_ascii=False))


def cmd_create(args):
    t = get_template()
    params = {
        "InstanceName": args.name or NAME_DEFAULT,
        "ImageId": IMAGE_DEFAULT,
        "InstanceType": args.type or SPOT_TYPE_DEFAULT,
        "VSwitchId": t["vswitch_id"],
        "SecurityGroupId": t["security_group_ids"][0],
        "ZoneId": t["zone"],
        "InstanceChargeType": "PostPaid",
        "SpotStrategy": "SpotAsPriceGo",
        "SpotDuration": 1,
        "InternetMaxBandwidthOut": 0 if args.no_public_ip else 5,
        "InternetChargeType": "PayByTraffic",
        "Amount": 1,
        "UniqueSuffix": "false",
    }
    if t["key_pair"] or KEYPAIR_DEFAULT:
        params["KeyPairName"] = KEYPAIR_DEFAULT
    if args.auto_release:
        # YYYY-MM-DDTHH:MM:SSZ, now + N hours (AutoReleaseTime)
        params["AutoReleaseTime"] = time.strftime(
            "%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() + args.auto_release * 3600))
    if args.userdata_file:
        with open(args.userdata_file) as f:
            params["UserData"] = base64.b64encode(f.read().encode()).decode()
    r = api_call("RunInstances", params)
    ids = r.get("InstanceIdSets", {}).get("InstanceIdSet", [])
    if not ids:
        die(f"RunInstances returned no instance id: {json.dumps(r)[:300]}")
    print(ids[0])
    return ids[0]


def cmd_wait(args):
    iid = args.id
    deadline = time.time() + args.timeout
    while time.time() < deadline:
        ip, st = instance_ip(iid)
        if st == "Running" and ip and tcp_open(ip):
            print(f"{iid} ready  ip={ip}")
            return
        time.sleep(args.interval)
    die(f"timeout {args.timeout}s waiting for {iid} (last status={st} ip={ip})")


def cmd_exec(args):
    t = get_template()
    ip, st = instance_ip(args.id)
    if not ip:
        die(f"{args.id}: no public ip (status={st})")
    if not t["key_pair"]:
        die("template has no KeyPairName; SSH auth unknown", 2)
    if t["key_pair"] and os.path.exists(os.path.expanduser(
            f"~/.ssh/{t['key_pair']}.pem")):
        key = os.path.expanduser(f"~/.ssh/{t['key_pair']}.pem")
    else:
        key = os.path.expanduser(f"~/.ssh/{KEYPAIR_DEFAULT}.pem")
    cmd = ["ssh", "-o", "StrictHostKeyChecking=no", "-o",
           "ConnectTimeout=10", "-i", key, f"root@{ip}"] + args.cmd
    rc = subprocess.call(cmd)
    sys.exit(rc)


def cmd_destroy(args):
    #刚开机实例可能处于 Initializing，DeleteInstance 要等其进入稳定态
    for attempt in range(6):
        try:
            api_call("DeleteInstance", {"InstanceId": args.id,
                                        "Force": "true" if args.force else "false"})
            print(f"{args.id} deleted")
            return
        except SystemExit:
            if attempt == 5:
                raise
            time.sleep(20)
    print(f"{args.id} deleted")


def cmd_status(args):
    if args.id:
        ip, st = instance_ip(args.id)
        print(json.dumps({"id": args.id, "status": st, "ip": ip}))
        return
    r = api_call("DescribeInstances", {"InstanceTag.1Key": "ct-ci-ephemeral"})
    insts = r.get("Instances", {}).get("Instance", [])
    for i in insts:
        print(i["InstanceId"], i["Status"], i.get("InstanceName", ""))


def main():
    argv = sys.argv[1:]
    if not argv:
        die("usage: ecs-ci.py template|dry-run|create|wait|exec|destroy|status [--help]", 2)
    cmd, rest = argv[0], argv[1:]
    args = type("A", (), {})()
    args.region = REGION_DEFAULT
    args.type = None
    args.name = None
    args.userdata_file = None
    args.auto_release = 0
    args.id = None
    args.timeout = 600
    args.interval = 10
    args.force = False
    args.no_public_ip = False
    args.cmd = []
    it = iter(rest)
    for a in it:
        if a in ("-h", "--help"):
            print(__doc__)
            return
        if a == "--region":
            args.region = next(it)
        elif a == "--type":
            args.type = next(it)
        elif a == "--name":
            args.name = next(it)
        elif a == "--userdata-file":
            args.userdata_file = next(it)
        elif a == "--auto-release-hours":
            args.auto_release = float(next(it))
        elif a == "--id":
            args.id = next(it)
        elif a == "--timeout":
            args.timeout = int(next(it))
        elif a == "--interval":
            args.interval = int(next(it))
        elif a == "--force":
            args.force = True
        elif a == "--no-public-ip":
            args.no_public_ip = True
        elif cmd == "exec" and not args.cmd:
            args.cmd = [a] + list(it)
            break
        else:
            die(f"unknown argument {a}", 2)
    fn = {"template": cmd_template, "dry-run": cmd_dry_run, "create": cmd_create,
          "wait": cmd_wait, "exec": cmd_exec, "destroy": cmd_destroy,
          "status": cmd_status}.get(cmd)
    if not fn:
        die(f"unknown command {cmd}", 2)
    if cmd in ("wait", "exec", "destroy", "status") and not args.id and cmd != "status":
        die(f"{cmd} needs --id", 2)
    fn(args)


if __name__ == "__main__":
    main()
