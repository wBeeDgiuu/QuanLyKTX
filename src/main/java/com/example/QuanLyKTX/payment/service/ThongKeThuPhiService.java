package com.example.QuanLyKTX.payment.service;

import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.payment.dto.ThongKeThuPhi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.List;

@Service
@RequiredArgsConstructor
public class ThongKeThuPhiService {

    private final DbProcedureHelper db;

    public ThongKeThuPhi thongKeTheoKy(String kyThu) {
        List<ThongKeThuPhi> rows = db.queryProc("sp_ThongKeThuPhiTheoKy", (rs, i) -> new ThongKeThuPhi(
                rs.getBigDecimal("TongPhaiThu"),
                rs.getBigDecimal("DaThu"),
                rs.getBigDecimal("ConNo"),
                rs.getLong("SoHoaDon"),
                rs.getLong("SoQuaHan")
        ), kyThu);
        return rows.isEmpty() ? new ThongKeThuPhi(BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, 0, 0) : rows.get(0);
    }

    public ThongKeThuPhi thongKeTheoSinhVien(Integer maSinhVien) {
        List<ThongKeThuPhi> rows = db.queryProc("sp_ThongKeThuPhiTheoSinhVien", (rs, i) -> new ThongKeThuPhi(
                rs.getBigDecimal("TongPhaiThu"),
                rs.getBigDecimal("DaThu"),
                rs.getBigDecimal("ConNo"),
                rs.getLong("SoHoaDon"),
                rs.getLong("SoQuaHan")
        ), maSinhVien);
        return rows.isEmpty() ? new ThongKeThuPhi(BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, 0, 0) : rows.get(0);
    }
}