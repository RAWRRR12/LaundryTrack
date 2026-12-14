const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const prisma = require('../config/prisma');

// Helper untuk membuat JWT
const generateToken = (user) => {
    return jwt.sign(
        {
            userId: user.id,
            role: user.role,
            tenantId: user.tenantId,
        },
        process.env.JWT_SECRET,
        { expiresIn: '7d' }
    );
};

// Helper membuat slug unik dari nama laundry (misal: "Berkah Laundry" -> "berkah-laundry-a1b2")
const createUniqueSlug = (name) => {
    const baseSlug = name
        .toLowerCase()
        .trim()
        .replace(/[^a-z0-9\s-]/g, '')
        .replace(/\s+/g, '-');
    const randomSuffix = Math.random().toString(36).substring(2, 6);
    return `${baseSlug}-${randomSuffix}`;
};

// 1. Register Owner + Pembuatan Outlet (Tenant) Baru
const registerOwner = async (req, res) => {
    try {
        const { name, email, password, phone, outletName, outletAddress, outletPhone } = req.body;

        if (!name || !email || !password || !outletName) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Nama, email, password, dan nama outlet wajib diisi.',
            });
        }

        const existingUser = await prisma.user.findUnique({ where: { email } });
        if (existingUser) {
            return res.status(409).json({
                status: 'ERROR',
                message: 'Email sudah terdaftar.',
            });
        }

        const hashedPassword = await bcrypt.hash(password, 10);
        const slug = createUniqueSlug(outletName);

        // Transaksi atomik: buat Tenant dan User OWNER sekaligus
        const result = await prisma.$transaction(async (tx) => {
            const tenant = await tx.tenant.create({
                data: {
                    name: outletName,
                    slug,
                    address: outletAddress || null,
                    phone: outletPhone || phone || null,
                },
            });

            const user = await tx.user.create({
                data: {
                    name,
                    email,
                    password: hashedPassword,
                    phone: phone || null,
                    role: 'OWNER',
                    tenantId: tenant.id,
                },
            });

            return { tenant, user };
        });

        const token = generateToken(result.user);

        res.status(201).json({
            status: 'OK',
            message: 'Registrasi outlet dan akun owner berhasil.',
            data: {
                token,
                user: {
                    id: result.user.id,
                    name: result.user.name,
                    email: result.user.email,
                    role: result.user.role,
                    tenantId: result.user.tenantId,
                },
                tenant: result.tenant,
            },
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Terjadi kesalahan saat registrasi owner.',
            error: error.message,
        });
    }
};

// 2. Register Customer (Pelanggan umum bisa memesan ke outlet mana saja)
const registerCustomer = async (req, res) => {
    try {
        const { name, email, password, phone } = req.body;

        if (!name || !email || !password) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Nama, email, dan password wajib diisi.',
            });
        }

        const existingUser = await prisma.user.findUnique({ where: { email } });
        if (existingUser) {
            return res.status(409).json({
                status: 'ERROR',
                message: 'Email sudah terdaftar.',
            });
        }

        const hashedPassword = await bcrypt.hash(password, 10);

        const user = await prisma.user.create({
            data: {
                name,
                email,
                password: hashedPassword,
                phone: phone || null,
                role: 'CUSTOMER',
                tenantId: null,
            },
        });

        const token = generateToken(user);

        res.status(201).json({
            status: 'OK',
            message: 'Registrasi customer berhasil.',
            data: {
                token,
                user: {
                    id: user.id,
                    name: user.name,
                    email: user.email,
                    role: user.role,
                    tenantId: user.tenantId,
                },
            },
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Terjadi kesalahan saat registrasi customer.',
            error: error.message,
        });
    }
};

// 3. Login (Semua Role)
const login = async (req, res) => {
    try {
        const { email, password } = req.body;

        if (!email || !password) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Email dan password wajib diisi.',
            });
        }

        const user = await prisma.user.findUnique({
            where: { email },
            include: { tenant: true },
        });

        if (!user) {
            return res.status(401).json({
                status: 'ERROR',
                message: 'Email atau password salah.',
            });
        }

        const isPasswordValid = await bcrypt.compare(password, user.password);
        if (!isPasswordValid) {
            return res.status(401).json({
                status: 'ERROR',
                message: 'Email atau password salah.',
            });
        }

        const token = generateToken(user);

        res.json({
            status: 'OK',
            message: 'Login berhasil.',
            data: {
                token,
                user: {
                    id: user.id,
                    name: user.name,
                    email: user.email,
                    phone: user.phone,
                    role: user.role,
                    tenantId: user.tenantId,
                },
                tenant: user.tenant,
            },
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Terjadi kesalahan saat login.',
            error: error.message,
        });
    }
};

