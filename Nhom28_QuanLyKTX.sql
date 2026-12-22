-- =====================================================================
-- HỆ THỐNG QUẢN LÝ KÝ TÚC XÁ - NHÓM 28 (MySQL 8.0.16+, utf8mb4)
-- Phiên bản làm lại: toàn bộ nghiệp vụ nằm trong CSDL.
--
--  * Bảng TaiKhoan đã đổi thành NhanVien (4 vai trò nhân viên).
--    Tài khoản đăng nhập của sinh viên nằm ngay trong bảng SinhVien.
--  * Bảng quan hệ nhiều-nhiều dùng khóa chính ghép từ 2 mã của 2 bảng:
--        PhanBoPhong    PK (MaPhong, MaSinhVien)
--        PhanCongBaoTri PK (MaPhanAnh, MaNhanVienBaoTri)
--  * Nghiệp vụ nằm ở:
--        - TRIGGER   : ràng buộc toàn vẹn + dữ liệu suy ra (sĩ số phòng, tổng tiền, trạng thái hóa đơn...)
--        - FUNCTION  : các phép kiểm tra / tính toán dùng chung
--        - PROCEDURE : từng thao tác nghiệp vụ (kiểm tra quyền, kiểm tra điều kiện, đổi trạng thái, ghi lịch sử)
--        - VIEW      : danh sách, thống kê, báo cáo
--  * Mọi lỗi nghiệp vụ được báo bằng SIGNAL SQLSTATE '45000' kèm nội dung tiếng Việt.
--  * Procedure "công khai" tự quản lý transaction (START TRANSACTION ... COMMIT, lỗi thì ROLLBACK).
--    Procedure nội bộ (sp_..._NoiBo) KHÔNG mở transaction, chỉ được gọi từ procedure công khai.
--  * Mật khẩu: ứng dụng băm BCrypt rồi truyền vào; dữ liệu mẫu dùng '123' thô để thử nghiệm
--    (AppPasswordEncoder vẫn cho đăng nhập bằng mật khẩu thô).
--  * Dữ liệu mẫu tính theo năm học 2026-2027, mốc "hôm nay" 15/11/2026.
--
-- Thứ tự file: schema -> function -> trigger -> procedure -> view -> dữ liệu mẫu -> event.
-- Chạy bằng MySQL Workbench / DBeaver / mysql client (file dùng DELIMITER $$).
-- =====================================================================
DROP DATABASE IF EXISTS QuanLyKyTucXa;
CREATE DATABASE QuanLyKyTucXa
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE QuanLyKyTucXa;


-- =====================================================================
-- PHẦN 1. NHÂN VIÊN - SINH VIÊN
-- =====================================================================
-- Vai trò của NHÂN VIÊN (sinh viên không cần vai trò: có bảng riêng, đăng nhập bằng SinhVien)
CREATE TABLE VaiTro (
    MaVaiTro  INT AUTO_INCREMENT PRIMARY KEY,
    TenVaiTro VARCHAR(50) NOT NULL UNIQUE,
    MoTa      VARCHAR(255)
);

-- Bảng NhanVien thay cho bảng TaiKhoan cũ
CREATE TABLE NhanVien (
    MaNhanVien  INT AUTO_INCREMENT PRIMARY KEY,
    TenDangNhap VARCHAR(50)  NOT NULL UNIQUE,
    MatKhau     VARCHAR(255) NOT NULL,
    HoTen       VARCHAR(100) NULL,
    Email       VARCHAR(100) NULL,
    SoDienThoai VARCHAR(15)  NULL,
    MaVaiTro    INT NOT NULL,
    TrangThai   ENUM('HOAT_DONG', 'KHOA') NOT NULL DEFAULT 'HOAT_DONG',
    CONSTRAINT FK_NhanVien_VaiTro FOREIGN KEY (MaVaiTro) REFERENCES VaiTro(MaVaiTro)
);

CREATE TABLE SinhVien (
    MaSinhVien        INT AUTO_INCREMENT PRIMARY KEY,
    TenDangNhap       VARCHAR(50)  NOT NULL UNIQUE,
    MatKhau           VARCHAR(255) NOT NULL,
    TrangThaiTaiKhoan ENUM('HOAT_DONG', 'KHOA') NOT NULL DEFAULT 'HOAT_DONG',
    MaSoSinhVien      VARCHAR(20)  NOT NULL UNIQUE,
    HoTen             VARCHAR(100) NOT NULL,
    GioiTinh          ENUM('NAM', 'NU', 'KHAC'),
    NgaySinh          DATE,
    Email             VARCHAR(100),
    SoDienThoai       VARCHAR(15),
    DiaChi            VARCHAR(255),
    Lop               VARCHAR(50),
    Khoa              VARCHAR(100)
);


-- =====================================================================
-- PHẦN 2. QUẢN LÝ PHÒNG
-- =====================================================================
CREATE TABLE ToaNha (
    MaToaNha  VARCHAR(20) PRIMARY KEY,
    TenToaNha VARCHAR(100) NOT NULL,
    SoTang    INT NOT NULL,
    LoaiToa   VARCHAR(50),
    CONSTRAINT CK_ToaNha_SoTang CHECK (SoTang > 0)
);

CREATE TABLE LoaiPhong (
    MaLoaiPhong VARCHAR(20) PRIMARY KEY,
    TenLoai     VARCHAR(100) NOT NULL,
    SucChua     INT NOT NULL,
    GiaCoBan    DECIMAL(18,2) NOT NULL,
    CONSTRAINT CK_LoaiPhong_SucChua  CHECK (SucChua > 0),
    CONSTRAINT CK_LoaiPhong_GiaCoBan CHECK (GiaCoBan >= 0)
);

-- SoNguoiHienTai và TrangThai (Trống / Còn chỗ / Đã đầy) do trigger của PhanBoPhong tự cập nhật.
-- Ba trạng thái 'Đang sửa chữa' / 'Bảo trì' / 'Ngừng sử dụng' do nhân viên đặt tay và được giữ nguyên.
CREATE TABLE Phong (
    MaPhong        VARCHAR(20) PRIMARY KEY,
    TenPhong       VARCHAR(50) NOT NULL,
    MaToaNha       VARCHAR(20) NOT NULL,
    MaLoaiPhong    VARCHAR(20) NOT NULL,
    SucChua        INT NOT NULL,
    SoNguoiHienTai INT NOT NULL DEFAULT 0,
    TrangThai      VARCHAR(50) NOT NULL DEFAULT 'Trống',
    CONSTRAINT FK_Phong_ToaNha    FOREIGN KEY (MaToaNha)    REFERENCES ToaNha(MaToaNha),
    CONSTRAINT FK_Phong_LoaiPhong FOREIGN KEY (MaLoaiPhong) REFERENCES LoaiPhong(MaLoaiPhong),
    CONSTRAINT CK_Phong_SucChua   CHECK (SucChua > 0),
    CONSTRAINT CK_Phong_SoNguoi   CHECK (SoNguoiHienTai >= 0 AND SoNguoiHienTai <= SucChua),
    CONSTRAINT CK_Phong_TrangThai CHECK (TrangThai IN
        ('Trống','Còn chỗ','Đã đầy','Đang sửa chữa','Bảo trì','Ngừng sử dụng'))
);

-- Quan hệ nhiều-nhiều Phong <-> SinhVien: khóa chính ghép (MaPhong, MaSinhVien).
-- Sinh viên quay lại đúng phòng cũ thì mở lại dòng đó (NgayVao mới, NgayRa = NULL); các lần ở trước
-- được lưu trong NhatKyXuLy (Loai = 'PHONG').
CREATE TABLE PhanBoPhong (
    MaPhong    VARCHAR(20) NOT NULL,
    MaSinhVien INT  NOT NULL,
    NgayVao    DATE NOT NULL,
    NgayRa     DATE NULL,
    TrangThai  VARCHAR(50) NOT NULL DEFAULT 'Đang lưu trú',
    PRIMARY KEY (MaPhong, MaSinhVien),
    CONSTRAINT FK_PhanBoPhong_Phong    FOREIGN KEY (MaPhong)    REFERENCES Phong(MaPhong),
    CONSTRAINT FK_PhanBoPhong_SinhVien FOREIGN KEY (MaSinhVien) REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT CK_PhanBoPhong_TrangThai CHECK (
        (TrangThai = 'Đang lưu trú' AND NgayRa IS NULL) OR
        (TrangThai = 'Đã trả phòng' AND NgayRa IS NOT NULL AND NgayRa >= NgayVao)),
    INDEX IX_PhanBoPhong_SinhVien (MaSinhVien, TrangThai)
);


-- =====================================================================
-- PHẦN 3. ĐƠN ĐĂNG KÝ KTX
-- TrangThai đơn: CHO_KIEM_TRA, DA_TIEP_NHAN, CAN_BO_SUNG, CHO_DUYET,
--                DA_DUYET, TU_CHOI, DA_BO_TRI, DA_HUY
-- =====================================================================
CREATE TABLE DonDangKy (
    MaDon       INT AUTO_INCREMENT PRIMARY KEY,
    MaSinhVien  INT NOT NULL,
    NgayBatDau  DATE NOT NULL,
    NgayKetThuc DATE NOT NULL,
    MaLoaiPhong VARCHAR(20) NULL,
    MaToaNha    VARCHAR(20) NULL,
    NguyenVong  VARCHAR(500) NULL,
    TrangThai   VARCHAR(30) NOT NULL DEFAULT 'CHO_KIEM_TRA',
    GhiChuXuLy  VARCHAR(500) NULL,
    NgayGui     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    NgayCapNhat DATETIME NULL,
    CONSTRAINT FK_DonDangKy_SinhVien  FOREIGN KEY (MaSinhVien)  REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT FK_DonDangKy_LoaiPhong FOREIGN KEY (MaLoaiPhong) REFERENCES LoaiPhong(MaLoaiPhong),
    CONSTRAINT FK_DonDangKy_ToaNha    FOREIGN KEY (MaToaNha)    REFERENCES ToaNha(MaToaNha),
    CONSTRAINT CK_DonDangKy_ThoiGian  CHECK (NgayKetThuc > NgayBatDau),
    CONSTRAINT CK_DonDangKy_TrangThai CHECK (TrangThai IN
        ('CHO_KIEM_TRA','DA_TIEP_NHAN','CAN_BO_SUNG','CHO_DUYET','DA_DUYET','TU_CHOI','DA_BO_TRI','DA_HUY')),
    INDEX IX_DonDangKy_SinhVien (MaSinhVien, TrangThai),
    INDEX IX_DonDangKy_TrangThai (TrangThai)
);

CREATE TABLE LichSuDangKy (
    MaLichSu   INT AUTO_INCREMENT PRIMARY KEY,
    MaDon      INT NOT NULL,
    TrangThai  VARCHAR(30)  NOT NULL,
    HanhDong   VARCHAR(100) NOT NULL,
    NguoiXuLy  VARCHAR(100) NULL,
    GhiChu     VARCHAR(500) NULL,
    ThoiGian   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT FK_LichSuDangKy_Don FOREIGN KEY (MaDon) REFERENCES DonDangKy(MaDon)
);


-- =====================================================================
-- PHẦN 4. QUẢN LÝ HỢP ĐỒNG
-- =====================================================================
CREATE TABLE HopDong (
    MaHopDong   INT AUTO_INCREMENT PRIMARY KEY,
    MaSinhVien  INT NOT NULL,
    MaPhong     VARCHAR(20) NOT NULL,
    NgayBatDau  DATE NOT NULL,
    NgayKetThuc DATE NOT NULL,
    GiaThue     DECIMAL(18,2) NOT NULL,
    -- 'Chờ sinh viên xác nhận' -> 'Sinh viên đã đồng ý' -> 'Chờ duyệt' -> 'Hiệu lực'
    -- (hoặc Gia hạn / Sắp hết hạn / Đã hết hạn / Đã hủy / 'Sinh viên đề nghị sửa' / 'Ban quản lý từ chối')
    TrangThai   VARCHAR(50) NOT NULL DEFAULT 'Chờ sinh viên xác nhận',
    NgayLap     DATE NULL,
    NguoiLap    VARCHAR(50) NULL,
    LyDo        VARCHAR(500) NULL,
    DeXuatNgayBatDau  DATE NULL,
    DeXuatNgayKetThuc DATE NULL,
    CONSTRAINT FK_HopDong_SinhVien FOREIGN KEY (MaSinhVien) REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT FK_HopDong_Phong    FOREIGN KEY (MaPhong)    REFERENCES Phong(MaPhong),
    CONSTRAINT CK_HopDong_ThoiGian CHECK (NgayKetThuc > NgayBatDau),
    CONSTRAINT CK_HopDong_GiaThue  CHECK (GiaThue > 0),
    CONSTRAINT CK_HopDong_TrangThai CHECK (TrangThai IN
        ('Chờ sinh viên xác nhận','Sinh viên đã đồng ý','Sinh viên đề nghị sửa','Chờ duyệt','Hiệu lực','Gia hạn',
         'Sắp hết hạn','Đã hết hạn','Đã hủy','Sinh viên từ chối','Ban quản lý từ chối')),
    INDEX IX_HopDong_SinhVien (MaSinhVien, TrangThai)
);

-- Yêu cầu gia hạn / hủy / chuyển phòng của sinh viên (Ban quản lý duyệt)
CREATE TABLE YeuCauHopDong (
    MaYeuCau      INT AUTO_INCREMENT PRIMARY KEY,
    MaHopDong     INT NOT NULL,
    MaSinhVien    INT NOT NULL,
    Loai          VARCHAR(20)  NOT NULL,       -- GIA_HAN / HUY / CHUYEN_PHONG
    LyDo          VARCHAR(500) NOT NULL,
    SoThangGiaHan INT NULL,
    MaPhongMoi    VARCHAR(20) NULL,
    TrangThai     VARCHAR(20)  NOT NULL DEFAULT 'CHO_DUYET',   -- CHO_DUYET / DA_DUYET / TU_CHOI
    NgayGui       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    NguoiDuyet    VARCHAR(50)  NULL,
    NgayDuyet     DATETIME     NULL,
    GhiChuDuyet   VARCHAR(500) NULL,
    CONSTRAINT FK_YeuCau_HopDong  FOREIGN KEY (MaHopDong)  REFERENCES HopDong(MaHopDong),
    CONSTRAINT FK_YeuCau_SinhVien FOREIGN KEY (MaSinhVien) REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT FK_YeuCau_PhongMoi FOREIGN KEY (MaPhongMoi) REFERENCES Phong(MaPhong),
    CONSTRAINT CK_YeuCau_Loai      CHECK (Loai IN ('GIA_HAN','HUY','CHUYEN_PHONG')),
    CONSTRAINT CK_YeuCau_TrangThai CHECK (TrangThai IN ('CHO_DUYET','DA_DUYET','TU_CHOI')),
    CONSTRAINT CK_YeuCau_SoThang   CHECK (SoThangGiaHan IS NULL OR SoThangGiaHan BETWEEN 1 AND 12),
    INDEX IX_YeuCau_HopDong (MaHopDong, TrangThai)
);

-- Nhật ký xử lý chung (hợp đồng, yêu cầu hợp đồng, trả / chuyển phòng) - hiện ở "Lịch sử xử lý"
-- Xóa hợp đồng nháp thì nhật ký được giữ lại (MaHopDong chuyển thành NULL).
CREATE TABLE NhatKyXuLy (
    MaNhatKy    INT AUTO_INCREMENT PRIMARY KEY,
    Loai        VARCHAR(20)  NOT NULL,         -- HOP_DONG / YEU_CAU / PHONG
    MaSinhVien  INT          NOT NULL,
    MaHopDong   INT          NULL,
    HanhDong    VARCHAR(150) NOT NULL,
    TrangThai   VARCHAR(60)  NULL,
    Mau         VARCHAR(20)  NULL,             -- info / success / danger / warning / primary / muted
    NguoiXuLy   VARCHAR(100) NULL,
    GhiChu      VARCHAR(500) NULL,
    ThoiGian    DATETIME(6)  NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    CONSTRAINT FK_NhatKy_SinhVien FOREIGN KEY (MaSinhVien) REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT FK_NhatKy_HopDong  FOREIGN KEY (MaHopDong)  REFERENCES HopDong(MaHopDong) ON DELETE SET NULL,
    CONSTRAINT CK_NhatKy_Loai CHECK (Loai IN ('HOP_DONG','YEU_CAU','PHONG')),
    INDEX IX_NhatKyXuLy_SinhVien (MaSinhVien, ThoiGian)
);


-- =====================================================================
-- PHẦN 5. THU PHÍ - THANH TOÁN
-- =====================================================================
-- TongTien do trigger của ChiTietHoaDon tự cộng; TrangThai do trigger của ThanhToan tự cập nhật.
CREATE TABLE HoaDon (
    MaHoaDon     INT AUTO_INCREMENT PRIMARY KEY,
    MaSinhVien   INT NOT NULL,
    MaHopDong    INT NULL,
    KyThu        VARCHAR(7) NOT NULL,               -- dạng YYYY-MM
    NgayLap      DATE NOT NULL,
    HanThanhToan DATE NOT NULL,
    TongTien     DECIMAL(12,2) NOT NULL DEFAULT 0,
    TrangThai    VARCHAR(20) NOT NULL DEFAULT 'CHUA_THANH_TOAN',
    GhiChu       VARCHAR(255) NULL,
    CONSTRAINT FK_HoaDon_SinhVien FOREIGN KEY (MaSinhVien) REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT FK_HoaDon_HopDong  FOREIGN KEY (MaHopDong)  REFERENCES HopDong(MaHopDong),
    CONSTRAINT UQ_HoaDon_SinhVien_Ky UNIQUE (MaSinhVien, KyThu),
    CONSTRAINT CK_HoaDon_TongTien CHECK (TongTien >= 0),
    CONSTRAINT CK_HoaDon_KyThu CHECK (KyThu REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])$'),
    CONSTRAINT CK_HoaDon_TrangThai CHECK (TrangThai IN
        ('CHUA_THANH_TOAN','MOT_PHAN','DA_THANH_TOAN','QUA_HAN','DA_HUY')),
    INDEX IX_HoaDon_KyThu (KyThu, TrangThai)
);

CREATE TABLE ChiTietHoaDon (
    MaChiTiet INT AUTO_INCREMENT PRIMARY KEY,
    MaHoaDon  INT NOT NULL,
    LoaiKhoan VARCHAR(20) NOT NULL,
    MoTa      VARCHAR(255) NULL,
    SoLuong   DECIMAL(10,2) NOT NULL DEFAULT 1,
    DonGia    DECIMAL(12,2) NOT NULL,
    ThanhTien DECIMAL(12,2) NOT NULL DEFAULT 0,      -- = SoLuong * DonGia (trigger tự tính)
    CONSTRAINT FK_ChiTietHoaDon_HoaDon FOREIGN KEY (MaHoaDon) REFERENCES HoaDon(MaHoaDon),
    CONSTRAINT CK_ChiTietHoaDon_SoLuong CHECK (SoLuong > 0),
    CONSTRAINT CK_ChiTietHoaDon_DonGia  CHECK (DonGia >= 0),
    CONSTRAINT CK_ChiTietHoaDon_LoaiKhoan CHECK (LoaiKhoan IN ('PHONG','DIEN','NUOC','WIFI','BAO_TRI','VI_PHAM','KHAC'))
);

CREATE TABLE ThanhToan (
    MaThanhToan   INT AUTO_INCREMENT PRIMARY KEY,
    MaHoaDon      INT NOT NULL,
    SoTien        DECIMAL(12,2) NOT NULL,
    PhuongThuc    VARCHAR(20) NOT NULL,
    NgayThanhToan DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    TrangThai     VARCHAR(20) NOT NULL DEFAULT 'CHO_XAC_NHAN',
    NguoiXacNhan  INT NULL,
    CONSTRAINT FK_ThanhToan_HoaDon     FOREIGN KEY (MaHoaDon)     REFERENCES HoaDon(MaHoaDon),
    CONSTRAINT FK_ThanhToan_NhanVien   FOREIGN KEY (NguoiXacNhan) REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT CK_ThanhToan_SoTien     CHECK (SoTien > 0),
    CONSTRAINT CK_ThanhToan_PhuongThuc CHECK (PhuongThuc IN ('TIEN_MAT','CHUYEN_KHOAN')),
    CONSTRAINT CK_ThanhToan_TrangThai  CHECK (TrangThai IN ('CHO_XAC_NHAN','THANH_CONG','THAT_BAI')),
    INDEX IX_ThanhToan_HoaDon (MaHoaDon, TrangThai)
);

CREATE TABLE BienLai (
    MaBienLai   INT AUTO_INCREMENT PRIMARY KEY,
    MaThanhToan INT NOT NULL,
    MaHoaDon    INT NOT NULL,
    NgayLap     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    SoTien      DECIMAL(12,2) NOT NULL,
    CONSTRAINT UQ_BienLai_ThanhToan UNIQUE (MaThanhToan),
    CONSTRAINT FK_BienLai_ThanhToan FOREIGN KEY (MaThanhToan) REFERENCES ThanhToan(MaThanhToan),
    CONSTRAINT FK_BienLai_HoaDon    FOREIGN KEY (MaHoaDon)    REFERENCES HoaDon(MaHoaDon),
    CONSTRAINT CK_BienLai_SoTien    CHECK (SoTien > 0)
);


-- =====================================================================
-- PHẦN 6. PHẢN ÁNH - BẢO TRÌ - VI PHẠM
-- =====================================================================
CREATE TABLE PhanAnhBaoTri (
    MaPhanAnh     INT AUTO_INCREMENT PRIMARY KEY,
    MaSinhVien    INT NOT NULL,
    MaPhong       VARCHAR(20) NOT NULL,
    TenThietBi    VARCHAR(100),
    TieuDe        VARCHAR(200) NOT NULL,
    MoTa          TEXT NOT NULL,
    ThoiDiemXayRa DATETIME,
    NgayGui       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    MucDo         VARCHAR(20) NOT NULL,
    TrangThai     VARCHAR(30) NOT NULL DEFAULT 'MOI_GUI',
    NguoiTiepNhan INT NULL,
    LyDoTuChoi    VARCHAR(500) NULL,
    CONSTRAINT FK_PhanAnh_SinhVien FOREIGN KEY (MaSinhVien)    REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT FK_PhanAnh_Phong    FOREIGN KEY (MaPhong)       REFERENCES Phong(MaPhong),
    CONSTRAINT FK_PhanAnh_NhanVien FOREIGN KEY (NguoiTiepNhan) REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT CK_PhanAnh_MucDo CHECK (MucDo IN ('THAP','TRUNG_BINH','CAO','KHAN_CAP')),
    CONSTRAINT CK_PhanAnh_TrangThai CHECK (TrangThai IN
        ('MOI_GUI','DANG_TIEP_NHAN','DA_PHAN_CONG','DANG_XU_LY','CHO_NGHIEM_THU','HOAN_TAT','TU_CHOI')),
    INDEX IX_PhanAnh_SinhVien (MaSinhVien, TrangThai)
);

CREATE TABLE AnhPhanAnh (
    MaAnh       INT AUTO_INCREMENT PRIMARY KEY,
    MaPhanAnh   INT NOT NULL,
    DuongDanAnh VARCHAR(255) NOT NULL,
    NgayTai     DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT FK_AnhPhanAnh_PhanAnh FOREIGN KEY (MaPhanAnh) REFERENCES PhanAnhBaoTri(MaPhanAnh)
);

-- Quan hệ nhiều-nhiều PhanAnhBaoTri <-> NhanVien (nhân viên bảo trì): khóa chính ghép.
-- Một phản ánh có thể được giao lại cho nhân viên khác; người phụ trách hiện tại là dòng có NgayPhanCong mới nhất.
-- TongChiPhi / TrangThaiDuyet do trigger của VatTuBaoTri tự cập nhật.
CREATE TABLE PhanCongBaoTri (
    MaPhanAnh        INT NOT NULL,
    MaNhanVienBaoTri INT NOT NULL,
    NguoiPhanCong    INT NOT NULL,
    NgayPhanCong     DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    HanXuLy          DATETIME NULL,
    KetQuaKiemTra    TEXT NULL,
    NoiDungSuaChua   TEXT NULL,
    NgayHoanThanh    DATETIME NULL,
    TongChiPhi       DECIMAL(12,2) NOT NULL DEFAULT 0,
    TrangThaiDuyet   VARCHAR(20) NOT NULL DEFAULT 'KHONG_CAN',
    NguoiDuyet       INT NULL,
    NgayDuyet        DATETIME NULL,
    GhiChuDuyet      VARCHAR(500) NULL,
    MaHoaDon         INT NULL,
    PRIMARY KEY (MaPhanAnh, MaNhanVienBaoTri),
    CONSTRAINT FK_PhanCong_PhanAnh       FOREIGN KEY (MaPhanAnh)        REFERENCES PhanAnhBaoTri(MaPhanAnh),
    CONSTRAINT FK_PhanCong_NhanVien      FOREIGN KEY (MaNhanVienBaoTri) REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT FK_PhanCong_NguoiPhanCong FOREIGN KEY (NguoiPhanCong)    REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT FK_PhanCong_NguoiDuyet    FOREIGN KEY (NguoiDuyet)       REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT FK_PhanCong_HoaDon        FOREIGN KEY (MaHoaDon)         REFERENCES HoaDon(MaHoaDon),
    CONSTRAINT CK_PhanCong_TongChiPhi CHECK (TongChiPhi >= 0),
    CONSTRAINT CK_PhanCong_TrangThaiDuyet CHECK (TrangThaiDuyet IN ('KHONG_CAN','CHO_DUYET','DA_DUYET','TU_CHOI')),
    INDEX IX_PhanCong_NhanVien (MaNhanVienBaoTri)
);

CREATE TABLE VatTuBaoTri (
    MaVatTu          INT AUTO_INCREMENT PRIMARY KEY,
    MaPhanAnh        INT NOT NULL,
    MaNhanVienBaoTri INT NOT NULL,
    TenVatTu         VARCHAR(150) NOT NULL,
    SoLuong          INT NOT NULL DEFAULT 1,
    DonGia           DECIMAL(12,2) NOT NULL,
    ThanhTien        DECIMAL(12,2) NOT NULL DEFAULT 0,   -- = SoLuong * DonGia (trigger tự tính)
    CONSTRAINT FK_VatTu_PhanCong FOREIGN KEY (MaPhanAnh, MaNhanVienBaoTri)
        REFERENCES PhanCongBaoTri(MaPhanAnh, MaNhanVienBaoTri),
    CONSTRAINT CK_VatTu_SoLuong CHECK (SoLuong BETWEEN 1 AND 10000),
    CONSTRAINT CK_VatTu_DonGia  CHECK (DonGia > 0)
);

-- Người thực hiện là nhân viên (NguoiThucHien) HOẶC sinh viên (SinhVienThucHien), đúng một trong hai.
CREATE TABLE LichSuBaoTri (
    MaLichSu         INT AUTO_INCREMENT PRIMARY KEY,
    MaPhanAnh        INT NOT NULL,
    MaNhanVienBaoTri INT NULL,                -- dòng phân công liên quan (nếu có)
    TrangThaiCu      VARCHAR(30),
    TrangThaiMoi     VARCHAR(30) NOT NULL,
    NoiDung          VARCHAR(500),
    NguoiThucHien    INT NULL,
    SinhVienThucHien INT NULL,
    ThoiGian         DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT FK_LichSu_PhanAnh  FOREIGN KEY (MaPhanAnh)     REFERENCES PhanAnhBaoTri(MaPhanAnh),
    CONSTRAINT FK_LichSu_PhanCong FOREIGN KEY (MaPhanAnh, MaNhanVienBaoTri)
        REFERENCES PhanCongBaoTri(MaPhanAnh, MaNhanVienBaoTri),
    CONSTRAINT FK_LichSu_NhanVien FOREIGN KEY (NguoiThucHien)    REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT FK_LichSu_SinhVien FOREIGN KEY (SinhVienThucHien) REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT CK_LichSu_NguoiThucHien CHECK ((NguoiThucHien IS NULL) <> (SinhVienThucHien IS NULL))
);

CREATE TABLE BienBanViPham (
    MaBienBan      INT AUTO_INCREMENT PRIMARY KEY,
    MaSinhVien     INT NOT NULL,
    MaPhong        VARCHAR(20),
    NguoiLap       INT NOT NULL,
    ThoiGianViPham DATETIME NOT NULL,
    DiaDiem        VARCHAR(200) NOT NULL,
    NoiDung        TEXT NOT NULL,
    MucDo          VARCHAR(20) NOT NULL,
    TrangThai      VARCHAR(30) NOT NULL DEFAULT 'MOI_LAP',
    NgayLap        DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT FK_BienBan_SinhVien FOREIGN KEY (MaSinhVien) REFERENCES SinhVien(MaSinhVien),
    CONSTRAINT FK_BienBan_Phong    FOREIGN KEY (MaPhong)    REFERENCES Phong(MaPhong),
    CONSTRAINT FK_BienBan_NhanVien FOREIGN KEY (NguoiLap)   REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT CK_BienBan_MucDo CHECK (MucDo IN ('NHE','TRUNG_BINH','NGHIEM_TRONG')),
    CONSTRAINT CK_BienBan_TrangThai CHECK (TrangThai IN ('MOI_LAP','CHO_XEM_XET','DA_XU_LY'))
);

CREATE TABLE XuLyViPham (
    MaXuLy         INT AUTO_INCREMENT PRIMARY KEY,
    MaBienBan      INT NOT NULL UNIQUE,
    NguoiQuyetDinh INT NOT NULL,
    HinhThucXuLy   VARCHAR(100) NOT NULL,
    SoTienPhat     DECIMAL(12,2),
    MaHoaDon       INT,
    NgayQuyetDinh  DATETIME DEFAULT CURRENT_TIMESTAMP,
    GhiChu         VARCHAR(500),
    CONSTRAINT FK_XuLy_BienBan  FOREIGN KEY (MaBienBan)      REFERENCES BienBanViPham(MaBienBan),
    CONSTRAINT FK_XuLy_NhanVien FOREIGN KEY (NguoiQuyetDinh) REFERENCES NhanVien(MaNhanVien),
    CONSTRAINT FK_XuLy_HoaDon   FOREIGN KEY (MaHoaDon)       REFERENCES HoaDon(MaHoaDon),
    CONSTRAINT CK_XuLy_SoTienPhat CHECK (SoTienPhat IS NULL OR SoTienPhat > 0)
);


