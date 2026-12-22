package com.example.QuanLyKTX.payment.entity;

public enum LoaiKhoan {
    PHONG("Tiền phòng"), DIEN("Điện"), NUOC("Nước"), WIFI("Wifi"), KHAC("Khác");

    private final String nhan;

    LoaiKhoan(String nhan) { this.nhan = nhan; }

    public String getNhan() { return nhan; }
}
