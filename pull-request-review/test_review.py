import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent / "scripts"
HEAD = "a" * 40
BASE = "b" * 40
PULL = "repos/owner/project/pulls/42"
ARTIFACT = "code-quality-review"
FINDING = {
    "title": "Check the input",
    "body": "See @maintainer.",
    "priority": 2,
    "code_location": {
        "relative_file_path": "src/a #1.py",
        "side": "RIGHT",
        "line_range": {"start": 3, "end": 5},
    },
}
BODY = "**[P2] Check the input**\n\nSee @\u200bmaintainer."

GH = """#!/usr/bin/env python3
import json
import os
import sys

if sys.argv[1:3] == ["pr", "view"]:
    print(os.environ["CURRENT_HEAD"])
elif sys.argv[1] == "api":
    method = sys.argv[sys.argv.index("--method") + 1]
    path = next(arg for arg in sys.argv if arg.startswith("repos/"))
    with open("requests", "a") as requests:
        print(json.dumps([method, path, json.load(sys.stdin)]), file=requests)
else:
    sys.exit(f"Unexpected gh arguments: {sys.argv}")
"""


class ReviewTests(unittest.TestCase):
    def publish(self, findings, *, artifact=None, current_head=HEAD):
        directory = Path(self.enterContext(tempfile.TemporaryDirectory()))
        gh = directory / "gh"
        gh.write_text(GH)
        gh.chmod(0o755)
        requests = directory / "requests"
        requests.touch()
        output = directory / "output"
        env = {
            "PATH": f"{directory}{os.pathsep}{os.environ['PATH']}",
            "HOME": os.environ["HOME"],
            "RUNNER_TEMP": str(directory),
            "GITHUB_OUTPUT": str(output),
            "GITHUB_REPOSITORY": "owner/project",
            "HEAD_SHA": HEAD,
            "REVIEW_RESULT": json.dumps({"findings": findings}),
        }
        if artifact:
            env.update(
                REVIEW_ARTIFACT_NAME=artifact,
                MERGE_BASE=BASE,
                GITHUB_SERVER_URL="https://github.com",
            )
        subprocess.run(
            ["bash", SCRIPTS / "prepare.sh"], cwd=directory, env=env, check=True
        )
        header, *result, delimiter = output.read_text().splitlines()
        self.assertEqual(header, f"result<<{delimiter}")
        env.update(
            CURRENT_HEAD=current_head,
            PULL_REQUEST_NUMBER="42",
            GH_TOKEN="test",
            REVIEW_RESULT="\n".join(result),
        )
        subprocess.run(
            ["bash", SCRIPTS / "publish.sh"], cwd=directory, env=env, check=True
        )
        return [json.loads(line) for line in requests.read_text().splitlines()]

    def test_artifact_links_to_both_sides_of_the_diff(self):
        removed = {
            "title": "Keep the fallback",
            "body": "Older clients need it.",
            "priority": 1,
            "code_location": {
                "relative_file_path": "old.py",
                "side": "LEFT",
                "line_range": {"start": 7, "end": 7},
            },
        }
        [request] = self.publish([FINDING, removed], artifact=ARTIFACT)
        body = (
            f"https://github.com/owner/project/blob/{HEAD}/src/a%20%231.py#L3-L5\n\n"
            f"{BODY}\n\n---\n\n"
            "_Before this change_\n\n"
            f"https://github.com/owner/project/blob/{BASE}/old.py#L7\n\n"
            "**[P1] Keep the fallback**\n\nOlder clients need it."
        )
        self.assertEqual(
            request,
            ["PUT", f"{PULL}/artifacts/{ARTIFACT}", {"commit_oid": HEAD, "body": body}],
        )

    def test_clean_review_replaces_previous_artifact(self):
        [request] = self.publish([], artifact="Code quality")
        payload = {"commit_oid": HEAD, "body": "No actionable findings."}
        self.assertEqual(request, ["PUT", f"{PULL}/artifacts/Code%20quality", payload])

    def test_stale_review_does_not_replace_artifact(self):
        self.assertEqual(
            self.publish([FINDING], artifact=ARTIFACT, current_head=BASE), []
        )

    def test_default_posts_inline_comment(self):
        [request] = self.publish([FINDING])
        comment = {
            "commit_id": HEAD,
            "path": "src/a #1.py",
            "start_side": "RIGHT",
            "start_line": 3,
            "side": "RIGHT",
            "line": 5,
            "body": BODY,
        }
        self.assertEqual(request, ["POST", f"{PULL}/comments", comment])

    def test_clean_review_skips_inline_comments(self):
        self.assertEqual(self.publish([]), [])

    def test_stale_review_skips_inline_comments(self):
        self.assertEqual(self.publish([FINDING], current_head=BASE), [])


if __name__ == "__main__":
    unittest.main()
