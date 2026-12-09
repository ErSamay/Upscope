#!/usr/bin/env python3
"""Shared guardrail hook for AI coding tools in this repo.

Usage:
    python3 guard.py <tool>

<tool> is one of: claude, codex, cursor, gemini, antigravity.

The script reads the tool's hook event JSON from stdin, decides allow, ask or
deny, and prints the decision in that tool's own format.

It fails closed: if anything goes wrong, the action is denied.

Rules enforced (see AGENTS.md, Guardrails):
  1. Shell commands and file changes need user approval (ask).
  2. No git commit, push, merge, rebase or pull request.
  3. No destructive database operations (DELETE, DROP, TRUNCATE, resets).
  4. No access outside the project folder.
  5. No file deletion.
"""

import json
import os
import re
import shlex
import sys

ROOT = os.path.realpath(
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
)

ALLOW, ASK, DENY = "allow", "ask", "deny"
RANK = {ALLOW: 0, ASK: 1, DENY: 2}

TOOLS = ("claude", "codex", "cursor", "gemini", "antigravity")

# Paths outside the project that are always safe to reference.
SAFE_OUTSIDE = {"/dev/null", "/dev/stdout", "/dev/stderr", "/dev/stdin", "/dev/tty"}

# Guardrail files. Changing them needs explicit user approval.
PROTECTED = (
    "AGENTS.md",
    "CLAUDE.md",
    ".claude/settings.json",
    ".cursor/hooks.json",
    ".codex/",
    ".gemini/settings.json",
    ".agents/hooks.json",
    "scripts/agent-hooks/",
)

# Words that run another command. The real command comes after them.
WRAPPERS = {"sudo", "env", "command", "nohup", "time", "nice", "exec", "builtin", "xargs", "doas"}
SHELLS = {"sh", "bash", "zsh", "dash", "ksh", "fish"}

DELETE_COMMANDS = {"rm", "rmdir", "unlink", "shred", "srm", "trash", "trash-put"}

# Git subcommands that are always blocked.
GIT_BLOCKED = {
    "commit": "Committing is done by the user.",
    "push": "Pushing is done by the user.",
    "merge": "Merging creates commits. The user does this.",
    "rebase": "Rebasing rewrites commits. The user does this.",
    "cherry-pick": "Cherry-pick creates commits. The user does this.",
    "revert": "Revert creates commits. The user does this.",
    "am": "git am creates commits. The user does this.",
    "pull": "Pull can create merge commits. The user does this.",
    "tag": "Tags are managed by the user.",
    "rm": "File deletion is not allowed.",
    "clean": "git clean deletes files.",
    "filter-branch": "Rewrites history.",
    "filter-repo": "Rewrites history.",
    "update-ref": "Changes refs directly.",
    "reflog": "Can drop history.",
    "gc": "Can drop history.",
    "prune": "Can drop history.",
}

GIT_GLOBAL_OPTS_WITH_ARG = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path"}

# Patterns checked against the raw text of shell commands and MCP inputs.
DB_PATTERNS = [
    r"\bdelete\s+from\b",
    r"\bdrop\s+(table|database|schema|index|view|column|collection|user|role|function|trigger|type|sequence|materialized|extension|owned)\b",
    r"\btruncate\s+(table\s+)?[\w\"`.]",
    r"\balter\s+table\b[^;]*\bdrop\b",
    r"\bflushall\b",
    r"\bflushdb\b",
    r"\.(deleteone|deletemany|dropdatabase|dropcollection|findoneanddelete|findanddelete)\s*\(",
    r"\bdb\.\w+\.drop\s*\(",
    r"\bdropdb\b",
    r"\bprisma\s+migrate\s+reset\b",
    r"--force-reset\b",
    r"--accept-data-loss\b",
    r"\b(rails|rake)\s+db:(drop|reset|purge|schema:load|truncate_all)\b",
    r"\bmanage\.py\s+(flush|sqlflush|reset_db)\b",
    r"\bsequelize(-cli)?\s+db:drop\b",
    r"\btypeorm\s+schema:drop\b",
    r"\bsupabase\s+db\s+reset\b",
    r"\bredis-cli\b.*\b(del|unlink)\b",
]
DB_RE = re.compile("|".join(DB_PATTERNS), re.IGNORECASE)

