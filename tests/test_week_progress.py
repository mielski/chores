import importlib
import sys
from pathlib import Path
from types import SimpleNamespace

import pytest


SRC_PATH = Path(__file__).resolve().parents[1] / "src"
sys.path.insert(0, str(SRC_PATH))


class MemoryStateStore:
    def __init__(self):
        self.start_date = None
        self.data = {
            "Milou": {"choreList": [{"name": "Dishes", "date": "2026-12-01"}]},
            "Luca": {"choreList": []},
        }

    def get_week_start_date(self):
        return self.start_date

    def set_week_start_date(self, start_date):
        self.start_date = start_date

    def load(self):
        return self.data

    def save(self, data):
        self.data = data
        return True

    def reset(self):
        self.data = {
            "Milou": {"choreList": []},
            "Luca": {"choreList": []},
        }
        return self.data


class MemoryAllowanceRepository:
    def __init__(self):
        self.transactions = []

    def get_account(self, user_id):
        return {
            "settings": {
                "weeklyAllowance": 2.0,
                "bonusPerExtraTask": 0.5,
                "tasksPerWeek": 7,
                "maximumExtraTasks": 4,
            }
        }

    def add_transaction(self, **transaction):
        self.transactions.append(transaction)


@pytest.fixture
def app_module(monkeypatch):
    monkeypatch.setenv("APP_USERNAME", "test-user")
    monkeypatch.setenv("APP_PASSWORD", "test-password")
    monkeypatch.setenv("USE_COSMOS_DB", "false")
    module = importlib.import_module("app")
    module.app.config["TESTING"] = True
    module.state_store = MemoryStateStore()
    module.app.config["ALLOWANCE_REPOSITORY"] = MemoryAllowanceRepository()
    return module


def authenticated_client(app_module):
    client = app_module.app.test_client()
    with client.session_transaction() as session:
        session["_user_id"] = "test-user"
        session["_fresh"] = True
    return client


def test_week_start_api_persists_date_without_changing_chores(app_module):
    client = authenticated_client(app_module)
    original_chores = app_module.state_store.load()["Milou"]["choreList"].copy()

    response = client.get("/api/week-start")
    assert response.json["data"]["startDate"] is None

    response = client.put(
        "/api/week-start",
        json={"startDate": "2026-12-08", "localToday": "2026-12-09"},
    )
    assert response.status_code == 200
    assert app_module.state_store.load()["Milou"]["choreList"] == original_chores

    response = client.get("/api/week-start")
    assert response.json["data"]["startDate"] == "2026-12-08"


@pytest.mark.parametrize(
    "start_date, local_today",
    [
        ("2026-12-10", "2026-12-09"),
        ("2026-02-30", "2026-12-09"),
        ("2026-12-08", "not-a-date"),
    ],
)
def test_week_start_api_rejects_invalid_or_future_dates(app_module, start_date, local_today):
    client = authenticated_client(app_module)

    response = client.put(
        "/api/week-start",
        json={"startDate": start_date, "localToday": local_today},
    )

    assert response.status_code == 400
    assert app_module.state_store.get_week_start_date() is None


def test_end_week_resets_chores_and_sets_browser_local_date(app_module):
    client = authenticated_client(app_module)

    response = client.post(
        "/api/end-week",
        json={"localToday": "2026-12-09"},
    )

    assert response.status_code == 200
    assert app_module.state_store.get_week_start_date() == "2026-12-09"
    assert app_module.state_store.load()["Milou"]["choreList"] == []


def test_file_week_date_persists_separately_from_task_state(tmp_path):
    from jsonfile_manager import FileStateStore

    store = FileStateStore()
    store._file_name = str(tmp_path / "household.json")
    store.week_progress_store._file_name = str(tmp_path / "week-progress.json")
    store.set_week_start_date("2026-12-08")

    reloaded = FileStateStore()
    reloaded._file_name = store._file_name
    reloaded.week_progress_store._file_name = store.week_progress_store._file_name

    reloaded.reset()

    assert reloaded.get_week_start_date() == "2026-12-08"


def test_cosmos_week_date_is_shared_across_user_partitions():
    from cosmosdb_manager import CosmosStateStore

    class MemoryContainer:
        def __init__(self):
            self.items = {}

        def read_item(self, item, partition_key):
            return self.items[(item, partition_key)]

        def upsert_item(self, item):
            self.items[(item["id"], item["userId"])] = item

    container = MemoryContainer()
    store = CosmosStateStore(
        SimpleNamespace(state_container=container),
        user_id="household2",
    )

    store.set_week_start_date("2026-12-08")

    assert store.get_week_start_date() == "2026-12-08"
    other_user_store = CosmosStateStore(
        SimpleNamespace(state_container=container),
        user_id="Luca",
    )
    assert other_user_store.get_week_start_date() == "2026-12-08"
    assert container.items[("week-start-date", "global")]["startDate"] == "2026-12-08"
