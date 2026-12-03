"""Database engine and per-request sessions."""

from collections.abc import Iterator

import sqlalchemy
from sqlalchemy import orm

from app import config

engine = sqlalchemy.create_engine(
    config.get_settings().database_url, pool_pre_ping=True
)
_session_factory = orm.sessionmaker(engine, expire_on_commit=False)


class Base(orm.DeclarativeBase):
    """Base class of every ORM model."""


def get_session() -> Iterator[orm.Session]:
    """Yields a session that is closed once the request is done.

    Yields:
        A new database session.
    """
    with _session_factory() as session:
        yield session
