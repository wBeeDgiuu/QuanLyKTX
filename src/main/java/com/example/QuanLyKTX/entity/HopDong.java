package com.example.QuanLyKTX.entity;

import jakarta.persistence.*;
import org.springframework.format.annotation.DateTimeFormat;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;


@Entity
@Table(name = "HopDong")
public class HopDong {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaHopDong")
    private Integer maHopDong;

    @Column(name = "MaSinhVien", nullable = false)
    private Integer maSinhVien;

    @Column(name = "MaPhong", nullable = false, length = 20)
    private String maPhong;

    // @DateTimeFormat: để <input type="date"> hiển thị/nhận đúng định dạng yyyy-MM-dd
    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    @Column(name = "NgayBatDau", nullable = false)
    private LocalDate ngayBatDau;

    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    @Column(name = "NgayKetThuc", nullable = false)
    private LocalDate ngayKetThuc;

    @Column(name = "GiaThue", nullable = false, precision = 18, scale = 2)
    private BigDecimal giaThue;

    /**
     * Hiệu lực / Gia hạn / Sắp hết hạn / Đã hết hạn / Đã hủy
     */
    @Column(name = "TrangThai", length = 50)
    private String trangThai = CHO_SV;

    /**
     * Ngày nhân viên quản lý lập hợp đồng.
     */
    @Column(name = "NgayLap")
    private LocalDate ngayLap;

    /**
     * Tên đăng nhập của nhân viên quản lý đã lập hợp đồng.
     */
    @Column(name = "NguoiLap", length = 50)
    private String nguoiLap;

    /**
     * Lý do từ chối (sinh viên / Ban quản lý) hoặc lý do hủy hợp đồng.
     */
    @Column(name = "LyDo", length = 500)
    private String lyDo;

    /**
     * Gợi ý sửa đổi của sinh viên (không bắt buộc): thời hạn sinh viên mong muốn.
     * Được xóa khi nhân viên sửa xong và gửi lại.
     */
    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    @Column(name = "DeXuatNgayBatDau")
    private LocalDate deXuatNgayBatDau;

    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    @Column(name = "DeXuatNgayKetThuc")
    private LocalDate deXuatNgayKetThuc;

    // ------------------------------------------------------------ trạng thái
    /** Nhân viên đã soạn, đưa xuống cho sinh viên xem xét (đồng ý ký hoặc đề nghị sửa). */
    public static final String CHO_SV = "Chờ sinh viên xác nhận";
    /** Sinh viên đã đồng ý ký -> nhân viên lập hợp đồng chính thức để chuyển Ban quản lý duyệt. */
    public static final String SV_DONG_Y = "Sinh viên đã đồng ý";
    /** Sinh viên gợi ý sửa đổi kèm lý do -> nhân viên sửa rồi gửi lại. */
    public static final String DE_NGHI_SUA = "Sinh viên đề nghị sửa";
    public static final String CHO_DUYET = "Chờ duyệt";
    public static final String HIEU_LUC = "Hiệu lực";
    public static final String GIA_HAN = "Gia hạn";
    public static final String SAP_HET_HAN = "Sắp hết hạn";
    public static final String HET_HAN = "Đã hết hạn";
    public static final String DA_HUY = "Đã hủy";
    public static final String SV_TU_CHOI = "Sinh viên từ chối";
    public static final String BQL_TU_CHOI = "Ban quản lý từ chối";

    /**
     * Hợp đồng đang có hiệu lực (sinh viên mới được gia hạn / hủy / chuyển phòng).
     */
    public static final List<String> DANG_HIEU_LUC = List.of(HIEU_LUC, GIA_HAN, SAP_HET_HAN);

    /**
     * Hợp đồng còn "mở": đang chờ ký hoặc đang hiệu lực -> sinh viên chưa thể lập hợp đồng mới.
     */
    public static final List<String> DANG_MO = List.of(CHO_SV, SV_DONG_Y, DE_NGHI_SUA, SV_TU_CHOI, BQL_TU_CHOI,
            CHO_DUYET, HIEU_LUC, GIA_HAN, SAP_HET_HAN);