-- =====================================================================
-- PHẦN 7. HÀM DÙNG CHUNG (FUNCTION)
-- =====================================================================
DELIMITER $$

-- ---------- Nhóm trạng thái (thay cho các List.of(...) trong code Java) ----------
-- Hợp đồng đang có hiệu lực: sinh viên mới được gia hạn / hủy / chuyển phòng, được lập hóa đơn
CREATE FUNCTION fn_HopDongDangHieuLuc(p_TrangThai VARCHAR(50)) RETURNS TINYINT(1)
    DETERMINISTIC NO SQL
BEGIN
    RETURN p_TrangThai IN ('Hiệu lực', 'Gia hạn', 'Sắp hết hạn');
END$$

-- Hợp đồng còn "mở": đang chờ ký hoặc đang hiệu lực -> chưa thể lập hợp đồng mới
CREATE FUNCTION fn_HopDongDangMo(p_TrangThai VARCHAR(50)) RETURNS TINYINT(1)
    DETERMINISTIC NO SQL
BEGIN
    RETURN p_TrangThai IN ('Chờ sinh viên xác nhận', 'Sinh viên đã đồng ý', 'Sinh viên đề nghị sửa',
                           'Sinh viên từ chối', 'Ban quản lý từ chối', 'Chờ duyệt',
                           'Hiệu lực', 'Gia hạn', 'Sắp hết hạn');
END$$

-- Hợp đồng đang chờ nhân viên quản lý xử lý (lập chính thức hoặc sửa lại)
CREATE FUNCTION fn_HopDongChoNhanVien(p_TrangThai VARCHAR(50)) RETURNS TINYINT(1)
    DETERMINISTIC NO SQL
BEGIN
    RETURN p_TrangThai IN ('Sinh viên đã đồng ý', 'Sinh viên đề nghị sửa', 'Sinh viên từ chối', 'Ban quản lý từ chối');
END$$

-- Nhân viên chỉ được sửa hợp đồng khi hai bên chưa đồng ý
CREATE FUNCTION fn_HopDongChoPhepSua(p_TrangThai VARCHAR(50)) RETURNS TINYINT(1)
    DETERMINISTIC NO SQL
BEGIN
    RETURN p_TrangThai IN ('Chờ sinh viên xác nhận', 'Sinh viên đề nghị sửa', 'Sinh viên từ chối', 'Ban quản lý từ chối');
END$$

-- Được xóa hợp đồng chưa có hiệu lực (kể cả khi sinh viên đã đồng ý nhưng chưa lập chính thức)
CREATE FUNCTION fn_HopDongChoPhepXoa(p_TrangThai VARCHAR(50)) RETURNS TINYINT(1)
    DETERMINISTIC NO SQL
BEGIN
    RETURN fn_HopDongChoPhepSua(p_TrangThai) OR p_TrangThai = 'Sinh viên đã đồng ý';
END$$

-- Đơn đăng ký đang xử lý: sinh viên chưa được gửi thêm hồ sơ mới
CREATE FUNCTION fn_DonDangXuLy(p_TrangThai VARCHAR(30)) RETURNS TINYINT(1)
    DETERMINISTIC NO SQL
BEGIN
    RETURN p_TrangThai IN ('CHO_KIEM_TRA', 'DA_TIEP_NHAN', 'CAN_BO_SUNG', 'CHO_DUYET', 'DA_DUYET');
END$$

CREATE FUNCTION fn_NhanTrangThaiDon(p_TrangThai VARCHAR(30)) RETURNS VARCHAR(50)
    DETERMINISTIC NO SQL
BEGIN
    RETURN CASE p_TrangThai
        WHEN 'CHO_KIEM_TRA' THEN 'Chờ kiểm tra'
        WHEN 'DA_TIEP_NHAN' THEN 'Đã tiếp nhận'
        WHEN 'CAN_BO_SUNG'  THEN 'Cần bổ sung'
        WHEN 'CHO_DUYET'    THEN 'Chờ duyệt'
        WHEN 'DA_DUYET'     THEN 'Đã duyệt'
        WHEN 'TU_CHOI'      THEN 'Từ chối'
        WHEN 'DA_BO_TRI'    THEN 'Đã bố trí phòng'
        WHEN 'DA_HUY'       THEN 'Đã hủy'
        ELSE p_TrangThai END;
END$$

CREATE FUNCTION fn_NhanLoaiYeuCau(p_Loai VARCHAR(20)) RETURNS VARCHAR(50)
    DETERMINISTIC NO SQL
BEGIN
    RETURN CASE p_Loai
        WHEN 'GIA_HAN'      THEN 'Gia hạn hợp đồng'
        WHEN 'HUY'          THEN 'Hủy hợp đồng'
        WHEN 'CHUYEN_PHONG' THEN 'Chuyển phòng'
        ELSE p_Loai END;
END$$

-- ---------- Nhân viên / sinh viên ----------
-- Nhân viên (đang hoạt động) có đúng vai trò này không
CREATE FUNCTION fn_NhanVienCoVaiTro(p_MaNhanVien INT, p_TenVaiTro VARCHAR(50)) RETURNS TINYINT(1)
    READS SQL DATA
BEGIN
    DECLARE v_Dem INT DEFAULT 0;
    SELECT COUNT(*) INTO v_Dem
      FROM NhanVien n JOIN VaiTro v ON v.MaVaiTro = n.MaVaiTro
     WHERE n.MaNhanVien = p_MaNhanVien AND n.TrangThai = 'HOAT_DONG' AND v.TenVaiTro = p_TenVaiTro;
    RETURN v_Dem > 0;
END$$

CREATE FUNCTION fn_TenDangNhapNhanVien(p_MaNhanVien INT) RETURNS VARCHAR(50)
    READS SQL DATA
BEGIN
    DECLARE v_Ten VARCHAR(50);
    SELECT TenDangNhap INTO v_Ten FROM NhanVien WHERE MaNhanVien = p_MaNhanVien;
    RETURN v_Ten;
END$$

CREATE FUNCTION fn_TenDangNhapSinhVien(p_MaSinhVien INT) RETURNS VARCHAR(50)
    READS SQL DATA
BEGIN
    DECLARE v_Ten VARCHAR(50);
    SELECT TenDangNhap INTO v_Ten FROM SinhVien WHERE MaSinhVien = p_MaSinhVien;
    RETURN v_Ten;
END$$

CREATE FUNCTION fn_TenDangNhapDaTonTai(p_TenDangNhap VARCHAR(50)) RETURNS TINYINT(1)
    READS SQL DATA
BEGIN
    DECLARE v_Dem INT DEFAULT 0;
    SELECT (SELECT COUNT(*) FROM NhanVien WHERE TenDangNhap = p_TenDangNhap)
         + (SELECT COUNT(*) FROM SinhVien WHERE TenDangNhap = p_TenDangNhap) INTO v_Dem;
    RETURN v_Dem > 0;
END$$

-- ---------- Phòng ----------
-- Số người đang lưu trú thực tế trong phòng (đếm từ PhanBoPhong)
CREATE FUNCTION fn_SoNguoiDangO(p_MaPhong VARCHAR(20)) RETURNS INT
    READS SQL DATA
BEGIN
    DECLARE v_So INT DEFAULT 0;
    SELECT COUNT(*) INTO v_So FROM PhanBoPhong WHERE MaPhong = p_MaPhong AND TrangThai = 'Đang lưu trú';
    RETURN v_So;
END$$

-- Phòng còn nhận thêm người: tồn tại, chưa đầy, không sửa chữa / bảo trì / ngừng sử dụng
CREATE FUNCTION fn_PhongNhanDuocThem(p_MaPhong VARCHAR(20)) RETURNS TINYINT(1)
    READS SQL DATA
BEGIN
    DECLARE v_SucChua INT;
    DECLARE v_TrangThai VARCHAR(50);
    SELECT SucChua, TrangThai INTO v_SucChua, v_TrangThai FROM Phong WHERE MaPhong = p_MaPhong;
    IF v_SucChua IS NULL THEN
        RETURN 0;
    END IF;
    IF v_TrangThai IN ('Đang sửa chữa', 'Bảo trì', 'Ngừng sử dụng') THEN
        RETURN 0;
    END IF;
    RETURN fn_SoNguoiDangO(p_MaPhong) < v_SucChua;
END$$

-- Phòng sinh viên đang ở (NULL nếu chưa ở phòng nào)
CREATE FUNCTION fn_MaPhongDangO(p_MaSinhVien INT) RETURNS VARCHAR(20)
    READS SQL DATA
BEGIN
    DECLARE v_MaPhong VARCHAR(20);
    SELECT MaPhong INTO v_MaPhong FROM PhanBoPhong
     WHERE MaSinhVien = p_MaSinhVien AND TrangThai = 'Đang lưu trú'
     ORDER BY NgayVao DESC LIMIT 1;
    RETURN v_MaPhong;
END$$

-- Phòng này có phải phòng sinh viên đang ở không
CREATE FUNCTION fn_PhongThuocSinhVien(p_MaSinhVien INT, p_MaPhong VARCHAR(20)) RETURNS TINYINT(1)
    READS SQL DATA
BEGIN
    DECLARE v_Dem INT DEFAULT 0;
    SELECT COUNT(*) INTO v_Dem FROM PhanBoPhong
     WHERE MaSinhVien = p_MaSinhVien AND MaPhong = p_MaPhong AND TrangThai = 'Đang lưu trú' AND NgayRa IS NULL;
    RETURN v_Dem > 0;
END$$

-- ---------- Hợp đồng / đăng ký ----------
CREATE FUNCTION fn_SinhVienCoHopDongMo(p_MaSinhVien INT) RETURNS TINYINT(1)
    READS SQL DATA
BEGIN
    DECLARE v_Dem INT DEFAULT 0;
    SELECT COUNT(*) INTO v_Dem FROM HopDong
     WHERE MaSinhVien = p_MaSinhVien AND fn_HopDongDangMo(TrangThai);
    RETURN v_Dem > 0;
END$$

-- Mã hợp đồng đang hiệu lực mới nhất của sinh viên (NULL nếu không có)
CREATE FUNCTION fn_HopDongHieuLucCuaSinhVien(p_MaSinhVien INT) RETURNS INT
    READS SQL DATA
BEGIN
    DECLARE v_Ma INT;
    SELECT MaHopDong INTO v_Ma FROM HopDong
     WHERE MaSinhVien = p_MaSinhVien AND fn_HopDongDangHieuLuc(TrangThai)
     ORDER BY MaHopDong DESC LIMIT 1;
    RETURN v_Ma;
END$$

-- Lý do sinh viên chưa thể gửi hồ sơ đăng ký mới; NULL nếu được phép
CREATE FUNCTION fn_LyDoKhongDuocDangKy(p_MaSinhVien INT) RETURNS VARCHAR(255)
    READS SQL DATA
BEGIN
    DECLARE v_Dem INT DEFAULT 0;
    SELECT COUNT(*) INTO v_Dem FROM PhanBoPhong WHERE MaSinhVien = p_MaSinhVien AND TrangThai = 'Đang lưu trú';
    IF v_Dem > 0 THEN
        RETURN 'Bạn đang lưu trú tại ký túc xá nên không thể đăng ký mới. Hãy dùng mục "Yêu cầu hợp đồng" để đổi chỗ ở hoặc gia hạn.';
    END IF;
    SELECT COUNT(*) INTO v_Dem FROM DonDangKy WHERE MaSinhVien = p_MaSinhVien AND fn_DonDangXuLy(TrangThai);
    IF v_Dem > 0 THEN
        RETURN 'Bạn đang có một hồ sơ đăng ký chưa hoàn tất. Hãy chờ kết quả hoặc hủy hồ sơ cũ trước khi gửi hồ sơ mới.';
    END IF;
    RETURN NULL;
END$$

-- Tóm tắt nội dung hợp đồng để ghi vào lịch sử: "Phòng B201, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ"
CREATE FUNCTION fn_MoTaHopDong(p_MaHopDong INT) RETURNS VARCHAR(255)
    READS SQL DATA
BEGIN
    DECLARE v_Mota VARCHAR(255);
    SELECT CONCAT('Phòng ', MaPhong, ', ', DATE_FORMAT(NgayBatDau, '%d/%m/%Y'), ' → ',
                  DATE_FORMAT(NgayKetThuc, '%d/%m/%Y'), ', giá thuê ', FORMAT(GiaThue, 0, 'en_US'), ' đ')
      INTO v_Mota FROM HopDong WHERE MaHopDong = p_MaHopDong;
    RETURN v_Mota;
END$$

-- Tóm tắt yêu cầu hợp đồng: "Gia hạn thêm 6 tháng. Lý do: ..."
CREATE FUNCTION fn_MoTaYeuCau(p_MaYeuCau INT) RETURNS VARCHAR(600)
    READS SQL DATA
BEGIN
    DECLARE v_Loai VARCHAR(20);
    DECLARE v_LyDo VARCHAR(500);
    DECLARE v_SoThang INT;
    DECLARE v_PhongMoi VARCHAR(20);
    SELECT Loai, LyDo, SoThangGiaHan, MaPhongMoi INTO v_Loai, v_LyDo, v_SoThang, v_PhongMoi
      FROM YeuCauHopDong WHERE MaYeuCau = p_MaYeuCau;
    RETURN CONCAT(CASE v_Loai
                    WHEN 'GIA_HAN' THEN CONCAT('Gia hạn thêm ', v_SoThang, ' tháng')
                    WHEN 'CHUYEN_PHONG' THEN CONCAT('Chuyển đến phòng ', v_PhongMoi)
                    ELSE 'Hủy hợp đồng và trả phòng' END,
                  '. Lý do: ', v_LyDo);
END$$

-- ---------- Thu phí ----------
-- Tổng đã thu thành công của một hóa đơn
CREATE FUNCTION fn_SoTienDaThu(p_MaHoaDon INT) RETURNS DECIMAL(14,2)
    READS SQL DATA
BEGIN
    DECLARE v_Tong DECIMAL(14,2);
    SELECT COALESCE(SUM(SoTien), 0) INTO v_Tong FROM ThanhToan
     WHERE MaHoaDon = p_MaHoaDon AND TrangThai = 'THANH_CONG';
    RETURN v_Tong;
END$$

-- Số còn nợ = tổng tiền - tổng đã thu thành công
CREATE FUNCTION fn_SoConNo(p_MaHoaDon INT) RETURNS DECIMAL(14,2)
    READS SQL DATA
BEGIN
    DECLARE v_TongTien DECIMAL(14,2);
    SELECT TongTien INTO v_TongTien FROM HoaDon WHERE MaHoaDon = p_MaHoaDon;
    RETURN COALESCE(v_TongTien, 0) - fn_SoTienDaThu(p_MaHoaDon);
END$$

-- Hóa đơn ở các trạng thái này mới được thanh toán
CREATE FUNCTION fn_HoaDonCoTheThanhToan(p_TrangThai VARCHAR(20)) RETURNS TINYINT(1)
    DETERMINISTIC NO SQL
BEGIN
    RETURN p_TrangThai IN ('CHUA_THANH_TOAN', 'MOT_PHAN', 'QUA_HAN');
END$$

-- ---------- Bảo trì ----------
-- Nhân viên bảo trì phụ trách hiện tại = người được phân công mới nhất của phản ánh
CREATE FUNCTION fn_NhanVienPhuTrach(p_MaPhanAnh INT) RETURNS INT
    READS SQL DATA
BEGIN
    DECLARE v_Ma INT;
    SELECT MaNhanVienBaoTri INTO v_Ma FROM PhanCongBaoTri
     WHERE MaPhanAnh = p_MaPhanAnh
     ORDER BY NgayPhanCong DESC, MaNhanVienBaoTri DESC LIMIT 1;
    RETURN v_Ma;
END$$

DELIMITER ;


-- =====================================================================
-- PHẦN 8. THỦ TỤC TIỆN ÍCH DÙNG CHUNG
-- =====================================================================
DELIMITER $$

-- Báo lỗi nghiệp vụ (MESSAGE_TEXT tối đa 128 ký tự)
-- (SIGNAL chỉ nhận biến / tham số / hằng, không nhận biểu thức, nên cắt chuỗi vào biến trước)
CREATE PROCEDURE sp_BaoLoi(IN p_ThongBao VARCHAR(500))
BEGIN
    DECLARE v_ThongBao VARCHAR(128);
    SET v_ThongBao = LEFT(p_ThongBao, 128);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_ThongBao;
END$$

-- Chỉ cho phép nhân viên (đang hoạt động) có một trong hai vai trò; p_VaiTro2 có thể NULL
CREATE PROCEDURE sp_YeuCauVaiTro(IN p_MaNhanVien INT, IN p_VaiTro1 VARCHAR(50), IN p_VaiTro2 VARCHAR(50))
BEGIN
    IF p_MaNhanVien IS NULL
       OR NOT (fn_NhanVienCoVaiTro(p_MaNhanVien, p_VaiTro1)
               OR (p_VaiTro2 IS NOT NULL AND fn_NhanVienCoVaiTro(p_MaNhanVien, p_VaiTro2))) THEN
        CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
    END IF;
END$$

-- Ghi "Lịch sử xử lý" chung (hợp đồng / yêu cầu / phòng). Bỏ qua nếu không có sinh viên.
CREATE PROCEDURE sp_GhiNhatKy(IN p_Loai VARCHAR(20), IN p_MaSinhVien INT, IN p_MaHopDong INT,
                              IN p_HanhDong VARCHAR(150), IN p_TrangThai VARCHAR(60), IN p_Mau VARCHAR(20),
                              IN p_NguoiXuLy VARCHAR(100), IN p_GhiChu VARCHAR(2000))
BEGIN
    IF p_MaSinhVien IS NOT NULL THEN
        INSERT INTO NhatKyXuLy (Loai, MaSinhVien, MaHopDong, HanhDong, TrangThai, Mau, NguoiXuLy, GhiChu, ThoiGian)
        VALUES (p_Loai, p_MaSinhVien, p_MaHopDong, p_HanhDong, p_TrangThai, p_Mau, p_NguoiXuLy,
                NULLIF(LEFT(TRIM(p_GhiChu), 500), ''), NOW(6));
    END IF;
END$$

-- Ghi lịch sử của một hợp đồng (lấy sinh viên và trạng thái hiện tại từ chính hợp đồng)
CREATE PROCEDURE sp_GhiNhatKyHopDong(IN p_MaHopDong INT, IN p_HanhDong VARCHAR(150), IN p_Mau VARCHAR(20),
                                     IN p_GhiChu VARCHAR(2000), IN p_NguoiXuLy VARCHAR(100))
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_TrangThai VARCHAR(50);
    SELECT MaSinhVien, TrangThai INTO v_MaSinhVien, v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong;
    CALL sp_GhiNhatKy('HOP_DONG', v_MaSinhVien, p_MaHopDong, p_HanhDong, v_TrangThai, p_Mau, p_NguoiXuLy, p_GhiChu);
END$$

-- Ghi lịch sử của đơn đăng ký (lấy trạng thái hiện tại của đơn)
CREATE PROCEDURE sp_GhiLichSuDangKy(IN p_MaDon INT, IN p_HanhDong VARCHAR(100), IN p_NguoiXuLy VARCHAR(100),
                                    IN p_GhiChu VARCHAR(2000))
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    SELECT TrangThai INTO v_TrangThai FROM DonDangKy WHERE MaDon = p_MaDon;
    INSERT INTO LichSuDangKy (MaDon, TrangThai, HanhDong, NguoiXuLy, GhiChu, ThoiGian)
    VALUES (p_MaDon, v_TrangThai, p_HanhDong, p_NguoiXuLy, NULLIF(LEFT(TRIM(p_GhiChu), 500), ''), NOW());
END$$

-- Ghi lịch sử bảo trì. Người thực hiện: nhân viên HOẶC sinh viên (đúng một trong hai)
CREATE PROCEDURE sp_GhiLichSuBaoTri(IN p_MaPhanAnh INT, IN p_MaNhanVienBaoTri INT, IN p_TrangThaiCu VARCHAR(30),
                                    IN p_TrangThaiMoi VARCHAR(30), IN p_NoiDung VARCHAR(500),
                                    IN p_NguoiThucHien INT, IN p_SinhVienThucHien INT)
BEGIN
    INSERT INTO LichSuBaoTri (MaPhanAnh, MaNhanVienBaoTri, TrangThaiCu, TrangThaiMoi, NoiDung,
                              NguoiThucHien, SinhVienThucHien, ThoiGian)
    VALUES (p_MaPhanAnh, p_MaNhanVienBaoTri, p_TrangThaiCu, p_TrangThaiMoi, LEFT(p_NoiDung, 500),
            p_NguoiThucHien, p_SinhVienThucHien, NOW());
END$$

-- Cập nhật sĩ số + trạng thái phòng từ số người đang lưu trú thực tế.
-- Phòng đang sửa chữa / bảo trì / ngừng sử dụng giữ nguyên trạng thái, chỉ cập nhật sĩ số.
CREATE PROCEDURE sp_CapNhatSiSoPhong(IN p_MaPhong VARCHAR(20))
BEGIN
    DECLARE v_So INT DEFAULT 0;
    SET v_So = fn_SoNguoiDangO(p_MaPhong);
    UPDATE Phong
       SET SoNguoiHienTai = v_So,
           TrangThai = CASE
               WHEN TrangThai IN ('Đang sửa chữa', 'Bảo trì', 'Ngừng sử dụng') THEN TrangThai
               WHEN v_So >= SucChua THEN 'Đã đầy'
               WHEN v_So = 0 THEN 'Trống'
               ELSE 'Còn chỗ' END
     WHERE MaPhong = p_MaPhong;
END$$

-- Cộng lại tổng tiền hóa đơn từ các dòng chi tiết
CREATE PROCEDURE sp_TinhLaiTongTienHoaDon(IN p_MaHoaDon INT)
BEGIN
    UPDATE HoaDon
       SET TongTien = (SELECT COALESCE(SUM(ThanhTien), 0) FROM ChiTietHoaDon WHERE MaHoaDon = p_MaHoaDon)
     WHERE MaHoaDon = p_MaHoaDon;
END$$

-- Tính lại trạng thái hóa đơn từ tổng đã thu thành công:
--   đã thu >= tổng tiền -> Đã thanh toán; quá hạn -> Quá hạn; còn lại -> Thanh toán một phần
CREATE PROCEDURE sp_CapNhatTrangThaiHoaDon(IN p_MaHoaDon INT)
BEGIN
    DECLARE v_TongTien DECIMAL(12,2);
    DECLARE v_Han DATE;
    DECLARE v_TrangThai VARCHAR(20);
    DECLARE v_DaThu DECIMAL(14,2);
    SELECT TongTien, HanThanhToan, TrangThai INTO v_TongTien, v_Han, v_TrangThai
      FROM HoaDon WHERE MaHoaDon = p_MaHoaDon;
    IF v_TrangThai IS NOT NULL AND v_TrangThai <> 'DA_HUY' THEN
        SET v_DaThu = fn_SoTienDaThu(p_MaHoaDon);
        UPDATE HoaDon
           SET TrangThai = CASE WHEN v_DaThu >= v_TongTien THEN 'DA_THANH_TOAN'
                                WHEN v_Han < CURDATE() THEN 'QUA_HAN'
                                ELSE 'MOT_PHAN' END
         WHERE MaHoaDon = p_MaHoaDon;
    END IF;
END$$

-- Tính lại chi phí vật tư của một phân công. Có vật tư -> chờ Ban quản lý duyệt chi phí (xóa kết quả duyệt cũ);
-- hết vật tư -> không cần duyệt.
CREATE PROCEDURE sp_TinhLaiChiPhiBaoTri(IN p_MaPhanAnh INT, IN p_MaNhanVienBaoTri INT)
BEGIN
    DECLARE v_Tong DECIMAL(12,2);
    SELECT COALESCE(SUM(ThanhTien), 0) INTO v_Tong FROM VatTuBaoTri
     WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = p_MaNhanVienBaoTri;
    UPDATE PhanCongBaoTri
       SET TongChiPhi = v_Tong,
           TrangThaiDuyet = CASE WHEN v_Tong > 0 THEN 'CHO_DUYET' ELSE 'KHONG_CAN' END,
           NguoiDuyet = NULL, NgayDuyet = NULL, GhiChuDuyet = NULL
     WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = p_MaNhanVienBaoTri;
END$$

DELIMITER ;


-- =====================================================================
-- PHẦN 9. TRIGGER (ràng buộc toàn vẹn + dữ liệu suy ra)
-- =====================================================================
DELIMITER $$

-- ---------- Tên đăng nhập là duy nhất trên cả NhanVien lẫn SinhVien ----------
CREATE TRIGGER trg_NhanVien_BI BEFORE INSERT ON NhanVien FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM SinhVien WHERE TenDangNhap = NEW.TenDangNhap) THEN
        CALL sp_BaoLoi('Tên đăng nhập đã tồn tại');
    END IF;
END$$

CREATE TRIGGER trg_NhanVien_BU BEFORE UPDATE ON NhanVien FOR EACH ROW
BEGIN
    IF NEW.TenDangNhap <> OLD.TenDangNhap
       AND EXISTS (SELECT 1 FROM SinhVien WHERE TenDangNhap = NEW.TenDangNhap) THEN
        CALL sp_BaoLoi('Tên đăng nhập đã tồn tại');
    END IF;
END$$

CREATE TRIGGER trg_SinhVien_BI BEFORE INSERT ON SinhVien FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM NhanVien WHERE TenDangNhap = NEW.TenDangNhap) THEN
        CALL sp_BaoLoi('Tên đăng nhập đã tồn tại');
    END IF;
END$$

CREATE TRIGGER trg_SinhVien_BU BEFORE UPDATE ON SinhVien FOR EACH ROW
BEGIN
    IF NEW.TenDangNhap <> OLD.TenDangNhap
       AND EXISTS (SELECT 1 FROM NhanVien WHERE TenDangNhap = NEW.TenDangNhap) THEN
        CALL sp_BaoLoi('Tên đăng nhập đã tồn tại');
    END IF;
END$$

-- ---------- Phân bổ phòng: 1 sinh viên chỉ ở 1 phòng; phòng phải còn chỗ; tự cập nhật sĩ số ----------
CREATE TRIGGER trg_PhanBoPhong_BI BEFORE INSERT ON PhanBoPhong FOR EACH ROW
BEGIN
    IF NEW.TrangThai = 'Đang lưu trú' THEN
        IF EXISTS (SELECT 1 FROM PhanBoPhong
                    WHERE MaSinhVien = NEW.MaSinhVien AND TrangThai = 'Đang lưu trú') THEN
            CALL sp_BaoLoi('Sinh viên đang lưu trú ở một phòng khác');
        END IF;
        IF NOT fn_PhongNhanDuocThem(NEW.MaPhong) THEN
            CALL sp_BaoLoi('Phòng đã đầy, đang sửa chữa hoặc không tồn tại');
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_PhanBoPhong_BU BEFORE UPDATE ON PhanBoPhong FOR EACH ROW
BEGIN
    IF NEW.TrangThai = 'Đang lưu trú' AND OLD.TrangThai <> 'Đang lưu trú' THEN
        IF EXISTS (SELECT 1 FROM PhanBoPhong
                    WHERE MaSinhVien = NEW.MaSinhVien AND TrangThai = 'Đang lưu trú'
                      AND NOT (MaPhong = OLD.MaPhong AND MaSinhVien = OLD.MaSinhVien)) THEN
            CALL sp_BaoLoi('Sinh viên đang lưu trú ở một phòng khác');
        END IF;
        IF NOT fn_PhongNhanDuocThem(NEW.MaPhong) THEN
            CALL sp_BaoLoi('Phòng đã đầy, đang sửa chữa hoặc không tồn tại');
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_PhanBoPhong_AI AFTER INSERT ON PhanBoPhong FOR EACH ROW
BEGIN
    CALL sp_CapNhatSiSoPhong(NEW.MaPhong);
END$$

CREATE TRIGGER trg_PhanBoPhong_AU AFTER UPDATE ON PhanBoPhong FOR EACH ROW
BEGIN
    CALL sp_CapNhatSiSoPhong(NEW.MaPhong);
    IF OLD.MaPhong <> NEW.MaPhong THEN
        CALL sp_CapNhatSiSoPhong(OLD.MaPhong);
    END IF;
END$$

CREATE TRIGGER trg_PhanBoPhong_AD AFTER DELETE ON PhanBoPhong FOR EACH ROW
BEGIN
    CALL sp_CapNhatSiSoPhong(OLD.MaPhong);
END$$

-- ---------- Đơn đăng ký: chỉ được đổi trạng thái theo đúng luồng ----------
--   CHO_KIEM_TRA -> DA_TIEP_NHAN | DA_HUY
--   DA_TIEP_NHAN -> CAN_BO_SUNG | CHO_DUYET | DA_HUY
--   CAN_BO_SUNG  -> CHO_KIEM_TRA (sinh viên bổ sung) | DA_HUY
--   CHO_DUYET    -> DA_DUYET | TU_CHOI | DA_HUY
--   DA_DUYET     -> DA_BO_TRI | DA_HUY
--   TU_CHOI, DA_BO_TRI, DA_HUY: đã kết thúc
CREATE TRIGGER trg_DonDangKy_BU BEFORE UPDATE ON DonDangKy FOR EACH ROW
BEGIN
    IF NEW.TrangThai <> OLD.TrangThai THEN
        IF NOT (   (OLD.TrangThai = 'CHO_KIEM_TRA' AND NEW.TrangThai IN ('DA_TIEP_NHAN', 'DA_HUY'))
                OR (OLD.TrangThai = 'DA_TIEP_NHAN' AND NEW.TrangThai IN ('CAN_BO_SUNG', 'CHO_DUYET', 'DA_HUY'))
                OR (OLD.TrangThai = 'CAN_BO_SUNG'  AND NEW.TrangThai IN ('CHO_KIEM_TRA', 'DA_HUY'))
                OR (OLD.TrangThai = 'CHO_DUYET'    AND NEW.TrangThai IN ('DA_DUYET', 'TU_CHOI', 'DA_HUY'))
                OR (OLD.TrangThai = 'DA_DUYET'     AND NEW.TrangThai IN ('DA_BO_TRI', 'DA_HUY'))) THEN
            CALL sp_BaoLoi(CONCAT('Không thể chuyển hồ sơ từ "', fn_NhanTrangThaiDon(OLD.TrangThai),
                                  '" sang "', fn_NhanTrangThaiDon(NEW.TrangThai), '"'));
        END IF;
    END IF;