// 4. Ambil Profil User yang Sedang Login
const getMe = async (req, res) => {
    try {
        const user = await prisma.user.findUnique({
            where: { id: req.user.userId },
            select: {
                id: true,
                name: true,
                email: true,
                phone: true,
                role: true,
                tenantId: true,
                createdAt: true,
                tenant: true,
            },
        });

        if (!user) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'User tidak ditemukan.',
            });
        }

        res.json({
            status: 'OK',
            data: user,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal mengambil profil user.',
            error: error.message,
        });
    }
};

// 5. Update Profil User & Info Outlet (jika OWNER)
const updateProfile = async (req, res) => {
    try {
        const { name, phone, password, outletName, outletAddress, outletPhone } = req.body;
        const userId = req.user.userId;

        const updateUserData = {};
        if (name && name.trim()) updateUserData.name = name.trim();
        if (phone !== undefined) updateUserData.phone = phone.trim() || null;
        if (password && password.trim()) {
            if (password.trim().length < 6) {
                return res.status(400).json({
                    status: 'ERROR',
                    message: 'Password baru minimal 6 karakter.',
                });
            }
            updateUserData.password = await bcrypt.hash(password.trim(), 10);
        }

        const result = await prisma.$transaction(async (tx) => {
            const updatedUser = await tx.user.update({
                where: { id: userId },
                data: updateUserData,
                select: {
                    id: true,
                    name: true,
                    email: true,
                    phone: true,
                    role: true,
                    tenantId: true,
                },
            });

            let updatedTenant = null;
            if (req.user.role === 'OWNER' && req.user.tenantId) {
                const updateTenantData = {};
                if (outletName && outletName.trim()) updateTenantData.name = outletName.trim();
                if (outletAddress !== undefined) updateTenantData.address = outletAddress.trim() || null;
                if (outletPhone !== undefined) updateTenantData.phone = outletPhone.trim() || null;

                updatedTenant = await tx.tenant.update({
                    where: { id: req.user.tenantId },
                    data: updateTenantData,
                });
            } else if (req.user.tenantId) {
                updatedTenant = await tx.tenant.findUnique({
                    where: { id: req.user.tenantId },
                });
            }

            return { user: updatedUser, tenant: updatedTenant };
        });

        res.json({
            status: 'OK',
            message: 'Profil berhasil diperbarui.',
            data: result,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal memperbarui profil.',
            error: error.message,
        });
    }
};

// 6. Reset Password (Semua Role via Verifikasi Email & No. HP)
const resetPassword = async (req, res) => {
    try {
        const { email, phone, newPassword } = req.body;

        if (!email || !phone || !newPassword) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Email, nomor HP terdaftar, dan kata sandi baru wajib diisi.',
            });
        }

        if (newPassword.trim().length < 6) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Kata sandi baru minimal 6 karakter.',
            });
        }

        const user = await prisma.user.findUnique({
            where: { email: email.trim().toLowerCase() },
        });

        if (!user) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'Email tidak ditemukan.',
            });
        }

        if (!user.phone) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Akun ini belum memiliki nomor HP terdaftar.',
            });
        }

        const normalizePhone = (p) => p.replace(/\D/g, '').replace(/^62/, '0');
        if (normalizePhone(user.phone) !== normalizePhone(phone)) {
            return res.status(401).json({
                status: 'ERROR',
                message: 'Nomor HP tidak sesuai dengan data akun.',
            });
        }

        const hashedPassword = await bcrypt.hash(newPassword.trim(), 10);
        await prisma.user.update({
            where: { id: user.id },
            data: { password: hashedPassword },
        });

        res.json({
            status: 'OK',
            message: 'Kata sandi berhasil direset. Silakan masuk dengan kata sandi baru.',
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Terjadi kesalahan saat mereset kata sandi.',
            error: error.message,
        });
    }
};

module.exports = {
    registerOwner,
    registerCustomer,
    login,
    getMe,
    updateProfile,
    resetPassword,
};

