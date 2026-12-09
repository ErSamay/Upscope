#!/usr/bin/env python3
"""Tests for guard.py. Run: python3 scripts/agent-hooks/test_guard.py"""

import json
import os
import subprocess
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
GUARD = os.path.join(HERE, "guard.py")
ROOT = os.path.realpath(os.path.join(HERE, "..", ".."))
HOME = os.path.expanduser("~")


def run(tool, event):
    raw = event if isinstance(event, str) else json.dumps(event)
    p = subprocess.run([sys.executable, GUARD, tool], input=raw, capture_output=True, text=True)
    return p.returncode, p.stdout.strip(), p.stderr.strip()


def claude_decision(tool_name, tool_input):
    code, out, _ = run("claude", {"tool_name": tool_name, "tool_input": tool_input, "cwd": ROOT})
    assert code == 0
    if not out:
        return "allow"
    return json.loads(out)["hookSpecificOutput"]["permissionDecision"]


def bash(cmd):
    return claude_decision("Bash", {"command": cmd})


class ShellRules(unittest.TestCase):
    def test_every_command_asks(self):
        self.assertEqual(bash("ls -la"), "ask")
        self.assertEqual(bash("npm test"), "ask")

    def test_git_allowed_with_ask(self):
        for cmd in ("git status", "git diff", "git checkout -b feature/x", "git switch -c feat",
                    "git add src/app.py", "git log --oneline", "git branch feature/y"):
            self.assertEqual(bash(cmd), "ask", cmd)

    def test_git_blocked(self):
        for cmd in ("git commit -m 'x'", "git push origin main", "git -C . push", "git merge dev",
                    "git rebase main", "git pull", "git rm file.txt", "git clean -fd",
                    "git reset --hard HEAD", "git checkout -- .", "git restore src/a.py",
                    "git branch -D old", "git stash drop", "git tag v1",
                    "echo ok && git commit -am x", "bash -c 'git push'"):
            self.assertEqual(bash(cmd), "deny", cmd)

    def test_gh_blocked(self):
        for cmd in ("gh pr create --fill", "gh pr merge 3", "gh repo delete x",
                    "gh api -X POST repos/a/b/pulls"):
            self.assertEqual(bash(cmd), "deny", cmd)
        self.assertEqual(bash("gh pr view 3"), "ask")

    def test_file_delete_blocked(self):
        for cmd in ("rm file.txt", "rm -rf build", "sudo rm x", "rmdir docs", "unlink a",
                    "find . -name '*.log' -delete", "find . -exec rm {} \\;",
                    "xargs rm < list.txt", "ls | xargs rm",
                    "python3 -c \"import os; os.remove('a')\"",
                    "node -e \"require('fs').rmSync('a')\"", "echo $(rm a)", "echo `rm a`"):
            self.assertEqual(bash(cmd), "deny", cmd)

    def test_db_destructive_blocked(self):
        for cmd in ("psql -c 'DELETE FROM users'", "psql -c \"drop table users\"",
                    "mysql -e 'TRUNCATE TABLE logs'", "psql -c 'ALTER TABLE a DROP COLUMN b'",
                    "npx prisma migrate reset", "npx prisma db push --force-reset",
                    "redis-cli FLUSHALL", "rails db:drop", "python manage.py flush",
                    "dropdb mydb", "mongosh --eval 'db.users.drop()'",
                    "mongosh --eval 'db.users.deleteMany({})'"):
            self.assertEqual(bash(cmd), "deny", cmd)

    def test_db_reads_ask(self):
        self.assertEqual(bash("psql -c 'SELECT * FROM users'"), "ask")

    def test_outside_folder_blocked(self):
        for cmd in ("cat ~/.ssh/id_rsa", "ls ..", "cd ..", "cp a.txt /etc/x",
                    f"cat {HOME}/notes.txt", "cd", "ls ../other-project"):
            self.assertEqual(bash(cmd), "deny", cmd)

    def test_inside_and_safe_paths_ask(self):
        for cmd in ("cat ./README.md", f"cat {ROOT}/README.md", "npm test > /dev/null",
                    "grep -r '/api/' src", "curl https://example.com/a/b", "/usr/bin/python3 x.py"):
            self.assertEqual(bash(cmd), "ask", cmd)


