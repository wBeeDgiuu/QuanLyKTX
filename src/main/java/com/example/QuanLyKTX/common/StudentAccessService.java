package com.example.QuanLyKTX.common;

import org.springframework.stereotype.Service;
import java.util.List;

@Service
public class StudentAccessService {

    private final DbProcedureHelper db;

    public StudentAccessService(DbProcedureHelper db) {
        this.db = db;
    }

    public StudentAccess of(Integer maSinhVien) {
        List<StudentAccess> rows = db.queryProc("sp_QuyenTruyCapSinhVien",
                (rs, i) -> new StudentAccess(rs.getBoolean("DaDangKy"), rs.getBoolean("CoHopDongHieuLuc")),
                maSinhVien);
        return rows.isEmpty() ? new StudentAccess(false, false) : rows.get(0);
    }
}