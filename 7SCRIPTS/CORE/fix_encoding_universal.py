#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
fix_encoding_universal.py – UTF-8 repair for 3SRC / 4LIOD
v1.17 – Final edition: fixes French accents, Polish letters, and sentinel emojis
"""

import sys, shutil, difflib, json, re
from pathlib import Path
from datetime import datetime

# ---------------------------------------------------------------------
# Color handling
# ---------------------------------------------------------------------
USE_COLOR = "--no-color" not in sys.argv
def color(t,c): return f"\033[{c}m{t}\033[0m" if USE_COLOR else t
RED, GREEN, YELLOW, CYAN, GRAY = (
    lambda t: color(t,"91"),
    lambda t: color(t,"92"),
    lambda t: color(t,"93"),
    lambda t: color(t,"96"),
    lambda t: color(t,"90"),
)

# ---------------------------------------------------------------------
# Replacement tables
# ---------------------------------------------------------------------
MAX_FILE_SIZE = 1_000_000  # 1 MiB

# --- French + Polish accents (lower + upper)
REPLACEMENTS = {
    # lower
    "Ã´":"ô","Ã—":"à","Ã\xa0": "à","Ã€": "À","Ã¢": "â","Ãª": "ê","Ã ": "à","Ã ":"à","Ã¡":"á","Ã¢":"â","Ã¤":"ä","Ã§":"ç","Ã©":"é","Ã¨":"è",
    "Ãê":"ê","Ãë":"ë","Ãî":"î","Ãï":"ï","Ãô":"ô","Ãö":"ö","Ãù":"ù",
    "Ãû":"û","Ãü":"ü","Ãÿ":"ÿ","Ã±":"ñ",
    # upper
    "Ã€":"À","Ã‚":"Â","Ã„":"Ä","ÃÇ":"Ç","ÃÉ":"É","ÃÈ":"È","ÃÊ":"Ê","ÃË":"Ë",
    "ÃÎ":"Î","ÃÏ":"Ï","ÃÔ":"Ô","ÃÖ":"Ö","ÃÙ":"Ù","ÃÛ":"Û","ÃÜ":"Ü",
    "Ã�":"Ï","Ã�":"Í","ÃŒ":"Ì","ÃŠ":"Ê","Ã“":"Ó","Ã”":"Ô","Ã’":"Ò",
    "Ãš":"Ú","Ã‡":"Ç","Å’":"Œ","Å’":"Œ",
    # explicit variants from check.txt
    "Ã ": "à", "Ã‰ ": "É ", "Ã‰":"É","ÃŠ":"Ê","ÃŠ ":"Ê ","Ã‹":"Ë","Ãš":"Ú","Ã¹":"ù","Ã«":"ë",
    # Polish and central European characters
    "Å„":"ń","Å‚":"ł","Å›":"ś","Åº":"ź","Å¼":"ż",
    "Å�":"Ł","Åš":"Ś","Å¹":"Ź","Å»":"Ż",
}

# --- Punctuation and typographic characters
PUNCTUATION = {
    "â€™":"’","â€˜":"‘","â€œ":"“","â€�":"”","â€“":"–","â€”":"—",
    "â€‘":"-","â€�":"‐","â€¢":"•","â€¦":"…","â„¢":"™","Â ":" ",
}

# --- Sentinel + functional emoji map
SENTINEL_MAP = {
    "âš ":"⚠️","âš ":"⚠️","âš¯":"⚠️","âœ”":"✅","âœ•":"❌","âš›":"⚙️","âš™":"⚙️",
    "ðŸ”„":"🔄","ðŸ”—":"🔗","â›":"⛔","ðŸ•¯":"🕯",
    "ðŸ›":"🧱","ðŸ¤":"🛡","ðŸ§":"🧰","ðŸ‘‹":"🧭",
    "ðŸš€":"🚀","ðŸš¨":"🚨","ðŸ’¡":"💡",
}

# --- Protected zones (avoid modifying escape codes or vars)
PROTECTED_RE = re.compile(
    r"\x1b\[[0-9;]*m|\\033\[[0-9;]*m|\\e\[[0-9;]*m|"
    r"\$\{[^}]+\}|\$[A-Za-z_][A-Za-z0-9_]*|\$\(\s*tput[^)]*\)|\{[A-Z]{2,}\}"
)

# ---------------------------------------------------------------------
# Core conversion logic
# ---------------------------------------------------------------------
def heuristic_reencode(t:str)->str:
    for enc in ("latin-1","utf-8"):
        try: return t.encode(enc,"surrogateescape").decode("utf-8")
        except Exception: continue
    return t

def _apply(seg:str)->str:
    # Apply sequential dictionaries
    for m in (REPLACEMENTS,PUNCTUATION,SENTINEL_MAP):
        for b,g in m.items():
            seg = seg.replace(b,g)
    # Normalize stray fragments like 🧰ª → 🧰
    seg = re.sub(r"🧰[ª¹¬®¿µ]", "🧰", seg)
    # Catch remaining double-encoded “Ãx” or “Åx”
    seg = re.sub(r"Ã([A-Za-z])", lambda m: REPLACEMENTS.get(m.group(0), m.group(0)), seg)
    seg = re.sub(r"Å(.)", lambda m: REPLACEMENTS.get(m.group(0), f"Å{m.group(1)}"), seg)
    seg = re.sub(r"(?<=\w)\u00A0(?=\w)", " ", seg)
    return seg

def dictionary_fix_protected(txt:str)->str:
    out=[]; idx=0
    for m in PROTECTED_RE.finditer(txt):
        s,e=m.span()
        out.append(_apply(txt[idx:s]))
        out.append(txt[s:e])
        idx=e
    out.append(_apply(txt[idx:]))
    return "".join(out)

def fix_encoding(t:str)->str:
    return dictionary_fix_protected(heuristic_reencode(t))

# ---------------------------------------------------------------------
# Diff display
# ---------------------------------------------------------------------
def show_diff(old,new,path,full=False):
    if full:
        diff=difflib.unified_diff(
            old.splitlines(),new.splitlines(),
            fromfile=f"{path} (old)",tofile=f"{path} (fixed)",lineterm=""
        )
        print("\n".join(diff)); print("="*70)
    else:
        print(f"\n{YELLOW('[DIFF]')} {path}")
        for l in difflib.ndiff(old.splitlines(),new.splitlines()):
            if l.startswith("- "): print(RED(l))
            elif l.startswith("+ "): print(GREEN(l))
        print("="*60)

# ---------------------------------------------------------------------
# Rollback (preserve timestamps)
# ---------------------------------------------------------------------
def rollback_from_backup(backup:Path,root:Path):
    for src in backup.rglob("*"):
        if src.is_file():
            rel=src.relative_to(backup); dst=root/rel
            dst.parent.mkdir(parents=True,exist_ok=True)
            shutil.copy2(src,dst); shutil.copystat(src,dst)
            print(f"{YELLOW('[ROLLBACK]')} {dst}")
    print(f"{GREEN('[ROLLBACK]')} All files restored from {backup}")

# ---------------------------------------------------------------------
# File processing
# ---------------------------------------------------------------------
def process_file(f,root,backup,dry=False,full=False):
    try:
        before=f.stat().st_size
        raw=f.read_text(encoding="utf-8",errors="replace")
        fixed=fix_encoding(raw)
        if raw==fixed: return None
        show_diff(raw,fixed,f,full)
        if dry:
            print(GRAY(f"[DRY-RUN] Would fix: {f}")); return None
        rel=f.relative_to(root); bpath=backup/rel
        bpath.parent.mkdir(parents=True,exist_ok=True); shutil.copy2(f,bpath)
        f.write_text(fixed,encoding="utf-8"); shutil.copystat(bpath,f)
        after=f.stat().st_size; delta=after-before
        print(f"{GREEN('[FIXED]')} {f} (Δ{delta:+d} bytes)")
        return {"path":str(f),"delta":delta,"before":before,"after":after}
    except Exception as e:
        print(f"{RED('[ERROR]')} {f}: {e}",file=sys.stderr); return None

# ---------------------------------------------------------------------
# Integrity report
# ---------------------------------------------------------------------
def summarize(stats,backup):
    if not stats:
        print(YELLOW("[INTEGRITY] No modified files.")); return
    total=len(stats)
    mean_delta=sum(s["delta"] for s in stats)/total
    mean_size=sum(s["before"] for s in stats)/total or 1
    ratio=mean_delta/mean_size*100
    anom=[s for s in stats if abs(s["delta"])>0.05*s["before"]]
    print(f"\n{CYAN('[INTEGRITY REPORT]')} {total} files, avg Δ{ratio:.2f}%")
    for a in anom:
        pct=100*a["delta"]/a["before"] if a["before"] else 0
        print(f" - {a['path']} Δ{a['delta']} bytes ({pct:.2f}%)")
    log=backup/".integrity_report.log"
    with open(log,"w",encoding="utf-8") as f:
        json.dump({
            "timestamp":datetime.now().isoformat(),
            "files":total,
            "avg_change_percent":ratio,
            "outliers":anom
        },f,indent=2)
    print(f"  Log → {log}")

# ---------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------
def main():
    if len(sys.argv)<2 or "--help" in sys.argv:
        print("Usage: fix_encoding_universal.py <dir> [--dry-run] [--full] [--no-color]")
        sys.exit(0)

    root=Path(sys.argv[1]).resolve()
    dry="--dry-run" in sys.argv
    full="--full" in sys.argv
    backup=None; stats=[]

    print(CYAN("[MODE] Sentinel-only emoji normalization active")+" "+GRAY("⚙️"))

    if not dry:
        backup=root/f".encoding_backups_{datetime.now():%Y%m%d_%H%M%S}"
        backup.mkdir(parents=True,exist_ok=True)
        print(CYAN("[INFO]")+" Backup dir:",backup)

    patterns=["*.3src","*.4liod","*.sh","*.md","*.txt","*.inc","*.conf"]
    total=fixed=0

    for pat in patterns:
        for f in root.rglob(pat):
            name=f.name.lower(); path=str(f).lower()
            if not f.is_file() or name.startswith('.') or ".encoding_backups_" in path: continue
            if "encoding" in name or name=="strap.md":
                print(GRAY(f"[SKIP] {f} (excluded)")); continue
            if f.stat().st_size>MAX_FILE_SIZE:
                print(GRAY(f"[SKIP] {f} (>1 MB)")); continue
            total+=1
            res=process_file(f,root,backup,dry,full)
            if res: stats.append(res); fixed+=1
            if total%50==0:
                print(CYAN(f"[PROGRESS] {total} files processed..."))

    print(CYAN(f"\n[SUMMARY]  Total {total}  Fixed {fixed}  Skipped {total-fixed}"))

    if backup and not dry:
        summarize(stats,backup)
        try:
            ans=input("🧹 Delete backup now? [y/N/r for rollback]: ").strip().lower()
            if ans=="y":
                shutil.rmtree(backup); print(GREEN("[CLEANUP] Backup deleted."))
            elif ans=="r":
                rollback_from_backup(backup,root)
            else:
                print(YELLOW(f"[KEEP] Backup preserved at {backup}"))
        except KeyboardInterrupt:
            print("\n[KEEP] Interrupted; backup preserved.")

if __name__=="__main__":
    main()
