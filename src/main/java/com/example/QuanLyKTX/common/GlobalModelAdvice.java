package com.example.QuanLyKTX.common;

import com.example.QuanLyKTX.config.CustomUserDetails;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;

import java.util.List;


@ControllerAdvice
public class GlobalModelAdvice {

    private final StudentAccessService studentAccessService;
    private final PendingCountService pendingCountService;

    public GlobalModelAdvice(StudentAccessService studentAccessService, PendingCountService pendingCountService) {
        this.studentAccessService = studentAccessService;
        this.pendingCountService = pendingCountService;
    }

    @ModelAttribute("currentUser")
    public CurrentUserView currentUser() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth != null && auth.getPrincipal() instanceof CustomUserDetails u) {
            return new CurrentUserView(u.getHoTen(), u.getUsername(), u.getVaiTro());
        }
        return null;   // chưa đăng nhập
    }

    @ModelAttribute("menus")
    public List<MenuItem> menus(HttpServletRequest request) {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !(auth.getPrincipal() instanceof CustomUserDetails u)) {
            return List.of();
        }
        String path = request.getRequestURI().substring(request.getContextPath().length());

        StudentAccess access = null;
        if (Roles.SINH_VIEN.equals(u.getVaiTro())) {
            Object cached = request.getAttribute(StudentAccess.REQUEST_ATTRIBUTE);
            access = cached instanceof StudentAccess sa ? sa : studentAccessService.of(u.getMaTaiKhoan());
        }
        return MenuBuilder.forRole(u.getVaiTro(), path, access, pendingCountService.of(u.getVaiTro(), u.getMaTaiKhoan()));
    }
}
