package com.example.QuanLyKTX.config;

import com.example.QuanLyKTX.common.Roles;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.LockedException;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.AuthenticationFailureHandler;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new AppPasswordEncoder();
    }

    /** Sai mật khẩu -> /login?error ; tài khoản bị khóa -> /login?locked */
    @Bean
    public AuthenticationFailureHandler loginFailureHandler() {
        return (request, response, exception) -> {
            String target = (exception instanceof LockedException) ? "/login?locked" : "/login?error";
            response.sendRedirect(request.getContextPath() + target);
        };
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
            .authorizeHttpRequests(auth -> auth
                // Tài nguyên tĩnh + trang công khai
                .requestMatchers("/css/**", "/js/**", "/images/**", "/error", "/403").permitAll()
                .requestMatchers("/login", "/register", "/forgot-password", "/reset-password").permitAll()

                // Phân quyền theo vai trò. QUY TẮC CỤ THỂ ĐẶT TRƯỚC (vd violation trước maintenance).
                // Phải khớp với bảng menu trong common/MenuBuilder.java
                .requestMatchers("/staff/**").hasRole(Roles.BAN_QUAN_LY)
                // Sinh viên: cả hai xem; khóa/mở khóa tài khoản (POST) chỉ Ban quản lý
                .requestMatchers(HttpMethod.POST, "/student/**").hasRole(Roles.BAN_QUAN_LY)
                .requestMatchers("/student/**").hasAnyRole(Roles.BAN_QUAN_LY, Roles.NV_QUAN_LY)
                // Phòng: sinh viên chỉ vào /room ("Phòng của tôi"); mọi thao tác quản lý/ghi chỉ NV quản lý + Ban quản lý
                .requestMatchers(HttpMethod.POST, "/room/**").hasAnyRole(Roles.NV_QUAN_LY, Roles.BAN_QUAN_LY)
                .requestMatchers("/room/list/**").hasAnyRole(Roles.NV_QUAN_LY, Roles.BAN_QUAN_LY)
                .requestMatchers("/room", "/room/**").hasAnyRole(Roles.SINH_VIEN, Roles.NV_QUAN_LY, Roles.BAN_QUAN_LY)
                // Đăng ký KTX: quy tắc cụ thể đặt trước. Sinh viên gửi/sửa/hủy; NV quản lý kiểm tra; Ban quản lý duyệt.
                .requestMatchers(HttpMethod.POST, "/registration/submit", "/registration/*/update", "/registration/*/cancel")
                        .hasRole(Roles.SINH_VIEN)
                .requestMatchers(HttpMethod.GET, "/registration/*/edit").hasRole(Roles.SINH_VIEN)
                .requestMatchers(HttpMethod.POST, "/registration/*/receive", "/registration/*/request-more", "/registration/*/forward")
                        .hasRole(Roles.NV_QUAN_LY)
                .requestMatchers(HttpMethod.POST, "/registration/*/approve", "/registration/*/reject")
                        .hasRole(Roles.BAN_QUAN_LY)
                .requestMatchers("/registration/**").hasAnyRole(Roles.SINH_VIEN, Roles.NV_QUAN_LY, Roles.BAN_QUAN_LY)
                    // Hợp đồng: Nhân viên quản lý LẬP; Sinh viên XÁC NHẬN / gửi yêu cầu (gia hạn, hủy, chuyển phòng);
                    // Ban quản lý chỉ DUYỆT. QUY TẮC CỤ THỂ ĐẶT TRƯỚC.
                    .requestMatchers(HttpMethod.POST, "/contract/request/submit").hasRole(Roles.SINH_VIEN)
                    .requestMatchers(HttpMethod.POST, "/contract/request/*/approve", "/contract/request/*/reject").hasRole(Roles.BAN_QUAN_LY)
                    .requestMatchers("/contract/request/**").hasRole(Roles.SINH_VIEN)
                    .requestMatchers(HttpMethod.POST, "/contract/*/confirm", "/contract/*/suggest").hasRole(Roles.SINH_VIEN)
                    .requestMatchers(HttpMethod.POST, "/contract/*/approve", "/contract/*/reject").hasRole(Roles.BAN_QUAN_LY)
                    .requestMatchers(HttpMethod.GET, "/contract", "/contract/detail/*")
                    .hasAnyRole(Roles.SINH_VIEN, Roles.NV_QUAN_LY, Roles.BAN_QUAN_LY)
                    .requestMatchers("/contract/**").hasRole(Roles.NV_QUAN_LY)   // soạn / sửa / xóa / lập chính thức (/contract/*/issue): chỉ Nhân viên quản lý
                    .requestMatchers("/payment/sinhvien/**").hasRole(Roles.SINH_VIEN)
                    .requestMatchers("/payment/nhanvien/**").hasAnyRole(Roles.NV_THU_PHI, Roles.BAN_QUAN_LY)
                    .requestMatchers("/report/**").hasAnyRole(Roles.BAN_QUAN_LY)
                // /home, /account: mọi tài khoản đã đăng nhập
                .anyRequest().authenticated())
            .formLogin(form -> form
                .loginPage("/login")
                .loginProcessingUrl("/login")
                .usernameParameter("username")
                .passwordParameter("password")
                .defaultSuccessUrl("/home", true)
                .failureHandler(loginFailureHandler())
                .permitAll())
            .logout(logout -> logout
                .logoutUrl("/logout")                 // gửi bằng POST (có CSRF token)
                .logoutSuccessUrl("/login?logout")
                .invalidateHttpSession(true)
                .deleteCookies("JSESSIONID")
                .permitAll())
            .exceptionHandling(ex -> ex.accessDeniedPage("/403"));

        return http.build();
    }
}
