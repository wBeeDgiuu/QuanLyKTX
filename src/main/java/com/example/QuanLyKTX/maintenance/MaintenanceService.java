package com.example.QuanLyKTX.maintenance;

import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.math.BigDecimal;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Service
public class MaintenanceService {
    private final MaintenanceRepository repo;
    private final Path uploadDirectory = Path.of("uploads", "maintenance").toAbsolutePath().normalize();

    public MaintenanceService(MaintenanceRepository repo) { this.repo = repo; }

    public boolean isStudent(CustomUserDetails u) { return Roles.SINH_VIEN.equals(u.getVaiTro()); }
    public boolean isManager(CustomUserDetails u) { return Roles.NV_QUAN_LY.equals(u.getVaiTro()); }
    public boolean isAdmin(CustomUserDetails u) { return Roles.BAN_QUAN_LY.equals(u.getVaiTro()); }
    public boolean isTechnician(CustomUserDetails u) { return Roles.NV_BAO_TRI.equals(u.getVaiTro()); }
    public boolean canManage(CustomUserDetails u) { return isAdmin(u) || isManager(u); }

    public void requireRole(boolean allowed) {
        if (!allowed) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Bạn không có quyền thực hiện thao tác này");
    }

    public List<MaintenanceRepository.Feedback> search(CustomUserDetails u, String q, String status) {
        try {
            return repo.search(u.getVaiTro(), u.getMaTaiKhoan(), q, status);
        } catch (DbBusinessException e) {
            if (e.getMessage() != null && e.getMessage().contains("không có quyền")) {
                throw new ResponseStatusException(HttpStatus.FORBIDDEN, e.getMessage());
            }
            throw e;
        }
    }

    public List<MaintenanceRepository.RoomOption> myRooms(CustomUserDetails u) {
        requireRole(isStudent(u));
        return repo.studentRooms(u.getMaTaiKhoan());
    }

    public List<MaintenanceRepository.Option> technicians(CustomUserDetails u) {
        requireRole(canManage(u));
        return repo.technicians();
    }

    public MaintenanceRepository.FeedbackDetails details(int id, CustomUserDetails u) {
        try {
            return repo.viewDetails(u.getVaiTro(), u.getMaTaiKhoan(), id)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không có phản ánh"));
        } catch (DbBusinessException e) {
            if (e.getMessage() != null && e.getMessage().contains("không có quyền")) {
                throw new ResponseStatusException(HttpStatus.FORBIDDEN, e.getMessage());
            }
            throw e;
        }
    }

    public MaintenanceRepository.Feedback visible(int id, CustomUserDetails u) { return details(id, u).feedback(); }
    public List<MaintenanceRepository.Log> history(int id, CustomUserDetails u) { return details(id, u).history(); }
    public List<MaintenanceRepository.Material> materials(int id, CustomUserDetails u) { return details(id, u).materials(); }
    public List<MaintenanceRepository.Attachment> attachments(int id, CustomUserDetails u) { return details(id, u).attachments(); }

    public int submit(CustomUserDetails u, String room, String equipment, String title, String description,
                      LocalDateTime happened, String severity, MultipartFile photo) {
        requireRole(isStudent(u));
        byte[] bytes = readPhoto(photo);
        String extension = photoExtension(bytes);
        String savedPath = null;
        if (bytes != null) {
            String filename = UUID.randomUUID() + "." + extension;
            try {
                Files.createDirectories(uploadDirectory);
                Files.write(uploadDirectory.resolve(filename), bytes, StandardOpenOption.CREATE_NEW);
                savedPath = "uploads/maintenance/" + filename;
            } catch (IOException ex) {
                throw new IllegalStateException("Không lưu được ảnh đính kèm", ex);
            }
        }
        try {
            return repo.create(u.getMaTaiKhoan(), room, equipment, title, description, happened, severity, savedPath);
        } catch (DbBusinessException e) {
            throw new IllegalArgumentException(e.getMessage());
        }
    }

