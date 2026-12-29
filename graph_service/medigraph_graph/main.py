from contextlib import asynccontextmanager
import os
from pathlib import Path
from typing import Any, Protocol

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from .graph import build_graph
from .repositories import FixtureGraphRepository, Neo4jGraphRepository

load_dotenv()


class Repository(Protocol):
    def profile(self, profile_id: str) -> dict[str, str] | None: ...
    def records(self, profile_id: str) -> list[dict[str, Any]]: ...


class SyncGraphRequest(BaseModel):
    profile_id: str
    profile_name: str = "Self"
    documents: list[dict[str, Any]] = Field(default_factory=list)
    facts: list[dict[str, Any]] = Field(default_factory=list)


def _check_sync_token(request: Request) -> None:
    expected = os.environ.get("GRAPH_SYNC_TOKEN", "").strip()
    if not expected:
        return
    provided = request.headers.get("x-sync-token", "").strip()
    if provided != expected:
        raise HTTPException(status_code=401, detail="Invalid sync token")


def _configure_cors(app: FastAPI) -> None:
    cors_env = os.environ.get("CORS_ORIGINS", "").strip()
    if cors_env:
        origins = [o.strip() for o in cors_env.split(",") if o.strip()]
        app.add_middleware(
            CORSMiddleware,
            allow_origins=origins,
            allow_credentials="*" not in origins,
            allow_methods=["*"],
            allow_headers=["*"],
        )
    else:
        app.add_middleware(
            CORSMiddleware,
            allow_origin_regex=r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
            allow_credentials=True,
            allow_methods=["*"],
            allow_headers=["*"],
        )


def create_app(
    repository: Repository,
    *,
    backend: str = "fixture",
    lifespan: Any = None,
) -> FastAPI:
    app = FastAPI(title="MediGraph graph service", lifespan=lifespan)
    _configure_cors(app)

    @app.get("/health")
    def health() -> dict[str, str]:
        return {"status": "ok", "backend": backend}

    @app.get("/graph/{profile_id}")
    def graph(profile_id: str) -> dict:
        profile = repository.profile(profile_id)
        if profile is None:
            raise HTTPException(status_code=404, detail="Profile not found")
        return build_graph(profile, repository.records(profile_id))

    @app.get("/graph/{profile_id}/test/{test_name}")
    def test_history(profile_id: str, test_name: str) -> dict:
        profile = repository.profile(profile_id)
        if profile is None:
            raise HTTPException(status_code=404, detail="Profile not found")
        if not hasattr(repository, "test_history"):
            return {"profile_id": profile_id, "test_name": test_name, "history": []}
        return {
            "profile_id": profile_id,
            "test_name": test_name,
            "history": repository.test_history(profile_id, test_name),
        }

    @app.post("/graph/sync")
    def sync_graph(req: SyncGraphRequest, request: Request) -> dict:
        _check_sync_token(request)
        if not hasattr(repository, "sync_profile_snapshot"):
            raise HTTPException(
                status_code=501,
                detail="Sync requires a Neo4j-backed graph repository.",
            )
        counts = repository.sync_profile_snapshot(
            profile_id=req.profile_id,
            profile_name=req.profile_name,
            documents=req.documents,
            facts=req.facts,
        )
        return {"status": "synced", "profile_id": req.profile_id, **counts}

    @app.delete("/graph/documents/{doc_id}")
    def delete_document(doc_id: str, request: Request) -> dict:
        _check_sync_token(request)
        if not hasattr(repository, "delete_document"):
            raise HTTPException(
                status_code=501,
                detail="Delete requires a Neo4j-backed graph repository.",
            )
        repository.delete_document(doc_id)
        return {"status": "deleted", "doc_id": doc_id}

    return app


def create_neo4j_app(driver: Any, database: str | None = None) -> FastAPI:
    return create_app(Neo4jGraphRepository(driver, database), backend="neo4j")


def create_app_from_env(fixture_path: Path | None = None) -> FastAPI:
    uri = os.environ.get("NEO4J_URI", "").strip()
    user = (
        os.environ.get("NEO4J_USERNAME") or os.environ.get("NEO4J_USER") or ""
    ).strip()
    password = os.environ.get("NEO4J_PASSWORD", "").strip()
    database = os.environ.get("NEO4J_DATABASE", "").strip() or None

    if uri and user and password:
        try:
            import truststore

            truststore.inject_into_ssl()
        except ImportError:
            pass
        from neo4j import GraphDatabase

        driver = GraphDatabase.driver(uri, auth=(user, password))
        repo = Neo4jGraphRepository(driver, database=database)

        @asynccontextmanager
        async def lifespan(_app: FastAPI):
            repo.ensure_constraints()
            try:
                yield
            finally:
                driver.close()

        return create_app(repo, backend="neo4j", lifespan=lifespan)

    default_fixture = fixture_path or (
        Path(__file__).resolve().parents[2] / "medigraph/assets/mock/family.json"
    )
    return create_app(FixtureGraphRepository(default_fixture), backend="fixture")


app = create_app_from_env()
