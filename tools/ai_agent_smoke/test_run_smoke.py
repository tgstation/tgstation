import http.client
import json
import re
import tempfile
import threading
import time
import unittest
from pathlib import Path
from unittest.mock import patch

from run_smoke import (
    TEST_NAME,
    local_origin,
    run,
    verify_crew_manifest_result,
    verify_observations,
    wait_until,
)


def observation(round_id, tick_id, *, event=False, result=False, manifest_result=False):
    output = {
        "round_id": round_id,
        "tick_id": tick_id,
        "events": [{
            "type": "radio",
            "text": "<crew_radio>[smoke] respond</crew_radio>",
            "event_id": f"e{tick_id}",
        }] if event else [],
        "action_results": [{
            "type": "say_radio", "ok": True, "action_index": 0, "response_tick_id": tick_id - 1
        }] if result else [],
    }
    if manifest_result:
        output["action_results"].append({
            "type": "crew_manifest",
            "ok": True,
            "action_index": 0,
            "response_tick_id": tick_id - 1,
            "crew_manifest": {"crew": [{"name": "Smoke AI", "job": "Captain"}]},
        })
    return output


class SmokeRunnerTest(unittest.TestCase):
    def test_wait_fails_on_timeout_or_game_exit(self):
        class Game:
            returncode = 1

            def poll(self):
                return self.returncode

        with self.assertRaisesRegex(TimeoutError, "timed out waiting for startup"):
            wait_until(lambda: False, Game(), time.monotonic() - 1, "startup")
        with self.assertRaisesRegex(RuntimeError, "game exited before startup"):
            wait_until(lambda: False, Game(), time.monotonic() + 1, "startup")

    def test_requires_radio_events_and_successful_results_from_the_same_round(self):
        complete = [
            observation("round", 1, event=True),
            observation("round", 2, result=True),
            observation("round", 3, event=True),
            observation("round", 4, result=True),
        ]
        self.assertTrue(verify_observations(complete, "round"))
        self.assertFalse(verify_observations(complete, "another-round"))
        self.assertFalse(verify_observations(complete[:-1], "round"))
        complete[-1]["round_id"] = "another-round"
        self.assertFalse(verify_observations(complete, "round"))

    def test_rejects_failed_results_and_non_radio_events(self):
        observations = [observation("round", tick, event=True, result=True) for tick in range(1, 5)]
        observations[0]["events"][0]["type"] = "speech"
        observations[1]["action_results"][0]["ok"] = False
        observations[3]["action_results"][0]["ok"] = False
        self.assertFalse(verify_observations(observations, "round"))

    def test_replays_and_results_before_events_do_not_count(self):
        first = observation("round", 2, event=True)
        first_result = observation("round", 3, result=True)
        self.assertFalse(verify_observations([first, first, first_result, first_result], "round"))
        self.assertFalse(verify_observations([
            observation("round", 1, result=True),
            first,
            first_result,
            observation("round", 4, event=True),
        ], "round"))

    def test_requires_matching_correlation_and_distinct_utterances(self):
        complete = [
            observation("round", 1, event=True),
            observation("round", 2, result=True),
            observation("round", 3, event=True),
            observation("round", 4, result=True),
        ]
        for field in ("event_id",):
            with self.subTest(field=field):
                broken = json.loads(json.dumps(complete))
                del broken[0]["events"][0][field]
                self.assertFalse(verify_observations(broken, "round"))
        for field in ("response_tick_id", "action_index"):
            with self.subTest(field=field):
                broken = json.loads(json.dumps(complete))
                del broken[1]["action_results"][0][field]
                self.assertFalse(verify_observations(broken, "round"))
        broken = json.loads(json.dumps(complete))
        broken[3]["action_results"][0]["response_tick_id"] = 1
        self.assertFalse(verify_observations(broken, "round"))
        broken = json.loads(json.dumps(complete))
        broken[2]["events"][0]["event_id"] = "e1"
        self.assertFalse(verify_observations(broken, "round"))

    def test_requires_a_correlated_well_formed_manifest_ui_result(self):
        observations = [observation("round", 5, manifest_result=True)]
        self.assertTrue(verify_crew_manifest_result(observations, "round"))
        self.assertFalse(verify_crew_manifest_result(observations, "other-round"))
        observations[0]["action_results"][0]["crew_manifest"]["crew"] = [
            {"name": "Smoke AI"},
        ]
        self.assertFalse(verify_crew_manifest_result(observations, "round"))
        observations[0]["action_results"][0]["crew_manifest"]["crew"] = [
            {"name": "Smoke AI", "job": "Captain"},
        ]
        self.assertTrue(verify_crew_manifest_result(observations, "round"))
        observations[0]["action_results"][0]["crew_manifest"]["crew"] = None
        self.assertFalse(verify_crew_manifest_result(observations, "round"))

    def test_service_origins_must_be_loopback_without_credentials(self):
        self.assertEqual(local_origin("http://127.0.0.1:8000/"), "http://127.0.0.1:8000")
        for value in (
            "http://localhost.example:8000",
            "http://user:password@localhost",
            "http://localhost/path",
            "https://localhost",
        ):
            with self.subTest(value=value), self.assertRaises(ValueError):
                local_origin(value)

    def test_runner_coordinates_faults_and_requires_clean_game_evidence(self):
        observations = [
            observation("round", 1, event=True),
            observation("round", 2, result=True),
            observation("round", 3, event=True),
            observation("round", 4, result=True, manifest_result=True),
        ]

        class FakeGame:
            produce_sentinel = True

            def __init__(self, _command, *, cwd, env):
                self.cwd = Path(cwd)
                self.directory = self.cwd / "data" / "ai_agent_smoke"
                config = (self.cwd / "config" / "config.txt").read_text()
                self.port = int(re.search(r"AI_AGENT_URL http://127\.0\.0\.1:(\d+)", config)[1])
                self.returncode = None
                self.stopped = threading.Event()
                self.thread = threading.Thread(target=self.drive)
                self.thread.start()

            def phase(self, name):
                if name == "results":
                    (self.directory / "results.round").write_text("round")
                (self.directory / name).write_text("ready")
                deadline = time.monotonic() + 5
                while not (self.directory / f"{name}.ack").exists():
                    if self.stopped.wait(0.01) or time.monotonic() >= deadline:
                        raise TimeoutError(name)

            def request(self):
                connection = http.client.HTTPConnection("127.0.0.1", self.port, timeout=2)
                try:
                    connection.request("POST", "/tick", b"{}")
                    response = connection.getresponse()
                    return response.read()
                finally:
                    connection.close()

            def drive(self):
                try:
                    self.phase("unavailable")
                    try:
                        self.request()
                    except http.client.RemoteDisconnected:
                        pass
                    else:
                        raise AssertionError("unavailable request unexpectedly succeeded")
                    self.phase("forward")
                    self.phase("malformed")
                    for _ in range(2):
                        if self.request() != b'{"version":1,"tick_id":':
                            raise AssertionError("malformed response was not delivered")
                    self.phase("recovery")
                    self.phase("results")
                    (self.cwd / "data" / "unit_tests.json").write_text(json.dumps({TEST_NAME: {"status": 0}}))
                    if self.produce_sentinel:
                        (self.cwd / "data" / "logs" / "ci" / "clean_run.lk").touch()
                    (self.directory / "complete").write_text("ready")
                    self.returncode = 0
                except Exception:
                    self.returncode = 1

            def poll(self):
                return self.returncode

            def wait(self, timeout=None):
                self.thread.join(timeout)
                if self.thread.is_alive():
                    raise TimeoutError("fake game did not exit")
                return self.returncode

            def terminate(self):
                self.stopped.set()

        def fake_json(url):
            if url.endswith("/observations"):
                return observations
            return {"status": "ok"} if url.startswith("http://127.0.0.1:1/") else {"ok": True}

        for produce_sentinel in (True, False):
            with self.subTest(produce_sentinel=produce_sentinel), tempfile.TemporaryDirectory() as temporary:
                FakeGame.produce_sentinel = produce_sentinel
                game_dir = Path(temporary)
                (game_dir / "config").mkdir()
                (game_dir / "data" / "logs" / "ci").mkdir(parents=True)
                config = game_dir / "config" / "config.txt"
                config.write_text("test config\n")
                deadlines = {}

                def record_wait(predicate, game, deadline, description):
                    deadlines[description] = deadline - time.monotonic()
                    wait_until(predicate, game, deadline, description)

                timeout = 1000 if produce_sentinel else 10
                with patch("run_smoke.read_json", side_effect=fake_json), \
                        patch("run_smoke.subprocess.Popen", FakeGame), \
                        patch("run_smoke.wait_until", side_effect=record_wait):
                    if produce_sentinel:
                        run(game_dir, "http://127.0.0.1:1", "http://127.0.0.1:2", "fake", timeout)
                    else:
                        with self.assertRaisesRegex(RuntimeError, "runtime-free"):
                            run(game_dir, "http://127.0.0.1:1", "http://127.0.0.1:2", "fake", timeout)
                if produce_sentinel:
                    self.assertGreater(deadlines["game phase unavailable"], 590)
                    self.assertLessEqual(deadlines["game phase unavailable"], 600)
                    self.assertGreater(deadlines["game phase recovery"], 170)
                    self.assertLessEqual(deadlines["game phase recovery"], 180)
                    self.assertLessEqual(deadlines["game phase forward"], 90)
                else:
                    self.assertLessEqual(deadlines["game phase unavailable"], timeout)
                    self.assertLessEqual(deadlines["game phase recovery"], timeout)
                self.assertEqual(config.read_text(), "test config\n")


if __name__ == "__main__":
    unittest.main()
