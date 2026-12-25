#!/usr/bin/env python3
"""Make web pages showing a change before and after, with red boxes, and open them.

Usage: k-show.py <title> [--base <folder>] [--width <px>] [--review] [--no-open] < input
       k-show.py --photos <folder> <page>...

Input is HTML in parts, each starting with its own marker line:
  <!--SHARED-->         optional: styles and links used by both sides
  <!--SECTION: name-->  optional: starts a section, such as Frontend; each has its own BEFORE and AFTER
  <!--BEFORE-->         the old version
  <!--AFTER-->          the new version
SHARED before the first section is used by all of them; inside a section, only there.
Every element with a data-show="label" attribute gets a numbered red box, with the label listed underneath.
With sections, each one also gets a page of its own.
--base is the folder that relative links to styles and images start from.
--review ties the pages to the /k-review sections, which must have the same names.
--photos saves each side of each page as a PNG in the folder.
"""
import argparse, base64, html, json, os, pathlib, re, subprocess, sys, tempfile, threading, time

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("title", nargs="+")
ap.add_argument("--base")
ap.add_argument("--width", type=int, default=1000)
ap.add_argument("--review", action="store_true")
ap.add_argument("--no-open", action="store_true")
ap.add_argument("--photos")
args = ap.parse_args()


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")[:50] or "change"


