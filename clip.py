#!/usr/bin/env python3
"""Turn a theme's own wallpaper animation into a slow one.

usage: clip.py SECONDS[back] WALLPAPER...

Themes ship short clips beside a still wallpaper: intros/NAME.mp4 ends on the
still, loops/NAME.mp4 repeats. An intro is slowed to about SECONDS and played
once, so that the wallpaper takes over where it ends; a loop is slowed a little
and still repeats. With "back", as in 30back, an intro is turned round: it starts on
the still and ends at its own beginning. The theme's own clip, for the way back,
is printed first, and then the picture to go on with at that beginning, unless there is next to nothing to see in it. New frames are drawn in between, following what moves, so
slow is not jerky. The results are kept in ~/.cache/omadusk and their paths
printed, one for each wallpaper that has an animation; before a new one also
that of a rough version, which is ready much sooner.
"""
import fcntl, hashlib, json, os, re, shutil, signal, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

VIDEOS = (".mp4", ".m4v", ".mov", ".webm", ".mkv", ".avi")
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "omadusk"
RECIPE = "3"  # change when the result would look different
KEEP = 1_500_000_000  # bytes; the ones not used for longest go first
FPS = 30
DRAWN = 3  # frames for each one of an intro
LOOPS = {15: 1.5, 30: 2, 60: 3}  # how many times slower a loop is, for the length asked
EMPTY = 0.036  # a first frame that varies less than this has nothing to look at
PART = {2560: 2.1, 1920: 1.4}  # GB of memory that drawing one part takes, for each width
jobs = set()


