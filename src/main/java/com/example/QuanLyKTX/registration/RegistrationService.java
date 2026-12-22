package com.example.QuanLyKTX.registration;

import com.example.QuanLyKTX.auth.SinhVienRepository;
import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.entity.*;
import com.example.QuanLyKTX.room.LoaiPhongRepository;
import com.example.QuanLyKTX.room.ToaNhaRepository;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.*;

import static com.example.QuanLyKTX.entity.DonDangKy.*;

@Service
public class RegistrationService {

    public static final List<String> DANG_XU_LY = List.of(CHO_KIEM_TRA, DA_TIEP_NHAN, CAN_BO_SUNG, CHO_DUYET, DA_DUYET);

    private final LichSuDangKyRepository lichSuRepository;
    private final SinhVienRepository sinhVienRepository;
    private final LoaiPhongRepository loaiPhongRepository;
    private final ToaNhaRepository toaNhaRepository;
    private final DbProcedureHelper db;

    public RegistrationService(LichSuDangKyRepository lichSuRepository,
                               SinhVienRepository sinhVienRepository,
                               LoaiPhongRepository loaiPhongRepository,
                               ToaNhaRepository toaNhaRepository,
                               DbProcedureHelper db) {
        this.lichSuRepository = lichSuRepository;
        this.sinhVienRepository = sinhVienRepository;
        this.loaiPhongRepository = loaiPhongRepository;
        this.toaNhaRepository = toaNhaRepository;
        this.db = db;
    }

    public Optional<SinhVien> findStudent(Integer maSinhVien) {
        return sinhVienRepository.findById(maSinhVien);
    }

    public List<DonDangKy> donCuaToi(Integer maSinhVien) {
        return db.jdbc().query("SELECT * FROM v_DonDangKyChiTiet WHERE MaSinhVien = ? ORDER BY NgayGui DESC",
                RegistrationService::mapDonView, maSinhVien);
    }

    public DonDangKy layDon(Integer maDon) {
        return db.jdbc().query("SELECT * FROM v_DonDangKyChiTiet WHERE MaDon = ?",
                        RegistrationService::mapDonView, maDon)
                .stream().findFirst()
                .orElseThrow(() -> new RegistrationException("Không tìm thấy hồ sơ đăng ký"));
    }

    public DonDangKy layDonCuaSinhVien(Integer maDon, Integer maSinhVien) {
        DonDangKy d = layDon(maDon);
        if (!d.getSinhVien().getMaSinhVien().equals(maSinhVien)) {
            throw new AccessDeniedException("Hồ sơ này không thuộc về bạn");
        }
        return d;
    }

    public List<LichSuDangKy> lichSu(Integer maDon) {
        return lichSuRepository.findByDon_MaDonOrderByThoiGianDescMaLichSuDesc(maDon);
    }

    public List<DonDangKy> timKiem(Integer maNhanVien, String status, String keyword) {
        try {
            return db.queryProc("sp_TimDonDangKy", RegistrationService::mapDonView,
                    maNhanVien, status, keyword);
        } catch (DbBusinessException e) {
            throw new RegistrationException(e.getMessage());
        }
    }

    public Map<String, Long> thongKe() {
        Map<String, Long> m = new LinkedHashMap<>();
        for (String code : NHAN_TRANG_THAI.keySet()) m.put(code, 0L);
        db.jdbc().query("SELECT TrangThai, SoDon FROM v_DonDangKyTheoTrangThai", rs -> {
            m.put(rs.getString("TrangThai"), rs.getLong("SoDon"));
        });
        return m;
    }

    public List<LoaiPhong> danhSachLoaiPhong() { return loaiPhongRepository.findAll(); }
    public List<ToaNha> danhSachToaNha() { return toaNhaRepository.findAll(); }

    public RegistrationForm bieuMauMacDinh(SinhVien sv) {
        RegistrationForm f = new RegistrationForm();
        f.setLop(sv.getLop());
        f.setKhoa(sv.getKhoa());
        f.setEmail(sv.getEmail());
        f.setSoDienThoai(sv.getSoDienThoai());
        f.setDiaChi(sv.getDiaChi());
        return f;
    }

    public RegistrationForm bieuMauTuDon(DonDangKy d) {
        RegistrationForm f = bieuMauMacDinh(d.getSinhVien());
        f.setNgayBatDau(d.getNgayBatDau());
        f.setNgayKetThuc(d.getNgayKetThuc());
        f.setMaLoaiPhong(d.getLoaiPhong() == null ? null : d.getLoaiPhong().getMaLoaiPhong());
        f.setMaToaNha(d.getToaNha() == null ? null : d.getToaNha().getMaToaNha());
        f.setNguyenVong(d.getNguyenVong());
        return f;
    }

    public String lyDoKhongDuocDangKy(Integer maSinhVien) {
        return db.callFunction("fn_LyDoKhongDuocDangKy", String.class, maSinhVien);
    }

