-- SPDX-License-Identifier: MIT
local _,app=...
-- Coordinates are zone-map percentages. These are public object references,
-- not native recipe observations. Sources and coverage are in DATA_SOURCES.md.
app.craftStationReferences={
    [1453]={side='Alliance', -- Stormwind
        anvil={{63.7,36.7},{63.8,37.0}},
        forge={{62.7,36.6},{62.8,37.3},{63.6,37.0},{63.9,36.7}}},
    [1455]={side='Alliance', -- Ironforge
        anvil={{52.4,42.3},{52.5,41.7}},
        forge={{51.0,36.7},{52.7,45.2},{67.9,46.8}}},
    [1457]={side='Alliance', -- Darnassus
        forge={{59.6,45.7}}},
    [1454]={side='Horde', -- Orgrimmar
        anvil={{79.7,23.1},{80.2,23.6},{82.1,18.1},{82.3,18.6},{82.4,23.2}},
        forge={{71.8,27.0},{80.7,24.1},{82.6,23.8}}},
    [1456]={side='Horde', -- Thunder Bluff
        anvil={{38.8,56.1}}},
    [1458]={side='Horde', -- Undercity
        forge={{60.4,28.7},{62.2,30.2},{75.6,75.8}}},
    [1429]={side='Alliance', -- Goldshire, Elwynn Forest
        anvil={{41.3,65.7},{41.4,65.5},{41.6,65.5},{41.6,65.9}},
        forge={{41.5,65.7}}},
    [1426]={side='Alliance', -- Kharanos area, Dun Morogh
        anvil={{45.2,51.7},{45.2,52.0},{45.2,51.6},{45.2,52.1},{45.3,51.8},
            {45.3,51.9},{45.4,51.7},{45.4,52.0},{47.3,52.7},{47.8,52.7}},
        forge={{45.3,51.8},{45.4,51.8}}},
    [1437]={side='Alliance', -- Menethil Harbor, Wetlands
        anvil={{11.3,59.7},{11.5,59.9},{11.5,59.4},{11.6,59.6},{11.6,59.9}},
        forge={{11.4,59.8},{11.5,59.6}}},
    [1411]={side='Horde', -- Razor Hill, Durotar
        anvil={{51.8,40.8},{52.0,40.5}},forge={{52.0,40.8}}},
    [1420]={side='Horde', -- Brill, Tirisfal Glades
        anvil={{60.0,53.3},{60.1,53.5},{60.2,53.1},{60.3,53.3}},
        forge={{60.2,53.3}}},
    [1434]={side='Both', -- Booty Bay, Stranglethorn Vale
        anvil={{28.9,75.5},{29.1,75.5}},forge={{28.9,75.5},{29.0,75.5}}},
    [1446]={side='Both', -- Gadgetzan, Tanaris
        anvil={{51.4,28.7}},forge={{51.4,28.8}}},
    [1452]={side='Both', -- Everlook, Winterspring
        anvil={{60.9,38.8}},forge={{61.0,38.8}}},
}
