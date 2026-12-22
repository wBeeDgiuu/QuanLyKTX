package com.example.QuanLyKTX.payment.repository;

import com.example.QuanLyKTX.payment.entity.ThanhToan;
import com.example.QuanLyKTX.payment.entity.TrangThaiThanhToan;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.util.List;

public interface ThanhToanRepository extends JpaRepository<ThanhToan, Integer> {

    // Tổng đã thu của một sinh viên
    @Query("""
            select coalesce(sum(t.soTien), 0) from ThanhToan t
            where t.hoaDon.maSinhVien = :maSinhVien and t.trangThai = :trangThai
            """)
    BigDecimal tongDaThuTheoSinhVien(@Param("maSinhVien") Integer maSinhVien,
                                     @Param("trangThai") TrangThaiThanhToan trangThai);

    // Lịch sử thanh toán của một hóa đơn
    List<ThanhToan> findByHoaDon_MaHoaDonOrderByNgayThanhToanDesc(Integer maHoaDon);

    // Lịch sử thanh toán của một sinh viên
    List<ThanhToan> findByHoaDon_MaSinhVienOrderByNgayThanhToanDesc(Integer maSinhVien);

    // Các giao dịch đang chờ nhân viên thu phí xác nhận
    List<ThanhToan> findByTrangThaiOrderByNgayThanhToanAsc(TrangThaiThanhToan trangThai);

    // Tổng đã thu của một hóa đơn (chỉ tính giao dịch thành công)
    @Query("""
            select coalesce(sum(t.soTien), 0) from ThanhToan t
            where t.hoaDon.maHoaDon = :maHoaDon and t.trangThai = :trangThai
            """)
    BigDecimal tongDaThuCuaHoaDon(@Param("maHoaDon") Integer maHoaDon,
                                  @Param("trangThai") TrangThaiThanhToan trangThai);

    // Tổng đã thu của một kỳ
    @Query("""
            select coalesce(sum(t.soTien), 0) from ThanhToan t
            where t.hoaDon.kyThu = :kyThu and t.trangThai = :trangThai
            """)
    BigDecimal tongDaThuTheoKy(@Param("kyThu") String kyThu,
                               @Param("trangThai") TrangThaiThanhToan trangThai);
}