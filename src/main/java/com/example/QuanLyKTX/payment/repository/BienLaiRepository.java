package com.example.QuanLyKTX.payment.repository;

import com.example.QuanLyKTX.payment.entity.BienLai;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface BienLaiRepository extends JpaRepository<BienLai, Integer> {

    Optional<BienLai> findByThanhToan_MaThanhToan(Integer maThanhToan);

    // Biên lai của một sinh viên
    List<BienLai> findByHoaDon_MaSinhVienOrderByNgayLapDesc(Integer maSinhVien);
}