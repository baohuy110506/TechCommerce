package com.techcommerce.order;

import com.techcommerce.auth.UserPrincipal;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseBody;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.Map;

@Controller
public class CartController {

    private final CartService cartService;

    public CartController(CartService cartService) {
        this.cartService = cartService;
    }

    @GetMapping("/cart")
    public String viewCart(
            @AuthenticationPrincipal UserPrincipal principal,
            HttpServletRequest request,
            Model model
    ) {
        Long userId = principal != null ? principal.getId() : null;
        Long storeId = resolveSelectedStoreId(request);
        CartService.CartView cart = cartService.getCartView(userId, storeId, request);
        model.addAttribute("cart", cart);
        return "order/cart";
    }

    @PostMapping("/cart/add")
    public String addFromForm(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam Long variantId,
            @RequestParam(defaultValue = "1") int quantity,
            HttpServletRequest request,
            HttpServletResponse response,
            RedirectAttributes redirectAttributes
    ) {
        Long userId = principal != null ? principal.getId() : null;
        Long storeId = resolveSelectedStoreId(request);
        try {
            cartService.addToCart(userId, storeId, variantId, quantity, request, response);
            redirectAttributes.addFlashAttribute("successMessage", "Đã thêm sản phẩm vào giỏ hàng.");
        } catch (IllegalArgumentException ex) {
            redirectAttributes.addFlashAttribute("errorMessage", ex.getMessage());
        }
        return "redirect:/cart";
    }

    @GetMapping("/api/cart")
    @ResponseBody
    public ResponseEntity<CartService.CartView> getCartApi(
            @AuthenticationPrincipal UserPrincipal principal,
            HttpServletRequest request
    ) {
        Long userId = principal != null ? principal.getId() : null;
        Long storeId = resolveSelectedStoreId(request);
        return ResponseEntity.ok(cartService.getCartView(userId, storeId, request));
    }

    @PostMapping("/api/cart/items")
    @ResponseBody
    public ResponseEntity<?> addCartItemApi(
            @AuthenticationPrincipal UserPrincipal principal,
            @RequestParam Long variantId,
            @RequestParam(defaultValue = "1") int quantity,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        Long userId = principal != null ? principal.getId() : null;
        Long storeId = resolveSelectedStoreId(request);
        try {
            return ResponseEntity.ok(cartService.addToCart(userId, storeId, variantId, quantity, request, response));
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().body(Map.of("error", ex.getMessage()));
        }
    }

    @PatchMapping("/api/cart/items/{variantId}")
    @ResponseBody
    public ResponseEntity<?> updateQuantityPatchApi(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long variantId,
            @RequestParam int quantity,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        return updateQuantityApi(principal, variantId, quantity, request, response);
    }

    @PostMapping("/api/cart/items/{variantId}/quantity")
    @ResponseBody
    public ResponseEntity<?> updateQuantityApi(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long variantId,
            @RequestParam int quantity,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        Long userId = principal != null ? principal.getId() : null;
        Long storeId = resolveSelectedStoreId(request);
        try {
            return ResponseEntity.ok(cartService.updateQuantity(userId, storeId, variantId, quantity, request, response));
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().body(Map.of("error", ex.getMessage()));
        }
    }

    @DeleteMapping("/api/cart/items/{variantId}")
    @ResponseBody
    public ResponseEntity<?> removeItemDeleteApi(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long variantId,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        return removeItemApi(principal, variantId, request, response);
    }

    @PostMapping("/api/cart/items/{variantId}/remove")
    @ResponseBody
    public ResponseEntity<?> removeItemApi(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long variantId,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        Long userId = principal != null ? principal.getId() : null;
        Long storeId = resolveSelectedStoreId(request);
        return ResponseEntity.ok(cartService.removeItem(userId, storeId, variantId, request, response));
    }

    @PostMapping("/api/cart/items/{variantId}/save-for-later")
    @ResponseBody
    public ResponseEntity<?> saveForLaterApi(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long variantId,
            HttpServletRequest request
    ) {
        if (principal == null) {
            return ResponseEntity.status(401).body(Map.of("error", "Vui lòng đăng nhập để lưu sản phẩm mua sau."));
        }
        Long storeId = resolveSelectedStoreId(request);
        try {
            return ResponseEntity.ok(cartService.toggleSavedForLater(principal.getId(), storeId, variantId, true, request));
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().body(Map.of("error", ex.getMessage()));
        }
    }

    @PostMapping("/api/cart/items/{variantId}/move-to-cart")
    @ResponseBody
    public ResponseEntity<?> moveToCartApi(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable Long variantId,
            HttpServletRequest request
    ) {
        if (principal == null) {
            return ResponseEntity.status(401).body(Map.of("error", "Vui lòng đăng nhập để chuyển sản phẩm vào giỏ."));
        }
        Long storeId = resolveSelectedStoreId(request);
        try {
            return ResponseEntity.ok(cartService.toggleSavedForLater(principal.getId(), storeId, variantId, false, request));
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().body(Map.of("error", ex.getMessage()));
        }
    }

    public static Long resolveSelectedStoreId(HttpServletRequest request) {
        if (request == null || request.getCookies() == null) {
            return null;
        }
        for (Cookie cookie : request.getCookies()) {
            if ("SELECTED_STORE_ID".equals(cookie.getName()) && cookie.getValue() != null) {
                try {
                    return Long.parseLong(cookie.getValue().trim());
                } catch (NumberFormatException ignored) {
                }
            }
        }
        return null;
    }
}
