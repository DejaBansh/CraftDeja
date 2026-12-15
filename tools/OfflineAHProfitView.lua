-- SPDX-License-Identifier: MIT
-- On-demand developer output. No frame, polling, or client dependency.
local labels = {
    deDE={
        header={"Rezept","Herstellung (Kupfer)","Verkauf/Stk. (Kupfer)","Gewinn (Kupfer)","Marge","Datenqualität / Status","Ältester verwendeter Preis","Kapital (Kupfer)"},
        fee_unknown="AH-Gebühr unbekannt",deposit_loss_unknown="Kautionsverlust unbekannt",
        heading="Simulation · geschätzter Verkauf bei vollständigem Absatz",
        profitable="profitabel",not_profitable="kein Gewinn",simulated="simuliert",priced_options_only="nur bepreiste Optionen",
        invalid_recipe="Rezeptdaten fehlen",invalid_request="ungültige Herstellungszahl",invalid_group="Zutatengruppe fehlerhaft",
        invalid_item="Zutaten-ID fehlt",item_data_missing="Gegenstandsdaten fehlen",missing_price="Preis fehlt",
        partial_price="Teilbestand",stale_price="Preis veraltet",future_price="Zeitwert liegt in der Zukunft",
        item_key_unknown="Vollkey fehlt",market_unknown="Markt ungeklärt",diagnostic_only="nur Diagnose",
        insufficient_stock="Menge reicht nicht",missing_vendor_price="Händlerangebot fehlt",unsupported_item="Zutatentyp nicht unterstützt",
        output_unknown="Produkt unbekannt",variable_yield="variable Ausbeute",unsupported_output="Produkttyp nicht unterstützt",
        tradeability_unknown="Handelbarkeit ungeklärt",missing_sale_price="Verkaufspreis fehlt",learned_unconfirmed="Kenntnis des Rezepts ungeklärt",
        search_limit="zu viele Zutatenkombinationen",quantity_overflow="Menge zu groß",cost_overflow="Kosten zu groß",
    },
    enUS={
        header={"Recipe","Craft cost (copper)","Sale/unit (copper)","Profit (copper)","Margin","Data quality / status","Oldest price used","Capital (copper)"},
        fee_unknown="AH fee unknown",deposit_loss_unknown="deposit loss unknown",
        heading="Simulation · estimated revenue assumes all output sells",
        profitable="profitable",not_profitable="no profit",simulated="simulated",priced_options_only="priced options only",
        invalid_recipe="recipe data missing",invalid_request="invalid craft count",invalid_group="invalid reagent group",
        invalid_item="missing reagent ID",item_data_missing="item data missing",missing_price="price missing",
        partial_price="partial cache",stale_price="price stale",future_price="future timestamp",
        item_key_unknown="full key missing",market_unknown="market unknown",diagnostic_only="diagnostic only",
        insufficient_stock="insufficient stock",missing_vendor_price="vendor offer missing",unsupported_item="unsupported reagent type",
        output_unknown="output unknown",variable_yield="variable yield",unsupported_output="unsupported output type",
        tradeability_unknown="tradeability unknown",missing_sale_price="sale price missing",learned_unconfirmed="learned status unconfirmed",
        search_limit="too many reagent combinations",quantity_overflow="quantity overflow",cost_overflow="cost overflow",
    }
}

local function field(value)
    if value == nil then return "—" end
    return (tostring(value):gsub("[%c]", " "))
end

local function render(summary, locale, names, page)
    local tr = labels[locale] or labels.enUS
    local first = ((page or 1)-1)*25+1
    local last = first+24
    local output = {tr.heading,table.concat(tr.header,"\t")}
    local position = 0
    local function append(row)
        position = position+1
        if position < first or position > last then return end
        local status = tr[row.status] or row.status
        if row.quality then status = (tr[row.quality] or row.quality).." / "..status end
        local margin = row.margin and ("%.2f%%"):format(row.margin*100)
        if margin and locale == "deDE" then margin = margin:gsub("%.",",") end
        local stamp
        if row.updatedAt then
            local ok, formatted = pcall(os.date,"!%Y-%m-%d %H:%M:%S UTC",row.updatedAt)
            stamp = ok and formatted or ("Unix "..row.updatedAt)
        end
        output[#output+1] = table.concat({field(names[row.recipeID] or row.recipeID),field(row.cost),field(row.saleUnit),
            field(row.net),field(margin),field(status),field(stamp),field(row.capital)},"\t")
    end
    for _, row in ipairs(summary.ranked) do
        if position >= last then return table.concat(output,"\n") end
        append(row)
    end
    for _, row in ipairs(summary.rows) do
        if position >= last then break end
        if row.status ~= "profitable" then append(row) end
    end
    return table.concat(output,"\n")
end