END$$

-- ---------- Hóa đơn: thành tiền từng dòng + tổng tiền hóa đơn tự tính ----------
CREATE TRIGGER trg_ChiTietHoaDon_BI BEFORE INSERT ON ChiTietHoaDon FOR EACH ROW
BEGIN
    SET NEW.ThanhTien = ROUND(NEW.SoLuong * NEW.DonGia, 2);
END$$

CREATE TRIGGER trg_ChiTietHoaDon_BU BEFORE UPDATE ON ChiTietHoaDon FOR EACH ROW
BEGIN
    SET NEW.ThanhTien = ROUND(NEW.SoLuong * NEW.DonGia, 2);
END$$

CREATE TRIGGER trg_ChiTietHoaDon_AI AFTER INSERT ON ChiTietHoaDon FOR EACH ROW
BEGIN
    CALL sp_TinhLaiTongTienHoaDon(NEW.MaHoaDon);
END$$

CREATE TRIGGER trg_ChiTietHoaDon_AU AFTER UPDATE ON ChiTietHoaDon FOR EACH ROW
BEGIN
    CALL sp_TinhLaiTongTienHoaDon(NEW.MaHoaDon);
    IF OLD.MaHoaDon <> NEW.MaHoaDon THEN
        CALL sp_TinhLaiTongTienHoaDon(OLD.MaHoaDon);
    END IF;
END$$

CREATE TRIGGER trg_ChiTietHoaDon_AD AFTER DELETE ON ChiTietHoaDon FOR EACH ROW
BEGIN
    CALL sp_TinhLaiTongTienHoaDon(OLD.MaHoaDon);
END$$

-- ---------- Thanh toán thành công -> tự tính lại trạng thái hóa đơn ----------
CREATE TRIGGER trg_ThanhToan_AI AFTER INSERT ON ThanhToan FOR EACH ROW
BEGIN
    IF NEW.TrangThai = 'THANH_CONG' THEN
        CALL sp_CapNhatTrangThaiHoaDon(NEW.MaHoaDon);
    END IF;
END$$

CREATE TRIGGER trg_ThanhToan_AU AFTER UPDATE ON ThanhToan FOR EACH ROW
BEGIN
    IF NEW.TrangThai = 'THANH_CONG' AND OLD.TrangThai <> 'THANH_CONG' THEN
        CALL sp_CapNhatTrangThaiHoaDon(NEW.MaHoaDon);
    END IF;
END$$

-- ---------- Biên lai chỉ được lập cho giao dịch đã thành công, đúng số tiền ----------
CREATE TRIGGER trg_BienLai_BI BEFORE INSERT ON BienLai FOR EACH ROW
BEGIN
    DECLARE v_TrangThai VARCHAR(20);
    DECLARE v_SoTien DECIMAL(12,2);
    SELECT TrangThai, SoTien INTO v_TrangThai, v_SoTien FROM ThanhToan WHERE MaThanhToan = NEW.MaThanhToan;
    IF v_TrangThai IS NULL OR v_TrangThai <> 'THANH_CONG' THEN
        CALL sp_BaoLoi('Chỉ lập biên lai cho giao dịch đã thanh toán thành công');
    END IF;
    IF NEW.SoTien <> v_SoTien THEN
        CALL sp_BaoLoi('Số tiền biên lai phải bằng số tiền giao dịch');
    END IF;
END$$

-- ---------- Vật tư bảo trì: thành tiền tự tính, tổng chi phí + trạng thái duyệt tự cập nhật ----------
CREATE TRIGGER trg_VatTuBaoTri_BI BEFORE INSERT ON VatTuBaoTri FOR EACH ROW
BEGIN
    SET NEW.ThanhTien = ROUND(NEW.SoLuong * NEW.DonGia, 2);
END$$

CREATE TRIGGER trg_VatTuBaoTri_BU BEFORE UPDATE ON VatTuBaoTri FOR EACH ROW
BEGIN
    SET NEW.ThanhTien = ROUND(NEW.SoLuong * NEW.DonGia, 2);
END$$

CREATE TRIGGER trg_VatTuBaoTri_AI AFTER INSERT ON VatTuBaoTri FOR EACH ROW
BEGIN
    CALL sp_TinhLaiChiPhiBaoTri(NEW.MaPhanAnh, NEW.MaNhanVienBaoTri);
END$$

CREATE TRIGGER trg_VatTuBaoTri_AU AFTER UPDATE ON VatTuBaoTri FOR EACH ROW
BEGIN
    CALL sp_TinhLaiChiPhiBaoTri(NEW.MaPhanAnh, NEW.MaNhanVienBaoTri);
END$$

CREATE TRIGGER trg_VatTuBaoTri_AD AFTER DELETE ON VatTuBaoTri FOR EACH ROW
BEGIN
    CALL sp_TinhLaiChiPhiBaoTri(OLD.MaPhanAnh, OLD.MaNhanVienBaoTri);
END$$

-- ---------- Xử lý vi phạm: phạt tiền phải có số tiền; có quyết định thì biên bản "Đã xử lý" ----------
CREATE TRIGGER trg_XuLyViPham_BI BEFORE INSERT ON XuLyViPham FOR EACH ROW
BEGIN
    IF NEW.SoTienPhat IS NOT NULL AND NEW.SoTienPhat = 0 THEN
        SET NEW.SoTienPhat = NULL;
    END IF;
    IF LOWER(TRIM(NEW.HinhThucXuLy)) = 'phạt tiền' AND NEW.SoTienPhat IS NULL THEN
        CALL sp_BaoLoi('Cần nhập số tiền cho hình thức phạt tiền');
    END IF;
END$$

CREATE TRIGGER trg_XuLyViPham_AI AFTER INSERT ON XuLyViPham FOR EACH ROW
BEGIN
    UPDATE BienBanViPham SET TrangThai = 'DA_XU_LY' WHERE MaBienBan = NEW.MaBienBan;
END$$

DELIMITER ;


-- =====================================================================
-- PHẦN 10. THỦ TỤC NGHIỆP VỤ
-- Tên tham số: p_MaNhanVien = nhân viên đang thao tác (kiểm tra vai trò ngay trong thủ tục),
--              p_MaSinhVien = sinh viên đang thao tác.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 10.1 TÀI KHOẢN: đăng ký, đăng nhập, quên mật khẩu, quản lý nhân viên
-- ---------------------------------------------------------------------
DELIMITER $$

-- Sinh viên tự đăng ký tài khoản (p_MatKhau là chuỗi đã băm BCrypt do ứng dụng truyền vào)
CREATE PROCEDURE sp_DangKySinhVien(
    IN p_TenDangNhap VARCHAR(50), IN p_MatKhau VARCHAR(255), IN p_MaSoSinhVien VARCHAR(20),
    IN p_HoTen VARCHAR(100), IN p_Email VARCHAR(100), IN p_SoDienThoai VARCHAR(15),
    IN p_Lop VARCHAR(50), IN p_Khoa VARCHAR(100), OUT p_MaSinhVien INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;

    SET p_TenDangNhap = TRIM(p_TenDangNhap);
    SET p_MaSoSinhVien = TRIM(p_MaSoSinhVien);
    IF p_HoTen IS NULL OR TRIM(p_HoTen) = '' THEN CALL sp_BaoLoi('Vui lòng nhập họ và tên'); END IF;
    IF p_TenDangNhap IS NULL OR NOT p_TenDangNhap REGEXP '^[A-Za-z0-9_.]{4,50}$' THEN
        CALL sp_BaoLoi('Tên đăng nhập gồm 4-50 ký tự: chữ, số, dấu _ hoặc .');
    END IF;
    IF p_MaSoSinhVien IS NULL OR NOT p_MaSoSinhVien REGEXP '^[A-Za-z0-9]{6,20}$' THEN
        CALL sp_BaoLoi('Mã sinh viên gồm 6-20 chữ và số, không dấu cách');
    END IF;
    IF p_Email IS NULL OR NOT TRIM(p_Email) REGEXP '^[^@ ]+@[^@ ]+[.][^@ ]+$' THEN
        CALL sp_BaoLoi('Email không đúng định dạng');
    END IF;
    IF p_SoDienThoai IS NOT NULL AND TRIM(p_SoDienThoai) <> '' AND NOT TRIM(p_SoDienThoai) REGEXP '^0[0-9]{9,10}$' THEN
        CALL sp_BaoLoi('Số điện thoại phải bắt đầu bằng 0 và có 10-11 số');
    END IF;
    IF p_MatKhau IS NULL OR p_MatKhau = '' THEN CALL sp_BaoLoi('Vui lòng nhập mật khẩu'); END IF;
    IF fn_TenDangNhapDaTonTai(p_TenDangNhap) THEN CALL sp_BaoLoi('Tên đăng nhập đã tồn tại'); END IF;
    IF EXISTS (SELECT 1 FROM SinhVien WHERE MaSoSinhVien = p_MaSoSinhVien) THEN
        CALL sp_BaoLoi('Mã số sinh viên đã được đăng ký');
    END IF;

    INSERT INTO SinhVien (TenDangNhap, MatKhau, TrangThaiTaiKhoan, MaSoSinhVien, HoTen, Email, SoDienThoai, Lop, Khoa)
    VALUES (p_TenDangNhap, p_MatKhau, 'HOAT_DONG', p_MaSoSinhVien, TRIM(p_HoTen), TRIM(p_Email),
            NULLIF(TRIM(p_SoDienThoai), ''), NULLIF(TRIM(p_Lop), ''), NULLIF(TRIM(p_Khoa), ''));
    SET p_MaSinhVien = LAST_INSERT_ID();
    COMMIT;
END$$

-- Thông tin để ứng dụng xác thực đăng nhập (nhân viên trước, sinh viên sau). Ứng dụng tự so khớp mật khẩu băm.
CREATE PROCEDURE sp_LayThongTinDangNhap(IN p_TenDangNhap VARCHAR(50))
BEGIN
    SELECT 'NHAN_VIEN' AS LoaiTaiKhoan, n.MaNhanVien AS MaNguoiDung, n.TenDangNhap, n.MatKhau,
           v.TenVaiTro AS VaiTro, COALESCE(n.HoTen, n.TenDangNhap) AS HoTen,
           (n.TrangThai = 'KHOA') AS BiKhoa
      FROM NhanVien n JOIN VaiTro v ON v.MaVaiTro = n.MaVaiTro
     WHERE n.TenDangNhap = TRIM(p_TenDangNhap)
    UNION ALL
    SELECT 'SINH_VIEN', s.MaSinhVien, s.TenDangNhap, s.MatKhau, 'SINH_VIEN', s.HoTen,
           (s.TrangThaiTaiKhoan = 'KHOA')
      FROM SinhVien s
     WHERE s.TenDangNhap = TRIM(p_TenDangNhap);
END$$

-- Quên mật khẩu: khớp tên đăng nhập + email đã đăng ký thì trả về MaSinhVien; không khớp thì trả về rỗng
-- (không tiết lộ là sai tên hay sai email)
CREATE PROCEDURE sp_XacMinhQuenMatKhau(IN p_TenDangNhap VARCHAR(50), IN p_Email VARCHAR(100))
BEGIN
    SELECT s.MaSinhVien
      FROM SinhVien s
     WHERE s.TenDangNhap = TRIM(p_TenDangNhap)
       AND s.Email IS NOT NULL
       AND LOWER(TRIM(s.Email)) = LOWER(TRIM(p_Email));
END$$

CREATE PROCEDURE sp_DatLaiMatKhauSinhVien(IN p_MaSinhVien INT, IN p_MatKhauMoi VARCHAR(255))
BEGIN
    IF p_MatKhauMoi IS NULL OR p_MatKhauMoi = '' THEN CALL sp_BaoLoi('Vui lòng nhập mật khẩu mới'); END IF;
    IF NOT EXISTS (SELECT 1 FROM SinhVien WHERE MaSinhVien = p_MaSinhVien) THEN
        CALL sp_BaoLoi('Tài khoản không tồn tại');
    END IF;
    UPDATE SinhVien SET MatKhau = p_MatKhauMoi WHERE MaSinhVien = p_MaSinhVien;
END$$

-- Quyền truy cập của sinh viên: chưa đăng ký thì chỉ được vào trang Đăng ký KTX và Tài khoản
CREATE PROCEDURE sp_QuyenTruyCapSinhVien(IN p_MaSinhVien INT)
BEGIN
    SELECT (EXISTS (SELECT 1 FROM DonDangKy WHERE MaSinhVien = p_MaSinhVien AND fn_DonDangXuLy(TrangThai))
            OR EXISTS (SELECT 1 FROM PhanBoPhong WHERE MaSinhVien = p_MaSinhVien AND TrangThai = 'Đang lưu trú')
            OR EXISTS (SELECT 1 FROM HopDong WHERE MaSinhVien = p_MaSinhVien)) AS DaDangKy,
           (EXISTS (SELECT 1 FROM HopDong WHERE MaSinhVien = p_MaSinhVien AND fn_HopDongDangHieuLuc(TrangThai))) AS CoHopDongHieuLuc;
END$$

-- Ban quản lý thêm nhân viên (chỉ được cấp 3 vai trò nhân viên, không cấp BAN_QUAN_LY_KTX)
CREATE PROCEDURE sp_ThemNhanVien(
    IN p_MaNhanVien INT, IN p_TenDangNhap VARCHAR(50), IN p_MatKhau VARCHAR(255),
    IN p_TenVaiTro VARCHAR(50), IN p_HoTen VARCHAR(100), OUT p_MaNhanVienMoi INT)
BEGIN
    DECLARE v_MaVaiTro INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);

    SET p_TenDangNhap = TRIM(p_TenDangNhap);
    IF p_TenDangNhap IS NULL OR NOT p_TenDangNhap REGEXP '^[A-Za-z0-9_.]{4,50}$' THEN
        CALL sp_BaoLoi('Tên đăng nhập gồm 4-50 ký tự: chữ, số, dấu _ hoặc .');
    END IF;
    IF p_TenVaiTro IS NULL OR p_TenVaiTro NOT IN ('NHAN_VIEN_QUAN_LY_KTX', 'NHAN_VIEN_THU_PHI', 'NHAN_VIEN_BAO_TRI') THEN
        CALL sp_BaoLoi('Vui lòng chọn vai trò nhân viên hợp lệ');
    END IF;
    IF p_MatKhau IS NULL OR p_MatKhau = '' THEN CALL sp_BaoLoi('Vui lòng nhập mật khẩu'); END IF;
    IF fn_TenDangNhapDaTonTai(p_TenDangNhap) THEN CALL sp_BaoLoi('Tên đăng nhập đã tồn tại'); END IF;

    SELECT MaVaiTro INTO v_MaVaiTro FROM VaiTro WHERE TenVaiTro = p_TenVaiTro;
    IF v_MaVaiTro IS NULL THEN CALL sp_BaoLoi('Thiếu vai trò trong bảng VaiTro'); END IF;

    INSERT INTO NhanVien (TenDangNhap, MatKhau, HoTen, MaVaiTro, TrangThai)
    VALUES (p_TenDangNhap, p_MatKhau, NULLIF(TRIM(p_HoTen), ''), v_MaVaiTro, 'HOAT_DONG');
    SET p_MaNhanVienMoi = LAST_INSERT_ID();
    COMMIT;
END$$

-- Ban quản lý đổi vai trò và (nếu p_MatKhauMoi không rỗng) đặt lại mật khẩu của một nhân viên
CREATE PROCEDURE sp_CapNhatNhanVien(
    IN p_MaNhanVien INT, IN p_MaNhanVienSua INT, IN p_TenVaiTroMoi VARCHAR(50), IN p_MatKhauMoi VARCHAR(255))
BEGIN
    DECLARE v_MaVaiTro INT;
    DECLARE v_Dem INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);

    SELECT COUNT(*) INTO v_Dem
      FROM NhanVien n JOIN VaiTro v ON v.MaVaiTro = n.MaVaiTro
     WHERE n.MaNhanVien = p_MaNhanVienSua
       AND v.TenVaiTro IN ('NHAN_VIEN_QUAN_LY_KTX', 'NHAN_VIEN_THU_PHI', 'NHAN_VIEN_BAO_TRI');
    IF v_Dem = 0 THEN CALL sp_BaoLoi('Không tìm thấy nhân viên'); END IF;
    IF p_TenVaiTroMoi IS NULL OR p_TenVaiTroMoi NOT IN ('NHAN_VIEN_QUAN_LY_KTX', 'NHAN_VIEN_THU_PHI', 'NHAN_VIEN_BAO_TRI') THEN
        CALL sp_BaoLoi('Vui lòng chọn vai trò nhân viên hợp lệ');
    END IF;

    SELECT MaVaiTro INTO v_MaVaiTro FROM VaiTro WHERE TenVaiTro = p_TenVaiTroMoi;
    IF v_MaVaiTro IS NULL THEN CALL sp_BaoLoi('Thiếu vai trò trong bảng VaiTro'); END IF;

    UPDATE NhanVien
       SET MaVaiTro = v_MaVaiTro,
           MatKhau = CASE WHEN p_MatKhauMoi IS NOT NULL AND TRIM(p_MatKhauMoi) <> '' THEN p_MatKhauMoi ELSE MatKhau END
     WHERE MaNhanVien = p_MaNhanVienSua;
    COMMIT;
END$$

-- Khóa <-> mở khóa nhân viên. p_DangKhoa = 1 nếu sau khi đổi tài khoản đang bị khóa
CREATE PROCEDURE sp_DoiKhoaNhanVien(IN p_MaNhanVien INT, IN p_MaNhanVienSua INT, OUT p_DangKhoa TINYINT)
BEGIN
    DECLARE v_TrangThai VARCHAR(10);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);

    SELECT n.TrangThai INTO v_TrangThai
      FROM NhanVien n JOIN VaiTro v ON v.MaVaiTro = n.MaVaiTro
     WHERE n.MaNhanVien = p_MaNhanVienSua
       AND v.TenVaiTro IN ('NHAN_VIEN_QUAN_LY_KTX', 'NHAN_VIEN_THU_PHI', 'NHAN_VIEN_BAO_TRI')
       FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy nhân viên'); END IF;

    IF v_TrangThai = 'KHOA' THEN
        UPDATE NhanVien SET TrangThai = 'HOAT_DONG' WHERE MaNhanVien = p_MaNhanVienSua;
        SET p_DangKhoa = 0;
    ELSE
        UPDATE NhanVien SET TrangThai = 'KHOA' WHERE MaNhanVien = p_MaNhanVienSua;
        SET p_DangKhoa = 1;
    END IF;
    COMMIT;
END$$

-- Ban quản lý khóa <-> mở khóa tài khoản sinh viên
CREATE PROCEDURE sp_DoiKhoaSinhVien(IN p_MaNhanVien INT, IN p_MaSinhVien INT, OUT p_DangKhoa TINYINT)
BEGIN
    DECLARE v_TrangThai VARCHAR(10);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);

    SELECT TrangThaiTaiKhoan INTO v_TrangThai FROM SinhVien WHERE MaSinhVien = p_MaSinhVien FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy sinh viên'); END IF;

    IF v_TrangThai = 'KHOA' THEN
        UPDATE SinhVien SET TrangThaiTaiKhoan = 'HOAT_DONG' WHERE MaSinhVien = p_MaSinhVien;
        SET p_DangKhoa = 0;
    ELSE
        UPDATE SinhVien SET TrangThaiTaiKhoan = 'KHOA' WHERE MaSinhVien = p_MaSinhVien;
        SET p_DangKhoa = 1;
    END IF;
    COMMIT;
END$$

-- Danh sách nhân viên (Ban quản lý). p_VaiTro rỗng/không hợp lệ = lấy cả 3 vai trò nhân viên
CREATE PROCEDURE sp_TimNhanVien(IN p_MaNhanVien INT, IN p_TuKhoa VARCHAR(100), IN p_VaiTro VARCHAR(50))
BEGIN
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    SELECT n.MaNhanVien, n.TenDangNhap, n.HoTen, v.TenVaiTro, n.TrangThai
      FROM NhanVien n JOIN VaiTro v ON v.MaVaiTro = n.MaVaiTro
     WHERE v.TenVaiTro IN ('NHAN_VIEN_QUAN_LY_KTX', 'NHAN_VIEN_THU_PHI', 'NHAN_VIEN_BAO_TRI')
       AND (p_VaiTro IS NULL OR p_VaiTro NOT IN ('NHAN_VIEN_QUAN_LY_KTX', 'NHAN_VIEN_THU_PHI', 'NHAN_VIEN_BAO_TRI')
            OR v.TenVaiTro = p_VaiTro)
       AND (COALESCE(TRIM(p_TuKhoa), '') = '' OR n.TenDangNhap LIKE CONCAT('%', TRIM(p_TuKhoa), '%'))
     ORDER BY n.TenDangNhap;
END$$

-- Tra cứu sinh viên theo họ tên / MSSV / lớp / khoa (Ban quản lý, Nhân viên quản lý)
CREATE PROCEDURE sp_TimSinhVien(IN p_MaNhanVien INT, IN p_TuKhoa VARCHAR(100))
BEGIN
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', 'NHAN_VIEN_QUAN_LY_KTX');
    SELECT s.MaSinhVien, s.MaSoSinhVien, s.HoTen, s.Lop, s.Khoa, s.Email, s.SoDienThoai,
           (s.TrangThaiTaiKhoan = 'KHOA') AS BiKhoa
      FROM SinhVien s
     WHERE COALESCE(TRIM(p_TuKhoa), '') = ''
        OR s.HoTen LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
        OR s.MaSoSinhVien LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
        OR COALESCE(s.Lop, '') LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
        OR COALESCE(s.Khoa, '') LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
     ORDER BY s.MaSoSinhVien;
END$$

DELIMITER ;


-- ---------------------------------------------------------------------
-- 10.2 ĐĂNG KÝ KTX
-- ---------------------------------------------------------------------
DELIMITER $$

-- Kiểm tra thời gian lưu trú: không ở quá khứ, kết thúc sau bắt đầu, tối đa 12 tháng
CREATE PROCEDURE sp_KiemTraThoiGianLuuTru(IN p_NgayBatDau DATE, IN p_NgayKetThuc DATE)
BEGIN
    IF p_NgayBatDau IS NULL OR p_NgayKetThuc IS NULL THEN
        CALL sp_BaoLoi('Vui lòng nhập đầy đủ ngày bắt đầu và ngày kết thúc');
    END IF;
    IF p_NgayBatDau < CURDATE() THEN
        CALL sp_BaoLoi('Ngày bắt đầu không được nằm trong quá khứ');
    END IF;
    IF p_NgayKetThuc <= p_NgayBatDau THEN
        CALL sp_BaoLoi('Ngày kết thúc phải sau ngày bắt đầu');
    END IF;
    IF p_NgayKetThuc > DATE_ADD(p_NgayBatDau, INTERVAL 12 MONTH) THEN
        CALL sp_BaoLoi('Thời gian lưu trú tối đa 12 tháng cho mỗi lần đăng ký');
    END IF;
END$$

-- Sinh viên gửi hồ sơ đăng ký. Thông tin liên hệ nhập ở biểu mẫu được cập nhật luôn vào hồ sơ sinh viên.
CREATE PROCEDURE sp_GuiDonDangKy(
    IN p_MaSinhVien INT, IN p_NgayBatDau DATE, IN p_NgayKetThuc DATE,
    IN p_MaLoaiPhong VARCHAR(20), IN p_MaToaNha VARCHAR(20), IN p_NguyenVong VARCHAR(500),
    IN p_Lop VARCHAR(50), IN p_Khoa VARCHAR(100), IN p_Email VARCHAR(100),
    IN p_SoDienThoai VARCHAR(15), IN p_DiaChi VARCHAR(255), OUT p_MaDon INT)
BEGIN
    DECLARE v_Ma INT;
    DECLARE v_TenDangNhap VARCHAR(50);
    DECLARE v_LyDo VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;

    SELECT MaSinhVien, TenDangNhap INTO v_Ma, v_TenDangNhap FROM SinhVien WHERE MaSinhVien = p_MaSinhVien FOR UPDATE;
    IF v_Ma IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hồ sơ sinh viên'); END IF;

    SET v_LyDo = fn_LyDoKhongDuocDangKy(p_MaSinhVien);
    IF v_LyDo IS NOT NULL THEN CALL sp_BaoLoi(v_LyDo); END IF;
    CALL sp_KiemTraThoiGianLuuTru(p_NgayBatDau, p_NgayKetThuc);

    SET p_MaLoaiPhong = NULLIF(TRIM(p_MaLoaiPhong), '');
    SET p_MaToaNha = NULLIF(TRIM(p_MaToaNha), '');
    IF p_MaLoaiPhong IS NOT NULL AND NOT EXISTS (SELECT 1 FROM LoaiPhong WHERE MaLoaiPhong = p_MaLoaiPhong) THEN
        CALL sp_BaoLoi('Loại phòng không hợp lệ');
    END IF;
    IF p_MaToaNha IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ToaNha WHERE MaToaNha = p_MaToaNha) THEN
        CALL sp_BaoLoi('Tòa nhà không hợp lệ');
    END IF;

    UPDATE SinhVien
       SET Lop = NULLIF(TRIM(p_Lop), ''), Khoa = NULLIF(TRIM(p_Khoa), ''), Email = NULLIF(TRIM(p_Email), ''),
           SoDienThoai = NULLIF(TRIM(p_SoDienThoai), ''), DiaChi = NULLIF(TRIM(p_DiaChi), '')
     WHERE MaSinhVien = p_MaSinhVien;

    INSERT INTO DonDangKy (MaSinhVien, NgayBatDau, NgayKetThuc, MaLoaiPhong, MaToaNha, NguyenVong,
                           TrangThai, NgayGui, NgayCapNhat)
    VALUES (p_MaSinhVien, p_NgayBatDau, p_NgayKetThuc, p_MaLoaiPhong, p_MaToaNha, NULLIF(TRIM(p_NguyenVong), ''),
            'CHO_KIEM_TRA', NOW(), NOW());
    SET p_MaDon = LAST_INSERT_ID();

    CALL sp_GhiLichSuDangKy(p_MaDon, 'Gửi hồ sơ đăng ký', v_TenDangNhap, NULL);
    COMMIT;
END$$

-- Sinh viên sửa hồ sơ (khi chờ kiểm tra hoặc được yêu cầu bổ sung). Sửa xong hồ sơ quay lại bước kiểm tra.
CREATE PROCEDURE sp_CapNhatDonDangKy(
    IN p_MaDon INT, IN p_MaSinhVien INT, IN p_NgayBatDau DATE, IN p_NgayKetThuc DATE,
    IN p_MaLoaiPhong VARCHAR(20), IN p_MaToaNha VARCHAR(20), IN p_NguyenVong VARCHAR(500),
    IN p_Lop VARCHAR(50), IN p_Khoa VARCHAR(100), IN p_Email VARCHAR(100),
    IN p_SoDienThoai VARCHAR(15), IN p_DiaChi VARCHAR(255))
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE v_TenDangNhap VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;

    SELECT MaSinhVien, TrangThai INTO v_MaSinhVien, v_TrangThai FROM DonDangKy WHERE MaDon = p_MaDon FOR UPDATE;
    IF v_MaSinhVien IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hồ sơ đăng ký'); END IF;
    IF NOT (v_MaSinhVien <=> p_MaSinhVien) THEN CALL sp_BaoLoi('Hồ sơ này không thuộc về bạn'); END IF;
    IF v_TrangThai NOT IN ('CHO_KIEM_TRA', 'CAN_BO_SUNG') THEN
        CALL sp_BaoLoi(CONCAT('Hồ sơ đang ở trạng thái "', fn_NhanTrangThaiDon(v_TrangThai), '" nên không thể chỉnh sửa'));
    END IF;
    CALL sp_KiemTraThoiGianLuuTru(p_NgayBatDau, p_NgayKetThuc);

    SET p_MaLoaiPhong = NULLIF(TRIM(p_MaLoaiPhong), '');
    SET p_MaToaNha = NULLIF(TRIM(p_MaToaNha), '');
    IF p_MaLoaiPhong IS NOT NULL AND NOT EXISTS (SELECT 1 FROM LoaiPhong WHERE MaLoaiPhong = p_MaLoaiPhong) THEN
        CALL sp_BaoLoi('Loại phòng không hợp lệ');
    END IF;
    IF p_MaToaNha IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ToaNha WHERE MaToaNha = p_MaToaNha) THEN
        CALL sp_BaoLoi('Tòa nhà không hợp lệ');
    END IF;

    UPDATE SinhVien
       SET Lop = NULLIF(TRIM(p_Lop), ''), Khoa = NULLIF(TRIM(p_Khoa), ''), Email = NULLIF(TRIM(p_Email), ''),
           SoDienThoai = NULLIF(TRIM(p_SoDienThoai), ''), DiaChi = NULLIF(TRIM(p_DiaChi), '')
     WHERE MaSinhVien = v_MaSinhVien;

    UPDATE DonDangKy
       SET NgayBatDau = p_NgayBatDau, NgayKetThuc = p_NgayKetThuc, NguyenVong = NULLIF(TRIM(p_NguyenVong), ''),
           MaLoaiPhong = p_MaLoaiPhong, MaToaNha = p_MaToaNha,
           TrangThai = 'CHO_KIEM_TRA', GhiChuXuLy = NULL, NgayCapNhat = NOW()
     WHERE MaDon = p_MaDon;

    SET v_TenDangNhap = fn_TenDangNhapSinhVien(v_MaSinhVien);
    CALL sp_GhiLichSuDangKy(p_MaDon,
        CASE WHEN v_TrangThai = 'CAN_BO_SUNG' THEN 'Bổ sung hồ sơ' ELSE 'Cập nhật hồ sơ' END, v_TenDangNhap, NULL);
    COMMIT;
END$$

-- Sinh viên hủy hồ sơ (được hủy cho đến khi được bố trí phòng)
CREATE PROCEDURE sp_HuyDonDangKy(IN p_MaDon INT, IN p_MaSinhVien INT)
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;

    SELECT MaSinhVien, TrangThai INTO v_MaSinhVien, v_TrangThai FROM DonDangKy WHERE MaDon = p_MaDon FOR UPDATE;
    IF v_MaSinhVien IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hồ sơ đăng ký'); END IF;
    IF NOT (v_MaSinhVien <=> p_MaSinhVien) THEN CALL sp_BaoLoi('Hồ sơ này không thuộc về bạn'); END IF;
    IF NOT fn_DonDangXuLy(v_TrangThai) THEN
        CALL sp_BaoLoi(CONCAT('Hồ sơ đang ở trạng thái "', fn_NhanTrangThaiDon(v_TrangThai), '" nên không thể hủy'));
    END IF;

    UPDATE DonDangKy SET TrangThai = 'DA_HUY', NgayCapNhat = NOW() WHERE MaDon = p_MaDon;
    CALL sp_GhiLichSuDangKy(p_MaDon, 'Sinh viên hủy hồ sơ', fn_TenDangNhapSinhVien(v_MaSinhVien), NULL);
    COMMIT;
