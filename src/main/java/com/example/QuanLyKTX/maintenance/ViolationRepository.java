package com.example.QuanLyKTX.maintenance;

import com.example.QuanLyKTX.common.DbProcedureHelper;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public class ViolationRepository {
    public record Violation(Integer id, Integer studentId, String studentName, String studentCode,
                            String room, LocalDateTime happenedAt, String place, String description,
                            String severity, String status, LocalDateTime createdAt,
                            String recordedBy, String resolution, BigDecimal fine, String resolutionNote,
                            LocalDateTime resolvedAt) {
        public String statusLabel() { return resolution != null ? "Đã xử lý" : MaintenanceLabels.violation(status); }
        public String severityLabel() { return MaintenanceLabels.violationSeverity(severity); }
    }

    private final DbProcedureHelper db;

    public ViolationRepository(DbProcedureHelper db) {
        this.db = db;
    }

    private static LocalDateTime date(java.sql.ResultSet rs, String key) throws java.sql.SQLException {
        Timestamp t = rs.getTimestamp(key);
        return t == null ? null : t.toLocalDateTime();
    }

    private static final RowMapper<Violation> MAPPER = (rs, i) -> new Violation(
            rs.getInt("MaBienBan"), rs.getInt("MaSinhVien"), rs.getString("HoTen"),
            rs.getString("MaSoSinhVien"), rs.getString("MaPhong"), date(rs, "ThoiGianViPham"),
            rs.getString("DiaDiem"), rs.getString("NoiDung"), rs.getString("MucDo"),
            rs.getString("TrangThai"), date(rs, "NgayLap"), rs.getString("TenNguoiLap"),
            rs.getString("HinhThucXuLy"), rs.getBigDecimal("SoTienPhat"),
            rs.getString("GhiChuXuLy"), date(rs, "NgayQuyetDinh"));

    public List<Violation> search(String vaiTro, int ma, String q, String status,
                                  LocalDate from, LocalDate to, String severity) {
        return db.queryProc("sp_TimBienBanViPham", MAPPER, vaiTro, ma, q, status, from, to, severity);
    }

    public Optional<Violation> find(int id) {
        return db.jdbc().query("SELECT * FROM v_BienBanViPhamChiTiet WHERE MaBienBan = ?", MAPPER, id)
                .stream().findFirst();
    }

    public int create(int authorId, int studentId, String room, LocalDateTime at, String place, String text, String level) {
        List<Object> outs = db.call("sp_LapBienBanViPham",
                authorId, studentId, room, at, place, text, level, DbProcedureHelper.outInt());
        return ((Number) outs.get(0)).intValue();
    }

    public void requestReview(int managerId, int id) { db.call("sp_TrinhXemXetBienBan", managerId, id); }
    public void decide(int adminId, int id, String method, BigDecimal fine, String note) { db.call("sp_QuyetDinhXuLyViPham", adminId, id, method, fine, note); }
}