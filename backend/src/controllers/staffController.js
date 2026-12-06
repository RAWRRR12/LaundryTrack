const bcrypt = require('bcryptjs');
const prisma = require('../config/prisma');

// Tambah akun STAFF baru di dalam outlet milik OWNER
const createStaff = async (req, res) => {
    try {
        const { name, email, password, phone } = req.body;

        if (!name || !email || !password) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Nama, email, dan password staf wajib diisi.',
            });
        }

        const existingUser = await prisma.user.findUnique({ where: { email } });
        if (existingUser) {
            return res.status(409).json({
                status: 'ERROR',
                message: 'Email sudah digunakan akun lain.',
            });
        }

        const hashedPassword = await bcrypt.hash(password, 10);

        const staff = await prisma.user.create({
            data: {
                name,
                email,
                password: hashedPassword,
                phone: phone || null,
                role: 'STAFF',
                tenantId: req.user.tenantId,
            },
            select: {
                id: true,
                name: true,
                email: true,
                phone: true,
                role: true,
                tenantId: true,
                createdAt: true,
            },
        });

        res.status(201).json({
            status: 'OK',
            message: 'Akun staf berhasil dibuat.',
            data: staff,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal membuat akun staf.',
            error: error.message,
        });
    }
};

// Lihat semua staf di outlet milik OWNER
const getMyStaff = async (req, res) => {
    try {
        const staffList = await prisma.user.findMany({
            where: {
                tenantId: req.user.tenantId,
                role: 'STAFF',
            },
            select: {
                id: true,
                name: true,
                email: true,
                phone: true,
                role: true,
                createdAt: true,
            },
            orderBy: { createdAt: 'desc' },
        });

        res.json({
            status: 'OK',
            data: staffList,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal mengambil daftar staf.',
            error: error.message,
        });
    }
};

module.exports = {
    createStaff,
    getMyStaff,
};