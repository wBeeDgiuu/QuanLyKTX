package com.example.QuanLyKTX.payment.service;

// Lỗi vi phạm quy tắc nghiệp vụ (hóa đơn trùng, hủy hóa đơn đã thanh toán...)
public class NghiepVuException extends RuntimeException {
    public NghiepVuException(String message) {
        super(message);
    }
}