#!/usr/bin/env python3
"""VMPal MCP 的极简 stdio 客户端。

用法:
    python3 tools/vmpal_mcp.py vmpal_list_vms '{}'
    python3 tools/vmpal_mcp.py vmpal_exec '{"vm":"<id>","command":"/bin/sh","args":["-c","..."]}'
    VMPAL_IMG=/tmp/shot.png python3 tools/vmpal_mcp.py vmpal_screenshot '{"vm":"<id>"}'

VMPal 只提供本地 stdio MCP（--mcp-library），Amp 的 remote MCP 挂不上，所以用它直接调。
"""
import base64, json, os, subprocess, sys, threading, time
from pathlib import Path

BIN = "/Applications/VMPal.app/Contents/Helpers/VMPalMachine.app/Contents/MacOS/VMPalMachine"

def call(name, args=None, timeout=120, poll=True):
    p = subprocess.Popen([BIN, "--mcp-library"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, text=True, bufsize=1)
    msgs = {}
    def reader():
        for line in p.stdout:
            try:
                m = json.loads(line)
                msgs[m.get("id")] = m
            except Exception:
                pass
    threading.Thread(target=reader, daemon=True).start()
    counter = [1]
    def rpc(method, params, timeout=120):
        counter[0] += 1
        mid = counter[0]
        p.stdin.write(json.dumps({"jsonrpc":"2.0","id":mid,"method":method,"params":params}) + "\n")
        p.stdin.flush()
        deadline = time.time() + timeout
        while time.time() < deadline:
            if mid in msgs:
                return msgs.pop(mid)
            time.sleep(0.1)
        return None
    rpc("initialize", {"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"amp","version":"0"}})
    p.stdin.write(json.dumps({"jsonrpc":"2.0","method":"notifications/initialized","params":{}}) + "\n"); p.stdin.flush()
    def text_of(m):
        if m is None:
            return "TIMEOUT"
        if "error" in m:
            return "ERROR: " + json.dumps(m["error"], ensure_ascii=False)
        out = []
        for c in m.get("result", {}).get("content", []):
            if c.get("type") == "text":
                out.append(c.get("text",""))
            elif c.get("type") == "image":
                path = os.environ.get("VMPAL_IMG", ".amp/in/artifacts/vm-shot.png")
                Path(path).parent.mkdir(parents=True, exist_ok=True)
                Path(path).write_bytes(base64.b64decode(c.get("data","")))
                out.append("IMAGE " + path)
            else:
                out.append(json.dumps(c, ensure_ascii=False)[:2000])
        return "\n".join(out)
    r = rpc("tools/call", {"name": name, "arguments": args or {}})
    txt = text_of(r)
    if poll:
        # exec/exec_admin 返回 jobId 时继续在同一个连接里等结果
        try:
            d = json.loads(txt)
        except Exception:
            d = {}
        job = d.get("jobId") if isinstance(d, dict) else None
        if job and d.get("state") == "running":
            while True:
                r = rpc("tools/call", {"name": "vmpal_exec_result", "arguments": {"vm": args.get("vm"), "jobId": job, "waitSeconds": 30}}, timeout=60)
                t = text_of(r)
                try:
                    dd = json.loads(t)
                except Exception:
                    dd = {}
                if dd.get("state") != "running":
                    txt = t
                    break
                txt = t
    p.terminate()
    return txt

if __name__ == "__main__":
    name = sys.argv[1]
    args = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
    print(call(name, args, int(sys.argv[3]) if len(sys.argv) > 3 else 120))
