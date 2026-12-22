package com.example.QuanLyKTX.contract;

import com.example.QuanLyKTX.auth.SinhVienRepository;
import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.DbProcedureHelper;
import com.example.QuanLyKTX.entity.*;
import com.example.QuanLyKTX.registration.DonDangKyRepository;
import com.example.QuanLyKTX.repository.HopDongRepository;
import com.example.QuanLyKTX.repository.YeuCauHopDongRepository;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.sql.Date;
import java.time.LocalDate;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class ContractService {

    public record ContractRow(HopDong hopDong, String tenSinhVien, String maSoSinhVien) {}
    public record RequestRow(YeuCauHopDong yeuCau, String tenSinhVien, String maSoSinhVien, String maPhong) {}
    public record UngVien(SinhVien sinhVien, String maPhong, String tenPhong, BigDecimal giaThue,
                          LocalDate ngayBatDau, LocalDate ngayKetThuc) {}

    private final HopDongRepository hopDongRepository;
    private final YeuCauHopDongRepository yeuCauRepository;
    private final SinhVienRepository sinhVienRepository;
    private final DonDangKyRepository donRepository;
    private final DbProcedureHelper db;

    public ContractService(HopDongRepository hopDongRepository, YeuCauHopDongRepository yeuCauRepository,
                           SinhVienRepository sinhVienRepository, DonDangKyRepository donRepository,
                           DbProcedureHelper db) {
        this.hopDongRepository = hopDongRepository;
        this.yeuCauRepository = yeuCauRepository;
        this.sinhVienRepository = sinhVienRepository;
        this.donRepository = donRepository;
        this.db = db;
    }

    public Optional<SinhVien> sinhVienCuaTaiKhoan(Integer maSinhVien) {
        return sinhVienRepository.findById(maSinhVien);
    }

    public HopDong layHopDong(Integer id) {
        return hopDongRepository.findById(id).orElseThrow(() -> new ContractException("Không tìm thấy hợp đồng"));
    }

    public HopDong layHopDongCuaSinhVien(Integer id, Integer maSinhVien) {
        HopDong hd = layHopDong(id);
        if (!hd.getMaSinhVien().equals(maSinhVien)) {
            throw new AccessDeniedException("Hợp đồng này không thuộc về bạn");
        }
        return hd;
    }

    public List<ContractRow> danhSach(String keyword) {
        List<ContractRow> rows = db.queryProc("sp_TimHopDong", (rs, i) -> {
            HopDong h = new HopDong();
            h.setMaHopDong(rs.getInt("MaHopDong"));
            h.setMaSinhVien(rs.getInt("MaSinhVien"));
            h.setMaPhong(rs.getString("MaPhong"));
            Date bd = rs.getDate("NgayBatDau");
            Date kt = rs.getDate("NgayKetThuc");
            if (bd != null) h.setNgayBatDau(bd.toLocalDate());
            if (kt != null) h.setNgayKetThuc(kt.toLocalDate());
            h.setGiaThue(rs.getBigDecimal("GiaThue"));
            h.setTrangThai(rs.getString("TrangThai"));
            h.setLyDo(rs.getString("LyDo"));
            Date nl = rs.getDate("NgayLap");
            if (nl != null) h.setNgayLap(nl.toLocalDate());
            h.setNguoiLap(rs.getString("NguoiLap"));
            return new ContractRow(h, rs.getString("HoTen"), rs.getString("MaSoSinhVien"));
        }, null, null);

        if (keyword == null || keyword.isBlank()) return rows;
        String q = keyword.trim().toLowerCase();
        return rows.stream().filter(r ->
                String.valueOf(r.hopDong().getMaHopDong()).contains(q)
                        || (r.hopDong().getMaPhong() != null && r.hopDong().getMaPhong().toLowerCase().contains(q))
                        || (r.hopDong().getTrangThai() != null && r.hopDong().getTrangThai().toLowerCase().contains(q))
                        || (r.tenSinhVien() != null && r.tenSinhVien().toLowerCase().contains(q))
                        || (r.maSoSinhVien() != null && r.maSoSinhVien().toLowerCase().contains(q))
        ).toList();
    }

    public List<ContractRow> danhSachCuaSinhVien(Integer maSinhVien) {
        return db.queryProc("sp_TimHopDong", (rs, i) -> {
            HopDong h = new HopDong();
            h.setMaHopDong(rs.getInt("MaHopDong"));
            h.setMaSinhVien(rs.getInt("MaSinhVien"));
            h.setMaPhong(rs.getString("MaPhong"));
            Date bd = rs.getDate("NgayBatDau");
            Date kt = rs.getDate("NgayKetThuc");
            if (bd != null) h.setNgayBatDau(bd.toLocalDate());
            if (kt != null) h.setNgayKetThuc(kt.toLocalDate());
            h.setGiaThue(rs.getBigDecimal("GiaThue"));
            h.setTrangThai(rs.getString("TrangThai"));
            h.setLyDo(rs.getString("LyDo"));
            Date nl = rs.getDate("NgayLap");
            if (nl != null) h.setNgayLap(nl.toLocalDate());
            h.setNguoiLap(rs.getString("NguoiLap"));
            return new ContractRow(h, rs.getString("HoTen"), rs.getString("MaSoSinhVien"));
        }, null, maSinhVien);
    }

    public ContractRow dong(HopDong hd) {
        SinhVien s = sinhVienRepository.findById(hd.getMaSinhVien()).orElse(null);
        return new ContractRow(hd,
                s != null ? s.getHoTen() : "Sinh viên #" + hd.getMaSinhVien(),
                s != null ? s.getMaSoSinhVien() : "—");
    }

    public Optional<HopDong> hopDongHieuLuc(Integer maSinhVien) {
        Integer maHd = db.callFunction("fn_HopDongHieuLucCuaSinhVien", Integer.class, maSinhVien);
        if (maHd == null) return Optional.empty();
        return hopDongRepository.findById(maHd);
    }

    public Optional<HopDong> hopDongChoXacNhan(Integer maSinhVien) {
        return hopDongRepository.findFirstByMaSinhVienAndTrangThaiInOrderByMaHopDongDesc(maSinhVien, List.of(HopDong.CHO_SV));
    }

    public long demChoDuyet() {
        return hopDongRepository.countByTrangThai(HopDong.CHO_DUYET);
    }

    public List<UngVien> danhSachUngVien() {
        return db.jdbc().query("SELECT * FROM v_UngVienLapHopDong", (rs, i) -> {
            SinhVien sv = new SinhVien();
            sv.setMaSinhVien(rs.getInt("MaSinhVien"));
            sv.setMaSoSinhVien(rs.getString("MaSoSinhVien"));
            sv.setHoTen(rs.getString("HoTen"));
            sv.setLop(rs.getString("Lop"));
            sv.setKhoa(rs.getString("Khoa"));

            Date nv = rs.getDate("NgayVao");
            LocalDate bd = nv != null ? nv.toLocalDate() : null;
            LocalDate kt = donRepository.findBySinhVien_MaSinhVienOrderByNgayGuiDesc(sv.getMaSinhVien())
                    .stream().filter(d -> DonDangKy.DA_BO_TRI.equals(d.getTrangThai()))
                    .map(DonDangKy::getNgayKetThuc).findFirst().orElse(null);

            return new UngVien(sv, rs.getString("MaPhong"), rs.getString("TenPhong"),
                    rs.getBigDecimal("GiaCoBan"), bd, kt);
        });
    }

    public List<YeuCauHopDong> yeuCauCuaSinhVien(Integer maSinhVien) {
        return yeuCauRepository.findByMaSinhVienOrderByNgayGuiDesc(maSinhVien);
    }

    public List<RequestRow> yeuCauChoDuyet() {
        List<YeuCauHopDong> ds = yeuCauRepository.findByTrangThaiOrderByNgayGuiAsc(YeuCauHopDong.CHO_DUYET);
        Map<Integer, SinhVien> sv = new HashMap<>();
        sinhVienRepository.findAllById(ds.stream().map(YeuCauHopDong::getMaSinhVien).collect(Collectors.toSet()))
                .forEach(s -> sv.put(s.getMaSinhVien(), s));
        Map<Integer, HopDong> hds = new HashMap<>();
        hopDongRepository.findAllById(ds.stream().map(YeuCauHopDong::getMaHopDong).collect(Collectors.toSet()))
                .forEach(h -> hds.put(h.getMaHopDong(), h));
        return ds.stream().map(y -> {
            SinhVien s = sv.get(y.getMaSinhVien());
            HopDong h = hds.get(y.getMaHopDong());
            return new RequestRow(y, s != null ? s.getHoTen() : "Sinh viên #" + y.getMaSinhVien(),
                    s != null ? s.getMaSoSinhVien() : "—", h != null ? h.getMaPhong() : "—");
        }).toList();
    }

    public void lapHopDong(Integer maNhanVien, Integer maSinhVien, LocalDate batDau, LocalDate ketThuc, BigDecimal gia) {
        try { db.call("sp_LapHopDong", maNhanVien, maSinhVien, batDau, ketThuc, gia, DbProcedureHelper.outInt()); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void capNhat(Integer maNhanVien, Integer id, LocalDate batDau, LocalDate ketThuc, BigDecimal gia) {
        try { db.call("sp_CapNhatHopDong", maNhanVien, id, batDau, ketThuc, gia); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void xoa(Integer maNhanVien, Integer id) {
        try { db.call("sp_XoaHopDong", maNhanVien, id); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void nhanVienLapChinhThuc(Integer maNhanVien, Integer id) {
        try { db.call("sp_LapHopDongChinhThuc", maNhanVien, id); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void sinhVienDongY(Integer id, Integer maSinhVien) {
        try { db.call("sp_SinhVienDongYHopDong", id, maSinhVien); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void sinhVienDeNghiSua(Integer id, Integer maSinhVien, String lyDo, LocalDate deXuatBatDau, LocalDate deXuatKetThuc) {
        try { db.call("sp_SinhVienDeNghiSuaHopDong", id, maSinhVien, lyDo, deXuatBatDau, deXuatKetThuc); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void guiYeuCau(Integer maSinhVien, String loai, String lyDo, Integer soThang, String maPhongMoi) {
        try { db.call("sp_GuiYeuCauHopDong", maSinhVien, loai, lyDo, soThang, maPhongMoi, DbProcedureHelper.outInt()); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void banQuanLyDuyet(Integer maNhanVien, Integer id) {
        try { db.call("sp_DuyetHopDong", maNhanVien, id); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void banQuanLyTuChoi(Integer maNhanVien, Integer id, String lyDo) {
        try { db.call("sp_TuChoiHopDong", maNhanVien, id, lyDo); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void duyetYeuCau(Integer maNhanVien, Integer maYeuCau) {
        try { db.call("sp_DuyetYeuCauHopDong", maNhanVien, maYeuCau); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }

    public void tuChoiYeuCau(Integer maNhanVien, Integer maYeuCau, String lyDo) {
        try { db.call("sp_TuChoiYeuCauHopDong", maNhanVien, maYeuCau, lyDo); }
        catch (DbBusinessException e) { throw new ContractException(e.getMessage()); }
    }
}