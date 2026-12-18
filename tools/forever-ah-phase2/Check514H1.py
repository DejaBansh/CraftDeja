# SPDX-License-Identifier: MIT
"""Offline verification. Usage: python Check514H1.py candidate-root build-sha lua51"""
import hashlib, json, re, stat, subprocess, sys, zipfile
from pathlib import Path

root, commit, lua = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
name = "CraftDejaForeverAHPhaseFive"
version = "1.0.0-phase5.14H.1"
original = Path("reports/tests/forever-phase5-14h/final")
sha = lambda b: hashlib.sha256(b).hexdigest().upper()
def tree(ref):
    lines = subprocess.check_output(["git","ls-tree","-r",ref]).decode().splitlines()
    return {s.split("\t")[1]: s.split()[2] for s in lines}
def inspect(folder, ref, expected):
    raw = (folder/"PACKAGE.json").read_bytes()
    m = json.loads(raw)
    assert m["version"] == expected and m["buildCommit"] == ref
    assert m["package"] == name+"-"+expected+".zip"
    z = folder/m["package"]
    assert sha(z.read_bytes()) == m["sha256"] == Path(str(z)+".sha256").read_text().split()[0]
    assert m["interface"] == 16001 and m["liveBaseline"] == "1.0.0-phase5.14G"
    assert m["maxSends"] == 29 and m["profilesSeconds"] == [.5] and m["requiresExplicitLiveApproval"]
    assert len(m["inputGitBlobs"]) == 41
    for refspec in (ref, "HEAD" if expected==version else "86d9eac1fcd7c5012a70a3979568a9b2dfba6726"):
        t = tree(refspec)
        assert all(t.get(p)==v for p,v in m["inputGitBlobs"].items())
    dest = folder/"exact"
    with zipfile.ZipFile(z) as ar:
        paths = ar.namelist()
        assert len(paths)==len(set(p.lower() for p in paths))==29 and set(paths)==set(m["files"])
        for i in ar.infolist():
            k = i.filename
            assert k==i.orig_filename and re.fullmatch(name+r"/[a-zA-Z0-9_-]+\.(lua|txt|toc)",k)
            assert not re.fullmatch(r"(?i)(aux|prn|con|nul|com\d|lpt\d)\..+",Path(k).name)
            assert stat.S_IFMT(i.external_attr>>16) in (0,stat.S_IFREG) and not i.external_attr & 0x410
            data = ar.read(i)
            assert sha(data)==m["files"][k]
            assert not any(w in data for w in (b"__wl.prof",b"__wl.perf",b"__wl.mon",b"C:\\Users\\"))
        toc = ar.read(name+"/"+name+".toc").decode("utf-8-sig").splitlines()
        assert "## Version: "+expected in toc and "## Interface: 16001" in toc
        assert [x for x in toc if "SavedVariables" in x]==["## SavedVariables: CraftDejaForeverAHPhaseFivePrices, CraftDejaForeverAHPhaseFiveTests, CraftDejaForeverAHObservations"]
        mods = [x for x in toc if x.endswith(".lua")]
        assert len(mods)==26 and set(mods)=={Path(p).name for p in paths if p.endswith(".lua")}
        if expected==version and not dest.exists():
            dest.mkdir()
            ar.extractall(dest)
        assert sorted(k.relative_to(dest).as_posix() for k in dest.rglob("*") if k.is_file())==sorted(paths)
        for k in paths:
            assert sha((dest/k).read_bytes())==m["files"][k]
        for x in mods:
            subprocess.run([lua,"-e","assert(loadfile([["+str(dest/name/x)+"]]))"],check=True)
    print(expected,sha(raw),m["sha256"],"41 inputs / 29 files / 26 Lua")
    return m, mods

old,order = inspect(original,"1c52c0a18d99692d4cdb0f9c5afd32ace414b64b","1.0.0-phase5.14H")
assert sha((original/"PACKAGE.json").read_bytes())=="4AABD4695B95069B8BC9C64F7C7F7F432419CE55C1C6F16B90DDBB62CDB99F43"
assert old["sha256"]=="518241A02B34C737796F182D6FEEB0AE2BC64B6CF7E52EC2427F72A8FD1A0D7E"
for sub in ("final","repro"):
    m,mods = inspect(root/sub,commit,version)
    assert order==mods and set(old["files"])==set(m["files"])
    assert m["supportedBuilds"]==[71346,71427,71542] and m["clientBuild"]==71542
    assert m["targetMaxSends"]==0 and m["targetProject"]==18
    expected = {"71346":["market","transport"],"71427":["market","transport","vendor","trainer","value","attempt"],
                "71542":["market","vendor","trainer","value","attempt"]}
    assert m["buildFeatures"]==expected
    checks = ['local a={}; WOW_PROJECT_CAMELOT=18; WOW_PROJECT_ID=18; assert(loadfile("Market.lua"))("Model",a)']
    for b in [*expected,"71543","71345"]:
        checks.append('GetBuildInfo=function()return "1.60.1","'+b+'","",16001 end')
        for k in expected["71427"]+["other"]:
            checks.append('assert((not not a.clientBuild("'+k+'"))=='+str(k in expected.get(b,[])).lower()+')')
    subprocess.run([lua,"-"],input="\n".join(checks).encode(),cwd=root/sub/"exact"/name,check=True)
for path in ["PACKAGE.json",m["package"]]:
    assert (root/"final"/path).read_bytes()==(root/"repro"/path).read_bytes()
print("PASS byte equality, feature matrix, order, SV and hashes")
