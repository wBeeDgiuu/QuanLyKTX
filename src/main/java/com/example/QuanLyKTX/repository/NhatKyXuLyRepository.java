package com.example.QuanLyKTX.repository;

import com.example.QuanLyKTX.entity.NhatKyXuLy;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface NhatKyXuLyRepository extends JpaRepository<NhatKyXuLy, Integer> {

    List<NhatKyXuLy> findByMaSinhVienOrderByThoiGianDescMaNhatKyDesc(Integer maSinhVien);
}
