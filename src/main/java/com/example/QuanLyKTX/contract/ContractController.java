package com.example.QuanLyKTX.contract;

import com.example.QuanLyKTX.common.HistoryService;
import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import com.example.QuanLyKTX.entity.HopDong;
import com.example.QuanLyKTX.entity.SinhVien;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.math.BigDecimal;
import java.time.LocalDate;

@Controller
public class ContractController {

    private final ContractService service;
    private final HistoryService historyService;

    public ContractController(ContractService service, HistoryService historyService) {
        this.service = service;
        this.historyService = historyService;
    }

    @GetMapping("/contract")
    public String index(@AuthenticationPrincipal CustomUserDetails user,
                        @RequestParam(name = "keyword", required = false) String keyword, Model model) {
        String role = user.getVaiTro();
        boolean laSinhVien = Roles.SINH_VIEN.equals(role);
        if (laSinhVien) {
            model.addAttribute("listHopDong", service.danhSachCuaSinhVien(user.getMaTaiKhoan()));
        } else {
            model.addAttribute("listHopDong", service.danhSach(keyword));
        }
        boolean laBanQuanLy = Roles.BAN_QUAN_LY.equals(role);
        if (laBanQuanLy) model.addAttribute("yeuCauChoDuyet", service.yeuCauChoDuyet());
        if (Roles.NV_QUAN_LY.equals(role)) model.addAttribute("ungVienList", service.danhSachUngVien());
        model.addAttribute("laSinhVien", laSinhVien);
        model.addAttribute("laNvQuanLy", Roles.NV_QUAN_LY.equals(role));
        model.addAttribute("laBanQuanLy", laBanQuanLy);
        model.addAttribute("keyword", keyword);
        return "contract/contract-list";
    }

    @GetMapping("/contract/new")
    public String showCreateForm(@RequestParam(name = "sv", required = false) Integer sv, Model model) {
        model.addAttribute("hopDong", new HopDong());
        model.addAttribute("ungVienList", service.danhSachUngVien());
        model.addAttribute("svChon", sv);
        return "contract/contract-form";
    }

    @GetMapping("/contract/detail/{id:\\d+}")
    public String viewDetail(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id,
                             Model model, RedirectAttributes ra) {
        String role = user.getVaiTro();
        boolean laSinhVien = Roles.SINH_VIEN.equals(role);
        HopDong hd;
        try {
            if (laSinhVien) {
                SinhVien sv = service.sinhVienCuaTaiKhoan(user.getMaTaiKhoan()).orElse(null);
                if (sv == null) {
                    ra.addFlashAttribute("error", "Tài khoản của bạn chưa có hồ sơ sinh viên.");
                    return "redirect:/home";
                }
                hd = service.layHopDongCuaSinhVien(id, sv.getMaSinhVien());
            } else {
                hd = service.layHopDong(id);
            }
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/contract";
        }
        model.addAttribute("hopDong", hd);
        model.addAttribute("dong", service.dong(hd));
        model.addAttribute("laSinhVien", laSinhVien);
        boolean laNv = Roles.NV_QUAN_LY.equals(role);
        model.addAttribute("canConfirm", laSinhVien && hd.isChoSinhVien());
        model.addAttribute("canIssue", laNv && hd.isSinhVienDongY());
        model.addAttribute("canApprove", Roles.BAN_QUAN_LY.equals(role) && hd.isChoDuyet());
        model.addAttribute("canEdit", laNv && hd.isChoPhepSua());
        model.addAttribute("canDelete", laNv && hd.isChoPhepXoa());
        model.addAttribute("lichSu", historyService.choHopDong(hd));
        return "contract/contract-detail";
    }

    @GetMapping("/contract/edit/{id:\\d+}")
    public String showEditForm(@PathVariable("id") Integer id, Model model, RedirectAttributes ra) {
        HopDong hd;
        try {
            hd = service.layHopDong(id);
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return "redirect:/contract";
        }
        if (!hd.isChoPhepSua()) {
            ra.addFlashAttribute("error", "Hợp đồng đang ở trạng thái \"" + hd.getTrangThai() + "\" nên không thể chỉnh sửa");
            return "redirect:/contract/detail/" + id;
        }
        model.addAttribute("hopDong", hd);
        model.addAttribute("dong", service.dong(hd));
        return "contract/contract-form";
    }

