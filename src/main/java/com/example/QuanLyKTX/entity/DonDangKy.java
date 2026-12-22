package com.example.QuanLyKTX.entity;

import jakarta.persistence.*;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Đơn đăng ký ở ký túc xá của sinh viên.
 * Quy trình: CHO_KIEM_TRA -> DA_TIEP_NHAN -> (CAN_BO_SUNG -> CHO_KIEM_TRA)* -> CHO_DUYET -> DA_DUYET / TU_CHOI -> DA_BO_TRI.
 * Sinh viên có thể hủy (DA_HUY) khi hồ sơ chưa được bố trí phòng.
 */
@Entity
@Table(name = "DonDangKy")
public class DonDangKy {

    public static final String CHO_KIEM_TRA = "CHO_KIEM_TRA";   // sinh viên vừa gửi, chờ nhân viên quản lý kiểm tra
    public static final String DA_TIEP_NHAN = "DA_TIEP_NHAN";   // nhân viên đã nhận hồ sơ, đang kiểm tra
    public static final String CAN_BO_SUNG  = "CAN_BO_SUNG";    // nhân viên yêu cầu bổ sung
    public static final String CHO_DUYET    = "CHO_DUYET";      // nhân viên đã chuyển trình Ban quản lý
    public static final String DA_DUYET     = "DA_DUYET";       // Ban quản lý phê duyệt, chờ bố trí phòng
    public static final String TU_CHOI      = "TU_CHOI";        // Ban quản lý từ chối (có lý do)
    public static final String DA_BO_TRI    = "DA_BO_TRI";      // đã được bố trí phòng
    public static final String DA_HUY       = "DA_HUY";         // sinh viên hủy hồ sơ

    /** Mã trạng thái -> tên hiển thị (giữ nguyên thứ tự khai báo). */
    public static final Map<String, String> NHAN_TRANG_THAI = nhanTrangThai();

    private static Map<String, String> nhanTrangThai() {
        Map<String, String> m = new LinkedHashMap<>();
        m.put(CHO_KIEM_TRA, "Chờ tiếp nhận");
        m.put(DA_TIEP_NHAN, "Đã tiếp nhận");
        m.put(CAN_BO_SUNG, "Cần bổ sung");
        m.put(CHO_DUYET, "Chờ phê duyệt");
        m.put(DA_DUYET, "Đã phê duyệt");
        m.put(TU_CHOI, "Từ chối");
        m.put(DA_BO_TRI, "Đã bố trí phòng");
        m.put(DA_HUY, "Đã hủy");
        return Collections.unmodifiableMap(m);
    }

    public static String nhan(String trangThai) {
        return NHAN_TRANG_THAI.getOrDefault(trangThai, trangThai);
    }

