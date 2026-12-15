// SPDX-License-Identifier: MIT
const strings = {
    de: {
        simulation:"AH-Simulation",language:"Sprache",title:"Profit-Scanner",disclosure:"Offline-Testdaten. Der geschätzte Erlös setzt vollständigen Absatz voraus.",
        profession:"Beruf",alchemy:"Alchemie",tailoring:"Schneiderei",aid:"Erste Hilfe",smith:"Schmiedekunst",partialDemo:"Teilscan simulieren",
        start:"Scan starten",stop:"Abbrechen",recipes:"Rezepte",recipe:"Rezept",minProfit:"Mindestgewinn (K)",minMargin:"Mindestmarge (%)",maxCapital:"Max. Kapital (K)",
        profit:"Gewinn (K)",margin:"Marge",capital:"Kapital (K)",selection:"Auswahl",prev:"Zurück",next:"Weiter",order:"Herstellungsauftrag",
        idle:"Bereit für einen simulierten Scan.",scanning:"Simulierter Scan läuft",complete:"Scan abgeschlossen",partial:"Scan teilweise abgeschlossen",
        stopped:"Scan abgebrochen",blocked:"Scan gesperrt: Rückbau unbestätigt",matches:"Rezepte",scanned:"Preisbelege",sends:"simulierte Suchen",
        noResults:"Keine Rezepte für diese Filter.",waiting:"Die Rezeptliste erscheint nach dem Scan.",add:"Hinzufügen",remove:"Entfernen",
        pick:"Rezepte für den gemeinsamen Auftrag auswählen.",crafts:"Herstellungen",calculating:"Auftrag wird berechnet …",money:"K",
        totalCost:"Einkaufszahlung",totalCapital:"Gesamtkapital",totalProfit:"Geschätzter Gewinn",purchase:"Gemeinsame Einkaufsliste",item:"Item-ID",
        demand:"Bedarf",auction:"AH",packs:"Packungen",leftover:"Rest",shortage:"Fehlmenge",gross:"Bruttoerlös",fee:"AH-Gebühr",
        grossSubtotal:"Bekannter Brutto-Teilerlös",feeSubtotal:"Bekannte Gebührenteilsumme",oldest:"Ältester verwendeter Preis",
        deposit:"Kaution",cost:"Kosten (K)",available:"beschaffbar",insufficient:"Bestand reicht nicht",unproved:"Beschaffung offen",
        optimal:"Günstigste belegte Kombination",bounded_candidate:"Globales Kostenminimum offen",priced_options_only:"Nur bepreiste Optionen",
        profitable:"profitabel",not_profitable:"kein Gewinn",order_loss:"Warnung · Der Gesamtauftrag ist unrentabel.",
        selection_loss:"Die aktuelle Materialauswahl ergibt einen geschätzten Verlust. Eine günstigere Kombination ist möglicherweise verfügbar.",
        output_unknown:"Produkt unbekannt",missing_price:"Preis fehlt",missing_sale_price:"Verkaufspreis fehlt",item_data_missing:"Gegenstandsdaten fehlen",
        invalid_recipe:"Rezeptdaten fehlen",invalid_request:"Ungültige Menge",invalid_item:"Zutaten-ID fehlt",invalid_group:"Ungültige Zutatengruppe",
        invalid_order:"Ungültiger Auftrag",insufficient_stock:"Menge reicht nicht",fee_unknown:"AH-Gebühr unbekannt",unsupported_output:"Produkttyp ungeeignet",
        tradeability_unknown:"Handelbarkeit ungeklärt",learned_unconfirmed:"Rezeptkenntnis unbestätigt",deposit_loss_unknown:"Kautionsverlust unbekannt",
        variable_yield:"Variable Ausbeute",unsupported_item:"Zutatentyp ungeeignet",missing_vendor_price:"Händlerpreis fehlt",
        partial_price:"Teilbestand",stale_price:"Preis veraltet",item_key_unknown:"Vollkey fehlt",market_unknown:"Markt ungeklärt",
        search_limit:"Suche begrenzt",cost_overflow:"Kosten zu groß",quantity_overflow:"Menge zu groß",error:"Simulation konnte nicht fortgesetzt werden.",
    },
    en: {
        simulation:"AH simulation",language:"Language",title:"Profit scanner",disclosure:"Offline test data. Estimated revenue assumes all output sells.",
        profession:"Profession",alchemy:"Alchemy",tailoring:"Tailoring",aid:"First Aid",smith:"Blacksmithing",partialDemo:"Simulate a partial scan",
        start:"Start scan",stop:"Cancel",recipes:"Recipes",recipe:"Recipe",minProfit:"Minimum profit (c)",minMargin:"Minimum margin (%)",maxCapital:"Max. capital (c)",
        profit:"Profit (c)",margin:"Margin",capital:"Capital (c)",selection:"Selection",prev:"Previous",next:"Next",order:"Craft order",
        idle:"Ready for a simulated scan.",scanning:"Simulated scan in progress",complete:"Scan complete",partial:"Scan partially complete",
        stopped:"Scan cancelled",blocked:"Scan blocked: cleanup unconfirmed",matches:"recipes",scanned:"price observations",sends:"simulated searches",
        noResults:"No recipes match these filters.",waiting:"Recipes appear after the scan.",add:"Add",remove:"Remove",
        pick:"Select recipes for a shared order.",crafts:"Crafts",calculating:"Calculating order…",money:"c",
        totalCost:"Purchase payment",totalCapital:"Total capital",totalProfit:"Estimated profit",purchase:"Shared shopping list",item:"Item ID",
        demand:"Demand",auction:"AH",packs:"Packs",leftover:"Leftover",shortage:"Shortage",gross:"Gross revenue",fee:"AH fee",
        grossSubtotal:"Known gross revenue subtotal",feeSubtotal:"Known fee subtotal",oldest:"Oldest price used",
        deposit:"Deposit",cost:"Cost (c)",available:"purchasable",insufficient:"Insufficient stock",unproved:"Availability unknown",
        optimal:"Cheapest supported combination",bounded_candidate:"Global minimum unproven",priced_options_only:"Priced options only",
        profitable:"profitable",not_profitable:"no profit",order_loss:"Warning · The combined order makes a loss.",
        selection_loss:"The current material selection results in an estimated loss. A cheaper combination may be available.",
        output_unknown:"Output unknown",missing_price:"Price missing",missing_sale_price:"Sale price missing",item_data_missing:"Item data missing",
        invalid_recipe:"Recipe data missing",invalid_request:"Invalid amount",invalid_item:"Missing reagent ID",invalid_group:"Invalid reagent group",
        invalid_order:"Invalid order",insufficient_stock:"Insufficient stock",fee_unknown:"AH fee unknown",unsupported_output:"Unsupported output",
        tradeability_unknown:"Tradeability unknown",learned_unconfirmed:"Learned status unconfirmed",deposit_loss_unknown:"Deposit loss unknown",
        variable_yield:"Variable yield",unsupported_item:"Unsupported reagent",missing_vendor_price:"Vendor price missing",
        partial_price:"Partial cache",stale_price:"Stale price",item_key_unknown:"Full key missing",market_unknown:"Market unknown",
        search_limit:"Search limit reached",cost_overflow:"Cost overflow",quantity_overflow:"Quantity overflow",error:"The simulation could not continue.",
    },
};
const $ = (id) => document.getElementById(id);
const tr = (key) => strings[$("language").value][key] || key;
const label = (row) => row[$("language").value] || row.en || (row.id ? "#" + row.id : "—");
const fmt = (n, opts) => new Intl.NumberFormat($("language").value === "de" ? "de-DE" : "en-US", opts).format(n);
const number = (n) => n == null ? "—" : fmt(n);
const money = (n) => n == null ? "—" : number(n) + " " + tr("money");
const margin = (n) => n == null ? "—" : fmt(n, {style:"percent",maximumFractionDigits:2});
const eventDelay = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
function elem(tag, text, cls) {
    const node = document.createElement(tag);
    if (text != null) node.textContent = text;
    if (cls) node.className = cls;
    return node;
}
function button(text, fn) {
    const control = elem("button", text);
    control.addEventListener("click", fn);
    return control;
}
const state = { run:0, orderRevision:0, scan:{state:"idle"}, rows:[], ready:false, page:0, selected:new Map() };
let pendingOrder;
function viewContext() {
    return {run:state.run, profession:Number($("profession").value)};
}
function isCurrent(context) {
    return context.run === state.run && context.profession === Number($("profession").value);
}
async function api(action, body={}) {
    const reply = await fetch("/api/" + action, {method:"POST", headers:{"Content-Type":"application/json"}, body:JSON.stringify(body)});
    if (!reply.ok) throw new Error("error");
    const result = await reply.json();
    if (result.error) throw new Error(result.error);
    return result;
}