local orderLabels = {
    deDE={
        order="Herstellungsauftrag", recipe="Rezept", crafts="Herstellungen", gross="Bruttoerlös",
        fee="Endgültige AH-Gebühr", payment="Einkaufszahlung", consumed="Wirtschaftlicher Materialverbrauch",
        known="Belegter Teileinkauf", shortage="Fehlmenge", deposit="Kaution", loss="Kautionsverlust",
        capital="Gesamtkapitalbedarf", net="Auftragsgewinn nach Einkaufszahlung", economic="Gewinn bei Bewertung der Packungsreste",
        buying="Gemeinsame Einkaufsliste", item="Item-ID", quantity="Bedarf", ah="AH-Menge", packs="Händlerpackungen",
        remainder="Packungsrest", status="Status", availability="Verfügbarkeit", purchase="Einkauf (Kupfer)",
        order_loss="Warnung · Der Gesamtauftrag ist unrentabel.",
        selection_loss="Die aktuelle Materialauswahl ergibt einen geschätzten Verlust. Eine günstigere Kombination ist möglicherweise verfügbar.",
        grossSubtotal="Bekannter Brutto-Teilerlös", feeSubtotal="Bekannte AH-Gebührenteilsumme", oldest="Ältester verwendeter Preis",
        bounded_candidate="Beschaffbare Auswahl ohne Nachweis des günstigsten Gesamtpreises",
        optimal="Günstigste belegte Kombination", available="beschaffbar", insufficient="Bestand reicht nicht", unproved="offen",
        priced_options_only="nur bepreiste Optionen", partial_search="Suche begrenzt, Beschaffbarkeit offen",
    },
    enUS={
        order="Craft order", recipe="Recipe", crafts="Crafts", gross="Gross revenue",
        fee="Final AH fee", payment="Purchase payment", consumed="Economic material use",
        known="Known partial purchases", shortage="Shortage", deposit="Deposit", loss="Lost deposit",
        capital="Total capital required", net="Order profit after purchase payment", economic="Profit after valuing pack leftovers",
        buying="Shared shopping list", item="Item ID", quantity="Demand", ah="AH units", packs="Vendor packs",
        remainder="Pack leftovers", status="Status", availability="Availability", purchase="Purchase (copper)",
        order_loss="Warning · The combined order makes a loss.",
        selection_loss="The current material selection results in an estimated loss. A cheaper combination may be available.",
        grossSubtotal="Known gross revenue subtotal", feeSubtotal="Known AH fee subtotal", oldest="Oldest price used",
        bounded_candidate="Purchasable selection without a proven global minimum",
        optimal="Cheapest supported combination", available="purchasable", insufficient="insufficient stock", unproved="open",
        priced_options_only="priced options only", partial_search="bounded search, availability open",
    },
}
local function renderOrder(order, locale, names)
    local tr = labels[locale] or labels.enUS
    local v = orderLabels[locale] or orderLabels.enUS
    local status = function(code) return v[code] or tr[code] or code end
    local output = {tr.heading,v.order}
    local function line(...)
        local values = {}
        for i=1,select("#",...) do values[i] = field((select(i,...))) end
        output[#output+1] = table.concat(values,"\t")
    end
    local function money(value)
        if value and value%1~=0 then
            local formatted = ("%.2f"):format(value)
            if locale=="deDE" then formatted=formatted:gsub("%.",",") end
            return formatted
        end
        return value
    end
    line(v.recipe,v.crafts,v.gross,v.fee,v.status)
    for _, sale in ipairs(order.sales) do
        line(names[sale.recipeID] or sale.recipeID,sale.crafts,sale.gross,sale.fee,
            status(sale.saleStatus or (sale.fee==nil and "fee_unknown") or (not sale.learned and "learned_unconfirmed") or nil))
    end
    line(v.buying)
    line(v.item,v.quantity,v.ah,v.packs,v.remainder,v.shortage,v.purchase,v.status)
    local ids = {}
    for id in pairs(order.purchaseLines) do ids[#ids+1]=id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local entry = order.purchaseLines[id]
        local q = entry.quote or {}
        line(id,entry.quantity,q.auctionQuantity,q.vendorPacks,q.vendorRemainder,entry.shortage,q.cost,status(entry.reason))
    end
    line(v.payment,order.cost)
    line(v.consumed,money(order.consumedCopper))
    if order.stockShortage then line(v.shortage,order.stockShortage) end
    if not order.cost and order.knownPayment then line(v.known,order.knownPayment) end
    line(v.gross,order.gross)
    if order.gross==nil and order.knownGross~=nil then line(v.grossSubtotal,order.knownGross) end
    line(v.fee,order.fee)
    if order.fee==nil and order.knownFee~=nil then line(v.feeSubtotal,order.knownFee) end
    line(v.oldest,order.updatedAt and os.date("!%Y-%m-%d %H:%M:%S UTC",order.updatedAt))
    line(v.deposit,order.deposit)
    line(v.loss,order.lostDeposit)
    line(v.capital,order.capital)
    line(v.net,order.net)
    line(v.economic,money(order.economicNet))
    line(v.availability,status(order.availability))
    local quality = not order.cost and order.optimality=="bounded_candidate" and "partial_search" or order.optimality
    line(v.status,status(order.status),status(quality))
    return table.concat(output,"\n")
end

return render,renderOrder
