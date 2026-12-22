package com.example.QuanLyKTX.payment.controller;

import com.example.QuanLyKTX.auth.SinhVienRepository;
import com.example.QuanLyKTX.config.CustomUserDetails;
import com.example.QuanLyKTX.payment.entity.BienLai;
import com.example.QuanLyKTX.payment.entity.PhuongThuc;
import com.example.QuanLyKTX.payment.service.HoaDonService;
import com.example.QuanLyKTX.payment.service.NghiepVuException;
import com.example.QuanLyKTX.payment.service.ThanhToanService;
import com.example.QuanLyKTX.payment.service.ThongKeThuPhiService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.math.BigDecimal;

@Controller
@RequestMapping("/payment/sinhvien")
@RequiredArgsConstructor
public class SinhVienThuPhiController {

    private final HoaDonService hoaDonService;
    private final ThanhToanService thanhToanService;
    private final ThongKeThuPhiService thongKeService;
    private final SinhVienRepository sinhVienRepository;

    @GetMapping("/hoadon")
    public String danhSach(@AuthenticationPrincipal CustomUserDetails user, Model model) {
        Integer maSv = user.getMaTaiKhoan();
        model.addAttribute("hoaDons", hoaDonService.layHoaDonCuaSinhVien(maSv));
        model.addAttribute("thongKe", thongKeService.thongKeTheoSinhVien(maSv));
        model.addAttribute("homNay", java.time.LocalDate.now());
        model.addAttribute("sapDenHan", java.time.LocalDate.now().plusDays(7));
        return "payment/sv-hoadon";
    }

    @GetMapping("/hoadon/{id}")
    public String chiTiet(@PathVariable Integer id, @AuthenticationPrincipal CustomUserDetails user,
                          Model model, RedirectAttributes ra) {
        try {
            Integer maSv = user.getMaTaiKhoan();
            model.addAttribute("hoaDon", hoaDonService.layHoaDonCuaChuSoHuu(id, maSv));
            model.addAttribute("conNo", hoaDonService.soConNo(id));
            model.addAttribute("thanhToans", thanhToanService.lichSuTheoHoaDon(id));
            model.addAttribute("phuongThucs", PhuongThuc.values());
            return "payment/sv-hoadon-chitiet";
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/payment/sinhvien/hoadon";
        }
    }

    @PostMapping("/hoadon/{id}/thanhtoan")
    public String thanhToan(@PathVariable Integer id, @AuthenticationPrincipal CustomUserDetails user,
                            @RequestParam BigDecimal soTien, @RequestParam PhuongThuc phuongThuc,
                            RedirectAttributes ra) {
        try {
            thanhToanService.guiThanhToan(user.getMaTaiKhoan(), id, soTien, phuongThuc);
            ra.addFlashAttribute("success", "Đã gửi thanh toán, chờ nhân viên thu phí xác nhận");
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/payment/sinhvien/hoadon/" + id;
    }

    @GetMapping("/bienlai")
    public String danhSachBienLai(@AuthenticationPrincipal CustomUserDetails user, Model model) {
        model.addAttribute("bienLais", thanhToanService.layBienLaiCuaSinhVien(user.getMaTaiKhoan()));
        return "payment/sv-bienlai";
    }

    @GetMapping("/bienlai/{maThanhToan}")
    public String bienLai(@PathVariable Integer maThanhToan, @AuthenticationPrincipal CustomUserDetails user,
                          Model model, RedirectAttributes ra) {
        try {
            Integer maSv = user.getMaTaiKhoan();
            BienLai bienLai = thanhToanService.layBienLaiTheoThanhToan(maThanhToan);
            if (!bienLai.getHoaDon().getMaSinhVien().equals(maSv)) {
                throw new NghiepVuException("Bạn không có quyền xem biên lai này");
            }
            model.addAttribute("bienLai", bienLai);
            model.addAttribute("tenSv", java.util.Map.of(maSv, sinhVienRepository.findById(maSv).map(sv -> sv.getHoTen() + " (" + sv.getMaSoSinhVien() + ")").orElse("")));
            model.addAttribute("quayLai", "/payment/sinhvien/bienlai");
            return "payment/bienlai";
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/payment/sinhvien/hoadon";
        }
    }
}