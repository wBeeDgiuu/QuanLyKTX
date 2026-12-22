package com.example.QuanLyKTX.entity;

import jakarta.persistence.*;

import java.time.LocalDateTime;

/**
 * Nhật ký xử lý chung của một sinh viên: hợp đồng (soạn, sinh viên đồng ý / đề nghị sửa, lập, duyệt...),
 * yêu cầu gia hạn / hủy / chuyển phòng, trả phòng, chuyển phòng...
 * (Lịch sử của riêng đơn đăng ký vẫn nằm ở bảng LichSuDangKy; trang chi tiết hồ sơ gộp cả hai.)
 * Không đặt khóa ngoại để việc xóa hợp đồng nháp không làm mất lịch sử.
 */
@Entity
@Table(name = "NhatKyXuLy")
public class NhatKyXuLy {

    public static final String HOP_DONG = "HOP_DONG";
    public static final String YEU_CAU = "YEU_CAU";
    public static final String PHONG = "PHONG";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaNhatKy")
    private Integer maNhatKy;

    @Column(name = "Loai", nullable = false, length = 20)
    private String loai;

    @Column(name = "MaSinhVien", nullable = false)
    private Integer maSinhVien;

    /** Mã hợp đồng liên quan (null nếu không gắn với hợp đồng, vd. trả phòng do nhân viên thao tác). */
    @Column(name = "MaHopDong")
    private Integer maHopDong;

    @Column(name = "HanhDong", nullable = false, length = 150)
    private String hanhDong;

    /** Nhãn trạng thái hiển thị sau thao tác. */
    @Column(name = "TrangThai", length = 60)
    private String trangThai;

    /** info / success / danger / warning / primary / muted -> lớp CSS badge-xxx. */
    @Column(name = "Mau", length = 20)
    private String mau;

    @Column(name = "NguoiXuLy", length = 100)
    private String nguoiXuLy;

    @Column(name = "GhiChu", length = 500)
    private String ghiChu;

    @Column(name = "ThoiGian", nullable = false)
    private LocalDateTime thoiGian;

    public Integer getMaNhatKy() { return maNhatKy; }
    public void setMaNhatKy(Integer maNhatKy) { this.maNhatKy = maNhatKy; }
    public String getLoai() { return loai; }
    public void setLoai(String loai) { this.loai = loai; }
    public Integer getMaSinhVien() { return maSinhVien; }
    public void setMaSinhVien(Integer maSinhVien) { this.maSinhVien = maSinhVien; }
    public Integer getMaHopDong() { return maHopDong; }
    public void setMaHopDong(Integer maHopDong) { this.maHopDong = maHopDong; }
    public String getHanhDong() { return hanhDong; }
    public void setHanhDong(String hanhDong) { this.hanhDong = hanhDong; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
    public String getMau() { return mau; }
    public void setMau(String mau) { this.mau = mau; }
    public String getNguoiXuLy() { return nguoiXuLy; }
    public void setNguoiXuLy(String nguoiXuLy) { this.nguoiXuLy = nguoiXuLy; }
    public String getGhiChu() { return ghiChu; }
    public void setGhiChu(String ghiChu) { this.ghiChu = ghiChu; }
    public LocalDateTime getThoiGian() { return thoiGian; }
    public void setThoiGian(LocalDateTime thoiGian) { this.thoiGian = thoiGian; }
}
