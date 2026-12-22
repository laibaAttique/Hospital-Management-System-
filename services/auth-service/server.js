const express = require('express');
const cors = require('cors');
const os = require('os');
require('dotenv').config();
const db = require('./config/db');
const metrics = require('./metrics');

const app = express();
const PORT = process.env.PORT || 5001;
const VERSION = process.env.APP_VERSION || '1.0.0';

app.use(cors());
app.use(express.json());
app.use(metrics.middleware);

app.get('/metrics', metrics.handler);
app.get('/health', (req, res) => res.json({ service: 'auth-service', status: 'ok', version: VERSION, pod: os.hostname() }));
app.get('/ready', async (req, res) => {
  try {
    await db.query('SELECT 1');
    res.json({ status: 'ready' });
  } catch (error) {
    res.status(503).json({ status: 'database unavailable' });
  }
});
app.use('/api/auth', require('./routes/auth'));

if (require.main === module) {
  const server = app.listen(PORT, () => console.log(`auth-service ${VERSION} listening on ${PORT}`));
  // Finish in-flight requests when Kubernetes replaces the pod.
  process.on('SIGTERM', () => server.close(() => process.exit(0)));
}

module.exports = app;
