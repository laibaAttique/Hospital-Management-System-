jest.mock('../config/db', () => ({ query: jest.fn() }));

const request = require('supertest');
const db = require('../config/db');
const app = require('../server');

const as = (user) => { global.fetch = jest.fn().mockResolvedValue({ ok: true, status: 200, json: async () => user }); };
const call = (method, path) => request(app)[method](path).set('Authorization', 'Bearer t');
const admin = { id: 1, role: 'admin' };
const patient = { id: 2, role: 'user' };
const booking = { patient_name: 'A', doctor_name: 'Dr. B', department: 'Cardiology', date: '2027-01-05', time: '10:00' };

beforeEach(() => db.query.mockReset());

test('request without a token is rejected', async () => {
  const res = await request(app).get('/api/appointments');
  expect(res.statusCode).toBe(403);
});

test('token rejected by the auth service returns 401', async () => {
  global.fetch = jest.fn().mockResolvedValue({ ok: false, status: 401, json: async () => ({ message: 'Invalid' }) });
  expect((await call('get', '/api/appointments')).statusCode).toBe(401);
});

test('auth service outage returns 503', async () => {
  global.fetch = jest.fn().mockRejectedValue(new Error('ECONNREFUSED'));
  expect((await call('get', '/api/appointments')).statusCode).toBe(503);
});

test('patients only see their own appointments', async () => {
  as(patient);
  db.query.mockResolvedValueOnce([[]]);
  await call('get', '/api/appointments');
  expect(db.query.mock.calls[0][0]).toContain('user_id = ?');
  expect(db.query.mock.calls[0][1]).toEqual([2]);
});

test('admin sees all appointments', async () => {
  as(admin);
  db.query.mockResolvedValueOnce([[{ id: 1 }, { id: 2 }]]);
  const res = await call('get', '/api/appointments');
  expect(res.body).toHaveLength(2);
  expect(db.query.mock.calls[0][0]).not.toContain('user_id = ?');
});

test('a new appointment starts as pending', async () => {
  as(patient);
  db.query.mockResolvedValueOnce([{ insertId: 7 }]);
  const res = await call('post', '/api/appointments').send(booking);
  expect(res.statusCode).toBe(201);
  expect(res.body.appointment).toMatchObject({ id: 7, user_id: 2, status: 'pending' });
});

test('incomplete appointment returns 400', async () => {
  as(patient);
  expect((await call('post', '/api/appointments').send({ patient_name: 'A' })).statusCode).toBe(400);
});

test('patients cannot approve appointments', async () => {
  as(patient);
  expect((await call('put', '/api/appointments/1').send({ status: 'approved' })).statusCode).toBe(403);
  expect(db.query).not.toHaveBeenCalled();
});

test('admin can approve an appointment', async () => {
  as(admin);
  db.query.mockResolvedValueOnce([{ affectedRows: 1 }]);
  expect((await call('put', '/api/appointments/1').send({ status: 'approved' })).statusCode).toBe(200);
});
