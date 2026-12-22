package com.example.QuanLyKTX.auth;

import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import com.example.QuanLyKTX.contract.ContractService;
import com.example.QuanLyKTX.entity.DonDangKy;
import com.example.QuanLyKTX.registration.DonDangKyRepository;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

import java.util.List;

@Controller
public class HomeController {

    private final ContractService contractService;
    private final NhanVienRepository nhanVienRepository;
    private final SinhVienRepository sinhVienRepository;
    private final DonDangKyRepository donDangKyRepository;

    public HomeController(NhanVienRepository nhanVienRepository, SinhVienRepository sinhVienRepository,
                          DonDangKyRepository donDangKyRepository, ContractService contractService) {
        this.contractService = contractService;
        this.nhanVienRepository = nhanVienRepository;
        this.sinhVienRepository = sinhVienRepository;
        this.donDangKyRepository = donDangKyRepository;
    }

    @GetMapping("/home")
    public String home(@AuthenticationPrincipal CustomUserDetails user, Model model) {
        String role = user.getVaiTro();
        model.addAttribute("roleIntro", Roles.intro(role));

        if (Roles.BAN_QUAN_LY.equals(role)) {
            model.addAttribute("staffCount", nhanVienRepository.countByVaiTro_TenVaiTroIn(
                    List.of(Roles.NV_QUAN_LY, Roles.NV_THU_PHI, Roles.NV_BAO_TRI)));
        }
        if (Roles.BAN_QUAN_LY.equals(role) || Roles.NV_QUAN_LY.equals(role)) {
            model.addAttribute("studentCount", sinhVienRepository.count());
        }

        if (Roles.NV_QUAN_LY.equals(role)) {
            model.addAttribute("pendingCount", donDangKyRepository.countByTrangThai(DonDangKy.CHO_KIEM_TRA));
            model.addAttribute("pendingStatus", DonDangKy.CHO_KIEM_TRA);
            model.addAttribute("pendingLabel", "Hồ sơ chờ kiểm tra");
        } else if (Roles.BAN_QUAN_LY.equals(role)) {
            model.addAttribute("pendingCount", donDangKyRepository.countByTrangThai(DonDangKy.CHO_DUYET));
            model.addAttribute("pendingStatus", DonDangKy.CHO_DUYET);
            model.addAttribute("pendingLabel", "Hồ sơ chờ phê duyệt");
            model.addAttribute("contractPendingCount", contractService.demChoDuyet());
        }

        if (Roles.SINH_VIEN.equals(role)) {
            Integer maSv = user.getMaTaiKhoan();
            donDangKyRepository.findBySinhVien_MaSinhVienOrderByNgayGuiDesc(maSv)
                    .stream().findFirst()
                    .ifPresent(d -> model.addAttribute("donMoiNhat", d));
            contractService.hopDongChoXacNhan(maSv)
                    .ifPresent(h -> model.addAttribute("hopDongChoXacNhan", h));
        }
        return "home";
    }
}