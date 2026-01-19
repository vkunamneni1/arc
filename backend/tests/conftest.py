"""
A.R.C. Backend Test Configuration
"""

import pytest
import sys
from pathlib import Path

# Add app directory to path
app_dir = Path(__file__).parent.parent / "app"
sys.path.insert(0, str(app_dir))


@pytest.fixture(scope="session")
def anyio_backend():
    return "asyncio"
