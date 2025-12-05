from contextlib import contextmanager

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, Session

from server.app.core.config import settings


engine = create_engine(settings.DATABASE_URL)
SessionLocal = sessionmaker(bind=engine, autocommit=False, autoflush=False)

@contextmanager
def get_session() -> Session:
    session = SessionLocal()
    try:
        yield session 
        session.commit()
    except Exception:
        session.rollback()
    finally:
        session.close()


