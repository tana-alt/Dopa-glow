"""dopa-glow のデモ GIF を作る。

本物の zsh と dopa-glow を疑似端末で動かしてコマンドを自動で打ち、
出力されたエスケープシーケンスを小さな端末エミュレータで描いて GIF にする。

使い方（リポジトリのルートで）:
    python3 scripts/record-demo.py docs/demo-fg.gif                       # 文字が光る（既定）
    DOPA_GLOW_TARGET=bg python3 scripts/record-demo.py docs/demo.gif      # 背景が光る

必要なもの: zsh, Python 3, Pillow (pip install pillow)
フォントは DEMO_FONT で指定できる（既定: macOS の Menlo / Linux の DejaVu Sans Mono）。
"""
import codecs, fcntl, os, pty, re, select, struct, sys, termios, time, tempfile
from PIL import Image, ImageDraw, ImageFont

ROWS, COLS = 22, 78
CW, CH = 10, 20                 # cell size in px
BASE_BG = (0x1e, 0x1e, 0x1e)
BASE_FG = (0xd4, 0xd4, 0xd4)
FONTS = [os.environ.get("DEMO_FONT", ""), "/System/Library/Fonts/Menlo.ttc",
         "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"]
ANSI = [(0, 0, 0), (205, 49, 49), (13, 188, 121), (229, 229, 16), (36, 114, 200),
        (188, 63, 188), (17, 168, 205), (229, 229, 229)]

SCRIPT = [  # (command, pause after prompt returns)
    ("echo 'hello, dopamine'", 0.9),
    ("ls /", 0.9),
    ("mkdir -p demo && cd demo", 0.7),
    ("echo 'print(42)' > app.py", 0.7),
    ("python3 app.py", 1.4),
    ("echo 'tests passed'", 1.4),
    ("echo 'deployed'", 1.6),
    ("cat missing.txt", 2.0),
]