def take_photos(jobs):
    """Save (page, side, file) jobs with one Chrome, driven over its debugging pipe."""
    to_chrome, commands = os.pipe()
    replies, from_chrome = os.pipe()
    # The profile is temporary, so the user's own Chrome is not touched.
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        chrome = subprocess.Popen(["/bin/sh", "-c", f'exec "$@" 3<&{to_chrome} 4>&{from_chrome}', "sh", CHROME, "--headless", "--remote-debugging-pipe",
                                   "--no-first-run", "--use-mock-keychain", "--hide-scrollbars", "--window-size=1100,1000", f"--user-data-dir={profile}", "about:blank"],
                                  pass_fds=(to_chrome, from_chrome), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.close(to_chrome)
        os.close(from_chrome)
        timer = threading.Timer(60, chrome.kill)  # closes the pipe, so reads below end
        timer.start()
        buffer, count = b"", 0

        def call(method, session=None, **params):
            nonlocal buffer, count
            count += 1
            os.write(commands, json.dumps({"id": count, "method": method, "params": params, **({"sessionId": session} if session else {})}).encode() + b"\0")
            while True:
                while b"\0" not in buffer:
                    chunk = os.read(replies, 1 << 20)
                    if not chunk:
                        sys.exit("k-show: Chrome stopped before the pictures were done")
                    buffer += chunk
                message, buffer = buffer.split(b"\0", 1)
                message = json.loads(message)
                if message.get("id") == count:
                    if "error" in message:
                        sys.exit(f"k-show: Chrome refused {method}: {message['error']['message']}")
                    return message["result"]

        try:
            for page, side, out in jobs:
                target = call("Target.createTarget", url="about:blank")["targetId"]
                tab = call("Target.attachToTarget", targetId=target, flatten=True)["sessionId"]
                call("Page.navigate", tab, url=f"{page.resolve().as_uri()}#{side}")
                for _ in range(100):
                    height = call("Runtime.evaluate", tab, returnByValue=True,
                                  expression="document.readyState === 'complete' && document.documentElement.dataset.height")["result"].get("value")
                    if height:
                        break
                    time.sleep(0.1)
                else:
                    sys.exit(f"k-show: {page} did not finish drawing")
                shot = call("Page.captureScreenshot", tab, format="png", captureBeyondViewport=True,
                            clip={"x": 0, "y": 0, "width": 1100, "height": min(int(height), 6000), "scale": 1.5})
                out.write_bytes(base64.b64decode(shot["data"]))
                call("Target.closeTarget", targetId=target)
                print(out)
        finally:
            timer.cancel()
            chrome.kill()
            chrome.wait()


if args.photos:
    folder = pathlib.Path(args.photos).expanduser()
    folder.mkdir(parents=True, exist_ok=True)
    pages = [pathlib.Path(p).expanduser() for p in args.title]
    missing = [str(p) for p in pages if not p.is_file()]
    if missing:
        sys.exit(f"k-show: no page {', '.join(missing)}")
    jobs = [(p, side, folder / f"{i}-{slug(p.stem.split('--')[-1])}-{side}.png") for i, p in enumerate(pages, 1) for side in ("before", "after")]
    take_photos(jobs)
    sys.exit()

args.title = " ".join(args.title)
parts = re.split(r"^[ \t]*<!--(SHARED|BEFORE|AFTER|SECTION:[^\n]*?)-->[ \t]*$", sys.stdin.read(), flags=re.M)
common, sections, current = "", {}, None
for marker, text in zip(parts[1::2], parts[2::2]):
    if marker.startswith("SECTION:"):
        current = marker[8:].strip()
        if not current or current in sections:
            sys.exit(f"k-show: section needs a name of its own: {marker}")
        sections[current] = {}
    elif marker == "SHARED" and current is None and not sections:
        common += text
    else:
        sides = sections.setdefault(current or "", {})
        if marker in sides:
            sys.exit(f"k-show: {marker} appears twice in {current or 'the input'}")
        sides[marker] = text
if not sections:
    sys.exit("k-show: need one <!--BEFORE--> and one <!--AFTER--> line")
for name, sides in sections.items():
    where = f" in section {name}" if name else ""
    if not {"BEFORE", "AFTER"} <= set(sides):
        sys.exit(f"k-show: need one <!--BEFORE--> and one <!--AFTER--> line{where}")
    if not re.search(r"\sdata-show\s*=", sides["BEFORE"] + sides["AFTER"]):
        sys.exit(f'k-show: nothing to box{where}; add data-show="label" to what changed')

state = None
if args.review:
    path = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-path", "k-work"], capture_output=True, text=True).stdout.strip()
    state = pathlib.Path(path or "/nonexistent")
    if not (state / "plan").is_file():
        sys.exit("k-show: no review plan; run k-git.sh plan first")
    planned = list(dict.fromkeys(line.split("\t")[0] for line in (state / "plan").read_text().splitlines()))
    if list(sections) != planned:
        sys.exit(f"k-show: sections must be, in this order: {', '.join(planned)}")

base = ""
if args.base:
    folder = pathlib.Path(args.base).expanduser().resolve()
    if not folder.is_dir():
        sys.exit(f"k-show: no folder {folder}")
    base = f'<base href="{html.escape(folder.as_uri())}/">'


def frame(sides, side):
    doc = f'<!doctype html><meta charset="utf-8">{base}{common}{sides.get("SHARED", "")}{sides[side]}'
    # The sandbox stops scripts in the shown code from running.
    return (f'<section class="{side.lower()}"><h2>{side.title()}</h2><div class="view">'
            f'<iframe sandbox="allow-same-origin" title="{side.title()}" srcdoc="{html.escape(doc)}"></iframe></div><ol></ol></section>')


page = """<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>__TITLE__</title>
<style>
/* A drawing without a dark color-scheme of its own keeps a white background, as in the app. */
:root { color-scheme: dark; }
body { margin: 0; padding: 24px; font: 16px/1.4 system-ui, sans-serif; background: #121212; color: #eee; }
h1 { margin: 0 0 16px; font-size: 24px; }
h1.part { margin-top: 40px; padding-top: 16px; border-top: 2px solid #555; }
main { display: grid; grid-template-columns: 1fr 1fr; gap: 24px; align-items: start; }
@media (max-width: 900px) { main { grid-template-columns: 1fr; } }
section { min-width: 0; }
h2 { margin: 0; padding: 8px 14px; font-size: 20px; color: #fff; }
.before h2 { background: #555; } .after h2 { background: #136c2e; }
:root[data-only] main { display: block; } :root[data-only] :is(h1, footer), [data-only=before] .after, [data-only=after] .before { display: none; }
.view { overflow: hidden; border: 1px solid #555; }
iframe { display: block; border: 0; transform-origin: 0 0; }
footer { margin-top: 16px; color: #aaa; }
ol { margin: 12px 0 0; padding: 0; list-style: none; counter-reset: n; font-size: 18px; }
li { display: flex; gap: 10px; margin-bottom: 8px; counter-increment: n; }
li::before { content: counter(n); align-self: flex-start; min-width: 18px; padding: 0 6px; text-align: center; font-weight: 700; color: #fff; background: #e60000; }
li.hidden::before { content: "!"; }
</style></head><body>
<h1>__TITLE__</h1>
__PARTS__
<footer>Drawn from the code, not a screenshot of the running app. Red boxes mark what changed.</footer>
<script>
const WIDTH = __WIDTH__;
// #before or #after shows one side only, for pictures.
if (/^#(before|after)$/.test(location.hash)) document.documentElement.dataset.only = location.hash.slice(1);
const overlap = (a, b) => a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;
const inside = (a, b) => a.left >= b.left && a.right <= b.right && a.top >= b.top && a.bottom <= b.bottom;

// Boxes that would run into each other become one. A box inside a bigger one stays separate.
function merge(boxes) {
  for (let i = 0; i < boxes.length; i++)
    for (let j = i + 1; j < boxes.length; j++) {
      const a = boxes[i], b = boxes[j];
      if (!overlap(a, b) || inside(a.el, b.el) || inside(b.el, a.el)) continue;
      const wide = (x, y) => ({ left: Math.min(x.left, y.left), top: Math.min(x.top, y.top), right: Math.max(x.right, y.right), bottom: Math.max(x.bottom, y.bottom) });
      boxes.splice(j, 1);
      boxes[i] = { ...wide(a, b), node: a.node, el: wide(a.el, b.el), labels: [...a.labels, ...b.labels] };
      return merge(boxes);
    }
  return boxes;
}

function draw() {
  for (const frame of document.querySelectorAll("iframe")) {
    const doc = frame.contentDocument, view = frame.parentElement, list = view.nextElementSibling;
    if (!doc || !doc.body || !view.clientWidth) continue;
    doc.querySelectorAll(".show-box").forEach(b => b.remove());
    const scale = Math.min(1, view.clientWidth / WIDTH), width = Math.max(WIDTH, view.clientWidth);
    const line = 5 / scale, pad = 9 / scale, font = 15 / scale;
    frame.style.width = width + "px";
    frame.style.height = "0px";
    doc.documentElement.style.setProperty("overflow", "hidden", "important");
    doc.body.style.setProperty("overflow", "visible", "important");
    let bottom = Math.max(doc.documentElement.scrollHeight, doc.body.scrollHeight);
    const boxes = [], hidden = [];
    for (const el of doc.querySelectorAll("[data-show]")) {
      const r = el.getBoundingClientRect(), label = el.dataset.show || "Changed";
      if (!r.width && !r.height) { hidden.push(label); continue; }
      boxes.push({ node: el, el: { left: r.left, top: r.top, right: r.right, bottom: r.bottom }, labels: [label],
        left: Math.max(0, r.left - pad), top: Math.max(0, r.top - pad), right: Math.min(width, r.right + pad), bottom: r.bottom + pad });
    }
    list.replaceChildren();
    frame.style.height = bottom + "px";  // elementFromPoint only sees what is inside the frame
    merge(boxes).forEach((b, i) => {
      const box = doc.createElement("div"), tag = doc.createElement("div");
      box.className = "show-box";
      box.style.cssText = `all:initial;position:absolute;z-index:2147483647;pointer-events:none;box-sizing:border-box;left:${b.left}px;top:${b.top}px;width:${b.right - b.left}px;height:${b.bottom - b.top}px;border:${line}px solid #e60000`;
      // The number hangs beside the box where it covers nothing, or sits in its corner.
      const room = font * 1.8;
      const free = x => { const hit = doc.elementFromPoint(x, b.top + font / 2); return !hit || hit.contains(b.node); };
      const side = b.left > room && free(b.left - room / 2) ? "right:100%" : width - b.right > room && free(b.right + room / 2) ? "left:100%" : `right:${-line}px`;
      tag.textContent = i + 1;
      tag.style.cssText = `all:initial;position:absolute;top:${-line}px;${side};background:#e60000;color:#fff;font:700 ${font}px/1.3 system-ui,sans-serif;padding:0 ${font * 0.4}px`;
      box.append(tag);
      doc.documentElement.append(box);
      bottom = Math.max(bottom, b.bottom);
      const item = document.createElement("li");
      item.textContent = [...new Set(b.labels)].join(", ");
      list.append(item);
    });
    if (hidden.length) {
      const item = document.createElement("li");
      item.className = "hidden";
      item.textContent = "Changed but not visible here: " + hidden.join(", ");
      list.append(item);
    }
    frame.style.height = bottom + 8 + "px";
    frame.style.transform = `scale(${scale})`;
    view.style.height = (bottom + 8) * scale + "px";
  }
  document.documentElement.dataset.height = Math.ceil(document.body.getBoundingClientRect().height);
}
addEventListener("load", draw);
addEventListener("resize", draw);
document.querySelectorAll("iframe").forEach(f => f.addEventListener("load", draw));
</script></body></html>
"""
stamp = time.strftime("%Y%m%d-%H%M%S")
folder = pathlib.Path.home() / ".cache/show"
folder.mkdir(parents=True, exist_ok=True)


def write(name, title, chosen):
    body = ""
    for part, sides in chosen.items():
        heading = f'<h1 class="part">{html.escape(part)}</h1>' if len(chosen) > 1 else ""
        body += f'{heading}<main>{frame(sides, "BEFORE")}{frame(sides, "AFTER")}</main>'
    fill = {"TITLE": html.escape(title), "PARTS": body, "WIDTH": json.dumps(args.width)}
    out = folder / f"{stamp}-{name}.html"
    out.write_text(re.sub(r"__(TITLE|PARTS|WIDTH)__", lambda m: fill[m[1]], page), encoding="utf-8")
    return out


whole = write(slug(args.title), args.title, sections)
print(whole)
pages = {}
if list(sections) != [""]:
    for i, (part, sides) in enumerate(sections.items(), 1):
        pages[part] = write(f"{slug(args.title)}--{i}-{slug(part)}", f"{args.title}: {part}", {part: sides})
        print(f"{part}: {pages[part]}")
if state:
    (state / "pages").write_text("".join(f"{part}\t{path}\n" for part, path in pages.items()))
if not args.no_open and not os.environ.get("K_NO_OPEN"):
    subprocess.run(["open", str(whole)], check=False)
