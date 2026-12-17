# /// script
# requires-python = ">=3.12"
# dependencies = []
#
# [tool.uv]
# no-build = true
# exclude-newer = "P7D"
# ///
"""Prepare and validate the repository's CalVer releases."""

import argparse
import datetime
import re
import subprocess
import tomllib
from pathlib import Path

CALVER = re.compile(r"[1-9][0-9]{3}\.(?:[1-9]|1[0-2])\.(0|[1-9][0-9]*)")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("prepare", "validate"))
    parser.add_argument(
        "version",
        nargs="?",
        help=(
            "YYYY.M.N. By default, prepare selects the next release in the current "
            "UTC month and validate reads the prepared version."
        ),
    )
    args = parser.parse_args()

    if args.action == "prepare" and not args.version:
        now = datetime.datetime.now(datetime.UTC)
        year_month = f"{now.year}.{now.month}"
        tags = subprocess.run(
            ["git", "tag", "--list", f"{year_month}.*"],
            stdout=subprocess.PIPE,
            text=True,
            check=True,
        )
        generations = (
            int(match[1])
            for tag in tags.stdout.splitlines()
            if (match := CALVER.fullmatch(tag))
        )
        args.version = f"{year_month}.{max(generations, default=-1) + 1}"

    if args.action == "validate":
        with Path("pyproject.toml").open("rb") as file:
            prepared = tomllib.load(file)["project"]["version"]
        if not CALVER.fullmatch(prepared):
            parser.error(
                f"no prepared CalVer release in pyproject.toml (version is {prepared!r})"
            )
        if not args.version:
            args.version = prepared

    if not CALVER.fullmatch(args.version):
        parser.error(
            "version must be YYYY.M.N with month 1-12 and release number 0 or higher, without leading zeros"
        )

    if args.action == "prepare":
        subprocess.run(
            ["uv", "version", "--frozen", args.version],
            stdout=subprocess.DEVNULL,
            check=True,
        )
    else:
        if prepared != args.version:
            parser.error(
                f"pyproject.toml version {prepared!r} does not match requested release {args.version!r}"
            )

        tag = subprocess.run(
            ["git", "rev-parse", "--verify", "--quiet", f"refs/tags/{args.version}"],
            stdout=subprocess.DEVNULL,
            check=False,
        )
        if tag.returncode == 0:
            parser.error(f"tag {args.version} already exists")
        if tag.returncode != 1:
            tag.check_returncode()

    print(f"version={args.version}")


if __name__ == "__main__":
    main()
