#!/usr/bin/env python3
"""Reproducible Monte Carlo of cooperative Minecraft telemetry freshness.

Python 3.9+, standard library only. Run from the deliverable directory with
    python3 link_trial.py --runs 500
    python3 link_trial.py --runs 500 --json
    python3 link_trial.py --self-test

This tests the transport layer. Its outcome is the fraction of observation
instants with a usable timestamped snapshot. It does not model flight or measure
docking success. The brief's latency/gap ranges are inputs; the gap frequency,
30-second run length and 350 ms freshness limit are explicit assumptions.

Each run starts with an empty receiver. The two conditions share the identical
packet stream and latency draws. Blackouts pause delivery to the receiver while
sampling continues. Arrivals during a blackout queue and all become deliverable
at its end, in their original arrival order. A blackout extending past the run
keeps its queue beyond the measurement window. There is no bandwidth limit,
additional loss, sender restart or clock skew. Simulation time is wall time.
Global game/physics pauses need a separate model.
"""

from __future__ import annotations

import argparse
import heapq
import json
import math
import random
import statistics
import sys
import unittest
from collections.abc import Sequence
from dataclasses import asdict, dataclass

TIME_EPSILON_S = 1e-12
GAP_SEED_MASK = 0x3BC7D9EF15420A61


@dataclass(frozen=True)
class Config:
    runs: int = 500
    seed: int = 20261218
    duration_s: float = 30.0
    send_hz: float = 20.0
    observe_hz: float = 20.0
    latency_min_s: float = 0.05
    latency_max_s: float = 0.25
    gap_start_rate_per_s: float = 0.1
    gap_min_s: float = 0.5
    gap_max_s: float = 1.0
    max_age_s: float = 0.35

    def validate(self) -> None:
        if self.runs < 1:
            raise ValueError("runs must be at least 1")
        values = asdict(self)
        for name, value in values.items():
            if name not in ("runs", "seed") and not math.isfinite(value):
                raise ValueError(f"{name} must be finite")
        for name in ("duration_s", "send_hz", "observe_hz", "max_age_s"):
            if values[name] <= 0:
                raise ValueError(f"{name} must be positive")
        if self.latency_min_s < 0 or self.latency_max_s < self.latency_min_s:
            raise ValueError("latency bounds must satisfy 0 <= minimum <= maximum")
        if self.gap_start_rate_per_s < 0:
            raise ValueError("gap start rate must be nonnegative")
        if self.gap_min_s <= 0 or self.gap_max_s < self.gap_min_s:
            raise ValueError("gap bounds must satisfy 0 < minimum <= maximum")


@dataclass(frozen=True)
class Packet:
    sequence: int
    sampled_s: float
    arrival_s: float


@dataclass(frozen=True)
class Trial:
    observations: int
    fresh_observations: int
    stale_observations: int
    no_snapshot_observations: int
    delivered_packets: int
    accepted_packets: int
    rejected_old_sequence: int
    rejected_stale_packets: int

    @property
    def fresh_fraction(self) -> float:
        return self.fresh_observations / self.observations


def time_grid(duration_s: float, rate_hz: float) -> list[float]:
    """Include t=0 and all grid instants strictly before the run's end."""
    count = math.ceil(duration_s * rate_hz)
    return [index / rate_hz for index in range(count) if index / rate_hz < duration_s]


def generate_packets(config: Config, seed: int) -> list[Packet]:
    rng = random.Random(seed)
    return [
        Packet(sequence, sampled_s, sampled_s + rng.uniform(
            config.latency_min_s, config.latency_max_s
        ))
        for sequence, sampled_s in enumerate(time_grid(config.duration_s, config.send_hz))
    ]


def generate_blackouts(config: Config, seed: int) -> list[tuple[float, float]]:
    """Exponential waiting after each prior gap ends, then uniform duration."""
    if config.gap_start_rate_per_s == 0:
        return []
    rng = random.Random(seed ^ GAP_SEED_MASK)
    blackouts: list[tuple[float, float]] = []
    previous_end = 0.0
    while True:
        start = previous_end + rng.expovariate(config.gap_start_rate_per_s)
        if start >= config.duration_s:
            return blackouts
        end = start + rng.uniform(config.gap_min_s, config.gap_max_s)
        blackouts.append((start, end))
        previous_end = end


