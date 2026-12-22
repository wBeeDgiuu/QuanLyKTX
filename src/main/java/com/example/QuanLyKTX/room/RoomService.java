package com.example.QuanLyKTX.room;

import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.entity.*;
import com.example.QuanLyKTX.registration.RegistrationService;
import org.springframework.stereotype.Service;
import java.sql.Date;
import java.util.List;
import java.util.Optional;

@Service
public class RoomService {
    public record PhongCuaToi(PhanBoPhong phanBo, List<SinhVien> banCungPhong) {}

    private final PhanBoPhongRepository phanBoPhongRepository;
    private final DbProcedureHelper db;

    public RoomService(PhanBoPhongRepository phanBoPhongRepository, DbProcedureHelper db) {
        this.phanBoPhongRepository = phanBoPhongRepository;
        this.db = db;
    }

    public List<Phong> layDanhSachPhong() {
        return db.jdbc().query("SELECT * FROM v_PhongChiTiet ORDER BY MaPhong", (rs, i) -> {
            Phong p = new Phong();
            p.setMaPhong(rs.getString("MaPhong"));
            p.setTenPhong(rs.getString("TenPhong"));
            p.setSucChua(rs.getInt("SucChua"));
            p.setSoNguoiHienTai(rs.getInt("SoNguoiHienTai"));
            p.setTrangThai(rs.getString("TrangThai"));
            ToaNha tn = new ToaNha();
            tn.setMaToaNha(rs.getString("MaToaNha"));
            tn.setTenToaNha(rs.getString("TenToaNha"));
            p.setToaNha(tn);
            LoaiPhong lp = new LoaiPhong();
            lp.setMaLoaiPhong(rs.getString("MaLoaiPhong"));
            lp.setTenLoai(rs.getString("TenLoai"));
            lp.setGiaCoBan(rs.getBigDecimal("GiaCoBan"));
            p.setLoaiPhong(lp);
            return p;
        });
    }

    public List<PhanBoPhong> layDanhSachDangLuuTru() {
        return phanBoPhongRepository.findByTrangThai("Đang lưu trú");
    }

    public List<DonDangKy> layDanhSachDonDaDuyet() {
        return db.jdbc().query("SELECT * FROM v_DonDangKyChiTiet WHERE TrangThai = 'DA_DUYET' ORDER BY NgayGui ASC",
                RegistrationService::mapDonView);
    }

    public Optional<PhongCuaToi> phongCuaToi(Integer maSinhVien) {
        List<List<Object>> res = db.queryMultiProc("sp_PhongCuaToi", List.of(
                (rs, i) -> {
                    PhanBoPhong pb = new PhanBoPhong();
                    Phong p = new Phong();
                    p.setMaPhong(rs.getString("MaPhong"));
                    p.setTenPhong(rs.getString("TenPhong"));
                    p.setSucChua(rs.getInt("SucChua"));
                    p.setSoNguoiHienTai(rs.getInt("SoNguoiHienTai"));
                    ToaNha tn = new ToaNha();
                    tn.setTenToaNha(rs.getString("TenToaNha"));
                    p.setToaNha(tn);
                    LoaiPhong lp = new LoaiPhong();
                    lp.setTenLoai(rs.getString("TenLoai"));
                    p.setLoaiPhong(lp);
                    pb.setPhong(p);
                    Date nv = rs.getDate("NgayVao");
                    if (nv != null) pb.setNgayVao(nv.toLocalDate());
                    pb.setTrangThai(rs.getString("TrangThai"));
                    return pb;
                },
                (rs, i) -> {
                    SinhVien sv = new SinhVien();
                    sv.setMaSinhVien(rs.getInt("MaSinhVien"));
                    sv.setMaSoSinhVien(rs.getString("MaSoSinhVien"));
                    sv.setHoTen(rs.getString("HoTen"));
                    sv.setLop(rs.getString("Lop"));
                    sv.setKhoa(rs.getString("Khoa"));
                    return sv;
                }
        ), maSinhVien);

        if (res.isEmpty() || res.get(0).isEmpty()) return Optional.empty();
        PhanBoPhong pb = (PhanBoPhong) res.get(0).get(0);
        @SuppressWarnings("unchecked")
        List<SinhVien> ban = res.size() > 1 ? (List<SinhVien>) (List<?>) res.get(1) : List.of();
        return Optional.of(new PhongCuaToi(pb, ban));
    }

    public List<Phong> danhSachPhongNhanDuocThem() {
        return layDanhSachPhong().stream()
                .filter(p -> {
                    Number ok = db.callFunction("fn_PhongNhanDuocThem", Number.class, p.getMaPhong());
                    return ok != null && ok.intValue() > 0;
                }).toList();
    }

    public String boTriTuDonDuyet(Integer maNhanVien, String maPhong, Integer maSinhVien) {
        try { db.call("sp_BoTriPhong", maNhanVien, maPhong, maSinhVien); return null; }
        catch (DbBusinessException e) { return e.getMessage(); }
    }

    public String traPhong(Integer maNhanVien, String maPhong, Integer maSinhVien) {
        try { db.call("sp_TraPhong", maNhanVien, maPhong, maSinhVien); return null; }
        catch (DbBusinessException e) { return e.getMessage(); }
    }

    public String chuyenPhong(Integer maNhanVien, Integer maSinhVien, String maPhongMoi) {
        try { db.call("sp_ChuyenPhong", maNhanVien, maSinhVien, maPhongMoi); return null; }
        catch (DbBusinessException e) { return e.getMessage(); }
    }
}