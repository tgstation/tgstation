#!/usr/bin/env python3
"""Run the opt-in game smoke test against isolated local agent services."""

import argparse
import json
import os
import re
import subprocess
import threading
import time
import urllib.request
from pathlib import Path
from urllib.parse import urlsplit

from fault_proxy import SmokeProxy

TOKEN = "smoke-test-token"
MARKER = "[smoke] respond"
TEST_NAME = "/datum/unit_test/ai_agent_smoke"


def local_origin(value):
    parsed = urlsplit(value)
    if (
        parsed.scheme != "http"
        or parsed.hostname not in ("127.0.0.1", "localhost")
        or parsed.username is not None
        or parsed.password is not None
        or parsed.path not in ("", "/")
        or parsed.query
        or parsed.fragment
    ):
        raise ValueError("service URLs must be local HTTP origins without credentials or paths")
    parsed.port  # Validate the port before starting the game.
    return value.rstrip("/")


def read_json(url):
    with urllib.request.urlopen(url, timeout=3) as response:
        body = response.read(1024 * 1024 + 1)
    if len(body) > 1024 * 1024:
        raise ValueError("smoke service response is too large")
    return json.loads(body)


def verify_observations(observations, expected_round):
    if not isinstance(observations, list):
        raise ValueError("provider observations are not a list")
    events = {}
    results = {}
    for observation in observations:
        if not isinstance(observation, dict):
            raise ValueError("provider observation is not an object")
        round_id = observation.get("round_id")
        if not isinstance(round_id, str) or not round_id:
            raise ValueError("provider observation has no round ID")
        if round_id != expected_round:
            continue
        tick_id = observation.get("tick_id")
        if not isinstance(tick_id, int) or isinstance(tick_id, bool) or tick_id <= 0:
            raise ValueError("provider observation has no valid tick ID")
        for event in observation.get("events", []):
            if (
                isinstance(event, dict)
                and event.get("type") == "radio"
                and isinstance(event.get("text"), str)
                and event["text"].endswith(f">{MARKER}</crew_radio>")
                and isinstance(event.get("event_id"), str)
                and re.fullmatch(r"[A-Za-z0-9_-]{1,64}", event["event_id"])
            ):
                events.setdefault(tick_id, set()).add(event["event_id"])
        for result in observation.get("action_results", []):
            if (
                isinstance(result, dict)
                and result.get("type") == "say_radio"
                and result.get("ok") is True
                and type(result.get("action_index")) is int
                and result["action_index"] == 0
                and type(result.get("response_tick_id")) is int
                and 0 < result["response_tick_id"] < tick_id
            ):
                results.setdefault(tick_id, set()).add(result["response_tick_id"])
    first_event_ids = None
    first_result_tick = None
    for event_tick in sorted(events):
        acknowledged = min(
            (tick for tick, response_ticks in results.items() if event_tick in response_ticks),
            default=None,
        )
        if acknowledged is None:
            continue
        if first_result_tick is not None and event_tick > first_result_tick:
            if events[event_tick] - first_event_ids:
                return True
        if first_event_ids is None:
            first_event_ids = events[event_tick]
            first_result_tick = acknowledged
    return False


def verify_crew_manifest_result(observations, expected_round):
    for observation in observations:
        if not isinstance(observation, dict) or observation.get("round_id") != expected_round:
            continue
        tick_id = observation.get("tick_id")
        if type(tick_id) is not int:
            continue
        for result in observation.get("action_results", []):
            response_tick_id = result.get("response_tick_id") if isinstance(result, dict) else None
            if (
                not isinstance(result, dict)
                or result.get("type") != "crew_manifest"
                or result.get("ok") is not True
                or type(result.get("action_index")) is not int
                or result["action_index"] < 0
                or type(response_tick_id) is not int
                or response_tick_id >= tick_id
            ):
                continue
            data = result.get("crew_manifest")
            if not isinstance(data, dict) or set(data) != {"manifest", "positions"}:
                continue
            manifest = data.get("manifest")
            positions = data.get("positions")
            if not isinstance(manifest, dict) or not isinstance(positions, dict):
                continue
            if all(
                isinstance(entries, list)
                and all(
                    isinstance(entry, dict)
                    and all(isinstance(entry.get(key), str) for key in ("name", "rank", "trim"))
                    for entry in entries
                )
                for entries in manifest.values()
            ) and all(
                isinstance(department, dict)
                and isinstance(department.get("exceptions"), list)
                and type(department.get("open")) is int
                and isinstance(department.get("color"), str)
                for department in positions.values()
            ):
                return True
    return False


def write_mode(path, mode):
    temporary = path.with_name("mode.next")
    temporary.write_text(mode, encoding="ascii")
    temporary.replace(path)


def wait_until(predicate, game, deadline, description):
    while time.monotonic() < deadline:
        if predicate():
            return
        if game.poll() is not None:
            raise RuntimeError(f"game exited before {description} (exit {game.returncode})")
        time.sleep(0.1)
    raise TimeoutError(f"timed out waiting for {description}")


