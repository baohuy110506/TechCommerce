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
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@ActiveProfiles("test")
@Transactional
class OrderLifecycleServiceTest {

    @Autowired
    private DemoDataSeeder demoDataSeeder;

    @Autowired
    private OrderService orderService;

    @Autowired
    private OrderLifecycleService lifecycleService;

    @Autowired
    private OrderStatusHistoryHelper historyHelper;

    @Autowired
    private CartService cartService;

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

    private User customer;
    private UserPrincipal customerPrincipal;
    private UserPrincipal adminPrincipal;
    private UserPrincipal staffHnPrincipal;
    private Store hnStore;
    private Store hcmStore;
    private ProductVariant variant1;

    @BeforeEach
    void setUp() {
        demoDataSeeder.seedIfEmpty();
        customer = userRepository.findByEmailIgnoreCase("customer@techcommerce.store").orElseThrow();
        User admin = userRepository.findByEmailIgnoreCase("admin@techcommerce.store").orElseThrow();
        hnStore = storeRepository.findByCode("HN-01").orElseThrow();
        hcmStore = storeRepository.findByCode("HCM-01").orElseThrow();

        customerPrincipal = new UserPrincipal(customer.getId(), customer.getEmail(), customer.getFullName(), customer.getRole(), customer.getStoreId());
        adminPrincipal = new UserPrincipal(admin.getId(), admin.getEmail(), admin.getFullName(), admin.getRole(), admin.getStoreId());
        staffHnPrincipal = new UserPrincipal(999L, "staff-hn@techcommerce.store", "Staff HN", "STAFF", hnStore.getId());

        variant1 = variantRepository.findAll().get(0);
    }

    @Test
    void pickupLifecycleRecordsHistoryAndRejectsInvalidJumpsAndCrossBranchStaff() {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 5);
        Order order = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 1,
                new OrderService.CheckoutCommand("PICKUP", "COD", null, "Khach Pickup", "0909555666", null, null, null));

        // Invalid jump PENDING -> COMPLETED
        assertThatThrownBy(() -> lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "COMPLETED", null))
                .isInstanceOf(IllegalStateException.class);

        // Staff from HCM cannot access or update HN order
        UserPrincipal staffHcmPrincipal = new UserPrincipal(998L, "staff-hcm@techcommerce.store", "Staff HCM", "STAFF", hcmStore.getId());
        assertThatThrownBy(() -> lifecycleService.getAdminOrder(staffHcmPrincipal, order.getId()))
                .isInstanceOf(AccessDeniedException.class);
        assertThatThrownBy(() -> lifecycleService.updateOrderStatus(staffHcmPrincipal, order.getId(), "CONFIRMED", null))
                .isInstanceOf(AccessDeniedException.class);

        // Valid PICKUP progression
        lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "CONFIRMED", "Xac nhan don");
        lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "PROCESSING", "Dang chuan bi may");
        lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "READY_FOR_PICKUP", "Moi khach ra quay");
        Order completed = lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "COMPLETED", "Khach da nhan may");

        assertThat(completed.getOrderStatus()).isEqualTo("COMPLETED");
        assertThat(completed.getPaymentStatus()).isEqualTo("PAID");
        assertThat(completed.getCompletedAt()).isNotNull();

        List<OrderStatusHistoryHelper.StatusStep> steps = historyHelper.parseHistory(completed.getStatusHistoryJson());
        assertThat(steps).extracting(OrderStatusHistoryHelper.StatusStep::status)
                .containsExactly("PENDING", "CONFIRMED", "PROCESSING", "READY_FOR_PICKUP", "COMPLETED");
    }

    @Test
    void customerCancelPendingOrderRestoresStockAndVoucherAndReorderWorks() {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 3);
        Voucher voucher = voucherService.createVoucher(
                "CANCEL_" + System.currentTimeMillis(), "Giam 50k", "FIXED", BigDecimal.valueOf(50_000),
                BigDecimal.ZERO, null, null, 2,
                Instant.now().minus(1, ChronoUnit.HOURS),
                Instant.now().plus(1, ChronoUnit.DAYS)
        );

        Order order = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 2,
                new OrderService.CheckoutCommand("DELIVERY", "COD", null, "Khach Huy", "0909777888", "10 Nguyen Trai", null, voucher.getCode()));
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(1);
        assertThat(voucherRepository.findById(voucher.getId()).orElseThrow().getUsedCount()).isEqualTo(1);

        Order cancelled = lifecycleService.cancelOrderByCustomer(customerPrincipal, order.getOrderCode(), "Doi y");
        assertThat(cancelled.getOrderStatus()).isEqualTo("CANCELLED");
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(3);
        assertThat(voucherRepository.findById(voucher.getId()).orElseThrow().getUsedCount()).isEqualTo(0);

        // Reorder into cart at HN-01 (in stock) and at HCM-01 (out of stock)
        MockHttpServletRequest req = new MockHttpServletRequest();
        MockHttpServletResponse res = new MockHttpServletResponse();
        cartService.clearActiveCart(customer.getId(), hnStore.getId());
        OrderLifecycleService.ReorderResult reorderOk = lifecycleService.reorderToCart(
                customerPrincipal, hnStore.getId(), order.getOrderCode(), req, res);
        assertThat(reorderOk.addedCount()).isEqualTo(1);
        assertThat(reorderOk.outOfStockItems()).isEmpty();

        inventoryService.updateStock(adminPrincipal, hcmStore.getId(), variant1.getId(), 0);
        OrderLifecycleService.ReorderResult reorderOut = lifecycleService.reorderToCart(
                customerPrincipal, hcmStore.getId(), order.getOrderCode(), req, res);
        assertThat(reorderOut.addedCount()).isEqualTo(0);
        assertThat(reorderOut.outOfStockItems()).hasSize(1);
    }
}
