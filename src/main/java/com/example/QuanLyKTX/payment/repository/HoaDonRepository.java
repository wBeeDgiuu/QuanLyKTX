package com.example.QuanLyKTX.payment.repository;

import com.example.QuanLyKTX.payment.entity.HoaDon;
import com.example.QuanLyKTX.payment.entity.TrangThaiHoaDon;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;

public interface HoaDonRepository extends JpaRepository<HoaDon, Integer> {

    long countByKyThuAndTrangThaiNot(String kyThu, TrangThaiHoaDon trangThai);

    long countByKyThuAndTrangThai(String kyThu, TrangThaiHoaDon trangThai);

    long countByMaSinhVienAndTrangThaiNot(Integer maSinhVien, TrangThaiHoaDon trangThai);

    long countByMaSinhVienAndTrangThai(Integer maSinhVien, TrangThaiHoaDon trangThai);

    // Tổng phải thu của một sinh viên (không tính hóa đơn đã hủy)
    @Query("""
            select coalesce(sum(h.tongTien), 0) from HoaDon h
            where h.maSinhVien = :maSinhVien and h.trangThai <> :huy
            """)
    BigDecimal tongPhaiThuTheoSinhVien(@Param("maSinhVien") Integer maSinhVien,
                                       @Param("huy") TrangThaiHoaDon huy);

    // Số hóa đơn theo từng trạng thái trong một kỳ
    @Query("""
            select h.trangThai, count(h) from HoaDon h
            where h.kyThu = :kyThu group by h.trangThai
            """)
    List<Object[]> demTheoTrangThai(@Param("kyThu") String kyThu);
    // Hóa đơn của một sinh viên (mới nhất trước)
    List<HoaDon> findByMaSinhVienOrderByNgayLapDesc(Integer maSinhVien);
    // Hóa đơn theo nhóm trạng thái (dùng cho danh sách công nợ)
    List<HoaDon> findByTrangThaiInOrderByHanThanhToan(Collection<TrangThaiHoaDon> trangThais);

    // Kiểm tra trùng: một sinh viên đã có hóa đơn kỳ này chưa
    boolean existsByMaSinhVienAndKyThu(Integer maSinhVien, String kyThu);

    // Tìm kiếm và lọc: tham số nào để null thì bỏ qua
    @Query("""
            select h from HoaDon h
            where (:kyThu is null or h.kyThu = :kyThu)
              and (:maSinhVien is null or h.maSinhVien = :maSinhVien)
              and (:trangThai is null or h.trangThai = :trangThai)
            order by h.ngayLap desc, h.maHoaDon desc
            """)
    List<HoaDon> timKiem(@Param("kyThu") String kyThu,
                         @Param("maSinhVien") Integer maSinhVien,
                         @Param("trangThai") TrangThaiHoaDon trangThai);

    // Hóa đơn quá hạn: quá hạn thanh toán mà chưa thanh toán đủ
    @Query("""
            select h from HoaDon h
            where h.hanThanhToan < :ngay
              and h.trangThai in :trangThais
            order by h.hanThanhToan
            """)
    List<HoaDon> timQuaHan(@Param("ngay") LocalDate ngay,
                           @Param("trangThais") Collection<TrangThaiHoaDon> trangThais);

    // Tổng phải thu của một kỳ (không tính hóa đơn đã hủy)
    @Query("""
            select coalesce(sum(h.tongTien), 0) from HoaDon h
            where h.kyThu = :kyThu and h.trangThai <> :huy
            """)
    BigDecimal tongPhaiThuTheoKy(@Param("kyThu") String kyThu,
                                 @Param("huy") TrangThaiHoaDon huy);

    // Hóa đơn chưa thanh toán đủ của sinh viên, hạn thanh toán không muộn hơn ngày :den (gồm cả quá hạn)
    @Query("""
            select count(h) from HoaDon h
            where h.maSinhVien = :maSinhVien
              and h.trangThai in :trangThais
              and h.hanThanhToan <= :den
            """)
    long demSapDenHan(@Param("maSinhVien") Integer maSinhVien,
                      @Param("trangThais") Collection<TrangThaiHoaDon> trangThais,
                      @Param("den") LocalDate den);
}
