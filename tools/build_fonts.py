"""重新生成 fonts/ 里的两个子集字体。

什么时候要跑：字表或界面文案加了新字之后（不跑也能玩，新字会退回系统宋体）。

    git clone --depth 1 --filter=blob:none --sparse https://github.com/google/fonts.git /tmp/gfonts
    git -C /tmp/gfonts sparse-checkout set ofl/notoserifsc ofl/mashanzheng
    pip install fonttools brotli
    python tools/build_fonts.py /tmp/gfonts

跑完记得：文件名里的版本号 +1（v1 → v2），同步改 index.html、pin/index.html、sw.js 里的引用，
否则老玩家的 service worker 会一直用缓存里的旧字体。
"""
import re, subprocess, sys, tempfile, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SERVED = ["index.html", "pin/index.html", "manifest.webmanifest"]
VER = "v1"

def chars_all():
    cs = set(chr(i) for i in range(0x20, 0x7f))
    cs |= set("āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜüĀÁǍÀĒÉĚÈĪÍǏÌŌÓǑÒŪÚǓÙǕǗǙǛÜ"
              "，。、；：？！“”‘’（）《》〈〉【】—…·－～　「」『』%×÷→←↑↓★☆○●◎△▲")
    for f in SERVED:
        cs |= {c for c in (ROOT / f).read_text("utf-8") if ord(c) > 0x7e}
    return cs

def chars_brush():
    """毛笔体只给标题、关卡名、印章、结算大字用。"""
    t = set("成歇接字斩妖仓颉印解元冲出盘收摊")
    for f in ["index.html", "pin/index.html"]:
        s = (ROOT / f).read_text("utf-8")
        for m in re.findall(r"<h[12][^>]*>(.*?)</h[12]>", s, flags=re.S):
            t |= set(re.sub(r"<[^>]+>|&[#\w]+;", "", m))
        for m in re.findall(r"""\bn\s*:\s*["']([^"']{1,6})["']""", s):
            t |= set(m)
        t |= set("字妖散了墨尽人亡")
    return {c for c in t if ord(c) > 0x7e} | set(chr(i) for i in range(0x20, 0x7f))

def run(*a):
    print("+", " ".join(map(str, a))); subprocess.run(a, check=True)

def main(gf):
    gf = pathlib.Path(gf) / "ofl"
    out = ROOT / "fonts"; out.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        td = pathlib.Path(td)
        (td / "all.txt").write_text("".join(sorted(chars_all())), "utf-8")
        (td / "ms.txt").write_text("".join(sorted(chars_brush())), "utf-8")
        run(sys.executable, "-m", "fontTools.varLib.instancer",
            gf / "notoserifsc" / "NotoSerifSC[wght].ttf", "wght=400:900", "-o", td / "noto.ttf", "-q")
        run("pyftsubset", td / "noto.ttf", f"--text-file={td/'all.txt'}", "--flavor=woff2",
            "--layout-features=*", f"--output-file={out/f'noto-serif-sc.{VER}.woff2'}")
        run("pyftsubset", gf / "mashanzheng" / "MaShanZheng-Regular.ttf", f"--text-file={td/'ms.txt'}",
            "--flavor=woff2", f"--output-file={out/f'ma-shan-zheng.{VER}.woff2'}")
    for f in sorted(out.glob("*.woff2")):
        print(f.name, f.stat().st_size // 1024, "KB")

if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    main(sys.argv[1])
