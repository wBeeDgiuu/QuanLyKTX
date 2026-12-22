package com.example.QuanLyKTX.common;

/** Một mục trong sidebar. icon là id của biểu tượng trong fragments/icons.html. */
public class MenuItem {

    private final String label;
    private final String url;
    private final String icon;
    private final boolean active;
    private final String description;
    private final long badge;

    public MenuItem(String label, String url, String icon, boolean active, String description) {
        this(label, url, icon, active, description, 0);
    }

    public MenuItem(String label, String url, String icon, boolean active, String description, long badge) {
        this.label = label;
        this.url = url;
        this.icon = icon;
        this.active = active;
        this.description = description;
        this.badge = badge;
    }

    public String getLabel() { return label; }
    public String getUrl() { return url; }
    public String getIcon() { return icon; }
    public boolean isActive() { return active; }
    /** Mô tả ngắn chức năng (theo vai trò), hiện ở lối tắt trang chủ. */
    public String getDescription() { return description; }
    /** Số việc đang chờ người dùng xử lý ở mục này (0 = không hiện số trên sidebar). */
    public long getBadge() { return badge; }
    /** Chuỗi hiển thị trên huy hiệu: tối đa "99+". */
    public String getBadgeText() { return badge > 99 ? "99+" : String.valueOf(badge); }
}