    /** Hợp đồng đang chờ nhân viên quản lý xử lý (lập chính thức hoặc sửa lại). */
    public static final List<String> CHO_NHAN_VIEN = List.of(SV_DONG_Y, DE_NGHI_SUA, SV_TU_CHOI, BQL_TU_CHOI);

    public boolean isDangHieuLuc() {
        return DANG_HIEU_LUC.contains(trangThai);
    }

    public boolean isChoSinhVien() {
        return CHO_SV.equals(trangThai);
    }

    public boolean isChoDuyet() {
        return CHO_DUYET.equals(trangThai);
    }

    /** Sinh viên đã đồng ý, đang chờ nhân viên lập hợp đồng chính thức. */
    public boolean isSinhVienDongY() {
        return SV_DONG_Y.equals(trangThai);
    }

    /** Sinh viên đã đề nghị sửa đổi (hoặc từ chối theo dữ liệu cũ) -> nhân viên cần sửa. */
    public boolean isSinhVienDeNghiSua() {
        return DE_NGHI_SUA.equals(trangThai) || SV_TU_CHOI.equals(trangThai);
    }

    /**
     * Nhân viên quản lý chỉ được sửa / xóa khi hợp đồng chưa được hai bên đồng ý.
     */
    public boolean isChoPhepSua() {
        return CHO_SV.equals(trangThai) || DE_NGHI_SUA.equals(trangThai)
                || SV_TU_CHOI.equals(trangThai) || BQL_TU_CHOI.equals(trangThai);
    }

    /** Nhân viên được xóa hợp đồng chưa có hiệu lực (kể cả khi sinh viên đã đồng ý nhưng chưa lập chính thức). */
    public boolean isChoPhepXoa() {
        return isChoPhepSua() || SV_DONG_Y.equals(trangThai);
    }

    /**
     * Lớp CSS của huy hiệu trạng thái (xem app.css).
     */
    public String getBadgeClass() {
        if (trangThai == null) return "badge-muted";
        return switch (trangThai) {
            case CHO_SV -> "badge-info";
            case SV_DONG_Y -> "badge-success";
            case DE_NGHI_SUA -> "badge-warning";
            case CHO_DUYET -> "badge-primary";
            case HIEU_LUC, GIA_HAN -> "badge-success";
            case SAP_HET_HAN -> "badge-warning";
            case SV_TU_CHOI, BQL_TU_CHOI -> "badge-danger";
            default -> "badge-muted";
        };
    }
    public LocalDate getNgayLap() { return ngayLap; }
    public void setNgayLap(LocalDate ngayLap) { this.ngayLap = ngayLap; }
    public String getNguoiLap() { return nguoiLap; }
    public void setNguoiLap(String nguoiLap) { this.nguoiLap = nguoiLap; }
    public LocalDate getDeXuatNgayBatDau() { return deXuatNgayBatDau; }
    public void setDeXuatNgayBatDau(LocalDate d) { this.deXuatNgayBatDau = d; }
    public LocalDate getDeXuatNgayKetThuc() { return deXuatNgayKetThuc; }
    public void setDeXuatNgayKetThuc(LocalDate d) { this.deXuatNgayKetThuc = d; }
    public String getLyDo() { return lyDo; }
    public void setLyDo(String lyDo) { this.lyDo = lyDo; }
    public Integer getMaHopDong() { return maHopDong; }
    public void setMaHopDong(Integer maHopDong) { this.maHopDong = maHopDong; }
    public Integer getMaSinhVien() { return maSinhVien; }
    public void setMaSinhVien(Integer maSinhVien) { this.maSinhVien = maSinhVien; }
    public String getMaPhong() { return maPhong; }
    public void setMaPhong(String maPhong) { this.maPhong = maPhong; }
    public LocalDate getNgayBatDau() { return ngayBatDau; }
    public void setNgayBatDau(LocalDate ngayBatDau) { this.ngayBatDau = ngayBatDau; }
    public LocalDate getNgayKetThuc() { return ngayKetThuc; }
    public void setNgayKetThuc(LocalDate ngayKetThuc) { this.ngayKetThuc = ngayKetThuc; }
    public BigDecimal getGiaThue() { return giaThue; }
    public void setGiaThue(BigDecimal giaThue) { this.giaThue = giaThue; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
}
