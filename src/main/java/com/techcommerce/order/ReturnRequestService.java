package com.techcommerce.order;

import com.techcommerce.auth.User;
import com.techcommerce.auth.UserPrincipal;
import com.techcommerce.auth.UserRepository;
import com.techcommerce.catalog.CloudinaryService;
import com.techcommerce.common.event.DomainEvents;
import com.techcommerce.store.StoreInventoryRepository;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.time.Instant;
import java.time.temporal.ChronoUnit;

@Service
public class ReturnRequestService {

    public static final int RETURN_WINDOW_DAYS = 7;

    private final ReturnRequestRepository returnRequestRepository;
    private final OrderRepository orderRepository;
    private final StoreInventoryRepository storeInventoryRepository;
    private final CloudinaryService cloudinaryService;
    private final UserRepository userRepository;
    private final ApplicationEventPublisher eventPublisher;

    public ReturnRequestService(
            ReturnRequestRepository returnRequestRepository,
            OrderRepository orderRepository,
            StoreInventoryRepository storeInventoryRepository,
            CloudinaryService cloudinaryService,
            UserRepository userRepository,
            ApplicationEventPublisher eventPublisher
    ) {
        this.returnRequestRepository = returnRequestRepository;
        this.orderRepository = orderRepository;
        this.storeInventoryRepository = storeInventoryRepository;
        this.cloudinaryService = cloudinaryService;
        this.userRepository = userRepository;
        this.eventPublisher = eventPublisher;
    }

