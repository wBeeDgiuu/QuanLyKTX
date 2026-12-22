package com.example.QuanLyKTX.payment.dto;

import java.math.BigDecimal;

public record ThongKeThuPhi(
        BigDecimal tongPhaiThu,
        BigDecimal daThu,
        BigDecimal conNo,
        long soHoaDon,
        long soQuaHan
) {
}