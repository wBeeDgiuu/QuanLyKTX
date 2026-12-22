package com.example.QuanLyKTX.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

@Entity
@Table(name = "PhanBoPhong")
public class PhanBoPhong {
    @EmbeddedId
    private PhanBoPhongId id = new PhanBoPhongId();

    @ManyToOne(fetch = FetchType.EAGER)
    @MapsId("maPhong")
    @JoinColumn(name = "MaPhong", nullable = false)
    private Phong phong;

    @ManyToOne(fetch = FetchType.EAGER)
    @MapsId("maSinhVien")
    @JoinColumn(name = "MaSinhVien", nullable = false)
    private SinhVien sinhVien;

    @Column(name = "NgayVao", nullable = false)
    private LocalDate ngayVao;

    @Column(name = "NgayRa")
    private LocalDate ngayRa;

    @Column(name = "TrangThai", length = 50, nullable = false)
    private String trangThai = "Đang lưu trú";

    public PhanBoPhongId getId() { return id; }
    public void setId(PhanBoPhongId id) { this.id = id; }
    public Phong getPhong() { return phong; }
    public void setPhong(Phong phong) { this.phong = phong; }
    public SinhVien getSinhVien() { return sinhVien; }
    public void setSinhVien(SinhVien sinhVien) { this.sinhVien = sinhVien; }
    public LocalDate getNgayVao() { return ngayVao; }
    public void setNgayVao(LocalDate ngayVao) { this.ngayVao = ngayVao; }
    public LocalDate getNgayRa() { return ngayRa; }
    public void setNgayRa(LocalDate ngayRa) { this.ngayRa = ngayRa; }
    public String getTrangThai() { return trangThai; }
    public void setTrangThai(String trangThai) { this.trangThai = trangThai; }
}