# File deletion from inside a script (python, node, ruby and so on).
CODE_DELETE_RE = re.compile(
    r"\b(os\.remove|os\.unlink|os\.rmdir|os\.removedirs|shutil\.rmtree|"
    r"unlinkSync|rmSync|rmdirSync|fs\.rm|fs\.unlink|fs\.rmdir|"
    r"File\.delete|FileUtils\.rm|Path\([^)]*\)\.unlink|\.unlink\(\))",
)

# MCP tools that commit, push or open pull requests (for example GitHub MCP).
MCP_GIT_WRITE_RE = re.compile(
    r"(create_pull_request|merge_pull_request|update_pull_request|push_files|"
    r"create_or_update_file|delete_file|create_commit|create_branch_protection)",
    re.IGNORECASE,
)


class Verdict:
    def __init__(self):
        self.decision = ALLOW
        self.reasons = []

    def add(self, decision, reason):
        if RANK[decision] > RANK[self.decision]:
            self.decision = decision
        if decision != ALLOW and reason not in self.reasons:
            self.reasons.append(reason)

    def reason(self):
        return " ".join(self.reasons) or "Approved by guard."


# ---------------------------------------------------------------- paths


def resolve(path, cwd):
    p = os.path.expanduser(path)
    if not os.path.isabs(p):
        p = os.path.join(cwd or ROOT, p)
    return os.path.realpath(p)


def is_inside(real_path):
    return real_path == ROOT or real_path.startswith(ROOT + os.sep)


def is_protected(real_path):
    if not is_inside(real_path):
        return False
    rel = os.path.relpath(real_path, ROOT)
    for item in PROTECTED:
        if item.endswith("/"):
            if rel == item.rstrip("/") or rel.startswith(item):
                return True
        elif rel == item:
            return True
    return False


def looks_like_path(token):
    """Return True if a shell token is likely a real filesystem path."""
    if not token or "://" in token:
        return False
    if token.startswith("~") or token == ".." or token.startswith("../") or "/../" in token:
        return True
    if token.startswith("/"):
        # Skip things like "/api/" in a grep pattern: only treat it as a path
        # if its first component really exists on this machine.
        first = "/" + token.lstrip("/").split("/", 1)[0]
        return os.path.exists(first)
    return False


def check_outside(verdict, path, cwd, what):
    if not path:
        return
    real = resolve(path, cwd)
    if real in SAFE_OUTSIDE or is_inside(real):
        return
    verdict.add(DENY, f"Access outside the project folder is not allowed ({what}: {path}).")


# ---------------------------------------------------------------- shell


def split_segments(command):
    """Split a shell command into simple commands. Returns None if it cannot parse."""
    # Backticks start a command substitution. Treat them as separators so the
    # command inside is checked as its own command.
    command = command.replace("`", " ; ")
    try:
        lexer = shlex.shlex(command, posix=True, punctuation_chars=";&|()<>")
        lexer.whitespace_split = True
        lexer.commenters = ""
        tokens = list(lexer)
    except ValueError:
        return None
    segments, current = [], []
    for tok in tokens:
        if tok and all(c in ";&|()<>" for c in tok):
            if current:
                segments.append(current)
            current = []
            continue
        if tok.startswith("$("):
            tok = tok[2:]
        if tok == "$":
            continue
        if tok:
            current.append(tok)
    if current:
        segments.append(current)
    return segments


def strip_wrappers(words):
    i = 0
    while i < len(words):
        w = words[i]
        base = os.path.basename(w)
        if re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", w):
            i += 1
        elif base in WRAPPERS:
            i += 1
            # Skip wrapper options such as "sudo -u root" or "xargs -0".
            while i < len(words) and words[i].startswith("-"):
                i += 1
        else:
            break
    return words[i:]


