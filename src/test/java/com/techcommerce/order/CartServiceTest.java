package com.techcommerce.order;

import com.techcommerce.auth.User;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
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
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@ActiveProfiles("test")
@Transactional
class CartServiceTest {

    @Autowired
    private DemoDataSeeder demoDataSeeder;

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
        assertThat(variants).hasSizeGreaterThanOrEqualTo(2);
        variant1 = variants.get(0);
        variant2 = variants.get(1);
    }

    @Test
    void guestCartSupportsAddUpdateRemoveAndValidatesBranchStock() {
        MockHttpServletRequest req = new MockHttpServletRequest();
        MockHttpServletResponse res = new MockHttpServletResponse();

        int stock = inventoryService.getQuantity(hnStore.getId(), variant1.getId());
        assertThat(stock).isGreaterThan(0);

        CartService.CartView view = cartService.addToCart(null, hnStore.getId(), variant1.getId(), 1, req, res);
        assertThat(view.activeItems()).hasSize(1);
        assertThat(view.totalQuantity()).isEqualTo(1);
        assertThat(res.getCookie(CartService.GUEST_CART_KEY)).isNotNull();

        view = cartService.updateQuantity(null, hnStore.getId(), variant1.getId(), 2, req, res);
        assertThat(view.totalQuantity()).isEqualTo(2);
        assertThat(view.subtotal()).isEqualByComparingTo(variant1.getPrice().multiply(BigDecimal.valueOf(2)));

        assertThatThrownBy(() -> cartService.updateQuantity(null, hnStore.getId(), variant1.getId(), stock + 100, req, res))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("tồn kho");

        view = cartService.removeItem(null, hnStore.getId(), variant1.getId(), req, res);
        assertThat(view.activeItems()).isEmpty();
        assertThat(view.subtotal()).isEqualByComparingTo(BigDecimal.ZERO);
    }

    @Test
    void memberSaveForLaterExcludesItemFromSubtotalAndMovesBackToCart() {
        MockHttpServletRequest req = new MockHttpServletRequest();
        MockHttpServletResponse res = new MockHttpServletResponse();

        cartService.addToCart(customer.getId(), hnStore.getId(), variant1.getId(), 1, req, res);
        cartService.addToCart(customer.getId(), hnStore.getId(), variant2.getId(), 1, req, res);

        CartService.CartView afterSave = cartService.toggleSavedForLater(
                customer.getId(), hnStore.getId(), variant2.getId(), true, req);
        assertThat(afterSave.activeItems()).hasSize(1);
        assertThat(afterSave.savedItems()).hasSize(1);
        assertThat(afterSave.subtotal()).isEqualByComparingTo(variant1.getPrice());

        CartService.CartView afterMoveBack = cartService.toggleSavedForLater(
                customer.getId(), hnStore.getId(), variant2.getId(), false, req);
        assertThat(afterMoveBack.activeItems()).hasSize(2);
        assertThat(afterMoveBack.savedItems()).isEmpty();
        assertThat(afterMoveBack.subtotal()).isEqualByComparingTo(variant1.getPrice().add(variant2.getPrice()));
    }
}
