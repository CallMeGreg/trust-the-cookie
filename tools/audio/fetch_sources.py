"""Download the CC0 source recordings used by build.py into the cache.

sources.json lists every file with its pinned upstream revision and SHA-256. Nothing outside
that list is fetched, and nothing from the cache is committed to the repository.

    python fetch_sources.py            # download what is missing, verify everything
    python fetch_sources.py --check    # verify only
"""
import concurrent.futures as cf
import hashlib
import json
import os
import sys
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.expanduser(
    os.environ.get("TTC_AUDIO_CACHE", "~/Library/Caches/trust-the-cookie/audio-work"))


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def one(job):
    url, dst, want, check = job
    if os.path.exists(dst) and sha(dst) == want:
        return "ok"
    if check:
        return "missing or changed: " + dst
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    try:
        with urllib.request.urlopen(url, timeout=120) as r, open(dst + ".part", "wb") as f:
            f.write(r.read())
    except OSError as e:
        return "failed: %s (%s)" % (url, e)
    if sha(dst + ".part") != want:
        return "hash mismatch: " + url
    os.replace(dst + ".part", dst)
    return "ok"


def main():
    check = "--check" in sys.argv
    jobs = []
    for lib in json.load(open(os.path.join(HERE, "sources.json")))["libraries"]:
        for path, digest in lib["files"].items():
            url = lib["url"].format(rev=lib["revision"], path=urllib.parse.quote(path))
            local = os.path.basename(path) if lib.get("flat") else path
            jobs.append((url, os.path.join(CACHE, lib["cache_dir"], local), digest, check))
    with cf.ThreadPoolExecutor(8) as pool:
        res = list(pool.map(one, jobs))
    bad = [r for r in res if r != "ok"]
    print("%d of %d source files verified" % (len(res) - len(bad), len(res)))
    for r in bad[:20]:
        print("  " + r)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