END$$

-- Đổi trạng thái đơn theo luồng (nội bộ): phải đang ở trạng thái p_Tu mới được chuyển sang p_Den
CREATE PROCEDURE sp_DoiTrangThaiDonNoiBo(
    IN p_MaDon INT, IN p_Tu VARCHAR(30), IN p_Den VARCHAR(30), IN p_HanhDong VARCHAR(100),
    IN p_NguoiXuLy VARCHAR(100), IN p_GhiChu VARCHAR(2000))
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    SELECT TrangThai INTO v_TrangThai FROM DonDangKy WHERE MaDon = p_MaDon FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hồ sơ đăng ký'); END IF;
    IF v_TrangThai <> p_Tu THEN
        CALL sp_BaoLoi(CONCAT('Hồ sơ đang ở trạng thái "', fn_NhanTrangThaiDon(v_TrangThai),
                              '" nên không thể thực hiện thao tác này'));
    END IF;
    UPDATE DonDangKy
       SET TrangThai = p_Den, GhiChuXuLy = NULLIF(LEFT(TRIM(p_GhiChu), 500), ''), NgayCapNhat = NOW()
     WHERE MaDon = p_MaDon;
    CALL sp_GhiLichSuDangKy(p_MaDon, p_HanhDong, p_NguoiXuLy, p_GhiChu);
END$$

-- Nhân viên quản lý: tiếp nhận hồ sơ
CREATE PROCEDURE sp_TiepNhanDon(IN p_MaNhanVien INT, IN p_MaDon INT, IN p_GhiChu VARCHAR(500))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);
    CALL sp_DoiTrangThaiDonNoiBo(p_MaDon, 'CHO_KIEM_TRA', 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ',
                                 fn_TenDangNhapNhanVien(p_MaNhanVien), p_GhiChu);
    COMMIT;
END$$

-- Nhân viên quản lý: yêu cầu sinh viên bổ sung (bắt buộc ghi nội dung)
CREATE PROCEDURE sp_YeuCauBoSungDon(IN p_MaNhanVien INT, IN p_MaDon INT, IN p_GhiChu VARCHAR(500))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);
    IF p_GhiChu IS NULL OR TRIM(p_GhiChu) = '' THEN
        CALL sp_BaoLoi('Vui lòng nhập nội dung cần sinh viên bổ sung');
    END IF;
    CALL sp_DoiTrangThaiDonNoiBo(p_MaDon, 'DA_TIEP_NHAN', 'CAN_BO_SUNG', 'Yêu cầu bổ sung hồ sơ',
                                 fn_TenDangNhapNhanVien(p_MaNhanVien), p_GhiChu);
    COMMIT;
END$$

-- Nhân viên quản lý: chuyển hồ sơ trình Ban quản lý duyệt
CREATE PROCEDURE sp_ChuyenTrinhDuyetDon(IN p_MaNhanVien INT, IN p_MaDon INT, IN p_GhiChu VARCHAR(500))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);
    CALL sp_DoiTrangThaiDonNoiBo(p_MaDon, 'DA_TIEP_NHAN', 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt',
                                 fn_TenDangNhapNhanVien(p_MaNhanVien), p_GhiChu);
    COMMIT;
END$$

-- Ban quản lý: phê duyệt
CREATE PROCEDURE sp_PheDuyetDon(IN p_MaNhanVien INT, IN p_MaDon INT, IN p_GhiChu VARCHAR(500))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    CALL sp_DoiTrangThaiDonNoiBo(p_MaDon, 'CHO_DUYET', 'DA_DUYET', 'Phê duyệt hồ sơ',
                                 fn_TenDangNhapNhanVien(p_MaNhanVien), p_GhiChu);
    COMMIT;
END$$

-- Ban quản lý: từ chối (bắt buộc ghi lý do)
CREATE PROCEDURE sp_TuChoiDon(IN p_MaNhanVien INT, IN p_MaDon INT, IN p_LyDo VARCHAR(500))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    IF p_LyDo IS NULL OR TRIM(p_LyDo) = '' THEN CALL sp_BaoLoi('Vui lòng nhập lý do từ chối'); END IF;
    CALL sp_DoiTrangThaiDonNoiBo(p_MaDon, 'CHO_DUYET', 'TU_CHOI', 'Từ chối hồ sơ',
                                 fn_TenDangNhapNhanVien(p_MaNhanVien), p_LyDo);
    COMMIT;
END$$

-- Danh sách hồ sơ cho nhân viên quản lý / Ban quản lý. p_TrangThai rỗng hoặc không hợp lệ = mọi trạng thái;
-- p_TuKhoa tìm theo họ tên / MSSV
CREATE PROCEDURE sp_TimDonDangKy(IN p_MaNhanVien INT, IN p_TrangThai VARCHAR(30), IN p_TuKhoa VARCHAR(100))
BEGIN
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');
    IF p_TrangThai IS NULL OR p_TrangThai NOT IN ('CHO_KIEM_TRA', 'DA_TIEP_NHAN', 'CAN_BO_SUNG', 'CHO_DUYET',
                                                  'DA_DUYET', 'TU_CHOI', 'DA_BO_TRI', 'DA_HUY') THEN
        SET p_TrangThai = '';
    END IF;
    SELECT d.*
      FROM v_DonDangKyChiTiet d
     WHERE (p_TrangThai = '' OR d.TrangThai = p_TrangThai)
       AND (COALESCE(TRIM(p_TuKhoa), '') = ''
            OR d.HoTen LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
            OR d.MaSoSinhVien LIKE CONCAT('%', TRIM(p_TuKhoa), '%'))
     ORDER BY d.NgayGui DESC;
END$$

DELIMITER ;


-- ---------------------------------------------------------------------
-- 10.3 QUẢN LÝ PHÒNG: bố trí, trả, chuyển
-- Sĩ số và trạng thái phòng do trigger của PhanBoPhong tự cập nhật.
-- ---------------------------------------------------------------------
DELIMITER $$

-- Bố trí phòng (nội bộ): phòng còn chỗ, sinh viên chưa ở phòng nào. Quay lại phòng cũ thì mở lại dòng cũ.
CREATE PROCEDURE sp_BoTriPhongNoiBo(IN p_MaPhong VARCHAR(20), IN p_MaSinhVien INT)
BEGIN
    DECLARE v_MaPhong VARCHAR(20);
    DECLARE v_MaSinhVien INT;
    DECLARE v_PhongDangO VARCHAR(20);

    SELECT MaPhong INTO v_MaPhong FROM Phong WHERE MaPhong = p_MaPhong FOR UPDATE;
    IF v_MaPhong IS NULL THEN CALL sp_BaoLoi('Phòng không tồn tại'); END IF;
    IF NOT fn_PhongNhanDuocThem(p_MaPhong) THEN
        CALL sp_BaoLoi('Không thể bố trí: phòng đã đầy hoặc đang sửa chữa / bảo trì');
    END IF;

    SELECT MaSinhVien INTO v_MaSinhVien FROM SinhVien WHERE MaSinhVien = p_MaSinhVien;
    IF v_MaSinhVien IS NULL THEN CALL sp_BaoLoi('Không tìm thấy sinh viên'); END IF;

    -- Một sinh viên chỉ được ở một phòng tại một thời điểm
    SET v_PhongDangO = fn_MaPhongDangO(p_MaSinhVien);
    IF v_PhongDangO IS NOT NULL THEN
        CALL sp_BaoLoi(CONCAT('Không thể bố trí: sinh viên đang ở phòng ', v_PhongDangO));
    END IF;

    IF EXISTS (SELECT 1 FROM PhanBoPhong WHERE MaPhong = p_MaPhong AND MaSinhVien = p_MaSinhVien) THEN
        UPDATE PhanBoPhong SET NgayVao = CURDATE(), NgayRa = NULL, TrangThai = 'Đang lưu trú'
         WHERE MaPhong = p_MaPhong AND MaSinhVien = p_MaSinhVien;
    ELSE
        INSERT INTO PhanBoPhong (MaPhong, MaSinhVien, NgayVao, NgayRa, TrangThai)
        VALUES (p_MaPhong, p_MaSinhVien, CURDATE(), NULL, 'Đang lưu trú');
    END IF;
END$$

-- Bố trí phòng cho sinh viên đã có hồ sơ được phê duyệt; hồ sơ chuyển sang "Đã bố trí phòng"
CREATE PROCEDURE sp_BoTriPhong(IN p_MaNhanVien INT, IN p_MaPhong VARCHAR(20), IN p_MaSinhVien INT)
BEGIN
    DECLARE v_MaDon INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');

    SELECT MaDon INTO v_MaDon FROM DonDangKy
     WHERE MaSinhVien = p_MaSinhVien AND TrangThai = 'DA_DUYET'
     ORDER BY NgayCapNhat DESC, MaDon DESC LIMIT 1 FOR UPDATE;
    IF v_MaDon IS NULL THEN
        CALL sp_BaoLoi('Sinh viên này chưa có hồ sơ đăng ký được phê duyệt nên chưa thể bố trí phòng!');
    END IF;

    CALL sp_BoTriPhongNoiBo(p_MaPhong, p_MaSinhVien);

    UPDATE DonDangKy SET TrangThai = 'DA_BO_TRI', NgayCapNhat = NOW() WHERE MaDon = v_MaDon;
    CALL sp_GhiLichSuDangKy(v_MaDon, CONCAT('Bố trí phòng ', p_MaPhong), fn_TenDangNhapNhanVien(p_MaNhanVien), NULL);
    COMMIT;
END$$

-- Trả phòng (nội bộ, chưa ghi nhật ký): đóng dòng phân bổ đang lưu trú của sinh viên tại phòng này
CREATE PROCEDURE sp_TraPhongNoiBo(IN p_MaPhong VARCHAR(20), IN p_MaSinhVien INT)
BEGIN
    IF NOT fn_PhongThuocSinhVien(p_MaSinhVien, p_MaPhong) THEN
        CALL sp_BaoLoi('Sinh viên không đang lưu trú tại phòng này');
    END IF;
    UPDATE PhanBoPhong
       SET NgayRa = GREATEST(CURDATE(), NgayVao), TrangThai = 'Đã trả phòng'
     WHERE MaPhong = p_MaPhong AND MaSinhVien = p_MaSinhVien;
END$$

-- Trả phòng + ghi "Lịch sử xử lý" (nội bộ; dùng khi trả phòng độc lập hoặc khi hủy hợp đồng)
CREATE PROCEDURE sp_TraPhongGhiNhatKyNoiBo(IN p_MaPhong VARCHAR(20), IN p_MaSinhVien INT, IN p_NguoiXuLy VARCHAR(100))
BEGIN
    DECLARE v_NgayRa DATE;
    CALL sp_TraPhongNoiBo(p_MaPhong, p_MaSinhVien);
    SELECT NgayRa INTO v_NgayRa FROM PhanBoPhong WHERE MaPhong = p_MaPhong AND MaSinhVien = p_MaSinhVien;
    CALL sp_GhiNhatKy('PHONG', p_MaSinhVien, NULL, CONCAT('Trả phòng ', p_MaPhong), 'Đã trả phòng', 'warning',
                      p_NguoiXuLy, CONCAT('Ngày ra: ', DATE_FORMAT(v_NgayRa, '%d/%m/%Y')));
END$$

-- Chuyển phòng (nội bộ). Kiểm tra phòng đích TRƯỚC khi trả phòng cũ để sinh viên không bao giờ mất chỗ ở cũ
-- mà không vào được phòng mới.
CREATE PROCEDURE sp_ChuyenPhongNoiBo(IN p_MaSinhVien INT, IN p_MaPhongMoi VARCHAR(20), IN p_NguoiXuLy VARCHAR(100))
BEGIN
    DECLARE v_PhongCu VARCHAR(20);
    SET v_PhongCu = fn_MaPhongDangO(p_MaSinhVien);
    IF v_PhongCu IS NULL THEN CALL sp_BaoLoi('Sinh viên hiện không lưu trú ở phòng nào'); END IF;
    IF v_PhongCu = p_MaPhongMoi THEN CALL sp_BaoLoi('Sinh viên đang ở phòng này rồi, hãy chọn phòng khác'); END IF;
    IF NOT fn_PhongNhanDuocThem(p_MaPhongMoi) THEN
        CALL sp_BaoLoi(CONCAT('Không thể chuyển sang phòng ', p_MaPhongMoi, ' (phòng đã đầy hoặc đang sửa chữa)'));
    END IF;

    CALL sp_TraPhongNoiBo(v_PhongCu, p_MaSinhVien);
    CALL sp_BoTriPhongNoiBo(p_MaPhongMoi, p_MaSinhVien);
    CALL sp_GhiNhatKy('PHONG', p_MaSinhVien, NULL, CONCAT('Chuyển phòng ', v_PhongCu, ' → ', p_MaPhongMoi),
                      'Đang lưu trú', 'info', p_NguoiXuLy, NULL);
END$$

-- Nhân viên quản lý / Ban quản lý: trả phòng cho sinh viên
CREATE PROCEDURE sp_TraPhong(IN p_MaNhanVien INT, IN p_MaPhong VARCHAR(20), IN p_MaSinhVien INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');
    CALL sp_TraPhongGhiNhatKyNoiBo(p_MaPhong, p_MaSinhVien, fn_TenDangNhapNhanVien(p_MaNhanVien));
    COMMIT;
END$$

-- Nhân viên quản lý / Ban quản lý: chuyển sinh viên sang phòng khác
CREATE PROCEDURE sp_ChuyenPhong(IN p_MaNhanVien INT, IN p_MaSinhVien INT, IN p_MaPhongMoi VARCHAR(20))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');
    CALL sp_ChuyenPhongNoiBo(p_MaSinhVien, p_MaPhongMoi, fn_TenDangNhapNhanVien(p_MaNhanVien));
    COMMIT;
END$$

-- Trang "Phòng của tôi": (1) phòng đang ở, (2) danh sách bạn cùng phòng. Rỗng nếu chưa được bố trí phòng.
CREATE PROCEDURE sp_PhongCuaToi(IN p_MaSinhVien INT)
BEGIN
    DECLARE v_MaPhong VARCHAR(20);
    SET v_MaPhong = fn_MaPhongDangO(p_MaSinhVien);

    SELECT pb.MaPhong, p.TenPhong, t.TenToaNha, lp.TenLoai, p.SucChua, p.SoNguoiHienTai, pb.NgayVao, pb.TrangThai
      FROM PhanBoPhong pb
      JOIN Phong p ON p.MaPhong = pb.MaPhong
      JOIN ToaNha t ON t.MaToaNha = p.MaToaNha
      JOIN LoaiPhong lp ON lp.MaLoaiPhong = p.MaLoaiPhong
     WHERE pb.MaSinhVien = p_MaSinhVien AND pb.MaPhong = v_MaPhong AND pb.TrangThai = 'Đang lưu trú';

    SELECT s.MaSinhVien, s.MaSoSinhVien, s.HoTen, s.Lop, s.Khoa
      FROM PhanBoPhong pb JOIN SinhVien s ON s.MaSinhVien = pb.MaSinhVien
     WHERE pb.MaPhong = v_MaPhong AND pb.TrangThai = 'Đang lưu trú' AND pb.MaSinhVien <> p_MaSinhVien
     ORDER BY s.HoTen;
END$$

DELIMITER ;


-- ---------------------------------------------------------------------
-- 10.4 HỢP ĐỒNG (luồng ký 2 bước)
-- Chờ sinh viên xác nhận -> Sinh viên đã đồng ý -> Chờ duyệt -> Hiệu lực
-- ---------------------------------------------------------------------
DELIMITER $$

-- Kiểm tra nội dung hợp đồng (nội bộ)
CREATE PROCEDURE sp_KiemTraThongTinHopDong(IN p_NgayBatDau DATE, IN p_NgayKetThuc DATE, IN p_GiaThue DECIMAL(18,2))
BEGIN
    IF p_NgayBatDau IS NULL OR p_NgayKetThuc IS NULL THEN
        CALL sp_BaoLoi('Vui lòng nhập đầy đủ ngày bắt đầu và ngày kết thúc');
    END IF;
    IF p_NgayKetThuc <= p_NgayBatDau THEN CALL sp_BaoLoi('Ngày kết thúc phải sau ngày bắt đầu'); END IF;
    IF p_GiaThue IS NULL OR p_GiaThue <= 0 THEN CALL sp_BaoLoi('Giá thuê phải lớn hơn 0'); END IF;
END$$

-- Kiểm tra lý do bắt buộc, tối đa 500 ký tự (nội bộ)
CREATE PROCEDURE sp_KiemTraLyDo(IN p_LyDo VARCHAR(2000), IN p_ThongBaoThieu VARCHAR(128))
BEGIN
    IF p_LyDo IS NULL OR TRIM(p_LyDo) = '' THEN CALL sp_BaoLoi(p_ThongBaoThieu); END IF;
    IF CHAR_LENGTH(TRIM(p_LyDo)) > 500 THEN CALL sp_BaoLoi('Lý do tối đa 500 ký tự'); END IF;
END$$

-- Nhân viên quản lý soạn hợp đồng nháp cho sinh viên đang lưu trú, gửi sinh viên xem xét
CREATE PROCEDURE sp_LapHopDong(
    IN p_MaNhanVien INT, IN p_MaSinhVien INT, IN p_NgayBatDau DATE, IN p_NgayKetThuc DATE,
    IN p_GiaThue DECIMAL(18,2), OUT p_MaHopDong INT)
BEGIN
    DECLARE v_HoTen VARCHAR(100);
    DECLARE v_MaPhong VARCHAR(20);
    DECLARE v_Nguoi VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);
    CALL sp_KiemTraThongTinHopDong(p_NgayBatDau, p_NgayKetThuc, p_GiaThue);

    SELECT HoTen INTO v_HoTen FROM SinhVien WHERE MaSinhVien = p_MaSinhVien FOR UPDATE;
    IF v_HoTen IS NULL THEN CALL sp_BaoLoi('Không tìm thấy sinh viên'); END IF;
    SET v_MaPhong = fn_MaPhongDangO(p_MaSinhVien);
    IF v_MaPhong IS NULL THEN
        CALL sp_BaoLoi(CONCAT('Sinh viên ', v_HoTen, ' chưa được bố trí phòng nên chưa thể lập hợp đồng'));
    END IF;
    IF fn_SinhVienCoHopDongMo(p_MaSinhVien) THEN
        CALL sp_BaoLoi(CONCAT('Sinh viên ', v_HoTen, ' đã có hợp đồng đang chờ ký hoặc đang hiệu lực'));
    END IF;

    SET v_Nguoi = fn_TenDangNhapNhanVien(p_MaNhanVien);
    INSERT INTO HopDong (MaSinhVien, MaPhong, NgayBatDau, NgayKetThuc, GiaThue, TrangThai, NgayLap, NguoiLap)
    VALUES (p_MaSinhVien, v_MaPhong, p_NgayBatDau, p_NgayKetThuc, p_GiaThue, 'Chờ sinh viên xác nhận', CURDATE(), v_Nguoi);
    SET p_MaHopDong = LAST_INSERT_ID();

    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'info',
                             fn_MoTaHopDong(p_MaHopDong), v_Nguoi);
    COMMIT;
END$$

-- Sửa hợp đồng chưa được hai bên đồng ý; sau khi sửa gửi lại sinh viên xác nhận
CREATE PROCEDURE sp_CapNhatHopDong(
    IN p_MaNhanVien INT, IN p_MaHopDong INT, IN p_NgayBatDau DATE, IN p_NgayKetThuc DATE, IN p_GiaThue DECIMAL(18,2))
BEGIN
    DECLARE v_TrangThai VARCHAR(50);
    DECLARE v_Nguoi VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);

    SELECT TrangThai INTO v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hợp đồng'); END IF;
    IF NOT fn_HopDongChoPhepSua(v_TrangThai) THEN
        CALL sp_BaoLoi(CONCAT('Hợp đồng đang ở trạng thái "', v_TrangThai, '" nên không thể chỉnh sửa'));
    END IF;
    CALL sp_KiemTraThongTinHopDong(p_NgayBatDau, p_NgayKetThuc, p_GiaThue);

    SET v_Nguoi = fn_TenDangNhapNhanVien(p_MaNhanVien);
    UPDATE HopDong
       SET NgayBatDau = p_NgayBatDau, NgayKetThuc = p_NgayKetThuc, GiaThue = p_GiaThue,
           TrangThai = 'Chờ sinh viên xác nhận', LyDo = NULL, DeXuatNgayBatDau = NULL, DeXuatNgayKetThuc = NULL,
           NgayLap = CURDATE(), NguoiLap = v_Nguoi
     WHERE MaHopDong = p_MaHopDong;

    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Sửa hợp đồng, gửi lại sinh viên xem xét', 'info',
                             fn_MoTaHopDong(p_MaHopDong), v_Nguoi);
    COMMIT;
END$$

-- Xóa hợp đồng chưa có hiệu lực (nhật ký được giữ lại)
CREATE PROCEDURE sp_XoaHopDong(IN p_MaNhanVien INT, IN p_MaHopDong INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);

    SELECT TrangThai INTO v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hợp đồng'); END IF;
    IF NOT fn_HopDongChoPhepXoa(v_TrangThai) THEN
        CALL sp_BaoLoi('Chỉ được xóa hợp đồng chưa có hiệu lực (chờ sinh viên, đề nghị sửa, đã đồng ý hoặc bị từ chối)');
    END IF;

    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Nhân viên xóa hợp đồng nháp', 'muted',
                             CONCAT('Hợp đồng #', p_MaHopDong, ' (', v_TrangThai, ')'),
                             fn_TenDangNhapNhanVien(p_MaNhanVien));
    DELETE FROM HopDong WHERE MaHopDong = p_MaHopDong;
    COMMIT;
END$$

-- Sinh viên đồng ý nội dung hợp đồng (chưa có hiệu lực: còn phải lập chính thức và được duyệt)
CREATE PROCEDURE sp_SinhVienDongYHopDong(IN p_MaHopDong INT, IN p_MaSinhVien INT)
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_TrangThai VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;

    SELECT MaSinhVien, TrangThai INTO v_MaSinhVien, v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong FOR UPDATE;
    IF v_MaSinhVien IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hợp đồng'); END IF;
    IF NOT (v_MaSinhVien <=> p_MaSinhVien) THEN CALL sp_BaoLoi('Hợp đồng này không thuộc về bạn'); END IF;
    IF v_TrangThai <> 'Chờ sinh viên xác nhận' THEN
        CALL sp_BaoLoi('Hợp đồng không ở trạng thái chờ bạn xem xét');
    END IF;

    UPDATE HopDong
       SET TrangThai = 'Sinh viên đã đồng ý', LyDo = NULL, DeXuatNgayBatDau = NULL, DeXuatNgayKetThuc = NULL
     WHERE MaHopDong = p_MaHopDong;
    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Sinh viên đồng ý ký hợp đồng', 'success',
                             'Chờ nhân viên quản lý lập hợp đồng chính thức', fn_TenDangNhapSinhVien(p_MaSinhVien));
    COMMIT;
END$$

-- Sinh viên đề nghị sửa hợp đồng (bắt buộc lý do; thời hạn mong muốn là tùy chọn)
CREATE PROCEDURE sp_SinhVienDeNghiSuaHopDong(
    IN p_MaHopDong INT, IN p_MaSinhVien INT, IN p_LyDo VARCHAR(500),
    IN p_DeXuatBatDau DATE, IN p_DeXuatKetThuc DATE)
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_TrangThai VARCHAR(50);
    DECLARE v_GhiChu VARCHAR(500);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_KiemTraLyDo(p_LyDo, 'Vui lòng nhập lý do đề nghị sửa hợp đồng');

    SELECT MaSinhVien, TrangThai INTO v_MaSinhVien, v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong FOR UPDATE;
    IF v_MaSinhVien IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hợp đồng'); END IF;
    IF NOT (v_MaSinhVien <=> p_MaSinhVien) THEN CALL sp_BaoLoi('Hợp đồng này không thuộc về bạn'); END IF;
    IF v_TrangThai <> 'Chờ sinh viên xác nhận' THEN
        CALL sp_BaoLoi('Hợp đồng không ở trạng thái chờ bạn xem xét');
    END IF;
    IF p_DeXuatBatDau IS NOT NULL AND p_DeXuatKetThuc IS NOT NULL AND p_DeXuatKetThuc <= p_DeXuatBatDau THEN
        CALL sp_BaoLoi('Ngày kết thúc đề nghị phải sau ngày bắt đầu đề nghị');
    END IF;

    UPDATE HopDong
       SET TrangThai = 'Sinh viên đề nghị sửa', LyDo = TRIM(p_LyDo),
           DeXuatNgayBatDau = p_DeXuatBatDau, DeXuatNgayKetThuc = p_DeXuatKetThuc
     WHERE MaHopDong = p_MaHopDong;

    SET v_GhiChu = CONCAT('Lý do: ', TRIM(p_LyDo));
    IF p_DeXuatBatDau IS NOT NULL OR p_DeXuatKetThuc IS NOT NULL THEN
        SET v_GhiChu = CONCAT(v_GhiChu, ' | Thời hạn đề nghị: ',
                              COALESCE(DATE_FORMAT(p_DeXuatBatDau, '%d/%m/%Y'), 'giữ nguyên'), ' → ',
                              COALESCE(DATE_FORMAT(p_DeXuatKetThuc, '%d/%m/%Y'), 'giữ nguyên'));
    END IF;
    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Sinh viên đề nghị sửa hợp đồng', 'warning', v_GhiChu,
                             fn_TenDangNhapSinhVien(p_MaSinhVien));
    COMMIT;
END$$

-- Sau khi sinh viên đồng ý, nhân viên lập hợp đồng chính thức và chuyển Ban quản lý duyệt
CREATE PROCEDURE sp_LapHopDongChinhThuc(IN p_MaNhanVien INT, IN p_MaHopDong INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(50);
    DECLARE v_Nguoi VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);

    SELECT TrangThai INTO v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hợp đồng'); END IF;
    IF v_TrangThai <> 'Sinh viên đã đồng ý' THEN
        CALL sp_BaoLoi('Chỉ lập hợp đồng chính thức khi sinh viên đã đồng ý');
    END IF;

    SET v_Nguoi = fn_TenDangNhapNhanVien(p_MaNhanVien);
    UPDATE HopDong SET TrangThai = 'Chờ duyệt', NgayLap = CURDATE(), NguoiLap = v_Nguoi WHERE MaHopDong = p_MaHopDong;
    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'primary',
                             fn_MoTaHopDong(p_MaHopDong), v_Nguoi);
    COMMIT;
END$$

-- Ban quản lý duyệt hợp đồng -> có hiệu lực
CREATE PROCEDURE sp_DuyetHopDong(IN p_MaNhanVien INT, IN p_MaHopDong INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);

    SELECT TrangThai INTO v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hợp đồng'); END IF;
    IF v_TrangThai <> 'Chờ duyệt' THEN CALL sp_BaoLoi('Hợp đồng không ở trạng thái chờ duyệt'); END IF;

    UPDATE HopDong SET TrangThai = 'Hiệu lực', LyDo = NULL WHERE MaHopDong = p_MaHopDong;
    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Ban quản lý duyệt hợp đồng', 'success', 'Hợp đồng có hiệu lực',
                             fn_TenDangNhapNhanVien(p_MaNhanVien));
    COMMIT;
END$$

-- Ban quản lý từ chối hợp đồng (bắt buộc lý do) -> nhân viên sửa lại
CREATE PROCEDURE sp_TuChoiHopDong(IN p_MaNhanVien INT, IN p_MaHopDong INT, IN p_LyDo VARCHAR(500))
BEGIN
    DECLARE v_TrangThai VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    CALL sp_KiemTraLyDo(p_LyDo, 'Vui lòng nhập lý do từ chối hợp đồng');

    SELECT TrangThai INTO v_TrangThai FROM HopDong WHERE MaHopDong = p_MaHopDong FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hợp đồng'); END IF;
    IF v_TrangThai <> 'Chờ duyệt' THEN CALL sp_BaoLoi('Hợp đồng không ở trạng thái chờ duyệt'); END IF;

    UPDATE HopDong SET TrangThai = 'Ban quản lý từ chối', LyDo = TRIM(p_LyDo) WHERE MaHopDong = p_MaHopDong;
    CALL sp_GhiNhatKyHopDong(p_MaHopDong, 'Ban quản lý từ chối hợp đồng', 'danger', CONCAT('Lý do: ', TRIM(p_LyDo)),
                             fn_TenDangNhapNhanVien(p_MaNhanVien));
    COMMIT;
END$$

-- Sinh viên gửi yêu cầu gia hạn / hủy / chuyển phòng (cần hợp đồng đang hiệu lực, mỗi hợp đồng 1 yêu cầu chờ duyệt)
CREATE PROCEDURE sp_GuiYeuCauHopDong(
    IN p_MaSinhVien INT, IN p_Loai VARCHAR(20), IN p_LyDo VARCHAR(500),
    IN p_SoThang INT, IN p_MaPhongMoi VARCHAR(20), OUT p_MaYeuCau INT)