    @Transactional(readOnly = true)
    public Page<ReturnRequest> listCustomerReturns(Long userId, Pageable pageable) {
        return returnRequestRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable);
    }

    @Transactional
    public ReturnRequest submitReturnRequest(
            UserPrincipal actor,
            String orderCode,
            String reason,
            MultipartFile evidenceImage
    ) {
        if (actor == null) {
            throw new AccessDeniedException("Vui lòng đăng nhập.");
        }
        if (!StringUtils.hasText(reason)) {
            throw new IllegalArgumentException("Vui lòng nhập lý do hoàn trả.");
        }

        Order order = orderRepository.findByOrderCodeAndUserId(orderCode, actor.getId())
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy đơn hàng #" + orderCode));

        if (!"COMPLETED".equalsIgnoreCase(order.getOrderStatus())) {
            throw new IllegalStateException("Chỉ có thể yêu cầu hoàn trả cho đơn hàng đã hoàn thành.");
        }

        Instant completedAt = order.getCompletedAt();
        if (completedAt == null || completedAt.plus(RETURN_WINDOW_DAYS, ChronoUnit.DAYS).isBefore(Instant.now())) {
            throw new IllegalStateException("Đơn hàng đã quá thời hạn hoàn trả " + RETURN_WINDOW_DAYS + " ngày.");
        }

        if (returnRequestRepository.existsByOrderId(order.getId())) {
            throw new IllegalStateException("Đơn hàng #" + orderCode + " đã có yêu cầu hoàn trả trước đó.");
        }

        ReturnRequest req = new ReturnRequest();
        req.setOrder(order);
        req.setUserId(actor.getId());
        req.setStore(order.getStore());
        req.setReason(reason.trim());
        req.setStatus("REQUESTED");
        req.setRefundAmount(order.getTotalAmount());
        req.setCreatedAt(Instant.now());

        if (evidenceImage != null && !evidenceImage.isEmpty()) {
            CloudinaryService.UploadResult uploaded = cloudinaryService.uploadImage(evidenceImage, "returns");
            req.setEvidenceImageUrl(uploaded.url());
            req.setEvidencePublicId(uploaded.publicId());
        }

        ReturnRequest saved = returnRequestRepository.save(req);

        eventPublisher.publishEvent(new DomainEvents.ReturnRequestEvent(
                saved.getId(),
                order.getId(),
                order.getOrderCode(),
                order.getStore().getId(),
                actor.getId(),
                actor.getEmail(),
                "REQUESTED"
        ));

        return saved;
    }

    @Transactional(readOnly = true)
    public Page<ReturnRequest> listAdminReturns(UserPrincipal actor, Long filterStoreId, String status, Pageable pageable) {
        enforceAdminOrStaff(actor);
        Long effectiveStoreId = filterStoreId;
        if ("STAFF".equalsIgnoreCase(actor.getRole())) {
            if (actor.getStoreId() == null) {
                throw new AccessDeniedException("Tài khoản nhân viên chưa được gán chi nhánh.");
            }
            if (filterStoreId != null && !filterStoreId.equals(actor.getStoreId())) {
                throw new AccessDeniedException("Nhân viên chỉ được xem yêu cầu hoàn trả của chi nhánh mình.");
            }
            effectiveStoreId = actor.getStoreId();
        }

        boolean hasStatus = StringUtils.hasText(status);
        if (effectiveStoreId != null && hasStatus) {
            return returnRequestRepository.findByStoreIdAndStatusOrderByCreatedAtDesc(
                    effectiveStoreId, status.trim().toUpperCase(), pageable);
        }
        if (effectiveStoreId != null) {
            return returnRequestRepository.findByStoreIdOrderByCreatedAtDesc(effectiveStoreId, pageable);
        }
        if (hasStatus) {
            return returnRequestRepository.findByStatusOrderByCreatedAtDesc(status.trim().toUpperCase(), pageable);
        }
        return returnRequestRepository.findAllByOrderByCreatedAtDesc(pageable);
    }

    @Transactional
    public ReturnRequest processReturnRequest(
            UserPrincipal actor,
            Long returnRequestId,
            String nextStatus,
            boolean restockInventory,
            String staffNote
    ) {
        enforceAdminOrStaff(actor);
        ReturnRequest req = returnRequestRepository.findById(returnRequestId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy yêu cầu hoàn trả #" + returnRequestId));
        enforceBranchAccess(actor, req.getStore().getId());

        String normalizedNext = nextStatus != null ? nextStatus.trim().toUpperCase() : "";
        String current = req.getStatus();

        boolean validTransition = ("REQUESTED".equals(current) && ("APPROVED".equals(normalizedNext) || "REJECTED".equals(normalizedNext)))
                || ("APPROVED".equals(current) && "COMPLETED".equals(normalizedNext));
        if (!validTransition) {
            throw new IllegalStateException("Không thể chuyển trạng thái hoàn trả từ " + current + " sang " + normalizedNext + ".");
        }

        req.setStatus(normalizedNext);
        req.setProcessedBy(actor.getId());
        req.setProcessedAt(Instant.now());
        if (StringUtils.hasText(staffNote)) {
            req.setStaffNote(staffNote.trim());
        }

        Order order = req.getOrder();
        if ("COMPLETED".equals(normalizedNext)) {
            req.setRestockInventory(restockInventory);
            if (restockInventory) {
                for (OrderItem item : order.getItems()) {
                    storeInventoryRepository.incrementStockAtomically(
                            order.getStore().getId(), item.getVariantId(), item.getQuantity());
                }
            }
            order.setPaymentStatus("REFUNDED");
            order.setUpdatedAt(Instant.now());
            orderRepository.save(order);
        }

        ReturnRequest saved = returnRequestRepository.save(req);

        String customerEmail = userRepository.findById(req.getUserId()).map(User::getEmail).orElse(null);
        eventPublisher.publishEvent(new DomainEvents.ReturnRequestEvent(
                saved.getId(),
                order.getId(),
                order.getOrderCode(),
                req.getStore().getId(),
                req.getUserId(),
                customerEmail,
                normalizedNext
        ));

        return saved;
    }

    private static void enforceAdminOrStaff(UserPrincipal actor) {
        if (actor == null || (!"ADMIN".equalsIgnoreCase(actor.getRole()) && !"STAFF".equalsIgnoreCase(actor.getRole()))) {
            throw new AccessDeniedException("Bạn không có quyền xử lý yêu cầu hoàn trả.");
        }
    }

    private static void enforceBranchAccess(UserPrincipal actor, Long storeId) {
        if ("ADMIN".equalsIgnoreCase(actor.getRole())) {
            return;
        }
        if (actor.getStoreId() == null || !actor.getStoreId().equals(storeId)) {
            throw new AccessDeniedException("Nhân viên chi nhánh chỉ được xử lý hoàn trả của chi nhánh mình.");
        }
    }
}
