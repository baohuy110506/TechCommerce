package com.techcommerce.order;

import com.techcommerce.auth.User;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.common.event.DomainEvents;
import com.techcommerce.config.VnPayConfig;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.Map;
import java.util.TreeMap;

@Service
public class VnPayService {

    private static final ZoneId VN_ZONE = ZoneId.of("Asia/Ho_Chi_Minh");
    private static final DateTimeFormatter VNP_TIME_FMT = DateTimeFormatter.ofPattern("yyyyMMddHHmmss").withZone(VN_ZONE);

    public record ReturnResult(boolean validSignature, boolean success, String orderCode, String message) {}

    private final VnPayConfig vnPayConfig;
    private final OrderRepository orderRepository;
    private final OrderService orderService;
    private final OrderStatusHistoryHelper historyHelper;
    private final UserRepository userRepository;
    private final ApplicationEventPublisher eventPublisher;

    public VnPayService(
            VnPayConfig vnPayConfig,
            OrderRepository orderRepository,
            OrderService orderService,
            OrderStatusHistoryHelper historyHelper,
            UserRepository userRepository,
            ApplicationEventPublisher eventPublisher
    ) {
        this.vnPayConfig = vnPayConfig;
        this.orderRepository = orderRepository;
        this.orderService = orderService;
        this.historyHelper = historyHelper;
        this.userRepository = userRepository;
        this.eventPublisher = eventPublisher;
    }

    public String createPaymentUrl(Order order, String clientIp) {
        if (order == null || !"VNPAY".equalsIgnoreCase(order.getPaymentMethod())) {
            throw new IllegalArgumentException("Đơn hàng không sử dụng phương thức thanh toán VNPay.");
        }
        if (!"UNPAID".equalsIgnoreCase(order.getPaymentStatus())) {
            throw new IllegalArgumentException("Đơn hàng không ở trạng thái chờ thanh toán.");
        }
        if (!StringUtils.hasText(vnPayConfig.getTmnCode()) || !StringUtils.hasText(vnPayConfig.getHashSecret())) {
            throw new IllegalStateException("Hệ thống chưa cấu hình thông tin VNPay Sandbox (VNPAY_TMN_CODE / VNPAY_HASH_SECRET).");
        }

        Instant now = Instant.now();
        long amountInSubunits = order.getTotalAmount().multiply(BigDecimal.valueOf(100)).longValue();

        Map<String, String> params = new TreeMap<>();
        params.put("vnp_Version", "2.1.0");
        params.put("vnp_Command", "pay");
        params.put("vnp_TmnCode", vnPayConfig.getTmnCode());
        params.put("vnp_Amount", String.valueOf(amountInSubunits));
        params.put("vnp_CurrCode", "VND");
        params.put("vnp_TxnRef", order.getVnpayTxnRef());
        params.put("vnp_OrderInfo", "Thanh toan don hang " + order.getOrderCode());
        params.put("vnp_OrderType", "other");
        params.put("vnp_Locale", "vn");
        params.put("vnp_ReturnUrl", vnPayConfig.getReturnUrl());
        params.put("vnp_IpAddr", StringUtils.hasText(clientIp) ? clientIp : "127.0.0.1");
        params.put("vnp_CreateDate", VNP_TIME_FMT.format(now));
        params.put("vnp_ExpireDate", VNP_TIME_FMT.format(now.plus(15, ChronoUnit.MINUTES)));

        String query = VnPayConfig.buildHashData(params);
        String secureHash = VnPayConfig.hmacSHA512(vnPayConfig.getHashSecret(), query);
        return vnPayConfig.getPayUrl() + "?" + query + "&vnp_SecureHash=" + secureHash;
    }

    public boolean verifySignature(Map<String, String> allParams) {
        if (allParams == null || !StringUtils.hasText(vnPayConfig.getHashSecret())) {
            return false;
        }
        String receivedHash = allParams.get("vnp_SecureHash");
        if (!StringUtils.hasText(receivedHash)) {
            return false;
        }
        Map<String, String> filtered = new HashMap<>(allParams);
        filtered.remove("vnp_SecureHash");
        filtered.remove("vnp_SecureHashType");

        String hashData = VnPayConfig.buildHashData(filtered);
        String expectedHash = VnPayConfig.hmacSHA512(vnPayConfig.getHashSecret(), hashData);
        return VnPayConfig.constantTimeEquals(expectedHash, receivedHash);
    }

