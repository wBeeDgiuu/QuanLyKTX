package com.example.QuanLyKTX.registration;

import com.example.QuanLyKTX.entity.LichSuDangKy;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface LichSuDangKyRepository extends JpaRepository<LichSuDangKy, Integer> {
    List<LichSuDangKy> findByDon_MaDonOrderByThoiGianDescMaLichSuDesc(Integer maDon);
}
