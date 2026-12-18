# Cooperative cargo docking in Minecraft

## What the flights establish

In your simulator, every straight-flight case docked on its first pass with perfect airship data. The brief gives no separate trial count for that rerun, no equivalent perfect-data result for circling flight, and no flight outcomes for a delayed or interrupted broadcast.

| Current setup, as reported in the brief | Docked on first pass | Docked eventually |
|---|---:|---:|
| Long range | 9/10 (90%) | 10/10 |
| Straight | 9/12 (75%) | 12/12 |
| Circling | 7/8 (87.5%) | 8/8 |

The brief does not say whether these groups overlap, so they have separate denominators.

## Give the berth status an expiry time

The airship owns the status of its berth. A courier that hears nothing new must be able to tell the difference between “the airship says the berth is available” and “the last message I heard said it was available.” Broadcast a complete snapshot on each update so the first valid message after a gap can restore the display without replaying the missed messages.

For a snapshot acquired at shared server time `sampled_ms`, its age when the status is **used** is

```text
age_ms = receiver_now_ms - sampled_ms
fresh  = 0 <= age_ms <= 350
```

The 350 ms limit is a chosen status-display setting. Measuring from acquisition includes time in transit and time waiting in the receiver’s event queue. For example, a message sampled at 1000 ms, received at 1200 ms and read at 1500 ms is already 500 ms old. Accessing the cached message after a server pause must perform the same check.

Both computers are assumed to share the server’s UTC clock. Use `os.epoch("utc")` for wall-clock milliseconds. A game tick is a separate unit. If an intent names its last valid simulation tick, the game integration must provide the same simulation tick counter at both ends. Computer uptime starts at boot and is unsuitable for directly comparing timestamps from two computers. [CC:Tweaked clock reference](https://tweaked.cc/module/os.html#v:epoch)

### Wiring the reference module into CC:Tweaked

1. Put `berth_link.lua` on both computers. At startup, supply the modem, the two computer IDs, the dimension and a locally persisted boot counter. Increment and save that counter before sending the first message of a new session.
2. On each available airship update, take one observation. Stamp it at acquisition, then call `L.send`. The full status contains the berth state, trip ID, observed join flag, sample time and tick, and the current hold declaration. Bump the hold revision on a change or cancellation. The module limits transmission to one packet per 50 ms and skips missed sending opportunities during a freeze.
3. On the courier, pass the channel and message from each `modem_message` event to `L.receive`. It checks the addressed computer, dimension, boot counter, sequence and sample time before accepting a snapshot. Read `L.status` whenever the berth display needs a value. Show **unknown** when the read returns no status. [CC:Tweaked event fields](https://tweaked.cc/event/modem_message.html)

On a shared multiplayer server, a channel number and labels identify which traffic the application expects. Any modem can transmit on that channel. The example assumes cooperating senders and makes no claim of sender authentication or confidentiality. [CC:Tweaked modem reference](https://tweaked.cc/peripheral/modem.html)

## How often the courier had a fresh status

Run `python3 link_trial.py --runs 500 --seed 20261218` from the directory containing the script. Each paired trial uses identical send times and packet delays for the two link conditions. At each observation instant, the test asks whether the most recent accepted snapshot is at most 350 ms old.

| Modeled broadcast condition | Fresh status at a 20 Hz read | Approximate 95% interval for the simulated mean |
|---|---:|---:|
| 50–250 ms latency | 99.466% | 99.452–99.480% |
| Same latency with 0.5–1 s delivery gaps | 94.705% | 94.452–94.958% |

There were 300,000 reads per condition across the 500 runs. Startup accounts for the unavailable reads in the steady condition. Adding the modeled gaps reduced availability by 4.761 percentage points. These measurements cover message availability. First-pass docking under delayed broadcasts still needs game or flight-simulator outcome records.

### Model assumptions added to the brief

- Each run lasts 30 wall-clock seconds. The sender and observer both operate on fixed 50 ms grids, beginning with an empty receiver at time zero. Startup counts. Both clocks agree. The sender stamps each sample immediately.
- Each packet independently draws a one-way delay uniformly from 50–250 ms. After a gap ends, time to the next gap is exponential with a mean of 10 s. The first gap follows the same waiting rule. Gap durations are independent uniform draws from 0.5–1 s. This produced 2.732 gaps per run on average.
- During a gap, sampling and the observer’s freshness checks continue. The channel queues arrivals, then releases them together in arrival order. This represents delayed delivery. A freeze that also stops the game and both computers, a disconnected sender that drops messages, or a bounded queue can produce different results.
- The model assumes unlimited queue capacity, zero peer restarts, and no additional outages or packet loss. The receiver rejects older sequences and expired samples. Each paired run gets new random draws.
- The intervals use variation between independent runs, via the mean ± 1.96 times its estimated standard error. They quantify sampling variation for these assumptions. A different gap frequency or server behavior can shift the mean outside the interval.
- The trial measures a cooperative broadcast, so the radar-only setup has no observation for this metric. Range, flight path and radar noise do not enter the transport model.

## Record what happened in the game

Assign each launch a unique run ID at the airship or base and record the setup and route before launch. Keep that record across courier reboots. Use an actual observed game join on pass one for a confirmed first-pass dock. If a game event is unavailable in this modpack, an observer on the airship can record the join. An observed first pass ending without a join is a miss, even if a later pass succeeds. A lost observation stays unknown. This lets you use the reset you have observed as a cue to look for confirmation.

Keep the geometric five-block proxy in its own column if your existing simulator exports it. A nose entering that sphere and a Magnetic Dock joining the intended hull are different observations. The airship’s hull has shape, and dock state also matters.

For the join counter, export four columns to UTF-8 CSV, with one row for every launch.

```csv
run_id,setup,route,first_pass
example-1,radar_only,straight,joined
example-2,broadcast,straight,unknown
```

Run `python3 join_counts.py records.csv`. The two rows above illustrate the format. Record `joined`, `missed` or `unknown` for your own runs. With counts J, M and U in one setup and route, the observed rate is J/(J+M). Including all launches, the lowest and highest rates compatible with the records are J/(J+M+U) and (J+U)/(J+M+U). For a group with only unknown outcomes, the observed rate is undefined and the bounds span 0–100%.
