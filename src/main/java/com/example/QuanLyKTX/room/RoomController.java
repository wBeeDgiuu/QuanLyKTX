package com.example.QuanLyKTX.room;

import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/room")
public class RoomController {
    private final RoomService roomService;
    public RoomController(RoomService roomService) { this.roomService = roomService; }

    @GetMapping
    public String index(@AuthenticationPrincipal CustomUserDetails user, Model model) {
        if (Roles.SINH_VIEN.equals(user.getVaiTro())) {
            model.addAttribute("phongCuaToi", roomService.phongCuaToi(user.getMaTaiKhoan()).orElse(null));
            return "room/my-room";
        }
        return "redirect:/room/list";
    }

    @GetMapping("/list")
    public String showRoomList(Model model) {
        model.addAttribute("danhSachPhong", roomService.layDanhSachPhong());
        model.addAttribute("danhSachDangLuuTru", roomService.layDanhSachDangLuuTru());
        model.addAttribute("danhSachDaDuyet", roomService.layDanhSachDonDaDuyet());
        return "room/room-list";
    }

    @PostMapping("/assign")
    public String assignRoom(@AuthenticationPrincipal CustomUserDetails user,
                             @RequestParam("maPhong") String maPhong,
                             @RequestParam("maSinhVien") Integer maSinhVien,
                             RedirectAttributes ra) {
        String loi = roomService.boTriTuDonDuyet(user.getMaTaiKhoan(), maPhong, maSinhVien);
        ra.addFlashAttribute(loi == null ? "success" : "error", loi == null ? "Bố trí phòng thành công!" : loi);
        return "redirect:/room/list";
    }

    @PostMapping("/transfer")
    public String transferRoom(@AuthenticationPrincipal CustomUserDetails user,
                               @RequestParam("maSinhVien") Integer maSinhVien,
                               @RequestParam("maPhongMoi") String maPhongMoi,
                               RedirectAttributes ra) {
        String loi = roomService.chuyenPhong(user.getMaTaiKhoan(), maSinhVien, maPhongMoi);
        ra.addFlashAttribute(loi == null ? "success" : "error", loi == null ? "Chuyển phòng thành công!" : loi);
        return "redirect:/room/list";
    }

    @PostMapping("/checkout")
    public String checkoutRoom(@AuthenticationPrincipal CustomUserDetails user,
                               @RequestParam("maPhong") String maPhong,
                               @RequestParam("maSinhVien") Integer maSinhVien,
                               RedirectAttributes ra) {
        String loi = roomService.traPhong(user.getMaTaiKhoan(), maPhong, maSinhVien);
        ra.addFlashAttribute(loi == null ? "success" : "error", loi == null ? "Trả phòng thành công!" : loi);
        return "redirect:/room/list";
    }
}