def plan(free, cores):
    """How wide, and how many parts at once, in under half of the free memory (GB).
    No parts when there is too little: the rough version has to do then."""
    for width, need in PART.items():
        parts = min(3, max(1, cores // 3), int(free * 0.45 / need))
        if parts:
            return width, parts
    return 0, 0


def free_memory():
    try:
        return int(re.search(r"MemAvailable:\s+(\d+)", Path("/proc/meminfo").read_text())[1]) / 1e6
    except (OSError, TypeError):
        return 4


def turn_to_draw():
    """One at a time on the whole computer, whichever cache each one fills: two that
    start together would both count the same free memory. Closing it lets the next one in."""
    own = Path(f"/run/user/{os.getuid()}")
    held = open((own if own.is_dir() else CACHE) / "io.github.calavan.omadusk-drawing", "w")
    fcntl.flock(held, fcntl.LOCK_EX)
    return held


def find(wallpaper):
    for kind in ("loops", "intros"):
        for end in VIDEOS:
            clip = wallpaper.parent / kind / (wallpaper.stem + end)
            if clip.is_file():
                return kind, clip.resolve()
    return "", None


def measure(clip):
    """How many frames it has, and how many of them in a second."""
    out = subprocess.run(["ffprobe", "-v", "error", "-protocol_whitelist", "file", "-select_streams", "v:0", "-count_packets",
                          "-show_entries", "stream=nb_read_packets,avg_frame_rate", "-of", "json", str(clip)],
                         capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=20).stdout
    stream = json.loads(out)["streams"][0]
    top, bottom = map(int, stream["avg_frame_rate"].split("/"))
    return int(stream["nb_read_packets"]), top / bottom


def ffmpeg(*args):
    job = subprocess.Popen(["nice", "-n", "15", "ffmpeg", "-v", "error", "-nostdin", "-y", "-protocol_whitelist", "file", *args], stdin=subprocess.DEVNULL)
    jobs.add(job)
    try:
        return job.wait(timeout=400) == 0
    finally:
        if job.poll() is None:
            job.kill()
            job.wait()
        jobs.discard(job)


def opening(clip, target):
    """The first frame, whole, to go on with; an empty file if it shows nothing."""
    if not target.is_file():
        part = target.with_suffix(".tmp.png")
        try:
            if not ffmpeg("-i", str(clip), "-frames:v", "1", "-f", "image2", "-c:v", "png", str(part)):
                return
            # Few colors, all alike: a logo or a drawing not begun yet.
            seen = subprocess.run(["magick", str(part), "-resize", "64x36!", "-colorspace", "sRGB", "-format", "%[fx:standard_deviation]", "info:"],
                                  capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=20).stdout
            if float(seen) < EMPTY:
                part.write_bytes(b"")
            part.replace(target)
        finally:
            part.unlink(missing_ok=True)
    if target.stat().st_size:
        os.utime(target)
        print(target, flush=True)


def make(kind, clip, seconds, target, rough=False, back=False):
    count, rate = measure(clip)
    if not 2 <= count <= 1000 or rough and back and count > 300:
        return False
    encode = ["-an", "-c:v", "libx264", "-preset", "veryfast", "-x264-params", "aq-mode=3:aq-strength=1.1:deblock=-1,-1"]
    # Turning round keeps every frame in memory at once, so the rough one is smaller.
    size = "scale='min(iw,1920)':-2,format=yuv420p,reverse" if rough and back else "scale='min(iw,2560)':-2"
    turn = ",reverse" if back else ""
    if kind == "loops" or rough:
        slow = f"setpts=PTS*{LOOPS.get(seconds, 2) if kind == 'loops' else seconds * rate / count},framerate=fps={FPS}:interp_start=0:interp_end=255:scene=100{',tpad=stop_mode=clone:stop_duration=2' if rough else ''},format=yuv420p"
        return ffmpeg("-i", str(clip), "-vf", f"{size},{slow}", *encode, "-crf", "18", "-movflags", "+faststart", "-f", "mp4", str(target))

    # Two frames drawn for each there was, in parts at the same time; blending does the rest.
    # Each part takes much memory, and this must never be why a computer runs out.
    with turn_to_draw():
        width, workers = plan(free_memory(), os.cpu_count() or 2)
        if not workers:
            return False
        size = f"scale='min(iw,{width})':-2"
        share = max(4, -(-count // 12))  # short parts: turning one round keeps all of it in memory
        with tempfile.TemporaryDirectory(dir=CACHE, prefix="part-") as folder:
            def part(start):
                end, lead = min(count, start + share), min(2, start)
                graph = (f"trim=start_frame={start - lead}:end_frame={end + 3},setpts=N/{FPS}/TB,{size},tpad=stop_mode=clone:stop=4,"
                         f"minterpolate=fps={FPS * DRAWN}:mi_mode=mci:mc_mode=obmc:me_mode=bidir:scd=none,"
                         f"trim=start_frame={lead * DRAWN}:end_frame={(lead + end - start) * DRAWN},setpts=N/{FPS}/TB,format=yuv420p{turn}")
                return ffmpeg("-threads", "2", "-i", str(clip), "-vf", graph, "-r", str(FPS), *encode, "-threads", "2", "-crf", "12", "-video_track_timescale", "30000", f"{folder}/{start:05}.mp4")
            starts = range(0, count, share)
            with ThreadPoolExecutor(workers) as pool:
                if not all(pool.map(part, starts)):
                    return False
            listing = Path(folder) / "list"
            listing.write_text("".join(f"file '{s:05}.mp4'\n" for s in (reversed(starts) if back else starts)))
            # The last picture stands a little longer, for the wallpaper to come up under it.
            slow = f"setpts=N*{seconds / (count * DRAWN):.8f}/TB,framerate=fps={FPS}:interp_start=0:interp_end=255:scene=100,tpad=stop_mode=clone:stop_duration=2,format=yuv420p"
            return ffmpeg("-f", "concat", "-i", str(listing), "-vf", slow, *encode, "-crf", "18", "-movflags", "+faststart", "-f", "mp4", str(target))


def prepare(wallpaper, seconds, back):
    kind, clip = find(wallpaper)
    if not clip:
        return
    with open(clip, "rb") as f:
        name = hashlib.file_digest(f, "sha256").hexdigest()[:32]
    back = back and kind == "intros"
    if back:
        print(clip, flush=True)
        opening(clip, CACHE / f"{name}-opening-{RECIPE}.png")
    long = f"{seconds}s{'-back' if back else ''}"
    target = CACHE / f"{name}-{kind}-{long}-{RECIPE}.mp4"
    rough = CACHE / f"{name}-{kind}-{long}-rough-{RECIPE}.mp4"
    if target.is_file():
        rough.unlink(missing_ok=True)
    else:
        # The lock and the settings window may both ask; the second waits, with
        # the rough one to look at if there is one.
        shown = rough.is_file()
        if shown:
            print(rough, flush=True)
        with open(CACHE / "busy", "w") as busy:
            fcntl.flock(busy, fcntl.LOCK_EX)
            for left in CACHE.glob("part-*"):   # of one that was stopped halfway
                shutil.rmtree(left, ignore_errors=True)
            for left in CACHE.glob("*.part"):
                left.unlink(missing_ok=True)
            if not target.is_file():
                # Something to look at in a few seconds, while the smooth one is made.
                if kind == "intros" and not rough.is_file() and make(kind, clip, seconds, rough.with_suffix(".part"), True, back):
                    rough.with_suffix(".part").replace(rough)
                if rough.is_file() and not shown:
                    print(rough, flush=True)
                part = target.with_suffix(".part")
                try:
                    if not make(kind, clip, seconds, part, False, back):
                        return
                    part.replace(target)
                finally:
                    part.unlink(missing_ok=True)
            room = KEEP
            for old in sorted([*CACHE.glob("*.mp4"), *CACHE.glob("*-opening-*.png")], key=lambda p: p.stat().st_mtime, reverse=True):
                room -= old.stat().st_size
                if room < 0 and old != target and not old.name.startswith(name):
                    old.unlink()
    os.utime(target)
    print(target, flush=True)


def stop(*_):
    for job in list(jobs):
        job.kill()
    os._exit(1)


def main():
    signal.signal(signal.SIGTERM, stop)
    asked = re.fullmatch(r"([1-9][0-9])(back)?", sys.argv[1])
    if not asked:
        return
    CACHE.mkdir(parents=True, exist_ok=True)
    for wallpaper in sys.argv[2:]:
        try:
            prepare(Path(wallpaper), int(asked[1]), bool(asked[2]))
        except (OSError, ValueError, LookupError, subprocess.SubprocessError) as error:
            print(error, file=sys.stderr)


main()
