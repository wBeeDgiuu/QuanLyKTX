package com.example.QuanLyKTX.repository;

import com.example.QuanLyKTX.entity.YeuCauHopDong;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface YeuCauHopDongRepository extends JpaRepository<YeuCauHopDong, Integer> {

    List<YeuCauHopDong> findByMaSinhVienOrderByNgayGuiDesc(Integer maSinhVien);

    List<YeuCauHopDong> findByTrangThaiOrderByNgayGuiAsc(String trangThai);

    boolean existsByMaHopDongAndTrangThai(Integer maHopDong, String trangThai);

    long countByTrangThai(String trangThai);
}