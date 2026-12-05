package com.techcommerce.order;

import com.techcommerce.auth.User;
import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.common.mail.EmailService;
import com.techcommerce.config.DemoDataSeeder;
import com.techcommerce.store.InventoryService;
import com.techcommerce.store.Store;
import com.techcommerce.store.StoreRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@ActiveProfiles("test")
@Transactional
class ReturnRequestServiceTest {

    @Autowired
    private DemoDataSeeder demoDataSeeder;

    @Autowired
    private ReturnRequestService returnRequestService;

    @Autowired
    private OrderService orderService;

    @Autowired
    private OrderLifecycleService lifecycleService;

    @Autowired
    private OrderRepository orderRepository;

    @Autowired
    private InventoryService inventoryService;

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
    private UserPrincipal staffHnPrincipal;
    private UserPrincipal staffHcmPrincipal;
    private Store hnStore;
    private Store hcmStore;
    private ProductVariant variant1;

    @BeforeEach
    void setUp() {
        demoDataSeeder.seedIfEmpty();
        emailService.clearRecordedEmails();
        User customer = userRepository.findByEmailIgnoreCase("customer@techcommerce.store").orElseThrow();
        User admin = userRepository.findByEmailIgnoreCase("admin@techcommerce.store").orElseThrow();
        hnStore = storeRepository.findByCode("HN-01").orElseThrow();
        hcmStore = storeRepository.findByCode("HCM-01").orElseThrow();

        User staffHn = userRepository.findByEmailIgnoreCase("staff-hn@techcommerce.store")
                .orElseGet(() -> {
                    User u = new User();
                    u.setEmail("staff-hn@techcommerce.store");
                    u.setFullName("Staff HN");
                    u.setRole("STAFF");
                    u.setStoreId(hnStore.getId());
                    u.setEnabled(true);
                    return userRepository.saveAndFlush(u);
                });
        User staffHcm = userRepository.findByEmailIgnoreCase("staff-hcm@techcommerce.store")
                .orElseGet(() -> {
                    User u = new User();
                    u.setEmail("staff-hcm@techcommerce.store");
                    u.setFullName("Staff HCM");
                    u.setRole("STAFF");
                    u.setStoreId(hcmStore.getId());
                    u.setEnabled(true);
                    return userRepository.saveAndFlush(u);
                });

        customerPrincipal = new UserPrincipal(customer.getId(), customer.getEmail(), customer.getFullName(), customer.getRole(), customer.getStoreId());
        adminPrincipal = new UserPrincipal(admin.getId(), admin.getEmail(), admin.getFullName(), admin.getRole(), admin.getStoreId());
        staffHnPrincipal = new UserPrincipal(staffHn.getId(), staffHn.getEmail(), staffHn.getFullName(), staffHn.getRole(), staffHn.getStoreId());
        staffHcmPrincipal = new UserPrincipal(staffHcm.getId(), staffHcm.getEmail(), staffHcm.getFullName(), staffHcm.getRole(), staffHcm.getStoreId());

        variant1 = variantRepository.findAll().get(0);
    }

    private Order createCompletedOrder(int qty) {
        Order order = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), qty,
                new OrderService.CheckoutCommand("PICKUP", "COD", null, "Khach Return", "0909444555", null, null, null));
        lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "CONFIRMED", null);
        lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "PROCESSING", null);
        lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "READY_FOR_PICKUP", null);
        return lifecycleService.updateOrderStatus(staffHnPrincipal, order.getId(), "COMPLETED", null);
    }

    @Test
    void rejectsExpiredReturnWindowAndDuplicateReturnRequest() {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 5);
        Order expiredOrder = createCompletedOrder(1);
        expiredOrder.setCompletedAt(Instant.now().minus(8, ChronoUnit.DAYS));
        orderRepository.saveAndFlush(expiredOrder);

        assertThatThrownBy(() -> returnRequestService.submitReturnRequest(
                customerPrincipal, expiredOrder.getOrderCode(), "Qua han", null))
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("7 ngày");

        Order validOrder = createCompletedOrder(1);
        ReturnRequest first = returnRequestService.submitReturnRequest(
                customerPrincipal, validOrder.getOrderCode(), "Loi man hinh", null);
        assertThat(first.getStatus()).isEqualTo("REQUESTED");

        assertThatThrownBy(() -> returnRequestService.submitReturnRequest(
                customerPrincipal, validOrder.getOrderCode(), "Gui lai", null))
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("đã có yêu cầu hoàn trả");
    }

    @Test
    void enforcesCrossBranchStaffAndHandlesRestockTrueAndFalse() {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 6);
        Order orderRestock = createCompletedOrder(2);
        Order orderNoRestock = createCompletedOrder(1);
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(3);

        ReturnRequest req1 = returnRequestService.submitReturnRequest(
                customerPrincipal, orderRestock.getOrderCode(), "Doi mau khac, nguyen seal", null);
        ReturnRequest req2 = returnRequestService.submitReturnRequest(
                customerPrincipal, orderNoRestock.getOrderCode(), "Loi phan cung", null);

        // Cross-branch STAFF rejected (403)
        assertThatThrownBy(() -> returnRequestService.processReturnRequest(
                staffHcmPrincipal, req1.getId(), "APPROVED", false, null))
                .isInstanceOf(AccessDeniedException.class);

        // Complete req1 with restockInventory = true
        returnRequestService.processReturnRequest(staffHnPrincipal, req1.getId(), "APPROVED", false, "Dong y nhan lai");
        ReturnRequest done1 = returnRequestService.processReturnRequest(
                staffHnPrincipal, req1.getId(), "COMPLETED", true, "Hang nguyen ven, nhap lai kho");
        assertThat(done1.isRestockInventory()).isTrue();
        assertThat(orderRepository.findById(orderRestock.getId()).orElseThrow().getPaymentStatus()).isEqualTo("REFUNDED");
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(5);

        // Complete req2 with restockInventory = false
        returnRequestService.processReturnRequest(staffHnPrincipal, req2.getId(), "APPROVED", false, "Dong y kiem tra");
        ReturnRequest done2 = returnRequestService.processReturnRequest(
                staffHnPrincipal, req2.getId(), "COMPLETED", false, "Hang loi, khong nhap kho");
        assertThat(done2.isRestockInventory()).isFalse();
        assertThat(orderRepository.findById(orderNoRestock.getId()).orElseThrow().getPaymentStatus()).isEqualTo("REFUNDED");
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(5);
    }
}
