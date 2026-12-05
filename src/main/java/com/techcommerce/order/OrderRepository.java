package com.techcommerce.order;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

public interface OrderRepository extends JpaRepository<Order, Long> {

    Optional<Order> findByOrderCode(String orderCode);

    Optional<Order> findByOrderCodeAndUserId(String orderCode, Long userId);

    Optional<Order> findByIdAndUserId(Long id, Long userId);

    Optional<Order> findByVnpayTxnRef(String vnpayTxnRef);

    Page<Order> findByUserIdOrderByCreatedAtDesc(Long userId, Pageable pageable);

    Page<Order> findByStoreIdOrderByCreatedAtDesc(Long storeId, Pageable pageable);

    Page<Order> findByStoreIdAndOrderStatusOrderByCreatedAtDesc(Long storeId, String orderStatus, Pageable pageable);

    Page<Order> findAllByOrderByCreatedAtDesc(Pageable pageable);

    Page<Order> findByOrderStatusOrderByCreatedAtDesc(String orderStatus, Pageable pageable);

    List<Order> findByPaymentMethodAndOrderStatusAndPaymentStatusAndCreatedAtBefore(
            String paymentMethod, String orderStatus, String paymentStatus, Instant cutoff);
}
