// SPDX-License-Identifier: MIT
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { spawn } from "node:child_process";
import { createInterface } from "node:readline";
import { fileURLToPath } from "node:url";

const lua = process.argv[2] || "lua5.1";
const port = Number(process.argv[3] || 8765);
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error("Invalid port");
const root = fileURLToPath(new URL("../../", import.meta.url));
const origin = "http://127.0.0.1:" + port;
const worker = spawn(lua, ["tools/ah-simulation/worker.lua"], { cwd: root, windowsHide: true });
const pending = [];
let failed = false;
function fail() {
    failed = true;
    for (const resolve of pending.splice(0)) resolve({ error: "worker_closed" });
}
worker.once("error", fail);
worker.once("exit", fail);
worker.stdin.on("error", fail);
worker.stderr.pipe(process.stderr);
createInterface({ input: worker.stdout }).on("line", (line) => {
    const next = pending.shift();
    try { next?.(JSON.parse(line)); } catch { next?.({ error: "worker_protocol" }); fail(); }
});

const assets = { "/": ["index.html", "text/html"], "/app.js": ["app.js", "text/javascript"], "/style.css": ["style.css", "text/css"] };
const allowedProfessions = new Set([129, 164, 171, 197]);
function command(action, body) {
    if (action === "start") {
        if (!allowedProfessions.has(body.profession) || typeof body.partial !== "boolean") return;
        return "start " + body.profession + " " + Number(body.partial);
    }
    if (action === "order") {
        const { selection } = body;
        if (!Array.isArray(selection) || !selection.length || selection.length > 500) return;
        const seen = new Set();
        for (const entry of selection) {
            if (!entry || !Number.isSafeInteger(entry.id) || entry.id < 1 || seen.has(entry.id)
                || !Number.isSafeInteger(entry.crafts) || entry.crafts < 1 || entry.crafts > 10000) return;
            seen.add(entry.id);
        }
        return "order " + [...selection].sort((a,b) => a.id-b.id).map(({ id, crafts }) => id + ":" + crafts).join(",");
    }
    if (["step", "stop", "list"].includes(action)) return action;
}

const server = createServer(async (req, res) => {
    res.setHeader("Cache-Control", "no-store");
    res.setHeader("X-Content-Type-Options", "nosniff");
    res.setHeader("Content-Security-Policy", "default-src 'self'; frame-ancestors 'none'");
    if (req.headers.host !== new URL(origin).host) { res.writeHead(403).end(); return; }
    try {
        if (req.method === "GET" && Object.hasOwn(assets, req.url)) {
            const [file, type] = assets[req.url];
            res.writeHead(200, { "Content-Type": type + "; charset=utf-8" })
                .end(await readFile(new URL(file, import.meta.url)));
            return;
        }
        if (req.method !== "POST" || !req.url.startsWith("/api/")) { res.writeHead(404).end(); return; }
        if (req.headers.origin !== origin || req.headers["content-type"] !== "application/json") {
            res.writeHead(403).end(); return;
        }
        let input = "";
        for await (const chunk of req) {
            input += chunk;
            if (input.length > 24576) { res.writeHead(413).end(); return; }
        }
        const body = JSON.parse(input);
        const line = body && command(req.url.slice(5), body);
        if (!line) { res.writeHead(400).end(); return; }
        const result = failed || pending.length >= 16
            ? { error: "worker_unavailable" }
            : await new Promise((resolve) => { pending.push(resolve); worker.stdin.write(line + "\n"); });
        res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" }).end(JSON.stringify(result));
    } catch { if (!res.headersSent) res.writeHead(400); res.end(); }
});
server.listen(port, "127.0.0.1", () => console.log(origin));
server.once("close", () => worker.kill());
process.once("SIGINT", () => { worker.kill(); server.close(); });
