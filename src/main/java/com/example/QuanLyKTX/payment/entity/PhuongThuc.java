package com.example.QuanLyKTX.payment.entity;

public enum PhuongThuc {
    TIEN_MAT("Tiền mặt"), CHUYEN_KHOAN("Chuyển khoản");

    private final String nhan;

    PhuongThuc(String nhan) { this.nhan = nhan; }

    public String getNhan() { return nhan; }
}
