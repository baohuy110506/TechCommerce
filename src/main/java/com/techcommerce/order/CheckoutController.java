package com.techcommerce.order;

import com.techcommerce.auth.AddressService;
import com.techcommerce.auth.UserAddress;
import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.store.InventoryService;
import com.techcommerce.store.Store;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.math.BigDecimal;
import java.util.List;

@Controller
public class CheckoutController {

    private final CartService cartService;
    private final OrderService orderService;
    private final AddressService addressService;
    private final ProductVariantRepository variantRepository;
    private final InventoryService inventoryService;

    public CheckoutController(
            CartService cartService,
            OrderService orderService,
            AddressService addressService,
            ProductVariantRepository variantRepository,
            InventoryService inventoryService
    ) {
        this.cartService = cartService;
        this.orderService = orderService;
        this.addressService = addressService;
        this.variantRepository = variantRepository;
        this.inventoryService = inventoryService;
    }

    @GetMapping("/checkout")
    public String checkoutPage(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam(required = false) Long buyNowVariantId,
            @RequestParam(defaultValue = "1") int quantity,
            HttpServletRequest request,
            Model model,
            RedirectAttributes redirectAttributes
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        Long storeId = CartController.resolveSelectedStoreId(request);
        Store store = cartService.resolveStore(storeId);
        List<UserAddress> addresses = addressService.listUserAddresses(principal.getId());
        model.addAttribute("addresses", addresses);
        model.addAttribute("checkoutStore", store);

        if (buyNowVariantId != null) {
            ProductVariant variant = variantRepository.findById(buyNowVariantId)
                    .filter(v -> v.isActive() && v.getProduct().isActive())
                    .orElse(null);
            if (variant == null) {
                redirectAttributes.addFlashAttribute("errorMessage", "Sản phẩm không tồn tại hoặc đã ngừng kinh doanh.");
                return "redirect:/products";
            }
            int safeQty = Math.max(1, quantity);
            int stock = inventoryService.getQuantity(store.getId(), variant.getId());
            if (stock < safeQty) {
                redirectAttributes.addFlashAttribute("errorMessage", "Sản phẩm không đủ tồn kho tại chi nhánh " + store.getName() + ".");
                return "redirect:/products/" + variant.getProduct().getSlug();
            }
            String imageUrl = variant.getImageUrl() != null && !variant.getImageUrl().isBlank()
                    ? variant.getImageUrl()
                    : variant.getProduct().getThumbnailUrl();
            BigDecimal lineTotal = variant.getPrice().multiply(BigDecimal.valueOf(safeQty));
            CartService.CartLineView buyNowItem = new CartService.CartLineView(
                    variant.getId(),
                    variant.getProduct().getId(),
                    variant.getProduct().getSlug(),
                    variant.getProduct().getName(),
                    variant.getVariantName(),
                    variant.getSku(),
                    imageUrl,
                    variant.getPrice(),
                    safeQty,
                    stock,
                    lineTotal,
                    true,
                    false
            );
            model.addAttribute("buyNowMode", true);
            model.addAttribute("buyNowVariantId", variant.getId());
            model.addAttribute("buyNowQuantity", safeQty);
            model.addAttribute("checkoutItems", List.of(buyNowItem));
            model.addAttribute("checkoutSubtotal", lineTotal);
        } else {
            CartService.CartView cart = cartService.getCartView(principal.getId(), store.getId(), request);
            if (cart.activeItems().isEmpty()) {
                redirectAttributes.addFlashAttribute("errorMessage", "Giỏ hàng của bạn đang trống.");
                return "redirect:/cart";
            }
            model.addAttribute("buyNowMode", false);
            model.addAttribute("checkoutItems", cart.activeItems());
            model.addAttribute("checkoutSubtotal", cart.subtotal());
        }

        return "order/checkout";
    }

    @PostMapping("/checkout/place-order")
    public String placeOrder(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam(required = false) Long buyNowVariantId,
            @RequestParam(defaultValue = "1") int buyNowQuantity,
            @RequestParam(defaultValue = "DELIVERY") String fulfillmentType,
            @RequestParam(defaultValue = "COD") String paymentMethod,
            @RequestParam(required = false) Long addressId,
            @RequestParam(required = false) String recipientName,
            @RequestParam(required = false) String recipientPhone,
            @RequestParam(required = false) String shippingAddress,
            @RequestParam(required = false) String note,
            @RequestParam(required = false) String voucherCode,
            HttpServletRequest request,
            RedirectAttributes redirectAttributes
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        Long storeId = CartController.resolveSelectedStoreId(request);
        OrderService.CheckoutCommand cmd = new OrderService.CheckoutCommand(
                fulfillmentType,
                paymentMethod,
                addressId,
                recipientName,
                recipientPhone,
                shippingAddress,
                note,
                voucherCode
        );

        try {
            Order order = (buyNowVariantId != null)
                    ? orderService.placeBuyNowOrder(principal, storeId, buyNowVariantId, buyNowQuantity, cmd)
                    : orderService.placeOrderFromCart(principal, storeId, cmd);

            if ("VNPAY".equalsIgnoreCase(order.getPaymentMethod())) {
                return "redirect:/payments/vnpay/create?orderCode=" + order.getOrderCode();
            }
            return "redirect:/orders/success/" + order.getOrderCode();
        } catch (IllegalArgumentException | IllegalStateException ex) {
            redirectAttributes.addFlashAttribute("errorMessage", ex.getMessage());
            if (buyNowVariantId != null) {
                return "redirect:/checkout?buyNowVariantId=" + buyNowVariantId + "&quantity=" + buyNowQuantity;
            }
            return "redirect:/checkout";
        }
    }

    @GetMapping("/orders/success/{orderCode}")
    public String orderSuccess(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable String orderCode,
            Model model
    ) {
        if (principal == null) {
            return "redirect:/auth/login";
        }
        Order order = orderService.getCustomerOrderByCode(principal.getId(), orderCode);
        model.addAttribute("order", order);
        return "order/order-success";
    }
}
