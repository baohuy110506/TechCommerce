package com.techcommerce.order;

import com.techcommerce.auth.UserAddress;
import com.techcommerce.auth.UserAddressRepository;
import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.catalog.ProductVariant;
import com.techcommerce.catalog.ProductVariantRepository;
import com.techcommerce.catalog.VoucherService;
import com.techcommerce.common.event.DomainEvents;
import com.techcommerce.store.Store;
import com.techcommerce.store.StoreInventoryRepository;
import com.techcommerce.store.StoreRepository;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Service
public class OrderService {

    public record CheckoutCommand(
            String fulfillmentType,
            String paymentMethod,
            Long addressId,
            String recipientName,
            String recipientPhone,
            String shippingAddress,
            String note,
            String voucherCode
    ) {}

    private record LineRequest(ProductVariant variant, int quantity) {}

    private final OrderRepository orderRepository;
    private final CartItemRepository cartItemRepository;
    private final ProductVariantRepository variantRepository;
    private final StoreRepository storeRepository;
    private final StoreInventoryRepository storeInventoryRepository;
    private final UserAddressRepository addressRepository;
    private final VoucherService voucherService;
    private final OrderStatusHistoryHelper historyHelper;
    private final ApplicationEventPublisher eventPublisher;

    public OrderService(
            OrderRepository orderRepository,
            CartItemRepository cartItemRepository,
            ProductVariantRepository variantRepository,
            StoreRepository storeRepository,
            StoreInventoryRepository storeInventoryRepository,
            UserAddressRepository addressRepository,
            VoucherService voucherService,
            OrderStatusHistoryHelper historyHelper,
            ApplicationEventPublisher eventPublisher
    ) {
        this.orderRepository = orderRepository;
        this.cartItemRepository = cartItemRepository;
        this.variantRepository = variantRepository;
        this.storeRepository = storeRepository;
        this.storeInventoryRepository = storeInventoryRepository;
        this.addressRepository = addressRepository;
        this.voucherService = voucherService;
        this.historyHelper = historyHelper;
        this.eventPublisher = eventPublisher;
    }

    @Transactional
    public Order placeOrderFromCart(UserPrincipal actor, Long storeId, CheckoutCommand cmd) {
        if (actor == null) {
            throw new IllegalArgumentException("Vui lòng đăng nhập để đặt hàng.");
        }
        Store store = resolveActiveStore(storeId);
        List<CartItem> activeCart = cartItemRepository
                .findByUserIdAndStoreIdAndSavedForLaterOrderByCreatedAtDesc(actor.getId(), store.getId(), false);
        if (activeCart.isEmpty()) {
            throw new IllegalArgumentException("Giỏ hàng của bạn đang trống.");
        }

        List<LineRequest> lines = new ArrayList<>();
        for (CartItem ci : activeCart) {
            ProductVariant freshVariant = variantRepository.findById(ci.getVariant().getId())
                    .filter(v -> v.isActive() && v.getProduct().isActive())
                    .orElseThrow(() -> new IllegalArgumentException("Sản phẩm " + ci.getVariant().getVariantName() + " hiện không còn kinh doanh."));
            lines.add(new LineRequest(freshVariant, ci.getQuantity()));
        }

        Order order = createOrderCore(actor, store, lines, cmd);
        cartItemRepository.deleteByUserIdAndStoreIdAndSavedForLater(actor.getId(), store.getId(), false);
        return order;
    }

    @Transactional
    public Order placeBuyNowOrder(UserPrincipal actor, Long storeId, Long variantId, int quantity, CheckoutCommand cmd) {
        if (actor == null) {
            throw new IllegalArgumentException("Vui lòng đăng nhập để đặt hàng.");
        }
        if (quantity <= 0) {
            throw new IllegalArgumentException("Số lượng đặt mua phải lớn hơn 0.");
        }
        Store store = resolveActiveStore(storeId);
        ProductVariant variant = variantRepository.findById(variantId)
                .filter(v -> v.isActive() && v.getProduct().isActive())
                .orElseThrow(() -> new IllegalArgumentException("Biến thể sản phẩm không tồn tại hoặc đã ngừng kinh doanh."));

        return createOrderCore(actor, store, List.of(new LineRequest(variant, quantity)), cmd);
    }

