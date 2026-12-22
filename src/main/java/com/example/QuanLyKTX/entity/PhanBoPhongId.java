package com.example.QuanLyKTX.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import java.io.Serializable;
import java.util.Objects;

@Embeddable
public class PhanBoPhongId implements Serializable {
    @Column(name = "MaPhong", length = 20)
    private String maPhong;

    @Column(name = "MaSinhVien")
    private Integer maSinhVien;

    public PhanBoPhongId() {}
    public PhanBoPhongId(String maPhong, Integer maSinhVien) {
        this.maPhong = maPhong;
        this.maSinhVien = maSinhVien;
    }
    public String getMaPhong() { return maPhong; }
    public void setMaPhong(String maPhong) { this.maPhong = maPhong; }
    public Integer getMaSinhVien() { return maSinhVien; }
    public void setMaSinhVien(Integer maSinhVien) { this.maSinhVien = maSinhVien; }

    @Override
    public boolean equals(Object o) {
        if (this == o) return true;
        if (!(o instanceof PhanBoPhongId that)) return false;
        return Objects.equals(maPhong, that.maPhong) && Objects.equals(maSinhVien, that.maSinhVien);
    }
    @Override
    public int hashCode() { return Objects.hash(maPhong, maSinhVien); }
}