package com.example.QuanLyKTX.common;

import com.example.QuanLyKTX.entity.DonDangKy;
import com.example.QuanLyKTX.entity.HopDong;
import com.example.QuanLyKTX.entity.LichSuDangKy;
import com.example.QuanLyKTX.entity.NhatKyXuLy;
import com.example.QuanLyKTX.registration.DonDangKyRepository;
import com.example.QuanLyKTX.repository.NhatKyXuLyRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

@Service
public class HistoryService {

    public record DongLichSu(LocalDateTime thoiGian, String nhom, String hanhDong, String nguoiXuLy,
                             String trangThaiLabel, String badgeClass, String ghiChu) {}

    private final NhatKyXuLyRepository nhatKyRepository;
    private final DonDangKyRepository donRepository;

    public HistoryService(NhatKyXuLyRepository nhatKyRepository, DonDangKyRepository donRepository) {
        this.nhatKyRepository = nhatKyRepository;
        this.donRepository = donRepository;
    }

    @Transactional(readOnly = true)
    public List<DongLichSu> choDon(DonDangKy don, List<LichSuDangKy> lichSuDon) {
        List<DongLichSu> ds = new ArrayList<>();
        for (LichSuDangKy ls : lichSuDon) {
            ds.add(new DongLichSu(ls.getThoiGian(), "Đăng ký", ls.getHanhDong(), ls.getNguoiXuLy(),
                    ls.getTrangThaiLabel(), ls.getBadgeClass(), ls.getGhiChu()));
        }
        Integer maSv = don.getSinhVien().getMaSinhVien();
        LocalDateTime tu = don.getNgayGui();
        LocalDateTime den = donRepository.findBySinhVien_MaSinhVienOrderByNgayGuiDesc(maSv).stream()
                .map(DonDangKy::getNgayGui)
                .filter(t -> t.isAfter(tu))
                .min(Comparator.naturalOrder()).orElse(null);
        for (NhatKyXuLy n : nhatKyRepository.findByMaSinhVienOrderByThoiGianDescMaNhatKyDesc(maSv)) {
            if (n.getThoiGian().isBefore(tu) || (den != null && !n.getThoiGian().isBefore(den))) continue;
            ds.add(tuNhatKy(n));
        }
        ds.sort(Comparator.comparing(DongLichSu::thoiGian).reversed());
        return ds;
    }

    @Transactional(readOnly = true)
    public List<DongLichSu> choHopDong(HopDong hd) {
        List<NhatKyXuLy> tatCa = nhatKyRepository.findByMaSinhVienOrderByThoiGianDescMaNhatKyDesc(hd.getMaSinhVien());
        LocalDateTime batDau = tatCa.stream()
                .filter(n -> hd.getMaHopDong().equals(n.getMaHopDong()))
                .map(NhatKyXuLy::getThoiGian).min(Comparator.naturalOrder()).orElse(null);
        List<DongLichSu> ds = new ArrayList<>();
        for (NhatKyXuLy n : tatCa) {
            boolean cuaHopDong = hd.getMaHopDong().equals(n.getMaHopDong());
            boolean phongCungThoiKy = n.getMaHopDong() == null && NhatKyXuLy.PHONG.equals(n.getLoai())
                    && batDau != null && !n.getThoiGian().isBefore(batDau);
            if (cuaHopDong || phongCungThoiKy) ds.add(tuNhatKy(n));
        }
        ds.sort(Comparator.comparing(DongLichSu::thoiGian).reversed());
        return ds;
    }

    private static DongLichSu tuNhatKy(NhatKyXuLy n) {
        String nhom = switch (n.getLoai() == null ? "" : n.getLoai()) {
            case NhatKyXuLy.HOP_DONG -> "Hợp đồng";
            case NhatKyXuLy.YEU_CAU -> "Yêu cầu HĐ";
            case NhatKyXuLy.PHONG -> "Phòng";
            default -> "Khác";
        };
        String mau = (n.getMau() == null || n.getMau().isBlank()) ? "muted" : n.getMau();
        return new DongLichSu(n.getThoiGian(), nhom, n.getHanhDong(), n.getNguoiXuLy(),
                n.getTrangThai() == null ? "—" : n.getTrangThai(), "badge-" + mau, n.getGhiChu());
    }
}