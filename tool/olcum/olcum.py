"""Kayıt süresi ölçümünü emülatörde çalıştırır (sahte veri, gerçek telefona dokunmaz).

    python tool/olcum/olcum.py emulator-5554 --yil 0 1 3 5 --tekrar 3

Önce olcum.dart'ın profile sürümü kurulmalı; derleme komutu o dosyada.
Emülatördeki uygulamanın bütün kayıtlarının üzerine yazar.
"""

import argparse
import json
import statistics
import subprocess
import sys
import time

from sahte_veri import PACKAGE, as_xml, make_values, push


def run(serial):
    adb = ["adb", "-s", serial]
    subprocess.run([*adb, "shell", "am", "force-stop", PACKAGE], check=True)
    subprocess.run([*adb, "logcat", "-c"], check=True)
    subprocess.run(
        [*adb, "shell", "am", "start", "-W", "-n", f"{PACKAGE}/.MainActivity"],
        check=True, capture_output=True,
    )
    for _ in range(120):
        log = subprocess.run(
            [*adb, "logcat", "-d", "-s", "flutter"], check=True, capture_output=True
        ).stdout.decode("utf8", "replace")
        if "OLCUM_BITTI" in log:
            parts = [line.split("OLCUM ", 1)[1] for line in log.splitlines() if "OLCUM " in line]
            return json.loads("".join(part.rstrip("\r") for part in parts))
        time.sleep(0.5)
    sys.exit("Ölçüm bitmedi:\n" + log[-2000:])


def show(values):
    return f"{statistics.median(values):.0f} (en çok {max(values):.0f})"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("serial")
    parser.add_argument("--yil", type=int, nargs="+", default=[1, 3, 5])
    parser.add_argument("--tekrar", type=int, default=3)
    args = parser.parse_args()
    print("yıl | veri KB | soğuk okuma | okuma | okuma donma | öğün | öğün donma | su | su donma | yedek | yedek donma | yedek KB", flush=True)
    for years in args.yil:
        # 0 yıl: karşılaştırma için 1 günlük kayıt.
        data = as_xml(make_values(max(years * 365, 1)))
        runs = []
        for _ in range(args.tekrar):
            push(args.serial, data)  # her çalıştırma aynı veriyle başlar
            runs.append(run(args.serial))
        assert all(r["days"] == max(years * 365, 1) for r in runs), "veri okunmadı"
        def every(key):
            return [value for r in runs for value in r[key]]
        cells = [str(years), f"{len(data) / 1024:.0f}", show([r["init"] for r in runs])]
        for key in ["load", "loadBlocked", "addMeal", "addMealBlocked", "addWater", "addWaterBlocked", "backup", "backupBlocked"]:
            cells.append(show(every(key)))
        print(" | ".join([*cells, f"{runs[0]['backupBytes'] / 1024:.0f}"]), flush=True)