BEGIN
    DECLARE v_MaHopDong INT;
    DECLARE v_MaPhong VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_KiemTraLyDo(p_LyDo, 'Vui lòng nhập lý do gửi yêu cầu');

    SET v_MaHopDong = fn_HopDongHieuLucCuaSinhVien(p_MaSinhVien);
    IF v_MaHopDong IS NULL THEN
        CALL sp_BaoLoi('Bạn chưa có hợp đồng đang hiệu lực nên chưa thể gửi yêu cầu');
    END IF;
    SELECT MaPhong INTO v_MaPhong FROM HopDong WHERE MaHopDong = v_MaHopDong FOR UPDATE;
    IF EXISTS (SELECT 1 FROM YeuCauHopDong WHERE MaHopDong = v_MaHopDong AND TrangThai = 'CHO_DUYET') THEN
        CALL sp_BaoLoi('Hợp đồng đang có yêu cầu chờ duyệt. Hãy chờ kết quả trước khi gửi yêu cầu mới');
    END IF;

    SET p_MaPhongMoi = NULLIF(TRIM(p_MaPhongMoi), '');
    IF p_Loai = 'GIA_HAN' THEN
        IF p_SoThang IS NULL OR p_SoThang < 1 OR p_SoThang > 12 THEN
            CALL sp_BaoLoi('Số tháng gia hạn phải từ 1 đến 12');
        END IF;
        SET p_MaPhongMoi = NULL;
    ELSEIF p_Loai = 'HUY' THEN
        SET p_SoThang = NULL;
        SET p_MaPhongMoi = NULL;
    ELSEIF p_Loai = 'CHUYEN_PHONG' THEN
        IF p_MaPhongMoi IS NULL THEN CALL sp_BaoLoi('Vui lòng chọn phòng muốn chuyển đến'); END IF;
        IF p_MaPhongMoi = v_MaPhong THEN CALL sp_BaoLoi('Bạn đang ở phòng này rồi, hãy chọn phòng khác'); END IF;
        IF NOT fn_PhongNhanDuocThem(p_MaPhongMoi) THEN
            CALL sp_BaoLoi(CONCAT('Phòng ', p_MaPhongMoi, ' không còn chỗ hoặc không nhận thêm người'));
        END IF;
        SET p_SoThang = NULL;
    ELSE
        CALL sp_BaoLoi('Loại yêu cầu không hợp lệ');
    END IF;

    INSERT INTO YeuCauHopDong (MaHopDong, MaSinhVien, Loai, LyDo, SoThangGiaHan, MaPhongMoi, TrangThai, NgayGui)
    VALUES (v_MaHopDong, p_MaSinhVien, p_Loai, TRIM(p_LyDo), p_SoThang, p_MaPhongMoi, 'CHO_DUYET', NOW());
    SET p_MaYeuCau = LAST_INSERT_ID();

    CALL sp_GhiNhatKy('YEU_CAU', p_MaSinhVien, v_MaHopDong,
                      CONCAT('Sinh viên gửi yêu cầu ', LOWER(fn_NhanLoaiYeuCau(p_Loai))), 'Chờ duyệt', 'primary',
                      fn_TenDangNhapSinhVien(p_MaSinhVien), fn_MoTaYeuCau(p_MaYeuCau));
    COMMIT;
END$$

-- Ban quản lý duyệt yêu cầu: gia hạn (cộng tháng), hủy (trả phòng + hủy hợp đồng), chuyển phòng
CREATE PROCEDURE sp_DuyetYeuCauHopDong(IN p_MaNhanVien INT, IN p_MaYeuCau INT)
BEGIN
    DECLARE v_MaHopDong INT;
    DECLARE v_MaSinhVien INT;
    DECLARE v_Loai VARCHAR(20);
    DECLARE v_TrangThaiYC VARCHAR(20);
    DECLARE v_SoThang INT;
    DECLARE v_PhongMoi VARCHAR(20);
    DECLARE v_LyDo VARCHAR(500);
    DECLARE v_TrangThaiHD VARCHAR(50);
    DECLARE v_Phong VARCHAR(20);
    DECLARE v_Nguoi VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    SET v_Nguoi = fn_TenDangNhapNhanVien(p_MaNhanVien);

    SELECT MaHopDong, MaSinhVien, Loai, TrangThai, SoThangGiaHan, MaPhongMoi, LyDo
      INTO v_MaHopDong, v_MaSinhVien, v_Loai, v_TrangThaiYC, v_SoThang, v_PhongMoi, v_LyDo
      FROM YeuCauHopDong WHERE MaYeuCau = p_MaYeuCau FOR UPDATE;
    IF v_MaHopDong IS NULL THEN CALL sp_BaoLoi('Không tìm thấy yêu cầu'); END IF;
    IF v_TrangThaiYC <> 'CHO_DUYET' THEN CALL sp_BaoLoi('Yêu cầu này đã được xử lý'); END IF;

    SELECT TrangThai INTO v_TrangThaiHD FROM HopDong WHERE MaHopDong = v_MaHopDong FOR UPDATE;
    IF NOT fn_HopDongDangHieuLuc(v_TrangThaiHD) THEN
        CALL sp_BaoLoi('Hợp đồng không còn hiệu lực nên không thể thực hiện yêu cầu này');
    END IF;

    IF v_Loai = 'GIA_HAN' THEN
        UPDATE HopDong SET NgayKetThuc = DATE_ADD(NgayKetThuc, INTERVAL v_SoThang MONTH), TrangThai = 'Gia hạn'
         WHERE MaHopDong = v_MaHopDong;
    ELSEIF v_Loai = 'HUY' THEN
        SET v_Phong = fn_MaPhongDangO(v_MaSinhVien);
        IF v_Phong IS NOT NULL THEN
            CALL sp_TraPhongGhiNhatKyNoiBo(v_Phong, v_MaSinhVien, v_Nguoi);
        END IF;
        UPDATE HopDong SET TrangThai = 'Đã hủy', LyDo = v_LyDo WHERE MaHopDong = v_MaHopDong;
    ELSEIF v_Loai = 'CHUYEN_PHONG' THEN
        CALL sp_ChuyenPhongNoiBo(v_MaSinhVien, v_PhongMoi, v_Nguoi);
        UPDATE HopDong SET MaPhong = v_PhongMoi WHERE MaHopDong = v_MaHopDong;
    ELSE
        CALL sp_BaoLoi('Loại yêu cầu không hợp lệ');
    END IF;

    UPDATE YeuCauHopDong SET TrangThai = 'DA_DUYET', NguoiDuyet = v_Nguoi, NgayDuyet = NOW(), GhiChuDuyet = NULL
     WHERE MaYeuCau = p_MaYeuCau;
    CALL sp_GhiNhatKy('YEU_CAU', v_MaSinhVien, v_MaHopDong,
                      CONCAT('Ban quản lý duyệt yêu cầu ', LOWER(fn_NhanLoaiYeuCau(v_Loai))), 'Đã duyệt', 'success',
                      v_Nguoi, fn_MoTaYeuCau(p_MaYeuCau));
    COMMIT;
END$$

-- Ban quản lý từ chối yêu cầu (bắt buộc lý do)
CREATE PROCEDURE sp_TuChoiYeuCauHopDong(IN p_MaNhanVien INT, IN p_MaYeuCau INT, IN p_LyDo VARCHAR(500))
BEGIN
    DECLARE v_MaHopDong INT;
    DECLARE v_MaSinhVien INT;
    DECLARE v_Loai VARCHAR(20);
    DECLARE v_TrangThaiYC VARCHAR(20);
    DECLARE v_Nguoi VARCHAR(50);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    CALL sp_KiemTraLyDo(p_LyDo, 'Vui lòng nhập lý do từ chối yêu cầu');
    SET v_Nguoi = fn_TenDangNhapNhanVien(p_MaNhanVien);

    SELECT MaHopDong, MaSinhVien, Loai, TrangThai INTO v_MaHopDong, v_MaSinhVien, v_Loai, v_TrangThaiYC
      FROM YeuCauHopDong WHERE MaYeuCau = p_MaYeuCau FOR UPDATE;
    IF v_MaHopDong IS NULL THEN CALL sp_BaoLoi('Không tìm thấy yêu cầu'); END IF;
    IF v_TrangThaiYC <> 'CHO_DUYET' THEN CALL sp_BaoLoi('Yêu cầu này đã được xử lý'); END IF;

    UPDATE YeuCauHopDong SET TrangThai = 'TU_CHOI', NguoiDuyet = v_Nguoi, NgayDuyet = NOW(), GhiChuDuyet = TRIM(p_LyDo)
     WHERE MaYeuCau = p_MaYeuCau;
    CALL sp_GhiNhatKy('YEU_CAU', v_MaSinhVien, v_MaHopDong,
                      CONCAT('Ban quản lý từ chối yêu cầu ', LOWER(fn_NhanLoaiYeuCau(v_Loai))), 'Bị từ chối', 'danger',
                      v_Nguoi, CONCAT('Lý do: ', TRIM(p_LyDo)));
    COMMIT;
END$$


-- ---------------------------------------------------------------------
-- 10.5 THU PHÍ: hóa đơn - thanh toán - biên lai
-- ---------------------------------------------------------------------

-- Kiểm tra một dòng chi tiết hóa đơn (nội bộ)
CREATE PROCEDURE sp_KiemTraDongChiTiet(IN p_LoaiKhoan VARCHAR(20), IN p_SoLuong DECIMAL(10,2), IN p_DonGia DECIMAL(12,2))
BEGIN
    IF p_LoaiKhoan IS NULL OR p_LoaiKhoan NOT IN ('PHONG','DIEN','NUOC','WIFI','BAO_TRI','VI_PHAM','KHAC') THEN
        CALL sp_BaoLoi('Loại khoản thu không hợp lệ');
    END IF;
    IF p_SoLuong IS NULL OR p_SoLuong <= 0 THEN CALL sp_BaoLoi('Số lượng phải lớn hơn 0'); END IF;
    IF p_DonGia IS NULL OR p_DonGia < 0 THEN CALL sp_BaoLoi('Đơn giá không được âm'); END IF;
END$$

-- Lập hóa đơn kèm dòng chi tiết đầu tiên (các dòng tiếp theo thêm bằng sp_ThemChiTietHoaDon).
-- Hợp đồng luôn lấy từ hệ thống; kỳ thu phải nằm trong thời hạn hợp đồng; mỗi sinh viên 1 hóa đơn/kỳ.
CREATE PROCEDURE sp_TaoHoaDon(
    IN p_MaNhanVien INT, IN p_MaSinhVien INT, IN p_KyThu VARCHAR(7), IN p_HanThanhToan DATE,
    IN p_LoaiKhoan VARCHAR(20), IN p_MoTa VARCHAR(255), IN p_SoLuong DECIMAL(10,2), IN p_DonGia DECIMAL(12,2),
    OUT p_MaHoaDon INT)
BEGIN
    DECLARE v_MaHopDong INT;
    DECLARE v_BatDau DATE;
    DECLARE v_KetThuc DATE;
    DECLARE v_Dem INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_THU_PHI', NULL);

    IF p_HanThanhToan IS NULL OR p_HanThanhToan < CURDATE() THEN
        CALL sp_BaoLoi('Hạn thanh toán không được trước ngày hôm nay');
    END IF;
    IF p_KyThu IS NULL OR p_KyThu NOT REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])$' THEN
        CALL sp_BaoLoi('Kỳ thu phải có dạng YYYY-MM');
    END IF;
    SELECT COUNT(*) INTO v_Dem FROM SinhVien WHERE MaSinhVien = p_MaSinhVien;
    IF v_Dem = 0 THEN CALL sp_BaoLoi('Không tìm thấy sinh viên đã chọn'); END IF;

    SET v_MaHopDong = fn_HopDongHieuLucCuaSinhVien(p_MaSinhVien);
    IF v_MaHopDong IS NULL THEN
        CALL sp_BaoLoi('Sinh viên này hiện không có hợp đồng còn hiệu lực nên chưa thể lập hóa đơn');
    END IF;
    SELECT NgayBatDau, NgayKetThuc INTO v_BatDau, v_KetThuc FROM HopDong WHERE MaHopDong = v_MaHopDong;
    IF p_KyThu < DATE_FORMAT(v_BatDau, '%Y-%m') OR p_KyThu > DATE_FORMAT(v_KetThuc, '%Y-%m') THEN
        CALL sp_BaoLoi(CONCAT('Kỳ thu ', p_KyThu, ' nằm ngoài thời hạn hợp đồng (',
                              DATE_FORMAT(v_BatDau, '%Y-%m'), ' → ', DATE_FORMAT(v_KetThuc, '%Y-%m'), ')'));
    END IF;
    IF EXISTS (SELECT 1 FROM HoaDon WHERE MaSinhVien = p_MaSinhVien AND KyThu = p_KyThu) THEN
        CALL sp_BaoLoi(CONCAT('Sinh viên này đã có hóa đơn kỳ ', p_KyThu));
    END IF;
    CALL sp_KiemTraDongChiTiet(p_LoaiKhoan, p_SoLuong, p_DonGia);

    INSERT INTO HoaDon (MaSinhVien, MaHopDong, KyThu, NgayLap, HanThanhToan, TongTien, TrangThai)
    VALUES (p_MaSinhVien, v_MaHopDong, p_KyThu, CURDATE(), p_HanThanhToan, 0, 'CHUA_THANH_TOAN');
    SET p_MaHoaDon = LAST_INSERT_ID();

    -- trigger trg_ChiTietHoaDon_* tự tính thành tiền và tổng tiền hóa đơn
    INSERT INTO ChiTietHoaDon (MaHoaDon, LoaiKhoan, MoTa, SoLuong, DonGia)
    VALUES (p_MaHoaDon, p_LoaiKhoan, NULLIF(TRIM(p_MoTa), ''), p_SoLuong, p_DonGia);
    COMMIT;
END$$

-- Thêm dòng chi tiết vào hóa đơn chưa có giao dịch nào
CREATE PROCEDURE sp_ThemChiTietHoaDon(
    IN p_MaNhanVien INT, IN p_MaHoaDon INT, IN p_LoaiKhoan VARCHAR(20), IN p_MoTa VARCHAR(255),
    IN p_SoLuong DECIMAL(10,2), IN p_DonGia DECIMAL(12,2))
BEGIN
    DECLARE v_TrangThai VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_THU_PHI', NULL);

    SELECT TrangThai INTO v_TrangThai FROM HoaDon WHERE MaHoaDon = p_MaHoaDon FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hóa đơn'); END IF;
    IF v_TrangThai <> 'CHUA_THANH_TOAN' THEN
        CALL sp_BaoLoi('Chỉ thêm khoản thu vào hóa đơn chưa thanh toán');
    END IF;
    IF EXISTS (SELECT 1 FROM ThanhToan WHERE MaHoaDon = p_MaHoaDon AND TrangThai <> 'THAT_BAI') THEN
        CALL sp_BaoLoi('Hóa đơn đã có giao dịch thanh toán, không thể thêm khoản thu');
    END IF;
    CALL sp_KiemTraDongChiTiet(p_LoaiKhoan, p_SoLuong, p_DonGia);

    INSERT INTO ChiTietHoaDon (MaHoaDon, LoaiKhoan, MoTa, SoLuong, DonGia)
    VALUES (p_MaHoaDon, p_LoaiKhoan, NULLIF(TRIM(p_MoTa), ''), p_SoLuong, p_DonGia);
    COMMIT;
END$$

-- Hủy hóa đơn (giữ lại dữ liệu); không hủy được khi đã có giao dịch chờ/thành công
CREATE PROCEDURE sp_HuyHoaDon(IN p_MaNhanVien INT, IN p_MaHoaDon INT, IN p_LyDo VARCHAR(255))
BEGIN
    DECLARE v_TrangThai VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_THU_PHI', NULL);

    SELECT TrangThai INTO v_TrangThai FROM HoaDon WHERE MaHoaDon = p_MaHoaDon FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hóa đơn'); END IF;
    IF v_TrangThai = 'DA_HUY' THEN CALL sp_BaoLoi('Hóa đơn đã được hủy trước đó'); END IF;
    IF EXISTS (SELECT 1 FROM ThanhToan WHERE MaHoaDon = p_MaHoaDon AND TrangThai <> 'THAT_BAI') THEN
        CALL sp_BaoLoi('Hóa đơn đã có giao dịch thanh toán, không thể hủy');
    END IF;

    UPDATE HoaDon SET TrangThai = 'DA_HUY', GhiChu = LEFT(CONCAT('Hủy: ', COALESCE(p_LyDo, '')), 255)
     WHERE MaHoaDon = p_MaHoaDon;
    COMMIT;
END$$

-- Chuyển hóa đơn quá hạn sang QUA_HAN; trả về số hóa đơn được cập nhật (event gọi mỗi ngày)
CREATE PROCEDURE sp_CapNhatQuaHan(OUT p_SoLuong INT)
BEGIN
    UPDATE HoaDon SET TrangThai = 'QUA_HAN'
     WHERE HanThanhToan < CURDATE() AND TrangThai IN ('CHUA_THANH_TOAN', 'MOT_PHAN');
    SET p_SoLuong = ROW_COUNT();
END$$

-- Sinh viên gửi thanh toán (chờ nhân viên thu phí xác nhận); không được vượt số còn nợ
CREATE PROCEDURE sp_GuiThanhToan(
    IN p_MaSinhVien INT, IN p_MaHoaDon INT, IN p_SoTien DECIMAL(12,2), IN p_PhuongThuc VARCHAR(20),
    OUT p_MaThanhToan INT)
