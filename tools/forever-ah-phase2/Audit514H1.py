# SPDX-License-Identifier: MIT
"""Read only local Blizzard UI extracts and public source inputs. Emit hashes, not Blizzard code."""
from pathlib import Path
import hashlib, sys, re, json, collections
old,new,out=map(Path,sys.argv[1:4])
for folder,build in [(old,"71427"),(new,"71542")]:
    assert folder.parents[1].name=="camelot-installed-1.60.1."+build
    assert (folder.parents[1]/".wowlua-complete").exists()
api="Blizzard_APIDocumentationGenerated/"
def hashes(p):
    return {f.relative_to(p).as_posix():hashlib.sha256(f.read_bytes()).hexdigest() for f in p.rglob("*.lua")}
a,b=hashes(old),hashes(new)
diff=[f for f in sorted(set(a)|set(b)) if a.get(f)!=b.get(f)]
print(len(a),len(b),sum(k.startswith(api) for k in a),diff)
assert set(diff)=={"Blizzard_SettingsDefinitions_Shared/Languages.lua","Blizzard_SharedXML/Camelot/InterfaceUtilOverrides.lua"}
sources=[api+x+"Documentation.lua" for x in "Build Client Locale GameRules Connection Unit Item MerchantFrame Trainer TradeSkillUI TradeSkillUITypes PlayerScript SkillInfo CurrencyInfo Container SystemTime Os AuctionHouse".split()]
sources+=["Blizzard_ProjectConstants/Camelot/ProjectConstants.lua","Blizzard_TrainerUI/Mainline/Blizzard_TrainerUI.lua",
"Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua","Blizzard_UIPanels_Game/Vanilla/MerchantFrame.lua",
"Blizzard_ProfessionsTemplates/Blizzard_Professions.lua","Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua"]
for x in sources:assert a[x]==b[x]
lines=["Pfad ab Interface/AddOns\tSHA256 71427\tSHA256 71542"]
for k in sorted(sources+diff):lines.append("\t".join([k,a.get(k,"-"),b.get(k,"-")]))
(out/"API_HASHES.tsv").write_text("\n".join(lines)+"\n",encoding="utf8")
for k in (a,b):
    facts="\n".join(f+" "+k[f] for f in sorted(k) if f.startswith(api))
    print("API index SHA256",hashlib.sha256(facts.encode()).hexdigest())
m=json.loads(Path("reports/tests/forever-phase5-14h/final/PACKAGE.json").read_bytes())
files=set(map(Path,m["inputGitBlobs"]))
d=Path("tools/forever-ah-phase2")
files.update(p for p in d.rglob("*") if p.suffix.lower() in {".lua",".ps1",".py",".patch",".toc"})
files.update([Path("CraftDeja-Testbericht-exportieren.cmd"),Path("tools/ForeverAHAdapter.lua"),Path("tools/NativeAHQueue.lua")])
hits=["Datei\tZeile\tArt\tMerkmale"]
for p in sorted(files):
    for i,line in enumerate(p.read_text(encoding="utf-8-sig").splitlines(),1):
        m=re.findall(r"(?i)\b(?:71[345]\d\d|16001|1\.60\.1|GetBuildInfo|WOW_PROJECT_\w+|clientBuild|supportedBuilds|BuildCommit|liveBaseline|interface|version|build|[.]build)\b|phase5[.%]+14\w*",line)
        if not m:continue
        if p.name.startswith(("Audit","Verify","Check","Test","Load","Measure","Compare","Economic")):c="Test"
        elif p.name.startswith(("Build","Export")):c="Paket/Export"
        elif line.lstrip().startswith(("--","#")):c="Historie/Kommentar"
        elif "clientBuild" in line or "WOW_PROJECT" in line or p.name=="Market.lua" and "71" in line:c="Freigabe/Identität"
        else:c="Herkunft/Version"
        hits.append("\t".join([str(p),str(i),c,",".join(m)]))
(out/"Suchinventar.tsv").write_text("\n".join(hits)+"\n",encoding="utf8")
print("search",len(files),collections.Counter(x.split("\t")[2] for x in hits[1:]))
