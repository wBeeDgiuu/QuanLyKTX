package com.example.QuanLyKTX.common;


public record StudentAccess(boolean daDangKy, boolean coHopDongHieuLuc) {

    public static final String REQUEST_ATTRIBUTE = "studentAccess";

    /** Sinh viên chưa đăng ký chỉ được vào: Đăng ký KTX và Tài khoản. */
    public static boolean laTrangChoPhepKhiChuaDangKy(String path) {
        return path.equals("/registration") || path.startsWith("/registration/")
                || path.equals("/account") || path.startsWith("/account/");
    }
}