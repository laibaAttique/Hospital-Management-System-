import os
from pathlib import Path

import pytest
from selenium import webdriver

REPORTS = Path(os.environ.get("REPORT_DIR", "/reports"))


@pytest.fixture
def driver():
    options = webdriver.ChromeOptions()
    for arg in ("--headless=new", "--no-sandbox", "--disable-dev-shm-usage", "--window-size=1366,900"):
        options.add_argument(arg)
    drv = webdriver.Chrome(options=options)
    yield drv
    drv.quit()


@pytest.hookimpl(hookwrapper=True)
def pytest_runtest_makereport(item, call):
    """Save a screenshot of every test: failures for debugging, passes as evidence."""
    report = (yield).get_result()
    drv = item.funcargs.get("driver")
    if report.when == "call" and drv:
        folder = REPORTS / ("failures" if report.failed else "screenshots")
        folder.mkdir(parents=True, exist_ok=True)
        drv.save_screenshot(str(folder / f"{item.name}.png"))
