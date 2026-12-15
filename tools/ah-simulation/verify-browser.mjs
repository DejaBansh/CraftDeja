// SPDX-License-Identifier: MIT
// Headless Edge uses the same browser, worker and routes as a manual run.
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { mkdir, writeFile } from "node:fs/promises";
import { resolve } from "node:path";

const [lua, edge, directory, mode] = process.argv.slice(2);
const expectStale = mode==="--expect-stale";
assert(lua && edge && directory,"pass Lua, Edge and a fresh output directory");
const out = resolve(directory);
await mkdir(out);
const port = 18765;
const origin = "http://127.0.0.1:" + port;
const server = spawn(process.execPath, ["tools/ah-simulation/server.mjs",lua,String(port)], {stdio:"inherit", windowsHide:true});
const browser = spawn(edge, ["--headless=new","--disable-gpu","--no-first-run","--no-default-browser-check",
    "--remote-debugging-port=18766","--user-data-dir="+resolve(out,"edge-profile"),"about:blank"],
    {stdio:"ignore", windowsHide:true});
const wait = (ms) => new Promise((ok)=>setTimeout(ok,ms));
async function until(fn, description) {
    for (let n=0;n<240;n++) {
        const value=await fn();
        if (value) return value;
        await wait(50);
    }
    throw new Error(description);
}
let ws;
try {
    const endpoint=await until(async()=>{
        try {
            const pages=await (await fetch("http://127.0.0.1:18766/json/list")).json();
            return pages.find((page)=>page.type==="page")?.webSocketDebuggerUrl;
        } catch { return undefined; }
    },"Edge DevTools did not start");
    await until(async()=>{try{return (await fetch(origin)).ok}catch{return false}},"simulator did not start");
    ws=new WebSocket(endpoint);
    await new Promise((ok, reject)=>{ws.addEventListener("open",ok,{once:true});ws.addEventListener("error",reject,{once:true});});
    const pending=new Map();
    const calls=[];
    const loaded=new Set();
    let next=0;
    ws.addEventListener("message",({data})=>{
        const packet=JSON.parse(data);
        if (packet.method==="Network.loadingFinished") loaded.add(packet.params.requestId);
        if (packet.method==="Network.requestWillBeSent" && packet.params.request.url.includes("/api/")) {
            calls.push(packet.params.request.url.split("/").at(-1));
        }
        if (packet.id && pending.has(packet.id)) {
            const {ok,error}=pending.get(packet.id);
            pending.delete(packet.id);
            if (packet.error) error(new Error(packet.error.message)); else ok(packet.result);
        }
    });
    const send=(method,params={})=>new Promise((ok,error)=>{
        const id=++next;
        pending.set(id,{ok,error});ws.send(JSON.stringify({id,method,params}));
    });
    const evaluate=async(expression)=>{
        const result=await send("Runtime.evaluate",{expression,returnByValue:true,awaitPromise:true});
        if(result.exceptionDetails) throw new Error(result.exceptionDetails.exception?.description || expression);
        return result.result.value;
    };
    const click=(selector)=>evaluate("document.querySelector("+JSON.stringify(selector)+").click()");
    const set=(selector,value,event="input")=>evaluate("(()=>{const e=document.querySelector("+JSON.stringify(selector)+
        ");e.value="+JSON.stringify(value)+";e.dispatchEvent(new Event("+JSON.stringify(event)+",{bubbles:true}))})()");
    const text=(selector)=>evaluate("document.querySelector("+JSON.stringify(selector)+")?.textContent");
    const has=(selector,match)=>until(async()=>String(await text(selector)).includes(match),selector+" lacks "+match);
    const shot=async(name)=>{
        const data=(await send("Page.captureScreenshot",{format:"png",captureBeyondViewport:false})).data;
        await writeFile(resolve(out,name),Buffer.from(data,"base64"));
    };
    await send("Network.enable");
    await send("Emulation.setDeviceMetricsOverride",{width:1440,height:1040,deviceScaleFactor:1,mobile:false});
    await send("Page.navigate",{url:origin});
    await has("#progress-text","Bereit");
    await set("#profession","197","change");
    await click("#start");
    await has("#progress-text","Scan abgeschlossen");
    await has("#recipes","Braune Leinenweste");
    const listCount=()=>calls.filter((call)=>call==="list").length;
    const orderCount=()=>calls.filter((call)=>call==="order").length;
    const listBefore=listCount();
    await set("#min-profit","20");await set("#min-margin","15");await set("#max-capital","120");
    await has("#recipes","Leinenstiefel");
    await has("#page","2 Rezepte");
    assert.equal(listCount(),listBefore);
    await evaluate('window.reviewTailoringButton=document.querySelector("[data-recipe=\\"2385\\"]"); true');
    await click('[data-recipe="2385"]');await click('[data-recipe="2386"]');
    await has('[data-metric="totalCost"]',"111");
    assert.equal(orderCount(),1);
    await set('[data-qty="2385"]',"3");await set('[data-qty="2386"]',"2");
    await has('[data-metric="totalCost"]',"221");
    await has('[data-metric="totalCapital"]',"225");
    await has('[data-metric="totalProfit"]',"249");
    assert.equal(orderCount(),2);
    await shot("simulation-de.png");
    await set("#language","en","change");
    await has("#calculation","Shared shopping list");
    await has("#selection","Brown Linen Vest");
    assert.equal(orderCount(),2);
    await shot("simulation-en.png");
    console.log("PASS Tailoring: filters, multiple selections, one debounced recalculation, German and English view");


    // Hold the real completed Tailoring response until after the profession changes.
    let held;
    ws.addEventListener("message",({data})=>{
        const packet=JSON.parse(data);
        if (packet.method==="Fetch.requestPaused") held=packet.params;
    });
    await send("Fetch.enable",{patterns:[{urlPattern:origin+"/api/list",requestStage:"Response"}]});
    await click("#start");
    await until(()=>held,"Tailoring list response was not intercepted");
    await has("#progress-text","Scan complete");
    assert.equal(held.responseStatusCode,200);
    const original=await send("Fetch.getResponseBody",{requestId:held.requestId});
    const body=original.base64Encoded ? Buffer.from(original.body,"base64").toString("utf8") : original.body;
    assert(JSON.parse(body).rows.some((row)=>row.id===2385));
    assert.equal(await evaluate('document.querySelector("#profession").disabled'),false);
    await set("#profession","129","change");
    assert.equal(await evaluate('document.querySelector("#profession").value'),"129");
    await send("Fetch.continueRequest",{requestId:held.requestId});
    await send("Fetch.disable");
    await until(()=>loaded.has(held.networkId),"released list did not finish loading");
    if (expectStale) {
        await has("#recipes","Brown Linen Vest");
        await click('[data-recipe="2385"]');
        await has("#selection","Brown Linen Vest");
        console.log("RED delayed Tailoring list appears under First Aid and can be added");
        await set("#profession","129","change");
    } else {
        await wait(230);
        assert.equal(await evaluate('document.querySelectorAll("#recipes [data-recipe]").length'),0);
        await evaluate("window.reviewTailoringButton.click()");
        assert.equal(await text("#selection"),"");
        await has("#calculation","Select recipes");
        await has("#progress-text","Ready");
        console.log("PASS delayed Tailoring list discarded after switching to First Aid");
    }

    for(const id of ["#min-profit","#min-margin","#max-capital"]) await set(id,"");
    await set("#profession","129","change");
    await click("#start");
    await has("#progress-text","Scan complete");
    await has("#recipes","Heavy Linen Bandage");
    await click('[data-recipe="3275"]');
    await click('[data-recipe="3276"]');
    await set('[data-qty="3275"]',"8");
    await set('[data-qty="3276"]',"12");
    await has('[data-metric="totalCapital"]',"579");
    console.log("PASS profession change and First Aid combined order");

    await set("#profession","171","change");
    await click("#start");
    await has("#progress-text","3/8");
    await click("#stop");
    await has("#progress-text","Scan cancelled");
    await has("#recipes","Minor Mana Potion");
    const terminal=await text("#progress-text");
    const before=calls.length;
    await wait(420);
    assert.equal(await text("#progress-text"),terminal);
    assert.equal(calls.length,before);
    console.log("PASS cancellation preserves published observations and stops browser work");

    await evaluate("document.getElementById('partial').checked=true");
    await click("#start");
    await has("#progress-text","Scan partially complete");
    await has("#recipes","Minor Mana Potion");
    await click('[data-recipe="2331"]');
    await set('[data-qty="2331"]',"2");
    await has('[data-metric="totalCapital"]',"53");
    await has('[data-metric="totalProfit"]',"—");
    await shot("simulation-partial-en.png");
    console.log("PASS partial replay leaves Manatrank profit unknown and capital at 53 copper");
    try { await Promise.race([send("Browser.close"),wait(500)]); } catch { /* browser can close before responding */ }
} finally {
    ws?.close();
    browser.kill();
    server.kill();
}
