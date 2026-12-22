package com.example.QuanLyKTX.report;

import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.maintenance.MaintenanceLabels;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class ReportService {

    public record Muc(String nhan, long soLuong) {}
    public record ThuPhiKy(String ky, BigDecimal phaiThu, BigDecimal daThu) {}
    public record ConNo(String maSoSinhVien, String hoTen, String kyThu, BigDecimal conNo, String hanThanhToan, String trangThai) {}
    public record ToaNhaRow(String ten, long sucChua, long dangO) {
        public long conTrong() { return Math.max(0, sucChua - dangO); }
        public long tyLe() { return sucChua == 0 ? 0 : Math.round(dangO * 100.0 / sucChua); }
    }

    private static final Map<String, String> NHAN_HOA_DON = Map.of(
            "CHUA_THANH_TOAN", "Chưa thanh toán", "MOT_PHAN", "Thanh toán một phần",
            "DA_THANH_TOAN", "Đã thanh toán", "QUA_HAN", "Quá hạn", "DA_HUY", "Đã hủy");
    private static final Map<String, String> NHAN_KHOAN = Map.of(
            "PHONG", "Tiền phòng", "DIEN", "Điện", "NUOC", "Nước", "WIFI", "Wifi",
            "BAO_TRI", "Bảo trì", "VI_PHAM", "Vi phạm", "KHAC", "Khác");
    private static final Map<String, String> NHAN_PHUONG_THUC = Map.of(
            "TIEN_MAT", "Tiền mặt", "CHUYEN_KHOAN", "Chuyển khoản");
    private static final Map<String, String> NHAN_DON = Map.of(
            "CHO_KIEM_TRA", "Chờ kiểm tra", "DA_TIEP_NHAN", "Đã tiếp nhận", "CAN_BO_SUNG", "Cần bổ sung",
            "CHO_DUYET", "Chờ duyệt", "DA_DUYET", "Đã duyệt", "TU_CHOI", "Từ chối",
            "DA_BO_TRI", "Đã bố trí phòng", "DA_HUY", "Đã hủy");

    private final DbProcedureHelper db;

    public ReportService(DbProcedureHelper db) { this.db = db; }

    public List<String> cacKyThu() {
        return db.jdbc().queryForList("SELECT KyThu FROM v_BaoCaoThuPhiKy ORDER BY KyThu DESC", String.class);
    }

    public void capNhatQuaHan() {
        db.call("sp_CapNhatQuaHan", DbProcedureHelper.outInt());
    }

    public BigDecimal phaiThu(String ky) {
        return db.jdbc().query("SELECT PhaiThu FROM v_BaoCaoThuPhiKy WHERE KyThu=?",
                rs -> rs.next() ? rs.getBigDecimal(1) : BigDecimal.ZERO, ky);
    }

    public BigDecimal daThu(String ky) {
        return db.jdbc().query("SELECT DaThu FROM v_BaoCaoThuPhiKy WHERE KyThu=?",
                rs -> rs.next() ? rs.getBigDecimal(1) : BigDecimal.ZERO, ky);
    }

    public long soHoaDon(String ky) {
        return db.jdbc().query("SELECT SoHoaDon FROM v_BaoCaoThuPhiKy WHERE KyThu=?",
                rs -> rs.next() ? rs.getLong(1) : 0L, ky);
    }

    public long soGiaoDichCho() {
        return db.jdbc().query("SELECT GiaoDichChoXacNhan FROM v_TongQuanHeThong",
                rs -> rs.next() ? rs.getLong(1) : 0L);
    }

    public List<Muc> hoaDonTheoTrangThai(String ky) {
        Map<String, Long> m = new LinkedHashMap<>();
        for (String k : List.of("DA_THANH_TOAN", "MOT_PHAN", "CHUA_THANH_TOAN", "QUA_HAN", "DA_HUY")) m.put(k, 0L);
        db.jdbc().query("SELECT TrangThai, SoHoaDon FROM v_HoaDonTheoTrangThai WHERE KyThu=?",
                rs -> { m.put(rs.getString(1), rs.getLong(2)); }, ky);
        return label(m, NHAN_HOA_DON);
    }

    public List<Muc> thuTheoKhoan(String ky) {
        Map<String, Long> m = new LinkedHashMap<>();
        db.jdbc().query("SELECT LoaiKhoan, TongTien FROM v_ThuTheoKhoan WHERE KyThu=? ORDER BY TongTien DESC",
                rs -> { m.put(rs.getString(1), rs.getBigDecimal(2).longValue()); }, ky);
        return label(m, NHAN_KHOAN);
    }

    public List<Muc> thuTheoPhuongThuc(String ky) {
        Map<String, Long> m = new LinkedHashMap<>();
        db.jdbc().query("SELECT PhuongThuc, TongTien FROM v_ThuTheoPhuongThuc WHERE KyThu=?",
                rs -> { m.put(rs.getString(1), rs.getBigDecimal(2).longValue()); }, ky);
        return label(m, NHAN_PHUONG_THUC);
    }

    public List<ThuPhiKy> xuHuongThuPhi(String kyDangXem) {
        List<ThuPhiKy> ds = new ArrayList<>();
        db.jdbc().query("SELECT KyThu, PhaiThu, DaThu FROM v_BaoCaoThuPhiKy WHERE KyThu<=? ORDER BY KyThu DESC LIMIT 6",
                rs -> { ds.add(0, new ThuPhiKy(rs.getString(1), rs.getBigDecimal(2), rs.getBigDecimal(3))); }, kyDangXem);
        return ds;
    }

    public List<ConNo> congNo(String ky) {
        return db.jdbc().query("""
                SELECT MaSoSinhVien, HoTen, KyThu, ConNo, HanThanhToan, TrangThai
                  FROM v_CongNoHoaDon
                 WHERE KyThu=?
                 ORDER BY ConNo DESC LIMIT 8
                """, (rs, i) -> new ConNo(rs.getString(1), rs.getString(2), rs.getString(3), rs.getBigDecimal(4),
                rs.getDate(5).toLocalDate().format(java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy")),
                NHAN_HOA_DON.getOrDefault(rs.getString(6), rs.getString(6))), ky);
    }

    public long tongSinhVien() {
        return db.jdbc().query("SELECT TongSinhVien FROM v_TongQuanHeThong", rs -> rs.next() ? rs.getLong(1) : 0L);
    }

    public long sinhVienDaDangKy() {
        return db.jdbc().query("SELECT SinhVienDaDangKy FROM v_TongQuanHeThong", rs -> rs.next() ? rs.getLong(1) : 0L);
    }

    public long sinhVienDangO() {
        return db.jdbc().query("SELECT SinhVienDangO FROM v_TongQuanHeThong", rs -> rs.next() ? rs.getLong(1) : 0L);
    }

    public long hopDongHieuLuc() {
        return db.jdbc().query("SELECT HopDongHieuLuc FROM v_TongQuanHeThong", rs -> rs.next() ? rs.getLong(1) : 0L);
    }

    public List<ToaNhaRow> theoToaNha() {
        return db.jdbc().query("SELECT TenToaNha, SucChua, DangO FROM v_ThongKeToaNha ORDER BY MaToaNha",
                (rs, i) -> new ToaNhaRow(rs.getString(1), rs.getLong(2), rs.getLong(3)));
    }

    public List<Muc> donDangKyTheoTrangThai() {
        return nhom("SELECT TrangThai, SoDon FROM v_DonDangKyTheoTrangThai ORDER BY SoDon DESC", NHAN_DON);
    }

    public List<Muc> hopDongTheoTrangThai() {
        return nhom("SELECT TrangThai, SoHopDong FROM v_HopDongTheoTrangThai ORDER BY SoHopDong DESC", Map.of());
    }

    public List<Muc> baoTriTheoTrangThai() {
        List<Muc> ds = new ArrayList<>();
        db.jdbc().query("SELECT TrangThai, SoPhanAnh FROM v_BaoTriTheoTrangThai ORDER BY SoPhanAnh DESC",
                rs -> { ds.add(new Muc(MaintenanceLabels.feedback(rs.getString(1)), rs.getLong(2))); });
        return ds;
    }

    public BigDecimal chiPhiBaoTri() {
        return db.jdbc().query("SELECT TongChiPhiBaoTri FROM v_TongQuanHeThong",
                rs -> rs.next() ? rs.getBigDecimal(1) : BigDecimal.ZERO);
    }

    public List<Muc> viPhamTheoMucDo() {
        List<Muc> ds = new ArrayList<>();
        db.jdbc().query("SELECT MucDo, SoBienBan FROM v_ViPhamTheoMucDo ORDER BY SoBienBan DESC",
                rs -> { ds.add(new Muc(MaintenanceLabels.violationSeverity(rs.getString(1)), rs.getLong(2))); });
        return ds;
    }

    private List<Muc> nhom(String sql, Map<String, String> nhan) {
        Map<String, Long> m = new LinkedHashMap<>();
        db.jdbc().query(sql, rs -> { m.put(rs.getString(1), rs.getLong(2)); });
        return label(m, nhan);
    }

    private static List<Muc> label(Map<String, Long> m, Map<String, String> nhan) {
        List<Muc> ds = new ArrayList<>();
        m.forEach((k, v) -> ds.add(new Muc(nhan.getOrDefault(k, k), v)));
        return ds;
    }
}