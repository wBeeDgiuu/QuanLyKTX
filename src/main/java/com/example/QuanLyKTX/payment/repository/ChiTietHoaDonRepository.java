package com.example.QuanLyKTX.payment.repository;

import com.example.QuanLyKTX.payment.entity.ChiTietHoaDon;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ChiTietHoaDonRepository extends JpaRepository<ChiTietHoaDon, Integer> {

    List<ChiTietHoaDon> findByHoaDon_MaHoaDon(Integer maHoaDon);
}