def run(game_dir, agent_url, provider_url, dreamdaemon, timeout):
    agent_url = local_origin(agent_url)
    provider_url = local_origin(provider_url)
    if read_json(agent_url + "/health").get("status") != "ok":
        raise RuntimeError("agent health check failed")
    if read_json(provider_url + "/health").get("ok") is not True:
        raise RuntimeError("mock provider health check failed")

    game_dir = Path(game_dir).resolve()
    config = game_dir / "config" / "config.txt"
    original_config = config.read_bytes()
    if (game_dir / "data" / "logs" / "ci" / "clean_run.lk").exists() or (
        game_dir / "data" / "unit_tests.json"
    ).exists():
        raise ValueError("game deployment contains stale test evidence")
    smoke_dir = game_dir / "data" / "ai_agent_smoke"
    smoke_dir.mkdir()
    mode_file = smoke_dir / "mode"
    write_mode(mode_file, "forward")
    proxy = SmokeProxy(("127.0.0.1", 0), agent_url, mode_file, 15)
    thread = threading.Thread(target=proxy.serve_forever)
    thread.start()
    game = None
    try:
        with config.open("ab") as config_file:
            config_file.write(
                (
                    "\nAI_AGENT_ENABLED\nALLOW_AI\n"
                    f"AI_AGENT_URL http://127.0.0.1:{proxy.server_port}\n"
                    "AI_AGENT_TICK_INTERVAL_DS 30\nAI_AGENT_TIMEOUT_SECONDS 15\n"
                ).encode("ascii")
            )
        env = os.environ.copy()
        env.update({"AI_AGENT_SMOKE": "1", "AGENT_TOKEN": TOKEN})
        game = subprocess.Popen(
            [dreamdaemon, "tgstation.dmb", "-close", "-trusted", "-verbose", "-params", "log-directory=ci"],
            cwd=game_dir,
            env=env,
        )
        overall_deadline = time.monotonic() + timeout

        def wait(predicate, description, phase_timeout=90):
            wait_until(predicate, game, min(overall_deadline, time.monotonic() + phase_timeout), description)

        def phase(name, mode, phase_timeout=90):
            wait(lambda: (smoke_dir / name).is_file(), f"game phase {name}", phase_timeout)
            write_mode(mode_file, mode)
            (smoke_dir / f"{name}.ack").write_text("ready", encoding="ascii")

        phase("unavailable", "unavailable", phase_timeout=600)
        phase("forward", "forward")
        with proxy.lock:
            unavailable = proxy.completed["unavailable"]["/tick"]
        if not unavailable:
            raise RuntimeError("the proxy did not receive an unavailable tick")
        phase("malformed", "malformed")
        phase("recovery", "forward", phase_timeout=180)
        with proxy.lock:
            malformed = proxy.completed["malformed"]["/tick"]
        if malformed < 2:
            raise RuntimeError("the proxy did not deliver both malformed tick responses")
        wait(lambda: (smoke_dir / "results").is_file(), "game radio recovery")
        round_id = (smoke_dir / "results.round").read_text(encoding="utf-8").strip()
        if not round_id or len(round_id) > 128:
            raise RuntimeError("game did not report a valid smoke round ID")

        def has_smoke_results():
            observations = read_json(provider_url + "/observations")
            return verify_observations(observations, round_id) and verify_crew_manifest_result(
                observations, round_id
            )

        wait(
            has_smoke_results,
            "provider action and crew manifest results",
        )
        (smoke_dir / "results.ack").write_text("ready", encoding="ascii")
        wait(lambda: (smoke_dir / "complete").is_file(), "game smoke completion")

        remaining = overall_deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError("timed out waiting for the game to shut down")
        try:
            exit_code = game.wait(timeout=remaining)
        except subprocess.TimeoutExpired as exc:
            raise TimeoutError("timed out waiting for the game to shut down") from exc
        if exit_code:
            raise RuntimeError(f"game exited with status {exit_code}")
        if not (game_dir / "data" / "logs" / "ci" / "clean_run.lk").is_file():
            raise RuntimeError("game did not produce the runtime-free clean-run sentinel")
        results = json.loads((game_dir / "data" / "unit_tests.json").read_text(encoding="utf-8"))
        if results.get(TEST_NAME, {}).get("status") != 0:
            raise RuntimeError("the game smoke unit test did not pass")
    except Exception:
        with proxy.lock:
            print(
                "Smoke proxy diagnostics: "
                + json.dumps(
                    {
                        "completed": proxy.completed,
                        "in_flight": proxy.in_flight,
                        "upstream_statuses": proxy.upstream_statuses,
                    },
                    sort_keys=True,
                ),
                flush=True,
            )
        raise
    finally:
        if game is not None and game.poll() is None:
            game.terminate()
            try:
                game.wait(timeout=10)
            except subprocess.TimeoutExpired:
                game.kill()
                game.wait()
        proxy.shutdown()
        thread.join()
        proxy.server_close()
        config.write_bytes(original_config)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game-dir", required=True, help="Prepared, disposable TG deployment directory")
    parser.add_argument("--agent-url", required=True, help="Loopback URL of the isolated smoke agent")
    parser.add_argument("--provider-url", required=True, help="Loopback URL of the isolated mock provider")
    parser.add_argument("--dreamdaemon", default="DreamDaemon")
    parser.add_argument("--timeout", type=int, default=3000, help="Overall deadline in seconds")
    args = parser.parse_args()
    if args.timeout <= 0:
        parser.error("--timeout must be positive")
    run(args.game_dir, args.agent_url, args.provider_url, args.dreamdaemon, args.timeout)


if __name__ == "__main__":
    main()
