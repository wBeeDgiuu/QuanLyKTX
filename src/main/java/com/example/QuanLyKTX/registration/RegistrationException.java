package com.example.QuanLyKTX.registration;

/** Lỗi nghiệp vụ của chức năng đăng ký KTX (thông điệp hiển thị thẳng cho người dùng). */
public class RegistrationException extends RuntimeException {
    public RegistrationException(String message) {
        super(message);
    }
}
