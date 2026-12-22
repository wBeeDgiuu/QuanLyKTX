package com.example.QuanLyKTX.entity;

import jakarta.persistence.*;

import java.time.LocalDateTime;

/** Lịch sử xử lý của một đơn đăng ký (ai làm gì, lúc nào, ghi chú). */
@Entity
@Table(name = "LichSuDangKy")
public class LichSuDangKy {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaLichSu")
    private Integer maLichSu;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "MaDon", nullable = false, foreignKey = @ForeignKey(ConstraintMode.NO_CONSTRAINT))
    private DonDangKy don;

    /** Trạng thái của đơn SAU thao tác này. */
    @Column(name = "TrangThai", nullable = false, length = 30)
    private String trangThai;

    @Column(name = "HanhDong", nullable = false, length = 100)
    private String hanhDong;

    /** Tên đăng nhập của người thao tác. */
    @Column(name = "NguoiXuLy", length = 100)
    private String nguoiXuLy;

    @Column(name = "GhiChu", length = 500)
    private String ghiChu;

    @Column(name = "ThoiGian", nullable = false)
    private LocalDateTime thoiGian;

    public String getTrangThaiLabel() { return DonDangKy.nhan(trangThai); }
    public String getBadgeClass() { return DonDangKy.lopHuyHieu(trangThai); }

    public Integer getMaLichSu() { return maLichSu; }
    public void setMaLichSu(Integer maLichSu) { this.maLichSu = maLichSu; }
    public DonDangKy getDon() { return don; }
    public void setDon(DonDangKy don) { this.don = don; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
    public String getHanhDong() { return hanhDong; }
    public void setHanhDong(String hanhDong) { this.hanhDong = hanhDong; }
    public String getNguoiXuLy() { return nguoiXuLy; }
    public void setNguoiXuLy(String nguoiXuLy) { this.nguoiXuLy = nguoiXuLy; }
    public String getGhiChu() { return ghiChu; }
    public void setGhiChu(String ghiChu) { this.ghiChu = ghiChu; }
    public LocalDateTime getThoiGian() { return thoiGian; }
    public void setThoiGian(LocalDateTime thoiGian) { this.thoiGian = thoiGian; }
}
