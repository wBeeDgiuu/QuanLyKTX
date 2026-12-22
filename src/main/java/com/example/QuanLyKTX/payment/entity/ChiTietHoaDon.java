package com.example.QuanLyKTX.payment.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;

@Entity
@Table(name = "ChiTietHoaDon")
@Getter
@Setter
@NoArgsConstructor
public class ChiTietHoaDon {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaChiTiet")
    private Integer maChiTiet;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "MaHoaDon", nullable = false)
    private HoaDon hoaDon;

    @Enumerated(EnumType.STRING)
    @Column(name = "LoaiKhoan", nullable = false, length = 20)
    private LoaiKhoan loaiKhoan;

    @Column(name = "MoTa")
    private String moTa;

    @Column(name = "SoLuong", nullable = false, precision = 10, scale = 2)
    private BigDecimal soLuong = BigDecimal.ONE;

    @Column(name = "DonGia", nullable = false, precision = 12, scale = 2)
    private BigDecimal donGia;

    @Column(name = "ThanhTien", nullable = false, precision = 12, scale = 2)
    private BigDecimal thanhTien;

    // Tự tính thành tiền trước khi lưu
    @PrePersist
    @PreUpdate
    void tinhThanhTien() {
        this.thanhTien = soLuong.multiply(donGia);
    }
}