    @Transactional(readOnly = true)
    public Order getCustomerOrderByCode(Long userId, String orderCode) {
        return orderRepository.findByOrderCodeAndUserId(orderCode, userId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy đơn hàng #" + orderCode));
    }

    @Transactional
    public void restoreStockAndVoucher(Order order) {
        for (OrderItem item : order.getItems()) {
            storeInventoryRepository.incrementStockAtomically(
                    order.getStore().getId(), item.getVariantId(), item.getQuantity());
        }
        if (order.getVoucherId() != null) {
            voucherService.releaseVoucher(order.getVoucherId());
        }
    }

    private Order createOrderCore(UserPrincipal actor, Store store, List<LineRequest> lines, CheckoutCommand cmd) {
        String fulfillmentType = normalizeFulfillment(cmd.fulfillmentType());
        String paymentMethod = normalizePaymentMethod(cmd.paymentMethod());

        ResolvedRecipient recipient = resolveRecipient(actor, store, fulfillmentType, cmd);

        Order order = new Order();
        order.setOrderCode(generateOrderCode());
        order.setUserId(actor.getId());
        order.setStore(store);
        order.setFulfillmentType(fulfillmentType);
        order.setPaymentMethod(paymentMethod);
        order.setPaymentStatus("UNPAID");
        order.setOrderStatus("PENDING");
        order.setRecipientName(recipient.name());
        order.setRecipientPhone(recipient.phone());
        order.setShippingAddress(recipient.address());
        order.setNote(StringUtils.hasText(cmd.note()) ? cmd.note().trim() : null);
        if ("VNPAY".equals(paymentMethod)) {
            order.setVnpayTxnRef(order.getOrderCode() + "-" + System.currentTimeMillis());
        }

        BigDecimal subtotal = BigDecimal.ZERO;
        for (LineRequest line : lines) {
            ProductVariant v = line.variant();
            int qty = line.quantity();
            int decremented = storeInventoryRepository.tryDecrementStockAtomically(store.getId(), v.getId(), qty);
            if (decremented == 0) {
                throw new IllegalStateException("Sản phẩm \"" + v.getProduct().getName() + " - " + v.getVariantName()
                        + "\" không đủ tồn kho tại chi nhánh " + store.getName() + ".");
            }

            BigDecimal unitPrice = v.getPrice();
            BigDecimal lineTotal = unitPrice.multiply(BigDecimal.valueOf(qty));
            subtotal = subtotal.add(lineTotal);

            OrderItem item = new OrderItem();
            item.setVariantId(v.getId());
            item.setProductId(v.getProduct().getId());
            item.setProductNameSnapshot(v.getProduct().getName());
            item.setVariantNameSnapshot(v.getVariantName());
            item.setSkuSnapshot(v.getSku());
            item.setImageUrlSnapshot(StringUtils.hasText(v.getImageUrl()) ? v.getImageUrl() : v.getProduct().getThumbnailUrl());
            item.setUnitPrice(unitPrice);
            item.setQuantity(qty);
            item.setLineTotal(lineTotal);
            order.addItem(item);
        }

        BigDecimal discount = BigDecimal.ZERO;
        if (StringUtils.hasText(cmd.voucherCode())) {
            VoucherService.VoucherPreviewResult voucherRes =
                    voucherService.consumeVoucher(cmd.voucherCode(), store.getId(), subtotal);
            order.setVoucherId(voucherRes.voucherId());
            order.setVoucherCodeSnapshot(voucherRes.code());
            discount = voucherRes.discountAmount();
        }

        order.setSubtotalAmount(subtotal);
        order.setDiscountAmount(discount);
        order.setTotalAmount(subtotal.subtract(discount).max(BigDecimal.ZERO));

        String initialNote = "VNPAY".equals(paymentMethod)
                ? "Đơn hàng đã tạo, đang chờ thanh toán VNPay"
                : "Đơn hàng COD đã được tiếp nhận";
        order.setStatusHistoryJson(historyHelper.appendStep(null, "PENDING", initialNote));
        order.setCreatedAt(Instant.now());
        order.setUpdatedAt(Instant.now());

        Order saved = orderRepository.saveAndFlush(order);

        if ("COD".equals(paymentMethod)) {
            eventPublisher.publishEvent(new DomainEvents.OrderCreatedEvent(
                    saved.getId(),
                    saved.getOrderCode(),
                    store.getId(),
                    actor.getId(),
                    actor.getEmail()
            ));
        }

        return saved;
    }

    private record ResolvedRecipient(String name, String phone, String address) {}

    private ResolvedRecipient resolveRecipient(UserPrincipal actor, Store store, String fulfillmentType, CheckoutCommand cmd) {
        if (cmd.addressId() != null) {
            UserAddress addr = addressRepository.findByIdAndUserId(cmd.addressId(), actor.getId())
                    .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy địa chỉ nhận hàng đã chọn."));
            String fullAddr = "PICKUP".equals(fulfillmentType)
                    ? "Nhận tại chi nhánh " + store.getName() + " (" + store.getAddress() + ")"
                    : addr.getAddressLine() + ", " + addr.getCity();
            return new ResolvedRecipient(addr.getRecipientName(), addr.getPhone(), fullAddr);
        }

        String name = StringUtils.hasText(cmd.recipientName()) ? cmd.recipientName().trim() : actor.getFullName();
        String phone = StringUtils.hasText(cmd.recipientPhone()) ? cmd.recipientPhone().trim() : "";
        if (!StringUtils.hasText(name) || !StringUtils.hasText(phone)) {
            throw new IllegalArgumentException("Vui lòng nhập đầy đủ họ tên và số điện thoại người nhận.");
        }

        if ("PICKUP".equals(fulfillmentType)) {
            return new ResolvedRecipient(name, phone, "Nhận tại chi nhánh " + store.getName() + " (" + store.getAddress() + ")");
        }

        if (!StringUtils.hasText(cmd.shippingAddress())) {
            throw new IllegalArgumentException("Vui lòng nhập địa chỉ giao hàng.");
        }
        return new ResolvedRecipient(name, phone, cmd.shippingAddress().trim());
    }

    private Store resolveActiveStore(Long storeId) {
        if (storeId != null) {
            var opt = storeRepository.findById(storeId).filter(Store::isActive);
            if (opt.isPresent()) return opt.get();
        }
        return storeRepository.findByActiveTrueOrderByIdAsc().stream()
                .findFirst()
                .orElseThrow(() -> new IllegalStateException("Chưa có chi nhánh đang hoạt động."));
    }

    private static String normalizeFulfillment(String raw) {
        if ("PICKUP".equalsIgnoreCase(raw)) return "PICKUP";
        return "DELIVERY";
    }

    private static String normalizePaymentMethod(String raw) {
        if ("VNPAY".equalsIgnoreCase(raw)) return "VNPAY";
        return "COD";
    }

    private static String generateOrderCode() {
        String rand = UUID.randomUUID().toString().replace("-", "").substring(0, 6).toUpperCase();
        return "TC" + (System.currentTimeMillis() % 1000000L) + rand;
    }
}
