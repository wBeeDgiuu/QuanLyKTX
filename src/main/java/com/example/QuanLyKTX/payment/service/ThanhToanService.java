package com.example.QuanLyKTX.payment.service;

import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.payment.entity.*;
import com.example.QuanLyKTX.payment.repository.BienLaiRepository;
import com.example.QuanLyKTX.payment.repository.ThanhToanRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.List;

@Service
@RequiredArgsConstructor
public class ThanhToanService {

    private final ThanhToanRepository thanhToanRepository;
    private final BienLaiRepository bienLaiRepository;
    private final DbProcedureHelper db;

    public void guiThanhToan(Integer maSinhVien, Integer maHoaDon, BigDecimal soTien, PhuongThuc phuongThuc) {
        try {
            db.call("sp_GuiThanhToan", maSinhVien, maHoaDon, soTien, phuongThuc.name(), DbProcedureHelper.outInt());
        } catch (DbBusinessException e) {
            throw new NghiepVuException(e.getMessage());
        }
    }

    public BienLai xacNhan(Integer maThanhToan, Integer maNhanVien) {
        try {
            List<Object> outs = db.call("sp_XacNhanThanhToan", maNhanVien, maThanhToan, DbProcedureHelper.outInt());
            Integer maBienLai = ((Number) outs.get(0)).intValue();
            return bienLaiRepository.findById(maBienLai)
                    .orElseThrow(() -> new NghiepVuException("Không tìm thấy biên lai vừa lập"));
        } catch (DbBusinessException e) {
            throw new NghiepVuException(e.getMessage());
        }
    }

    public void tuChoi(Integer maThanhToan, Integer maNhanVien) {
        try { db.call("sp_TuChoiThanhToan", maNhanVien, maThanhToan); }
        catch (DbBusinessException e) { throw new NghiepVuException(e.getMessage()); }
    }

    public List<ThanhToan> layDanhSachChoXacNhan() {
        return thanhToanRepository.findByTrangThaiOrderByNgayThanhToanAsc(TrangThaiThanhToan.CHO_XAC_NHAN);
    }

    public List<ThanhToan> lichSuTheoHoaDon(Integer maHoaDon) {
        return thanhToanRepository.findByHoaDon_MaHoaDonOrderByNgayThanhToanDesc(maHoaDon);
    }

    public BienLai layBienLaiTheoThanhToan(Integer maThanhToan) {
        return bienLaiRepository.findByThanhToan_MaThanhToan(maThanhToan)
                .orElseThrow(() -> new NghiepVuException("Giao dịch này chưa có biên lai"));
    }

    public List<BienLai> layBienLaiCuaSinhVien(Integer maSinhVien) {
        return bienLaiRepository.findByHoaDon_MaSinhVienOrderByNgayLapDesc(maSinhVien);
    }
}