    /** Lớp CSS của huy hiệu trạng thái (xem app.css). */
    public static String lopHuyHieu(String trangThai) {
        if (trangThai == null) return "badge-muted";
        return switch (trangThai) {
            case CHO_KIEM_TRA, DA_TIEP_NHAN -> "badge-info";
            case CAN_BO_SUNG -> "badge-warning";
            case CHO_DUYET -> "badge-primary";
            case DA_DUYET, DA_BO_TRI -> "badge-success";
            case TU_CHOI -> "badge-danger";
            default -> "badge-muted";
        };
    }

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaDon")
    private Integer maDon;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "MaSinhVien", nullable = false)
    private SinhVien sinhVien;

    @Column(name = "NgayBatDau", nullable = false)
    private LocalDate ngayBatDau;

    @Column(name = "NgayKetThuc", nullable = false)
    private LocalDate ngayKetThuc;

    /** Nguyện vọng: loại phòng mong muốn (có thể để trống). */
    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "MaLoaiPhong")
    private LoaiPhong loaiPhong;

    /** Nguyện vọng: tòa nhà mong muốn (có thể để trống). */
    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "MaToaNha")
    private ToaNha toaNha;

    @Column(name = "NguyenVong", length = 500)
    private String nguyenVong;

    @Column(name = "TrangThai", nullable = false, length = 30)
    private String trangThai = CHO_KIEM_TRA;

    /** Nội dung cần bổ sung / lý do từ chối / ghi chú của người xử lý gần nhất. */
    @Column(name = "GhiChuXuLy", length = 500)
    private String ghiChuXuLy;

    @Column(name = "NgayGui", nullable = false)
    private LocalDateTime ngayGui;

    @Column(name = "NgayCapNhat")
    private LocalDateTime ngayCapNhat;

    // ------------------------------------------------------------ tiện ích cho giao diện
    public String getTrangThaiLabel() { return nhan(trangThai); }

    public String getBadgeClass() { return lopHuyHieu(trangThai); }

    /** Sinh viên chỉ được sửa hồ sơ khi chưa qua bước kiểm tra hoặc đang được yêu cầu bổ sung. */
    public boolean isChoPhepSua() { return CHO_KIEM_TRA.equals(trangThai) || CAN_BO_SUNG.equals(trangThai); }

    /** Sinh viên được hủy hồ sơ cho đến khi được bố trí phòng. */
    public boolean isChoPhepHuy() {
        return CHO_KIEM_TRA.equals(trangThai) || DA_TIEP_NHAN.equals(trangThai) || CAN_BO_SUNG.equals(trangThai)
                || CHO_DUYET.equals(trangThai) || DA_DUYET.equals(trangThai);
    }

    /** Câu thông báo kết quả/tiến độ hiển thị cho sinh viên. */
    public String getThongBao() {
        String ghiChu = (ghiChuXuLy == null || ghiChuXuLy.isBlank()) ? "" : " " + ghiChuXuLy;
        return switch (trangThai == null ? "" : trangThai) {
            case CHO_KIEM_TRA -> "Hồ sơ đã được gửi, đang chờ nhân viên quản lý tiếp nhận.";
            case DA_TIEP_NHAN -> "Nhân viên đã tiếp nhận hồ sơ, đang kiểm tra.";
            case CAN_BO_SUNG -> "Nhân viên yêu cầu bạn bổ sung hồ sơ." + (ghiChu.isEmpty() ? "" : " Nội dung:" + ghiChu);
            case CHO_DUYET -> "Hồ sơ đã qua kiểm tra, đang chờ Ban quản lý phê duyệt.";
            case DA_DUYET -> "Hồ sơ đã được phê duyệt. Vui lòng chờ nhân viên bố trí phòng.";
            case TU_CHOI -> "Hồ sơ bị từ chối." + (ghiChu.isEmpty() ? "" : " Lý do:" + ghiChu);
            case DA_BO_TRI -> "Bạn đã được bố trí phòng. Xem chi tiết ở mục \"Phòng của tôi\".";
            case DA_HUY -> "Hồ sơ đã được hủy.";
            default -> "";
        };
    }

    // ------------------------------------------------------------ getter / setter
    public Integer getMaDon() { return maDon; }
    public void setMaDon(Integer maDon) { this.maDon = maDon; }
    public SinhVien getSinhVien() { return sinhVien; }
    public void setSinhVien(SinhVien sinhVien) { this.sinhVien = sinhVien; }
    public LocalDate getNgayBatDau() { return ngayBatDau; }
    public void setNgayBatDau(LocalDate ngayBatDau) { this.ngayBatDau = ngayBatDau; }
    public LocalDate getNgayKetThuc() { return ngayKetThuc; }
    public void setNgayKetThuc(LocalDate ngayKetThuc) { this.ngayKetThuc = ngayKetThuc; }
    public LoaiPhong getLoaiPhong() { return loaiPhong; }
    public void setLoaiPhong(LoaiPhong loaiPhong) { this.loaiPhong = loaiPhong; }
    public ToaNha getToaNha() { return toaNha; }
    public void setToaNha(ToaNha toaNha) { this.toaNha = toaNha; }
    public String getNguyenVong() { return nguyenVong; }
    public void setNguyenVong(String nguyenVong) { this.nguyenVong = nguyenVong; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
    public String getGhiChuXuLy() { return ghiChuXuLy; }
    public void setGhiChuXuLy(String ghiChuXuLy) { this.ghiChuXuLy = ghiChuXuLy; }
    public LocalDateTime getNgayGui() { return ngayGui; }
    public void setNgayGui(LocalDateTime ngayGui) { this.ngayGui = ngayGui; }
    public LocalDateTime getNgayCapNhat() { return ngayCapNhat; }
    public void setNgayCapNhat(LocalDateTime ngayCapNhat) { this.ngayCapNhat = ngayCapNhat; }
}