    public void guiDon(Integer maSinhVien, RegistrationForm f) {
        try {
            db.call("sp_GuiDonDangKy",
                    maSinhVien, f.getNgayBatDau(), f.getNgayKetThuc(),
                    f.getMaLoaiPhong(), f.getMaToaNha(), f.getNguyenVong(),
                    f.getLop(), f.getKhoa(), f.getEmail(), f.getSoDienThoai(), f.getDiaChi(),
                    DbProcedureHelper.outInt());
        } catch (DbBusinessException e) {
            throw new RegistrationException(e.getMessage());
        }
    }

    public void capNhatDon(Integer maDon, Integer maSinhVien, RegistrationForm f) {
        try {
            db.call("sp_CapNhatDonDangKy",
                    maDon, maSinhVien, f.getNgayBatDau(), f.getNgayKetThuc(),
                    f.getMaLoaiPhong(), f.getMaToaNha(), f.getNguyenVong(),
                    f.getLop(), f.getKhoa(), f.getEmail(), f.getSoDienThoai(), f.getDiaChi());
        } catch (DbBusinessException e) {
            throw new RegistrationException(e.getMessage());
        }
    }

    public void huyDon(Integer maDon, Integer maSinhVien) {
        try { db.call("sp_HuyDonDangKy", maDon, maSinhVien); }
        catch (DbBusinessException e) { throw new RegistrationException(e.getMessage()); }
    }

    public void tiepNhan(Integer maNhanVien, Integer maDon, String ghiChu) {
        try { db.call("sp_TiepNhanDon", maNhanVien, maDon, ghiChu); }
        catch (DbBusinessException e) { throw new RegistrationException(e.getMessage()); }
    }

    public void yeuCauBoSung(Integer maNhanVien, Integer maDon, String ghiChu) {
        try { db.call("sp_YeuCauBoSungDon", maNhanVien, maDon, ghiChu); }
        catch (DbBusinessException e) { throw new RegistrationException(e.getMessage()); }
    }

    public void chuyenTrinhDuyet(Integer maNhanVien, Integer maDon, String ghiChu) {
        try { db.call("sp_ChuyenTrinhDuyetDon", maNhanVien, maDon, ghiChu); }
        catch (DbBusinessException e) { throw new RegistrationException(e.getMessage()); }
    }

    public void pheDuyet(Integer maNhanVien, Integer maDon, String ghiChu) {
        try { db.call("sp_PheDuyetDon", maNhanVien, maDon, ghiChu); }
        catch (DbBusinessException e) { throw new RegistrationException(e.getMessage()); }
    }

    public void tuChoi(Integer maNhanVien, Integer maDon, String lyDo) {
        try { db.call("sp_TuChoiDon", maNhanVien, maDon, lyDo); }
        catch (DbBusinessException e) { throw new RegistrationException(e.getMessage()); }
    }

    public static DonDangKy mapDonView(ResultSet rs, int rowNum) throws SQLException {
        DonDangKy d = new DonDangKy();
        d.setMaDon(rs.getInt("MaDon"));
        SinhVien sv = new SinhVien();
        sv.setMaSinhVien(rs.getInt("MaSinhVien"));
        sv.setMaSoSinhVien(rs.getString("MaSoSinhVien"));
        sv.setHoTen(rs.getString("HoTen"));
        sv.setLop(rs.getString("Lop"));
        sv.setKhoa(rs.getString("Khoa"));
        d.setSinhVien(sv);

        Date bd = rs.getDate("NgayBatDau");
        Date kt = rs.getDate("NgayKetThuc");
        if (bd != null) d.setNgayBatDau(bd.toLocalDate());
        if (kt != null) d.setNgayKetThuc(kt.toLocalDate());

        String maLp = rs.getString("MaLoaiPhong");
        if (maLp != null) {
            LoaiPhong lp = new LoaiPhong();
            lp.setMaLoaiPhong(maLp);
            lp.setTenLoai(rs.getString("TenLoai"));
            d.setLoaiPhong(lp);
        }
        String maTn = rs.getString("MaToaNha");
        if (maTn != null) {
            ToaNha tn = new ToaNha();
            tn.setMaToaNha(maTn);
            tn.setTenToaNha(rs.getString("TenToaNha"));
            d.setToaNha(tn);
        }
        d.setNguyenVong(rs.getString("NguyenVong"));
        d.setTrangThai(rs.getString("TrangThai"));
        d.setGhiChuXuLy(rs.getString("GhiChuXuLy"));
        Timestamp ng = rs.getTimestamp("NgayGui");
        Timestamp nc = rs.getTimestamp("NgayCapNhat");
        if (ng != null) d.setNgayGui(ng.toLocalDateTime());
        if (nc != null) d.setNgayCapNhat(nc.toLocalDateTime());
        return d;
    }
}