def delivery_time(arrival_s: float, blackouts: Sequence[tuple[float, float]]) -> float:
    """Blackout intervals include their start and exclude their end."""
    for start, end in blackouts:
        if arrival_s < start:
            break
        arrival_s = max(arrival_s, end)
    return arrival_s


def simulate(
    config: Config,
    packets: Sequence[Packet],
    blackouts: Sequence[tuple[float, float]] = (),
) -> Trial:
    # Arrival is a secondary sort key so a flushed queue retains its order.
    events = [
        (delivery_time(packet.arrival_s, blackouts), packet.arrival_s,
         packet.sequence, packet.sampled_s)
        for packet in packets
    ]
    heapq.heapify(events)
    accepted_sequence = -1
    accepted_sample_s: float | None = None
    fresh = stale = missing = delivered = accepted = old = stale_packets = 0
    observations = time_grid(config.duration_s, config.observe_hz)
    for now_s in observations:
        while events and events[0][0] <= now_s + TIME_EPSILON_S:
            received_s, _, sequence, sampled_s = heapq.heappop(events)
            delivered += 1
            if sequence <= accepted_sequence:
                old += 1
                continue
            age_s = received_s - sampled_s
            if age_s < -TIME_EPSILON_S or age_s > config.max_age_s + TIME_EPSILON_S:
                stale_packets += 1
                continue
            accepted_sequence = sequence
            accepted_sample_s = sampled_s
            accepted += 1
        if accepted_sample_s is None:
            missing += 1
        elif now_s - accepted_sample_s <= config.max_age_s + TIME_EPSILON_S:
            fresh += 1
        else:
            stale += 1
    return Trial(len(observations), fresh, stale, missing,
                 delivered, accepted, old, stale_packets)


def summarize_trials(trials: Sequence[Trial]) -> dict:
    fractions = [trial.fresh_fraction for trial in trials]
    average = statistics.fmean(fractions)
    interval = None
    if len(fractions) > 1:
        margin = 1.96 * statistics.stdev(fractions) / math.sqrt(len(fractions))
        interval = [100 * max(0.0, average - margin), 100 * min(1.0, average + margin)]
    total_observations = sum(trial.observations for trial in trials)
    return {
        "fresh_observation_percent": 100 * average,
        "fresh_percent_monte_carlo_95_interval": interval,
        "stale_observation_percent": 100 * sum(
            trial.stale_observations for trial in trials
        ) / total_observations,
        "no_snapshot_observation_percent": 100 * sum(
            trial.no_snapshot_observations for trial in trials
        ) / total_observations,
        "mean_delivered_packets_per_run": statistics.fmean(
            trial.delivered_packets for trial in trials
        ),
        "mean_accepted_packets_per_run": statistics.fmean(
            trial.accepted_packets for trial in trials
        ),
        "mean_rejected_old_sequence_per_run": statistics.fmean(
            trial.rejected_old_sequence for trial in trials
        ),
        "mean_rejected_stale_packets_per_run": statistics.fmean(
            trial.rejected_stale_packets for trial in trials
        ),
    }


