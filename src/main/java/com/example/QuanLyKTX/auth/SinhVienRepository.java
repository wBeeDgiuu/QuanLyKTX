package com.example.QuanLyKTX.auth;

import com.example.QuanLyKTX.entity.SinhVien;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SinhVienRepository extends JpaRepository<SinhVien, Integer> {
    boolean existsByMaSoSinhVien(String maSoSinhVien);
}