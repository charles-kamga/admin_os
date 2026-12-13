#!/usr/bin/env python3
"""
Harnais CLI natif ultra-léger pour Ollama (darwinx:latest, geek:latest & scribe:latest)
Utilise directement l'API native /api/chat d'Ollama (num_ctx=8192, think=True actif par défaut)
avec garde-fou sur la fermeture </think>, mémoire de session multi-tours, édition readline
et 3 outils intégrés : execute_command (lecture seule), web_fetch, web_search.
"""
import argparse
import json
import os
import readline  # Active les flèches haut/bas et l'historique dans input()
import subprocess
import sys
import urllib.request

OLLAMA_URL = os.environ.get("OLLAMA_CHAT_URL", "http://127.0.0.1:11434/api/chat")

MODEL_SAMPLING = {
    "darwinx": (0.4, 1.10),
    "scribe": (0.2, 1.08),
    "geek": (0.5, 1.12),
}

TOOLS = [
    {
        "type": "function",
        "function": {
            "name": "execute_command",
            "description": "Exécute une commande shell de diagnostic/lecture sur le système Arch Linux local (/home/charles) et retourne la sortie.",
            "parameters": {
                "type": "object",
                "properties": {
                    "command": {
                        "type": "string",
                        "description": "La commande shell en lecture seule à exécuter (ex: 'ls -la /home/charles/Projects/Lab/captures', 'find /home/charles -iname \"*cv*\"', 'ss -tuln')"
                    }
                },
                "required": ["command"]
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "web_fetch",
            "description": "Récupère le contenu texte, JSON ou flux RSS d'une URL sur Internet via une requête HTTP GET.",
            "parameters": {
                "type": "object",
                "properties": {
                    "url": {
                        "type": "string",
                        "description": "L'URL complète (http/https) à interroger"
                    }
                },
                "required": ["url"]
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "web_search",
            "description": "Effectue une recherche sur Internet (DuckDuckGo) et retourne les premiers résultats (titres, extraits et URLs).",
            "parameters": {
                "type": "object",
                "properties": {
                    "query": {
                        "type": "string",
                        "description": "Les mots-clés de la recherche Internet"
                    }
                },
                "required": ["query"]
            }
        }
    }
]

DEFAULT_BIN_DIR = "/home/charles/Projects/Personal/Admin_OS/test-configs/aichat/functions/bin"
if not os.path.isdir(DEFAULT_BIN_DIR):
    DEFAULT_BIN_DIR = os.path.expanduser("~/.config/aichat/functions/bin")
BIN_DIR = os.environ.get("AICHAT_FUNCTIONS_BIN", DEFAULT_BIN_DIR)

def run_tool(name: str, args: dict) -> str:
    tool_bin = os.path.join(BIN_DIR, name)
    if os.path.isfile(tool_bin) and os.access(tool_bin, os.X_OK):
        try:
            env = os.environ.copy()
            env.pop("LLM_OUTPUT", None)
            res = subprocess.run(
                [tool_bin, json.dumps(args, ensure_ascii=False)],
                capture_output=True,
                text=True,
                env=env,
                timeout=25
            )
            return (res.stdout + res.stderr).strip() or "(sortie vide)"
        except Exception as e:
            return f"Erreur outil {name}: {e}"
    return f"Outil introuvable ({tool_bin})"

def call_ollama(model: str, messages: list, think: bool = True) -> dict:
    short = model.split(":")[0]
    temp, rep_pen = MODEL_SAMPLING.get(short, (0.4, 1.10))
    payload = {
        "model": model,
        "messages": messages,
        "tools": TOOLS,
        "stream": False,
        "think": think,
        "options": {
            "temperature": temp if think else 0.1,
            "top_p": 0.95,
            "top_k": 20,
            "repeat_penalty": rep_pen,
            "num_ctx": 8192
        }
    }
    req = urllib.request.Request(
        OLLAMA_URL,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(req, timeout=180) as resp:
        return json.loads(resp.read().decode("utf-8"))

def process_turn(model: str, messages: list, think: bool = True, quiet: bool = False):
    for _ in range(5):
        res = call_ollama(model, messages, think=think)
        msg = res.get("message", {})
        thinking = msg.get("thinking", "").strip()
        tool_calls = msg.get("tool_calls", [])
        content = msg.get("content", "").strip()

        # Filet de sécurité pour les modèles abliterated qui omettent parfois </think>
        if not tool_calls and not content and thinking:
            content = thinking
            msg["content"] = content
            thinking = ""

        if thinking and not quiet:
            sys.stderr.write(f"\033[2m💭 {thinking}\033[0m\n")

        if tool_calls:
            messages.append(msg)
            for tc in tool_calls:
                fn = tc.get("function", {})
                fname = fn.get("name", "")
                fargs = fn.get("arguments", {})
                if not quiet:
                    sys.stderr.write(f"\033[33mCall {fname} {json.dumps(fargs, ensure_ascii=False)}\033[0m\n")
                out = run_tool(fname, fargs)
                messages.append({"role": "tool", "content": out})
        else:
            print(content)
            messages.append(msg)
            return

def main():
    parser = argparse.ArgumentParser(description="Harnais CLI natif Ollama (darwinx / geek / scribe)")
    parser.add_argument("-m", "--model", default="darwinx:latest", help="Modèle Ollama (défaut: darwinx:latest)")
    parser.add_argument("--no-think", action="store_true", help="Désactiver le raisonnement <think> pour une réponse éclair")
    parser.add_argument("--think", action="store_true", help="Activer le mode raisonnement <think> (actif par défaut)")
    parser.add_argument("-q", "--quiet", action="store_true", help="Masquer la réflexion et les logs d'appels d'outils")
    parser.add_argument("-S", "--no-stream", action="store_true", help="Compatibilité flag -S")
    parser.add_argument("prompt", nargs="*", help="Requête directe (omis = mode interactif REPL)")
    args = parser.parse_args()

    model = args.model.replace("ollama:", "")
    think_enabled = not args.no_think

    piped_in = ""
    if not sys.stdin.isatty():
        piped_in = sys.stdin.read().strip()

    user_prompt = " ".join(args.prompt).strip()
    if piped_in:
        user_prompt = f"{user_prompt}\n\n---\n{piped_in}" if user_prompt else piped_in

    messages = []
    if user_prompt:
        messages.append({"role": "user", "content": user_prompt})
        process_turn(model, messages, think=think_enabled, quiet=args.quiet)
        return

    agent_short = model.split(":")[0]
    print(f"\033[1;32mWelcome to {agent_short}-chat (Ollama native /api/chat — think={'on' if think_enabled else 'off'}, session memory active)\033[0m")
    print("Commandes : '.think' (basculer réflexion on/off), '.clear' (vider la mémoire), '.exit' ou Ctrl+D (quitter)")
    while True:
        try:
            line = input(f"\033[1;34m{agent_short}>\033[0m ").strip()
        except EOFError:
            print()
            break
        except KeyboardInterrupt:
            print("\n(Interrompu)")
            continue
        if not line:
            continue
        if line.lower() in ("exit", "quit", ".exit", ":q"):
            break
        if line.lower() in (".clear", "clear"):
            messages.clear()
            print("(Mémoire de session réinitialisée)")
            continue
        if line.lower() == ".think":
            think_enabled = not think_enabled
            print(f"(Mode réflexion <think> : {'ACTIVÉ' if think_enabled else 'DÉSACTIVÉ'})")
            continue
        messages.append({"role": "user", "content": line})
        try:
            process_turn(model, messages, think=think_enabled, quiet=args.quiet)
        except KeyboardInterrupt:
            print("\n(Génération interrompue)")
            messages.pop()

if __name__ == "__main__":
    main()
