"""Run only inside the disposable cluster created by postgres.sh."""
import os
import signal
import subprocess
import time

assert os.environ["PGHOST"].startswith("/tmp/twin.")
query = ["psql", "-X", "-d", "dst", "-Atc"]


def active():
    return subprocess.check_output(query + [
        "SELECT wait_event FROM pg_stat_activity WHERE application_name = 'supatwin'"
    ]).strip()


locker = subprocess.Popen(query + ["BEGIN; LOCK auth.users; SELECT pg_sleep(30)"])
with open(os.environ["HOME"] + "/output", "w") as log:
    clone = subprocess.Popen(["./supatwin"], stdout=log, stderr=subprocess.STDOUT,
                             start_new_session=True)
    try:
        for _ in range(120):
            if active() == b"relation":
                break
            time.sleep(0.1)
        else:
            raise AssertionError("Restore did not reach the blocked lock")
        os.killpg(clone.pid, signal.SIGINT)
        assert clone.wait(timeout=8) == 130
        for _ in range(30):
            if not active():
                break
            time.sleep(0.1)
        assert not active()
    finally:
        if clone.poll() is None:
            clone.terminate()
            clone.wait(timeout=10)
        locker.send_signal(signal.SIGINT)
        locker.wait(timeout=5)
