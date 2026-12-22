package com.example.QuanLyKTX.registration;

import com.example.QuanLyKTX.common.HistoryService;
import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import com.example.QuanLyKTX.entity.DonDangKy;
import com.example.QuanLyKTX.entity.SinhVien;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/registration")
public class RegistrationController {

    private static final String VIEW_SINH_VIEN = "registration/register-form";
    private static final String VIEW_DANH_SACH = "registration/registration-list";
    private static final String VIEW_CHI_TIET = "registration/registration-detail";

    private final RegistrationService service;
    private final HistoryService historyService;

    public RegistrationController(RegistrationService service, HistoryService historyService) {
        this.service = service;
        this.historyService = historyService;
    }

    @GetMapping
    public String index(@AuthenticationPrincipal CustomUserDetails user,
                        @RequestParam(required = false) String status,
                        @RequestParam(required = false) String q,
                        Model model, RedirectAttributes ra) {
        if (Roles.SINH_VIEN.equals(user.getVaiTro())) {
            SinhVien sv = sinhVienHienTai(user);
            if (sv == null) return thieuHoSo(ra);
            model.addAttribute("form", service.bieuMauMacDinh(sv));
            return trangSinhVien(model, sv, null);
        }
        model.addAttribute("donList", service.timKiem(user.getMaTaiKhoan(), status, q));
        model.addAttribute("thongKe", service.thongKe());
        model.addAttribute("trangThaiOptions", DonDangKy.NHAN_TRANG_THAI);
        model.addAttribute("status", status == null ? "" : status);
        model.addAttribute("q", q == null ? "" : q);
        return VIEW_DANH_SACH;
    }

    @PostMapping("/submit")
    public String submit(@AuthenticationPrincipal CustomUserDetails user,
                         @Valid @ModelAttribute("form") RegistrationForm form, BindingResult result,
                         Model model, RedirectAttributes ra) {
        SinhVien sv = sinhVienHienTai(user);
        if (sv == null) return thieuHoSo(ra);
        if (result.hasErrors()) return trangSinhVien(model, sv, null);
        try {
            service.guiDon(sv.getMaSinhVien(), form);
        } catch (RegistrationException e) {
            model.addAttribute("error", e.getMessage());
            return trangSinhVien(model, sv, null);
        }
        ra.addFlashAttribute("success", "Đã gửi hồ sơ đăng ký. Vui lòng chờ nhân viên quản lý kiểm tra.");
        return "redirect:/registration";
    }

    @GetMapping("/{id:\\d+}/edit")
    public String editForm(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                           Model model, RedirectAttributes ra) {
        SinhVien sv = sinhVienHienTai(user);
        if (sv == null) return thieuHoSo(ra);
        DonDangKy don;
        try {
            don = service.layDonCuaSinhVien(id, sv.getMaSinhVien());
        } catch (RegistrationException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/registration";
        }
        if (!don.isChoPhepSua()) {
            ra.addFlashAttribute("error", "Hồ sơ đang ở trạng thái \"" + don.getTrangThaiLabel() + "\" nên không thể chỉnh sửa");
            return "redirect:/registration/" + id;
        }
        model.addAttribute("form", service.bieuMauTuDon(don));
        return trangSinhVien(model, sv, id);
    }

