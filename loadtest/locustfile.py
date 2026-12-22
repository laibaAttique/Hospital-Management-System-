"""Workload for the HMS API: mostly reads, with some logins (bcrypt, CPU heavy)."""
from locust import HttpUser, between, task


class Patient(HttpUser):
    wait_time = between(0.5, 1.5)

    def on_start(self):
        self.login()

    @task(1)
    def login(self):
        r = self.client.post("/api/auth/login", json={"username": "user", "password": "user123"})
        if r.ok:
            self.client.headers["Authorization"] = f"Bearer {r.json()['token']}"

    @task(4)
    def list_appointments(self):
        self.client.get("/api/appointments")
