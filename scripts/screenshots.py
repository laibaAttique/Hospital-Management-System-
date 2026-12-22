"""Captures Grafana and Prometheus pages. Run in the hms-selenium image on the minikube network."""
import sys
import time

from selenium import webdriver
from selenium.webdriver.support.ui import WebDriverWait

out, start, end = sys.argv[1:4]  # start and end: epoch milliseconds
G = f"http://minikube:30030/d/hms/hms?orgId=1&from={start}&to={end}&kiosk"
pages = {
    "grafana_dashboard": (G, 1500, 1350),
    "prometheus_targets": ("http://minikube:30090/targets", 1400, 1000),
}
for panel in (1, 3, 5, 6):
    pages[f"grafana_panel{panel}"] = (f"{G}&viewPanel={panel}", 1300, 600)
options = webdriver.ChromeOptions()
for arg in ("--headless=new", "--no-sandbox", "--disable-dev-shm-usage"):
    options.add_argument(arg)
driver = webdriver.Chrome(options=options)
for name, (url, width, height) in pages.items():
    driver.set_window_size(width, height)
    driver.get(url)
    if "grafana" in name:  # wait until charts are drawn and no query is running
        drawn = "return document.querySelectorAll('canvas').length > 0 && !document.body.innerText.includes('Cancel')"
        WebDriverWait(driver, 90).until(lambda d: d.execute_script(drawn))
    time.sleep(4)
    driver.save_screenshot(f"{out}/{name}.png")
    print(name, driver.title)
driver.quit()