    @PostMapping("/{id:\\d+}/update")
    public String update(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                         @Valid @ModelAttribute("form") RegistrationForm form, BindingResult result,
                         Model model, RedirectAttributes ra) {
        SinhVien sv = sinhVienHienTai(user);
        if (sv == null) return thieuHoSo(ra);
        if (result.hasErrors()) return trangSinhVien(model, sv, id);
        try {
            service.capNhatDon(id, sv.getMaSinhVien(), form);
            ra.addFlashAttribute("success", "Đã cập nhật hồ sơ đăng ký.");
        } catch (RegistrationException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/registration/" + id;
    }

    @PostMapping("/{id:\\d+}/cancel")
    public String cancel(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                         RedirectAttributes ra) {
        SinhVien sv = sinhVienHienTai(user);
        if (sv == null) return thieuHoSo(ra);
        return chay(ra, id, () -> service.huyDon(id, sv.getMaSinhVien()), "Đã hủy hồ sơ đăng ký.");
    }

    @GetMapping("/{id:\\d+}")
    public String detail(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                         Model model, RedirectAttributes ra) {
        String role = user.getVaiTro();
        boolean laSinhVien = Roles.SINH_VIEN.equals(role);
        DonDangKy don;
        try {
            if (laSinhVien) {
                SinhVien sv = sinhVienHienTai(user);
                if (sv == null) return thieuHoSo(ra);
                don = service.layDonCuaSinhVien(id, sv.getMaSinhVien());
            } else {
                don = service.layDon(id);
                service.findStudent(don.getSinhVien().getMaSinhVien()).ifPresent(don::setSinhVien);
            }
        } catch (RegistrationException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/registration";
        }
        boolean laNvQuanLy = Roles.NV_QUAN_LY.equals(role);
        boolean laBanQuanLy = Roles.BAN_QUAN_LY.equals(role);
        String tt = don.getTrangThai();

        model.addAttribute("don", don);
        model.addAttribute("lichSu", historyService.choDon(don, service.lichSu(id)));
        model.addAttribute("laSinhVien", laSinhVien);
        model.addAttribute("canEdit", laSinhVien && don.isChoPhepSua());
        model.addAttribute("canCancel", laSinhVien && don.isChoPhepHuy());
        model.addAttribute("canReceive", laNvQuanLy && DonDangKy.CHO_KIEM_TRA.equals(tt));
        model.addAttribute("canReview", laNvQuanLy && DonDangKy.DA_TIEP_NHAN.equals(tt));
        model.addAttribute("canDecide", laBanQuanLy && DonDangKy.CHO_DUYET.equals(tt));
        model.addAttribute("canPlace", (laNvQuanLy || laBanQuanLy) && DonDangKy.DA_DUYET.equals(tt));
        return VIEW_CHI_TIET;
    }

    @PostMapping("/{id:\\d+}/receive")
    public String receive(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                          @RequestParam(required = false) String ghiChu, RedirectAttributes ra) {
        return chay(ra, id, () -> service.tiepNhan(user.getMaTaiKhoan(), id, ghiChu),
                "Đã tiếp nhận hồ sơ. Vui lòng kiểm tra và chuyển trình duyệt hoặc yêu cầu bổ sung.");
    }

    @PostMapping("/{id:\\d+}/request-more")
    public String requestMore(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                              @RequestParam(required = false) String ghiChu, RedirectAttributes ra) {
        return chay(ra, id, () -> service.yeuCauBoSung(user.getMaTaiKhoan(), id, ghiChu),
                "Đã yêu cầu sinh viên bổ sung hồ sơ.");
    }

    @PostMapping("/{id:\\d+}/forward")
    public String forward(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                          @RequestParam(required = false) String ghiChu, RedirectAttributes ra) {
        return chay(ra, id, () -> service.chuyenTrinhDuyet(user.getMaTaiKhoan(), id, ghiChu),
                "Đã chuyển hồ sơ trình Ban quản lý duyệt.");
    }

    @PostMapping("/{id:\\d+}/approve")
    public String approve(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                          @RequestParam(required = false) String ghiChu, RedirectAttributes ra) {
        return chay(ra, id, () -> service.pheDuyet(user.getMaTaiKhoan(), id, ghiChu),
                "Đã phê duyệt hồ sơ. Hồ sơ này có thể được bố trí phòng.");
    }

    @PostMapping("/{id:\\d+}/reject")
    public String reject(@AuthenticationPrincipal CustomUserDetails user, @PathVariable Integer id,
                         @RequestParam(required = false) String ghiChu, RedirectAttributes ra) {
        return chay(ra, id, () -> service.tuChoi(user.getMaTaiKhoan(), id, ghiChu), "Đã từ chối hồ sơ.");
    }

    private SinhVien sinhVienHienTai(CustomUserDetails user) {
        return service.findStudent(user.getMaTaiKhoan()).orElse(null);
    }

    private String thieuHoSo(RedirectAttributes ra) {
        ra.addFlashAttribute("error", "Tài khoản của bạn chưa có hồ sơ sinh viên. Vui lòng liên hệ Ban quản lý KTX.");
        return "redirect:/home";
    }

    private String trangSinhVien(Model model, SinhVien sv, Integer editId) {
        model.addAttribute("sinhVien", sv);
        model.addAttribute("editId", editId);
        model.addAttribute("donList", service.donCuaToi(sv.getMaSinhVien()));
        model.addAttribute("lyDoKhongDangKy", editId == null ? service.lyDoKhongDuocDangKy(sv.getMaSinhVien()) : null);
        model.addAttribute("loaiPhongList", service.danhSachLoaiPhong());
        model.addAttribute("toaNhaList", service.danhSachToaNha());
        return VIEW_SINH_VIEN;
    }

    private String chay(RedirectAttributes ra, Integer id, Runnable thaoTac, String thongBaoThanhCong) {
        try {
            thaoTac.run();
            ra.addFlashAttribute("success", thongBaoThanhCong);
        } catch (RegistrationException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/registration/" + id;
    }
}