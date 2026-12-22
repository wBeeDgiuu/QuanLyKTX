package com.example.QuanLyKTX.repository;

import com.example.QuanLyKTX.entity.HopDong;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.util.Collection;
import java.util.Optional;


import java.util.List;

@Repository
public interface HopDongRepository extends JpaRepository<HopDong, Integer> {

    /** Hợp đồng của một sinh viên (dùng cho trang "Hợp đồng của tôi"). */
    List<HopDong> findByMaSinhVien(Integer maSinhVien);
    boolean existsByMaSinhVien(Integer maSinhVien);

    boolean existsByMaSinhVienAndTrangThaiIn(Integer maSinhVien, Collection<String> trangThai);

    Optional<HopDong> findFirstByMaSinhVienAndTrangThaiInOrderByMaHopDongDesc(Integer maSinhVien, Collection<String> trangThai);

    List<HopDong> findByTrangThaiOrderByMaHopDongAsc(String trangThai);

    long countByTrangThai(String trangThai);

    long countByTrangThaiIn(Collection<String> trangThai);

    long countByMaSinhVienAndTrangThai(Integer maSinhVien, String trangThai);

    /** Tìm theo mã hợp đồng, mã phòng, trạng thái, hoặc họ tên / MSSV của sinh viên. */
    @Query("select h from HopDong h "
         + "where cast(h.maHopDong as string) like concat('%', :keyword, '%') "
         + "or lower(h.maPhong) like lower(concat('%', :keyword, '%')) "
         + "or lower(coalesce(h.trangThai, '')) like lower(concat('%', :keyword, '%')) "
         + "or h.maSinhVien in (select s.maSinhVien from SinhVien s "
         + "    where lower(s.hoTen) like lower(concat('%', :keyword, '%')) "
         + "       or lower(s.maSoSinhVien) like lower(concat('%', :keyword, '%'))) "
         + "order by h.maHopDong desc")
    List<HopDong> searchContracts(@Param("keyword") String keyword);
}
