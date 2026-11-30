"""Static checks: frontmatter, markers, script encoding and relative Markdown links."""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
errors = []


def check(ok, message):
    if not ok:
        errors.append(message)


def frontmatter(path):
    text = path.read_text(encoding="utf-8")
    match = re.match(r"---\n(.*?)\n---\n", text, re.S)
    check(match, f"{path.name}: missing frontmatter")
    fields = {}
    for line in match.group(1).splitlines() if match else []:
        key, sep, value = line.partition(": ")
        check(sep and ": " not in value, f"{path.name}: frontmatter line is not plain YAML: {line}")
        fields[key] = value
    check("<!-- claude-smart-router -->" in text, f"{path.name}: missing owner marker")
    return fields


agents = {"quick-worker": "haiku", "standard-worker": "sonnet", "deep-reasoner": "opus"}
for name, model in agents.items():
    fields = frontmatter(root / ".claude" / "agents" / f"{name}.md")
    check(fields.get("name") == name, f"{name}: wrong name")
    check(fields.get("description"), f"{name}: missing description")
    check(fields.get("model") == model, f"{name}: model should be {model}")

skill = frontmatter(root / ".claude" / "skills" / "smart-router" / "SKILL.md")
check(skill.get("name") == "smart-router", "skill: wrong name")
check(0 < len(skill.get("description", "")) <= 1536, "skill: description missing or too long")

policy = (root / "policy.md").read_text(encoding="utf-8").strip().splitlines()
check(policy[0] == "<!-- BEGIN CLAUDE-SMART-ROUTER -->", "policy.md: bad first line")
check(policy[-1] == "<!-- END CLAUDE-SMART-ROUTER -->", "policy.md: bad last line")

# Windows PowerShell 5.1 misreads non-ASCII text in files without a BOM.
for path in [*root.glob("*.ps1"), *root.glob("*.sh"), *root.glob("tests/*.ps1"), root / "policy.md"]:
    check(path.read_bytes().isascii(), f"{path.name}: contains non-ASCII bytes")

for path in root.rglob("*.md"):
    text = path.read_text(encoding="utf-8")
    check(text.count("```") % 2 == 0, f"{path.name}: unbalanced code fence")
    for link in re.findall(r"\]\((?!https?:|#)([^)#]+)", text):
        check((path.parent / link).exists(), f"{path.name}: broken link {link}")

print("\n".join(errors) if errors else "Validation passed.")
sys.exit(1 if errors else 0)
