package com.example.QuanLyKTX.payment.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "BienLai")
@Getter
@Setter
@NoArgsConstructor
public class BienLai {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MaBienLai")
    private Integer maBienLai;

    @OneToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "MaThanhToan", nullable = false, unique = true)
    private ThanhToan thanhToan;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "MaHoaDon", nullable = false)
    private HoaDon hoaDon;

    @Column(name = "NgayLap", nullable = false)
    private LocalDateTime ngayLap = LocalDateTime.now();

    @Column(name = "SoTien", nullable = false, precision = 12, scale = 2)
    private BigDecimal soTien;
}