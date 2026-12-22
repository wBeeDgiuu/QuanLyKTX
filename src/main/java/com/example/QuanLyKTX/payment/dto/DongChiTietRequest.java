package com.example.QuanLyKTX.payment.dto;

import com.example.QuanLyKTX.payment.entity.LoaiKhoan;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

public record DongChiTietRequest(
        @NotNull LoaiKhoan loaiKhoan,
        String moTa,
        @NotNull @DecimalMin("0.01") BigDecimal soLuong,
        @NotNull @DecimalMin("0") BigDecimal donGia
) {
}