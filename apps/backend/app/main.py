"""Entry point of the API: `uvicorn app.main:app`."""

import logging

import fastapi

from app import config
from app import telemetry
from app.api.v1 import todos


def create_app() -> fastapi.FastAPI:
    """Builds the FastAPI application.

    Returns:
        The configured application.
    """
    logging.basicConfig(
        level=config.get_settings().log_level,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    app = fastapi.FastAPI(
        title="To-do API",
        version="0.1.0",
        # Operation ids are the endpoint function names, so the generated
        # TypeScript client exposes them as e.g. `listTodos` and `createTodo`.
        generate_unique_id_function=lambda route: route.name,
    )
    app.include_router(todos.router, prefix="/api/v1")

    @app.get("/healthz", include_in_schema=False)
    def healthz() -> dict[str, str]:
        return {"status": "ok"}

    telemetry.setup(app, service_name="backend")
    return app


app = create_app()
