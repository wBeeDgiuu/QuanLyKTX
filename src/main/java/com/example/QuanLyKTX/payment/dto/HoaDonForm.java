package com.example.QuanLyKTX.payment.dto;

import com.example.QuanLyKTX.payment.entity.LoaiKhoan;
import lombok.Getter;
import lombok.Setter;
import org.springframework.format.annotation.DateTimeFormat;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;

@Getter
@Setter
public class HoaDonForm {

    private Integer maSinhVien;
    private Integer maHopDong;
    private String kyThu = YearMonth.now().toString();   // ví dụ 2026-11

    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    private LocalDate hanThanhToan = LocalDate.now().plusDays(15);

    private BigDecimal tienPhong;
    private BigDecimal soDien;
    private BigDecimal donGiaDien;
    private BigDecimal soNuoc;
    private BigDecimal donGiaNuoc;
    private BigDecimal tienWifi;
    private String moTaKhac;
    private BigDecimal tienKhac;

    // Chuyển dữ liệu form thành yêu cầu lập hóa đơn
    public TaoHoaDonRequest toRequest() {
        if (maSinhVien == null) {
            throw new IllegalArgumentException("Vui lòng nhập mã sinh viên");
        }
        if (kyThu == null || !kyThu.matches("\\d{4}-(0[1-9]|1[0-2])")) {
            throw new IllegalArgumentException("Kỳ thu phải có dạng yyyy-MM, ví dụ 2026-11");
        }
        if (hanThanhToan == null) {
            throw new IllegalArgumentException("Vui lòng chọn hạn thanh toán");
        }

        List<DongChiTietRequest> ds = new ArrayList<>();
        if (coGiaTri(tienPhong)) {
            ds.add(new DongChiTietRequest(LoaiKhoan.PHONG, "Tiền phòng", BigDecimal.ONE, tienPhong));
        }
        if (coGiaTri(soDien) && coGiaTri(donGiaDien)) {
            ds.add(new DongChiTietRequest(LoaiKhoan.DIEN, "Tiền điện", soDien, donGiaDien));
        }
        if (coGiaTri(soNuoc) && coGiaTri(donGiaNuoc)) {
            ds.add(new DongChiTietRequest(LoaiKhoan.NUOC, "Tiền nước", soNuoc, donGiaNuoc));
        }
        if (coGiaTri(tienWifi)) {
            ds.add(new DongChiTietRequest(LoaiKhoan.WIFI, "Phí wifi", BigDecimal.ONE, tienWifi));
        }
        if (coGiaTri(tienKhac)) {
            String mo = (moTaKhac == null || moTaKhac.isBlank()) ? "Khoản khác" : moTaKhac;
            ds.add(new DongChiTietRequest(LoaiKhoan.KHAC, mo, BigDecimal.ONE, tienKhac));
        }
        if (ds.isEmpty()) {
            throw new IllegalArgumentException("Hóa đơn phải có ít nhất một khoản thu");
        }
        return new TaoHoaDonRequest(maSinhVien, maHopDong, kyThu, hanThanhToan, ds);
    }

    private static boolean coGiaTri(BigDecimal v) {
        return v != null && v.signum() > 0;
    }
}