function renderScan() {
    const progress = state.scan;
    const scanning = progress.state === "scanning";
    const ready = progress.total != null;
    $("progress-text").textContent = tr(progress.state) + (ready ?
        " · " + progress.covered + "/" + progress.total + " " + tr("scanned") + " · " + progress.sends + " " + tr("sends") : "");
    $("progress").max = Math.max(1, progress.total || 0);
    $("progress").value = progress.covered || 0;
    for (const id of ["start", "profession", "partial"]) $(id).disabled = scanning || state.stopping;
    $("stop").disabled = !scanning || state.stopping;
}

function filtered() {
    const minProfit = $("min-profit").valueAsNumber;
    const minMargin = $("min-margin").valueAsNumber / 100;
    const maxCapital = $("max-capital").valueAsNumber;
    return state.rows.filter((row) =>
        (Number.isNaN(minProfit) || (row.net != null && row.net >= minProfit)) &&
        (Number.isNaN(minMargin) || (row.margin != null && row.margin >= minMargin)) &&
        (Number.isNaN(maxCapital) || (row.capital != null && row.capital <= maxCapital)));
}
const pageSize = 12;
function renderRecipes() {
    const context = viewContext();
    const rows = filtered();
    const pages = Math.ceil(rows.length/pageSize);
    state.page = Math.max(0, Math.min(state.page, pages-1));
    const nodes = [];
    for (const row of rows.slice(state.page*pageSize, (state.page+1)*pageSize)) {
        const name = elem("td",label(row));
        if (row.status !== "profitable") name.append(elem("small",tr(row.status)));
        if (row.quality === "priced_options_only") name.append(elem("small",tr(row.quality)));
        const select = button(tr("add"), () => {
            if (!isCurrent(context) || state.selected.has(row.id)) return;
            state.selected.set(row.id,{row,crafts:1});
            renderRecipes();
            renderSelection();
            requestOrder();
        });
        select.disabled = !row.id || state.selected.has(row.id) || row.status.startsWith("invalid");
        select.setAttribute("aria-label",tr("add") + " " + label(row));
        select.dataset.recipe = String(row.id);
        const choice = elem("td"); choice.append(select);
        const line = elem("tr");
        line.append(name, elem("td",number(row.net),row.net > 0 ? "positive" : row.net < 0 ? "negative" : ""),
            elem("td",margin(row.margin)),elem("td",number(row.capital)),choice);
        nodes.push(line);
    }
    if (!nodes.length) {
        const row = elem("tr");
        const cell = elem("td", tr(state.ready ? "noResults" : "waiting"),"note"); cell.colSpan=5; row.append(cell);
        nodes.push(row);
    }
    $("recipes").replaceChildren(...nodes);
    $("page").textContent = (pages ? state.page+1 + " / " + pages + " · " : "") + rows.length + " " + tr("matches");
    $("prev").disabled = state.page===0;
    $("next").disabled = state.page+1>=pages;
}

