package com.techcommerce.order;

import com.techcommerce.auth.AddressService;
import com.techcommerce.auth.User;
import com.techcommerce.auth.UserAddress;
import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.catalog.Voucher;
import com.techcommerce.catalog.VoucherRepository;
import com.techcommerce.catalog.VoucherService;
import com.techcommerce.common.mail.EmailService;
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
import org.springframework.test.context.ActiveProfiles;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
@ActiveProfiles("test")
class OrderCheckoutConcurrencyTest {

    @Autowired
    private DemoDataSeeder demoDataSeeder;

    @Autowired
    private OrderService orderService;

    @Autowired
    private CartService cartService;

    @Autowired
    private AddressService addressService;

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

    private User customer;
    private UserPrincipal customerPrincipal;
    private UserPrincipal adminPrincipal;
    private Store hnStore;
    private ProductVariant variant1;
    private ProductVariant variant2;

    @BeforeEach
    void setUp() {
        demoDataSeeder.seedIfEmpty();
        emailService.clearRecordedEmails();
        customer = userRepository.findByEmailIgnoreCase("customer@techcommerce.store").orElseThrow();
        User admin = userRepository.findByEmailIgnoreCase("admin@techcommerce.store").orElseThrow();
        customerPrincipal = new UserPrincipal(customer.getId(), customer.getEmail(), customer.getFullName(), customer.getRole(), customer.getStoreId());
        adminPrincipal = new UserPrincipal(admin.getId(), admin.getEmail(), admin.getFullName(), admin.getRole(), admin.getStoreId());
        hnStore = storeRepository.findByCode("HN-01").orElseThrow();
        List<ProductVariant> variants = variantRepository.findAll();
        variant1 = variants.get(0);
        variant2 = variants.get(1);
    }

    @Test
    void buyNowWithAddressAndVoucherPreservesCartAndSendsConfirmationEmail() {
        MockHttpServletRequest req = new MockHttpServletRequest();
        MockHttpServletResponse res = new MockHttpServletResponse();

        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 5);
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant2.getId(), 5);

        // Keep variant2 in cart to verify Buy Now does not clear cart
        cartService.clearActiveCart(customer.getId(), hnStore.getId());
        cartService.addToCart(customer.getId(), hnStore.getId(), variant2.getId(), 1, req, res);

        List<UserAddress> addrs = addressService.listUserAddresses(customer.getId());
        UserAddress addr = addrs.isEmpty()
                ? addressService.addAddress(customer.getId(), "Nguyen Van A", "0909123456", "123 Pho Hue", "Ha Noi", true)
                : addrs.get(0);

        String code = "BUYNOW" + System.currentTimeMillis();
        Voucher voucher = voucherService.createVoucher(
                code, "Giam 100k", "FIXED", BigDecimal.valueOf(100_000),
                BigDecimal.ZERO, null, hnStore.getId(), 5,
                Instant.now().minus(1, ChronoUnit.HOURS),
                Instant.now().plus(1, ChronoUnit.DAYS)
        );

        OrderService.CheckoutCommand cmd = new OrderService.CheckoutCommand(
                "DELIVERY", "COD", addr.getId(), null, null, null, "Giao nhanh", voucher.getCode()
        );
        Order order = orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 1, cmd);

        assertThat(order.getOrderCode()).startsWith("TC");
        assertThat(order.getSubtotalAmount()).isEqualByComparingTo(variant1.getPrice());
        assertThat(order.getDiscountAmount()).isEqualByComparingTo(BigDecimal.valueOf(100_000));
        assertThat(order.getTotalAmount()).isEqualByComparingTo(variant1.getPrice().subtract(BigDecimal.valueOf(100_000)));
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(4);
        assertThat(voucherRepository.findById(voucher.getId()).orElseThrow().getUsedCount()).isEqualTo(1);
        assertThat(cartService.getCartView(customer.getId(), hnStore.getId(), req).activeItems()).hasSize(1);
        assertThat(emailService.getRecordedEmails())
                .anySatisfy(mail -> {
                    assertThat(mail.to()).isEqualTo(customer.getEmail());
                    assertThat(mail.body()).contains(order.getOrderCode());
                });
    }

    @Test
    void concurrentCheckoutOnLastStockItemAllowsOnlyOneOrder() throws Exception {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant1.getId(), 1);

        int threads = 2;
        ExecutorService pool = Executors.newFixedThreadPool(threads);
        CountDownLatch ready = new CountDownLatch(threads);
        CountDownLatch start = new CountDownLatch(1);

        Callable<Boolean> task = () -> {
            ready.countDown();
            start.await();
            try {
                OrderService.CheckoutCommand cmd = new OrderService.CheckoutCommand(
                        "PICKUP", "COD", null, "Khach A", "0909000111", null, null, null);
                orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant1.getId(), 1, cmd);
                return true;
            } catch (Exception ex) {
                return false;
            }
        };

        List<Future<Boolean>> futures = new ArrayList<>();
        for (int i = 0; i < threads; i++) {
            futures.add(pool.submit(task));
        }
        ready.await();
        start.countDown();

        int successes = 0;
        for (Future<Boolean> f : futures) {
            if (Boolean.TRUE.equals(f.get())) successes++;
        }
        pool.shutdown();

        assertThat(successes).isEqualTo(1);
        assertThat(inventoryService.getQuantity(hnStore.getId(), variant1.getId())).isEqualTo(0);
    }

    @Test
    void concurrentCheckoutOnLastVoucherUseAllowsOnlyOneOrder() throws Exception {
        inventoryService.updateStock(adminPrincipal, hnStore.getId(), variant2.getId(), 10);
        String code = "LAST1_" + System.currentTimeMillis();
        Voucher voucher = voucherService.createVoucher(
                code, "Last use", "FIXED", BigDecimal.valueOf(50_000),
                BigDecimal.ZERO, null, null, 1,
                Instant.now().minus(1, ChronoUnit.HOURS),
                Instant.now().plus(1, ChronoUnit.DAYS)
        );

        int threads = 2;
        ExecutorService pool = Executors.newFixedThreadPool(threads);
        CountDownLatch ready = new CountDownLatch(threads);
        CountDownLatch start = new CountDownLatch(1);

        Callable<Boolean> task = () -> {
            ready.countDown();
            start.await();
            try {
                OrderService.CheckoutCommand cmd = new OrderService.CheckoutCommand(
                        "PICKUP", "COD", null, "Khach B", "0909000222", null, null, voucher.getCode());
                orderService.placeBuyNowOrder(customerPrincipal, hnStore.getId(), variant2.getId(), 1, cmd);
                return true;
            } catch (Exception ex) {
                return false;
            }
        };

        List<Future<Boolean>> futures = new ArrayList<>();
        for (int i = 0; i < threads; i++) {
            futures.add(pool.submit(task));
        }
        ready.await();
        start.countDown();

        int successes = 0;
        for (Future<Boolean> f : futures) {
            if (Boolean.TRUE.equals(f.get())) successes++;
        }
        pool.shutdown();

        assertThat(successes).isEqualTo(1);
        assertThat(voucherRepository.findById(voucher.getId()).orElseThrow().getUsedCount()).isEqualTo(1);
    }
}
