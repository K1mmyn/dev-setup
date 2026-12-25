#!/usr/bin/env python3
"""Open an Azure DevOps pull request for the current branch, with pictures in the description.

Usage: k-pr.py --title <title> --target <branch> [--photos <folder>] [--draft] [--work-item <id>]... [--update] < description

Write {{name.png}} on its own line in the description where a picture from the photos folder goes.
The branch must be pushed already. If it has an open pull request, nothing changes unless --update is
given, which replaces the title and description. Uses the Azure CLI sign-in (az login).
"""
import argparse, json, pathlib, re, ssl, subprocess, sys, time, urllib.error, urllib.parse, urllib.request

LIMIT = 4000  # Azure DevOps cuts off or refuses longer descriptions


def fail(text):
    sys.exit(f"k-pr: {text}")


def run(*command):
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode:
        fail(f"{' '.join(command[:3])} failed: {result.stderr.strip()[:500]}")
    return result.stdout.strip()


def api_base(remote):
    for pattern in (r"https://(?:[^@/]+@)?(?P<host>dev\.azure\.com/[^/]+)/(?P<project>[^/]+)/_git/(?P<repo>[^/]+)",
                    r"https://(?:[^@/]+@)?(?P<host>[^/.]+\.visualstudio\.com)/(?:DefaultCollection/)?(?P<project>[^/]+)/_git/(?P<repo>[^/]+)",
                    r"git@ssh\.dev\.azure\.com:v3/(?P<org>[^/]+)/(?P<project>[^/]+)/(?P<repo>[^/]+)"):
        found = re.fullmatch(pattern, remote.rstrip("/"))
        if found:
            parts = found.groupdict()
            return f"https://{parts.get('host') or 'dev.azure.com/' + parts['org']}/{parts['project']}/_apis/git/repositories/{parts['repo']}"
    fail("origin is not an Azure DevOps repository")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--title", required=True)
    ap.add_argument("--target", required=True)
    ap.add_argument("--photos", type=pathlib.Path)
    ap.add_argument("--draft", action="store_true")
    ap.add_argument("--work-item", action="append", default=[])
    ap.add_argument("--update", action="store_true")
    args = ap.parse_args()

    text = re.sub(r"<!--.*?-->\n*", "", sys.stdin.read(), flags=re.S).strip()
    names = list(dict.fromkeys(re.findall(r"\{\{(.+?)\}\}", text)))
    if names and not args.photos:
        fail("the description has pictures, so --photos is needed")
    missing = [name for name in names if "/" in name or not (args.photos / name).is_file()]
    if missing:
        fail(f"no picture {', '.join(missing)}")
    base = api_base(run("git", "config", "remote.origin.url"))

    def fill(link):
        return re.sub(r"\{\{(.+?)\}\}", lambda m: link(m[1]), text)

    longest = len(fill(lambda name: f"![{name}]({'x' * 240}{name})"))
    if not text or longest > LIMIT:
        fail(f"the description must be 1 to {LIMIT} characters with picture links; it would be about {longest}. Shorten it or use fewer pictures")

    branch = run("git", "branch", "--show-current")
    if not branch or branch == args.target:
        fail(f"on {branch or 'no branch'}; switch to a branch for this change")
    pushed = run("git", "ls-remote", "origin", f"refs/heads/{branch}").split("\t")[0]
    if pushed != run("git", "rev-parse", "HEAD"):
        fail(f"{branch} is not pushed, or the pushed one is different")
    token = json.loads(run("az", "account", "get-access-token", "--resource", "499b84ac-1321-427f-aa17-267ca6975798"))["accessToken"]
    # The system's certificates, because some Python installs on macOS come without any.
    secure = ssl.create_default_context(cafile="/etc/ssl/cert.pem")

    def call(method, path, body=None, kind="application/json", **query):
        url = f"{base}/{path}?{urllib.parse.urlencode({**query, 'api-version': '7.1'})}"
        data = json.dumps(body).encode() if isinstance(body, dict) else body
        request = urllib.request.Request(url, data, {"Authorization": f"Bearer {token}", "Content-Type": kind}, method=method)
        try:
            with urllib.request.urlopen(request, timeout=60, context=secure) as reply:
                return json.load(reply)
        except urllib.error.HTTPError as error:
            raise RuntimeError(f"DevOps said {error.code}: {error.read().decode(errors='replace')[:400]}")
        except (OSError, ValueError) as error:
            raise RuntimeError(f"no usable answer from DevOps: {error}")

    refs = {"sourceRefName": f"refs/heads/{branch}", "targetRefName": f"refs/heads/{args.target}"}
    try:
        found = call("GET", "pullrequests", **{f"searchCriteria.{k}": v for k, v in refs.items()}, **{"searchCriteria.status": "active"})["value"]
        web = call("GET", "")["webUrl"]
        if found and not args.update:
            fail(f"this branch already has an open pull request: {web}/pullrequest/{found[0]['pullRequestId']}. Use --update to replace its title and description")
        if found:
            number = found[0]["pullRequestId"]
        else:
            # Pictures can only be uploaded to a pull request that exists.
            number = call("POST", "pullrequests", {**refs, "title": args.title, "description": fill(lambda name: "(picture is being added)"),
                                                   "isDraft": args.draft, "workItemRefs": [{"id": item} for item in args.work_item]})["pullRequestId"]
    except RuntimeError as error:
        fail(str(error))
    link = f"{web}/pullrequest/{number}"
    try:
        stamp = time.strftime("%H%M%S")  # names must be new for each upload
        urls = {name: call("POST", f"pullRequests/{number}/attachments/{urllib.parse.quote(f'{stamp}-{name}')}", (args.photos / name).read_bytes(),
                           "application/octet-stream")["url"] for name in names}
        if names or found:
            call("PATCH", f"pullrequests/{number}", {"title": args.title, "description": fill(lambda name: f"![{pathlib.Path(name).stem}]({urls[name]})")})
    except RuntimeError as error:
        fail(f"the pull request is open, but its pictures or text are not finished: {link}\n{error}\nRun again with --update to finish it")
    print(link)


if __name__ == "__main__":
    main()