    @PostMapping("/contract/delete/{id:\\d+}")
    public String deleteContract(@AuthenticationPrincipal CustomUserDetails user,
                                 @PathVariable("id") Integer id, RedirectAttributes ra) {
        try {
            service.xoa(user.getMaTaiKhoan(), id);
            ra.addFlashAttribute("success", "Đã xóa hợp đồng");
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/contract";
    }

    @GetMapping("/contract/save")
    public String redirectSaveGet() {
        return "redirect:/contract";
    }

    @PostMapping("/contract/save")
    public String saveContract(@AuthenticationPrincipal CustomUserDetails user,
                               @RequestParam(name = "maHopDong", required = false) Integer maHopDong,
                               @RequestParam(name = "maSinhVien", required = false) Integer maSinhVien,
                               @RequestParam(name = "ngayBatDau", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate ngayBatDau,
                               @RequestParam(name = "ngayKetThuc", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate ngayKetThuc,
                               @RequestParam(name = "giaThue", required = false) BigDecimal giaThue,
                               RedirectAttributes ra) {
        try {
            if (maHopDong != null) {
                service.capNhat(user.getMaTaiKhoan(), maHopDong, ngayBatDau, ngayKetThuc, giaThue);
                ra.addFlashAttribute("success", "Đã sửa hợp đồng và gửi lại cho sinh viên xem xét");
            } else {
                if (maSinhVien == null) throw new ContractException("Vui lòng chọn sinh viên");
                service.lapHopDong(user.getMaTaiKhoan(), maSinhVien, ngayBatDau, ngayKetThuc, giaThue);
                ra.addFlashAttribute("success", "Đã soạn hợp đồng và gửi cho sinh viên xem xét.");
            }
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
            return maHopDong != null ? "redirect:/contract/edit/" + maHopDong : "redirect:/contract/new";
        }
        return "redirect:/contract";
    }

    @PostMapping("/contract/{id:\\d+}/confirm")
    public String confirm(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id,
                          RedirectAttributes ra) {
        SinhVien sv = service.sinhVienCuaTaiKhoan(user.getMaTaiKhoan()).orElse(null);
        if (sv == null) return thieuHoSo(ra);
        return chay(ra, id, () -> service.sinhVienDongY(id, sv.getMaSinhVien()),
                "Bạn đã đồng ý ký hợp đồng. Nhân viên quản lý sẽ lập hợp đồng chính thức và chuyển Ban quản lý duyệt.");
    }

    @PostMapping("/contract/{id:\\d+}/suggest")
    public String suggest(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id,
                          @RequestParam(name = "lyDo", required = false) String lyDo,
                          @RequestParam(name = "deXuatNgayBatDau", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate deXuatBatDau,
                          @RequestParam(name = "deXuatNgayKetThuc", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate deXuatKetThuc,
                          RedirectAttributes ra) {
        SinhVien sv = service.sinhVienCuaTaiKhoan(user.getMaTaiKhoan()).orElse(null);
        if (sv == null) return thieuHoSo(ra);
        return chay(ra, id, () -> service.sinhVienDeNghiSua(id, sv.getMaSinhVien(), lyDo, deXuatBatDau, deXuatKetThuc),
                "Đã gửi đề nghị sửa đổi. Nhân viên quản lý sẽ chỉnh sửa và gửi lại cho bạn xem xét.");
    }

    @PostMapping("/contract/{id:\\d+}/issue")
    public String issue(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id,
                        RedirectAttributes ra) {
        return chay(ra, id, () -> service.nhanVienLapChinhThuc(user.getMaTaiKhoan(), id),
                "Đã lập hợp đồng chính thức và chuyển Ban quản lý duyệt.");
    }

    @PostMapping("/contract/{id:\\d+}/approve")
    public String approve(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id, RedirectAttributes ra) {
        return chay(ra, id, () -> service.banQuanLyDuyet(user.getMaTaiKhoan(), id), "Đã duyệt hợp đồng. Hợp đồng có hiệu lực.");
    }

    @PostMapping("/contract/{id:\\d+}/reject")
    public String reject(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id,
                         @RequestParam(name = "lyDo", required = false) String lyDo, RedirectAttributes ra) {
        return chay(ra, id, () -> service.banQuanLyTuChoi(user.getMaTaiKhoan(), id, lyDo), "Đã từ chối hợp đồng.");
    }

    private String thieuHoSo(RedirectAttributes ra) {
        ra.addFlashAttribute("error", "Tài khoản của bạn chưa có hồ sơ sinh viên. Vui lòng liên hệ Ban quản lý KTX.");
        return "redirect:/home";
    }

    private String chay(RedirectAttributes ra, Integer id, Runnable thaoTac, String thongBaoThanhCong) {
        try {
            thaoTac.run();
            ra.addFlashAttribute("success", thongBaoThanhCong);
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/contract/detail/" + id;
    }
}