package com.example.QuanLyKTX.student;

import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.config.CustomUserDetails;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/student")
public class StudentController {

    private final StudentService studentService;

    public StudentController(StudentService studentService) {
        this.studentService = studentService;
    }

    @GetMapping
    public String list(@AuthenticationPrincipal CustomUserDetails user,
                       @RequestParam(required = false) String q, Model model) {
        model.addAttribute("students", studentService.search(user.getMaTaiKhoan(), q));
        model.addAttribute("q", q == null ? "" : q);
        return "student/student-list";
    }

    @PostMapping("/{id}/lock")
    public String toggleLock(@AuthenticationPrincipal CustomUserDetails user,
                             @PathVariable Integer id, @RequestParam(required = false) String q,
                             RedirectAttributes ra) {
        try {
            boolean locked = studentService.toggleLock(user.getMaTaiKhoan(), id);
            ra.addFlashAttribute("success", locked ? "Đã khóa tài khoản sinh viên" : "Đã mở khóa tài khoản sinh viên");
        } catch (DbBusinessException e) {
            ra.addFlashAttribute("error", e.getMessage());
        }
        return (q == null || q.isBlank()) ? "redirect:/student" : "redirect:/student?q=" + java.net.URLEncoder.encode(q, java.nio.charset.StandardCharsets.UTF_8);
    }
}