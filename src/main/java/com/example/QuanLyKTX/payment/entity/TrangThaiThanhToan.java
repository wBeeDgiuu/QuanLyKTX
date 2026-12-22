package com.example.QuanLyKTX.payment.entity;

public enum TrangThaiThanhToan {
    CHO_XAC_NHAN("Chờ xác nhận", "badge-warning"),
    THANH_CONG("Thành công", "badge-success"),
    THAT_BAI("Bị từ chối", "badge-danger");

    private final String nhan;
    private final String badgeClass;

    TrangThaiThanhToan(String nhan, String badgeClass) {
        this.nhan = nhan;
        this.badgeClass = badgeClass;
    }

    public String getNhan() { return nhan; }
    public String getBadgeClass() { return badgeClass; }
}
