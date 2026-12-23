"""Emülatöre sahte kayıt yazar. Gerçek veri kullanılmaz, gerçek telefona dokunmaz.

    python tool/olcum/sahte_veri.py emulator-5554 --gun 365

Uygulamanın debug ya da profile sürümü kurulu olmalı (run-as gerekir).
Uygulamanın o emülatördeki bütün kayıtlarının üzerine yazar.
"""

import argparse
import json
import random
import subprocess
import sys
from datetime import date, datetime, timedelta
from xml.sax.saxutils import escape

PACKAGE = "com.voxellence.besin"
PREFS = "shared_prefs/FlutterSharedPreferences.xml"
FOODS = [
    # ad, kcal, protein, karbonhidrat, yağ (1 porsiyon)
    ("Yumurta", 78, 6.3, 0.6, 5.3),
    ("Yulaf ezmesi", 150, 5, 27, 3),
    ("Tavuk göğsü", 165, 31, 0, 3.6),
    ("Pirinç pilavı", 205, 4.3, 45, 0.4),
    ("Yoğurt", 95, 5.3, 7, 5),
    ("Muz", 105, 1.3, 27, 0.4),
    ("Mercimek çorbası", 180, 9, 28, 4),
    ("Badem", 164, 6, 6, 14),
    ("Peynirli sandviç", 320, 15, 34, 14),
]
HOURS = [8, 10, 13, 16, 19, 22]
TYPES = [0, 3, 1, 3, 2, 4]  # MealType sıra numaraları


def make_days(days, today, rng):
    goals = {"calories": 2000.0, "protein": 120.0, "carbs": 250.0, "fat": 65.0}
    logs, weights = {}, []
    for back in range(days - 1, -1, -1):
        day = today - timedelta(days=back)
        midnight = datetime(day.year, day.month, day.day)
        meals = []
        for i, hour in enumerate(HOURS):
            name, kcal, protein, carbs, fat = rng.choice(FOODS)
            quantity = rng.choice([1, 1, 1.5, 2, 2.5])
            minute = rng.randrange(60)
            meals.append(
                {
                    "id": f"{day:%Y%m%d}{i}",
                    "name": name,
                    "calories": kcal * quantity,
                    "protein": protein * quantity,
                    "carbs": carbs * quantity,
                    "fat": fat * quantity,
                    "timestamp": (midnight + timedelta(hours=hour, minutes=minute)).isoformat(),
                    "mealTimeHour": hour,
                    "mealTimeMinute": minute,
                    "mealType": TYPES[i],
                    "isFavorite": False,
                    "quantity": float(quantity),
                    "barcode": None,
                    "extraNutrients": {},
                }
            )
        logs[f"{day:%Y-%m-%d}"] = {
            "date": midnight.isoformat(),
            "meals": meals,
            "goals": goals,
            "workoutType": rng.choice([0, 1, 2, 3, 4, 4, 8]),
            "isCheatDay": back > 0 and rng.random() < 0.04,
            "waterIntake": 250 * rng.randrange(3, 11),
        }
        if back % 2 == 0:
            weights.append(
                {
                    "date": midnight.isoformat(),
                    "weightKg": round(78 + back * 0.01 + rng.uniform(-0.7, 0.7), 1),
                }
            )
    return goals, logs, weights


def make_values(days, today=None, seed=1):
    today = today or date.today()
    goals, logs, weights = make_days(days, today, random.Random(seed))
    foods = [
        {
            "id": f"food_{i}",
            "name": name,
            "calories": float(kcal),
            "protein": float(protein),
            "carbs": float(carbs),
            "fat": float(fat),
            "barcode": None,
            "extraNutrients": {},
            "categoryId": None,
            "createdAt": f"{today:%Y-%m-%d}T08:00:00",
        }
        for i, (name, kcal, protein, carbs, fat) in enumerate(FOODS)
    ]
    return {
        "daily_logs": logs,
        "weight_logs": weights,
        "default_goals": goals,
        "saved_foods": foods,
    }


def as_xml(values):
    lines = ["<?xml version='1.0' encoding='utf-8' standalone='yes' ?>", "<map>"]
    for key, value in values.items():
        text = escape(json.dumps(value, ensure_ascii=False, separators=(",", ":")), {'"': "&quot;"})
        lines.append(f'    <string name="flutter.{key}">{text}</string>')
    return "\n".join([*lines, "</map>", ""]).encode()


def push(serial, xml):
    if not serial.startswith("emulator-"):
        sys.exit("Yalnızca emülatörde çalışır.")
    adb = ["adb", "-s", serial]
    subprocess.run([*adb, "shell", "am", "force-stop", PACKAGE], check=True)
    command = f"run-as {PACKAGE} sh -c 'mkdir -p shared_prefs && cat > {PREFS}'"
    subprocess.run([*adb, "shell", "-T", command], input=xml, check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("serial")
    parser.add_argument("--gun", type=int, default=365)
    args = parser.parse_args()
    data = as_xml(make_values(args.gun))
    push(args.serial, data)
    print(f"{args.gun} gün, {len(data) / 1024:.0f} KB")
