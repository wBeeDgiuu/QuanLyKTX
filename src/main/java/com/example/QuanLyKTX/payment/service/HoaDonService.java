package com.example.QuanLyKTX.payment.service;

import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.payment.dto.DongChiTietRequest;
import com.example.QuanLyKTX.payment.dto.TaoHoaDonRequest;
import com.example.QuanLyKTX.payment.entity.HoaDon;
import com.example.QuanLyKTX.payment.entity.TrangThaiHoaDon;
import com.example.QuanLyKTX.payment.repository.HoaDonRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.sql.Date;
import java.util.List;

@Service
@RequiredArgsConstructor
public class HoaDonService {

    private final HoaDonRepository hoaDonRepository;
    private final DbProcedureHelper db;

    public HoaDon taoHoaDon(Integer maNhanVien, TaoHoaDonRequest req) {
        try {
            List<DongChiTietRequest> items = req.chiTiet();
            DongChiTietRequest first = items.get(0);
            List<Object> outs = db.call("sp_TaoHoaDon",
                    maNhanVien,
                    req.maSinhVien(),
                    req.kyThu(),
                    req.hanThanhToan(),
                    first.loaiKhoan().name(),
                    first.moTa(),
                    first.soLuong(),
                    first.donGia(),
                    DbProcedureHelper.outInt());
            Integer maHoaDon = ((Number) outs.get(0)).intValue();
            for (int i = 1; i < items.size(); i++) {
                DongChiTietRequest d = items.get(i);
                db.call("sp_ThemChiTietHoaDon",
                        maNhanVien, maHoaDon, d.loaiKhoan().name(), d.moTa(), d.soLuong(), d.donGia());
            }
            return layTheoId(maHoaDon);
        } catch (DbBusinessException e) {
            throw new NghiepVuException(e.getMessage());
        }
    }

    public HoaDon layTheoId(Integer maHoaDon) {
        return hoaDonRepository.findById(maHoaDon)
                .orElseThrow(() -> new NghiepVuException("Không tìm thấy hóa đơn " + maHoaDon));
    }

    public List<HoaDon> timKiem(String kyThu, Integer maSinhVien, TrangThaiHoaDon trangThai) {
        String ky = (kyThu == null || kyThu.isBlank()) ? null : kyThu;
        String tt = (trangThai == null) ? null : trangThai.name();
        return db.queryProc("sp_TimHoaDon", (rs, i) -> {
            HoaDon h = new HoaDon();
            h.setMaHoaDon(rs.getInt("MaHoaDon"));
            h.setMaSinhVien(rs.getInt("MaSinhVien"));
            int hd = rs.getInt("MaHopDong");
            if (!rs.wasNull()) h.setMaHopDong(hd);
            h.setKyThu(rs.getString("KyThu"));
            Date nl = rs.getDate("NgayLap");
            Date htt = rs.getDate("HanThanhToan");
            if (nl != null) h.setNgayLap(nl.toLocalDate());
            if (htt != null) h.setHanThanhToan(htt.toLocalDate());
            h.setTongTien(rs.getBigDecimal("TongTien"));
            h.setTrangThai(TrangThaiHoaDon.valueOf(rs.getString("TrangThai")));
            h.setGhiChu(rs.getString("GhiChu"));
            return h;
        }, ky, maSinhVien, tt);
    }

    public List<HoaDon> layHoaDonCuaSinhVien(Integer maSinhVien) {
        return timKiem(null, maSinhVien, null);
    }

    public List<HoaDon> layDanhSachCongNo() {
        return db.jdbc().query("SELECT * FROM v_CongNoHoaDon", (rs, i) -> {
            HoaDon h = new HoaDon();
            h.setMaHoaDon(rs.getInt("MaHoaDon"));
            h.setMaSinhVien(rs.getInt("MaSinhVien"));
            h.setKyThu(rs.getString("KyThu"));
            h.setTongTien(rs.getBigDecimal("TongTien"));
            Date htt = rs.getDate("HanThanhToan");
            if (htt != null) h.setHanThanhToan(htt.toLocalDate());
            h.setTrangThai(TrangThaiHoaDon.valueOf(rs.getString("TrangThai")));
            return h;
        });
    }

    public BigDecimal soConNo(Integer maHoaDon) {
        BigDecimal val = db.callFunction("fn_SoConNo", BigDecimal.class, maHoaDon);
        return val != null ? val : BigDecimal.ZERO;
    }

    public int capNhatQuaHan() {
        List<Object> outs = db.call("sp_CapNhatQuaHan", DbProcedureHelper.outInt());
        return (!outs.isEmpty() && outs.get(0) != null) ? ((Number) outs.get(0)).intValue() : 0;
    }

    public void huyHoaDon(Integer maNhanVien, Integer maHoaDon, String lyDo) {
        try { db.call("sp_HuyHoaDon", maNhanVien, maHoaDon, lyDo); }
        catch (DbBusinessException e) { throw new NghiepVuException(e.getMessage()); }
    }

    public HoaDon layHoaDonCuaChuSoHuu(Integer maHoaDon, Integer maSinhVien) {
        HoaDon hoaDon = layTheoId(maHoaDon);
        if (!hoaDon.getMaSinhVien().equals(maSinhVien)) {
            throw new NghiepVuException("Bạn không có quyền xem hóa đơn này");
        }
        return hoaDon;
    }
}