package com.example.QuanLyKTX.registration;

import com.example.QuanLyKTX.entity.DonDangKy;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

@Repository
public interface DonDangKyRepository extends JpaRepository<DonDangKy, Integer> {

    List<DonDangKy> findBySinhVien_MaSinhVienOrderByNgayGuiDesc(Integer maSinhVien);

    boolean existsBySinhVien_MaSinhVienAndTrangThaiIn(Integer maSinhVien, Collection<String> trangThai);

    Optional<DonDangKy> findFirstBySinhVien_MaSinhVienAndTrangThaiOrderByNgayCapNhatDesc(Integer maSinhVien, String trangThai);

    List<DonDangKy> findByTrangThaiOrderByNgayGuiAsc(String trangThai);

    long countByTrangThai(String trangThai);

    long countBySinhVien_MaSinhVienAndTrangThai(Integer maSinhVien, String trangThai);

    /** status = "" để lấy mọi trạng thái; q = "" để lấy tất cả (tìm theo họ tên / MSSV). */
    @Query("select d from DonDangKy d join fetch d.sinhVien s "
         + "left join fetch d.loaiPhong left join fetch d.toaNha "
         + "where (:status = '' or d.trangThai = :status) "
         + "and (lower(s.hoTen) like lower(concat('%', :q, '%')) "
         + "     or lower(s.maSoSinhVien) like lower(concat('%', :q, '%'))) "
         + "order by d.ngayGui desc")
    List<DonDangKy> search(@Param("status") String status, @Param("q") String q);
}
