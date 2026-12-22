import os
import uuid

from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait

BASE_URL = os.environ.get("BASE_URL", "http://frontend:3000")


def wait_for(driver, condition):
    return WebDriverWait(driver, 20).until(condition)


def has_text(driver, text):
    return wait_for(driver, EC.presence_of_element_located((By.XPATH, f"//*[contains(text(), '{text}')]")))


def login(driver, username, password):
    driver.get(f"{BASE_URL}/login")
    wait_for(driver, EC.presence_of_element_located((By.NAME, "username"))).send_keys(username)
    driver.find_element(By.NAME, "password").send_keys(password)
    driver.find_element(By.XPATH, "//button[@type='submit']").click()


def test_login_page_loads(driver):
    driver.get(f"{BASE_URL}/login")
    has_text(driver, "Hospital Appointment Management System")
    assert "Hospital" in driver.title


def test_invalid_login_shows_error(driver):
    login(driver, "admin", "wrong-password")
    has_text(driver, "Invalid credentials")
    assert driver.current_url.endswith("/login")


def test_protected_page_redirects_to_login(driver):
    driver.get(f"{BASE_URL}/appointments")
    wait_for(driver, EC.url_contains("/login"))


def test_patient_sees_own_appointments(driver):
    # Login uses the auth service; the list needs appointment -> auth -> MySQL.
    login(driver, "user", "user123")
    wait_for(driver, EC.url_contains("/appointments"))
    has_text(driver, "Dr. Sarah Smith")


def test_admin_dashboard_opens(driver):
    login(driver, "admin", "admin123")
    wait_for(driver, EC.url_contains("/appointments"))
    driver.get(f"{BASE_URL}/admin")
    has_text(driver, "Approve")
    assert driver.current_url.endswith("/admin")


def test_new_patient_can_sign_up(driver):
    name = f"patient{uuid.uuid4().hex[:8]}"
    driver.get(f"{BASE_URL}/signup")
    values = {"full_name": "Selenium Patient", "username": name, "email": f"{name}@example.com",
              "phone": "5550199", "password": "Passw0rd1", "confirmPassword": "Passw0rd1"}
    wait_for(driver, EC.presence_of_element_located((By.NAME, "username")))
    for field, value in values.items():
        driver.find_element(By.NAME, field).send_keys(value)
    driver.find_element(By.XPATH, "//button[@type='submit']").click()
    wait_for(driver, EC.url_contains("/appointments"))
    has_text(driver, "No appointments found")
