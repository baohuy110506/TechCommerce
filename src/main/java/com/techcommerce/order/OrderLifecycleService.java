package com.techcommerce.order;

import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.common.event.DomainEvents;
import com.techcommerce.store.InventoryService;
import com.techcommerce.store.Store;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
public class OrderLifecycleService {

    public record ReorderResult(int addedCount, List<String> outOfStockItems) {}

    private static final Map<String, Set<String>> DELIVERY_TRANSITIONS = Map.of(
            "PENDING", Set.of("CONFIRMED", "CANCELLED"),
            "CONFIRMED", Set.of("PROCESSING", "CANCELLED"),
            "PROCESSING", Set.of("SHIPPING", "CANCELLED"),
            "SHIPPING", Set.of("COMPLETED"),
            "COMPLETED", Set.of(),
            "CANCELLED", Set.of()
    );

    private static final Map<String, Set<String>> PICKUP_TRANSITIONS = Map.of(
            "PENDING", Set.of("CONFIRMED", "CANCELLED"),
            "CONFIRMED", Set.of("PROCESSING", "CANCELLED"),
            "PROCESSING", Set.of("READY_FOR_PICKUP", "CANCELLED"),
            "READY_FOR_PICKUP", Set.of("COMPLETED"),
            "COMPLETED", Set.of(),
            "CANCELLED", Set.of()
    );

    private final OrderRepository orderRepository;
    private final OrderService orderService;
    private final CartService cartService;
    private final InventoryService inventoryService;
    private final OrderStatusHistoryHelper historyHelper;
    private final ApplicationEventPublisher eventPublisher;

    public OrderLifecycleService(
            OrderRepository orderRepository,
            OrderService orderService,
            CartService cartService,
            InventoryService inventoryService,
            OrderStatusHistoryHelper historyHelper,
            ApplicationEventPublisher eventPublisher
    ) {
        this.orderRepository = orderRepository;
        this.orderService = orderService;
        this.cartService = cartService;
        this.inventoryService = inventoryService;
        this.historyHelper = historyHelper;
        this.eventPublisher = eventPublisher;
    }