def run_experiment(config: Config) -> dict:
    config.validate()
    seed_rng = random.Random(config.seed)
    steady_trials = []
    gapped_trials = []
    gap_counts = []
    for _ in range(config.runs):
        trial_seed = seed_rng.getrandbits(64)
        packets = generate_packets(config, trial_seed)
        blackouts = generate_blackouts(config, trial_seed)
        steady_trials.append(simulate(config, packets))
        gapped_trials.append(simulate(config, packets, blackouts))
        gap_counts.append(len(blackouts))
    differences = [
        100 * (gapped.fresh_fraction - steady.fresh_fraction)
        for steady, gapped in zip(steady_trials, gapped_trials)
    ]
    difference_mean = statistics.fmean(differences)
    difference_interval = None
    if config.runs > 1:
        margin = 1.96 * statistics.stdev(differences) / math.sqrt(config.runs)
        difference_interval = [difference_mean - margin, difference_mean + margin]
    return {
        "metric": "Observation instants with source sample age <= max_age_s",
        "parameters": asdict(config),
        "observation_instants_per_run": steady_trials[0].observations,
        "conditions": {
            "steady_link": summarize_trials(steady_trials),
            "queued_receiver_blackouts": summarize_trials(gapped_trials),
        },
        "mean_blackouts_per_run": statistics.fmean(gap_counts),
        "paired_blackouts_minus_steady_percentage_points": difference_mean,
        "paired_difference_monte_carlo_95_interval": difference_interval,
        "assumptions": [
            "Independent runs; periodic sampling and observation beginning at t=0.",
            "All observation instants strictly before duration_s count, including startup.",
            "Independent uniform one-way latency for each packet, permitting reordering.",
            "Same packet stream and latency draws in each paired condition.",
            "Blackout starts follow exponential waits after the preceding blackout ends.",
            "Blackout durations are independent uniform draws from the configured range.",
            "Receiver delivery pauses during a blackout; sender and wall clock continue.",
            "Queued arrivals flush in original arrival order with no bandwidth limit.",
            "Both computers share a clock; timestamps describe source sampling time.",
            "Increasing sequence numbers within one session; no restarts or extra loss.",
            "Late packets are rejected and older sequences cannot replace accepted data.",
            "The 350 ms default freshness limit is a chosen transport parameter.",
            "Intervals quantify Monte Carlo sampling error across independent run means.",
            "Flight, physics pauses, radar data and docking outcomes are outside this model.",
        ],
    }


def show_report(report: dict) -> None:
    parameters = report["parameters"]
    sys.stdout.write(
        f"{parameters['runs']} paired transport trials, {parameters['duration_s']:g} s each, "
        f"seed {parameters['seed']}\n"
        f"{report['observation_instants_per_run']} observation instants per run, including startup\n"
        f"Freshness limit {parameters['max_age_s'] * 1000:g} ms from source sampling time\n\n"
        "Condition                         Fresh observations     Monte Carlo 95% interval\n"
    )
    for name, result in report["conditions"].items():
        interval = result["fresh_percent_monte_carlo_95_interval"]
        interval_text = "unavailable for one run"
        if interval is not None:
            interval_text = f"{interval[0]:.3f}% to {interval[1]:.3f}%"
        sys.stdout.write(
            f"{name:34} {result['fresh_observation_percent']:8.3f}%           {interval_text}\n"
        )
    sys.stdout.write(
        f"\nMean blackouts per run {report['mean_blackouts_per_run']:.3f}\n"
        f"Paired change with blackouts "
        f"{report['paired_blackouts_minus_steady_percentage_points']:+.3f} percentage points\n"
        "\nThese percentages measure usable telemetry at observation instants.\n"
        "Run with --json for packet counts, paired intervals and all model assumptions.\n"
    )


