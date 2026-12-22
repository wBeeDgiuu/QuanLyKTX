package com.example.QuanLyKTX.maintenance;

import com.example.QuanLyKTX.common.DbProcedureHelper;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public class MaintenanceRepository {

    public record Feedback(Integer id, Integer studentId, String studentName, String studentCode,
                           String room, String equipment, String title, String description,
                           LocalDateTime happenedAt, LocalDateTime submittedAt, String severity,
                           String status, Integer receiverId, String rejectReason,
                           Integer assignmentId, Integer technicianId, String technicianName,
                           LocalDateTime dueAt, String inspection, String repair,
                           BigDecimal cost, String approvalStatus, String approvalNote) {
        public String statusLabel() { return MaintenanceLabels.feedback(status); }
        public String severityLabel() { return MaintenanceLabels.severity(severity); }
        public String approvalLabel() { return MaintenanceLabels.approval(approvalStatus); }
    }

    public record FeedbackDetails(Feedback feedback, List<Log> history, List<Material> materials, List<Attachment> attachments) {}
    public record Option(Integer id, String label) {}
    public record RoomOption(String id, String label) {}
    public record Log(Integer id, String previousStatus, String status, String note, String by, LocalDateTime at) {}
    public record Material(Integer id, String name, int quantity, BigDecimal unitPrice, BigDecimal amount) {}
    public record Attachment(Integer id, Integer feedbackId, String path) {}

    private final DbProcedureHelper db;

    public MaintenanceRepository(DbProcedureHelper db) {
        this.db = db;
    }

    private static LocalDateTime dt(java.sql.ResultSet rs, String column) throws java.sql.SQLException {
        Timestamp timestamp = rs.getTimestamp(column);
        return timestamp == null ? null : timestamp.toLocalDateTime();
    }

    private static Integer optionalId(java.sql.ResultSet rs, String column) throws java.sql.SQLException {
        int id = rs.getInt(column);
        return rs.wasNull() ? null : id;
    }

    private static final RowMapper<Feedback> FEEDBACK_MAPPER = (rs, n) -> {
        Integer techId = optionalId(rs, "MaNhanVienBaoTri");
        return new Feedback(
                rs.getInt("MaPhanAnh"), rs.getInt("MaSinhVien"), rs.getString("HoTen"),
                rs.getString("MaSoSinhVien"), rs.getString("MaPhong"), rs.getString("TenThietBi"),
                rs.getString("TieuDe"), rs.getString("MoTa"), dt(rs, "ThoiDiemXayRa"),
                dt(rs, "NgayGui"), rs.getString("MucDo"), rs.getString("TrangThai"),
                optionalId(rs, "NguoiTiepNhan"), rs.getString("LyDoTuChoi"),
                techId, techId,
                rs.getString("TenKyThuat"), dt(rs, "HanXuLy"), rs.getString("KetQuaKiemTra"),
                rs.getString("NoiDungSuaChua"), rs.getBigDecimal("TongChiPhi"),
                rs.getString("TrangThaiDuyet"), rs.getString("GhiChuDuyet"));
    };

    public List<Feedback> search(String vaiTro, int ma, String q, String status) {
        return db.queryProc("sp_TimPhanAnh", FEEDBACK_MAPPER, vaiTro, ma, q, status);
    }

    @SuppressWarnings("unchecked")
    public Optional<FeedbackDetails> viewDetails(String vaiTro, int ma, int id) {
        List<List<Object>> res = db.queryMultiProc("sp_XemPhanAnh", List.of(
                FEEDBACK_MAPPER,
                (rs, i) -> new Log(rs.getInt("MaLichSu"), rs.getString("TrangThaiCu"),
                        rs.getString("TrangThaiMoi"), rs.getString("NoiDung"),
                        rs.getString("NguoiThucHien"), dt(rs, "ThoiGian")),
                (rs, i) -> new Material(rs.getInt("MaVatTu"), rs.getString("TenVatTu"),
                        rs.getInt("SoLuong"), rs.getBigDecimal("DonGia"), rs.getBigDecimal("ThanhTien")),
                (rs, i) -> new Attachment(rs.getInt("MaAnh"), rs.getInt("MaPhanAnh"), rs.getString("DuongDanAnh"))
        ), vaiTro, ma, id);

        if (res.isEmpty() || res.get(0).isEmpty()) return Optional.empty();
        Feedback fb = (Feedback) res.get(0).get(0);
        List<Log> logs = res.size() > 1 ? (List<Log>) (List<?>) res.get(1) : List.of();
        List<Material> mats = res.size() > 2 ? (List<Material>) (List<?>) res.get(2) : List.of();
        List<Attachment> atts = res.size() > 3 ? (List<Attachment>) (List<?>) res.get(3) : List.of();
        return Optional.of(new FeedbackDetails(fb, logs, mats, atts));
    }

    public List<RoomOption> studentRooms(int studentId) {
        return db.jdbc().query("""
            SELECT DISTINCT p.MaPhong, p.TenPhong
              FROM PhanBoPhong pb JOIN Phong p ON p.MaPhong=pb.MaPhong
             WHERE pb.MaSinhVien=? AND pb.NgayRa IS NULL AND pb.TrangThai='Đang lưu trú'
             ORDER BY p.MaPhong
            """, (rs, i) -> new RoomOption(rs.getString(1), rs.getString(2)), studentId);
    }

    public List<Option> technicians() {
        return db.jdbc().query("""
            SELECT nv.MaNhanVien, nv.TenDangNhap FROM NhanVien nv
              JOIN VaiTro v ON v.MaVaiTro=nv.MaVaiTro
             WHERE v.TenVaiTro='NHAN_VIEN_BAO_TRI' AND nv.TrangThai='HOAT_DONG'
             ORDER BY nv.TenDangNhap
            """, (rs, i) -> new Option(rs.getInt(1), rs.getString(2)));
    }

    public List<Option> students() {
        return db.jdbc().query("SELECT MaSinhVien, CONCAT(MaSoSinhVien, ' - ', HoTen) FROM SinhVien ORDER BY HoTen",
                (rs, i) -> new Option(rs.getInt(1), rs.getString(2)));
    }

    public Optional<Attachment> attachment(int id) {
        return db.jdbc().query(
                        "SELECT MaAnh, MaPhanAnh, DuongDanAnh FROM AnhPhanAnh WHERE MaAnh=?",
                        (rs, i) -> new Attachment(rs.getInt(1), rs.getInt(2), rs.getString(3)), id)
                .stream().findFirst();
    }

    public int create(int studentId, String room, String equipment, String title, String description,
                      LocalDateTime happened, String severity, String attachmentPath) {
        List<Object> outs = db.call("sp_GuiPhanAnh",
                studentId, room, equipment, title, description, happened, severity, attachmentPath,
                DbProcedureHelper.outInt());
        return ((Number) outs.get(0)).intValue();
    }

    public void receive(int managerId, int id) { db.call("sp_TiepNhanPhanAnh", managerId, id); }
    public void reject(int managerId, int id, String reason) { db.call("sp_TuChoiPhanAnh", managerId, id, reason); }
    public void assign(int managerId, int id, int technicianId, LocalDateTime due) { db.call("sp_PhanCongBaoTri", managerId, id, technicianId, due); }
    public void start(int techId, int id) { db.call("sp_BatDauXuLy", techId, id); }
    public void addMaterial(int techId, int id, String name, int qty, BigDecimal price) { db.call("sp_ThemVatTu", techId, id, name, qty, price); }
    public void removeMaterial(int techId, int id, int materialId) { db.call("sp_XoaVatTu", techId, id, materialId); }
    public void updateRepair(int techId, int id, String inspection, String repair) { db.call("sp_BaoCaoKetQuaSuaChua", techId, id, inspection, repair); }
    public void decision(int adminId, int id, boolean approve, String note) { db.call("sp_DuyetChiPhiBaoTri", adminId, id, approve ? 1 : 0, note); }
    public void finish(int managerId, int id) { db.call("sp_NghiemThuBaoTri", managerId, id); }
}