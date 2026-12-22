package com.example.QuanLyKTX.auth;

import com.example.QuanLyKTX.entity.NhanVien;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Collection;

public interface NhanVienRepository extends JpaRepository<NhanVien, Integer> {
    long countByVaiTro_TenVaiTroIn(Collection<String> roles);
}