package com.example.QuanLyKTX.payment.entity;

public enum TrangThaiHoaDon {
    CHUA_THANH_TOAN("Chưa thanh toán", "badge-warning"),
    MOT_PHAN("Thanh toán một phần", "badge-info"),
    DA_THANH_TOAN("Đã thanh toán", "badge-success"),
    QUA_HAN("Quá hạn", "badge-danger"),
    DA_HUY("Đã hủy", "badge-muted");

    private final String nhan;
    private final String badgeClass;

    TrangThaiHoaDon(String nhan, String badgeClass) {
        this.nhan = nhan;
        this.badgeClass = badgeClass;
    }

    public String getNhan() { return nhan; }
    public String getBadgeClass() { return badgeClass; }
}
