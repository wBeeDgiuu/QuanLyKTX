package com.example.QuanLyKTX.student;

import com.example.QuanLyKTX.common.DbProcedureHelper;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class StudentService {

    public record StudentRow(Integer maSinhVien, String maSoSinhVien, String hoTen, String lop, String khoa,
                             String email, String soDienThoai, boolean biKhoa) {}

    private final DbProcedureHelper db;

    public StudentService(DbProcedureHelper db) {
        this.db = db;
    }

    public List<StudentRow> search(Integer staffId, String keyword) {
        return db.queryProc("sp_TimSinhVien", (rs, i) -> new StudentRow(
                rs.getInt("MaSinhVien"),
                rs.getString("MaSoSinhVien"),
                rs.getString("HoTen"),
                rs.getString("Lop"),
                rs.getString("Khoa"),
                rs.getString("Email"),
                rs.getString("SoDienThoai"),
                rs.getBoolean("BiKhoa")
        ), staffId, keyword);
    }

    public boolean toggleLock(Integer adminId, Integer maSinhVien) {
        List<Object> outs = db.call("sp_DoiKhoaSinhVien", adminId, maSinhVien, DbProcedureHelper.outTinyInt());
        return !outs.isEmpty() && outs.get(0) != null && ((Number) outs.get(0)).intValue() == 1;
    }
}