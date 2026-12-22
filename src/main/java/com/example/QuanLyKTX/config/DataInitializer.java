package com.example.QuanLyKTX.config;

import com.example.QuanLyKTX.auth.NhanVienRepository;
import com.example.QuanLyKTX.auth.VaiTroRepository;
import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.entity.NhanVien;
import com.example.QuanLyKTX.entity.VaiTro;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Component
public class DataInitializer implements CommandLineRunner {

    private final VaiTroRepository vaiTroRepository;
    private final NhanVienRepository nhanVienRepository;
    private final PasswordEncoder passwordEncoder;

    public DataInitializer(VaiTroRepository vaiTroRepository, NhanVienRepository nhanVienRepository,
                           PasswordEncoder passwordEncoder) {
        this.vaiTroRepository = vaiTroRepository;
        this.nhanVienRepository = nhanVienRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional
    public void run(String... args) {
        for (String ten : List.of(Roles.BAN_QUAN_LY, Roles.NV_QUAN_LY, Roles.NV_THU_PHI, Roles.NV_BAO_TRI)) {
            if (vaiTroRepository.findByTenVaiTro(ten).isEmpty()) {
                VaiTro vt = new VaiTro();
                vt.setTenVaiTro(ten);
                vt.setMoTa(Roles.label(ten));
                vaiTroRepository.save(vt);
            }
        }
        if (nhanVienRepository.count() == 0) {
            VaiTro bql = vaiTroRepository.findByTenVaiTro(Roles.BAN_QUAN_LY).orElseThrow();
            NhanVien admin = new NhanVien();
            admin.setTenDangNhap("admin");
            admin.setMatKhau(passwordEncoder.encode("123"));
            admin.setHoTen("Ban quản lý KTX");
            admin.setVaiTro(bql);
            admin.setTrangThai(NhanVien.HOAT_DONG);
            nhanVienRepository.save(admin);
        }
    }
}