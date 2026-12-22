process.env.JWT_SECRET = 'unit-test-secret';
jest.mock('../config/db', () => ({ query: jest.fn() }));

const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const request = require('supertest');
const db = require('../config/db');
const app = require('../server');

const admin = { id: 1, username: 'admin', role: 'admin', password: bcrypt.hashSync('admin123', 4) };
const newUser = { username: 'laiba', full_name: 'Laiba', email: 'laiba@example.com', password: 'pass1234' };

beforeEach(() => db.query.mockReset());

describe('login', () => {
  test('valid credentials return a signed token', async () => {
    db.query.mockResolvedValueOnce([[admin]]);
    const res = await request(app).post('/api/auth/login').send({ username: 'admin', password: 'admin123' });
    expect(res.statusCode).toBe(200);
    expect(jwt.verify(res.body.token, 'unit-test-secret')).toMatchObject({ id: 1, role: 'admin' });
    expect(res.body.user).not.toHaveProperty('password');
  });

  test('wrong password returns 401', async () => {
    db.query.mockResolvedValueOnce([[admin]]);
    const res = await request(app).post('/api/auth/login').send({ username: 'admin', password: 'nope' });
    expect(res.statusCode).toBe(401);
  });

  test('unknown user returns 401', async () => {
    db.query.mockResolvedValueOnce([[]]);
    const res = await request(app).post('/api/auth/login').send({ username: 'x', password: 'y' });
    expect(res.statusCode).toBe(401);
  });

  test('missing fields return 400 without touching the database', async () => {
    const res = await request(app).post('/api/auth/login').send({ username: 'admin' });
    expect(res.statusCode).toBe(400);
    expect(db.query).not.toHaveBeenCalled();
  });
});

describe('signup', () => {
  test('creates a patient with a hashed password', async () => {
    db.query.mockResolvedValueOnce([[]]).mockResolvedValueOnce([{ insertId: 9 }]);
    const res = await request(app).post('/api/auth/signup').send(newUser);
    expect(res.statusCode).toBe(201);
    expect(res.body.user).toMatchObject({ id: 9, role: 'user' });
    const stored = db.query.mock.calls[1][1][4];
    expect(stored).not.toBe(newUser.password);
    expect(bcrypt.compareSync(newUser.password, stored)).toBe(true);
  });

  test('duplicate username returns 409', async () => {
    db.query.mockResolvedValueOnce([[newUser]]);
    const res = await request(app).post('/api/auth/signup').send(newUser);
    expect(res.statusCode).toBe(409);
  });

  test('invalid email returns 400', async () => {
    const res = await request(app).post('/api/auth/signup').send({ ...newUser, email: 'bad' });
    expect(res.statusCode).toBe(400);
  });
});

describe('verify', () => {
  test('accepts a valid token', async () => {
    const token = jwt.sign({ id: 2, username: 'user', role: 'user' }, 'unit-test-secret');
    const res = await request(app).get('/api/auth/verify').set('Authorization', `Bearer ${token}`);
    expect(res.statusCode).toBe(200);
    expect(res.body).toEqual({ id: 2, username: 'user', role: 'user' });
  });

  test('rejects a forged token', async () => {
    const token = jwt.sign({ id: 2, role: 'admin' }, 'another-secret');
    const res = await request(app).get('/api/auth/verify').set('Authorization', `Bearer ${token}`);
    expect(res.statusCode).toBe(401);
  });
});

test('metrics endpoint exposes request durations', async () => {
  const res = await request(app).get('/metrics');
  expect(res.text).toContain('http_request_duration_seconds');
});
