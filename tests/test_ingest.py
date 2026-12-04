import pandas as pd

from src.ingest import validate


def make(*rows):
    return pd.DataFrame(
        rows, columns=["event_id", "user_id", "event_type", "event_timestamp"]
    )


GOOD = ("E1", "U1", "click", "2026-10-31 09:00:00")


def test_good_row_is_accepted():
    valid, rejected, _ = validate(make(GOOD))
    assert len(valid) == 1
    assert rejected.empty


def test_bad_rows_are_rejected():
    df = make(
        ("E1", None, "click", "2026-10-31 09:00:00"),
        ("E2", "U1", "invalid_event", "2026-10-31 09:00:00"),
        ("E3", "U1", "click", "invalid_date"),
    )
    valid, rejected, _ = validate(df)
    assert valid.empty
    assert len(rejected) == 3


def test_duplicates_are_rejected_once():
    valid, rejected, duplicates = validate(make(GOOD, GOOD))
    assert len(valid) == len(rejected) == len(duplicates) == 1


def test_sample_dataset_counts():
    valid, rejected, duplicates = validate(pd.read_csv("data/raw/audience_events.csv"))
    assert (len(valid), len(rejected), len(duplicates)) == (10, 4, 1)