# ---------------------------------------------------------------- terminal emulator
class Term:
    def __init__(self):
        self.main = self.blank()
        self.alt = self.blank()
        self.buf = self.main
        self.y = self.x = 0
        self.saved = (0, 0)
        self.fg = None
        self.bg = None
        self.default_bg = BASE_BG
        self.default_fg = BASE_FG
        self.cursor_on = True
        self.dec = codecs.getincrementaldecoder("utf-8")("replace")
        self.state = "text"
        self.seq = ""

    def blank(self):
        return [[(" ", None, None) for _ in range(COLS)] for _ in range(ROWS)]

    def put(self, ch):
        if self.x >= COLS:
            self.x = 0
            self.lf()
        self.buf[self.y][self.x] = (ch, self.fg, self.bg)
        self.x += 1

    def lf(self):
        if self.y == ROWS - 1:
            self.buf.pop(0)
            self.buf.append([(" ", None, None) for _ in range(COLS)])
        else:
            self.y += 1

    def feed(self, data):
        for ch in self.dec.decode(data):
            self.step(ch)

    def step(self, ch):
        if self.state == "text":
            if ch == "\x1b":
                self.state, self.seq = "esc", ""
            elif ch == "\r":
                self.x = 0
            elif ch == "\n":
                self.lf()
            elif ch == "\t":
                self.x = min(COLS - 1, (self.x // 8 + 1) * 8)
            elif ch == "\b":
                self.x = max(0, self.x - 1)
            elif ch == "\a" or ch < " ":
                pass
            else:
                self.put(ch)
        elif self.state == "esc":
            if ch == "[":
                self.state = "csi"
            elif ch == "]":
                self.state = "osc"
            elif ch == "7":
                self.saved = (self.y, self.x); self.state = "text"
            elif ch == "8":
                self.y, self.x = self.saved; self.state = "text"
            else:
                self.state = "text"
        elif self.state == "csi":
            if "@" <= ch <= "~":
                self.csi(self.seq, ch); self.state = "text"
            else:
                self.seq += ch
        elif self.state == "osc":
            if ch == "\a":
                self.osc(self.seq); self.state = "text"
            elif ch == "\x1b":
                self.state = "osc_esc"
            else:
                self.seq += ch
        elif self.state == "osc_esc":
            self.osc(self.seq); self.state = "text"

    def osc(self, s):
        # OSC 11 = 既定の背景色, OSC 10 = 既定の文字色, 111/110 = 既定に戻す
        num, _, val = s.partition(";")
        if num in ("10", "11") and val != "?":
            if val.startswith("#"):
                color = tuple(int(val[i:i + 2], 16) for i in (1, 3, 5))
            elif val.startswith("rgb:"):
                color = tuple(int(p[:2], 16) for p in val[4:].split("/"))
            else:
                return
            if num == "11": self.default_bg = color
            else: self.default_fg = color
        elif num == "111":
            self.default_bg = BASE_BG
        elif num == "110":
            self.default_fg = BASE_FG

    def csi(self, p, f):
        priv = p.startswith("?")
        nums = [int(n) if n.isdigit() else 0 for n in p.lstrip("?").split(";")] if p.lstrip("?") else []
        n = nums[0] if nums and nums[0] else 1
        if priv:
            if f in "hl":
                on = f == "h"
                for m in nums:
                    if m == 1049:
                        if on:
                            self.saved = (self.y, self.x); self.alt = self.blank(); self.buf = self.alt
                        else:
                            self.buf = self.main; self.y, self.x = self.saved
                    elif m == 25:
                        self.cursor_on = on
            return
        if f == "H":
            self.y = min(ROWS, max(1, nums[0] if nums and nums[0] else 1)) - 1
            self.x = min(COLS, max(1, nums[1] if len(nums) > 1 and nums[1] else 1)) - 1
        elif f == "A": self.y = max(0, self.y - n)
        elif f == "B": self.y = min(ROWS - 1, self.y + n)
        elif f == "C": self.x = min(COLS - 1, self.x + n)
        elif f == "D": self.x = max(0, self.x - n)
        elif f == "G": self.x = min(COLS, n) - 1
        elif f == "J":
            mode = nums[0] if nums else 0
            if mode == 2:
                for row in range(ROWS): self.buf[row] = [(" ", None, self.bg) for _ in range(COLS)]
            elif mode == 0:
                self.erase_line(0)
                for row in range(self.y + 1, ROWS): self.buf[row] = [(" ", None, self.bg) for _ in range(COLS)]
        elif f == "K":
            self.erase_line(nums[0] if nums else 0)
        elif f == "m":
            self.sgr(nums or [0])

    def erase_line(self, mode):
        rng = range(self.x, COLS) if mode == 0 else range(0, self.x + 1) if mode == 1 else range(COLS)
        for i in rng:
            self.buf[self.y][i] = (" ", None, self.bg)

    def sgr(self, nums):
        i = 0
        while i < len(nums):
            v = nums[i]
            if v == 0: self.fg = self.bg = None
            elif 30 <= v <= 37: self.fg = ANSI[v - 30]
            elif 90 <= v <= 97: self.fg = ANSI[v - 90]
            elif v == 39: self.fg = None
            elif v == 49: self.bg = None
            elif 40 <= v <= 47: self.bg = ANSI[v - 40]
            elif v in (38, 48) and i + 4 < len(nums) + 0 and nums[i + 1] == 2:
                c = tuple(nums[i + 2:i + 5])
                if v == 38: self.fg = c
                else: self.bg = c
                i += 4
            elif v in (38, 48) and i + 2 < len(nums) and nums[i + 1] == 5:
                i += 2
            i += 1

    def snapshot(self):
        return ([row[:] for row in self.buf], self.default_bg, self.default_fg, (self.y, self.x) if self.cursor_on and self.buf is self.main else None)


# ---------------------------------------------------------------- recording
def record(repo):
    state = tempfile.mkdtemp()
    work = tempfile.mkdtemp()      # デモのコマンドはここで動かす（ファイルを作るため）
    zd = tempfile.mkdtemp()
    with open(os.path.join(zd, ".zshrc"), "w") as f:
        f.write('PS1="%F{green}❯%f "\nunsetopt PROMPT_SP\n'
                f'export DOPA_GLOW_BIN={repo}/bin/dopa-glow\nsource {repo}/shell/dopa-glow.zsh\n')
    pid, fd = pty.fork()
    if pid == 0:
        fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", ROWS, COLS, 0, 0))
        os.environ.update(ZDOTDIR=zd, XDG_CACHE_HOME=state, TERM="xterm-256color")
        os.chdir(work)
        os.execvp("zsh", ["zsh", "-i"])

    live = Term()
    events = []
    t0 = time.time()
    script = list(SCRIPT)
    typing, pending_pause, last_out = None, 1.0, time.time()
    while True:
        r, _, _ = select.select([fd], [], [], 0.01)
        now = time.time()
        if r:
            try:
                b = os.read(fd, 65536)
            except OSError:
                break
            if not b:
                break
            events.append((now - t0, b))
            live.feed(b)
            # 背景色・文字色の書き換えだけの出力は「画面が動いた」とみなさない（光り続けると打ち始められないため）
            if re.sub(rb"\x1b\]1[01];[^\x07]*\x07", b"", b):
                last_out = now
            if b"\x1b[6n" in b:
                os.write(fd, f"\x1b[{live.y + 1};{live.x + 1}R".encode())
            if b"\x1b]11;?" in b:
                os.write(fd, b"\x1b]11;rgb:1e1e/1e1e/1e1e\x07")
            if b"\x1b]10;?" in b:
                os.write(fd, b"\x1b]10;rgb:d4d4/d4d4/d4d4\x07")
            continue
        if typing is None and now - last_out > pending_pause:
            if not script:
                os.write(fd, b"exit\r")
                time.sleep(0.5)
                break
            cmd, pending_pause = script.pop(0)
            typing = list(cmd) + ["\r"]
        if typing:
            os.write(fd, typing.pop(0).encode())
            time.sleep(0.07)
            if not typing:
                typing, last_out = None, time.time()
    return events


# ---------------------------------------------------------------- rendering
def render(events, out):
    font = ImageFont.truetype(next(f for f in FONTS if f and os.path.exists(f)), 16)
    term = Term()
    end = events[-1][0]
    # sample every 50ms, plus right after each ripple frame (ESC[?2026l)
    times = [i * 0.05 for i in range(int(end / 0.05) + 1)] + [end + 0.01]
    for t, b in events:
        if b"\x1b[?2026l" in b:
            times.append(t + 0.0001)
    times = sorted(times)
    frames, durations, ei = [], [], 0
    pad = 16
    W, H = COLS * CW + pad * 2, ROWS * CH + pad * 2
    for idx, t in enumerate(times):
        while ei < len(events) and events[ei][0] <= t:
            term.feed(events[ei][1]); ei += 1
        cells, dbg, dfg, cur = term.snapshot()
        img = Image.new("RGB", (W, H), dbg)
        d = ImageDraw.Draw(img)
        for y, row in enumerate(cells):
            for x, (ch, fg, bg) in enumerate(row):
                px, py = pad + x * CW, pad + y * CH
                if bg is not None:
                    d.rectangle([px, py, px + CW - 1, py + CH - 1], fill=bg)
                if ch != " ":
                    d.text((px, py + 1), ch, font=font, fill=fg or dfg)
        if cur:
            cy, cx = cur
            d.rectangle([pad + cx * CW, pad + cy * CH, pad + cx * CW + CW - 1, pad + cy * CH + CH - 1], fill=dfg)
        nxt = times[idx + 1] if idx + 1 < len(times) else t + 1.5
        dur = max(20, int(round((nxt - t) * 100)) * 10)
        if frames and durations and img.tobytes() == frames[-1].tobytes():
            durations[-1] += dur
            continue
        frames.append(img); durations.append(dur)
    pal = [f.quantize(colors=128, method=Image.Quantize.MEDIANCUT) for f in frames]
    pal[0].save(out, save_all=True, append_images=pal[1:], duration=durations, loop=0, optimize=True, disposal=1)
    return len(frames), sum(durations) / 1000


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python3 scripts/record-demo.py <out.gif>")
    out = os.path.abspath(sys.argv[1])
    repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ev = record(repo)
    n, secs = render(ev, out)
    print(f"{out}: frames={n} seconds={secs:.1f} size={os.path.getsize(out) / 1e6:.2f}MB")
