package com.techcommerce.order;

import com.techcommerce.auth.User;
import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.catalog.Voucher;
import com.techcommerce.catalog.VoucherRepository;
import com.techcommerce.catalog.VoucherService;
import com.techcommerce.config.DemoDataSeeder;
import com.techcommerce.store.InventoryService;
import com.techcommerce.store.Store;
import com.techcommerce.store.StoreRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.temporal.ChronoUnit;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
@ActiveProfiles("test")
@Transactional
class OrderExpiryJobTest {

    @Autowired
    private DemoDataSeeder demoDataSeeder;

    @Autowired
    private OrderExpiryJob orderExpiryJob;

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

    private UserPrincipal customerPrincipal;
    private UserPrincipal adminPrincipal;
    private Store hnStore;
    private ProductVariant variant1;

    @BeforeEach
    void setUp() {
        demoDataSeeder.seedIfEmpty();
        User customer = userRepository.findByEmailIgnoreCase("customer@techcommerce.store").orElseThrow();
        User admin = userRepository.findByEmailIgnoreCase("admin@techcommerce.store").orElseThrow();
        customerPrincipal = new UserPrincipal(customer.getId(), customer.getEmail(), customer.getFullName(), customer.getRole(), customer.getStoreId());
        adminPrincipal = new UserPrincipal(admin.getId(), admin.getEmail(), admin.getFullName(), admin.getRole(), admin.getStoreId());
        hnStore = storeRepository.findByCode("HN-01").orElseThrow();
        variant1 = variantRepository.findAll().get(0);
    }

    @Test
    void expiryJobCancelsVnPayOrderOlderThan15MinutesAndRestoresStockAndVoucher() {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 4);
        Voucher voucher = voucherService.createVoucher(
                "EXP15_" + System.currentTimeMillis(), "Expiry test", "FIXED", BigDecimal.valueOf(50_000),
                BigDecimal.ZERO, null, null, 3,
                Instant.now().minus(1, ChronoUnit.HOURS),
                Instant.now().plus(1, ChronoUnit.DAYS)
        );

        OrderService.CheckoutCommand cmd = new OrderService.CheckoutCommand(
                "PICKUP", "VNPAY", null, "Khach Treo", "0909888777", null, null, voucher.getCode());
        Order expiredOrder = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 2, cmd);

        // Simulate created 20 minutes ago
        expiredOrder.setCreatedAt(Instant.now().minus(20, ChronoUnit.MINUTES));
        orderRepository.saveAndFlush(expiredOrder);

        // Also create a fresh order (< 15 min) that should NOT be cancelled
        Order freshOrder = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 1,
                new OrderService.CheckoutCommand("PICKUP", "VNPAY", null, "Khach Moi", "0909888666", null, null, null));

        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(1);

        int cancelledCount = orderExpiryJob.cancelExpiredUnpaidVnPayOrders();
        assertThat(cancelledCount).isGreaterThanOrEqualTo(1);

        Order reloadedExpired = orderRepository.findById(expiredOrder.getId()).orElseThrow();
        assertThat(reloadedExpired.getOrderStatus()).isEqualTo("CANCELLED");
        assertThat(reloadedExpired.getPaymentStatus()).isEqualTo("FAILED");
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(3);
        assertThat(voucherRepository.findById(voucher.getId()).orElseThrow().getUsedCount()).isEqualTo(0);

        Order reloadedFresh = orderRepository.findById(freshOrder.getId()).orElseThrow();
        assertThat(reloadedFresh.getOrderStatus()).isEqualTo("PENDING");
        assertThat(reloadedFresh.getPaymentStatus()).isEqualTo("UNPAID");
    }
}
