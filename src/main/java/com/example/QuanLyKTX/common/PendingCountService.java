package com.example.QuanLyKTX.common;

import org.springframework.stereotype.Service;
import java.util.HashMap;
import java.util.Map;

@Service
public class PendingCountService {

    private final DbProcedureHelper db;

    public PendingCountService(DbProcedureHelper db) {
        this.db = db;
    }

    public Map<String, Long> of(String vaiTro, Integer maNguoiDung) {
        Map<String, Long> m = new HashMap<>();
        try {
            var rows = db.queryProc("sp_DemViecChoXuLy",
                    (rs, i) -> Map.entry(rs.getString("Nhan"), rs.getLong("SoLuong")),
                    vaiTro, maNguoiDung);

            long reg = 0, room = 0, contract = 0, payment = 0, maint = 0, viol = 0;
            for (var r : rows) {
                String nhan = r.getKey();
                long val = r.getValue();
                switch (nhan) {
                    case "Hồ sơ cần bổ sung", "Hồ sơ đăng ký mới", "Hồ sơ đăng ký chờ duyệt" -> reg += val;
                    case "Hồ sơ đã duyệt chờ bố trí phòng" -> room += val;
                    case "Hợp đồng chờ bạn xác nhận", "Hợp đồng cần xử lý",
                         "Hợp đồng chờ duyệt", "Yêu cầu hợp đồng chờ duyệt" -> contract += val;
                    case "Hóa đơn cần thanh toán", "Giao dịch chờ xác nhận", "Hóa đơn quá hạn" -> payment += val;
                    case "Phản ánh mới / chờ nghiệm thu", "Chi phí bảo trì chờ duyệt", "Phản ánh được giao" -> maint += val;
                    case "Biên bản mới lập", "Biên bản chờ xem xét" -> viol += val;
                    default -> {}
                }
            }
            m.put("/registration", reg);
            m.put("/room", room);
            m.put("/contract", contract);
            m.put("/payment", payment);
            m.put("/maintenance", maint);
            m.put("/maintenance/violation", viol);
        } catch (RuntimeException e) {
            m.clear();
        }
        return m;
    }
}