def check_git(verdict, args):
    i = 0
    while i < len(args):
        a = args[i]
        if a in GIT_GLOBAL_OPTS_WITH_ARG:
            i += 2
            continue
        if a.startswith("-"):
            i += 1
            continue
        break
    if i >= len(args):
        return
    sub, rest = args[i], args[i + 1:]
    if sub in GIT_BLOCKED:
        verdict.add(DENY, f"git {sub} is blocked. {GIT_BLOCKED[sub]}")
    elif sub == "reset" and any(r in ("--hard", "--merge", "--keep") for r in rest):
        verdict.add(DENY, "git reset --hard discards work and is blocked.")
    elif sub == "stash" and rest and rest[0] in ("drop", "clear"):
        verdict.add(DENY, "Dropping stashes deletes work and is blocked.")
    elif sub == "branch" and any(r in ("-d", "-D", "--delete") for r in rest):
        verdict.add(DENY, "Deleting branches is blocked.")
    elif sub == "checkout" and ("--" in rest or "." in rest or "-f" in rest or "--force" in rest):
        verdict.add(DENY, "git checkout that discards changes is blocked.")
    elif sub == "restore" and "--staged" not in rest:
        verdict.add(DENY, "git restore discards changes and is blocked.")
    elif sub == "switch" and any(r in ("-f", "--force", "--discard-changes") for r in rest):
        verdict.add(DENY, "Forced switch discards changes and is blocked.")
    elif sub == "add":
        verdict.add(ASK, "git add: review the staged changes before approving.")


def check_gh(verdict, args):
    if not args:
        return
    group, rest = args[0], args[1:]
    action = rest[0] if rest else ""
    if group == "pr" and action not in ("view", "list", "diff", "status", "checks", ""):
        verdict.add(DENY, f"gh pr {action} is blocked. Pull requests are handled by the user.")
    elif group == "repo" and action in ("delete", "create", "archive", "rename", "edit", "fork"):
        verdict.add(DENY, f"gh repo {action} is blocked.")
    elif group in ("release", "secret", "variable") and action not in ("view", "list", ""):
        verdict.add(DENY, f"gh {group} {action} is blocked.")
    elif group == "api":
        joined = " ".join(rest)
        if re.search(r"(-X|--method)\s*(POST|PUT|PATCH|DELETE)", joined, re.IGNORECASE) or re.search(
            r"(^|\s)(-f|-F|--field|--raw-field|--input)(\s|=)", joined
        ):
            verdict.add(DENY, "gh api write calls are blocked.")


def check_words(verdict, words, cwd, depth):
    words = strip_wrappers(words)
    if not words:
        return
    cmd = os.path.basename(words[0])
    args = words[1:]

    # Nested shells: bash -c "...", eval "..."
    if cmd in SHELLS and "-c" in args:
        idx = args.index("-c")
        if idx + 1 < len(args):
            check_shell(verdict, args[idx + 1], cwd, depth + 1)
    if cmd == "eval":
        check_shell(verdict, " ".join(args), cwd, depth + 1)

    if cmd in DELETE_COMMANDS:
        verdict.add(DENY, f"File deletion ({cmd}) is not allowed.")
    if cmd == "find" and ("-delete" in args or any(
        a in ("-exec", "-execdir", "-ok", "-okdir") and i + 1 < len(args)
        and os.path.basename(args[i + 1]) in DELETE_COMMANDS
        for i, a in enumerate(args)
    )):
        verdict.add(DENY, "find with delete is not allowed.")
    if cmd == "mv" and args and args[-1] in SAFE_OUTSIDE:
        verdict.add(DENY, "Moving files to /dev/null deletes them.")
    if cmd == "git":
        check_git(verdict, args)
    if cmd in ("gh", "hub"):
        check_gh(verdict, args)
    if cmd == "cd" and not args:
        verdict.add(DENY, "cd with no folder goes to the home folder, outside the project.")

    # Paths outside the project. The command word itself (for example
    # /usr/bin/python3) is allowed, its arguments are checked.
    for a in args:
        candidate = a.split("=", 1)[1] if a.startswith("-") and "=" in a else a
        if looks_like_path(candidate):
            check_outside(verdict, candidate, cwd, "path")


def check_shell(verdict, command, cwd, depth=0):
    if depth > 3:
        verdict.add(DENY, "Command is nested too deeply to check.")
        return
    if not command or not command.strip():
        return

    if DB_RE.search(command):
        verdict.add(DENY, "Destructive database operations need an explicit instruction from the user. Ask the user to run it.")
    if CODE_DELETE_RE.search(command):
        verdict.add(DENY, "Deleting files from a script is not allowed.")

    segments = split_segments(command)
    if segments is None:
        verdict.add(DENY, "Could not parse the command safely (unbalanced quotes).")
        return
    for words in segments:
        check_words(verdict, words, cwd, depth)


# ---------------------------------------------------------------- actions