    public record Photo(byte[] content, String mediaType) {}

    public Photo photo(int attachmentId, CustomUserDetails u) {
        var a = repo.attachment(attachmentId).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        visible(a.feedbackId(), u);
        String path = a.path();
        if (!path.matches("uploads/maintenance/[0-9a-fA-F-]{36}\\.(jpg|png|webp)"))
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Ảnh mẫu không có trên máy chủ");
        Path resolved = Path.of(path).toAbsolutePath().normalize();
        if (!resolved.startsWith(uploadDirectory)) throw new ResponseStatusException(HttpStatus.FORBIDDEN);
        try {
            byte[] bytes = Files.readAllBytes(resolved);
            String type = path.endsWith(".png") ? "image/png" : path.endsWith(".webp") ? "image/webp" : "image/jpeg";
            return new Photo(bytes, type);
        } catch (IOException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy ảnh");
        }
    }

    public void receive(int id, CustomUserDetails u) { runDb(() -> repo.receive(u.getMaTaiKhoan(), id)); }
    public void reject(int id, CustomUserDetails u, String reason) { runDb(() -> repo.reject(u.getMaTaiKhoan(), id, reason)); }
    public void assign(int id, CustomUserDetails u, int techId, LocalDateTime due) { runDb(() -> repo.assign(u.getMaTaiKhoan(), id, techId, due)); }
    public void start(int id, CustomUserDetails u) { runDb(() -> repo.start(u.getMaTaiKhoan(), id)); }
    public void addMaterial(int id, CustomUserDetails u, String name, int quantity, BigDecimal price) { runDb(() -> repo.addMaterial(u.getMaTaiKhoan(), id, name, quantity, price)); }
    public void removeMaterial(int id, CustomUserDetails u, int materialId) { runDb(() -> repo.removeMaterial(u.getMaTaiKhoan(), id, materialId)); }
    public void result(int id, CustomUserDetails u, String inspection, String repair) { runDb(() -> repo.updateRepair(u.getMaTaiKhoan(), id, inspection, repair)); }
    public void approve(int id, CustomUserDetails u, boolean approve, String note) { runDb(() -> repo.decision(u.getMaTaiKhoan(), id, approve, note)); }
    public void finish(int id, CustomUserDetails u) { runDb(() -> repo.finish(u.getMaTaiKhoan(), id)); }

    private static void runDb(Runnable action) {
        try { action.run(); }
        catch (DbBusinessException e) { throw new IllegalArgumentException(e.getMessage()); }
    }

    private static byte[] readPhoto(MultipartFile file) {
        if (file == null || file.isEmpty()) return null;
        if (file.getSize() > 5 * 1024 * 1024) throw new IllegalArgumentException("Ảnh phải nhỏ hơn hoặc bằng 5 MB");
        try {
            byte[] bytes = file.getBytes();
            if (photoExtension(bytes) == null) throw new IllegalArgumentException("Chỉ nhận ảnh JPG, PNG, WEBP");
            return bytes;
        } catch (IOException e) {
            throw new IllegalArgumentException("Không đọc được ảnh", e);
        }
    }

    private static String photoExtension(byte[] bytes) {
        if (bytes == null) return null;
        if (bytes.length >= 3 && (bytes[0] & 255) == 255 && (bytes[1] & 255) == 216 && (bytes[2] & 255) == 255) return "jpg";
        if (bytes.length >= 8 && (bytes[0] & 255) == 137 && bytes[1] == 80 && bytes[2] == 78 && bytes[3] == 71) return "png";
        if (bytes.length >= 12 && bytes[0] == 82 && bytes[1] == 73 && bytes[2] == 70 && bytes[3] == 70 &&
                bytes[8] == 87 && bytes[9] == 69 && bytes[10] == 66 && bytes[11] == 80) return "webp";
        return null;
    }
}