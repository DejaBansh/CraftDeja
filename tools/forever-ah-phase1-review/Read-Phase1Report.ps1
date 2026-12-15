[CmdletBinding()]
param(
    [string]$Path,
    [string]$OutputDirectory = (Join-Path $PSScriptRoot '../../reports/tests/forever-phase1-passiv'),
    [ValidateSet('1.0.0-offline.3','1.0.0-offline.4','1.0.0-offline.5')]
    [string]$ReportVersion = '1.0.0-offline.3'
)
$ErrorActionPreference = 'Stop'
$headers = [hashtable]::new([StringComparer]::Ordinal)
foreach ($version in '1.0.0-offline.3','1.0.0-offline.4','1.0.0-offline.5') {
    $headers[$version] = "CraftDeja Forever AH Phase 1`t$version`tForever 1.60.1 / 71346 / 16001"
}
$header = $headers[$ReportVersion]
if (-not $header) { throw "Unbekannte Berichtsversion $ReportVersion." }
$originalBytes = $null
$raw = if ($Path) {
    $originalBytes = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Path).Path)
    $reader = [IO.StreamReader]::new([IO.MemoryStream]::new($originalBytes),[Text.Encoding]::UTF8,$true)
    try { $reader.ReadToEnd() } finally { $reader.Dispose() }
} else { Get-Clipboard -Raw }
if (-not $raw -or $raw.Length -gt 2097152) { throw 'Bericht fehlt oder ist zu gross.' }
$lines = $raw.TrimEnd([char[]]"`r`n") -split '\r?\n'
if (-not [string]::Equals($lines[0], $header, [System.StringComparison]::Ordinal)) { throw "Der kopierte Text entspricht nicht dem erwarteten Berichtskopf fuer $ReportVersion." }
$folder = Join-Path $OutputDirectory ((Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N'))
$folder = (New-Item -ItemType Directory -Path $folder -Force).FullName
$file = Join-Path $folder 'Bericht.tsv'
if ($null -ne $originalBytes) { [IO.File]::WriteAllBytes($file,$originalBytes) }
else { [IO.File]::WriteAllText($file,$raw) }
$result = [ordered]@{Exportversion=$lines[0].Split([char]9)[1]; Auswertung='Pruefung offen'; Grund=''; Einzelereignis=$null; Rueckbau=$null; Bericht=$file; SHA256=(Get-FileHash -LiteralPath $file).Hash; Phase1LiveAbgenommen=$false}
function Require-Field($condition,[string]$detail) {
    if (-not $condition) { throw $detail }
}
function Test-Ordinal($value,$expected) {
    $value -is [string] -and $expected -is [string] -and [string]::Equals($value,$expected,[StringComparison]::Ordinal)
}
function Test-OrdinalMember($value,[string[]]$expected) {
    foreach ($candidate in $expected) {
        if (Test-Ordinal $value $candidate) { return $true }
    }
    return $false
}
function Test-Removal($row,[string]$confirmed='true',[string]$pending='false') {
    $row -and (Test-Ordinal $row['ok'] 'true') -and (Test-Ordinal $row['confirmed'] $confirmed) -and
        (Test-Ordinal $row['pending'] $pending) -and -not $row.ContainsKey('exception')
}
function Require-ListenerCalls($steps,[string]$stage,$events,[bool]$final) {
    $offset = if (Test-Ordinal $stage 'after_dispatch') { 0 } else { 2 }
    Require-Field ($steps.Count -eq ($offset + 1 + $events.Count)) 'Offline.5 Phasenfolge unvollstaendig'
    for ($i=0; $i -lt $steps.Count; $i++) {
        $row = $steps[$i]
        $name = if ($i -lt $offset) { @('SetScript','UnregisterAllEvents')[$i] }
            elseif ($i -eq $offset) { 'GetScript' } else { 'IsEventRegistered' }
        Require-Field ((Test-Ordinal $row['stage'] $stage) -and (Test-Ordinal $row['name'] $name) -and
            ($i -eq 0 -or $row['ordinal'] -eq ($steps[$i-1]['ordinal'] + 1))) 'Offline.5 Phasenfolge unvollstaendig'
        if ($i -gt $offset) {
            $event = $events[$i-$offset-1]
            Require-Field (Test-Ordinal $row['event'] $event) "Offline.5 Registrierung nicht eindeutig entfernt: $event"
        } else { Require-Field (-not $row.ContainsKey('event')) 'Offline.5 unerwartete Ereigniszuordnung' }

        # Only the last verification establishes absence of the handler and registrations.
        # The in-dispatch snapshot can legitimately contain failed or stale reads.
        Require-Field ((Test-Ordinal $row['ok'] 'true') -or (Test-Ordinal $row['ok'] 'false')) 'Offline.5 ungueltiger Bool-Wert'
        if ($i -ge $offset -and -not $final) { continue }
        $success = (Test-Ordinal $row['ok'] 'true') -and -not $row.ContainsKey('exception')
        if ($i -lt $offset) {
            Require-Field ($success -and (Test-Ordinal $row['returns'] '0') -and
                (Test-Ordinal $row['valueType'] 'nil') -and (Test-Ordinal $row['value'] 'nil')) "Offline.5 Abmeldeaufruf unbestaetigt: $name"
        } elseif ($i -eq $offset) {
            Require-Field ($success -and $row['returns'] -cmatch '^[01]\z' -and
                (Test-Ordinal $row['valueType'] 'nil') -and (Test-Ordinal $row['value'] 'nil')) 'Offline.5 Ereignishandler unbestaetigt'
        } else {
            Require-Field ($success -and $row['returns'] -cmatch '^[1-9][0-9]*\z' -and
                (Test-Ordinal $row['valueType'] 'boolean') -and (Test-Ordinal $row['value'] 'false')) "Offline.5 Registrierung nicht eindeutig entfernt: $event"
        }
    }
}
function Read-QueueTime($value) {
    $seconds = 0.0
    Require-Field ($value -cmatch '\A[0-9]+(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?\z' -and
        [double]::TryParse($value,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$seconds) -and
        -not [double]::IsInfinity($seconds) -and -not [double]::IsNaN($seconds)) 'Offline.5 Queue-Timer ohne gueltigen Zeitbeleg'
    return $seconds
}
function Read-QueueInterval($row) {
    $before = Read-QueueTime $row['before']
    $after = Read-QueueTime $row['after']
    $elapsed = Read-QueueTime $row['elapsed']
    # Lua 5.1 prints timestamps at limited precision. Only the derived duration
    # uses a rounding allowance. Ordering and deadline checks use the timestamps.
    $rounding = [Math]::Max(1e-10,[Math]::Max($before,$after) * 2e-13)
    Require-Field ($before -le $after -and [Math]::Abs(($after - $before) - $elapsed) -le $rounding) 'Offline.5 Queue-Timer widerspruechlicher Zeitabstand'
    return @{before=$before;after=$after}
}
function Require-QueueCallWindow($row,$interval,$started,$deadline,$finishedAt) {
    $continues = Test-Ordinal $row['continuing'] 'true'
    Require-Field ($started -le $interval.before -and $interval.before -lt $deadline -and $interval.before -le $finishedAt) 'Offline.5 Fachaufruf ausserhalb der Laufzeit'
    if ($continues) {
        Require-Field ($interval.after -le $finishedAt -and $interval.after -lt $deadline) 'Offline.5 Fortsetzung nach Laufende oder Frist'
    } else {
        Require-Field ($finishedAt -le $interval.after) 'Offline.5 Laufende nach verweigerter Fortsetzung'
    }
}
function Require-QueueTimer($run,$resources,$calls,$api,$callbacks,$traces,$enableHook) {
    $schedule = $calls['schedule_queue']
    $remove = $calls['remove_timer_queue']
    $state = $resources['timer_queue']
    $early = Test-Ordinal $run['reason'] 'early_timer'
    $expired = Test-Ordinal $run['reason'] 'deadline_queue'
    if ($schedule -or $expired) {
        $started = Read-QueueTime $run['started']
        $finishedAt = Read-QueueTime $run['finishedAt']
        $deadline = $started + 70
    }
    if ($expired) {
        Require-Field ($finishedAt -ge $deadline) 'Offline.5 Queue-Frist beim Abschluss nicht erreicht'
        Require-Field ((Test-Ordinal $run['afterDetach'] 'false') -and -not $run.ContainsKey('closeSequence') -and
            (Test-Ordinal $run['handoffProof'] 'open')) 'Offline.5 Fristablauf mit positivem Uebergabeabschluss'
    }
    $deliveries = @($callbacks | Where-Object { Test-Ordinal $_['name'] 'timer_queue' })
    foreach ($callback in $callbacks) {
        Require-Field ((Test-Ordinal $callback['name'] 'timer_queue') -or
            $callback['name'] -cmatch '\A(?:independent|regular|hook)/[^/]+\z') 'Offline.5 unbekannter Callback-Eingang'
    }

    $observationNames = 'IsThrottledMessageSystemReady','HasFullBidResults','verify_independent','detach_regular'
    $observations = @($api | Where-Object { Test-OrdinalMember $_['name'] $observationNames })
    $hookFinished = $enableHook -and (Test-Ordinal $enableHook['ok'] 'true') -and (Test-Ordinal $enableHook['continuing'] 'true')
    if (-not $schedule) {
        Require-Field (-not $early) 'Offline.5 Fruehzustellung ohne Queue-Timer'
        # An absent slot can be established on early setup failure. A claimed
        # removed timer slot still requires a numbered scheduling/removal chain.
        $needsTimer = $hookFinished -and -not (Test-Ordinal $run['reason'] 'registration_failed')
        Require-Field (-not $resources.ContainsKey('timer_queue') -and -not $remove -and $callbacks.Count -eq 0 -and
            -not $needsTimer -and $observations.Count -eq 0 -and $traces.Count -eq 0 -and
            (Test-Ordinal $run['visit'] '0') -and (Test-Ordinal $run['handoff'] 'waiting_open')) 'Offline.5 Queue-Timer ohne Terminierungsbeleg'
        return
    }

    Require-Field ($hookFinished -and $enableHook['ordinal'] -lt $schedule['ordinal'] -and
        (Test-Ordinal $schedule['ok'] 'true') -and -not $schedule.ContainsKey('exception') -and
        (Test-OrdinalMember $state @('removed','fired'))) 'Offline.5 Queue-Timer unbestaetigt'
    $scheduled = Read-QueueInterval $schedule
    $continues = Test-Ordinal $schedule['continuing'] 'true'
    Require-Field ((Read-QueueTime $enableHook['after']) -le $scheduled.before) 'Offline.5 Queue-Timer vor Hook-Aktivierung terminiert'
    Require-QueueCallWindow $schedule $scheduled $started $deadline $finishedAt

    # invoke logs on return. Earlier rows can be nested inside a later row;
    # across a synchronous boundary the intervals cannot cross or run backwards.
    $spans = [Collections.Generic.Stack[object]]::new()
    $lastAfter = $started
    $terminal = $null
    $terminalRemovals = @()
    foreach ($row in $api) {
        $name = $row['name']
        if (Test-OrdinalMember $name $observationNames) {
            $interval = Read-QueueInterval $row
            Require-QueueCallWindow $row $interval $started $deadline $finishedAt
            if ($row['ordinal'] -gt $schedule['ordinal']) {
                Require-Field $continues 'Offline.5 Beobachtung nach beendeter Queue-Timer-Anlage'
                Require-Field ($scheduled.after -le $interval.before) 'Offline.5 Timer-Anlagezeit widerspricht nachfolgender Beobachtung'
            }
        } elseif (Test-Ordinal $name 'schedule_queue') {
            $interval = $scheduled
        } elseif ($name -cmatch '\A(?:allocate|enable)_(?:independent|regular|hook)\z') {
            $interval = Read-QueueInterval $row
            Require-QueueCallWindow $row $interval $started $deadline $finishedAt
        } else {
            if ($name -cmatch '\A(?:remove_|confirm_)' -and
                -not ((Test-Ordinal $name 'remove_regular') -and $calls['detach_regular'])) {
                Require-Field ($schedule['ordinal'] -lt $row['ordinal']) 'Offline.5 Queue-Timer nach Beobachtung oder Rueckbau terminiert'
                if ($name -cmatch '\Aremove_') { $terminalRemovals += $row }
            }
            continue
        }

        Require-Field ($lastAfter -le $interval.after) 'Offline.5 API-Abschlusszeiten ausser Reihenfolge'
        while ($spans.Count -gt 0 -and $interval.before -le $spans.Peek().before) { $null = $spans.Pop() }
        Require-Field ($spans.Count -eq 0 -or $spans.Peek().after -le $interval.before) 'Offline.5 API-Zeitintervalle ueberkreuzen sich'
        if ($terminal) {
            Require-Field ($interval.before -le $terminal.before -and (Test-Ordinal $row['continuing'] 'false')) 'Offline.5 Fachaufruf nach terminaler API-Entscheidung'
        } elseif ((Test-Ordinal $row['continuing'] 'false') -or (Test-Ordinal $row['ok'] 'false')) {
            # A getter exception can finish the run just after its API row is logged.
            $terminal = $interval
        }
        $spans.Push($interval)
        $lastAfter = $interval.after
    }

    if ($calls['detach_regular']) {
        $detach = Read-QueueInterval $calls['detach_regular']
        $regular = Read-QueueInterval $calls['remove_regular']
        Require-Field ($detach.before -le $regular.before -and $regular.after -le $detach.after) 'Offline.5 Regulaere Abmeldung ausserhalb der Uebergabe'
    }

    if ($run['conflictSequence']) {
        Require-Field (Test-Ordinal $run['conflictSequence'] ([string]$traces.Count)) 'Offline.5 Trace nach terminalem Konflikt'
    }
    $lastTrace = $started
    foreach ($trace in $traces) {
        $time = Read-QueueTime $trace['t']
        Require-Field ($lastTrace -le $time -and $time -le $finishedAt) 'Offline.5 Trace ausserhalb der aktiven Laufzeit'
        $lastTrace = $time
    }
    # An already entered callback can return after finish(). Its entry,
    # unlike its return, cannot follow the terminal decision.
    foreach ($callback in $callbacks) {
        $before = Read-QueueTime $callback['before']
        Require-Field ($started -le $before -and $before -le $finishedAt) 'Offline.5 Callback-Eintritt ausserhalb der aktiven Laufzeit'
        if ($callback.ContainsKey('after')) {
            $interval = Read-QueueInterval $callback
            $lastAfter = [Math]::Max($lastAfter,$interval.after)
        }
    }

    if (Test-Ordinal $state 'removed') {
        Require-Field ((Test-Removal $remove) -and $deliveries.Count -eq 0 -and -not $early) 'Offline.5 Rueckbaubeleg fehlt: timer_queue'
    } else {
        # The exact deadline can consume the slot before a callback is logged.
        Require-Field (-not $remove -and $deliveries.Count -eq 1 -and $early -and
            (Test-Ordinal $run['callbackCount'] ([string]$callbacks.Count))) 'Offline.5 Zustellungsbeleg fehlt: timer_queue'
        $delivered = Read-QueueInterval $deliveries[0]
        $linked = if ($continues) { $scheduled.after -le $delivered.before }
            else { $scheduled.before -le $delivered.before -and $delivered.after -le $scheduled.after }
        Require-Field ($linked -and $delivered.before -lt $deadline -and
            $delivered.before -eq $finishedAt) 'Offline.5 Queue-Timer widerspruechliche Zustellungszeit'
    }

    $cleanupAfter = [Math]::Max($lastAfter,$finishedAt)
    foreach ($row in $terminalRemovals) {
        $interval = Read-QueueInterval $row
        Require-Field ($cleanupAfter -le $interval.before) 'Offline.5 Rueckbau vor Abschluss der aktiven Aufrufe'
        $cleanupAfter = $interval.after
    }
}
function Require-Offline5Cleanup($run,$resources,$api,$steps,$callbacks,$traces,$errorsFound) {
    $expectedEvents = @(
        'AUCTION_HOUSE_SHOW','AUCTION_HOUSE_CLOSED','AUCTION_HOUSE_NEW_RESULTS_RECEIVED'
        'AUCTION_HOUSE_BROWSE_RESULTS_UPDATED','AUCTION_HOUSE_BROWSE_RESULTS_ADDED','AUCTION_HOUSE_THROTTLED_SYSTEM_READY'
        'AUCTION_HOUSE_THROTTLED_MESSAGE_SENT','AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED','AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED'
        'AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED','COMMODITY_SEARCH_RESULTS_RECEIVED','COMMODITY_SEARCH_RESULTS_UPDATED'
        'COMMODITY_SEARCH_RESULTS_ADDED','ITEM_KEY_ITEM_INFO_RECEIVED','BIDS_UPDATED'
        'OWNED_AUCTIONS_UPDATED','PLAYER_REGEN_DISABLED','ITEM_SEARCH_RESULTS_UPDATED'
        'ITEM_SEARCH_RESULTS_ADDED','COMMODITY_PURCHASE_SUCCEEDED','COMMODITY_PURCHASE_FAILED'
        'AUCTION_HOUSE_AUCTION_CREATED','AUCTION_CANCELED','AUCTION_HOUSE_PURCHASE_COMPLETED'
        'AUCTION_HOUSE_SHOW_ERROR','PLAYER_ENTERING_WORLD','PLAYER_LOGOUT'
    )
    $lanes = 'independent','regular','hook'
    $known = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($name in 'schedule_queue','remove_timer_queue','confirm_independent','detach_regular') { [void]$known.Add($name) }
    foreach ($lane in $lanes) {
        foreach ($action in 'allocate','enable','remove') { [void]$known.Add("$($action)_$lane") }
    }
    $calls = [hashtable]::new([StringComparer]::Ordinal)
    $checks = @()
    $unknown = @()
    foreach ($row in $api) {
        Require-Field ((Test-Ordinal $row['ok'] 'true') -or (Test-Ordinal $row['ok'] 'false')) 'Offline.5 ungueltiger Bool-Wert'
        if ($row['name'] -cmatch '^(allocate_|enable_|schedule_|verify_independent\z|detach_regular\z|IsThrottledMessageSystemReady\z|HasFullBidResults\z)') {
            Require-Field ((Test-Ordinal $row['continuing'] 'true') -or (Test-Ordinal $row['continuing'] 'false')) 'Offline.5 ungueltiger Fortsetzungsbeleg'
        }
        if ($known.Contains($row['name'])) {
            Require-Field (-not $calls.ContainsKey($row['name'])) "Offline.5 doppelter API-Beleg: $($row['name'])"
            $calls[$row['name']]=$row
        } elseif (Test-Ordinal $row['name'] 'verify_independent') { $checks += $row }
        elseif (-not ((Test-Ordinal $row['name'] 'IsThrottledMessageSystemReady') -or
            (Test-Ordinal $row['name'] 'HasFullBidResults'))) { $unknown += $row['name'] }
    }
    Require-Field (Test-Ordinal $run['omittedCalls'] '0') 'Offline.5 unvollstaendige API-Belege'
    foreach ($row in $traces) {
        Require-Field ($row['lane'] -cmatch '^(independent|regular|hook|control|read)\z') 'Offline.5 unbekannter Ressourceneingang'
    }

    foreach ($entry in $resources.GetEnumerator()) {
        $slot = $entry.Key
        Require-Field ($slot -cmatch '^(independent|regular|hook|timer_queue|timer_cleanup)\z' -and
            ((Test-Ordinal $resources[$slot] 'removed') -or
                (($slot -cmatch '^timer_(queue|cleanup)\z') -and (Test-Ordinal $resources[$slot] 'fired')))) "Ressource ist nicht entfernt: $slot"
    }
    foreach ($errorRow in $errorsFound) {
        Require-Field ($errorRow['name'] -cnotmatch '^(remove_|confirm_|schedule_)') 'Offline.5 Rueckbaufehler im Rohbericht'
    }
    $details = @{independent=@(); regular=@(); timer_cleanup=@()}
    foreach ($row in $steps) {
        Require-Field ($row['resource'] -cmatch '^(independent|regular|timer_cleanup)\z') 'Offline.5 unbekannte Ressource im Detailbeleg'
        $details[$row['resource']] += $row
    }
    $delayed = Test-Ordinal $run['cleanupConfirmation'] 'confirmed'
    Require-Field ($delayed -or (Test-Ordinal $run['cleanupConfirmation'] 'not_required')) 'Offline.5 Nachpruefung offen oder fehlgeschlagen'
    $predecessor = $null
    foreach ($lane in $lanes) {
        $allocate = $calls["allocate_$lane"]
        $enable = $calls["enable_$lane"]
        $remove = $calls["remove_$lane"]
        $observed = @($traces | Where-Object { Test-Ordinal $_['lane'] $lane })
        if (-not (Test-Ordinal $lane 'independent') -and $resources.ContainsKey($lane)) {
            Require-Field ($predecessor -and (Test-Ordinal $predecessor['ok'] 'true') -and
                (Test-Ordinal $predecessor['continuing'] 'true')) "Offline.5 fehlender Vorgaengerbeleg: $lane"
        }
        if ($allocate -or $enable -or $remove -or $observed.Count -or $details[$lane].Count) {
            Require-Field (Test-Ordinal $resources[$lane] 'removed') "Offline.5 Ressourcenfeld fehlt: $lane"
        }
        if (-not $enable) {
            Require-Field (-not $remove -and -not $observed.Count -and -not $details[$lane].Count) "Offline.5 Aktivierungsbeleg fehlt: $lane"
        } else {
            Require-Field ($allocate -and (Test-Ordinal $allocate['ok'] 'true') -and (Test-Ordinal $allocate['continuing'] 'true') -and
                $allocate['ordinal'] -lt $enable['ordinal'] -and $remove -and $enable['ordinal'] -lt $remove['ordinal']) "Offline.5 Rueckbaureihenfolge unvollstaendig: $lane"
            if ($delayed -and (Test-Ordinal $lane 'independent')) {
                Require-Field (Test-Removal $remove 'false' 'true') 'Offline.5 Nachpruefungsbeleg fehlt'
            } else {
                Require-Field (Test-Removal $remove) "Offline.5 Rueckbaubeleg fehlt: $lane"
            }
        }
        if ($predecessor -and $allocate) {
            Require-Field ($predecessor['ordinal'] -lt $allocate['ordinal']) "Offline.5 Aktivierung ausser Reihenfolge: $lane"
        }
        $predecessor=$enable
    }
    $independent = @($details.independent)
    $regular = @($details.regular)
    if ($calls.remove_regular) {
        Require-Field ((Test-Ordinal $regular[0]['stage'] 'outside_dispatch') -or
            (Test-Ordinal $regular[0]['stage'] 'in_dispatch')) 'Offline.5 regulaerer Detailbeleg fehlt'
        Require-ListenerCalls $regular $regular[0]['stage'] $expectedEvents $true
    }
    if ($calls.remove_independent -and $calls.remove_regular) {
        Require-Field (($calls['remove_independent']['ordinal'] -lt $calls['remove_regular']['ordinal']) -eq
            ($independent[0]['ordinal'] -lt $regular[0]['ordinal'])) 'Offline.5 Listener-Belege ausser Reihenfolge'
    }
    foreach ($row in $checks) {
        Require-Field ($calls.enable_independent -and $calls['enable_independent']['ordinal'] -lt $row['ordinal'] -and
            $row['ordinal'] -lt $calls['remove_independent']['ordinal']) 'Offline.5 unabgedeckte Listenerpruefung'
    }
    if ($calls.detach_regular) {
        Require-Field ($calls.remove_regular -and $calls['remove_regular']['ordinal'] -lt $calls['detach_regular']['ordinal'] -and
            $calls['detach_regular']['ordinal'] -lt $calls['remove_independent']['ordinal']) 'Offline.5 regulaere Abmeldung ausser Reihenfolge'
    }

    Require-QueueTimer $run $resources $calls $api $callbacks $traces $predecessor

    if (Test-Ordinal $run['reason'] 'passive_observed') {
        # The close decision uses the last verify_independent post-call sample.
        # An already entered callback can return at or after the deadline.
        $detach = $calls['detach_regular']
        $lastCheck = $checks[-1]
        Require-Field ($detach -and $checks.Count -eq 2 -and $checks[0]['ordinal'] -lt $detach['ordinal'] -and
            $lastCheck['ordinal'] -gt $detach['ordinal'] -and (Test-Ordinal $lastCheck['ok'] 'true') -and
            (Test-Ordinal $lastCheck['continuing'] 'true')) 'Offline.5 abschliessende Listenerpruefung nicht erfolgreich'
        Require-Field ((Read-QueueTime $lastCheck['after']) -eq (Read-QueueTime $run['finishedAt'])) 'Offline.5 widerspruechlicher Uebergabezeitpunkt'
    }

    $confirmation = $calls.confirm_independent
    $scheduler = @($details.timer_cleanup)
    if ($delayed) {
        Require-Field ((Test-Ordinal $resources['timer_cleanup'] 'fired') -and $calls.remove_independent -and
            $confirmation -and (Test-Ordinal $confirmation['ok'] 'true') -and (Test-Ordinal $confirmation['confirmed'] 'true') -and
            -not $confirmation.ContainsKey('pending') -and -not $confirmation.ContainsKey('exception')) 'Offline.5 Nachpruefungsbeleg fehlt'
        foreach ($name in 'remove_independent','remove_regular','remove_hook','remove_timer_queue') {
            if ($calls[$name]) {
                Require-Field ($calls[$name]['ordinal'] -lt $confirmation['ordinal']) 'Offline.5 Nachpruefung vor Abmeldung'
            }
        }
        Require-Field ($scheduler.Count -eq 2 -and (Test-Ordinal $scheduler[0]['stage'] 'schedule') -and (Test-Ordinal $scheduler[0]['name'] 'NewTimer') -and
            (Test-Ordinal $scheduler[0]['ok'] 'true') -and (Test-Ordinal $scheduler[0]['returns'] '1') -and
            ($scheduler[0]['valueType'] -cmatch '^(table|userdata)\z') -and (Test-Ordinal $scheduler[0]['value'] "<$($scheduler[0]['valueType'])>") -and
            -not $scheduler[0].ContainsKey('exception') -and (Test-Ordinal $scheduler[1]['stage'] 'schedule') -and
            (Test-Ordinal $scheduler[1]['name'] 'HandleValidation') -and (Test-Ordinal $scheduler[1]['ok'] 'true') -and
            (Test-Ordinal $scheduler[1]['valueType'] 'table') -and (Test-Ordinal $scheduler[1]['value'] 'handle') -and
            (Test-Ordinal $scheduler[1]['inline'] 'false') -and -not $scheduler[1].ContainsKey('exception')) 'Offline.5 Einmaltimer unbestaetigt'
        $inside = @($independent | Select-Object -First 30)
        $after = @($independent | Select-Object -Skip 30)
        Require-Field ($inside.Count -eq 30 -and $after.Count -eq 28 -and
            $inside[29]['ordinal'] -lt $scheduler[0]['ordinal'] -and $scheduler[1]['ordinal'] -eq ($scheduler[0]['ordinal'] + 1) -and
            $scheduler[1]['ordinal'] -lt $after[0]['ordinal'] -and
            (-not $regular.Count -or $regular[-1]['ordinal'] -lt $scheduler[0]['ordinal'])) 'Offline.5 Phasenfolge unvollstaendig'
        Require-ListenerCalls $inside 'in_dispatch' $expectedEvents $false
        Require-ListenerCalls $after 'after_dispatch' $expectedEvents $true
    } else {
        Require-Field (-not (Test-Ordinal $run['reason'] 'passive_observed') -and -not $resources.ContainsKey('timer_cleanup') -and
            -not $confirmation -and $scheduler.Count -eq 0) 'Offline.5 widerspruechlicher direkter Rueckbau'
        if ($calls.remove_independent) {
            Require-ListenerCalls $independent 'outside_dispatch' $expectedEvents $true
        }
    }
    $previous = $null
    foreach ($name in 'remove_independent','remove_regular','remove_hook','remove_timer_queue') {
        if (-not $calls[$name] -or ((Test-Ordinal $name 'remove_regular') -and $calls.detach_regular)) { continue }
        Require-Field (-not $previous -or $previous['ordinal'] -lt $calls[$name]['ordinal']) 'Offline.5 Ressourcenrueckbau ausser Reihenfolge'
        $previous=$calls[$name]
    }
    Require-Field ($unknown.Count -eq 0) "Offline.5 unbekannter API-Beleg: $($unknown -join ', ')"
}
try {
    $offline5 = Test-Ordinal $ReportVersion '1.0.0-offline.5'
    if ($offline5) { $result.Rueckbau = 'unverified' }
    $rows = [hashtable]::new([StringComparer]::Ordinal)
    $fieldNames = @{
        run = 'afterDetach','callbackCount','cleanup','clockCalls','clockDeliveries','clockFaults','clockName','clockQualified',
            'closeSequence','conflictLane','conflictName','conflictPayload','conflictReason','conflictSampleAt','conflictSequence',
            'detachBegin','detachConfirmed','detachWitness','duringDetach','finishedAt','generation','handoff','handoffProof',
            'hookDeliveries','mode','moreObserved','omitted','omittedCalls','origin','ownAHCalls','phase','preDetach','priceReports',
            'reason','rowGetters','session','started','verdict','visit'
        resources = 'hook','independent','regular','timer_queue'
        heap_kib = 'afterNaturalGC','beforeStart','laterObservation','sampleCount','sampledPeak','terminal'
        trace = 'lane','name','seq','t','value'
        api_elapsed_seconds = 'after','before','confirmed','continuing','elapsed','name','ok'
        callback_elapsed_seconds = 'after','before','elapsed','name'
        error = 'detail','name'
    }
    if ($offline5) {
        $fieldNames['run'] += 'cleanupConfirmation'
        $fieldNames['resources'] += 'timer_cleanup'
        $fieldNames['api_elapsed_seconds'] += 'pending'
        $fieldNames['cleanup_api'] = 'event','exception','inline','name','ok','resource','returns','stage','value','valueType'
    }
    $canonicalFields = @{}
    foreach ($kind in $fieldNames.Keys) {
        $names = [Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($name in $fieldNames[$kind]) { $names.Add($name,$name) }
        $canonicalFields[$kind] = $names
    }
    $traces = @()
    $callbacks = @()
    $api = @()
    $errorsFound = @()
    $cleanupSteps = @()
    foreach ($line in ($lines | Select-Object -Skip 1)) {
        $parts = $line.Split([char]9)
        $tag = $parts[0]
        Require-Field (($offline5 -and $tag -cmatch '\Acleanup_api/[1-9][0-9]*\z') -or
            $tag -cmatch '\A(run|heap_kib|resources|error|(trace|api_elapsed_seconds|callback_elapsed_seconds)/[1-9][0-9]*)\z') "Unbekannte oder unvollstaendige Zeile: $tag"
        $kind = $tag.Split('/')[0]
        $data = [hashtable]::new([StringComparer]::Ordinal)
        $fields = $parts | Select-Object -Skip 1
        if ($offline5 -and (Test-Ordinal $tag 'resources') -and $parts.Length -eq 2 -and $parts[1].Length -eq 0) {
            # Offline.5 emits the separator even when preflight created no resources.
            $fields = @()
        }
        foreach ($part in $fields) {
            Require-Field ($part -cmatch '\A([A-Za-z][A-Za-z0-9_]*)=(.*)\z') "Feldformat: $tag"
            $key,$value = $Matches[1],$Matches[2]
            # Unknown extension fields do not take part in any decision. Reject
            # case aliases of known fields as well as duplicate exact keys.
            $canonical = $canonicalFields[$kind]
            Require-Field (-not $canonical.ContainsKey($key) -or (Test-Ordinal $key $canonical[$key])) "Feldkennung: $tag/$key"
            Require-Field (-not $data.ContainsKey($key)) "Doppeltes Feld: $tag/$key"
            $data[$key] = $value
        }
        if ((Test-Ordinal $tag 'error')) { $errorsFound += $data; continue }
        Require-Field (-not $rows.ContainsKey($tag)) "Doppelte Zeile: $tag"
        $rows[$tag] = $data
        if ((Test-Ordinal $kind 'cleanup_api')) {
            Require-Field (-not $data.ContainsKey('ordinal')) 'Offline.5 reserviertes Rueckbaufeld'
            $data['ordinal'] = $cleanupSteps.Count + 1
            $cleanupSteps += $data
            Require-Field ((Test-Ordinal $tag "cleanup_api/$($cleanupSteps.Count)") -and $cleanupSteps.Count -le 128) 'Offline.5 Rueckbaufolge unvollstaendig'
        }
        if ((Test-Ordinal $kind 'trace')) { $traces += $data; Require-Field ((Test-Ordinal $tag "trace/$($traces.Count)") -and (Test-Ordinal $data['seq'] ([string]$traces.Count))) 'Tracefolge unvollstaendig' }
        if ((Test-Ordinal $kind 'callback_elapsed_seconds')) { $callbacks += $data; Require-Field ((Test-Ordinal $tag "callback_elapsed_seconds/$($callbacks.Count)")) 'Callbackfolge unvollstaendig' }
        if ((Test-Ordinal $kind 'api_elapsed_seconds')) {
            if ($offline5) {
                Require-Field (-not $data.ContainsKey('ordinal')) 'Offline.5 reserviertes API-Feld'
                $data['ordinal'] = $api.Count + 1
            }
            $api += $data
            Require-Field ((Test-Ordinal $tag "api_elapsed_seconds/$($api.Count)")) 'API-Folge unvollstaendig'
        }
    }
    $r = $rows['run']
    $res = $rows['resources']
    Require-Field ($r -and $null -ne $res -and $rows.ContainsKey('heap_kib')) 'Grunddaten fehlen'
    Require-Field ((Test-Ordinal $r['mode'] 'observe') -and (Test-Ordinal $r['phase'] '1') -and (Test-Ordinal $r['origin'] 'client_unqualified') -and (Test-Ordinal $r['clockQualified'] 'false') -and $r['session'] -and $r['generation'] -cmatch '\A[1-9][0-9]*\z') 'Modus oder Sitzungsidentitaet passt nicht'
    foreach ($name in 'ownAHCalls','priceReports','rowGetters') { Require-Field (Test-Ordinal $r[$name] '0') "$name fehlt oder ungleich null" }
    foreach ($name in 'preDetach','afterDetach','duringDetach') {
        Require-Field (Test-OrdinalMember $r[$name] @('true','false')) "Ungueltiger Bool-Wert: $name"
    }
    Require-Field ((Test-OrdinalMember $r['visit'] @('0','1')) -and
        (Test-OrdinalMember $r['handoff'] @('waiting_open','open','verifying','detaching','waiting_close','deciding')) -and
        (Test-OrdinalMember $r['handoffProof'] @('open','witnessed'))) 'Ungueltige Laufkennung'
    if ($offline5) {
        Require-Field ((Test-Ordinal $r['clockName'] 'GetTimePreciseSec') -and
            (Test-Ordinal $r['clockDeliveries'] '0')) 'Offline.5 ungueltige Zeitquellenkennung'
        if ((Test-Ordinal $r['cleanup'] 'pending') -or (Test-Ordinal $r['cleanup'] 'failed')) { $result.Rueckbau = $r['cleanup'] }
        Require-Field (Test-Ordinal $r['cleanup'] 'complete') 'Ressourcenfreigabe offen oder fehlgeschlagen'
    } else {
        $result.Rueckbau = $r['cleanup']
        Require-Field ((Test-Ordinal $r['cleanup'] 'complete')) 'Ressourcenfreigabe offen oder fehlgeschlagen'
    }
    $terminalReasons = @(
        'api_error','binding_lost','clock_fault','deadline_queue','early_timer','interrupted_event','native_more',
        'transaction_or_refresh','unexpected_outbound','session_ended','invalid_event_signature','trace_overflow',
        'sample_overflow','observation_lost','visit_changed','passive_observed','unexpected_close','registration_invalid',
        'registration_failed','timer_unconfirmed','preflight_error','client','api','addon_set','ah_open','preflight_refused',
        'removal_unconfirmed','stopped'
    )
    Require-Field ((Test-OrdinalMember $r['reason'] $terminalReasons) -and $r['verdict'] -cmatch '\A[a-z][a-z0-9_]*\z') 'Terminaler Grund fehlt'
    if ($offline5) {
        Require-Offline5Cleanup $r $res $api $cleanupSteps $callbacks $traces $errorsFound
        $result.Rueckbau = 'complete'
    }
    if (-not (Test-Ordinal $r['reason'] 'passive_observed')) {
        Require-Field ((Test-Ordinal $r['verdict'] $r['reason']) -and (Test-Ordinal $r['handoffProof'] 'open')) 'Widerspruechlicher Abbruch'
        if ($r['conflictReason']) {
            Require-Field ((Test-Ordinal $r['conflictReason'] $r['reason']) -and $r['conflictName'] -and $r['conflictLane']) 'Konfliktfelder widersprechen dem Abschluss'
            Require-Field ($r['conflictName'] -cmatch '\A[A-Za-z][A-Za-z0-9_]*\z' -and
                (Test-OrdinalMember $r['conflictLane'] @('regular','independent','hook'))) 'Konflikt und Rohspur widersprechen sich'
            if ($r['conflictSequence']) {
                Require-Field ($r['conflictSequence'] -cmatch '\A[1-9][0-9]*\z') 'Konflikt und Rohspur widersprechen sich'
                $conflict = $rows["trace/$($r['conflictSequence'])"]
                Require-Field ($conflict -and (Test-Ordinal $conflict['name'] $r['conflictName']) -and (Test-Ordinal $conflict['lane'] $r['conflictLane']) -and (Test-Ordinal $conflict['value'] $r['conflictPayload'])) 'Konflikt und Rohspur widersprechen sich'
            } else { Require-Field ($r['omitted'] -cmatch '\A[1-9][0-9]*\z') 'Konflikt ohne Rohposition oder Ueberlaufbeleg' }
        }
        $result.Auswertung = 'Abbruch dokumentiert'
        $result.Grund = $r['reason']
        if ($r['conflictName']) { $result.Grund += " / $($r['conflictName'])" }
    } else {
        Require-Field ((Test-Ordinal $r['omitted'] '0') -and (Test-Ordinal $r['omittedCalls'] '0') -and (Test-Ordinal $r['clockFaults'] '0') -and (Test-Ordinal $r['moreObserved'] '0') -and $errorsFound.Count -eq 0 -and -not $r['conflictName'] -and -not $r['conflictReason']) 'Ueberlauf, Fehler oder Konflikt im Abschluss'
        Require-Field ((Test-Ordinal $r['preDetach'] 'true') -and (Test-Ordinal $r['afterDetach'] 'true') -and (Test-Ordinal $r['visit'] '1') -and (Test-Ordinal $r['handoff'] 'deciding')) 'Oeffnungs- oder Schliessmarke fehlt'
        Require-Field ((Test-Ordinal $r['callbackCount'] ([string]$callbacks.Count)) -and $callbacks.Count -gt 0) 'Unvollstaendige Callbackmessung'
        foreach ($slot in 'independent','regular','hook','timer_queue') {
            Require-Field ((Test-Ordinal $res[$slot] 'removed')) "Ressource ist nicht entfernt: $slot"
            $removeName = if ($offline5 -and (Test-Ordinal $slot 'independent')) { 'confirm_independent' } else { "remove_$slot" }
            $removed = @($api | Where-Object { (Test-Ordinal $_['name'] $removeName) -and (Test-Ordinal $_['ok'] 'true') -and (Test-Ordinal $_['confirmed'] 'true') })
            Require-Field ($removed.Count -eq 1) "Rueckbaubeleg fehlt: $slot"
        }
        foreach ($name in 'detachBegin','detachConfirmed','closeSequence') {
            Require-Field ($r[$name] -cmatch '\A[1-9][0-9]*\z') 'Intervallgrenzen widerspruechlich'
        }
        $begin = [int]$r['detachBegin']
        $end = [int]$r['detachConfirmed']
        $close = [int]$r['closeSequence']
        Require-Field (0 -lt $begin -and $begin -lt $end -and $end -lt $close -and $close -eq $traces.Count) 'Intervallgrenzen widerspruechlich'
        $closing = $traces[$close-1]
        Require-Field ((Test-Ordinal $closing['name'] 'AUCTION_HOUSE_CLOSED') -and (Test-Ordinal $closing['lane'] 'independent') -and (Test-Ordinal $closing['value'] 'argc=0')) 'Ungueltige Schliessmarke'
        foreach ($lane in 'independent','regular') {
            $opened = @($traces | Where-Object { (Test-Ordinal $_['lane'] $lane) -and (Test-Ordinal $_['name'] 'AUCTION_HOUSE_SHOW') })
            Require-Field ($opened.Count -eq 1 -and (Test-Ordinal $opened[0]['value'] 'argc=0') -and [int]$opened[0]['seq'] -lt $begin) "Ungueltige Oeffnung: $lane"
        }
        Require-Field ((Test-Ordinal $traces[$begin-1]['name'] 'detach_begin') -and (Test-Ordinal $traces[$begin-1]['lane'] 'control') -and (Test-Ordinal $traces[$end-1]['name'] 'detach_confirmed') -and (Test-Ordinal $traces[$end-1]['lane'] 'control')) 'Kontrollmarken fehlen'
        $witnesses = @()
        $callbackNames = [Collections.Generic.Dictionary[string,int]]::new([StringComparer]::Ordinal)
        foreach ($callback in $callbacks) {
            $name = $callback['name']
            Require-Field ($name -cmatch '\A(?:regular|independent|hook)/[A-Za-z][A-Za-z0-9_]*\z') 'Ungueltige Callbackkennung'
            if ($callbackNames.ContainsKey($name)) { $callbackNames[$name]++ }
            else { $callbackNames.Add($name,1) }
        }
        foreach ($t in $traces) {
            if (Test-Ordinal $t['lane'] 'control') {
                Require-Field (Test-OrdinalMember $t['name'] @('detach_begin','detach_confirmed','second_owner')) 'Unbekannte Kontrollmarke'
                continue
            }
            if (Test-Ordinal $t['lane'] 'read') {
                Require-Field (Test-Ordinal $t['name'] 'ready_bids') 'Unbekannter Lesebeleg'
                continue
            }
            Require-Field (Test-OrdinalMember $t['lane'] @('regular','independent','hook')) 'Unbekannter Eingang'
            $name = "$($t['lane'])/$($t['name'])"
            Require-Field ($callbackNames.ContainsKey($name) -and $callbackNames[$name] -gt 0) 'Trace und Callbackkennung widersprechen sich'
            $callbackNames[$name]--
            # Only the single no-search handoff proposed for Tim is evaluated here.
            $isHandoff = [int]$t['seq'] -gt $begin
            if ((Test-Ordinal $t['lane'] 'hook')) {
                Require-Field (-not $isHandoff -and (Test-OrdinalMember $t['name'] @('QueryBids','QueryOwnedAuctions'))) "Manuell pruefen: weiterer Hook $($t['name'])"
                continue
            }
            if ($isHandoff) { Require-Field ((Test-Ordinal $t['lane'] 'independent')) 'Alter Listener nach Uebergabebeginn' }
            $rawOnly = @('AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED','COMMODITY_SEARCH_RESULTS_RECEIVED','ITEM_KEY_ITEM_INFO_RECEIVED')
            $ordinary = @('AUCTION_HOUSE_SHOW','AUCTION_HOUSE_CLOSED','AUCTION_HOUSE_NEW_RESULTS_RECEIVED','COMMODITY_SEARCH_RESULTS_UPDATED','COMMODITY_SEARCH_RESULTS_ADDED','AUCTION_HOUSE_THROTTLED_SYSTEM_READY') + $rawOnly
            if (-not $isHandoff) { $ordinary += @('ITEM_SEARCH_RESULTS_UPDATED','AUCTION_HOUSE_BROWSE_RESULTS_UPDATED','BIDS_UPDATED','OWNED_AUCTIONS_UPDATED','AUCTION_HOUSE_THROTTLED_MESSAGE_SENT','AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED') }
            Require-Field ((Test-OrdinalMember $t['name'] $ordinary)) "Manuell pruefen: Konflikt oder unbekanntes Ereignis $($t['name'])"
            if ((Test-Ordinal $t['name'] 'AUCTION_HOUSE_CLOSED')) { Require-Field ([int]$t['seq'] -eq $close) 'Zusaetzliche Schliessmarke' }
            if ($isHandoff -and [int]$t['seq'] -lt $end) {
                $good = ((Test-Ordinal $t['name'] 'AUCTION_HOUSE_THROTTLED_SYSTEM_READY') -and (Test-Ordinal $t['value'] 'argc=0')) -or
                    ((Test-OrdinalMember $t['name'] @('COMMODITY_SEARCH_RESULTS_ADDED','COMMODITY_SEARCH_RESULTS_UPDATED')) -and $t['value'] -cmatch '\A[1-9][0-9]* argc=1\z') -or
                    ((Test-Ordinal $t['name'] 'AUCTION_HOUSE_NEW_RESULTS_RECEIVED') -and $t['value'] -cmatch '\A[1-9][0-9]*/[0-9]+/[0-9]+/[0-9]+ argc=1\z')
                if ($good) { $witnesses += $t }
            }
        }
        Require-Field (@($callbackNames.Values | Where-Object { $_ -ne 0 }).Count -eq 0) 'Trace und Callbackanzahl widersprechen sich'
        if ($witnesses.Count) {
            $w = $witnesses[0]
            Require-Field ((Test-Ordinal $r['duringDetach'] 'true') -and (Test-Ordinal $r['handoffProof'] 'witnessed') -and (Test-Ordinal $r['verdict'] 'passive_observed') -and (Test-Ordinal $r['detachWitness'] $w['seq'])) 'Einzelbeleg widerspricht Urteil'
            $result.Auswertung = 'Einzelzustellung dokumentiert'
            $result.Einzelereignis = "$($w['name']), Trace $($w['seq']), $($w['value'])"
        } else {
            Require-Field ((Test-Ordinal $r['duringDetach'] 'false') -and -not $r['detachWitness'] -and (Test-Ordinal $r['handoffProof'] 'open') -and (Test-Ordinal $r['verdict'] 'handoff_unverified')) 'Stilles Fenster widerspricht Urteil'
            $result.Auswertung = 'Teilbericht gueltig; Intervallbeleg offen'
        }
        $result.Grund = $r['verdict']
    }
} catch {
    $result.Auswertung = 'Manuelle Pruefung erforderlich'
    $result.Grund = $_.Exception.Message
}
$json = $result | ConvertTo-Json
[IO.File]::WriteAllText((Join-Path $folder 'Auswertung.json'),$json)
[pscustomobject]$result
