package com.example.QuanLyKTX.config;

import com.example.QuanLyKTX.common.DbProcedureHelper;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;
import java.util.List;

@Service
public class CustomUserDetailsService implements UserDetailsService {
    private final DbProcedureHelper db;
    public CustomUserDetailsService(DbProcedureHelper db) { this.db = db; }

    @Override
    public UserDetails loadUserByUsername(String username) throws UsernameNotFoundException {
        List<CustomUserDetails> rows = db.queryProc("sp_LayThongTinDangNhap", (rs, i) ->
                new CustomUserDetails(
                        rs.getInt("MaNguoiDung"),
                        rs.getString("TenDangNhap"),
                        rs.getString("MatKhau"),
                        rs.getString("VaiTro"),
                        rs.getBoolean("BiKhoa"),
                        rs.getString("HoTen")
                ), username == null ? "" : username.trim());
        if (rows.isEmpty()) throw new UsernameNotFoundException("Không tìm thấy tài khoản");
        return rows.get(0);
    }
}