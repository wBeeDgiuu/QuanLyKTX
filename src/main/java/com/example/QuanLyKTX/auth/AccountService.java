package com.example.QuanLyKTX.auth;

import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.entity.SinhVien;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Optional;

@Service
public class AccountService {

    private final SinhVienRepository sinhVienRepository;
    private final DbProcedureHelper db;
    private final PasswordEncoder passwordEncoder;

    public AccountService(SinhVienRepository sinhVienRepository,
                          DbProcedureHelper db,
                          PasswordEncoder passwordEncoder) {
        this.sinhVienRepository = sinhVienRepository;
        this.db = db;
        this.passwordEncoder = passwordEncoder;
    }

    public boolean usernameExists(String username) {
        Number res = db.callFunction("fn_TenDangNhapDaTonTai", Number.class, username.trim());
        return res != null && res.intValue() > 0;
    }

    public boolean studentCodeExists(String mssv) {
        return sinhVienRepository.existsByMaSoSinhVien(mssv.trim());
    }

    public void registerStudent(RegisterForm f) {
        try {
            db.call("sp_DangKySinhVien",
                    f.getTenDangNhap().trim(),
                    passwordEncoder.encode(f.getMatKhau()),
                    f.getMaSoSinhVien().trim(),
                    f.getHoTen().trim(),
                    f.getEmail().trim(),
                    blankToNull(f.getSoDienThoai()),
                    blankToNull(f.getLop()),
                    blankToNull(f.getKhoa()),
                    DbProcedureHelper.outInt());
        } catch (DbBusinessException e) {
            throw new DataIntegrityViolationException(e.getMessage(), e);
        }
    }

    public Optional<Integer> verifyForReset(String username, String email) {
        List<Integer> ids = db.queryProc("sp_XacMinhQuenMatKhau",
                (rs, i) -> rs.getInt("MaSinhVien"),
                username.trim(), email.trim());
        return ids.stream().findFirst();
    }

    public void resetPassword(Integer maSinhVien, String newPassword) {
        db.call("sp_DatLaiMatKhauSinhVien", maSinhVien, passwordEncoder.encode(newPassword));
    }

    public Optional<SinhVien> findStudent(Integer maSinhVien) {
        return sinhVienRepository.findById(maSinhVien);
    }

    private static String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}