    @Transactional
    public Map<String, String> processIpn(Map<String, String> params) {
        if (!verifySignature(params)) {
            return Map.of("RspCode", "97", "Message", "Invalid Checksum");
        }

        String txnRef = params.get("vnp_TxnRef");
        Order order = orderRepository.findByVnpayTxnRef(txnRef).orElse(null);
        if (order == null) {
            return Map.of("RspCode", "01", "Message", "Order not Found");
        }

        long expectedAmount = order.getTotalAmount().multiply(BigDecimal.valueOf(100)).longValue();
        long receivedAmount;
        try {
            receivedAmount = Long.parseLong(params.getOrDefault("vnp_Amount", "-1"));
        } catch (NumberFormatException ex) {
            return Map.of("RspCode", "04", "Message", "Invalid Amount");
        }
        if (expectedAmount != receivedAmount) {
            return Map.of("RspCode", "04", "Message", "Invalid Amount");
        }

        // Idempotency: if already processed (PAID or FAILED/CANCELLED), return 02 without re-sending email
        if (!"UNPAID".equalsIgnoreCase(order.getPaymentStatus())) {
            return Map.of("RspCode", "02", "Message", "Order already confirmed");
        }

        applyGatewayOutcome(order, params);
        return Map.of("RspCode", "00", "Message", "Confirm Success");
    }

    @Transactional
    public ReturnResult handleReturn(Map<String, String> params) {
        if (!verifySignature(params)) {
            return new ReturnResult(false, false, null, "Chữ ký giao dịch VNPay không hợp lệ.");
        }
        String txnRef = params.get("vnp_TxnRef");
        Order order = orderRepository.findByVnpayTxnRef(txnRef).orElse(null);
        if (order == null) {
            return new ReturnResult(true, false, null, "Không tìm thấy đơn hàng tương ứng.");
        }

        if ("UNPAID".equalsIgnoreCase(order.getPaymentStatus())) {
            applyGatewayOutcome(order, params);
        }

        boolean paid = "PAID".equalsIgnoreCase(order.getPaymentStatus());
        String msg = paid
                ? "Thanh toán VNPay thành công! Đơn hàng #" + order.getOrderCode() + " đã được xác nhận."
                : "Giao dịch VNPay không thành công hoặc đã bị hủy. Tồn kho đã được hoàn lại.";
        return new ReturnResult(true, paid, order.getOrderCode(), msg);
    }

    private void applyGatewayOutcome(Order order, Map<String, String> params) {
        String responseCode = params.get("vnp_ResponseCode");
        String txnStatus = params.get("vnp_TransactionStatus");
        String txnNo = params.get("vnp_TransactionNo");

        if ("00".equals(responseCode) && (!StringUtils.hasText(txnStatus) || "00".equals(txnStatus))) {
            String oldStatus = order.getOrderStatus();
            order.setPaymentStatus("PAID");
            order.setOrderStatus("CONFIRMED");
            order.setPaidAt(Instant.now());
            order.setUpdatedAt(Instant.now());
            if (StringUtils.hasText(txnNo)) {
                order.setVnpayTransactionNo(txnNo);
            }
            order.setStatusHistoryJson(historyHelper.appendStep(
                    order.getStatusHistoryJson(), "CONFIRMED", "Thanh toán VNPay thành công"));
            orderRepository.save(order);

            String email = userRepository.findById(order.getUserId()).map(User::getEmail).orElse(null);
            eventPublisher.publishEvent(new DomainEvents.OrderCreatedEvent(
                    order.getId(), order.getOrderCode(), order.getStore().getId(), order.getUserId(), email));
            eventPublisher.publishEvent(new DomainEvents.OrderStatusChangedEvent(
                    order.getId(), order.getOrderCode(), order.getStore().getId(), order.getUserId(), oldStatus, "CONFIRMED"));
        } else {
            String oldStatus = order.getOrderStatus();
            order.setPaymentStatus("FAILED");
            order.setOrderStatus("CANCELLED");
            order.setCancelledAt(Instant.now());
            order.setUpdatedAt(Instant.now());
            order.setStatusHistoryJson(historyHelper.appendStep(
                    order.getStatusHistoryJson(), "CANCELLED", "Thanh toán VNPay thất bại hoặc bị hủy (mã " + responseCode + ")"));
            orderService.restoreStockAndVoucher(order);
            orderRepository.save(order);

            eventPublisher.publishEvent(new DomainEvents.OrderStatusChangedEvent(
                    order.getId(), order.getOrderCode(), order.getStore().getId(), order.getUserId(), oldStatus, "CANCELLED"));
        }
    }
}