function renderSelection() {
    const nodes = [];
    for (const [id, entry] of state.selected) {
        const quantity = elem("input");
        Object.assign(quantity, {type:"number",min:"1",max:"10000",step:"1",value:String(entry.crafts),required:true});
        quantity.dataset.qty=String(id);
        quantity.setAttribute("aria-label",tr("crafts") + " " + label(entry.row));
        quantity.addEventListener("input", () => {
            if (quantity.validity.valid && entry.crafts !== quantity.valueAsNumber) {
                entry.crafts=quantity.valueAsNumber;
                requestOrder();
            }
        });
        quantity.addEventListener("blur", () => { if (!quantity.validity.valid) quantity.value=entry.crafts; });
        const remove=button(tr("remove"), () => {
            state.selected.delete(id); renderSelection(); renderRecipes(); requestOrder();
        });
        remove.setAttribute("aria-label",tr("remove") + " " + label(entry.row));
        const line=elem("div",null,"selected");
        line.append(elem("span",label(entry.row)), quantity, remove);
        nodes.push(line);
    }
    $("selection").replaceChildren(...nodes);
}

function renderOrder() {
    const target=$("calculation");
    if (!state.selected.size) { target.replaceChildren(elem("p",tr("pick"),"note")); return; }
    if (!state.order) { target.replaceChildren(elem("p",tr(state.orderError || "calculating"),"note")); return; }
    const order=state.order;
    const summary=elem("div",null,"summary");
    for (const [key,value] of [["totalCost",order.cost],["totalCapital",order.capital],["totalProfit",order.net]]) {
        const card=elem("div",null,"number");
        card.dataset.metric=key;
        card.append(elem("span",tr(key)),elem("strong",money(value),key==="totalProfit" && value<0 ? "negative" : ""));
        summary.append(card);
    }
    const note=elem("p",[order.availability,order.optimality].filter(Boolean).map(tr).join(" · "),"note");
    const warning = ["selection_loss","order_loss"].includes(order.status) ? elem("p",tr(order.status),"warning")
        : order.status==="profitable" ? null : elem("p",tr(order.status),"note");
    const table=elem("table");
    const head=elem("thead"), headings=elem("tr");
    for (const key of ["item","demand","auction","packs","leftover","shortage","cost"]) headings.append(elem("th",tr(key)));
    head.append(headings); table.append(head);
    const lines=elem("tbody");
    for (const [id,line] of Object.entries(order.purchaseLines)) {
        const quote=line.quote || {};
        const row=elem("tr");
        const item=elem("td",id);
        if (line.reason) item.append(elem("small",tr(line.reason)));
        row.append(item,...[line.quantity,quote.auctionQuantity,quote.vendorPacks,quote.vendorRemainder,line.shortage,quote.cost]
            .map((value)=>elem("td",number(value))));
        lines.append(row);
    }
    table.append(lines);
    const details=[
        [order.gross==null && order.knownGross!=null ? "grossSubtotal" : "gross", money(order.gross ?? order.knownGross)],
        [order.fee==null && order.knownFee!=null ? "feeSubtotal" : "fee", money(order.fee ?? order.knownFee)],
        ["deposit",money(order.deposit)],
    ];
    if (order.updatedAt!=null) details.push(["oldest",new Intl.DateTimeFormat($("language").value==="de" ? "de-DE" : "en-GB",
        {dateStyle:"short",timeStyle:"short",timeZone:"UTC"}).format(new Date(order.updatedAt*1000))+" UTC"]);
    target.replaceChildren(summary,note,...(warning ? [warning] : []),elem("h3",tr("purchase")),table,
        ...details.map(([key,value])=>elem("div",tr(key) + " · " + value,"note")));
}

