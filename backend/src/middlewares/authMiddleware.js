const jwt = require('jsonwebtoken');

// Verifikasi token JWT dari header Authorization: Bearer <token>
const authenticate = (req, res, next) => {
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return res.status(401).json({
            status: 'ERROR',
            message: 'Akses ditolak. Token autentikasi tidak ditemukan.',
        });
    }

    const token = authHeader.split(' ')[1];

    try {
        const decoded = jwt.verify(token, process.env.JWT_SECRET);
        req.user = decoded; // Berisi { userId, role, tenantId }
        next();
    } catch (error) {
        return res.status(401).json({
            status: 'ERROR',
            message: 'Token tidak valid atau sudah kedaluwarsa.',
        });
    }
};

// Pembatasan akses berdasarkan Role (SUPER_ADMIN, OWNER, STAFF, CUSTOMER)
const authorizeRoles = (...allowedRoles) => {
    return (req, res, next) => {
        if (!req.user || !allowedRoles.includes(req.user.role)) {
            return res.status(403).json({
                status: 'ERROR',
                message: 'Anda tidak memiliki izin untuk mengakses fitur ini.',
            });
        }
        next();
    };
};

// Pastikan user terikat pada satu outlet (Tenant) untuk isolasi data multi-tenant
const requireTenant = (req, res, next) => {
    if (!req.user || !req.user.tenantId) {
        return res.status(403).json({
            status: 'ERROR',
            message: 'Akun ini tidak terhubung dengan outlet laundry mana pun.',
        });
    }
    next();
};

module.exports = {
    authenticate,
    authorizeRoles,
    requireTenant,
};