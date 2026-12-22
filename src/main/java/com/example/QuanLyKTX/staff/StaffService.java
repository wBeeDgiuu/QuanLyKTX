package com.example.QuanLyKTX.staff;

import com.example.QuanLyKTX.auth.NhanVienRepository;
import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.entity.NhanVien;
import com.example.QuanLyKTX.entity.VaiTro;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Service
public class StaffService {

    public static final Map<String, String> ROLE_OPTIONS = roleOptions();

    private static Map<String, String> roleOptions() {
        Map<String, String> m = new LinkedHashMap<>();
        m.put(Roles.NV_QUAN_LY, Roles.label(Roles.NV_QUAN_LY));
        m.put(Roles.NV_THU_PHI, Roles.label(Roles.NV_THU_PHI));
        m.put(Roles.NV_BAO_TRI, Roles.label(Roles.NV_BAO_TRI));
        return m;
    }

    private static final List<String> STAFF_ROLES = List.copyOf(ROLE_OPTIONS.keySet());

    private final NhanVienRepository nhanVienRepository;
    private final DbProcedureHelper db;
    private final PasswordEncoder passwordEncoder;

    public StaffService(NhanVienRepository nhanVienRepository, DbProcedureHelper db,
                        PasswordEncoder passwordEncoder) {
        this.nhanVienRepository = nhanVienRepository;
        this.db = db;
        this.passwordEncoder = passwordEncoder;
    }

    public static boolean isStaffRole(String role) {
        return role != null && STAFF_ROLES.contains(role);
    }

    public boolean usernameExists(String username) {
        Number res = db.callFunction("fn_TenDangNhapDaTonTai", Number.class, username.trim());
        return res != null && res.intValue() > 0;
    }

    public List<NhanVien> search(Integer adminId, String keyword, String role) {
        return db.queryProc("sp_TimNhanVien", (rs, i) -> {
            NhanVien nv = new NhanVien();
            nv.setMaNhanVien(rs.getInt("MaNhanVien"));
            nv.setTenDangNhap(rs.getString("TenDangNhap"));
            nv.setHoTen(rs.getString("HoTen"));
            nv.setTrangThai(rs.getString("TrangThai"));
            VaiTro vt = new VaiTro();
            vt.setTenVaiTro(rs.getString("TenVaiTro"));
            nv.setVaiTro(vt);
            return nv;
        }, adminId, keyword, role);
    }

    public Optional<NhanVien> findStaff(Integer maNhanVien) {
        return nhanVienRepository.findById(maNhanVien)
                .filter(t -> isStaffRole(t.getVaiTro().getTenVaiTro()));
    }

    public void create(Integer adminId, StaffForm f) {
        db.call("sp_ThemNhanVien",
                adminId,
                f.getTenDangNhap().trim(),
                passwordEncoder.encode(f.getMatKhau()),
                f.getVaiTro(),
                null,
                DbProcedureHelper.outInt());
    }

    public void update(Integer adminId, Integer maNhanVienSua, String newRole, String newPassword) {
        String encoded = (newPassword != null && !newPassword.isBlank())
                ? passwordEncoder.encode(newPassword) : null;
        db.call("sp_CapNhatNhanVien", adminId, maNhanVienSua, newRole, encoded);
    }

    public boolean toggleLock(Integer adminId, Integer maNhanVienSua) {
        List<Object> outs = db.call("sp_DoiKhoaNhanVien", adminId, maNhanVienSua, DbProcedureHelper.outTinyInt());
        return !outs.isEmpty() && outs.get(0) != null && ((Number) outs.get(0)).intValue() == 1;
    }
}