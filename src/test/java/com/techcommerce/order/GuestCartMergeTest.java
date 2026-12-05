package com.techcommerce.order;

import com.techcommerce.auth.User;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.common.cart.GuestCartMerger;
import com.techcommerce.config.DemoDataSeeder;
import com.techcommerce.store.InventoryService;
import com.techcommerce.store.Store;
import com.techcommerce.store.StoreRepository;
import jakarta.servlet.http.Cookie;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
@ActiveProfiles("test")
@Transactional
class GuestCartMergeTest {

    @Autowired
    private DemoDataSeeder demoDataSeeder;

    @Autowired
    private GuestCartMerger guestCartMerger;

    @Autowired
    private CartService cartService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private StoreRepository storeRepository;

    @Autowired
    private ProductVariantRepository variantRepository;

    @Autowired
    private InventoryService inventoryService;

    private User customer;
    private Store hnStore;
    private ProductVariant variant1;
    private ProductVariant variant2;

    @BeforeEach
    void setUp() {
        demoDataSeeder.seedIfEmpty();
        customer = userRepository.findByEmailIgnoreCase("customer@techcommerce.store").orElseThrow();
        hnStore = storeRepository.findByCode("HN-01").orElseThrow();
        List<ProductVariant> variants = variantRepository.findAll();
        variant1 = variants.get(0);
        variant2 = variants.get(1);
    }

    @Test
    void mergingGuestCartCombinesQuantitiesCapsByStockAndClearsGuestCookie() {
        MockHttpServletRequest req = new MockHttpServletRequest();
        MockHttpServletResponse res = new MockHttpServletResponse();

        int stock1 = inventoryService.getQuantity(hnStore.getId(), variant1.getId());
        assertThat(stock1).isGreaterThanOrEqualTo(2);

        // User already has 1 of variant1 in DB cart
        cartService.addToCart(customer.getId(), hnStore.getId(), variant1.getId(), 1, req, res);

        // Guest cookie has stock1 of variant1 (will cap at stock1) and 1 of variant2
        req.setCookies(new Cookie(CartService.GUEST_CART_KEY, variant1.getId() + ":" + stock1 + "|" + variant2.getId() + ":1"));

        guestCartMerger.mergeGuestCart(customer.getId(), hnStore.getId(), req, res);

        CartService.CartView merged = cartService.getCartView(customer.getId(), hnStore.getId(), req);
        assertThat(merged.activeItems()).hasSize(2);
        CartService.CartLineView v1Line = merged.activeItems().stream()
                .filter(i -> i.variantId().equals(variant1.getId()))
                .findFirst()
                .orElseThrow();
        assertThat(v1Line.quantity()).isEqualTo(stock1);

        Cookie cleared = res.getCookie(CartService.GUEST_CART_KEY);
        assertThat(cleared).isNotNull();
        assertThat(cleared.getMaxAge()).isZero();
    }
}
