package com.example.QuanLyKTX.config;

import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.common.StudentAccess;
import com.example.QuanLyKTX.common.StudentAccessService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;
import org.springframework.web.servlet.support.RequestContextUtils;

@Component
public class StudentAccessInterceptor implements HandlerInterceptor {

    private final StudentAccessService accessService;

    public StudentAccessInterceptor(StudentAccessService accessService) {
        this.accessService = accessService;
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) throws Exception {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !(auth.getPrincipal() instanceof CustomUserDetails u) || !Roles.SINH_VIEN.equals(u.getVaiTro())) {
            return true;   // chưa đăng nhập hoặc không phải sinh viên: không áp dụng
        }
        StudentAccess access = accessService.of(u.getMaTaiKhoan());
        request.setAttribute(StudentAccess.REQUEST_ATTRIBUTE, access);

        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (access.daDangKy() || StudentAccess.laTrangChoPhepKhiChuaDangKy(path)) {
            return true;
        }
        if (!path.equals("/home") && !path.equals("/")) {   // vừa đăng nhập vào /home thì chuyển thẳng, không cần báo lỗi
            RequestContextUtils.getOutputFlashMap(request)
                    .put("error", "Bạn cần đăng ký ký túc xá trước khi sử dụng chức năng này.");
            RequestContextUtils.saveOutputFlashMap(request.getContextPath() + "/registration", request, response);
        }
        response.sendRedirect(request.getContextPath() + "/registration");
        return false;
    }
}