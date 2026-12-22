const AUTH_URL = process.env.AUTH_SERVICE_URL || 'http://localhost:5001';

// Tokens are verified by the auth service, so only it needs the JWT secret.
const verifyToken = async (req, res, next) => {
    const header = req.headers['authorization'];
    if (!header) {
        return res.status(403).json({ message: 'No token provided' });
    }
    try {
        const response = await fetch(`${AUTH_URL}/api/auth/verify`, {
            headers: { authorization: header },
            signal: AbortSignal.timeout(5000)
        });
        const body = await response.json();
        if (!response.ok) {
            return res.status(response.status).json(body);
        }
        req.user = body;
    } catch (error) {
        console.error('Auth service error:', error.message);
        return res.status(503).json({ message: 'Auth service unavailable' });
    }
    next();
};

const verifyAdmin = (req, res, next) => {
    if (req.user.role !== 'admin') {
        return res.status(403).json({ message: 'Access denied. Admin only.' });
    }
    next();
};

module.exports = { verifyToken, verifyAdmin };
