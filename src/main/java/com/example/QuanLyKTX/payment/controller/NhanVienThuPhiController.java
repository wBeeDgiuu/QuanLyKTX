package com.example.QuanLyKTX.payment.controller;

import com.example.QuanLyKTX.auth.SinhVienRepository;
import com.example.QuanLyKTX.config.CustomUserDetails;
import com.example.QuanLyKTX.entity.SinhVien;
import com.example.QuanLyKTX.payment.dto.HoaDonForm;
import com.example.QuanLyKTX.payment.entity.BienLai;
import com.example.QuanLyKTX.payment.entity.HoaDon;
import com.example.QuanLyKTX.payment.entity.TrangThaiHoaDon;
import com.example.QuanLyKTX.payment.service.HoaDonService;
import com.example.QuanLyKTX.payment.service.NghiepVuException;
import com.example.QuanLyKTX.payment.service.ThanhToanService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/payment/nhanvien")
@RequiredArgsConstructor
public class NhanVienThuPhiController {

    private final HoaDonService hoaDonService;
    private final ThanhToanService thanhToanService;
    private final SinhVienRepository sinhVienRepository;

    private java.util.Map<Integer, String> tenSinhVien(java.util.Collection<Integer> ids) {
        java.util.Map<Integer, String> m = new java.util.HashMap<>();
        for (SinhVien sv : sinhVienRepository.findAllById(ids)) {
            m.put(sv.getMaSinhVien(), sv.getHoTen() + " (" + sv.getMaSoSinhVien() + ")");
        }
        return m;
    }

    @GetMapping("/hoadon")
    public String danhSach(@RequestParam(required = false) String kyThu,
                           @RequestParam(required = false) Integer maSinhVien,
                           @RequestParam(required = false) TrangThaiHoaDon trangThai,
                           Model model) {
        model.addAttribute("tieuDe", "Danh sách hóa đơn");
        model.addAttribute("locHienThi", true);
        model.addAttribute("kyThu", kyThu);
        model.addAttribute("maSinhVien", maSinhVien);
        model.addAttribute("trangThai", trangThai);
        model.addAttribute("trangThais", TrangThaiHoaDon.values());
        var ds = hoaDonService.timKiem(kyThu, maSinhVien, trangThai);
        model.addAttribute("hoaDons", ds);
        model.addAttribute("tenSv", tenSinhVien(ds.stream().map(HoaDon::getMaSinhVien).toList()));
        return "payment/nv-hoadon-list";
    }

    @GetMapping("/congno")
    public String congNo(Model model) {
        hoaDonService.capNhatQuaHan();
        model.addAttribute("tieuDe", "Công nợ (hóa đơn chưa thanh toán đủ)");
        model.addAttribute("locHienThi", false);
        var ds = hoaDonService.layDanhSachCongNo();
        model.addAttribute("hoaDons", ds);
        model.addAttribute("tenSv", tenSinhVien(ds.stream().map(HoaDon::getMaSinhVien).toList()));
        return "payment/nv-hoadon-list";
    }

    @GetMapping("/hoadon/moi")
    public String formMoi(Model model) {
        model.addAttribute("form", new HoaDonForm());
        return "payment/nv-hoadon-form";
    }

    @PostMapping("/hoadon")
    public String tao(@AuthenticationPrincipal CustomUserDetails user,
                      @ModelAttribute("form") HoaDonForm form, Model model, RedirectAttributes ra) {
        try {
            HoaDon hoaDon = hoaDonService.taoHoaDon(user.getMaTaiKhoan(), form.toRequest());
            ra.addFlashAttribute("success", "Đã lập hóa đơn số " + hoaDon.getMaHoaDon());
            return "redirect:/payment/nhanvien/hoadon/" + hoaDon.getMaHoaDon();
        } catch (NghiepVuException | IllegalArgumentException e) {
            model.addAttribute("error", e.getMessage());
            return "payment/nv-hoadon-form";
        }
    }

    @GetMapping("/hoadon/{id}")
    public String chiTiet(@PathVariable Integer id, Model model, RedirectAttributes ra) {
        try {
            HoaDon hd = hoaDonService.layTheoId(id);
            model.addAttribute("hoaDon", hd);
            model.addAttribute("tenSv", tenSinhVien(java.util.List.of(hd.getMaSinhVien())));
            model.addAttribute("conNo", hoaDonService.soConNo(id));
            model.addAttribute("thanhToans", thanhToanService.lichSuTheoHoaDon(id));
            return "payment/nv-hoadon-chitiet";
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/payment/nhanvien/hoadon";
        }
    }

    @PostMapping("/hoadon/{id}/huy")
    public String huy(@AuthenticationPrincipal CustomUserDetails user,
                      @PathVariable Integer id, @RequestParam(required = false) String lyDo,
                      RedirectAttributes ra) {
        try {
            hoaDonService.huyHoaDon(user.getMaTaiKhoan(), id, lyDo);
            ra.addFlashAttribute("success", "Đã hủy hóa đơn");
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/payment/nhanvien/hoadon/" + id;
    }

    @GetMapping("/choxacnhan")
    public String choXacNhan(Model model) {
        var ds = thanhToanService.layDanhSachChoXacNhan();
        model.addAttribute("thanhToans", ds);
        model.addAttribute("tenSv", tenSinhVien(ds.stream().map(t -> t.getHoaDon().getMaSinhVien()).toList()));
        return "payment/nv-choxacnhan";
    }

    @PostMapping("/thanhtoan/{id}/xacnhan")
    public String xacNhan(@PathVariable Integer id, @AuthenticationPrincipal CustomUserDetails user,
                          RedirectAttributes ra) {
        try {
            BienLai bienLai = thanhToanService.xacNhan(id, user.getMaTaiKhoan());
            ra.addFlashAttribute("success", "Đã xác nhận, biên lai số " + bienLai.getMaBienLai());
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/payment/nhanvien/choxacnhan";
    }

    @PostMapping("/thanhtoan/{id}/tuchoi")
    public String tuChoi(@PathVariable Integer id, @AuthenticationPrincipal CustomUserDetails user,
                         RedirectAttributes ra) {
        try {
            thanhToanService.tuChoi(id, user.getMaTaiKhoan());
            ra.addFlashAttribute("success", "Đã từ chối giao dịch");
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/payment/nhanvien/choxacnhan";
    }

    @GetMapping("/bienlai/{maThanhToan}")
    public String bienLai(@PathVariable Integer maThanhToan, Model model, RedirectAttributes ra) {
        try {
            BienLai bl = thanhToanService.layBienLaiTheoThanhToan(maThanhToan);
            model.addAttribute("bienLai", bl);
            model.addAttribute("tenSv", tenSinhVien(java.util.List.of(bl.getHoaDon().getMaSinhVien())));
            model.addAttribute("quayLai", "/payment/nhanvien/hoadon");
            return "payment/bienlai";
        } catch (NghiepVuException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/payment/nhanvien/hoadon";
        }
    }
}