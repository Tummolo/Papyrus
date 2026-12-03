#!/usr/bin/env python3
"""Smoke test del server MCP di Papyrus: lo avvia come farebbe Claude Code (stdio) e chiama ogni strumento leggero.
  python3 tools/integrations/prova_mcp.py           strumenti veloci (circa 1 minuto)
  python3 tools/integrations/prova_mcp.py --godot   anche una prova Godot vera (vetrina, circa 30 s in finestra)"""
import json, os, subprocess, sys

QUI = os.path.dirname(os.path.abspath(__file__))
p = subprocess.Popen([sys.executable, os.path.join(QUI, "papyrus_mcp.py")], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
n = 0


def chiama(metodo, params=None, notifica=False):
    global n
    m = {"jsonrpc": "2.0", "method": metodo, **({"params": params} if params is not None else {})}
    if not notifica:
        n += 1
        m["id"] = n
    p.stdin.write(json.dumps(m) + "\n")
    p.stdin.flush()
    return None if notifica else json.loads(p.stdout.readline())


ko = 0


def verifica(cond, cosa):
    global ko
    print(("ok  " if cond else "NO  ") + cosa)
    ko += not cond


r = chiama("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "prova", "version": "1"}})
verifica(r["result"]["serverInfo"]["name"] == "papyrus", "initialize")
chiama("notifications/initialized", notifica=True)
t = [x["name"] for x in chiama("tools/list")["result"]["tools"]]
verifica(len(t) >= 7, f"tools/list: {', '.join(t)}")


def usa(nome, args, atteso=None, errore=False):
    r = chiama("tools/call", {"name": nome, "arguments": args})["result"]
    testo = r["content"][0]["text"]
    ok = r["isError"] == errore and (atteso is None or atteso in testo)
    verifica(ok, f"{nome} {json.dumps(args, ensure_ascii=False)} -> {testo.splitlines()[0][:90] if testo else ''}")
    return testo


usa("stato_progetto", {}, "Coda dei lavori")
usa("godot_controlla", {"script": ["scripts/props.gd"]}, "OK")
usa("godot_controlla", {"script": ["../../etc/passwd"]}, errore=True)          # percorsi fuori lista: rifiutati
usa("fabbrica", {"comando": "valida", "id": ["idrovora", "barile"]}, "idrovora")
usa("fabbrica", {"comando": "genera", "id": ["x; rm -rf /"]}, errore=True)    # niente iniezioni
usa("cc0", {"azione": "elenco"}, "cc0_")
usa("servizi", {"servizio": "meshy", "azione": "prova"}, "401")
usa("servizi", {"servizio": "meshy", "azione": "testo"}, errore=True)          # i crediti non passano dal MCP
usa("servizi", {"servizio": "stato"}, "budget 0")
if "--godot" in sys.argv:
    usa("godot_prova", {"prove": ["vetrina"]}, "OK: 1")
p.stdin.close()
p.wait(5)
print("ESITO", "OK" if not ko else f"{ko} FALLITI")
sys.exit(ko)
