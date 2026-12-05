package com.techcommerce.order;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Component
public class OrderStatusHistoryHelper {

    public record StatusStep(String status, String label, String timestamp, String note) {}

    private static final Map<String, String> STATUS_LABELS = Map.of(
            "PENDING", "Chờ xác nhận",
            "CONFIRMED", "Đã xác nhận",
            "PROCESSING", "Đang chuẩn bị hàng",
            "SHIPPING", "Đang giao hàng",
            "READY_FOR_PICKUP", "Sẵn sàng nhận tại quầy",
            "COMPLETED", "Hoàn thành",
            "CANCELLED", "Đã hủy"
    );

    private final ObjectMapper objectMapper;

    public OrderStatusHistoryHelper(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    public String appendStep(String existingJson, String status, String note) {
        List<StatusStep> steps = new ArrayList<>(parseHistory(existingJson));
        String label = STATUS_LABELS.getOrDefault(status, status);
        steps.add(new StatusStep(status, label, Instant.now().toString(), note != null ? note : ""));
        try {
            return objectMapper.writeValueAsString(steps);
        } catch (Exception ex) {
            return "[]";
        }
    }

    public List<StatusStep> parseHistory(String json) {
        if (json == null || json.isBlank()) {
            return List.of();
        }
        try {
            return objectMapper.readValue(json, new TypeReference<>() {});
        } catch (Exception ex) {
            return List.of();
        }
    }

    public static String labelFor(String status) {
        return STATUS_LABELS.getOrDefault(status, status);
    }
}
