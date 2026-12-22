"""Captures Grafana and Prometheus pages. Run in the hms-selenium image on the minikube network."""
import sys
import time

from selenium import webdriver

out, minutes = sys.argv[1], sys.argv[2]
G = f"http://minikube:30030/d/hms/hms?orgId=1&from=now-{minutes}m&to=now&kiosk"
pages = {
    "grafana_dashboard": (G, 1500, 1250),
    "prometheus_targets": ("http://minikube:30090/targets", 1400, 1000),
    "app_on_kubernetes": ("http://minikube:30080/login", 1366, 850),
}
for panel in (1, 2, 3, 4, 5, 6):
    pages[f"grafana_panel{panel}"] = (f"{G}&viewPanel={panel}", 1300, 600)
options = webdriver.ChromeOptions()
for arg in ("--headless=new", "--no-sandbox", "--disable-dev-shm-usage"):
    options.add_argument(arg)
driver = webdriver.Chrome(options=options)
for name, (url, width, height) in pages.items():
    driver.set_window_size(width, height)
    driver.get(url)
    time.sleep(6)
    driver.save_screenshot(f"{out}/{name}.png")
    print(name, driver.title)
driver.quit()
