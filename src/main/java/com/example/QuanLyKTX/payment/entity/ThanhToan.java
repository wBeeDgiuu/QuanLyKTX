package com.example.QuanLyKTX.payment.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "ThanhToan")
@Getter
@Setter
@NoArgsConstructor
public class ThanhToan {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaThanhToan")
    private Integer maThanhToan;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "MaHoaDon", nullable = false)
    private HoaDon hoaDon;

    @Column(name = "SoTien", nullable = false, precision = 12, scale = 2)
    private BigDecimal soTien;

    @Enumerated(EnumType.STRING)
    @Column(name = "PhuongThuc", nullable = false, length = 20)
    private PhuongThuc phuongThuc;

    @Column(name = "NgayThanhToan", nullable = false)
    private LocalDateTime ngayThanhToan = LocalDateTime.now();

    @Enumerated(EnumType.STRING)
    @Column(name = "TrangThai", nullable = false, length = 20)
    private TrangThaiThanhToan trangThai = TrangThaiThanhToan.CHO_XAC_NHAN;

    // TODO: đổi thành @ManyToOne TaiKhoan khi ghép dự án
    @Column(name = "NguoiXacNhan")
    private Integer nguoiXacNhan;
}