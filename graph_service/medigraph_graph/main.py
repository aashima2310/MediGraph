from pathlib import Path
from typing import Any, Protocol

from fastapi import FastAPI, HTTPException

from .graph import build_graph
from .repositories import FixtureGraphRepository, Neo4jGraphRepository


class Repository(Protocol):
    def profile(self, profile_id: str) -> dict[str, str] | None: ...
    def records(self, profile_id: str) -> list[dict[str, Any]]: ...


def create_app(repository: Repository) -> FastAPI:
    app = FastAPI(title="MediGraph graph service")

    @app.get("/health")
    def health() -> dict[str, str]:
        return {"status": "ok"}

    @app.get("/graph/{profile_id}")
    def graph(profile_id: str) -> dict:
        profile = repository.profile(profile_id)
        if profile is None:
            raise HTTPException(status_code=404, detail="Profile not found")
        return build_graph(profile, repository.records(profile_id))

    return app


def create_neo4j_app(driver: Any, database: str | None = None) -> FastAPI:
    return create_app(Neo4jGraphRepository(driver, database))


fixture = Path(__file__).resolve().parents[2] / "medigraph/assets/mock/family.json"
app = create_app(FixtureGraphRepository(fixture))