class TransportTests(unittest.TestCase):
    def test_source_age_boundary_and_startup(self) -> None:
        result = simulate(Config(duration_s=0.5), [Packet(0, 0.0, 0.05)])
        self.assertEqual((result.fresh_observations, result.stale_observations,
                          result.no_snapshot_observations), (7, 2, 1))

    def test_old_arrival_cannot_replace_newer_sample(self) -> None:
        packets = [Packet(0, 0.0, 0.15), Packet(1, 0.05, 0.10)]
        result = simulate(Config(duration_s=0.2), packets)
        self.assertEqual(result.accepted_packets, 1)
        self.assertEqual(result.rejected_old_sequence, 1)

    def test_delivery_time_does_not_refresh_source_time(self) -> None:
        result = simulate(Config(duration_s=0.6), [Packet(0, 0.0, 0.30)])
        self.assertEqual(result.fresh_observations, 2)
        self.assertEqual(result.stale_observations, 4)

    def test_stale_queue_is_rejected_after_flush(self) -> None:
        packets = [Packet(0, 0.0, 0.10), Packet(1, 0.05, 0.15), Packet(2, 0.1, 0.2)]
        result = simulate(Config(duration_s=0.7), packets, [(0.05, 0.6)])
        self.assertEqual(result.rejected_stale_packets, 3)
        self.assertEqual(result.fresh_observations, 0)

    def test_blackout_boundaries_and_adjacent_gaps(self) -> None:
        self.assertEqual(delivery_time(0.1, [(0.1, 0.2)]), 0.2)
        self.assertEqual(delivery_time(0.2, [(0.1, 0.2)]), 0.2)
        self.assertEqual(delivery_time(0.1, [(0.1, 0.2), (0.2, 0.3)]), 0.3)

    def test_blackout_past_window_retains_queue(self) -> None:
        result = simulate(Config(duration_s=0.5), [Packet(0, 0.0, 0.1)], [(0.0, 1.0)])
        self.assertEqual(result.delivered_packets, 0)
        self.assertEqual(result.no_snapshot_observations, result.observations)

    def test_zero_latency_can_be_fresh_at_startup(self) -> None:
        result = simulate(Config(duration_s=0.1), [Packet(0, 0.0, 0.0)])
        self.assertEqual(result.fresh_observations, result.observations)

    def test_reproducibility_and_paired_zero_gap_condition(self) -> None:
        config = Config(runs=3, duration_s=2.0, gap_start_rate_per_s=0.0)
        first = run_experiment(config)
        self.assertEqual(first, run_experiment(config))
        conditions = first["conditions"]
        self.assertEqual(conditions["steady_link"], conditions["queued_receiver_blackouts"])
        self.assertEqual(first["paired_blackouts_minus_steady_percentage_points"], 0.0)

    def test_observation_and_packet_accounting(self) -> None:
        config = Config(duration_s=3.0, gap_start_rate_per_s=1.0)
        result = simulate(config, generate_packets(config, 7), generate_blackouts(config, 7))
        self.assertEqual(result.observations, result.fresh_observations
                         + result.stale_observations + result.no_snapshot_observations)
        self.assertEqual(result.delivered_packets, result.accepted_packets
                         + result.rejected_old_sequence + result.rejected_stale_packets)

    def test_invalid_configuration(self) -> None:
        for config in (Config(runs=0), Config(duration_s=0), Config(send_hz=0),
                       Config(latency_min_s=-1), Config(gap_min_s=0),
                       Config(gap_start_rate_per_s=-1), Config(max_age_s=math.nan)):
            with self.subTest(config=config), self.assertRaises(ValueError):
                config.validate()


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--runs", type=int, default=500)
    parser.add_argument("--seed", type=int, default=20261218)
    parser.add_argument("--duration", type=float, default=30.0, dest="duration_s")
    parser.add_argument("--send-hz", type=float, default=20.0)
    parser.add_argument("--observe-hz", type=float, default=20.0)
    parser.add_argument("--latency-min", type=float, default=0.05, dest="latency_min_s")
    parser.add_argument("--latency-max", type=float, default=0.25, dest="latency_max_s")
    parser.add_argument("--gap-rate", type=float, default=0.1, dest="gap_start_rate_per_s",
                        help="exponential start rate after each prior blackout ends")
    parser.add_argument("--gap-min", type=float, default=0.5, dest="gap_min_s")
    parser.add_argument("--gap-max", type=float, default=1.0, dest="gap_max_s")
    parser.add_argument("--max-age", type=float, default=0.35, dest="max_age_s")
    parser.add_argument("--json", action="store_true", dest="json_output")
    parser.add_argument("--self-test", action="store_true")
    arguments = vars(parser.parse_args(argv))
    self_test = arguments.pop("self_test")
    json_output = arguments.pop("json_output")
    if self_test:
        suite = unittest.defaultTestLoader.loadTestsFromTestCase(TransportTests)
        result = unittest.TextTestRunner(verbosity=2).run(suite)
        return 0 if result.wasSuccessful() else 1
    try:
        report = run_experiment(Config(**arguments))
    except ValueError as error:
        parser.error(str(error))
    if json_output:
        sys.stdout.write(json.dumps(report, indent=2, sort_keys=True, allow_nan=False) + "\n")
    else:
        show_report(report)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
