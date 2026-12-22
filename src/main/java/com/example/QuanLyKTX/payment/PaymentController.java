package com.example.QuanLyKTX.payment;

import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

@Controller
public class PaymentController {

    @GetMapping("/payment")
    public String index(@AuthenticationPrincipal CustomUserDetails user) {
        return Roles.SINH_VIEN.equals(user.getVaiTro())
                ? "redirect:/payment/sinhvien/hoadon"
                : "redirect:/payment/nhanvien/hoadon";
    }
}