    @Transactional(readOnly = true)
    public Page<Order> listCustomerOrders(Long userId, Pageable pageable) {
        return orderRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable);
    }

    @Transactional(readOnly = true)
    public Order getCustomerOrder(Long userId, String orderCode) {
        return orderRepository.findByOrderCodeAndUserId(orderCode, userId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy đơn hàng #" + orderCode));
    }

    @Transactional
    public Order cancelOrderByCustomer(UserPrincipal actor, String orderCode, String reason) {
        if (actor == null) {
            throw new AccessDeniedException("Vui lòng đăng nhập.");
        }
        Order order = getCustomerOrder(actor.getId(), orderCode);
        if (!"PENDING".equalsIgnoreCase(order.getOrderStatus())) {
            throw new IllegalStateException("Chỉ có thể hủy đơn hàng khi đang ở trạng thái Chờ xác nhận (PENDING).");
        }
        String oldStatus = order.getOrderStatus();
        order.setOrderStatus("CANCELLED");
        order.setCancelledAt(Instant.now());
        order.setUpdatedAt(Instant.now());
        String note = StringUtils.hasText(reason) ? reason.trim() : "Khách hàng tự hủy đơn";
        order.setStatusHistoryJson(historyHelper.appendStep(order.getStatusHistoryJson(), "CANCELLED", note));
        orderService.restoreStockAndVoucher(order);
        Order saved = orderRepository.save(order);

        eventPublisher.publishEvent(new DomainEvents.OrderStatusChangedEvent(
                saved.getId(), saved.getOrderCode(), saved.getStore().getId(),
                saved.getUserId(), oldStatus, "CANCELLED"));
        return saved;
    }

    @Transactional
    public ReorderResult reorderToCart(
            UserPrincipal actor,
            Long targetStoreId,
            String orderCode,
            HttpServletRequest request,
            HttpServletResponse response
    ) {
        if (actor == null) {
            throw new AccessDeniedException("Vui lòng đăng nhập.");
        }
        Order order = getCustomerOrder(actor.getId(), orderCode);
        Store store = cartService.resolveStore(targetStoreId);

        int addedCount = 0;
        List<String> outOfStock = new ArrayList<>();

        for (OrderItem item : order.getItems()) {
            int stock = inventoryService.getQuantity(store.getId(), item.getVariantId());
            if (stock <= 0) {
                outOfStock.add(item.getProductNameSnapshot() + " (" + item.getVariantNameSnapshot() + ")");
                continue;
            }
            int qtyToAdd = Math.min(item.getQuantity(), stock);
            try {
                cartService.addToCart(actor.getId(), store.getId(), item.getVariantId(), qtyToAdd, request, response);
                addedCount++;
            } catch (IllegalArgumentException ex) {
                outOfStock.add(item.getProductNameSnapshot() + " (" + item.getVariantNameSnapshot() + ")");
            }
        }
        return new ReorderResult(addedCount, outOfStock);
    }

    @Transactional(readOnly = true)
    public Page<Order> listAdminOrders(UserPrincipal actor, Long filterStoreId, String status, Pageable pageable) {
        enforceAdminOrStaff(actor);
        Long effectiveStoreId = filterStoreId;
        if ("STAFF".equalsIgnoreCase(actor.getRole())) {
            if (actor.getStoreId() == null) {
                throw new AccessDeniedException("Tài khoản nhân viên chưa được gán chi nhánh.");
            }
            if (filterStoreId != null && !filterStoreId.equals(actor.getStoreId())) {
                throw new AccessDeniedException("Nhân viên chỉ được xem đơn hàng của chi nhánh mình.");
            }
            effectiveStoreId = actor.getStoreId();
        }

        boolean hasStatus = StringUtils.hasText(status);
        if (effectiveStoreId != null && hasStatus) {
            return orderRepository.findByStoreIdAndOrderStatusOrderByCreatedAtDesc(
                    effectiveStoreId, status.trim().toUpperCase(), pageable);
        }
        if (effectiveStoreId != null) {
            return orderRepository.findByStoreIdOrderByCreatedAtDesc(effectiveStoreId, pageable);
        }
        if (hasStatus) {
            return orderRepository.findByOrderStatusOrderByCreatedAtDesc(status.trim().toUpperCase(), pageable);
        }
        return orderRepository.findAllByOrderByCreatedAtDesc(pageable);
    }

    @Transactional(readOnly = true)
    public Order getAdminOrder(UserPrincipal actor, Long orderId) {
        enforceAdminOrStaff(actor);
        Order order = orderRepository.findById(orderId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy đơn hàng #" + orderId));
        enforceBranchAccess(actor, order.getStore().getId());
        return order;
    }

    @Transactional
    public Order updateOrderStatus(UserPrincipal actor, Long orderId, String nextStatus, String note) {
        enforceAdminOrStaff(actor);
        Order order = orderRepository.findById(orderId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy đơn hàng #" + orderId));
        enforceBranchAccess(actor, order.getStore().getId());

        String normalizedNext = nextStatus != null ? nextStatus.trim().toUpperCase() : "";
        String current = order.getOrderStatus();
        Set<String> allowed = getAllowedNextStatuses(order);
        if (!allowed.contains(normalizedNext)) {
            throw new IllegalStateException("Không thể chuyển trạng thái từ " + current + " sang " + normalizedNext + ".");
        }

        order.setOrderStatus(normalizedNext);
        order.setUpdatedAt(Instant.now());

        if ("CANCELLED".equals(normalizedNext)) {
            order.setCancelledAt(Instant.now());
            orderService.restoreStockAndVoucher(order);
        } else if ("COMPLETED".equals(normalizedNext)) {
            order.setCompletedAt(Instant.now());
            if ("COD".equalsIgnoreCase(order.getPaymentMethod()) && "UNPAID".equalsIgnoreCase(order.getPaymentStatus())) {
                order.setPaymentStatus("PAID");
                order.setPaidAt(Instant.now());
            }
        }

        String stepNote = StringUtils.hasText(note)
                ? note.trim()
                : OrderStatusHistoryHelper.labelFor(normalizedNext);
        order.setStatusHistoryJson(historyHelper.appendStep(order.getStatusHistoryJson(), normalizedNext, stepNote));
        Order saved = orderRepository.save(order);

        eventPublisher.publishEvent(new DomainEvents.OrderStatusChangedEvent(
                saved.getId(), saved.getOrderCode(), saved.getStore().getId(),
                saved.getUserId(), current, normalizedNext));
        return saved;
    }

    public Set<String> getAllowedNextStatuses(Order order) {
        Map<String, Set<String>> map = "PICKUP".equalsIgnoreCase(order.getFulfillmentType())
                ? PICKUP_TRANSITIONS
                : DELIVERY_TRANSITIONS;
        return map.getOrDefault(order.getOrderStatus(), Set.of());
    }

    private static void enforceAdminOrStaff(UserPrincipal actor) {
        if (actor == null || (!"ADMIN".equalsIgnoreCase(actor.getRole()) && !"STAFF".equalsIgnoreCase(actor.getRole()))) {
            throw new AccessDeniedException("Bạn không có quyền truy cập quản lý đơn hàng.");
        }
    }

    private static void enforceBranchAccess(UserPrincipal actor, Long orderStoreId) {
        if ("ADMIN".equalsIgnoreCase(actor.getRole())) {
            return;
        }
        if (actor.getStoreId() == null || !actor.getStoreId().equals(orderStoreId)) {
            throw new AccessDeniedException("Nhân viên chi nhánh chỉ được phép xử lý đơn hàng của chi nhánh mình.");
        }
    }
}
