package com.example.QuanLyKTX.payment.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

import java.time.LocalDate;
import java.util.List;

public record TaoHoaDonRequest(
        @NotNull Integer maSinhVien,
        Integer maHopDong,
        @NotBlank @Pattern(regexp = "\\d{4}-(0[1-9]|1[0-2])", message = "Kỳ thu phải dạng yyyy-MM, ví dụ 2026-11")
        String kyThu,
        @NotNull LocalDate hanThanhToan,
        @NotEmpty @Valid List<DongChiTietRequest> chiTiet
) {
}