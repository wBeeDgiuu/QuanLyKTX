package com.example.QuanLyKTX.report;

import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;

import java.math.BigDecimal;
import java.time.YearMonth;
import java.util.List;

/** Báo cáo - thống kê. Nhân viên thu phí xem phần thu phí; Ban quản lý xem thêm toàn hệ thống. */
@Controller
public class ReportController {

    private final ReportService report;

    public ReportController(ReportService report) { this.report = report; }

    @GetMapping("/report")
    public String baoCao(@RequestParam(required = false) String kyThu,
                         @AuthenticationPrincipal CustomUserDetails user, Model model) {
        report.capNhatQuaHan();   // hóa đơn quá hạn phải được tính trước khi đếm

        List<String> cacKy = report.cacKyThu();
        // Mặc định xem kỳ mới nhất đang có hóa đơn (không phải tháng hiện tại, vì có thể chưa lập hóa đơn)
        String ky = (kyThu != null && !kyThu.isBlank()) ? kyThu
                : (!cacKy.isEmpty() ? cacKy.get(0) : YearMonth.now().toString());
        if (!cacKy.contains(ky)) {
            cacKy = new java.util.ArrayList<>(cacKy);
            cacKy.add(0, ky);
        }

        BigDecimal phaiThu = report.phaiThu(ky);
        BigDecimal daThu = report.daThu(ky);
        model.addAttribute("cacKy", cacKy);
        model.addAttribute("kyThu", ky);
        model.addAttribute("phaiThu", phaiThu);
        model.addAttribute("daThu", daThu);
        model.addAttribute("conNo", phaiThu.subtract(daThu).max(BigDecimal.ZERO));
        model.addAttribute("tyLeThu", phaiThu.signum() == 0 ? 0 : daThu.multiply(BigDecimal.valueOf(100))
                .divide(phaiThu, 0, java.math.RoundingMode.HALF_UP).intValue());
        model.addAttribute("soHoaDon", report.soHoaDon(ky));
        model.addAttribute("soGiaoDichCho", report.soGiaoDichCho());
        model.addAttribute("hoaDonTheoTrangThai", report.hoaDonTheoTrangThai(ky));
        model.addAttribute("thuTheoKhoan", report.thuTheoKhoan(ky));
        model.addAttribute("thuTheoPhuongThuc", report.thuTheoPhuongThuc(ky));
        model.addAttribute("xuHuong", report.xuHuongThuPhi(ky));
        model.addAttribute("congNo", report.congNo(ky));

        boolean banQuanLy = Roles.BAN_QUAN_LY.equals(user.getVaiTro());
        model.addAttribute("laBanQuanLy", banQuanLy);
        if (banQuanLy) {
            model.addAttribute("tongSinhVien", report.tongSinhVien());
            model.addAttribute("daDangKy", report.sinhVienDaDangKy());
            model.addAttribute("dangO", report.sinhVienDangO());
            model.addAttribute("hopDongHieuLuc", report.hopDongHieuLuc());
            model.addAttribute("toaNha", report.theoToaNha());
            model.addAttribute("donTheoTrangThai", report.donDangKyTheoTrangThai());
            model.addAttribute("hopDongTheoTrangThai", report.hopDongTheoTrangThai());
            model.addAttribute("baoTri", report.baoTriTheoTrangThai());
            model.addAttribute("chiPhiBaoTri", report.chiPhiBaoTri());
            model.addAttribute("viPham", report.viPhamTheoMucDo());
        }
        return "report/report-home";
    }
}
