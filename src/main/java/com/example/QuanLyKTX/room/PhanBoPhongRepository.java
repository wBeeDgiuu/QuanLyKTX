package com.example.QuanLyKTX.room;

import com.example.QuanLyKTX.entity.PhanBoPhong;
import com.example.QuanLyKTX.entity.PhanBoPhongId;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.List;

@Repository
public interface PhanBoPhongRepository extends JpaRepository<PhanBoPhong, PhanBoPhongId> {
    List<PhanBoPhong> findByTrangThai(String trangThai);
}