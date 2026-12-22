package com.example.QuanLyKTX.common;

import org.springframework.core.NestedExceptionUtils;
import org.springframework.jdbc.core.ConnectionCallback;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.sql.*;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

@Component
public class DbProcedureHelper {

    public record OutParam(int sqlType) {}
    public static OutParam outInt() { return new OutParam(Types.INTEGER); }
    public static OutParam outTinyInt() { return new OutParam(Types.TINYINT); }

    private final JdbcTemplate jdbc;

    public DbProcedureHelper(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public JdbcTemplate jdbc() {
        return jdbc;
    }

    public List<Object> call(String procName, Object... args) {
        String placeholders = String.join(", ", Collections.nCopies(args.length, "?"));
        String sql = "{CALL " + procName + "(" + placeholders + ")}";
        try {
            return jdbc.execute((ConnectionCallback<List<Object>>) con -> {
                try (CallableStatement cs = con.prepareCall(sql)) {
                    List<Integer> outIndices = new ArrayList<>();
                    for (int i = 0; i < args.length; i++) {
                        int idx = i + 1;
                        if (args[i] instanceof OutParam out) {
                            cs.registerOutParameter(idx, out.sqlType());
                            outIndices.add(idx);
                        } else {
                            setParam(cs, idx, args[i]);
                        }
                    }
                    cs.execute();
                    List<Object> outs = new ArrayList<>();
                    for (int idx : outIndices) outs.add(cs.getObject(idx));
                    return outs;
                }
            });
        } catch (RuntimeException ex) {
            throw translateException(ex);
        }
    }

    public <T> List<T> queryProc(String procName, RowMapper<T> mapper, Object... args) {
        String placeholders = String.join(", ", java.util.Collections.nCopies(args.length, "?"));
        String sql = "{CALL " + procName + "(" + placeholders + ")}";
        try {
            return jdbc.execute((ConnectionCallback<List<T>>) con -> {
                try (CallableStatement cs = con.prepareCall(sql)) {
                    for (int i = 0; i < args.length; i++) {
                        setParam(cs, i + 1, args[i]);
                    }
                    boolean hasRs = cs.execute();
                    while (!hasRs && cs.getUpdateCount() != -1) {
                        hasRs = cs.getMoreResults();
                    }
                    List<T> list = new ArrayList<>();
                    if (hasRs) {
                        try (ResultSet rs = cs.getResultSet()) {
                            int rowNum = 0;
                            while (rs.next()) {
                                list.add(mapper.mapRow(rs, rowNum++));
                            }
                        }
                    }
                    return list;
                }
            });
        } catch (RuntimeException ex) {
            throw translateException(ex);
        }
    }

    public List<List<Object>> queryMultiProc(String procName, List<RowMapper<?>> mappers, Object... args) {
        String placeholders = String.join(", ", Collections.nCopies(args.length, "?"));
        String sql = "{CALL " + procName + "(" + placeholders + ")}";
        try {
            return jdbc.execute((ConnectionCallback<List<List<Object>>>) con -> {
                try (CallableStatement cs = con.prepareCall(sql)) {
                    for (int i = 0; i < args.length; i++) setParam(cs, i + 1, args[i]);
                    boolean hasRs = cs.execute();
                    List<List<Object>> allResults = new ArrayList<>();
                    int rsIndex = 0;
                    while (hasRs && rsIndex < mappers.size()) {
                        RowMapper<?> mapper = mappers.get(rsIndex++);
                        List<Object> rows = new ArrayList<>();
                        try (ResultSet rs = cs.getResultSet()) {
                            int rowNum = 0;
                            while (rs.next()) rows.add(mapper.mapRow(rs, rowNum++));
                        }
                        allResults.add(rows);
                        hasRs = cs.getMoreResults();
                    }
                    return allResults;
                }
            });
        } catch (RuntimeException ex) {
            throw translateException(ex);
        }
    }

    public <T> T callFunction(String funcName, Class<T> returnType, Object... args) {
        String placeholders = String.join(", ", Collections.nCopies(args.length, "?"));
        String sql = "SELECT " + funcName + "(" + placeholders + ")";
        try {
            return jdbc.queryForObject(sql, returnType, args);
        } catch (RuntimeException ex) {
            throw translateException(ex);
        }
    }

    private static void setParam(CallableStatement cs, int idx, Object val) throws SQLException {
        if (val == null) cs.setObject(idx, null);
        else if (val instanceof LocalDate d) cs.setDate(idx, Date.valueOf(d));
        else if (val instanceof LocalDateTime dt) cs.setTimestamp(idx, Timestamp.valueOf(dt));
        else if (val instanceof BigDecimal bd) cs.setBigDecimal(idx, bd);
        else if (val instanceof Boolean b) cs.setBoolean(idx, b);
        else cs.setObject(idx, val);
    }

    public static RuntimeException translateException(RuntimeException ex) {
        Throwable root = NestedExceptionUtils.getMostSpecificCause(ex);
        if (root instanceof SQLException sqlEx && sqlEx.getMessage() != null && !sqlEx.getMessage().isBlank()) {
            return new DbBusinessException(sqlEx.getMessage());
        }
        return ex;
    }
}