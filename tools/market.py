"""Replay the selected 45 universe panel. Run with python3; no API keys or dependencies.
Only edits the target directory; use a fresh path for a new comparison.
"""
import argparse
import collections
import csv
from datetime import datetime, timezone
import json
from pathlib import Path
import time
import urllib.request
import uuid
from statistics import mean, median


def fetch(url):
    with urllib.request.urlopen(url, timeout=25) as response:
        return response.read().decode("utf-8")


def write(out, name, rows):
    with (out / name).open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        for row in rows:
            # Dynamic user-controlled display names may be opened in spreadsheet software.
            writer.writerow({k: "'" + v if isinstance(v, str) and v.lstrip().startswith(("=", "-", "+", "@"))
                             else v for k,v in row.items()})


def collect(out, ids, anchor, raw=None):
    def get(url, key):
        return (raw / key).read_text(encoding="utf-8") if raw else fetch(url)

    regions, summary, ranks, votes = [], [], {}, {}
    for device, key in zip(["computer", "low_end_phone", "high_end_phone"], ["rbx", "mob0", "mob3"]):
        path = "https://apis.roblox.com/explore-api/v1/get-sorts?sessionId=" + str(uuid.uuid4())
        url = path + "&age=all&country=us&device=" + device
        charts = json.loads(get(url, key))["sorts"]
        for chart in charts:
            if not chart.get("games"):
                continue
            assert chart["sortId"] == "top-playing-now" or chart["appliedFilters"] == f"device={device},age=all,country=us"
            label = chart["sortId"]
            idx = {g["universeId"]: index for index, g in enumerate(chart["games"], 1)}
            counts = collections.Counter(g["genreL1"] for g in chart["games"])
            summary.append(dict(device=device, chart=label, total=len(chart["games"]), counts=counts))
            ranks[device, label] = idx
            if device == "computer":
                regions.append(label)
            for game in chart["games"]:
                votes.setdefault(game["universeId"], (game["totalUpVotes"], game["totalDownVotes"],
                                                       game.get("contentMaturity", "")))
    all_genres = sorted(set().union(*(s["counts"] for s in summary)))
    write(out, "charts.csv", [dict(device=s["device"], chart=s["chart"], total=s["total"],
                                   **{g:s["counts"][g] for g in all_genres}) for s in summary])
    url = "https://games.roblox.com/v1/games?universeIds=" + ",".join(map(str, ids))
    games = json.loads(get(url, "info"))["data"]
    assert sorted(item["id"] for item in games) == sorted(ids)
    stats, series, listings, positions = [], [], [], []
    for game in games:
        uid = game["id"]
        name = game["name"].strip()
        pid = game["rootPlaceId"]
        up, down, maturity = votes.get(uid, (None, None, ""))
        history = f"https://www.rolimons.com/game/{pid}"
        passes = f"https://apis.roblox.com/game-passes/v1/universes/{uid}/game-passes?passView=Full&pageSize=50"
        if not raw:
            time.sleep(0.8)
        first, more = None, None
        try:
            p = json.loads(get(passes, "passs/" + str(uid)))
            available = [gp for gp in p["gamePasses"] if gp["isForSale"]]
            first = len(available)
            more = bool(p["nextPageToken"])
            for gp in available:
                listings.append(dict(universe=uid, title=name, offer=gp["name"], robux=gp.get("price"),
                                     url="https://www.roblox.com/game-pass/" + str(gp["id"])))
        except (OSError, ValueError, KeyError) as err:
            print("passes unavailable", uid, err)
        recent, previous, durations = [], [], []
        try:
            doc = get(history, "rolis/" + str(uid))
            sample, _ = json.JSONDecoder().raw_decode(doc.split('game_history_json" type="application/json">')[1].lstrip())
            values = {ts:(ccu, dur) for ts, ccu, dur in zip(sample["timestamps"], sample["players"], sample["avg_playtime"])}
            for hour in range(1, 337):
                ts = anchor - hour * 3600
                val, dur = values.get(ts, (None, None))
                if val is None:
                    continue
                if hour <= 168:
                    recent.append(val)
                    if dur:
                        durations.append(dur)
                else:
                    previous.append(val)
                series.append(dict(universe=uid, utc_hour=ts, ccu=val, estimated_minutes=dur))
        except (OSError, KeyError, IndexError, ValueError) as err:
            print("history unavailable", uid, err)
        a = round(mean(recent), 1) if len(recent) >= 160 else None
        b = round(mean(previous), 1) if len(previous) >= 160 else None
        stats.append(dict(universe=uid, name=name, genre=game["genre_l1"], subgenre=game["genre_l2"],
                          maturity=maturity, ccu=game["playing"], visits=game["visits"],
                          week_mean=a, prior_week_mean=b, change_pct=round(100*(a/b-1), 1) if b and a else None,
                          hours=len(recent), prior_hours=len(previous),
                          median_est_minutes=round(median(durations), 1) if len(durations) >= 160 else None,
                          likes_pct=round(100*up/(up+down), 1) if up and down is not None else None,
                          up=up, down=down, favorites=game["favoritedCount"], created=game["created"][:10],
                          updated=game["updated"][:10], server_cap=game["maxPlayers"],
                          passes_listed=first, more_pages=more, creator=game["creator"]["name"],
                          url=f"https://www.roblox.com/games/{pid}", history=history, catalog=passes))
        for device in ["computer", "low_end_phone", "high_end_phone"]:
            positions.append(dict(universe=uid, name=name, device=device,
                                  **{label:ranks[device, label].get(uid) for label in regions}))
    assert len(stats)==len(set(ids))
    write(out, "panel.csv", stats)
    write(out, "ranks.csv", positions)
    if listings:
        write(out, "passes.csv", listings)
    if series:
        write(out, "hourly.csv", series)
    (out/"capture.txt").write_text(f"Window end (exclusive) {datetime.fromtimestamp(anchor,timezone.utc).isoformat()}\n"
                                   f"Metadata and totals {url}\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination",type=Path)
    args=parser.parse_args()
    panel = Path(__file__).resolve().parents[1] / "project-vault/research/panel.csv"
    with panel.open(encoding="utf-8") as src:
        selected = [int(r["universe"]) for r in csv.DictReader(src)]
    args.destination.mkdir(exist_ok=False, parents=True)
    collect(args.destination, selected, int(time.time() // 3600 * 3600))
