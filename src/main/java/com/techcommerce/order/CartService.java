package com.techcommerce.order;

import com.techcommerce.catalog.Product;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.common.cart.GuestCartMerger;
import com.techcommerce.store.InventoryService;
import com.techcommerce.store.Store;
import com.techcommerce.store.StoreRepository;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class CartService implements GuestCartMerger {

    public static final String GUEST_CART_KEY = "GUEST_CART";
    public static final int MAX_GUEST_CART_ITEMS = 20;
    private static final int GUEST_COOKIE_MAX_AGE = 60 * 60 * 24 * 7;

    public record CartLineView(
            Long variantId,
            Long productId,
            String productSlug,
            String productName,
            String variantName,
            String sku,
            String imageUrl,
            BigDecimal unitPrice,
            int quantity,
            int availableStock,
            BigDecimal lineTotal,
            boolean inStock,
            boolean savedForLater
    ) {}

    public record CartView(
            Long storeId,
            String storeCode,
            String storeName,
            List<CartLineView> activeItems,
            List<CartLineView> savedItems,
            BigDecimal subtotal,
            int totalQuantity
    ) {}

    private final CartItemRepository cartItemRepository;
    private final ProductVariantRepository variantRepository;
    private final StoreRepository storeRepository;
    private final InventoryService inventoryService;

    public CartService(
            CartItemRepository cartItemRepository,
            ProductVariantRepository variantRepository,
            StoreRepository storeRepository,
            InventoryService inventoryService
    ) {
        this.cartItemRepository = cartItemRepository;
        this.variantRepository = variantRepository;
        this.storeRepository = storeRepository;
        this.inventoryService = inventoryService;
    }

    @Transactional(readOnly = true)
    public Store resolveStore(Long requestedStoreId) {
        if (requestedStoreId != null) {
            var opt = storeRepository.findById(requestedStoreId).filter(Store::isActive);
            if (opt.isPresent()) {
                return opt.get();
            }
        }
        return storeRepository.findByActiveTrueOrderByIdAsc().stream()
                .findFirst()
                .orElseThrow(() -> new IllegalStateException("Hệ thống chưa có chi nhánh nào đang hoạt động."));
    }

    @Transactional(readOnly = true)
    public CartView getCartView(Long userId, Long selectedStoreId, HttpServletRequest request) {
        Store store = resolveStore(selectedStoreId);
        List<CartLineView> activeItems = new ArrayList<>();
        List<CartLineView> savedItems = new ArrayList<>();

        if (userId != null) {
            List<CartItem> rows = cartItemRepository.findByUserIdAndStoreIdOrderByCreatedAtDesc(userId, store.getId());
            for (CartItem row : rows) {
                CartLineView line = toLineView(store.getId(), row.getVariant(), row.getQuantity(), row.isSavedForLater());
                if (row.isSavedForLater()) {
                    savedItems.add(line);
                } else {
                    activeItems.add(line);
                }
            }
        } else {
            Map<Long, Integer> guestMap = readGuestCart(request);
            for (Map.Entry<Long, Integer> entry : guestMap.entrySet()) {
                variantRepository.findById(entry.getKey())
                        .filter(v -> v.isActive() && v.getProduct().isActive())
                        .ifPresent(variant -> activeItems.add(
                                toLineView(store.getId(), variant, entry.getValue(), false)));
            }
        }

        BigDecimal subtotal = activeItems.stream()
                .map(CartLineView::lineTotal)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        int totalQty = activeItems.stream()
                .mapToInt(CartLineView::quantity)
                .sum();

        return new CartView(
                store.getId(),
                store.getCode(),
                store.getName(),
                activeItems,
                savedItems,
                subtotal,
                totalQty
        );
    }

    @Transactional
    public CartView addToCart(
            Long userId,
            Long selectedStoreId,
            Long variantId,
            int quantity,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        if (quantity <= 0) {
            throw new IllegalArgumentException("Số lượng thêm vào giỏ phải lớn hơn 0.");
        }
        Store store = resolveStore(selectedStoreId);
        ProductVariant variant = requireActiveVariant(variantId);
        int stock = inventoryService.getQuantity(store.getId(), variantId);
        if (stock <= 0) {
            throw new IllegalArgumentException("Sản phẩm đã hết hàng tại chi nhánh " + store.getName() + ".");
        }

        if (userId != null) {
            CartItem item = cartItemRepository.findByUserIdAndStoreIdAndVariantId(userId, store.getId(), variantId)
                    .orElseGet(() -> {
                        CartItem ci = new CartItem();
                        ci.setUserId(userId);
                        ci.setStoreId(store.getId());
                        ci.setVariant(variant);
                        ci.setQuantity(0);
                        return ci;
                    });
            int baseQty = item.isSavedForLater() ? 0 : item.getQuantity();
            int nextQty = baseQty + quantity;
            if (nextQty > stock) {
                throw new IllegalArgumentException("Số lượng yêu cầu vượt quá tồn kho hiện tại (" + stock + ").");
            }
            item.setQuantity(nextQty);
            item.setSavedForLater(false);
            item.setUpdatedAt(Instant.now());
            cartItemRepository.save(item);
        } else {
            Map<Long, Integer> guestMap = readGuestCart(request);
            if (!guestMap.containsKey(variantId) && guestMap.size() >= MAX_GUEST_CART_ITEMS) {
                throw new IllegalArgumentException("Giỏ hàng khách vãng lai chỉ lưu tối đa " + MAX_GUEST_CART_ITEMS + " sản phẩm.");
            }
            int nextQty = guestMap.getOrDefault(variantId, 0) + quantity;
            if (nextQty > stock) {
                throw new IllegalArgumentException("Số lượng yêu cầu vượt quá tồn kho hiện tại (" + stock + ").");
            }
            guestMap.put(variantId, nextQty);
            writeGuestCart(guestMap, request, response);
        }

        return getCartView(userId, store.getId(), request);
    }

    @Transactional
    public CartView updateQuantity(
            Long userId,
            Long selectedStoreId,
            Long variantId,
            int quantity,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        if (quantity <= 0) {
            return removeItem(userId, selectedStoreId, variantId, request, response);
        }
        Store store = resolveStore(selectedStoreId);
        requireActiveVariant(variantId);
        int stock = inventoryService.getQuantity(store.getId(), variantId);
        if (stock <= 0) {
            throw new IllegalArgumentException("Sản phẩm đã hết hàng tại chi nhánh " + store.getName() + ".");
        }
        if (quantity > stock) {
            throw new IllegalArgumentException("Số lượng yêu cầu vượt quá tồn kho hiện tại (" + stock + ").");
        }

        if (userId != null) {
            CartItem item = cartItemRepository.findByUserIdAndStoreIdAndVariantId(userId, store.getId(), variantId)
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy sản phẩm trong giỏ hàng."));
            item.setQuantity(quantity);
            item.setUpdatedAt(Instant.now());
            cartItemRepository.save(item);
        } else {
            Map<Long, Integer> guestMap = readGuestCart(request);
            if (!guestMap.containsKey(variantId)) {
                throw new IllegalArgumentException("Không tìm thấy sản phẩm trong giỏ hàng.");
            }
            guestMap.put(variantId, quantity);
            writeGuestCart(guestMap, request, response);
        }

        return getCartView(userId, store.getId(), request);
    }

    @Transactional
    public CartView removeItem(
            Long userId,
            Long selectedStoreId,
            Long variantId,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        Store store = resolveStore(selectedStoreId);
        if (userId != null) {
            cartItemRepository.findByUserIdAndStoreIdAndVariantId(userId, store.getId(), variantId)
                    .ifPresent(cartItemRepository::delete);
        } else {
            Map<Long, Integer> guestMap = readGuestCart(request);
            guestMap.remove(variantId);
            writeGuestCart(guestMap, request, response);
        }
        return getCartView(userId, store.getId(), request);
    }

    @Transactional
    public CartView toggleSavedForLater(
            Long userId,
            Long selectedStoreId,
            Long variantId,
            boolean savedForLater,
            HttpServletRequest request
    ) {
        if (userId == null) {
            throw new IllegalArgumentException("Vui lòng đăng nhập để sử dụng tính năng Lưu mua sau.");
        }
        Store store = resolveStore(selectedStoreId);
        CartItem item = cartItemRepository.findByUserIdAndStoreIdAndVariantId(userId, store.getId(), variantId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy sản phẩm trong giỏ hàng."));

        if (!savedForLater) {
            int stock = inventoryService.getQuantity(store.getId(), variantId);
            if (stock <= 0) {
                throw new IllegalArgumentException("Sản phẩm hiện đã hết hàng tại chi nhánh " + store.getName() + ".");
            }
            if (item.getQuantity() > stock) {
                item.setQuantity(stock);
            }
        }
        item.setSavedForLater(savedForLater);
        item.setUpdatedAt(Instant.now());
        cartItemRepository.save(item);
        return getCartView(userId, store.getId(), request);
    }

    /**
     * Tự động gộp giỏ hàng khách vãng lai (GUEST_CART) vào cart_items khi đăng nhập (form hoặc Google OAuth2).
     * Cộng dồn số lượng nếu trùng biến thể và cắt trần theo tồn kho hiện tại của chi nhánh.
     */
    @Override
    @Transactional
    public void mergeGuestCart(
            Long userId,
            Long selectedStoreId,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        if (userId == null || request == null) {
            return;
        }
        Map<Long, Integer> guestMap = readGuestCart(request);
        if (guestMap.isEmpty()) {
            return;
        }

        Store store = resolveStore(selectedStoreId);
        for (Map.Entry<Long, Integer> entry : guestMap.entrySet()) {
            Long variantId = entry.getKey();
            int guestQty = entry.getValue();
            if (guestQty <= 0) {
                continue;
            }
            var variantOpt = variantRepository.findById(variantId)
                    .filter(v -> v.isActive() && v.getProduct().isActive());
            if (variantOpt.isEmpty()) {
                continue;
            }
            int stock = inventoryService.getQuantity(store.getId(), variantId);
            if (stock <= 0) {
                continue;
            }
            ProductVariant variant = variantOpt.get();
            CartItem existing = cartItemRepository
                    .findByUserIdAndStoreIdAndVariantId(userId, store.getId(), variantId)
                    .orElse(null);

            if (existing != null) {
                int baseQty = existing.isSavedForLater() ? 0 : existing.getQuantity();
                int mergedQty = Math.min(baseQty + guestQty, stock);
                existing.setQuantity(Math.max(1, mergedQty));
                existing.setSavedForLater(false);
                existing.setUpdatedAt(Instant.now());
                cartItemRepository.save(existing);
            } else {
                CartItem created = new CartItem();
                created.setUserId(userId);
                created.setStoreId(store.getId());
                created.setVariant(variant);
                created.setQuantity(Math.min(guestQty, stock));
                created.setSavedForLater(false);
                cartItemRepository.save(created);
            }
        }

        clearGuestCart(request, response);
    }

    @Transactional
    public void clearActiveCart(Long userId, Long storeId) {
        if (userId != null && storeId != null) {
            cartItemRepository.deleteByUserIdAndStoreIdAndSavedForLater(userId, storeId, false);
        }
    }

    private ProductVariant requireActiveVariant(Long variantId) {
        return variantRepository.findById(variantId)
                .filter(v -> v.isActive() && v.getProduct().isActive())
                .orElseThrow(() -> new IllegalArgumentException("Biến thể sản phẩm không tồn tại hoặc đã ngừng kinh doanh."));
    }

    private CartLineView toLineView(Long storeId, ProductVariant variant, int quantity, boolean savedForLater) {
        Product product = variant.getProduct();
        int stock = inventoryService.getQuantity(storeId, variant.getId());
        String imageUrl = variant.getImageUrl() != null && !variant.getImageUrl().isBlank()
                ? variant.getImageUrl()
                : product.getThumbnailUrl();
        BigDecimal unitPrice = variant.getPrice();
        BigDecimal lineTotal = unitPrice.multiply(BigDecimal.valueOf(quantity));
        return new CartLineView(
                variant.getId(),
                product.getId(),
                product.getSlug(),
                product.getName(),
                variant.getVariantName(),
                variant.getSku(),
                imageUrl,
                unitPrice,
                quantity,
                stock,
                lineTotal,
                stock > 0 && quantity <= stock,
                savedForLater
        );
    }

    @SuppressWarnings("unchecked")
    public Map<Long, Integer> readGuestCart(HttpServletRequest request) {
        Map<Long, Integer> result = new LinkedHashMap<>();
        if (request == null) {
            return result;
        }
        HttpSession session = request.getSession(false);
        if (session != null) {
            Object attr = session.getAttribute(GUEST_CART_KEY);
            if (attr instanceof Map<?, ?> sessionMap && !sessionMap.isEmpty()) {
                for (Map.Entry<?, ?> e : sessionMap.entrySet()) {
                    if (e.getKey() instanceof Long k && e.getValue() instanceof Integer v && v > 0) {
                        result.put(k, v);
                    }
                }
                if (!result.isEmpty()) {
                    return result;
                }
            }
        }
        Cookie[] cookies = request.getCookies();
        if (cookies != null) {
            for (Cookie c : cookies) {
                if (GUEST_CART_KEY.equals(c.getName()) && c.getValue() != null && !c.getValue().isBlank()) {
                    parseCookieCart(c.getValue(), result);
                    break;
                }
            }
        }
        return result;
    }

    private void writeGuestCart(Map<Long, Integer> guestMap, HttpServletRequest request, HttpServletResponse response) {
        if (request != null) {
            HttpSession session = request.getSession(true);
            session.setAttribute(GUEST_CART_KEY, new LinkedHashMap<>(guestMap));
        }
        if (response != null) {
            StringBuilder sb = new StringBuilder();
            for (Map.Entry<Long, Integer> e : guestMap.entrySet()) {
                if (sb.length() > 0) sb.append('|');
                sb.append(e.getKey()).append(':').append(e.getValue());
            }
            Cookie cookie = new Cookie(GUEST_CART_KEY, sb.toString());
            cookie.setPath("/");
            cookie.setHttpOnly(true);
            cookie.setAttribute("SameSite", "Lax");
            cookie.setMaxAge(guestMap.isEmpty() ? 0 : GUEST_COOKIE_MAX_AGE);
            response.addCookie(cookie);
        }
    }

    private void clearGuestCart(HttpServletRequest request, HttpServletResponse response) {
        if (request != null) {
            HttpSession session = request.getSession(false);
            if (session != null) {
                session.removeAttribute(GUEST_CART_KEY);
            }
        }
        if (response != null) {
            Cookie cookie = new Cookie(GUEST_CART_KEY, "");
            cookie.setPath("/");
            cookie.setHttpOnly(true);
            cookie.setAttribute("SameSite", "Lax");
            cookie.setMaxAge(0);
            response.addCookie(cookie);
        }
    }

    private static void parseCookieCart(String raw, Map<Long, Integer> out) {
        String[] pairs = raw.split("\\|");
        for (String pair : pairs) {
            if (out.size() >= MAX_GUEST_CART_ITEMS) break;
            String[] parts = pair.split(":");
            if (parts.length != 2) continue;
            try {
                long variantId = Long.parseLong(parts[0].trim());
                int qty = Integer.parseInt(parts[1].trim());
                if (variantId > 0 && qty > 0) {
                    out.put(variantId, qty);
                }
            } catch (NumberFormatException ignored) {
            }
        }
    }
}