def check_write(verdict, path, cwd):
    if not path:
        verdict.add(ASK, "File change needs user approval.")
        return
    real = resolve(path, cwd)
    if not is_inside(real):
        verdict.add(DENY, f"Writing outside the project folder is not allowed ({path}).")
    elif is_protected(real):
        verdict.add(ASK, f"WARNING: {os.path.relpath(real, ROOT)} is a guardrail file. Approve only if you asked for this change.")
    else:
        verdict.add(ASK, "File change needs user approval.")


def check_read(verdict, path, cwd):
    check_outside(verdict, path, cwd, "read")


def check_patch(verdict, patch, cwd):
    """Codex apply_patch text."""
    for line in (patch or "").splitlines():
        m = re.match(r"^\*\*\* (Add|Update|Delete) File:\s*(.+)$", line.strip())
        if m:
            kind, path = m.group(1), m.group(2).strip()
            if kind == "Delete":
                verdict.add(DENY, f"File deletion is not allowed ({path}).")
            check_write(verdict, path, cwd)
        m = re.match(r"^\*\*\* Move to:\s*(.+)$", line.strip())
        if m:
            check_write(verdict, m.group(1).strip(), cwd)
    verdict.add(ASK, "File change needs user approval.")


def check_mcp(verdict, name, tool_input):
    text = tool_input if isinstance(tool_input, str) else json.dumps(tool_input or {})
    if MCP_GIT_WRITE_RE.search(name or ""):
        verdict.add(DENY, f"MCP tool {name} commits, pushes or opens a pull request. The user does this.")
    if DB_RE.search(text):
        verdict.add(DENY, "Destructive database operations need an explicit instruction from the user. Ask the user to run it.")
    verdict.add(ASK, f"MCP tool {name} needs user approval.")


def check_generic(verdict, name, tool_input, cwd):
    """Unknown tool: deny deletes, check any path-like field."""
    if re.search(r"delete|remove", name or "", re.IGNORECASE):
        verdict.add(DENY, f"Tool {name} looks like a delete. Deletion is not allowed.")
    if isinstance(tool_input, dict):
        for key in ("file_path", "path", "dir_path", "notebook_path", "absolute_path",
                    "Path", "AbsolutePath", "DirectoryPath", "TargetFile", "SearchPath"):
            val = tool_input.get(key)
            if isinstance(val, str):
                check_outside(verdict, val, None, key)
        for key in ("paths", "Paths", "file_paths"):
            vals = tool_input.get(key)
            if isinstance(vals, list):
                for val in vals:
                    if isinstance(val, str):
                        check_outside(verdict, val, None, key)


# ---------------------------------------------------------------- per tool input


def evaluate_claude(event, verdict):
    name = event.get("tool_name", "")
    ti = event.get("tool_input") or {}
    cwd = event.get("cwd")
    if name == "Bash":
        check_shell(verdict, ti.get("command", ""), cwd)
        verdict.add(ASK, "Shell command needs user approval.")
    elif name in ("Write", "Edit", "MultiEdit"):
        check_write(verdict, ti.get("file_path"), cwd)
    elif name == "NotebookEdit":
        check_write(verdict, ti.get("notebook_path"), cwd)
    elif name == "Read":
        check_read(verdict, ti.get("file_path"), cwd)
    elif name in ("Glob", "Grep"):
        check_read(verdict, ti.get("path"), cwd)
        pattern = ti.get("pattern", "")
        if name == "Glob" and looks_like_path(pattern):
            check_read(verdict, pattern, cwd)
    elif name.startswith("mcp__"):
        check_mcp(verdict, name, ti)
    else:
        check_generic(verdict, name, ti, cwd)


def evaluate_codex(event, verdict):
    name = event.get("tool_name", "")
    ti = event.get("tool_input") or {}
    cwd = event.get("cwd")
    if name in ("Bash", "shell", "exec_command", "local_shell"):
        cmd = ti.get("command", "")
        if isinstance(cmd, list):
            cmd = shlex.join(cmd)
        check_shell(verdict, cmd, cwd)
    elif name in ("apply_patch", "Edit", "Write"):
        check_patch(verdict, ti.get("command") or ti.get("patch") or ti.get("input", ""), cwd)
    elif name.startswith("mcp__"):
        check_mcp(verdict, name, ti)
    else:
        check_generic(verdict, name, ti, cwd)


