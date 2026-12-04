"""接字斩妖 / 仓颉 自动试玩。

    pip install playwright && python -m playwright install chromium
    python tests/playtest.py            # 冒烟 + 截图 + 每档机器人各 12 局
    python tests/playtest.py --games 40 # 局数多一点，数字更稳

做三件事：
1. 冒烟：两个页面能打开、能开局，没有脚本报错；字体是仓库里那份（不是系统字）
2. 截图：标题、对局、合字、压印、字卷 → tests/out/*.png
3. 机器人：用游戏自己的 bestPick()/allMoves() 当大脑，跳过画面直接跑逻辑，
   每档难度打 N 局，出 tests/out/report.md。机器人不是人，看的是「各档之间的落差」，不是绝对数。
有脚本报错或开不了局时退出码非 0，CI 会标红。
"""
import argparse, asyncio, functools, http.server, json, pathlib, sys, threading

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "tests" / "out"

def serve():
    class Q(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *a): pass
    h = functools.partial(Q, directory=str(ROOT))
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), h)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv, f"http://127.0.0.1:{srv.server_address[1]}"

# —— 斩妖机器人：盯着最先落到砚台高度的「有用」部件去接，能成字就落笔，砚满了就拂一个 ——
ZY_SIM = r"""
async ({li, games, maxSec}) => {
  cancelAnimationFrame(raf);
  AU.on = false; if (window.TTS) TTS.mode = 0;
  const res = [];
  for (let g = 0; g < games; g++) {
    start(li); cancelAnimationFrame(raf);
    const dt = 1/60; let t = 0;
    while (!G.over && t < maxSec) {
      const half = padW()/2, want = wantSet();
      let best = null, bestT = 1e9;
      for (const tl of G.tiles) {
        if (tl.up || tl.y > G.catchY + 10) continue;
        const eta = (G.catchY - tl.y) / Math.max(30, tl.vy || 60);
        const pen = want.size && !want.has(tl.p) ? 3 : 0;
        if (eta + pen < bestT) { bestT = eta + pen; best = tl; }
      }
      let tx = best ? best.x : W/2;
      for (const s of G.shas) {                       /* 煞弹压顶就躲 */
        if (s.y < G.catchY && G.catchY - s.y < 140 && Math.abs(s.x - tx) < half + 14)
          tx = s.x < W/2 ? Math.min(W - half - 4, s.x + half + 40) : Math.max(half + 4, s.x - half - 40);
      }
      G.drag = tx;
      if (bestPick()) cast();
      else if (G.tray.length >= G.traySize) wipe();
      step(dt); t += dt;
    }
    res.push({win: G.win ? 1 : 0, sec: Math.round(t), hp: Math.round(G.hp), made: G.made.length,
              wrongs: G.wrongs || 0, timeout: G.over ? 0 : 1});
  }
  return res;
}
"""

# —— 仓颉机器人：每一步想 thinkSec 秒，挑能一次消最多的那步走；没步可走就洗牌 ——
CJ_SIM = r"""
async ({lv, games, thinkSec, maxMoves}) => {
  const st = window.setTimeout; window.setTimeout = (f) => { f(); return 0; };
  const res = [];
  try {
    for (let g = 0; g < games; g++) {
      newGame(lv); cancelAnimationFrame(raf);
      let moves = 0, sec = 0;
      while (!G.over && moves < maxMoves) {
        G.riseT += thinkSec; sec += thinkSec;
        G.riseEvery = Math.max(7, G.L.rise - G.score/1400);
        while (G.riseT >= G.riseEvery && !G.over) { G.riseT -= G.riseEvery; riseRow(); }
        if (G.over) break;
        const ms = allMoves();
        if (!ms.length) { if (G.shuf > 0) shuffle(); continue; }
        ms.sort((a, b) => b.got.length - a.got.length);
        swap(ms[0].a, ms[0].b); moves++;
      }
      res.push({moves, min: +(sec/60).toFixed(1), score: G.score, made: G.made.length, cap: G.over ? 0 : 1});
    }
  } finally { window.setTimeout = st; }
  return res;
}
"""

