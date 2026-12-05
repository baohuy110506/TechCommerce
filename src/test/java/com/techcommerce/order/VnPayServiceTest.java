package com.techcommerce.order;

import com.techcommerce.auth.User;
import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.catalog.Voucher;
import com.techcommerce.catalog.VoucherRepository;
import com.techcommerce.catalog.VoucherService;
import com.techcommerce.common.mail.EmailService;
import com.techcommerce.config.DemoDataSeeder;
import com.techcommerce.config.VnPayConfig;
import com.techcommerce.store.InventoryService;
import com.techcommerce.store.Store;
import com.techcommerce.store.StoreRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.TestPropertySource;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
@ActiveProfiles("test")
@TestPropertySource(properties = {
        "app.vnpay.tmn-code=TESTTMN1",
        "app.vnpay.hash-secret=TESTSECRETKEY1234567890ABCDEF",
        "app.vnpay.pay-url=https://sandbox.vnpayment.vn/paymentv2/vpcpay.html",
        "app.vnpay.return-url=http://localhost:8080/payments/vnpay/return"
})
@Transactional
class VnPayServiceTest {

    @Autowired
    private DemoDataSeeder demoDataSeeder;

    @Autowired
    private VnPayConfig vnPayConfig;

    @Autowired
    private VnPayService vnPayService;

    @Autowired
    private OrderService orderService;

    @Autowired
    private OrderRepository orderRepository;

    @Autowired
    private InventoryService inventoryService;

    @Autowired
    private VoucherService voucherService;

    @Autowired
    private VoucherRepository voucherRepository;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private StoreRepository storeRepository;

    @Autowired
    private ProductVariantRepository variantRepository;

    @Autowired
    private EmailService emailService;

    private UserPrincipal customerPrincipal;
    private UserPrincipal adminPrincipal;
    private Store hnStore;
    private ProductVariant variant1;

    @BeforeEach
    void setUp() {
        demoDataSeeder.seedIfEmpty();
        emailService.clearRecordedEmails();
        User customer = userRepository.findByEmailIgnoreCase("customer@techcommerce.store").orElseThrow();
        User admin = userRepository.findByEmailIgnoreCase("admin@techcommerce.store").orElseThrow();
        customerPrincipal = new UserPrincipal(customer.getId(), customer.getEmail(), customer.getFullName(), customer.getRole(), customer.getStoreId());
        adminPrincipal = new UserPrincipal(admin.getId(), admin.getEmail(), admin.getFullName(), admin.getRole(), admin.getStoreId());
        hnStore = storeRepository.findByCode("HN-01").orElseThrow();
        variant1 = variantRepository.findAll().get(0);
    }

    @Test
    void ipnRejectsInvalidChecksumWithCode97() {
        Map<String, String> params = new TreeMap<>();
        params.put("vnp_TxnRef", "NONEXISTENT");
        params.put("vnp_Amount", "100000");
        params.put("vnp_ResponseCode", "00");
        params.put("vnp_SecureHash", "deadbeef");

        Map<String, String> res = vnPayService.processIpn(params);
        assertThat(res.get("RspCode")).isEqualTo("97");
    }

    @Test
    void ipnIsIdempotentAndMarksOrderPaidOnce() {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 5);
        OrderService.CheckoutCommand cmd = new OrderService.CheckoutCommand(
                "PICKUP", "VNPAY", null, "Khach VNPay", "0909111222", null, null, null);
        Order order = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 1, cmd);

        String url = vnPayService.createPaymentUrl(order, "127.0.0.1");
        assertThat(url).contains("vnp_SecureHash=").contains(order.getVnpayTxnRef());

        Map<String, String> ipnParams = buildSignedParams(order, "00", "00", "VNP999");

        Map<String, String> first = vnPayService.processIpn(ipnParams);
        assertThat(first.get("RspCode")).isEqualTo("00");

        Order updated = orderRepository.findById(order.getId()).orElseThrow();
        assertThat(updated.getPaymentStatus()).isEqualTo("PAID");
        assertThat(updated.getOrderStatus()).isEqualTo("CONFIRMED");
        assertThat(updated.getVnpayTransactionNo()).isEqualTo("VNP999");

        Map<String, String> second = vnPayService.processIpn(ipnParams);
        assertThat(second.get("RspCode")).isEqualTo("02");
    }

    @Test
    void failedVnPayPaymentCancelsOrderAndRestoresStockAndVoucher() {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 3);
        Voucher voucher = voucherService.createVoucher(
                "VNPFAIL" + System.currentTimeMillis(), "Giam 50k", "FIXED", BigDecimal.valueOf(50_000),
                BigDecimal.ZERO, null, null, 5,
                Instant.now().minus(1, ChronoUnit.HOURS),
                Instant.now().plus(1, ChronoUnit.DAYS)
        );

        OrderService.CheckoutCommand cmd = new OrderService.CheckoutCommand(
                "PICKUP", "VNPAY", null, "Khach Huy", "0909333444", null, null, voucher.getCode());
        Order order = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 2, cmd);

        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(1);
        assertThat(voucherRepository.findById(voucher.getId()).orElseThrow().getUsedCount()).isEqualTo(1);

        Map<String, String> failParams = buildSignedParams(order, "24", "02", "VNPFAIL");
        Map<String, String> res = vnPayService.processIpn(failParams);
        assertThat(res.get("RspCode")).isEqualTo("00");

        Order cancelled = orderRepository.findById(order.getId()).orElseThrow();
        assertThat(cancelled.getOrderStatus()).isEqualTo("CANCELLED");
        assertThat(cancelled.getPaymentStatus()).isEqualTo("FAILED");
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(3);
        assertThat(voucherRepository.findById(voucher.getId()).orElseThrow().getUsedCount()).isEqualTo(0);
    }

    private Map<String, String> buildSignedParams(Order order, String responseCode, String txnStatus, String txnNo) {
        Map<String, String> params = new TreeMap<>();
        params.put("vnp_TmnCode", vnPayConfig.getTmnCode());
        params.put("vnp_Amount", String.valueOf(order.getTotalAmount().multiply(BigDecimal.valueOf(100)).longValue()));
        params.put("vnp_TxnRef", order.getVnpayTxnRef());
        params.put("vnp_ResponseCode", responseCode);
        params.put("vnp_TransactionStatus", txnStatus);
        params.put("vnp_TransactionNo", txnNo);
        String hashData = VnPayConfig.buildHashData(params);
        params.put("vnp_SecureHash", VnPayConfig.hmacSHA512(vnPayConfig.getHashSecret(), hashData));
        return params;
    }
}