def evaluate_gemini(event, verdict):
    name = event.get("tool_name", "")
    ti = event.get("tool_input") or {}
    cwd = event.get("cwd")
    if name == "run_shell_command":
        dir_path = ti.get("dir_path")
        if dir_path:
            check_outside(verdict, dir_path, cwd, "dir_path")
            cwd = resolve(dir_path, cwd)
        check_shell(verdict, ti.get("command", ""), cwd)
    elif name in ("write_file", "replace", "edit"):
        check_write(verdict, ti.get("file_path"), cwd)
    elif name.startswith("mcp_"):
        check_mcp(verdict, name, ti)
    else:
        check_generic(verdict, name, ti, cwd)


def evaluate_cursor(event, verdict):
    cwd = event.get("cwd")
    if "command" in event:
        check_shell(verdict, event.get("command", ""), cwd)
        verdict.add(ASK, "Shell command needs user approval.")
    elif "tool_name" in event:
        check_mcp(verdict, event.get("tool_name", ""), event.get("tool_input"))
    elif "file_path" in event:
        check_read(verdict, event.get("file_path"), cwd)


def evaluate_antigravity(event, verdict):
    call = event.get("toolCall") or {}
    name = call.get("name", "")
    args = call.get("args") or {}
    cwd = args.get("Cwd") or event.get("cwd")
    if name == "run_command":
        if args.get("Cwd"):
            check_outside(verdict, args["Cwd"], event.get("cwd"), "Cwd")
        check_shell(verdict, args.get("CommandLine", ""), cwd)
        verdict.add(ASK, "Shell command needs user approval.")
    elif name in ("write_file", "edit_file", "write_to_file", "replace_file_content"):
        check_write(verdict, args.get("Path") or args.get("TargetFile"), cwd)
    elif name in ("read_file", "view_file", "list_dir", "grep_search", "find_by_name"):
        check_generic(verdict, name, args, cwd)
    elif name == "call_mcp_tool" or name.startswith("mcp_"):
        check_mcp(verdict, args.get("ToolName") or name, args)
    else:
        check_generic(verdict, name, args, cwd)


EVALUATORS = {
    "claude": evaluate_claude,
    "codex": evaluate_codex,
    "gemini": evaluate_gemini,
    "cursor": evaluate_cursor,
    "antigravity": evaluate_antigravity,
}


# ---------------------------------------------------------------- output


def emit(tool, decision, reason):
    """Print the decision in the tool's format. Returns the exit code."""
    tag = f"[upscope guard] {reason}"
    if tool == "claude":
        if decision == ALLOW:
            return 0
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": decision,
            "permissionDecisionReason": tag,
        }}))
        return 0
    if tool == "codex":
        # Codex hooks cannot ask. Approval comes from .codex/config.toml.
        if decision == DENY:
            print(tag, file=sys.stderr)
            return 2
        return 0
    if tool == "gemini":
        # Gemini hooks cannot ask. Approval comes from defaultApprovalMode.
        if decision == DENY:
            print(json.dumps({"decision": "deny", "reason": tag}))
        else:
            print(json.dumps({"decision": "allow"}))
        return 0
    if tool == "cursor":
        print(json.dumps({"permission": decision, "user_message": tag, "agent_message": tag}))
        return 2 if decision == DENY else 0
    if tool == "antigravity":
        mapped = {ALLOW: "allow", ASK: "force_ask", DENY: "deny"}[decision]
        out = {"decision": mapped}
        if decision != ALLOW:
            out["reason"] = tag
        print(json.dumps(out))
        return 0
    print(tag, file=sys.stderr)
    return 2


def main(argv):
    tool = argv[1] if len(argv) > 1 else ""
    if tool not in TOOLS:
        print(f"[upscope guard] Unknown tool '{tool}'. Use one of: {', '.join(TOOLS)}.", file=sys.stderr)
        return 2
    try:
        raw = sys.stdin.read()
        event = json.loads(raw) if raw.strip() else None
        if not isinstance(event, dict):
            return emit(tool, DENY, "Guard received no event data. Blocking to stay safe.")
        verdict = Verdict()
        EVALUATORS[tool](event, verdict)
        return emit(tool, verdict.decision, verdict.reason())
    except Exception as exc:  # Fail closed.
        return emit(tool, DENY, f"Guard error ({type(exc).__name__}: {exc}). Blocking to stay safe.")


if __name__ == "__main__":
    sys.exit(main(sys.argv))
