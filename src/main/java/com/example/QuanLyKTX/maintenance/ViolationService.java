package com.example.QuanLyKTX.maintenance;

import com.example.QuanLyKTX.common.DbBusinessException;
import com.example.QuanLyKTX.common.Roles;
import com.example.QuanLyKTX.config.CustomUserDetails;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

@Service
public class ViolationService {
    private final ViolationRepository repo;
    private final MaintenanceRepository maintenance;

    public ViolationService(ViolationRepository repo, MaintenanceRepository maintenance) {
        this.repo = repo;
        this.maintenance = maintenance;
    }

    public boolean admin(CustomUserDetails u) { return Roles.BAN_QUAN_LY.equals(u.getVaiTro()); }
    public boolean manager(CustomUserDetails u) { return Roles.NV_QUAN_LY.equals(u.getVaiTro()); }
    public boolean student(CustomUserDetails u) { return Roles.SINH_VIEN.equals(u.getVaiTro()); }
    public void require(boolean yes) { if (!yes) throw new ResponseStatusException(HttpStatus.FORBIDDEN); }

    public List<ViolationRepository.Violation> search(CustomUserDetails u, String q, String status,
                                                      LocalDate from, LocalDate to, String severity) {
        return repo.search(u.getVaiTro(), u.getMaTaiKhoan(), q, status, from, to, severity);
    }

    public ViolationRepository.Violation visible(int id, CustomUserDetails u) {
        var v = repo.find(id).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        if (student(u)) require(v.studentId().equals(u.getMaTaiKhoan()));
        else require(admin(u) || manager(u));
        return v;
    }

    public List<MaintenanceRepository.Option> students(CustomUserDetails u) {
        require(manager(u));
        return maintenance.students();
    }

    public int create(CustomUserDetails u, int studentId, String room, LocalDateTime when,
                      String place, String description, String severity) {
        try { return repo.create(u.getMaTaiKhoan(), studentId, room, when, place, description, severity); }
        catch (DbBusinessException e) { throw new IllegalArgumentException(e.getMessage()); }
    }

    public void review(int id, CustomUserDetails u) {
        try { repo.requestReview(u.getMaTaiKhoan(), id); }
        catch (DbBusinessException e) { throw new IllegalArgumentException(e.getMessage()); }
    }

    public void decide(int id, CustomUserDetails u, String method, BigDecimal fine, String note) {
        try { repo.decide(u.getMaTaiKhoan(), id, method, fine, note); }
        catch (DbBusinessException e) { throw new IllegalArgumentException(e.getMessage()); }
    }
}