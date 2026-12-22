package com.example.QuanLyKTX.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

@Entity
@Table(name = "SinhVien")
public class SinhVien {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaSinhVien")
    private Integer maSinhVien;

    @Column(name = "TenDangNhap", nullable = false, unique = true, length = 50)
    private String tenDangNhap;

    @Column(name = "MatKhau", nullable = false)
    private String matKhau;

    @Column(name = "TrangThaiTaiKhoan", nullable = false)
    private String trangThaiTaiKhoan = "HOAT_DONG";

    @Column(name = "MaSoSinhVien", nullable = false, unique = true, length = 20)
    private String maSoSinhVien;

    @Column(name = "HoTen", nullable = false, length = 100)
    private String hoTen;

    @Column(name = "GioiTinh") private String gioiTinh;
    @Column(name = "NgaySinh") private LocalDate ngaySinh;
    @Column(name = "Email", length = 100) private String email;
    @Column(name = "SoDienThoai", length = 15) private String soDienThoai;
    @Column(name = "DiaChi") private String diaChi;
    @Column(name = "Lop", length = 50) private String lop;
    @Column(name = "Khoa", length = 100) private String khoa;

    // Getters & Setters cho toàn bộ các trường trên
    public Integer getMaSinhVien() { return maSinhVien; }
    public void setMaSinhVien(Integer maSinhVien) { this.maSinhVien = maSinhVien; }
    public String getTenDangNhap() { return tenDangNhap; }
    public void setTenDangNhap(String tenDangNhap) { this.tenDangNhap = tenDangNhap; }
    public String getMatKhau() { return matKhau; }
    public void setMatKhau(String matKhau) { this.matKhau = matKhau; }
    public String getTrangThaiTaiKhoan() { return trangThaiTaiKhoan; }
    public void setTrangThaiTaiKhoan(String trangThaiTaiKhoan) { this.trangThaiTaiKhoan = trangThaiTaiKhoan; }
    public String getMaSoSinhVien() { return maSoSinhVien; }
    public void setMaSoSinhVien(String maSoSinhVien) { this.maSoSinhVien = maSoSinhVien; }
    public String getHoTen() { return hoTen; }
    public void setHoTen(String hoTen) { this.hoTen = hoTen; }
    public String getGioiTinh() { return gioiTinh; }
    public void setGioiTinh(String gioiTinh) { this.gioiTinh = gioiTinh; }
    public LocalDate getNgaySinh() { return ngaySinh; }
    public void setNgaySinh(LocalDate ngaySinh) { this.ngaySinh = ngaySinh; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getSoDienThoai() { return soDienThoai; }
    public void setSoDienThoai(String soDienThoai) { this.soDienThoai = soDienThoai; }
    public String getDiaChi() { return diaChi; }
    public void setDiaChi(String diaChi) { this.diaChi = diaChi; }
    public String getLop() { return lop; }
    public void setLop(String lop) { this.lop = lop; }
    public String getKhoa() { return khoa; }
    public void setKhoa(String khoa) { this.khoa = khoa; }
}