class FileRules(unittest.TestCase):
    def test_write_inside_asks(self):
        self.assertEqual(claude_decision("Write", {"file_path": f"{ROOT}/src/a.py", "content": ""}), "ask")
        self.assertEqual(claude_decision("Edit", {"file_path": f"{ROOT}/README.md"}), "ask")

    def test_write_outside_denied(self):
        self.assertEqual(claude_decision("Write", {"file_path": f"{HOME}/x.txt", "content": ""}), "deny")
        self.assertEqual(claude_decision("Edit", {"file_path": "/etc/hosts"}), "deny")

    def test_guardrail_file_warns(self):
        code, out, _ = run("claude", {"tool_name": "Edit", "cwd": ROOT,
                                      "tool_input": {"file_path": f"{ROOT}/.claude/settings.json"}})
        data = json.loads(out)["hookSpecificOutput"]
        self.assertEqual(data["permissionDecision"], "ask")
        self.assertIn("guardrail file", data["permissionDecisionReason"])

    def test_read_inside_allowed(self):
        self.assertEqual(claude_decision("Read", {"file_path": f"{ROOT}/README.md"}), "allow")
        self.assertEqual(claude_decision("Grep", {"pattern": "x"}), "allow")

    def test_read_outside_denied(self):
        self.assertEqual(claude_decision("Read", {"file_path": f"{HOME}/.zshrc"}), "deny")
        self.assertEqual(claude_decision("Glob", {"pattern": "*", "path": HOME}), "deny")
        self.assertEqual(claude_decision("Read", {"file_path": f"{ROOT}/../x"}), "deny")

    def test_mcp(self):
        self.assertEqual(claude_decision("mcp__db__query", {"sql": "DELETE FROM users"}), "deny")
        self.assertEqual(claude_decision("mcp__github__create_pull_request", {}), "deny")
        self.assertEqual(claude_decision("mcp__db__query", {"sql": "SELECT 1"}), "ask")


class ToolFormats(unittest.TestCase):
    def test_fail_closed(self):
        code, out, _ = run("claude", "not json")
        self.assertEqual(json.loads(out)["hookSpecificOutput"]["permissionDecision"], "deny")
        code, out, _ = run("claude", "")
        self.assertEqual(json.loads(out)["hookSpecificOutput"]["permissionDecision"], "deny")
        code, _, _ = run("unknown", "{}")
        self.assertEqual(code, 2)

    def test_codex(self):
        code, _, err = run("codex", {"tool_name": "Bash", "tool_input": {"command": "git push"}, "cwd": ROOT})
        self.assertEqual(code, 2)
        self.assertIn("git push", err)
        code, _, _ = run("codex", {"tool_name": "Bash", "tool_input": {"command": "ls"}, "cwd": ROOT})
        self.assertEqual(code, 0)
        patch = "*** Begin Patch\n*** Delete File: a.txt\n*** End Patch"
        code, _, _ = run("codex", {"tool_name": "apply_patch", "tool_input": {"command": patch}, "cwd": ROOT})
        self.assertEqual(code, 2)
        patch = f"*** Begin Patch\n*** Add File: {HOME}/x.txt\n+hi\n*** End Patch"
        code, _, _ = run("codex", {"tool_name": "apply_patch", "tool_input": {"command": patch}, "cwd": ROOT})
        self.assertEqual(code, 2)

    def test_gemini(self):
        code, out, _ = run("gemini", {"tool_name": "run_shell_command", "tool_input": {"command": "rm -rf x"}, "cwd": ROOT})
        self.assertEqual(json.loads(out)["decision"], "deny")
        code, out, _ = run("gemini", {"tool_name": "write_file", "tool_input": {"file_path": "/etc/x"}, "cwd": ROOT})
        self.assertEqual(json.loads(out)["decision"], "deny")
        code, out, _ = run("gemini", {"tool_name": "read_file", "tool_input": {"file_path": f"{ROOT}/README.md"}, "cwd": ROOT})
        self.assertEqual(json.loads(out)["decision"], "allow")

    def test_cursor(self):
        code, out, _ = run("cursor", {"command": "git commit -m x", "cwd": ROOT})
        self.assertEqual((code, json.loads(out)["permission"]), (2, "deny"))
        code, out, _ = run("cursor", {"command": "npm test", "cwd": ROOT})
        self.assertEqual((code, json.loads(out)["permission"]), (0, "ask"))
        code, out, _ = run("cursor", {"file_path": f"{HOME}/.zshrc"})
        self.assertEqual(json.loads(out)["permission"], "deny")

    def test_antigravity(self):
        ev = {"toolCall": {"name": "run_command", "args": {"CommandLine": "rm a"}}, "cwd": ROOT}
        self.assertEqual(json.loads(run("antigravity", ev)[1])["decision"], "deny")
        ev = {"toolCall": {"name": "run_command", "args": {"CommandLine": "ls"}}, "cwd": ROOT}
        self.assertEqual(json.loads(run("antigravity", ev)[1])["decision"], "force_ask")
        ev = {"toolCall": {"name": "write_file", "args": {"Path": "/etc/x"}}, "cwd": ROOT}
        self.assertEqual(json.loads(run("antigravity", ev)[1])["decision"], "deny")


if __name__ == "__main__":
    unittest.main(verbosity=1)
