package com.example.QuanLyKTX.entity;

import jakarta.persistence.*;

import java.time.LocalDateTime;
import java.util.Map;

@Entity
@Table(name = "YeuCauHopDong")
public class YeuCauHopDong {

    public static final String GIA_HAN = "GIA_HAN";
    public static final String HUY = "HUY";
    public static final String CHUYEN_PHONG = "CHUYEN_PHONG";

    public static final String CHO_DUYET = "CHO_DUYET";
    public static final String DA_DUYET = "DA_DUYET";
    public static final String TU_CHOI = "TU_CHOI";

    private static final Map<String, String> NHAN_LOAI = Map.of(
            GIA_HAN, "Gia hạn hợp đồng", HUY, "Hủy hợp đồng", CHUYEN_PHONG, "Chuyển phòng");
    private static final Map<String, String> NHAN_TRANG_THAI = Map.of(
            CHO_DUYET, "Chờ duyệt", DA_DUYET, "Đã duyệt", TU_CHOI, "Bị từ chối");

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaYeuCau")
    private Integer maYeuCau;

    @Column(name = "MaHopDong", nullable = false)
    private Integer maHopDong;

    @Column(name = "MaSinhVien", nullable = false)
    private Integer maSinhVien;

    @Column(name = "Loai", nullable = false, length = 20)
    private String loai;

    /** Lý do sinh viên gửi yêu cầu (bắt buộc). */
    @Column(name = "LyDo", nullable = false, length = 500)
    private String lyDo;

    /** Chỉ dùng cho yêu cầu gia hạn. */
    @Column(name = "SoThangGiaHan")
    private Integer soThangGiaHan;

    /** Chỉ dùng cho yêu cầu chuyển phòng. */
    @Column(name = "MaPhongMoi", length = 20)
    private String maPhongMoi;

    @Column(name = "TrangThai", nullable = false, length = 20)
    private String trangThai = CHO_DUYET;

    @Column(name = "NgayGui", nullable = false)
    private LocalDateTime ngayGui;

    @Column(name = "NguoiDuyet", length = 50)
    private String nguoiDuyet;

    @Column(name = "NgayDuyet")
    private LocalDateTime ngayDuyet;

    /** Lý do từ chối của Ban quản lý. */
    @Column(name = "GhiChuDuyet", length = 500)
    private String ghiChuDuyet;

    public String getLoaiLabel() { return NHAN_LOAI.getOrDefault(loai, loai); }
    public String getTrangThaiLabel() { return NHAN_TRANG_THAI.getOrDefault(trangThai, trangThai); }
    public boolean isChoDuyet() { return CHO_DUYET.equals(trangThai); }
    public String getBadgeClass() {
        return switch (trangThai == null ? "" : trangThai) {
            case CHO_DUYET -> "badge-primary";
            case DA_DUYET -> "badge-success";
            case TU_CHOI -> "badge-danger";
            default -> "badge-muted";
        };
    }

    public Integer getMaYeuCau() { return maYeuCau; }
    public void setMaYeuCau(Integer maYeuCau) { this.maYeuCau = maYeuCau; }
    public Integer getMaHopDong() { return maHopDong; }
    public void setMaHopDong(Integer maHopDong) { this.maHopDong = maHopDong; }
    public Integer getMaSinhVien() { return maSinhVien; }
    public void setMaSinhVien(Integer maSinhVien) { this.maSinhVien = maSinhVien; }
    public String getLoai() { return loai; }
    public void setLoai(String loai) { this.loai = loai; }
    public String getLyDo() { return lyDo; }
    public void setLyDo(String lyDo) { this.lyDo = lyDo; }
    public Integer getSoThangGiaHan() { return soThangGiaHan; }
    public void setSoThangGiaHan(Integer soThangGiaHan) { this.soThangGiaHan = soThangGiaHan; }
    public String getMaPhongMoi() { return maPhongMoi; }
    public void setMaPhongMoi(String maPhongMoi) { this.maPhongMoi = maPhongMoi; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
    public LocalDateTime getNgayGui() { return ngayGui; }
    public void setNgayGui(LocalDateTime ngayGui) { this.ngayGui = ngayGui; }
    public String getNguoiDuyet() { return nguoiDuyet; }
    public void setNguoiDuyet(String nguoiDuyet) { this.nguoiDuyet = nguoiDuyet; }
    public LocalDateTime getNgayDuyet() { return ngayDuyet; }
    public void setNgayDuyet(LocalDateTime ngayDuyet) { this.ngayDuyet = ngayDuyet; }
    public String getGhiChuDuyet() { return ghiChuDuyet; }
    public void setGhiChuDuyet(String ghiChuDuyet) { this.ghiChuDuyet = ghiChuDuyet; }
}