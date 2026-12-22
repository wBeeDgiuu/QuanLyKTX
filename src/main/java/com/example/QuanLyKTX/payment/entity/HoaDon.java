package com.example.QuanLyKTX.payment.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "HoaDon")
@Getter
@Setter
@NoArgsConstructor
public class HoaDon {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaHoaDon")
    private Integer maHoaDon;

    // TODO: đổi thành @ManyToOne SinhVien khi ghép dự án
    @Column(name = "MaSinhVien", nullable = false)
    private Integer maSinhVien;

    // TODO: đổi thành @ManyToOne HopDong khi ghép dự án
    @Column(name = "MaHopDong")
    private Integer maHopDong;

    @Column(name = "KyThu", nullable = false, length = 7)   // ví dụ 2026-11
    private String kyThu;

    @Column(name = "NgayLap", nullable = false)
    private LocalDate ngayLap;

    @Column(name = "HanThanhToan", nullable = false)
    private LocalDate hanThanhToan;

    @Column(name = "TongTien", nullable = false, precision = 12, scale = 2)
    private BigDecimal tongTien = BigDecimal.ZERO;

    @Enumerated(EnumType.STRING)
    @Column(name = "TrangThai", nullable = false, length = 20)
    private TrangThaiHoaDon trangThai = TrangThaiHoaDon.CHUA_THANH_TOAN;

    @Column(name = "GhiChu")
    private String ghiChu;

    @OneToMany(mappedBy = "hoaDon", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.EAGER)
    private List<ChiTietHoaDon> chiTiet = new ArrayList<>();

    // Thêm một dòng chi tiết và cập nhật tổng tiền
    public void themChiTiet(ChiTietHoaDon ct) {
        ct.setHoaDon(this);
        chiTiet.add(ct);
        tinhTongTien();
    }

    public void tinhTongTien() {
        this.tongTien = chiTiet.stream()
                .map(ChiTietHoaDon::getThanhTien)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }
}