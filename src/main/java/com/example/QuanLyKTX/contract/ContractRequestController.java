package com.example.QuanLyKTX.contract;

import com.example.QuanLyKTX.config.CustomUserDetails;
import com.example.QuanLyKTX.entity.HopDong;
import com.example.QuanLyKTX.entity.SinhVien;
import com.example.QuanLyKTX.room.RoomService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
public class ContractRequestController {

    private final ContractService service;
    private final RoomService roomService;

    public ContractRequestController(ContractService service, RoomService roomService) {
        this.service = service;
        this.roomService = roomService;
    }

    @GetMapping("/contract/request")
    public String index(@AuthenticationPrincipal CustomUserDetails user, Model model, RedirectAttributes ra) {
        SinhVien sv = service.sinhVienCuaTaiKhoan(user.getMaTaiKhoan()).orElse(null);
        if (sv == null) {
            ra.addFlashAttribute("error", "Tài khoản của bạn chưa có hồ sơ sinh viên. Vui lòng liên hệ Ban quản lý KTX.");
            return "redirect:/home";
        }
        HopDong hd = service.hopDongHieuLuc(sv.getMaSinhVien()).orElse(null);
        if (hd == null) {
            ra.addFlashAttribute("error", "Bạn chỉ gửi được yêu cầu gia hạn, hủy hoặc chuyển phòng khi có hợp đồng đang hiệu lực.");
            return "redirect:/contract";
        }
        var yeuCauList = service.yeuCauCuaSinhVien(sv.getMaSinhVien());
        model.addAttribute("hopDong", hd);
        model.addAttribute("yeuCauList", yeuCauList);
        model.addAttribute("dangChoDuyet", yeuCauList.stream().anyMatch(y -> y.isChoDuyet()));
        model.addAttribute("phongList", roomService.danhSachPhongNhanDuocThem().stream()
                .filter(p -> !p.getMaPhong().equals(hd.getMaPhong())).toList());
        return "contract/contract-request";
    }

    @PostMapping("/contract/request/submit")
    public String submit(@AuthenticationPrincipal CustomUserDetails user,
                         @RequestParam(name = "loai", required = false) String loai,
                         @RequestParam(name = "lyDo", required = false) String lyDo,
                         @RequestParam(name = "soThangGiaHan", required = false) Integer soThang,
                         @RequestParam(name = "maPhongMoi", required = false) String maPhongMoi,
                         RedirectAttributes ra) {
        SinhVien sv = service.sinhVienCuaTaiKhoan(user.getMaTaiKhoan()).orElse(null);
        if (sv == null) {
            ra.addFlashAttribute("error", "Tài khoản của bạn chưa có hồ sơ sinh viên. Vui lòng liên hệ Ban quản lý KTX.");
            return "redirect:/home";
        }
        try {
            service.guiYeuCau(sv.getMaSinhVien(), loai, lyDo, soThang, maPhongMoi);
            ra.addFlashAttribute("success", "Đã gửi yêu cầu. Vui lòng chờ Ban quản lý duyệt.");
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/contract/request";
    }

    @PostMapping("/contract/request/{id:\\d+}/approve")
    public String approve(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id,
                          RedirectAttributes ra) {
        try {
            service.duyetYeuCau(user.getMaTaiKhoan(), id);
            ra.addFlashAttribute("success", "Đã duyệt yêu cầu và cập nhật hợp đồng.");
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/contract";
    }

    @PostMapping("/contract/request/{id:\\d+}/reject")
    public String reject(@AuthenticationPrincipal CustomUserDetails user, @PathVariable("id") Integer id,
                         @RequestParam(name = "lyDo", required = false) String lyDo, RedirectAttributes ra) {
        try {
            service.tuChoiYeuCau(user.getMaTaiKhoan(), id, lyDo);
            ra.addFlashAttribute("success", "Đã từ chối yêu cầu.");
        } catch (ContractException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/contract";
    }
}