BEGIN
    DECLARE v_MaSV INT;
    DECLARE v_TrangThai VARCHAR(20);
    DECLARE v_ConNo DECIMAL(14,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;

    SELECT MaSinhVien, TrangThai INTO v_MaSV, v_TrangThai FROM HoaDon WHERE MaHoaDon = p_MaHoaDon FOR UPDATE;
    IF v_MaSV IS NULL THEN CALL sp_BaoLoi('Không tìm thấy hóa đơn'); END IF;
    IF v_MaSV <> p_MaSinhVien THEN CALL sp_BaoLoi('Bạn không có quyền thanh toán hóa đơn này'); END IF;
    IF NOT fn_HoaDonCoTheThanhToan(v_TrangThai) THEN
        CALL sp_BaoLoi(CONCAT('Hóa đơn không còn cần thanh toán (trạng thái: ', v_TrangThai, ')'));
    END IF;
    IF p_SoTien IS NULL OR p_SoTien <= 0 THEN CALL sp_BaoLoi('Số tiền thanh toán phải lớn hơn 0'); END IF;
    IF p_PhuongThuc IS NULL OR p_PhuongThuc NOT IN ('TIEN_MAT','CHUYEN_KHOAN') THEN
        CALL sp_BaoLoi('Phương thức thanh toán không hợp lệ');
    END IF;
    SET v_ConNo = fn_SoConNo(p_MaHoaDon);
    IF p_SoTien > v_ConNo THEN
        CALL sp_BaoLoi(CONCAT('Số tiền vượt quá số còn nợ (', v_ConNo, ')'));
    END IF;

    INSERT INTO ThanhToan (MaHoaDon, SoTien, PhuongThuc, NgayThanhToan, TrangThai)
    VALUES (p_MaHoaDon, p_SoTien, p_PhuongThuc, NOW(), 'CHO_XAC_NHAN');
    SET p_MaThanhToan = LAST_INSERT_ID();
    COMMIT;
END$$

-- Nhân viên thu phí xác nhận giao dịch: trigger tự cập nhật trạng thái hóa đơn, sau đó lập biên lai
CREATE PROCEDURE sp_XacNhanThanhToan(IN p_MaNhanVien INT, IN p_MaThanhToan INT, OUT p_MaBienLai INT)
BEGIN
    DECLARE v_MaHoaDon INT;
    DECLARE v_SoTien DECIMAL(12,2);
    DECLARE v_TrangThai VARCHAR(20);
    DECLARE v_TrangThaiHD VARCHAR(20);
    DECLARE v_ConNo DECIMAL(14,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_THU_PHI', NULL);

    SELECT MaHoaDon, SoTien, TrangThai INTO v_MaHoaDon, v_SoTien, v_TrangThai
      FROM ThanhToan WHERE MaThanhToan = p_MaThanhToan FOR UPDATE;
    IF v_MaHoaDon IS NULL THEN CALL sp_BaoLoi('Không tìm thấy giao dịch'); END IF;
    IF v_TrangThai <> 'CHO_XAC_NHAN' THEN CALL sp_BaoLoi('Giao dịch này đã được xử lý trước đó'); END IF;

    SELECT TrangThai INTO v_TrangThaiHD FROM HoaDon WHERE MaHoaDon = v_MaHoaDon FOR UPDATE;
    IF NOT fn_HoaDonCoTheThanhToan(v_TrangThaiHD) THEN
        CALL sp_BaoLoi('Hóa đơn không còn cần thanh toán, hãy từ chối giao dịch này');
    END IF;
    SET v_ConNo = fn_SoConNo(v_MaHoaDon);
    IF v_SoTien > v_ConNo THEN
        CALL sp_BaoLoi(CONCAT('Số tiền giao dịch lớn hơn số còn nợ hiện tại (', v_ConNo, '), hãy từ chối giao dịch này'));
    END IF;

    UPDATE ThanhToan SET TrangThai = 'THANH_CONG', NguoiXacNhan = p_MaNhanVien WHERE MaThanhToan = p_MaThanhToan;
    INSERT INTO BienLai (MaThanhToan, MaHoaDon, NgayLap, SoTien) VALUES (p_MaThanhToan, v_MaHoaDon, NOW(), v_SoTien);
    SET p_MaBienLai = LAST_INSERT_ID();
    COMMIT;
END$$

-- Nhân viên thu phí từ chối giao dịch (hóa đơn giữ nguyên trạng thái)
CREATE PROCEDURE sp_TuChoiThanhToan(IN p_MaNhanVien INT, IN p_MaThanhToan INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_THU_PHI', NULL);

    SELECT TrangThai INTO v_TrangThai FROM ThanhToan WHERE MaThanhToan = p_MaThanhToan FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy giao dịch'); END IF;
    IF v_TrangThai <> 'CHO_XAC_NHAN' THEN CALL sp_BaoLoi('Giao dịch này đã được xử lý trước đó'); END IF;

    UPDATE ThanhToan SET TrangThai = 'THAT_BAI', NguoiXacNhan = p_MaNhanVien WHERE MaThanhToan = p_MaThanhToan;
    COMMIT;
END$$

-- Thống kê thu phí theo kỳ (cập nhật quá hạn trước khi đếm)
CREATE PROCEDURE sp_ThongKeThuPhiTheoKy(IN p_KyThu VARCHAR(7))
BEGIN
    DECLARE v_Dem INT;
    CALL sp_CapNhatQuaHan(v_Dem);
    SELECT p_KyThu AS KyThu,
           COALESCE(SUM(CASE WHEN h.TrangThai <> 'DA_HUY' THEN h.TongTien END), 0) AS TongPhaiThu,
           COALESCE((SELECT SUM(t.SoTien) FROM ThanhToan t JOIN HoaDon h2 ON h2.MaHoaDon = t.MaHoaDon
                      WHERE h2.KyThu = p_KyThu AND t.TrangThai = 'THANH_CONG'), 0) AS DaThu,
           COALESCE(SUM(CASE WHEN h.TrangThai <> 'DA_HUY' THEN h.TongTien END), 0)
             - COALESCE((SELECT SUM(t.SoTien) FROM ThanhToan t JOIN HoaDon h2 ON h2.MaHoaDon = t.MaHoaDon
                          WHERE h2.KyThu = p_KyThu AND t.TrangThai = 'THANH_CONG'), 0) AS ConNo,
           SUM(h.TrangThai <> 'DA_HUY') AS SoHoaDon,
           SUM(h.TrangThai = 'QUA_HAN') AS SoQuaHan
      FROM HoaDon h WHERE h.KyThu = p_KyThu;
END$$

-- Thống kê thu phí theo sinh viên (tất cả các kỳ)
CREATE PROCEDURE sp_ThongKeThuPhiTheoSinhVien(IN p_MaSinhVien INT)
BEGIN
    DECLARE v_Dem INT;
    CALL sp_CapNhatQuaHan(v_Dem);
    SELECT p_MaSinhVien AS MaSinhVien,
           COALESCE(SUM(CASE WHEN h.TrangThai <> 'DA_HUY' THEN h.TongTien END), 0) AS TongPhaiThu,
           COALESCE((SELECT SUM(t.SoTien) FROM ThanhToan t JOIN HoaDon h2 ON h2.MaHoaDon = t.MaHoaDon
                      WHERE h2.MaSinhVien = p_MaSinhVien AND t.TrangThai = 'THANH_CONG'), 0) AS DaThu,
           COALESCE(SUM(CASE WHEN h.TrangThai <> 'DA_HUY' THEN h.TongTien END), 0)
             - COALESCE((SELECT SUM(t.SoTien) FROM ThanhToan t JOIN HoaDon h2 ON h2.MaHoaDon = t.MaHoaDon
                          WHERE h2.MaSinhVien = p_MaSinhVien AND t.TrangThai = 'THANH_CONG'), 0) AS ConNo,
           SUM(h.TrangThai <> 'DA_HUY') AS SoHoaDon,
           SUM(h.TrangThai = 'QUA_HAN') AS SoQuaHan
      FROM HoaDon h WHERE h.MaSinhVien = p_MaSinhVien;
END$$

-- Tìm hợp đồng theo trạng thái / sinh viên (NULL = bỏ qua điều kiện)
CREATE PROCEDURE sp_TimHopDong(IN p_TrangThai VARCHAR(50), IN p_MaSinhVien INT)
BEGIN
    SELECT h.MaHopDong, h.MaSinhVien, sv.HoTen, sv.MaSoSinhVien, h.MaPhong, h.NgayBatDau, h.NgayKetThuc,
           h.GiaThue, h.TrangThai, h.LyDo, h.NgayLap, h.NguoiLap
      FROM HopDong h JOIN SinhVien sv ON sv.MaSinhVien = h.MaSinhVien
     WHERE (p_TrangThai IS NULL OR p_TrangThai = '' OR h.TrangThai = p_TrangThai)
       AND (p_MaSinhVien IS NULL OR h.MaSinhVien = p_MaSinhVien)
     ORDER BY h.MaHopDong DESC;
END$$

-- Tìm hóa đơn theo kỳ / sinh viên / trạng thái (NULL = bỏ qua điều kiện); kèm số đã thu và còn nợ
CREATE PROCEDURE sp_TimHoaDon(IN p_KyThu VARCHAR(7), IN p_MaSinhVien INT, IN p_TrangThai VARCHAR(20))
BEGIN
    SELECT h.MaHoaDon, h.MaSinhVien, sv.HoTen, sv.MaSoSinhVien, h.MaHopDong, h.KyThu, h.NgayLap, h.HanThanhToan,
           h.TongTien, fn_SoTienDaThu(h.MaHoaDon) AS DaThu, fn_SoConNo(h.MaHoaDon) AS ConNo, h.TrangThai, h.GhiChu
      FROM HoaDon h JOIN SinhVien sv ON sv.MaSinhVien = h.MaSinhVien
     WHERE (p_KyThu IS NULL OR p_KyThu = '' OR h.KyThu = p_KyThu)
       AND (p_MaSinhVien IS NULL OR h.MaSinhVien = p_MaSinhVien)
       AND (p_TrangThai IS NULL OR p_TrangThai = '' OR h.TrangThai = p_TrangThai)
     ORDER BY h.NgayLap DESC, h.MaHoaDon DESC;
END$$

DELIMITER ;


-- ---------------------------------------------------------------------
-- 10.6 PHẢN ÁNH - BẢO TRÌ
-- MOI_GUI -> DANG_TIEP_NHAN -> DA_PHAN_CONG -> DANG_XU_LY -> CHO_NGHIEM_THU -> HOAN_TAT (hoặc TU_CHOI)
-- ---------------------------------------------------------------------
DELIMITER $$

-- Kiểm tra quyền xem một phản ánh (nội bộ):
--   sinh viên: phản ánh của mình; nhân viên bảo trì: phản ánh mình đang phụ trách; quản lý / Ban quản lý: tất cả
CREATE PROCEDURE sp_KiemTraQuyenXemPhanAnh(IN p_VaiTro VARCHAR(50), IN p_Ma INT, IN p_MaPhanAnh INT)
BEGIN
    DECLARE v_MaSinhVien INT;
    SELECT MaSinhVien INTO v_MaSinhVien FROM PhanAnhBaoTri WHERE MaPhanAnh = p_MaPhanAnh;
    IF v_MaSinhVien IS NULL THEN CALL sp_BaoLoi('Không có phản ánh'); END IF;

    IF p_VaiTro = 'SINH_VIEN' THEN
        IF v_MaSinhVien <> p_Ma THEN CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này'); END IF;
    ELSEIF p_VaiTro = 'NHAN_VIEN_BAO_TRI' THEN
        IF NOT fn_NhanVienCoVaiTro(p_Ma, p_VaiTro) OR NOT (fn_NhanVienPhuTrach(p_MaPhanAnh) <=> p_Ma) THEN
            CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
        END IF;
    ELSEIF p_VaiTro IN ('BAN_QUAN_LY_KTX', 'NHAN_VIEN_QUAN_LY_KTX') THEN
        IF NOT fn_NhanVienCoVaiTro(p_Ma, p_VaiTro) THEN
            CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
        END IF;
    ELSE
        CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
    END IF;
END$$

-- Nhân viên bảo trì thao tác trên phản ánh mình phụ trách (nội bộ): trả về trạng thái, khóa dòng phản ánh
CREATE PROCEDURE sp_KiemTraKyThuatPhuTrach(IN p_MaNhanVien INT, IN p_MaPhanAnh INT, OUT p_TrangThai VARCHAR(30))
BEGIN
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_BAO_TRI', NULL);
    SELECT TrangThai INTO p_TrangThai FROM PhanAnhBaoTri WHERE MaPhanAnh = p_MaPhanAnh FOR UPDATE;
    IF p_TrangThai IS NULL THEN CALL sp_BaoLoi('Không có phản ánh'); END IF;
    IF fn_NhanVienPhuTrach(p_MaPhanAnh) IS NULL THEN CALL sp_BaoLoi('Phản ánh chưa có phân công'); END IF;
    IF fn_NhanVienPhuTrach(p_MaPhanAnh) <> p_MaNhanVien THEN
        CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
    END IF;
END$$

-- Sinh viên gửi phản ánh cho phòng mình đang ở; ảnh đính kèm (đường dẫn file đã lưu) là tùy chọn
CREATE PROCEDURE sp_GuiPhanAnh(
    IN p_MaSinhVien INT, IN p_MaPhong VARCHAR(20), IN p_TenThietBi VARCHAR(100), IN p_TieuDe VARCHAR(200),
    IN p_MoTa TEXT, IN p_ThoiDiemXayRa DATETIME, IN p_MucDo VARCHAR(20), IN p_DuongDanAnh VARCHAR(255),
    OUT p_MaPhanAnh INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    IF p_MaPhong IS NULL OR TRIM(p_MaPhong) = '' OR CHAR_LENGTH(TRIM(p_MaPhong)) > 20 THEN
        CALL sp_BaoLoi('Phòng phải có từ 1 đến 20 ký tự');
    END IF;
    IF p_TieuDe IS NULL OR TRIM(p_TieuDe) = '' OR CHAR_LENGTH(TRIM(p_TieuDe)) > 200 THEN
        CALL sp_BaoLoi('Tiêu đề phải có từ 1 đến 200 ký tự');
    END IF;
    IF p_MoTa IS NULL OR TRIM(p_MoTa) = '' OR CHAR_LENGTH(TRIM(p_MoTa)) > 10000 THEN
        CALL sp_BaoLoi('Mô tả sự cố phải có từ 1 đến 10000 ký tự');
    END IF;
    IF p_TenThietBi IS NOT NULL AND CHAR_LENGTH(TRIM(p_TenThietBi)) > 100 THEN CALL sp_BaoLoi('Tên thiết bị quá dài'); END IF;
    IF NOT fn_PhongThuocSinhVien(p_MaSinhVien, TRIM(p_MaPhong)) THEN
        CALL sp_BaoLoi('Chỉ được gửi phản ánh cho phòng bạn đang ở');
    END IF;
    IF p_MucDo IS NULL OR p_MucDo NOT IN ('THAP','TRUNG_BINH','CAO','KHAN_CAP') THEN
        CALL sp_BaoLoi('Mức độ không hợp lệ');
    END IF;
    IF p_ThoiDiemXayRa IS NOT NULL AND p_ThoiDiemXayRa > DATE_ADD(NOW(), INTERVAL 5 MINUTE) THEN
        CALL sp_BaoLoi('Thời gian sự cố không được ở tương lai');
    END IF;

    INSERT INTO PhanAnhBaoTri (MaSinhVien, MaPhong, TenThietBi, TieuDe, MoTa, ThoiDiemXayRa, NgayGui, MucDo, TrangThai)
    VALUES (p_MaSinhVien, TRIM(p_MaPhong), NULLIF(TRIM(p_TenThietBi), ''), TRIM(p_TieuDe), TRIM(p_MoTa),
            p_ThoiDiemXayRa, NOW(), p_MucDo, 'MOI_GUI');
    SET p_MaPhanAnh = LAST_INSERT_ID();

    IF p_DuongDanAnh IS NOT NULL AND TRIM(p_DuongDanAnh) <> '' THEN
        INSERT INTO AnhPhanAnh (MaPhanAnh, DuongDanAnh) VALUES (p_MaPhanAnh, TRIM(p_DuongDanAnh));
    END IF;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, NULL, NULL, 'MOI_GUI', 'Sinh viên đã gửi phản ánh', NULL, p_MaSinhVien);
    COMMIT;
END$$

-- Quản lý / Ban quản lý tiếp nhận phản ánh mới
CREATE PROCEDURE sp_TiepNhanPhanAnh(IN p_MaNhanVien INT, IN p_MaPhanAnh INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');
    SELECT TrangThai INTO v_TrangThai FROM PhanAnhBaoTri WHERE MaPhanAnh = p_MaPhanAnh FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không có phản ánh'); END IF;
    IF v_TrangThai <> 'MOI_GUI' THEN CALL sp_BaoLoi('Thao tác không phù hợp với trạng thái hiện tại'); END IF;

    UPDATE PhanAnhBaoTri SET TrangThai = 'DANG_TIEP_NHAN', NguoiTiepNhan = p_MaNhanVien WHERE MaPhanAnh = p_MaPhanAnh;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, NULL, v_TrangThai, 'DANG_TIEP_NHAN', 'Đã tiếp nhận', p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Từ chối phản ánh chưa phân công (bắt buộc lý do)
CREATE PROCEDURE sp_TuChoiPhanAnh(IN p_MaNhanVien INT, IN p_MaPhanAnh INT, IN p_LyDo VARCHAR(500))
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');
    SELECT TrangThai INTO v_TrangThai FROM PhanAnhBaoTri WHERE MaPhanAnh = p_MaPhanAnh FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không có phản ánh'); END IF;
    IF v_TrangThai NOT IN ('MOI_GUI', 'DANG_TIEP_NHAN') OR fn_NhanVienPhuTrach(p_MaPhanAnh) IS NOT NULL THEN
        CALL sp_BaoLoi('Không thể từ chối yêu cầu đã phân công');
    END IF;
    IF p_LyDo IS NULL OR TRIM(p_LyDo) = '' OR CHAR_LENGTH(TRIM(p_LyDo)) > 500 THEN
        CALL sp_BaoLoi('Lý do từ chối phải có từ 1 đến 500 ký tự');
    END IF;

    UPDATE PhanAnhBaoTri SET TrangThai = 'TU_CHOI', NguoiTiepNhan = p_MaNhanVien, LyDoTuChoi = TRIM(p_LyDo)
     WHERE MaPhanAnh = p_MaPhanAnh;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, NULL, v_TrangThai, 'TU_CHOI', TRIM(p_LyDo), p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Phân công (hoặc giao lại) cho nhân viên bảo trì. (MaPhanAnh, MaNhanVienBaoTri) là khóa chính nên giao lại
-- cho người từng được giao thì cập nhật dòng cũ; người phụ trách hiện tại là dòng có NgayPhanCong mới nhất.
CREATE PROCEDURE sp_PhanCongBaoTri(IN p_MaNhanVien INT, IN p_MaPhanAnh INT, IN p_MaNhanVienBaoTri INT, IN p_HanXuLy DATETIME)
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');
    SELECT TrangThai INTO v_TrangThai FROM PhanAnhBaoTri WHERE MaPhanAnh = p_MaPhanAnh FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không có phản ánh'); END IF;
    IF v_TrangThai NOT IN ('MOI_GUI', 'DANG_TIEP_NHAN', 'DA_PHAN_CONG') THEN
        CALL sp_BaoLoi('Trạng thái hiện tại không cho phép phân công');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM NhanVien nv JOIN VaiTro vt ON vt.MaVaiTro = nv.MaVaiTro
                    WHERE nv.MaNhanVien = p_MaNhanVienBaoTri AND nv.TrangThai = 'HOAT_DONG'
                      AND vt.TenVaiTro = 'NHAN_VIEN_BAO_TRI') THEN
        CALL sp_BaoLoi('Hãy chọn nhân viên bảo trì đang hoạt động');
    END IF;
    IF p_HanXuLy IS NOT NULL AND p_HanXuLy < NOW() THEN CALL sp_BaoLoi('Hạn xử lý phải ở tương lai'); END IF;

    INSERT INTO PhanCongBaoTri (MaPhanAnh, MaNhanVienBaoTri, NguoiPhanCong, NgayPhanCong, HanXuLy)
    VALUES (p_MaPhanAnh, p_MaNhanVienBaoTri, p_MaNhanVien, NOW(3), p_HanXuLy)
    ON DUPLICATE KEY UPDATE NguoiPhanCong = VALUES(NguoiPhanCong), NgayPhanCong = VALUES(NgayPhanCong),
                            HanXuLy = VALUES(HanXuLy);

    UPDATE PhanAnhBaoTri SET TrangThai = 'DA_PHAN_CONG', NguoiTiepNhan = COALESCE(NguoiTiepNhan, p_MaNhanVien)
     WHERE MaPhanAnh = p_MaPhanAnh;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, p_MaNhanVienBaoTri, v_TrangThai, 'DA_PHAN_CONG',
                            CONCAT('Đã phân công kỹ thuật viên #', p_MaNhanVienBaoTri), p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Nhân viên bảo trì bắt đầu xử lý
CREATE PROCEDURE sp_BatDauXuLy(IN p_MaNhanVien INT, IN p_MaPhanAnh INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_KiemTraKyThuatPhuTrach(p_MaNhanVien, p_MaPhanAnh, v_TrangThai);
    IF v_TrangThai NOT IN ('DA_PHAN_CONG', 'MOI_GUI', 'DANG_TIEP_NHAN') THEN
        CALL sp_BaoLoi('Yêu cầu không ở trạng thái chờ xử lý');
    END IF;

    UPDATE PhanAnhBaoTri SET TrangThai = 'DANG_XU_LY' WHERE MaPhanAnh = p_MaPhanAnh;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, p_MaNhanVien, v_TrangThai, 'DANG_XU_LY', 'Kỹ thuật viên bắt đầu xử lý', p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Ghi vật tư đã dùng (thành tiền, tổng chi phí và trạng thái chờ duyệt do trigger tự cập nhật)
CREATE PROCEDURE sp_ThemVatTu(IN p_MaNhanVien INT, IN p_MaPhanAnh INT, IN p_TenVatTu VARCHAR(150),
                              IN p_SoLuong INT, IN p_DonGia DECIMAL(12,2))
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_KiemTraKyThuatPhuTrach(p_MaNhanVien, p_MaPhanAnh, v_TrangThai);
    IF v_TrangThai <> 'DANG_XU_LY' THEN CALL sp_BaoLoi('Thao tác không phù hợp với trạng thái hiện tại'); END IF;
    IF p_TenVatTu IS NULL OR TRIM(p_TenVatTu) = '' OR CHAR_LENGTH(TRIM(p_TenVatTu)) > 150 THEN
        CALL sp_BaoLoi('Tên vật tư phải có từ 1 đến 150 ký tự');
    END IF;
    IF p_SoLuong IS NULL OR p_SoLuong < 1 OR p_SoLuong > 10000 THEN CALL sp_BaoLoi('Số lượng vật tư không hợp lệ'); END IF;
    IF p_DonGia IS NULL OR p_DonGia <= 0 OR p_DonGia > 1000000000 THEN
        CALL sp_BaoLoi('Đơn giá vật tư phải lớn hơn 0 và không quá 1.000.000.000');
    END IF;

    INSERT INTO VatTuBaoTri (MaPhanAnh, MaNhanVienBaoTri, TenVatTu, SoLuong, DonGia)
    VALUES (p_MaPhanAnh, p_MaNhanVien, TRIM(p_TenVatTu), p_SoLuong, p_DonGia);
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, p_MaNhanVien, v_TrangThai, v_TrangThai,
                            CONCAT('Đã ghi vật tư: ', TRIM(p_TenVatTu)), p_MaNhanVien, NULL);
    COMMIT;
END$$

CREATE PROCEDURE sp_XoaVatTu(IN p_MaNhanVien INT, IN p_MaPhanAnh INT, IN p_MaVatTu INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_KiemTraKyThuatPhuTrach(p_MaNhanVien, p_MaPhanAnh, v_TrangThai);
    IF v_TrangThai <> 'DANG_XU_LY' THEN CALL sp_BaoLoi('Thao tác không phù hợp với trạng thái hiện tại'); END IF;

    DELETE FROM VatTuBaoTri
     WHERE MaVatTu = p_MaVatTu AND MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = p_MaNhanVien;
    IF ROW_COUNT() = 0 THEN CALL sp_BaoLoi('Không tìm thấy vật tư cần xóa'); END IF;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, p_MaNhanVien, v_TrangThai, v_TrangThai,
                            'Đã chỉnh sửa danh sách vật tư', p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Báo cáo kết quả kiểm tra + nội dung sửa chữa -> chờ nghiệm thu
CREATE PROCEDURE sp_BaoCaoKetQuaSuaChua(IN p_MaNhanVien INT, IN p_MaPhanAnh INT,
                                        IN p_KetQuaKiemTra TEXT, IN p_NoiDungSuaChua TEXT)
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_KiemTraKyThuatPhuTrach(p_MaNhanVien, p_MaPhanAnh, v_TrangThai);
    IF v_TrangThai <> 'DANG_XU_LY' THEN CALL sp_BaoLoi('Thao tác không phù hợp với trạng thái hiện tại'); END IF;
    IF p_KetQuaKiemTra IS NULL OR TRIM(p_KetQuaKiemTra) = '' OR CHAR_LENGTH(TRIM(p_KetQuaKiemTra)) > 10000 THEN
        CALL sp_BaoLoi('Kết quả kiểm tra phải có từ 1 đến 10000 ký tự');
    END IF;
    IF p_NoiDungSuaChua IS NULL OR TRIM(p_NoiDungSuaChua) = '' OR CHAR_LENGTH(TRIM(p_NoiDungSuaChua)) > 10000 THEN
        CALL sp_BaoLoi('Nội dung sửa chữa phải có từ 1 đến 10000 ký tự');
    END IF;

    UPDATE PhanCongBaoTri SET KetQuaKiemTra = TRIM(p_KetQuaKiemTra), NoiDungSuaChua = TRIM(p_NoiDungSuaChua)
     WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = p_MaNhanVien;
    UPDATE PhanAnhBaoTri SET TrangThai = 'CHO_NGHIEM_THU' WHERE MaPhanAnh = p_MaPhanAnh;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, p_MaNhanVien, v_TrangThai, 'CHO_NGHIEM_THU',
                            'Đã báo cáo hoàn thành, chờ nghiệm thu', p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Ban quản lý duyệt / không duyệt chi phí vật tư (không duyệt phải có lý do, phản ánh quay lại "đang xử lý")
CREATE PROCEDURE sp_DuyetChiPhiBaoTri(IN p_MaNhanVien INT, IN p_MaPhanAnh INT, IN p_Duyet TINYINT, IN p_GhiChu VARCHAR(500))
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE v_KyThuat INT;
    DECLARE v_TrangThaiDuyet VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    SELECT TrangThai INTO v_TrangThai FROM PhanAnhBaoTri WHERE MaPhanAnh = p_MaPhanAnh FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không có phản ánh'); END IF;
    SET v_KyThuat = fn_NhanVienPhuTrach(p_MaPhanAnh);
    IF v_KyThuat IS NOT NULL THEN
        SELECT TrangThaiDuyet INTO v_TrangThaiDuyet FROM PhanCongBaoTri
         WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = v_KyThuat;
    END IF;
    IF v_KyThuat IS NULL OR v_TrangThaiDuyet <> 'CHO_DUYET' THEN
        CALL sp_BaoLoi('Phân công này không có chi phí chờ duyệt');
    END IF;
    IF p_GhiChu IS NOT NULL AND CHAR_LENGTH(TRIM(p_GhiChu)) > 500 THEN CALL sp_BaoLoi('Ghi chú tối đa 500 ký tự'); END IF;
    IF NOT p_Duyet AND (p_GhiChu IS NULL OR TRIM(p_GhiChu) = '') THEN
        CALL sp_BaoLoi('Lý do không duyệt phải có từ 1 đến 500 ký tự');
    END IF;

    UPDATE PhanCongBaoTri
       SET TrangThaiDuyet = IF(p_Duyet, 'DA_DUYET', 'TU_CHOI'), NguoiDuyet = p_MaNhanVien, NgayDuyet = NOW(),
           GhiChuDuyet = NULLIF(TRIM(p_GhiChu), '')
     WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = v_KyThuat;
    IF NOT p_Duyet THEN
        UPDATE PhanAnhBaoTri SET TrangThai = 'DANG_XU_LY' WHERE MaPhanAnh = p_MaPhanAnh;
    END IF;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, v_KyThuat, v_TrangThai, IF(p_Duyet, v_TrangThai, 'DANG_XU_LY'),
                            IF(p_Duyet, 'Ban quản lý đã duyệt chi phí', CONCAT('Chi phí không được duyệt: ', TRIM(p_GhiChu))),
                            p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Nghiệm thu, hoàn tất phản ánh (chi phí vật tư phải được duyệt trước)
CREATE PROCEDURE sp_NghiemThuBaoTri(IN p_MaNhanVien INT, IN p_MaPhanAnh INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE v_KyThuat INT;
    DECLARE v_SuaChua TEXT;
    DECLARE v_ChiPhi DECIMAL(12,2);
    DECLARE v_TrangThaiDuyet VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', 'BAN_QUAN_LY_KTX');
    SELECT TrangThai INTO v_TrangThai FROM PhanAnhBaoTri WHERE MaPhanAnh = p_MaPhanAnh FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không có phản ánh'); END IF;
    IF v_TrangThai <> 'CHO_NGHIEM_THU' THEN CALL sp_BaoLoi('Thao tác không phù hợp với trạng thái hiện tại'); END IF;

    SET v_KyThuat = fn_NhanVienPhuTrach(p_MaPhanAnh);
    IF v_KyThuat IS NOT NULL THEN
        SELECT NoiDungSuaChua, TongChiPhi, TrangThaiDuyet INTO v_SuaChua, v_ChiPhi, v_TrangThaiDuyet
          FROM PhanCongBaoTri WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = v_KyThuat;
    END IF;
    IF v_KyThuat IS NULL OR v_SuaChua IS NULL OR TRIM(v_SuaChua) = '' THEN
        CALL sp_BaoLoi('Chưa có kết quả sửa chữa');
    END IF;
    IF v_ChiPhi > 0 AND v_TrangThaiDuyet NOT IN ('DA_DUYET', 'KHONG_CAN') THEN
        CALL sp_BaoLoi('Ban quản lý phải duyệt chi phí đang chờ trước khi nghiệm thu');
    END IF;

    UPDATE PhanCongBaoTri SET NgayHoanThanh = NOW() WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = v_KyThuat;
    UPDATE PhanAnhBaoTri SET TrangThai = 'HOAN_TAT' WHERE MaPhanAnh = p_MaPhanAnh;
    CALL sp_GhiLichSuBaoTri(p_MaPhanAnh, v_KyThuat, v_TrangThai, 'HOAN_TAT',
                            'Đã nghiệm thu và hoàn tất phản ánh', p_MaNhanVien, NULL);
    COMMIT;
END$$

-- Danh sách phản ánh theo vai trò (SINH_VIEN: p_Ma = MaSinhVien; vai trò nhân viên: p_Ma = MaNhanVien)
CREATE PROCEDURE sp_TimPhanAnh(IN p_VaiTro VARCHAR(50), IN p_Ma INT, IN p_TuKhoa VARCHAR(100), IN p_TrangThai VARCHAR(30))
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_MaKyThuat INT;
    IF p_VaiTro = 'SINH_VIEN' THEN
        SET v_MaSinhVien = p_Ma;
    ELSEIF p_VaiTro = 'NHAN_VIEN_BAO_TRI' THEN
        CALL sp_YeuCauVaiTro(p_Ma, 'NHAN_VIEN_BAO_TRI', NULL);
        SET v_MaKyThuat = p_Ma;
    ELSEIF p_VaiTro IN ('BAN_QUAN_LY_KTX', 'NHAN_VIEN_QUAN_LY_KTX') THEN
        CALL sp_YeuCauVaiTro(p_Ma, p_VaiTro, NULL);
    ELSE
        CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
    END IF;

    SELECT f.*
      FROM v_PhanAnhChiTiet f
     WHERE (v_MaSinhVien IS NULL OR f.MaSinhVien = v_MaSinhVien)
       AND (v_MaKyThuat IS NULL OR f.MaNhanVienBaoTri = v_MaKyThuat)
       AND (p_TrangThai IS NULL OR p_TrangThai = '' OR f.TrangThai = p_TrangThai)
       AND (COALESCE(TRIM(p_TuKhoa), '') = ''
            OR LOWER(f.TieuDe) LIKE CONCAT('%', LOWER(TRIM(p_TuKhoa)), '%')
            OR LOWER(f.HoTen) LIKE CONCAT('%', LOWER(TRIM(p_TuKhoa)), '%')
            OR LOWER(f.MaPhong) LIKE CONCAT('%', LOWER(TRIM(p_TuKhoa)), '%')
            OR CAST(f.MaPhanAnh AS CHAR) LIKE CONCAT('%', TRIM(p_TuKhoa), '%'))
     ORDER BY f.NgayGui DESC, f.MaPhanAnh DESC;
END$$

-- Xem chi tiết một phản ánh: 4 bảng kết quả (thông tin, lịch sử, vật tư, ảnh) sau khi kiểm tra quyền xem
CREATE PROCEDURE sp_XemPhanAnh(IN p_VaiTro VARCHAR(50), IN p_Ma INT, IN p_MaPhanAnh INT)
BEGIN
    DECLARE v_KyThuat INT;
    CALL sp_KiemTraQuyenXemPhanAnh(p_VaiTro, p_Ma, p_MaPhanAnh);
    SET v_KyThuat = fn_NhanVienPhuTrach(p_MaPhanAnh);

    SELECT * FROM v_PhanAnhChiTiet WHERE MaPhanAnh = p_MaPhanAnh;

    SELECT ls.MaLichSu, ls.TrangThaiCu, ls.TrangThaiMoi, ls.NoiDung,
           COALESCE(nv.TenDangNhap, sv.TenDangNhap) AS NguoiThucHien, ls.ThoiGian
      FROM LichSuBaoTri ls
      LEFT JOIN NhanVien nv ON nv.MaNhanVien = ls.NguoiThucHien
      LEFT JOIN SinhVien sv ON sv.MaSinhVien = ls.SinhVienThucHien
     WHERE ls.MaPhanAnh = p_MaPhanAnh
     ORDER BY ls.ThoiGian, ls.MaLichSu;

    SELECT MaVatTu, TenVatTu, SoLuong, DonGia, ThanhTien
      FROM VatTuBaoTri WHERE MaPhanAnh = p_MaPhanAnh AND MaNhanVienBaoTri = v_KyThuat ORDER BY MaVatTu;

    SELECT MaAnh, MaPhanAnh, DuongDanAnh FROM AnhPhanAnh WHERE MaPhanAnh = p_MaPhanAnh ORDER BY MaAnh;
END$$

DELIMITER ;


-- ---------------------------------------------------------------------
-- 10.7 BIÊN BẢN VI PHẠM
-- MOI_LAP -> CHO_XEM_XET -> DA_XU_LY (trigger của XuLyViPham tự chuyển DA_XU_LY)
-- ---------------------------------------------------------------------
DELIMITER $$

-- Nhân viên quản lý lập biên bản; phòng (nếu có) phải là phòng sinh viên đang ở
CREATE PROCEDURE sp_LapBienBanViPham(
    IN p_MaNhanVien INT, IN p_MaSinhVien INT, IN p_MaPhong VARCHAR(20), IN p_ThoiGianViPham DATETIME,
    IN p_DiaDiem VARCHAR(200), IN p_NoiDung TEXT, IN p_MucDo VARCHAR(20), OUT p_MaBienBan INT)
BEGIN
    DECLARE v_Dem INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);

    SELECT COUNT(*) INTO v_Dem FROM SinhVien WHERE MaSinhVien = p_MaSinhVien;
    IF v_Dem = 0 THEN CALL sp_BaoLoi('Sinh viên không tồn tại'); END IF;
    SET p_MaPhong = NULLIF(TRIM(p_MaPhong), '');
    IF p_MaPhong IS NOT NULL AND NOT fn_PhongThuocSinhVien(p_MaSinhVien, p_MaPhong) THEN
        CALL sp_BaoLoi('Phòng được chọn không thuộc sinh viên này');
    END IF;
    IF p_ThoiGianViPham IS NULL OR p_ThoiGianViPham > DATE_ADD(NOW(), INTERVAL 5 MINUTE) THEN
        CALL sp_BaoLoi('Thời điểm vi phạm không hợp lệ');
    END IF;
    IF p_DiaDiem IS NULL OR TRIM(p_DiaDiem) = '' OR CHAR_LENGTH(TRIM(p_DiaDiem)) > 200 THEN
        CALL sp_BaoLoi('Địa điểm bắt buộc và tối đa 200 ký tự');
    END IF;
    IF p_NoiDung IS NULL OR TRIM(p_NoiDung) = '' OR CHAR_LENGTH(TRIM(p_NoiDung)) > 10000 THEN
        CALL sp_BaoLoi('Nội dung bắt buộc và tối đa 10000 ký tự');
    END IF;
    IF p_MucDo IS NULL OR p_MucDo NOT IN ('NHE','TRUNG_BINH','NGHIEM_TRONG') THEN
        CALL sp_BaoLoi('Mức độ vi phạm không hợp lệ');
    END IF;

    INSERT INTO BienBanViPham (MaSinhVien, MaPhong, NguoiLap, ThoiGianViPham, DiaDiem, NoiDung, MucDo, TrangThai, NgayLap)
    VALUES (p_MaSinhVien, p_MaPhong, p_MaNhanVien, p_ThoiGianViPham, TRIM(p_DiaDiem), TRIM(p_NoiDung), p_MucDo, 'MOI_LAP', NOW());
    SET p_MaBienBan = LAST_INSERT_ID();
    COMMIT;
END$$

-- Trình Ban quản lý xem xét
CREATE PROCEDURE sp_TrinhXemXetBienBan(IN p_MaNhanVien INT, IN p_MaBienBan INT)
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'NHAN_VIEN_QUAN_LY_KTX', NULL);
    SELECT TrangThai INTO v_TrangThai FROM BienBanViPham WHERE MaBienBan = p_MaBienBan FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy biên bản'); END IF;
    IF v_TrangThai <> 'MOI_LAP' OR EXISTS (SELECT 1 FROM XuLyViPham WHERE MaBienBan = p_MaBienBan) THEN
        CALL sp_BaoLoi('Biên bản đã được trình hoặc xử lý');
    END IF;

    UPDATE BienBanViPham SET TrangThai = 'CHO_XEM_XET' WHERE MaBienBan = p_MaBienBan;
    COMMIT;
END$$

-- Ban quản lý quyết định xử lý (phạt tiền phải có số tiền; trigger đặt biên bản "Đã xử lý")
CREATE PROCEDURE sp_QuyetDinhXuLyViPham(IN p_MaNhanVien INT, IN p_MaBienBan INT, IN p_HinhThucXuLy VARCHAR(100),
                                        IN p_SoTienPhat DECIMAL(12,2), IN p_GhiChu VARCHAR(500))
BEGIN
    DECLARE v_TrangThai VARCHAR(30);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    CALL sp_YeuCauVaiTro(p_MaNhanVien, 'BAN_QUAN_LY_KTX', NULL);
    SELECT TrangThai INTO v_TrangThai FROM BienBanViPham WHERE MaBienBan = p_MaBienBan FOR UPDATE;
    IF v_TrangThai IS NULL THEN CALL sp_BaoLoi('Không tìm thấy biên bản'); END IF;
    IF v_TrangThai = 'DA_XU_LY' OR EXISTS (SELECT 1 FROM XuLyViPham WHERE MaBienBan = p_MaBienBan) THEN
        CALL sp_BaoLoi('Biên bản đã có quyết định xử lý');
    END IF;
    IF p_HinhThucXuLy IS NULL OR TRIM(p_HinhThucXuLy) = '' OR CHAR_LENGTH(TRIM(p_HinhThucXuLy)) > 100 THEN
        CALL sp_BaoLoi('Hình thức xử lý bắt buộc và tối đa 100 ký tự');
    END IF;
    IF p_SoTienPhat IS NOT NULL AND p_SoTienPhat < 0 THEN CALL sp_BaoLoi('Số tiền phạt không hợp lệ'); END IF;
    IF p_GhiChu IS NOT NULL AND CHAR_LENGTH(p_GhiChu) > 500 THEN CALL sp_BaoLoi('Ghi chú tối đa 500 ký tự'); END IF;

    -- trigger trg_XuLyViPham_BI kiểm tra "Phạt tiền" phải có số tiền; trg_XuLyViPham_AI đặt trạng thái DA_XU_LY
    INSERT INTO XuLyViPham (MaBienBan, NguoiQuyetDinh, HinhThucXuLy, SoTienPhat, NgayQuyetDinh, GhiChu)
    VALUES (p_MaBienBan, p_MaNhanVien, TRIM(p_HinhThucXuLy), p_SoTienPhat, NOW(), NULLIF(TRIM(p_GhiChu), ''));
    COMMIT;
END$$

-- Danh sách biên bản (SINH_VIEN: chỉ của mình; quản lý / Ban quản lý: tất cả). Mọi bộ lọc có thể để NULL.
CREATE PROCEDURE sp_TimBienBanViPham(IN p_VaiTro VARCHAR(50), IN p_Ma INT, IN p_TuKhoa VARCHAR(100),
                                     IN p_TrangThai VARCHAR(30), IN p_TuNgay DATE, IN p_DenNgay DATE, IN p_MucDo VARCHAR(20))
BEGIN
    DECLARE v_MaSinhVien INT;
    IF p_TuNgay IS NOT NULL AND p_DenNgay IS NOT NULL AND p_TuNgay > p_DenNgay THEN
        CALL sp_BaoLoi('Ngày bắt đầu không được sau ngày kết thúc');
    END IF;
    IF p_MucDo IS NOT NULL AND p_MucDo <> '' AND p_MucDo NOT IN ('NHE','TRUNG_BINH','NGHIEM_TRONG') THEN
        CALL sp_BaoLoi('Mức độ lọc không hợp lệ');
    END IF;
    IF p_VaiTro = 'SINH_VIEN' THEN
        SET v_MaSinhVien = p_Ma;
    ELSEIF p_VaiTro IN ('BAN_QUAN_LY_KTX', 'NHAN_VIEN_QUAN_LY_KTX') THEN
        CALL sp_YeuCauVaiTro(p_Ma, p_VaiTro, NULL);
    ELSE
        CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
    END IF;

    SELECT b.*
      FROM v_BienBanViPhamChiTiet b
     WHERE (v_MaSinhVien IS NULL OR b.MaSinhVien = v_MaSinhVien)
       AND (p_TrangThai IS NULL OR p_TrangThai = '' OR b.TrangThai = p_TrangThai)
       AND (p_MucDo IS NULL OR p_MucDo = '' OR b.MucDo = p_MucDo)
       AND (p_TuNgay IS NULL OR DATE(b.ThoiGianViPham) >= p_TuNgay)
       AND (p_DenNgay IS NULL OR DATE(b.ThoiGianViPham) <= p_DenNgay)
       AND (COALESCE(TRIM(p_TuKhoa), '') = ''
            OR b.HoTen LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
            OR b.MaSoSinhVien LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
            OR b.DiaDiem LIKE CONCAT('%', TRIM(p_TuKhoa), '%')
            OR CAST(b.MaBienBan AS CHAR) LIKE CONCAT('%', TRIM(p_TuKhoa), '%'))
     ORDER BY b.ThoiGianViPham DESC, b.MaBienBan DESC;
END$$

-- ---------------------------------------------------------------------
-- 10.8 SỐ VIỆC CHỜ XỬ LÝ theo vai trò (hiện ở trang chủ)
-- p_VaiTro: SINH_VIEN (p_Ma = MaSinhVien) hoặc tên vai trò nhân viên (p_Ma = MaNhanVien)
-- Trả về các dòng (Nhan, SoLuong) và dòng cuối 'TONG'.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_DemViecChoXuLy(IN p_VaiTro VARCHAR(50), IN p_Ma INT)
BEGIN
    DROP TEMPORARY TABLE IF EXISTS tmp_ViecCho;
    CREATE TEMPORARY TABLE tmp_ViecCho (Nhan VARCHAR(100) NOT NULL, SoLuong INT NOT NULL);

    IF p_VaiTro = 'SINH_VIEN' THEN
        INSERT INTO tmp_ViecCho VALUES
          ('Hợp đồng chờ bạn xác nhận', (SELECT COUNT(*) FROM HopDong WHERE MaSinhVien = p_Ma AND TrangThai = 'Chờ sinh viên xác nhận')),
          ('Hồ sơ cần bổ sung', (SELECT COUNT(*) FROM DonDangKy WHERE MaSinhVien = p_Ma AND TrangThai = 'CAN_BO_SUNG')),
          ('Hóa đơn cần thanh toán', (SELECT COUNT(*) FROM HoaDon WHERE MaSinhVien = p_Ma AND TrangThai IN ('CHUA_THANH_TOAN','MOT_PHAN','QUA_HAN')));
    ELSE
        CALL sp_YeuCauVaiTro(p_Ma, p_VaiTro, NULL);
        IF p_VaiTro = 'BAN_QUAN_LY_KTX' THEN
            INSERT INTO tmp_ViecCho VALUES
              ('Hồ sơ đăng ký chờ duyệt', (SELECT COUNT(*) FROM DonDangKy WHERE TrangThai = 'CHO_DUYET')),
              ('Hợp đồng chờ duyệt', (SELECT COUNT(*) FROM HopDong WHERE TrangThai = 'Chờ duyệt')),
              ('Yêu cầu hợp đồng chờ duyệt', (SELECT COUNT(*) FROM YeuCauHopDong WHERE TrangThai = 'CHO_DUYET')),
              ('Chi phí bảo trì chờ duyệt', (SELECT COUNT(*) FROM PhanAnhBaoTri f
                    JOIN PhanCongBaoTri pc ON pc.MaPhanAnh = f.MaPhanAnh AND pc.MaNhanVienBaoTri = fn_NhanVienPhuTrach(f.MaPhanAnh)
                   WHERE pc.TrangThaiDuyet = 'CHO_DUYET')),
              ('Biên bản chờ xem xét', (SELECT COUNT(*) FROM BienBanViPham WHERE TrangThai = 'CHO_XEM_XET'));
        ELSEIF p_VaiTro = 'NHAN_VIEN_QUAN_LY_KTX' THEN
            INSERT INTO tmp_ViecCho VALUES
              ('Hồ sơ đăng ký mới', (SELECT COUNT(*) FROM DonDangKy WHERE TrangThai IN ('CHO_KIEM_TRA','DA_TIEP_NHAN'))),
              ('Hồ sơ đã duyệt chờ bố trí phòng', (SELECT COUNT(*) FROM DonDangKy WHERE TrangThai = 'DA_DUYET')),
              ('Hợp đồng cần xử lý', (SELECT COUNT(*) FROM HopDong
                   WHERE TrangThai IN ('Sinh viên đã đồng ý','Sinh viên đề nghị sửa','Ban quản lý từ chối'))),
              ('Phản ánh mới / chờ nghiệm thu', (SELECT COUNT(*) FROM PhanAnhBaoTri WHERE TrangThai IN ('MOI_GUI','DANG_TIEP_NHAN','CHO_NGHIEM_THU'))),
              ('Biên bản mới lập', (SELECT COUNT(*) FROM BienBanViPham WHERE TrangThai = 'MOI_LAP'));
        ELSEIF p_VaiTro = 'NHAN_VIEN_THU_PHI' THEN
            INSERT INTO tmp_ViecCho VALUES
              ('Giao dịch chờ xác nhận', (SELECT COUNT(*) FROM ThanhToan WHERE TrangThai = 'CHO_XAC_NHAN')),
              ('Hóa đơn quá hạn', (SELECT COUNT(*) FROM HoaDon WHERE TrangThai = 'QUA_HAN'));
        ELSEIF p_VaiTro = 'NHAN_VIEN_BAO_TRI' THEN
            INSERT INTO tmp_ViecCho VALUES
              ('Phản ánh được giao', (SELECT COUNT(*) FROM PhanAnhBaoTri f
                   WHERE f.TrangThai IN ('DA_PHAN_CONG','DANG_XU_LY') AND fn_NhanVienPhuTrach(f.MaPhanAnh) = p_Ma));
        END IF;
    END IF;

    SELECT Nhan, SoLuong FROM tmp_ViecCho
    UNION ALL
    SELECT 'TONG', COALESCE(SUM(SoLuong), 0) FROM tmp_ViecCho;
    DROP TEMPORARY TABLE tmp_ViecCho;
END$$

DELIMITER ;


-- =====================================================================
-- PHẦN 11. VIEW (tra cứu, báo cáo - thống kê)
-- =====================================================================

CREATE VIEW v_DonDangKyChiTiet AS
SELECT d.MaDon, d.MaSinhVien, sv.MaSoSinhVien, sv.HoTen, sv.Lop, sv.Khoa,
       d.NgayBatDau, d.NgayKetThuc, d.MaLoaiPhong, lp.TenLoai, d.MaToaNha, tn.TenToaNha,
       d.NguyenVong, d.TrangThai, fn_NhanTrangThaiDon(d.TrangThai) AS NhanTrangThai,
       d.GhiChuXuLy, d.NgayGui, d.NgayCapNhat
  FROM DonDangKy d
  JOIN SinhVien sv ON sv.MaSinhVien = d.MaSinhVien
  LEFT JOIN LoaiPhong lp ON lp.MaLoaiPhong = d.MaLoaiPhong
  LEFT JOIN ToaNha tn ON tn.MaToaNha = d.MaToaNha;

CREATE VIEW v_DonDangKyTheoTrangThai AS
SELECT TrangThai, fn_NhanTrangThaiDon(TrangThai) AS NhanTrangThai, COUNT(*) AS SoDon
  FROM DonDangKy GROUP BY TrangThai;

CREATE VIEW v_PhongChiTiet AS
SELECT p.MaPhong, p.TenPhong, p.MaToaNha, tn.TenToaNha, p.MaLoaiPhong, lp.TenLoai, lp.GiaCoBan,
       p.SucChua, p.SoNguoiHienTai, p.SucChua - p.SoNguoiHienTai AS SoChoTrong, p.TrangThai
  FROM Phong p
  JOIN ToaNha tn ON tn.MaToaNha = p.MaToaNha
  JOIN LoaiPhong lp ON lp.MaLoaiPhong = p.MaLoaiPhong;

-- Sinh viên đang ở phòng và chưa có hợp đồng đang mở -> có thể lập hợp đồng
CREATE VIEW v_UngVienLapHopDong AS
SELECT sv.MaSinhVien, sv.MaSoSinhVien, sv.HoTen, sv.Lop, sv.Khoa,
       pb.MaPhong, p.TenPhong, tn.TenToaNha, lp.TenLoai, lp.GiaCoBan, pb.NgayVao
  FROM PhanBoPhong pb
  JOIN SinhVien sv ON sv.MaSinhVien = pb.MaSinhVien
  JOIN Phong p ON p.MaPhong = pb.MaPhong
  JOIN ToaNha tn ON tn.MaToaNha = p.MaToaNha
  JOIN LoaiPhong lp ON lp.MaLoaiPhong = p.MaLoaiPhong
 WHERE pb.TrangThai = 'Đang lưu trú' AND fn_SinhVienCoHopDongMo(sv.MaSinhVien) = 0;

-- Sinh viên có hợp đồng hiệu lực (mới nhất) để chọn khi lập hóa đơn
CREATE VIEW v_SinhVienDangO_LapHoaDon AS
SELECT sv.MaSinhVien, sv.MaSoSinhVien, sv.HoTen, sv.Lop, sv.Khoa,
       h.MaHopDong, h.MaPhong, p.TenPhong, tn.TenToaNha, lp.TenLoai,
       h.GiaThue, h.NgayBatDau, h.NgayKetThuc
  FROM HopDong h
  JOIN SinhVien sv ON sv.MaSinhVien = h.MaSinhVien
  JOIN Phong p ON p.MaPhong = h.MaPhong
  JOIN ToaNha tn ON tn.MaToaNha = p.MaToaNha
  JOIN LoaiPhong lp ON lp.MaLoaiPhong = p.MaLoaiPhong
 WHERE h.MaHopDong = fn_HopDongHieuLucCuaSinhVien(h.MaSinhVien);

-- Hóa đơn còn nợ
CREATE VIEW v_CongNoHoaDon AS
SELECT h.MaHoaDon, sv.MaSinhVien, sv.MaSoSinhVien, sv.HoTen, h.KyThu, h.TongTien,
       fn_SoTienDaThu(h.MaHoaDon) AS DaThu, fn_SoConNo(h.MaHoaDon) AS ConNo,
       h.HanThanhToan, h.TrangThai
  FROM HoaDon h JOIN SinhVien sv ON sv.MaSinhVien = h.MaSinhVien
 WHERE h.TrangThai IN ('CHUA_THANH_TOAN', 'MOT_PHAN', 'QUA_HAN');

CREATE VIEW v_BaoCaoThuPhiKy AS
SELECT h.KyThu,
       SUM(h.TongTien) AS PhaiThu,
       SUM(fn_SoTienDaThu(h.MaHoaDon)) AS DaThu,
       SUM(h.TongTien) - SUM(fn_SoTienDaThu(h.MaHoaDon)) AS ConNo,
       COUNT(*) AS SoHoaDon,
       SUM(h.TrangThai = 'QUA_HAN') AS SoQuaHan
  FROM HoaDon h WHERE h.TrangThai <> 'DA_HUY' GROUP BY h.KyThu;

CREATE VIEW v_HoaDonTheoTrangThai AS
SELECT KyThu, TrangThai, COUNT(*) AS SoHoaDon FROM HoaDon GROUP BY KyThu, TrangThai;

CREATE VIEW v_ThuTheoKhoan AS
SELECT h.KyThu, c.LoaiKhoan, SUM(c.ThanhTien) AS TongTien
  FROM ChiTietHoaDon c JOIN HoaDon h ON h.MaHoaDon = c.MaHoaDon
 WHERE h.TrangThai <> 'DA_HUY' GROUP BY h.KyThu, c.LoaiKhoan;

CREATE VIEW v_ThuTheoPhuongThuc AS
SELECT h.KyThu, t.PhuongThuc, SUM(t.SoTien) AS TongTien
  FROM ThanhToan t JOIN HoaDon h ON h.MaHoaDon = t.MaHoaDon
 WHERE t.TrangThai = 'THANH_CONG' GROUP BY h.KyThu, t.PhuongThuc;

CREATE VIEW v_ThongKeToaNha AS
SELECT tn.MaToaNha, tn.TenToaNha,
       COALESCE(SUM(p.SucChua), 0) AS SucChua,
       COALESCE(SUM(p.SoNguoiHienTai), 0) AS DangO,
       COALESCE(SUM(p.SucChua), 0) - COALESCE(SUM(p.SoNguoiHienTai), 0) AS ConTrong,
       CASE WHEN COALESCE(SUM(p.SucChua), 0) = 0 THEN 0
            ELSE ROUND(SUM(p.SoNguoiHienTai) * 100.0 / SUM(p.SucChua)) END AS TyLe
  FROM ToaNha tn LEFT JOIN Phong p ON p.MaToaNha = tn.MaToaNha
 GROUP BY tn.MaToaNha, tn.TenToaNha;

CREATE VIEW v_HopDongTheoTrangThai AS
SELECT TrangThai, COUNT(*) AS SoHopDong FROM HopDong GROUP BY TrangThai;

CREATE VIEW v_BaoTriTheoTrangThai AS
SELECT TrangThai, COUNT(*) AS SoPhanAnh FROM PhanAnhBaoTri GROUP BY TrangThai;

CREATE VIEW v_ViPhamTheoMucDo AS
SELECT MucDo, COUNT(*) AS SoBienBan FROM BienBanViPham GROUP BY MucDo;

-- Số liệu tổng quan (một dòng)
CREATE VIEW v_TongQuanHeThong AS
SELECT (SELECT COUNT(*) FROM SinhVien) AS TongSinhVien,
       (SELECT COUNT(DISTINCT MaSinhVien) FROM DonDangKy WHERE TrangThai <> 'DA_HUY') AS SinhVienDaDangKy,
       (SELECT COUNT(DISTINCT MaSinhVien) FROM PhanBoPhong WHERE TrangThai = 'Đang lưu trú') AS SinhVienDangO,
       (SELECT COUNT(*) FROM HopDong WHERE TrangThai IN ('Hiệu lực','Gia hạn','Sắp hết hạn')) AS HopDongHieuLuc,
       (SELECT COUNT(*) FROM ThanhToan WHERE TrangThai = 'CHO_XAC_NHAN') AS GiaoDichChoXacNhan,
       (SELECT COALESCE(SUM(TongChiPhi), 0) FROM PhanCongBaoTri WHERE TrangThaiDuyet <> 'TU_CHOI') AS TongChiPhiBaoTri;

-- Phản ánh kèm phân công hiện tại (dòng phân công mới nhất)
CREATE VIEW v_PhanAnhChiTiet AS
SELECT f.MaPhanAnh, f.MaSinhVien, sv.HoTen, sv.MaSoSinhVien, f.MaPhong, f.TenThietBi, f.TieuDe, f.MoTa,
       f.ThoiDiemXayRa, f.NgayGui, f.MucDo, f.TrangThai, f.NguoiTiepNhan, f.LyDoTuChoi,
       pc.MaNhanVienBaoTri, nv.TenDangNhap AS TenKyThuat, nv.HoTen AS HoTenKyThuat,
       pc.HanXuLy, pc.KetQuaKiemTra, pc.NoiDungSuaChua, pc.NgayHoanThanh,
       pc.TongChiPhi, pc.TrangThaiDuyet, pc.GhiChuDuyet
  FROM PhanAnhBaoTri f
  JOIN SinhVien sv ON sv.MaSinhVien = f.MaSinhVien
  LEFT JOIN PhanCongBaoTri pc ON pc.MaPhanAnh = f.MaPhanAnh AND pc.MaNhanVienBaoTri = fn_NhanVienPhuTrach(f.MaPhanAnh)
  LEFT JOIN NhanVien nv ON nv.MaNhanVien = pc.MaNhanVienBaoTri;

CREATE VIEW v_BienBanViPhamChiTiet AS
SELECT b.MaBienBan, b.MaSinhVien, sv.MaSoSinhVien, sv.HoTen, b.MaPhong, b.NguoiLap, nl.TenDangNhap AS TenNguoiLap,
       b.ThoiGianViPham, b.DiaDiem, b.NoiDung, b.MucDo, b.TrangThai, b.NgayLap,
       x.MaXuLy, x.HinhThucXuLy, x.SoTienPhat, x.NgayQuyetDinh, x.GhiChu AS GhiChuXuLy,
       qd.TenDangNhap AS TenNguoiQuyetDinh
  FROM BienBanViPham b
  JOIN SinhVien sv ON sv.MaSinhVien = b.MaSinhVien
  JOIN NhanVien nl ON nl.MaNhanVien = b.NguoiLap
  LEFT JOIN XuLyViPham x ON x.MaBienBan = b.MaBienBan
  LEFT JOIN NhanVien qd ON qd.MaNhanVien = x.NguoiQuyetDinh;


-- =====================================================================
-- PHẦN 12. DỮ LIỆU MẪU (năm học 2026-2027, hôm nay 15/11/2026)
--   10 sinh viên: sv001 (Nguyễn Văn An) CHƯA đăng ký KTX; sv002..sv010 (9 sinh viên) đã đăng ký và đang ở.
--   Sĩ số phòng, tổng tiền hóa đơn, tổng chi phí vật tư... KHÔNG nhập tay: do trigger tự tính.
-- =====================================================================

-- ---------- 1. Vai trò nhân viên (4) ----------
INSERT INTO VaiTro (TenVaiTro, MoTa) VALUES
('BAN_QUAN_LY_KTX',       'Quản lý toàn bộ hệ thống'),
('NHAN_VIEN_QUAN_LY_KTX', 'Quản lý phòng và sinh viên'),
('NHAN_VIEN_THU_PHI',     'Quản lý thu phí và thanh toán'),
('NHAN_VIEN_BAO_TRI',     'Tiếp nhận và xử lý bảo trì');

-- ---------- 2. Nhân viên (4) ----------
INSERT INTO NhanVien (TenDangNhap, MatKhau, HoTen, Email, SoDienThoai, MaVaiTro) VALUES
('admin',    '123', 'Ban quản lý KTX',        'admin@ktx.example.com',    '0910000001', 1),   -- 1
('nvquanly', '123', 'Nhân viên quản lý KTX',  'nvquanly@ktx.example.com', '0910000002', 2),   -- 2
('nvthuphi', '123', 'Nhân viên thu phí',      'nvthuphi@ktx.example.com', '0910000003', 3),   -- 3
('nvbaotri', '123', 'Nhân viên bảo trì',      'nvbaotri@ktx.example.com', '0910000004', 4);   -- 4

-- ---------- 3. Sinh viên (10), tài khoản đăng nhập nằm ngay trong bảng SinhVien ----------
INSERT INTO SinhVien (TenDangNhap, MatKhau, MaSoSinhVien, HoTen, GioiTinh, NgaySinh, Email, SoDienThoai, DiaChi, Lop, Khoa) VALUES
('sv001', '123', '2001240001', 'Nguyễn Văn An',    'NAM', '2004-03-15', 'an.sv@example.com',    '0900000001', 'Đồng Nai',          '15DHTH01', 'Công nghệ thông tin'),
('sv002', '123', '2001240002', 'Trần Thị Mai',     'NU',  '2004-08-22', 'mai.sv@example.com',   '0900000002', 'Bình Dương',        '15DHTH02', 'Công nghệ thông tin'),
('sv003', '123', '2001240003', 'Lê Hoàng Nam',     'NAM', '2004-01-10', 'nam.sv@example.com',   '0900000003', 'Long An',           '15DHKT01', 'Kinh tế'),
('sv004', '123', '2001240004', 'Phạm Quốc Huy',    'NAM', '2003-11-05', 'huy.sv@example.com',   '0900000004', 'Tiền Giang',        '15DHTH01', 'Công nghệ thông tin'),
('sv005', '123', '2001240005', 'Võ Thị Lan',       'NU',  '2004-06-18', 'lan.sv@example.com',   '0900000005', 'Bến Tre',           '15DHNN01', 'Ngoại ngữ'),
('sv006', '123', '2001240006', 'Đặng Minh Khoa',   'NAM', '2004-09-27', 'khoa.sv@example.com',  '0900000006', 'Tây Ninh',          '15DHKT02', 'Kinh tế'),
('sv007', '123', '2001240007', 'Bùi Thị Hương',    'NU',  '2004-02-14', 'huong.sv@example.com', '0900000007', 'Đồng Tháp',         '15DHNN02', 'Ngoại ngữ'),
('sv008', '123', '2001240008', 'Hoàng Thanh Tùng', 'NAM', '2003-12-30', 'tung.sv@example.com',  '0900000008', 'Bà Rịa - Vũng Tàu', '15DHTH03', 'Công nghệ thông tin'),
('sv009', '123', '2001240009', 'Ngô Thị Thu',      'NU',  '2004-05-09', 'thu.sv@example.com',   '0900000009', 'Cần Thơ',           '15DHKT01', 'Kinh tế'),
('sv010', '123', '2001240010', 'Đỗ Thu Trang',     'NU',  '2004-07-21', 'trang.sv@example.com', '0900000010', 'TP. Hồ Chí Minh',   '15DHTH02', 'Công nghệ thông tin');

-- ---------- 4. Tòa nhà (4) ----------
INSERT INTO ToaNha (MaToaNha, TenToaNha, SoTang, LoaiToa) VALUES
('TNA', 'Tòa nhà A', 5, 'Ký túc xá Nam'),
('TNB', 'Tòa nhà B', 5, 'Ký túc xá Nữ'),
('TNC', 'Tòa nhà C', 7, 'Ký túc xá Hỗn hợp'),
('TND', 'Tòa nhà D', 6, 'Ký túc xá Nữ');

-- ---------- 5. Loại phòng (4) ----------
INSERT INTO LoaiPhong (MaLoaiPhong, TenLoai, SucChua, GiaCoBan) VALUES
('LP_TC8',  'Phòng tiêu chuẩn (8 người)', 8, 3500000.00),
('LP_TC6',  'Phòng tiêu chuẩn (6 người)', 6, 4000000.00),
('LP_DV4',  'Phòng dịch vụ (4 người)',    4, 5000000.00),
('LP_VIP2', 'Phòng cao cấp (2 người)',    2, 7000000.00);

-- ---------- 6. Phòng (10) - SoNguoiHienTai / TrangThai được trigger của PhanBoPhong cập nhật ở bước 7 ----------
INSERT INTO Phong (MaPhong, TenPhong, MaToaNha, MaLoaiPhong, SucChua) VALUES
('A101', 'Phòng A101', 'TNA', 'LP_TC8', 8),
('A102', 'Phòng A102', 'TNA', 'LP_TC8', 8),
('A103', 'Phòng A103', 'TNA', 'LP_DV4', 4),
('A201', 'Phòng A201', 'TNA', 'LP_TC6', 6),
('B201', 'Phòng B201', 'TNB', 'LP_TC8', 8),
('B202', 'Phòng B202', 'TNB', 'LP_TC8', 8),
('B203', 'Phòng B203', 'TNB', 'LP_DV4', 4),
('C301', 'Phòng C301', 'TNC', 'LP_TC8', 8),
('C302', 'Phòng C302', 'TNC', 'LP_TC6', 6),
('D101', 'Phòng D101', 'TND', 'LP_VIP2', 2);

-- ---------- 7. Phân bổ phòng (9 sinh viên đã đăng ký, vào ở 01/09/2026) - khóa chính (MaPhong, MaSinhVien) ----------
INSERT INTO PhanBoPhong (MaPhong, MaSinhVien, NgayVao, NgayRa, TrangThai) VALUES
('B201', 2, '2026-09-01', NULL, 'Đang lưu trú'),
('C301', 3, '2026-09-01', NULL, 'Đang lưu trú'),
('A102', 4, '2026-09-01', NULL, 'Đang lưu trú'),
('B202', 5, '2026-09-01', NULL, 'Đang lưu trú'),
('A101', 6, '2026-09-01', NULL, 'Đang lưu trú'),
('B201', 7, '2026-09-01', NULL, 'Đang lưu trú'),
('A103', 8, '2026-09-01', NULL, 'Đang lưu trú'),
('B203', 9, '2026-09-01', NULL, 'Đang lưu trú'),
('C302', 10, '2026-09-01', NULL, 'Đang lưu trú');

-- ---------- 8. Đơn đăng ký (9) - đã bố trí phòng; sv001 không có đơn ----------
INSERT INTO DonDangKy (MaSinhVien, NgayBatDau, NgayKetThuc, MaLoaiPhong, MaToaNha, NguyenVong, TrangThai, GhiChuXuLy, NgayGui, NgayCapNhat) VALUES
(2, '2026-09-01', '2027-08-31', 'LP_TC8', 'TNB', NULL, 'DA_BO_TRI', 'Bố trí phòng B201', '2026-08-10 08:10:00', '2026-08-20 09:05:00'),
(3, '2026-09-01', '2027-08-31', 'LP_TC8', 'TNC', NULL, 'DA_BO_TRI', 'Bố trí phòng C301', '2026-08-10 08:20:00', '2026-08-20 09:10:00'),
(4, '2026-09-01', '2027-08-31', 'LP_TC8', 'TNA', NULL, 'DA_BO_TRI', 'Bố trí phòng A102', '2026-08-10 08:00:00', '2026-08-20 09:15:00'),
(5, '2026-09-01', '2027-08-31', 'LP_TC8', 'TNB', NULL, 'DA_BO_TRI', 'Bố trí phòng B202', '2026-08-11 08:10:00', '2026-08-20 09:20:00'),
(6, '2026-09-01', '2027-08-31', 'LP_TC8', 'TNA', NULL, 'DA_BO_TRI', 'Bố trí phòng A101', '2026-08-11 08:20:00', '2026-08-20 09:25:00'),
(7, '2026-09-01', '2027-08-31', 'LP_TC8', 'TNB', NULL, 'DA_BO_TRI', 'Bố trí phòng B201', '2026-08-11 08:00:00', '2026-08-20 09:30:00'),
(8, '2026-09-01', '2027-08-31', 'LP_DV4', 'TNA', 'Phòng ít người', 'DA_BO_TRI', 'Bố trí phòng A103', '2026-08-12 08:10:00', '2026-08-20 09:35:00'),
(9, '2026-09-01', '2027-08-31', 'LP_DV4', 'TNB', 'Phòng ít người', 'DA_BO_TRI', 'Bố trí phòng B203', '2026-08-12 08:20:00', '2026-08-20 09:40:00'),
(10, '2026-09-01', '2027-08-31', 'LP_TC6', 'TNC', NULL, 'DA_BO_TRI', 'Bố trí phòng C302', '2026-08-12 08:00:00', '2026-08-20 09:45:00');

-- ---------- 9. Lịch sử đăng ký (45 = 9 đơn x 5 bước) ----------
INSERT INTO LichSuDangKy (MaDon, TrangThai, HanhDong, NguoiXuLy, GhiChu, ThoiGian) VALUES
(1, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv002', NULL, '2026-08-10 08:10:00'),
(1, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:03:00'),
(1, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:03:00'),
(1, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:03:00'),
(1, 'DA_BO_TRI', 'Bố trí phòng B201', 'nvquanly', NULL, '2026-08-20 09:05:00'),
(2, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv003', NULL, '2026-08-10 08:20:00'),
(2, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:06:00'),
(2, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:06:00'),
(2, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:06:00'),
(2, 'DA_BO_TRI', 'Bố trí phòng C301', 'nvquanly', NULL, '2026-08-20 09:10:00'),
(3, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv004', NULL, '2026-08-10 08:00:00'),
(3, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:09:00'),
(3, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:09:00'),
(3, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:09:00'),
(3, 'DA_BO_TRI', 'Bố trí phòng A102', 'nvquanly', NULL, '2026-08-20 09:15:00'),
(4, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv005', NULL, '2026-08-11 08:10:00'),
(4, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:12:00'),
(4, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:12:00'),
(4, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:12:00'),
(4, 'DA_BO_TRI', 'Bố trí phòng B202', 'nvquanly', NULL, '2026-08-20 09:20:00'),
(5, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv006', NULL, '2026-08-11 08:20:00'),
(5, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:15:00'),
(5, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:15:00'),
(5, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:15:00'),
(5, 'DA_BO_TRI', 'Bố trí phòng A101', 'nvquanly', NULL, '2026-08-20 09:25:00'),
(6, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv007', NULL, '2026-08-11 08:00:00'),
(6, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:18:00'),
(6, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:18:00'),
(6, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:18:00'),
(6, 'DA_BO_TRI', 'Bố trí phòng B201', 'nvquanly', NULL, '2026-08-20 09:30:00'),
(7, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv008', NULL, '2026-08-12 08:10:00'),
(7, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:21:00'),
(7, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:21:00'),
(7, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:21:00'),
(7, 'DA_BO_TRI', 'Bố trí phòng A103', 'nvquanly', NULL, '2026-08-20 09:35:00'),
(8, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv009', NULL, '2026-08-12 08:20:00'),
(8, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:24:00'),
(8, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:24:00'),
(8, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:24:00'),
(8, 'DA_BO_TRI', 'Bố trí phòng B203', 'nvquanly', NULL, '2026-08-20 09:40:00'),
(9, 'CHO_KIEM_TRA', 'Gửi hồ sơ đăng ký', 'sv010', NULL, '2026-08-12 08:00:00'),
(9, 'DA_TIEP_NHAN', 'Tiếp nhận hồ sơ', 'nvquanly', NULL, '2026-08-15 08:27:00'),
(9, 'CHO_DUYET', 'Chuyển hồ sơ trình Ban quản lý duyệt', 'nvquanly', 'Hồ sơ đủ điều kiện', '2026-08-16 08:27:00'),
(9, 'DA_DUYET', 'Phê duyệt hồ sơ', 'admin', NULL, '2026-08-18 09:27:00'),
(9, 'DA_BO_TRI', 'Bố trí phòng C302', 'nvquanly', NULL, '2026-08-20 09:45:00');

-- ---------- 10. Hợp đồng (8) - sv010 chưa có hợp đồng (để nhân viên quản lý lập) ----------
INSERT INTO HopDong (MaSinhVien, MaPhong, NgayBatDau, NgayKetThuc, GiaThue, TrangThai, NgayLap, NguoiLap) VALUES
(2, 'B201', '2026-09-01', '2027-08-31', 3500000, 'Hiệu lực', '2026-08-27', 'nvquanly'),
(4, 'A102', '2026-09-01', '2027-08-31', 3500000, 'Hiệu lực', '2026-08-27', 'nvquanly'),
(5, 'B202', '2026-09-01', '2027-08-31', 3500000, 'Hiệu lực', '2026-08-27', 'nvquanly'),
(6, 'A101', '2026-09-01', '2027-08-31', 3500000, 'Hiệu lực', '2026-08-27', 'nvquanly'),
(7, 'B201', '2026-09-01', '2027-08-31', 3500000, 'Hiệu lực', '2026-08-27', 'nvquanly'),
(8, 'A103', '2026-09-01', '2027-08-31', 5000000, 'Hiệu lực', '2026-08-27', 'nvquanly'),
(3, 'C301', '2026-09-01', '2027-08-31', 3500000, 'Chờ sinh viên xác nhận', '2026-11-12', 'nvquanly'),
(9, 'B203', '2026-09-01', '2027-08-31', 5000000, 'Chờ duyệt', '2026-11-12', 'nvquanly');

-- ---------- 11. Yêu cầu hợp đồng (1) ----------
INSERT INTO YeuCauHopDong (MaHopDong, MaSinhVien, Loai, LyDo, SoThangGiaHan, MaPhongMoi, TrangThai, NgayGui) VALUES
(2, 4, 'GIA_HAN', 'Em muốn ở tiếp để thuận tiện đi học', 6, NULL, 'CHO_DUYET', '2026-11-10 09:30:00');

-- ---------- 12. Nhật ký xử lý (lập hợp đồng, đồng ý, duyệt, yêu cầu...) ----------
INSERT INTO NhatKyXuLy (Loai, MaSinhVien, MaHopDong, HanhDong, TrangThai, Mau, NguoiXuLy, GhiChu, ThoiGian) VALUES
('HOP_DONG', 2, 1, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng B201, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-25 08:30:00'),
('HOP_DONG', 4, 2, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng A102, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-25 08:30:00'),
('HOP_DONG', 5, 3, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng B202, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-25 08:30:00'),
('HOP_DONG', 6, 4, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng A101, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-25 08:30:00'),
('HOP_DONG', 7, 5, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng B201, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-25 08:30:00'),
('HOP_DONG', 8, 6, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng A103, 01/09/2026 → 31/08/2027, giá thuê 5,000,000 đ', '2026-08-25 08:30:00'),
('HOP_DONG', 2, 1, 'Sinh viên đồng ý ký hợp đồng', 'Sinh viên đã đồng ý', 'success', 'sv002', 'Chờ nhân viên quản lý lập hợp đồng chính thức', '2026-08-26 10:00:00'),
('HOP_DONG', 4, 2, 'Sinh viên đồng ý ký hợp đồng', 'Sinh viên đã đồng ý', 'success', 'sv004', 'Chờ nhân viên quản lý lập hợp đồng chính thức', '2026-08-26 10:00:00'),
('HOP_DONG', 5, 3, 'Sinh viên đồng ý ký hợp đồng', 'Sinh viên đã đồng ý', 'success', 'sv005', 'Chờ nhân viên quản lý lập hợp đồng chính thức', '2026-08-26 10:00:00'),
('HOP_DONG', 6, 4, 'Sinh viên đồng ý ký hợp đồng', 'Sinh viên đã đồng ý', 'success', 'sv006', 'Chờ nhân viên quản lý lập hợp đồng chính thức', '2026-08-26 10:00:00'),
('HOP_DONG', 7, 5, 'Sinh viên đồng ý ký hợp đồng', 'Sinh viên đã đồng ý', 'success', 'sv007', 'Chờ nhân viên quản lý lập hợp đồng chính thức', '2026-08-26 10:00:00'),
('HOP_DONG', 8, 6, 'Sinh viên đồng ý ký hợp đồng', 'Sinh viên đã đồng ý', 'success', 'sv008', 'Chờ nhân viên quản lý lập hợp đồng chính thức', '2026-08-26 10:00:00'),
('HOP_DONG', 2, 1, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'Chờ duyệt', 'primary', 'nvquanly', 'Phòng B201, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-27 08:45:00'),
('HOP_DONG', 4, 2, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'Chờ duyệt', 'primary', 'nvquanly', 'Phòng A102, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-27 08:45:00'),
('HOP_DONG', 5, 3, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'Chờ duyệt', 'primary', 'nvquanly', 'Phòng B202, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-27 08:45:00'),
('HOP_DONG', 6, 4, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'Chờ duyệt', 'primary', 'nvquanly', 'Phòng A101, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-27 08:45:00'),
('HOP_DONG', 7, 5, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'Chờ duyệt', 'primary', 'nvquanly', 'Phòng B201, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-08-27 08:45:00'),
('HOP_DONG', 8, 6, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'Chờ duyệt', 'primary', 'nvquanly', 'Phòng A103, 01/09/2026 → 31/08/2027, giá thuê 5,000,000 đ', '2026-08-27 08:45:00'),
('HOP_DONG', 2, 1, 'Ban quản lý duyệt hợp đồng', 'Hiệu lực', 'success', 'admin', 'Hợp đồng có hiệu lực', '2026-08-28 09:15:00'),
('HOP_DONG', 4, 2, 'Ban quản lý duyệt hợp đồng', 'Hiệu lực', 'success', 'admin', 'Hợp đồng có hiệu lực', '2026-08-28 09:15:00'),
('HOP_DONG', 5, 3, 'Ban quản lý duyệt hợp đồng', 'Hiệu lực', 'success', 'admin', 'Hợp đồng có hiệu lực', '2026-08-28 09:15:00'),
('HOP_DONG', 6, 4, 'Ban quản lý duyệt hợp đồng', 'Hiệu lực', 'success', 'admin', 'Hợp đồng có hiệu lực', '2026-08-28 09:15:00'),
('HOP_DONG', 7, 5, 'Ban quản lý duyệt hợp đồng', 'Hiệu lực', 'success', 'admin', 'Hợp đồng có hiệu lực', '2026-08-28 09:15:00'),
('HOP_DONG', 8, 6, 'Ban quản lý duyệt hợp đồng', 'Hiệu lực', 'success', 'admin', 'Hợp đồng có hiệu lực', '2026-08-28 09:15:00'),
('HOP_DONG', 9, 8, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng B203, 01/09/2026 → 31/08/2027, giá thuê 5,000,000 đ', '2026-11-10 08:30:00'),
('YEU_CAU', 4, 2, 'Sinh viên gửi yêu cầu gia hạn hợp đồng', 'Chờ duyệt', 'primary', 'sv004', 'Gia hạn thêm 6 tháng. Lý do: Em muốn ở tiếp để thuận tiện đi học', '2026-11-10 09:30:00'),
('HOP_DONG', 9, 8, 'Sinh viên đồng ý ký hợp đồng', 'Sinh viên đã đồng ý', 'success', 'sv009', 'Chờ nhân viên quản lý lập hợp đồng chính thức', '2026-11-11 10:00:00'),
('HOP_DONG', 3, 7, 'Lập hợp đồng (bản nháp), gửi sinh viên xem xét', 'Chờ sinh viên xác nhận', 'info', 'nvquanly', 'Phòng C301, 01/09/2026 → 31/08/2027, giá thuê 3,500,000 đ', '2026-11-12 08:30:00'),
('HOP_DONG', 9, 8, 'Lập hợp đồng chính thức, chuyển Ban quản lý duyệt', 'Chờ duyệt', 'primary', 'nvquanly', 'Phòng B203, 01/09/2026 → 31/08/2027, giá thuê 5,000,000 đ', '2026-11-12 08:45:00');

-- ---------- 13. Hóa đơn (12: kỳ 2026-10 và 2026-11 của 6 sinh viên có hợp đồng hiệu lực) ----------
-- TongTien để 0, sẽ được trigger cộng từ chi tiết ở bước 14; trạng thái hóa đơn có thanh toán do trigger tính lại.
INSERT INTO HoaDon (MaSinhVien, MaHopDong, KyThu, NgayLap, HanThanhToan, TongTien, TrangThai, GhiChu) VALUES
(2, 1, '2026-10', '2026-10-05', '2026-10-20', 0, 'DA_THANH_TOAN', 'Phí KTX tháng 10/2026'),
(4, 2, '2026-10', '2026-10-05', '2026-10-20', 0, 'DA_THANH_TOAN', 'Phí KTX tháng 10/2026'),
(5, 3, '2026-10', '2026-10-05', '2026-10-20', 0, 'DA_THANH_TOAN', 'Phí KTX tháng 10/2026'),
(6, 4, '2026-10', '2026-10-05', '2026-10-20', 0, 'QUA_HAN', 'Đã thanh toán 2.000.000đ, còn nợ'),
(7, 5, '2026-10', '2026-10-05', '2026-10-20', 0, 'DA_THANH_TOAN', 'Phí KTX tháng 10/2026'),
(8, 6, '2026-10', '2026-10-05', '2026-10-20', 0, 'QUA_HAN', 'Quá hạn thanh toán'),
(2, 1, '2026-11', '2026-11-05', '2026-11-20', 0, 'DA_THANH_TOAN', 'Phí KTX tháng 11/2026'),
(4, 2, '2026-11', '2026-11-05', '2026-11-18', 0, 'CHUA_THANH_TOAN', 'Phí KTX tháng 11/2026'),
(5, 3, '2026-11', '2026-11-05', '2026-11-20', 0, 'CHUA_THANH_TOAN', 'Phí KTX tháng 11/2026'),
(6, 4, '2026-11', '2026-11-05', '2026-11-22', 0, 'CHUA_THANH_TOAN', 'Phí KTX tháng 11/2026'),
(7, 5, '2026-11', '2026-11-05', '2026-11-25', 0, 'CHUA_THANH_TOAN', 'Phí KTX tháng 11/2026'),
(8, 6, '2026-11', '2026-11-05', '2026-11-25', 0, 'CHUA_THANH_TOAN', 'Phí KTX tháng 11/2026');

-- ---------- 14. Chi tiết hóa đơn (thành tiền + tổng tiền hóa đơn do trigger tự tính) ----------
INSERT INTO ChiTietHoaDon (MaHoaDon, LoaiKhoan, MoTa, SoLuong, DonGia) VALUES
(1, 'PHONG', 'Tiền phòng tháng 10/2026', 1, 3500000),
(1, 'DIEN', 'Điện (kWh)', 100, 3000),
(1, 'NUOC', 'Nước (m3)', 5, 10000),
(1, 'WIFI', 'Internet', 1, 50000),
(2, 'PHONG', 'Tiền phòng tháng 10/2026', 1, 3500000),
(2, 'DIEN', 'Điện (kWh)', 90, 3000),
(2, 'NUOC', 'Nước (m3)', 5, 10000),
(2, 'WIFI', 'Internet', 1, 50000),
(3, 'PHONG', 'Tiền phòng tháng 10/2026', 1, 3500000),
(3, 'DIEN', 'Điện (kWh)', 110, 3000),
(3, 'NUOC', 'Nước (m3)', 7, 10000),
(3, 'WIFI', 'Internet', 1, 50000),
(4, 'PHONG', 'Tiền phòng tháng 10/2026', 1, 3500000),
(4, 'DIEN', 'Điện (kWh)', 120, 3000),
(4, 'NUOC', 'Nước (m3)', 6, 10000),
(4, 'WIFI', 'Internet', 1, 50000),
(5, 'PHONG', 'Tiền phòng tháng 10/2026', 1, 3500000),
(5, 'DIEN', 'Điện (kWh)', 80, 3000),
(5, 'NUOC', 'Nước (m3)', 4, 10000),
(5, 'WIFI', 'Internet', 1, 50000),
(6, 'PHONG', 'Tiền phòng tháng 10/2026', 1, 5000000),
(6, 'DIEN', 'Điện (kWh)', 70, 3000),
(6, 'NUOC', 'Nước (m3)', 3, 10000),
(6, 'WIFI', 'Internet', 1, 50000),
(7, 'PHONG', 'Tiền phòng tháng 11/2026', 1, 3500000),
(7, 'DIEN', 'Điện (kWh)', 95, 3000),
(7, 'NUOC', 'Nước (m3)', 5, 10000),
(7, 'WIFI', 'Internet', 1, 50000),
(8, 'PHONG', 'Tiền phòng tháng 11/2026', 1, 3500000),
(8, 'DIEN', 'Điện (kWh)', 85, 3000),
(8, 'NUOC', 'Nước (m3)', 4, 10000),
(8, 'WIFI', 'Internet', 1, 50000),
(9, 'PHONG', 'Tiền phòng tháng 11/2026', 1, 3500000),
(9, 'DIEN', 'Điện (kWh)', 105, 3000),
(9, 'NUOC', 'Nước (m3)', 6, 10000),
(9, 'WIFI', 'Internet', 1, 50000),
(10, 'PHONG', 'Tiền phòng tháng 11/2026', 1, 3500000),
(10, 'DIEN', 'Điện (kWh)', 115, 3000),
(10, 'NUOC', 'Nước (m3)', 6, 10000),
(10, 'WIFI', 'Internet', 1, 50000),
(11, 'PHONG', 'Tiền phòng tháng 11/2026', 1, 3500000),
(11, 'DIEN', 'Điện (kWh)', 75, 3000),
(11, 'NUOC', 'Nước (m3)', 4, 10000),
(11, 'WIFI', 'Internet', 1, 50000),
(12, 'PHONG', 'Tiền phòng tháng 11/2026', 1, 5000000),
(12, 'DIEN', 'Điện (kWh)', 65, 3000),
(12, 'NUOC', 'Nước (m3)', 3, 10000),
(12, 'WIFI', 'Internet', 1, 50000);

-- ---------- 15. Thanh toán (8: có giao dịch chờ xác nhận và bị từ chối) ----------
INSERT INTO ThanhToan (MaHoaDon, SoTien, PhuongThuc, NgayThanhToan, TrangThai, NguoiXacNhan) VALUES
(1, 3900000, 'CHUYEN_KHOAN', '2026-10-08 10:15:00', 'THANH_CONG', 3),
(2, 3870000, 'TIEN_MAT', '2026-10-09 14:30:00', 'THANH_CONG', 3),
(3, 3950000, 'CHUYEN_KHOAN', '2026-10-12 09:20:00', 'THANH_CONG', 3),
(4, 2000000, 'CHUYEN_KHOAN', '2026-10-22 16:45:00', 'THANH_CONG', 3),
(5, 3830000, 'CHUYEN_KHOAN', '2026-10-15 11:00:00', 'THANH_CONG', 3),
(7, 3885000, 'CHUYEN_KHOAN', '2026-11-07 10:00:00', 'THANH_CONG', 3),
(9, 3925000, 'CHUYEN_KHOAN', '2026-11-14 20:10:00', 'CHO_XAC_NHAN', NULL),
(11, 1000000, 'CHUYEN_KHOAN', '2026-11-13 19:00:00', 'THAT_BAI', 3);

-- ---------- 16. Biên lai (cho các giao dịch thành công) ----------
INSERT INTO BienLai (MaThanhToan, MaHoaDon, NgayLap, SoTien) VALUES
(1, 1, '2026-10-08 10:20:00', 3900000),
(2, 2, '2026-10-09 14:35:00', 3870000),
(3, 3, '2026-10-12 9:25:00', 3950000),
(4, 4, '2026-10-22 16:50:00', 2000000),
(5, 5, '2026-10-15 11:05:00', 3830000),
(6, 7, '2026-11-07 10:05:00', 3885000);

-- ---------- 17. Phản ánh bảo trì (5) ----------
INSERT INTO PhanAnhBaoTri (MaSinhVien, MaPhong, TenThietBi, TieuDe, MoTa, ThoiDiemXayRa, NgayGui, MucDo, TrangThai, NguoiTiepNhan) VALUES
(6, 'A101', 'Quạt điện', 'Quạt không hoạt động', 'Quạt không quay khi bật',    DATE_SUB(NOW(), INTERVAL 2 DAY),  DATE_SUB(NOW(), INTERVAL 2 DAY),  'CAO',        'DA_PHAN_CONG', 2),
(2, 'B201', 'Bóng đèn',  'Đèn bị hỏng',          'Đèn phòng không sáng',         DATE_SUB(NOW(), INTERVAL 9 DAY),  DATE_SUB(NOW(), INTERVAL 9 DAY),  'TRUNG_BINH', 'HOAN_TAT',     2),
(3, 'C301', 'Vòi nước',  'Rò rỉ nước',           'Vòi nước bị rò rỉ liên tục',   DATE_SUB(NOW(), INTERVAL 4 DAY),  DATE_SUB(NOW(), INTERVAL 4 DAY),  'CAO',        'DANG_XU_LY',   2),
(4, 'A102', 'Giường',    'Giường bị gãy',        'Giường có dấu hiệu hư hỏng',   DATE_SUB(NOW(), INTERVAL 1 DAY),  DATE_SUB(NOW(), INTERVAL 1 DAY),  'THAP',       'MOI_GUI',      NULL),
(5, 'B202', 'Ổ điện',    'Ổ điện chập chờn',     'Ổ điện không sử dụng ổn định', DATE_SUB(NOW(), INTERVAL 3 DAY),  DATE_SUB(NOW(), INTERVAL 3 DAY),  'KHAN_CAP',   'DANG_XU_LY',   2);

-- ---------- 18. Ảnh phản ánh (5) ----------
INSERT INTO AnhPhanAnh (MaPhanAnh, DuongDanAnh) VALUES
(1, 'images/phananh1.jpg'),
(2, 'images/phananh2.jpg'),
(3, 'images/phananh3.jpg'),
(4, 'images/phananh4.jpg'),
(5, 'images/phananh5.jpg');

-- ---------- 19. Phân công bảo trì - khóa chính (MaPhanAnh, MaNhanVienBaoTri); phản ánh số 4 mới gửi, chưa phân công ----------
-- Chi phí và trạng thái duyệt do trigger của VatTuBaoTri tính (bước 20), kết quả duyệt cập nhật sau đó.
INSERT INTO PhanCongBaoTri (MaPhanAnh, MaNhanVienBaoTri, NguoiPhanCong, NgayPhanCong, HanXuLy, KetQuaKiemTra, NoiDungSuaChua, NgayHoanThanh) VALUES
(1, 4, 2, DATE_SUB(NOW(3), INTERVAL 1 DAY), DATE_ADD(NOW(), INTERVAL 2 DAY), 'Quạt hỏng động cơ', 'Thay động cơ quạt',   NULL),
(2, 4, 2, DATE_SUB(NOW(3), INTERVAL 8 DAY), DATE_SUB(NOW(), INTERVAL 7 DAY), 'Bóng đèn cháy',     'Thay bóng đèn mới',  DATE_SUB(NOW(), INTERVAL 7 DAY)),
(3, 4, 2, DATE_SUB(NOW(3), INTERVAL 3 DAY), DATE_ADD(NOW(), INTERVAL 1 DAY), 'Vòi nước bị hở',    'Thay gioăng cao su', NULL),
(5, 4, 2, DATE_SUB(NOW(3), INTERVAL 2 DAY), DATE_ADD(NOW(), INTERVAL 1 DAY), 'Ổ điện bị lỏng',    'Thay ổ điện mới',    NULL);

-- ---------- 20. Vật tư bảo trì (thành tiền, tổng chi phí, trạng thái chờ duyệt do trigger tự tính) ----------
INSERT INTO VatTuBaoTri (MaPhanAnh, MaNhanVienBaoTri, TenVatTu, SoLuong, DonGia) VALUES
(1, 4, 'Động cơ quạt',  1, 150000),
(2, 4, 'Bóng đèn LED',  1, 50000),
(3, 4, 'Gioăng cao su', 2, 40000),
(5, 4, 'Ổ cắm điện',    1, 100000);

-- Kết quả duyệt chi phí của Ban quản lý (phân công của phản ánh số 5 vẫn chờ duyệt)
UPDATE PhanCongBaoTri
   SET TrangThaiDuyet = 'DA_DUYET', NguoiDuyet = 1, NgayDuyet = DATE_SUB(NOW(), INTERVAL 1 DAY), GhiChuDuyet = 'Đồng ý chi phí'
 WHERE (MaPhanAnh, MaNhanVienBaoTri) IN ((1, 4), (2, 4), (3, 4));

-- ---------- 21. Lịch sử bảo trì (người thực hiện: nhân viên HOẶC sinh viên) ----------
INSERT INTO LichSuBaoTri (MaPhanAnh, MaNhanVienBaoTri, TrangThaiCu, TrangThaiMoi, NoiDung, NguoiThucHien, SinhVienThucHien, ThoiGian) VALUES
(1, NULL, NULL,           'MOI_GUI',      'Sinh viên đã gửi phản ánh',        NULL, 6, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(2, NULL, NULL,           'MOI_GUI',      'Sinh viên đã gửi phản ánh',        NULL, 2, DATE_SUB(NOW(), INTERVAL 9 DAY)),
(3, NULL, NULL,           'MOI_GUI',      'Sinh viên đã gửi phản ánh',        NULL, 3, DATE_SUB(NOW(), INTERVAL 4 DAY)),
(4, NULL, NULL,           'MOI_GUI',      'Sinh viên đã gửi phản ánh',        NULL, 4, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(5, NULL, NULL,           'MOI_GUI',      'Sinh viên đã gửi phản ánh',        NULL, 5, DATE_SUB(NOW(), INTERVAL 3 DAY)),
(1, 4, 'MOI_GUI',      'DA_PHAN_CONG', 'Đã giao nhân viên sửa quạt',      2, NULL, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(2, 4, 'MOI_GUI',      'DA_PHAN_CONG', 'Đã giao nhân viên thay bóng đèn', 2, NULL, DATE_SUB(NOW(), INTERVAL 8 DAY)),
(2, 4, 'DA_PHAN_CONG', 'HOAN_TAT',     'Đã thay bóng đèn, hoàn tất',      4, NULL, DATE_SUB(NOW(), INTERVAL 7 DAY)),
(3, 4, 'DA_PHAN_CONG', 'DANG_XU_LY',   'Đang sửa vòi nước',               4, NULL, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(5, 4, 'DA_PHAN_CONG', 'DANG_XU_LY',   'Đang thay ổ điện',                4, NULL, DATE_SUB(NOW(), INTERVAL 1 DAY));

-- ---------- 24. Biên bản vi phạm (5) ----------
INSERT INTO BienBanViPham (MaSinhVien, MaPhong, NguoiLap, ThoiGianViPham, DiaDiem, NoiDung, MucDo, TrangThai, NgayLap) VALUES
(6, 'A101', 2, DATE_SUB(NOW(), INTERVAL 12 DAY), 'Phòng A101', 'Gây mất trật tự sau giờ quy định',    'NHE',          'DA_XU_LY',    DATE_SUB(NOW(), INTERVAL 12 DAY)),
(2, 'B201', 2, DATE_SUB(NOW(), INTERVAL 10 DAY), 'Phòng B201', 'Không giữ vệ sinh phòng ở',           'NHE',          'DA_XU_LY',    DATE_SUB(NOW(), INTERVAL 10 DAY)),
(3, 'C301', 2, DATE_SUB(NOW(), INTERVAL 6 DAY),  'Phòng C301', 'Sử dụng thiết bị điện không an toàn', 'TRUNG_BINH',   'DA_XU_LY',    DATE_SUB(NOW(), INTERVAL 6 DAY)),
(4, 'A102', 2, DATE_SUB(NOW(), INTERVAL 1 DAY),  'Phòng A102', 'Vi phạm nội quy giờ giấc',            'NHE',          'MOI_LAP',     DATE_SUB(NOW(), INTERVAL 1 DAY)),
(5, 'B202', 2, DATE_SUB(NOW(), INTERVAL 2 DAY),  'Phòng B202', 'Làm hư hỏng tài sản KTX',             'NGHIEM_TRONG', 'CHO_XEM_XET', DATE_SUB(NOW(), INTERVAL 2 DAY));

-- ---------- 25. Xử lý vi phạm (3 biên bản đã xử lý) ----------
INSERT INTO XuLyViPham (MaBienBan, NguoiQuyetDinh, HinhThucXuLy, SoTienPhat, GhiChu, NgayQuyetDinh) VALUES
(1, 1, 'Nhắc nhở',    NULL,   'Nhắc nhở lần đầu',      DATE_SUB(NOW(), INTERVAL 11 DAY)),
(2, 1, 'Khiển trách', NULL,   'Yêu cầu giữ vệ sinh',   DATE_SUB(NOW(), INTERVAL 9 DAY)),
(3, 1, 'Phạt tiền',   100000, 'Cam kết không tái phạm', DATE_SUB(NOW(), INTERVAL 5 DAY));

-- =====================================================================
-- PHẦN 13. SỰ KIỆN ĐỊNH KỲ (cần bật bộ lập lịch: SET GLOBAL event_scheduler = ON;)
-- Mỗi ngày chuyển các hóa đơn quá hạn chưa trả đủ sang trạng thái QUA_HAN.
-- =====================================================================
DELIMITER $$
CREATE EVENT ev_CapNhatQuaHan
    ON SCHEDULE EVERY 1 DAY STARTS (CURRENT_DATE + INTERVAL 1 DAY + INTERVAL 1 MINUTE)
    DO
BEGIN
    DECLARE v_SoLuong INT DEFAULT 0;
    CALL sp_CapNhatQuaHan(v_SoLuong);
END$$
DELIMITER ;


USE QuanLyKyTucXa;
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;

DROP PROCEDURE IF EXISTS sp_TimPhanAnh;
DROP PROCEDURE IF EXISTS sp_TimBienBanViPham;

DELIMITER $$

CREATE PROCEDURE sp_TimPhanAnh(
    IN p_VaiTro VARCHAR(50),
    IN p_Ma INT,
    IN p_TuKhoa VARCHAR(100),
    IN p_TrangThai VARCHAR(30)
)
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_MaKyThuat INT;
    DECLARE v_Kw VARCHAR(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
    DECLARE v_Status VARCHAR(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

    SET v_Kw = LOWER(TRIM(COALESCE(p_TuKhoa, '')));
    SET v_Status = TRIM(COALESCE(p_TrangThai, ''));

    IF p_VaiTro = 'SINH_VIEN' THEN
        SET v_MaSinhVien = p_Ma;
    ELSEIF p_VaiTro = 'NHAN_VIEN_BAO_TRI' THEN
        CALL sp_YeuCauVaiTro(p_Ma, 'NHAN_VIEN_BAO_TRI', NULL);
        SET v_MaKyThuat = p_Ma;
    ELSEIF p_VaiTro IN ('BAN_QUAN_LY_KTX', 'NHAN_VIEN_QUAN_LY_KTX') THEN
        CALL sp_YeuCauVaiTro(p_Ma, p_VaiTro, NULL);
    ELSE
        CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
    END IF;

    SELECT f.*
      FROM v_PhanAnhChiTiet f
     WHERE (v_MaSinhVien IS NULL OR f.MaSinhVien = v_MaSinhVien)
       AND (v_MaKyThuat IS NULL OR f.MaNhanVienBaoTri = v_MaKyThuat)
       AND (v_Status = '' OR f.TrangThai = v_Status)
       AND (v_Kw = ''
            OR LOWER(f.TieuDe) LIKE CONCAT('%', v_Kw, '%')
            OR LOWER(f.HoTen) LIKE CONCAT('%', v_Kw, '%')
            OR LOWER(f.MaPhong) LIKE CONCAT('%', v_Kw, '%')
            OR CAST(f.MaPhanAnh AS CHAR) COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', v_Kw, '%'))
     ORDER BY f.NgayGui DESC, f.MaPhanAnh DESC;
END$$

CREATE PROCEDURE sp_TimBienBanViPham(
    IN p_VaiTro VARCHAR(50),
    IN p_Ma INT,
    IN p_TuKhoa VARCHAR(100),
    IN p_TrangThai VARCHAR(30),
    IN p_TuNgay DATE,
    IN p_DenNgay DATE,
    IN p_MucDo VARCHAR(20)
)
BEGIN
    DECLARE v_MaSinhVien INT;
    DECLARE v_Kw VARCHAR(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
    DECLARE v_Status VARCHAR(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
    DECLARE v_Level VARCHAR(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

    SET v_Kw = TRIM(COALESCE(p_TuKhoa, ''));
    SET v_Status = TRIM(COALESCE(p_TrangThai, ''));
    SET v_Level = TRIM(COALESCE(p_MucDo, ''));

    IF p_TuNgay IS NOT NULL AND p_DenNgay IS NOT NULL AND p_TuNgay > p_DenNgay THEN
        CALL sp_BaoLoi('Ngày bắt đầu không được sau ngày kết thúc');
    END IF;
    IF v_Level <> '' AND v_Level NOT IN ('NHE','TRUNG_BINH','NGHIEM_TRONG') THEN
        CALL sp_BaoLoi('Mức độ lọc không hợp lệ');
    END IF;

    IF p_VaiTro = 'SINH_VIEN' THEN
        SET v_MaSinhVien = p_Ma;
    ELSEIF p_VaiTro IN ('BAN_QUAN_LY_KTX', 'NHAN_VIEN_QUAN_LY_KTX') THEN
        CALL sp_YeuCauVaiTro(p_Ma, p_VaiTro, NULL);
    ELSE
        CALL sp_BaoLoi('Bạn không có quyền thực hiện thao tác này');
    END IF;

    SELECT b.*
      FROM v_BienBanViPhamChiTiet b
     WHERE (v_MaSinhVien IS NULL OR b.MaSinhVien = v_MaSinhVien)
       AND (v_Status = '' OR b.TrangThai = v_Status)
       AND (v_Level = '' OR b.MucDo = v_Level)
       AND (p_TuNgay IS NULL OR DATE(b.ThoiGianViPham) >= p_TuNgay)
       AND (p_DenNgay IS NULL OR DATE(b.ThoiGianViPham) <= p_DenNgay)
       AND (v_Kw = ''
            OR b.HoTen LIKE CONCAT('%', v_Kw, '%')
            OR b.MaSoSinhVien LIKE CONCAT('%', v_Kw, '%')
            OR b.DiaDiem LIKE CONCAT('%', v_Kw, '%')
            OR CAST(b.MaBienBan AS CHAR) COLLATE utf8mb4_unicode_ci LIKE CONCAT('%', v_Kw, '%'))
     ORDER BY b.ThoiGianViPham DESC, b.MaBienBan DESC;
END$$

DELIMITER ;

CALL sp_TimPhanAnh('BAN_QUAN_LY_KTX', 1, '', '');
CALL sp_TimBienBanViPham('BAN_QUAN_LY_KTX', 1, '', '', NULL, NULL, '');


USE QuanLyKyTucXa;
DELIMITER $$
DROP PROCEDURE IF EXISTS sp_KiemTraThoiGianLuuTru$$
CREATE PROCEDURE sp_KiemTraThoiGianLuuTru(IN p_NgayBatDau DATE, IN p_NgayKetThuc DATE)
BEGIN
    IF p_NgayBatDau IS NULL OR p_NgayKetThuc IS NULL THEN
        CALL sp_BaoLoi('Vui lòng nhập đầy đủ ngày bắt đầu và ngày kết thúc');
    END IF;
    IF p_NgayBatDau < CURDATE() THEN
        CALL sp_BaoLoi('Ngày bắt đầu không được nằm trong quá khứ');
    END IF;
    IF p_NgayKetThuc <= p_NgayBatDau THEN
        CALL sp_BaoLoi('Ngày kết thúc phải sau ngày bắt đầu');
    END IF;
    IF p_NgayKetThuc < DATE_ADD(p_NgayBatDau, INTERVAL 1 MONTH) THEN
        CALL sp_BaoLoi('Thời gian lưu trú tối thiểu là 1 tháng cho mỗi lần đăng ký');
    END IF;
    IF p_NgayKetThuc > DATE_ADD(p_NgayBatDau, INTERVAL 12 MONTH) THEN
        CALL sp_BaoLoi('Thời gian lưu trú tối đa 12 tháng cho mỗi lần đăng ký');
    END IF;
END$$
DELIMITER ;