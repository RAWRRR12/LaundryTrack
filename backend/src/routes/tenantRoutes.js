const express = require('express');
const router = express.Router();
const prisma = require('../config/prisma');

// Ambil daftar outlet aktif beserta layanan aktifnya (untuk Customer)
router.get('/', async (req, res) => {
    try {
        const tenants = await prisma.tenant.findMany({
            where: { isActive: true },
            select: {
                id: true,
                name: true,
                address: true,
                phone: true,
                services: {
                    where: { isActive: true },
                    select: {
                        id: true,
                        name: true,
                        price: true,
                        unit: true,
                        estimatedHours: true,
                    },
                    orderBy: { name: 'asc' },
                },
            },
            orderBy: { name: 'asc' },
        });

        res.json({
            status: 'OK',
            data: tenants,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal mengambil daftar outlet.',
            error: error.message,
        });
    }
});

module.exports = router;