function requestOrder() {
    clearTimeout(pendingOrder);
    state.order=null;
    state.orderError=null;
    const revision=++state.orderRevision;
    renderOrder();
    if (!state.selected.size) return;
    pendingOrder=setTimeout(async () => {
        const selection=[...state.selected].map(([id,entry])=>({id,crafts:entry.crafts}));
        try {
            const result=await api("order",{selection});
            if (revision!==state.orderRevision) return;
            state.order=result.order;
        } catch (error) {
            if (revision!==state.orderRevision) return;
            state.orderError=strings.en[error.message] ? error.message : "error";
        }
        renderOrder();
    },150);
}

async function finish(context, progress) {
    if (!isCurrent(context)) return;
    state.scan=progress;
    renderScan();
    const result=await api("list");
    if (!isCurrent(context)) return;
    state.rows=result.rows;
    state.ready=true;
    renderRecipes();
}

function resetView() {
    state.rows=[]; state.ready=false; state.page=0; state.selected.clear();
    renderRecipes(); renderSelection(); requestOrder();
}

$("start").addEventListener("click",async () => {
    state.run++;
    const context=viewContext();
    resetView();
    state.scan={state:"scanning"};
    renderScan();
    try {
        let progress=await api("start",{profession:context.profession,partial:$("partial").checked});
        while (isCurrent(context) && progress.state==="scanning") {
            state.scan=progress; renderScan();
            await eventDelay(105);
            if (!isCurrent(context)) return;
            progress=await api("step");
        }
        await finish(context,progress);
    } catch { if (isCurrent(context)) { state.scan={state:"error"}; renderScan(); } }
});

$("stop").addEventListener("click",async () => {
    state.run++;
    const context=viewContext();
    state.stopping=true; renderScan();
    try { await finish(context,await api("stop")); }
    catch { if (isCurrent(context)) state.scan={state:"error"}; }
    finally { state.stopping=false; renderScan(); }
});

$("profession").addEventListener("change",()=>{
    state.run++;
    state.scan={state:"idle"};
    resetView();
    renderScan();
});
for (const id of ["min-profit","min-margin","max-capital"]) $(id).addEventListener("input",()=>{state.page=0;renderRecipes();});
$("prev").addEventListener("click",()=>{state.page--;renderRecipes();});
$("next").addEventListener("click",()=>{state.page++;renderRecipes();});
function renderLanguage() {
    document.documentElement.lang=$("language").value;
    for (const node of document.querySelectorAll("[data-t]")) node.textContent=tr(node.dataset.t);
    renderScan(); renderRecipes();renderSelection();renderOrder();
}
$("language").addEventListener("change",renderLanguage);
renderLanguage();