def summarize(rows, keys):
    n = len(rows); out = {"n": n}
    for k in keys:
        v = sorted(r[k] for r in rows)
        out[k] = {"mean": round(sum(v)/n, 3), "median": v[n//2]}
    return out

async def main(a):
    from playwright.async_api import async_playwright
    OUT.mkdir(parents=True, exist_ok=True)
    srv, base = serve()
    errs, report = [], {}
    async with async_playwright() as p:
        br = await p.chromium.launch()
        pg = await br.new_page(viewport={"width": 390, "height": 844}, device_scale_factor=2)
        pg.on("pageerror", lambda e: errs.append(f"[{pg.url}] {e}"))
        pg.on("requestfailed", lambda r: "/fonts/" in r.url and errs.append(f"字体没加载到 {r.url}"))

        # 斩妖
        await pg.goto(base + "/"); await pg.wait_for_timeout(1200)
        await pg.screenshot(path=OUT / "zy-title.png")
        ok = await pg.evaluate('document.fonts.check(\'900 20px "Noto Serif SC"\', "河")')
        if not ok: errs.append("粗宋没生效（Noto Serif SC 没从 fonts/ 加载）")
        await pg.evaluate("start(0)"); await pg.wait_for_timeout(1500)
        await pg.screenshot(path=OUT / "zy-battle.png")
        await pg.evaluate("""()=>{G.merges=[{x:W/2,y:G.catchY-78,c:'河',el:'水',parts:['氵','可'],
                              t:550,dur:1000,stamped:1,seed:3.3,word:false}]}""")
        await pg.wait_for_timeout(150); await pg.screenshot(path=OUT / "zy-merge.png")
        zy = {}
        for li in range(5):
            rows = await pg.evaluate(ZY_SIM, {"li": li, "games": a.games, "maxSec": 600})
            zy[li] = summarize(rows, ["win", "sec", "hp", "made", "wrongs", "timeout"])
        report["斩妖"] = zy

        # 仓颉
        await pg.goto(base + "/pin/"); await pg.wait_for_timeout(1000)
        await pg.screenshot(path=OUT / "cj-title.png")
        await pg.evaluate("newGame(0)"); await pg.wait_for_timeout(800)
        await pg.screenshot(path=OUT / "cj-board.png")
        await pg.evaluate("""()=>{const o=ALL2.find(x=>x.c==='河')||ALL2[0]; G.made.push(o.c);
                              showFly({a:{x:1,y:2},b:{x:2,y:2},o},'新字')}""")
        await pg.wait_for_timeout(320); await pg.screenshot(path=OUT / "cj-print.png")
        await pg.evaluate("scrollView()"); await pg.wait_for_timeout(300)
        await pg.screenshot(path=OUT / "cj-scroll.png")
        cj = {}
        for lv in range(5):
            rows = await pg.evaluate(CJ_SIM, {"lv": lv, "games": a.games, "thinkSec": a.think, "maxMoves": 400})
            cj[lv] = summarize(rows, ["moves", "min", "score", "made", "cap"])
        report["仓颉"] = cj
        await br.close()
    srv.shutdown()

    names = ["蒙学", "童试", "乡试", "会试", "殿试"]
    md = [f"# 自动试玩报告\n\n每档 {a.games} 局。机器人不是人：看各档之间的落差，别看绝对数。\n",
          "## 斩妖（贪心接字机器人）\n", "| 难度 | 胜率 | 用时中位(秒) | 剩血均值 | 成字均值 | 讹字均值 | 超时局占比 |",
          "|---|---|---|---|---|---|---|"]
    for li, s in report["斩妖"].items():
        md.append(f"| {names[int(li)]} | {s['win']['mean']*100:.0f}% | {s['sec']['median']} | {s['hp']['mean']:.1f} | "
                  f"{s['made']['mean']:.1f} | {s['wrongs']['mean']:.1f} | {s['timeout']['mean']*100:.0f}% |")
    md += [f"\n## 仓颉（每步想 {a.think} 秒、挑消得最多那步）\n",
           "| 难度 | 撑住步数中位 | 撑住分钟中位 | 得分均值 | 拼字均值 | 打满 400 步占比 |", "|---|---|---|---|---|---|"]
    for lv, s in report["仓颉"].items():
        md.append(f"| {names[int(lv)]} | {s['moves']['median']} | {s['min']['median']} | {s['score']['mean']:.0f} | "
                  f"{s['made']['mean']:.1f} | {s['cap']['mean']*100:.0f}% |")
    md.append("\n## 问题\n\n" + ("\n".join(f"- {e}" for e in errs) if errs else "没有脚本报错。"))
    (OUT / "report.md").write_text("\n".join(md) + "\n", "utf-8")
    (OUT / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=1), "utf-8")
    print("\n".join(md))
    return 1 if errs else 0

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--games", type=int, default=12)
    ap.add_argument("--think", type=float, default=2.5, help="仓颉机器人每步耗时（秒）")
    sys.exit(asyncio.run(main(ap.parse_args())))
