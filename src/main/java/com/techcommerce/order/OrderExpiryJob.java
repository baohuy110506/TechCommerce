package com.techcommerce.order;

import com.techcommerce.common.event.DomainEvents;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;

@Component
public class OrderExpiryJob {

    private static final Logger log = LoggerFactory.getLogger(OrderExpiryJob.class);
    public static final int EXPIRY_MINUTES = 15;

    private final OrderRepository orderRepository;
    private final OrderService orderService;
    private final OrderStatusHistoryHelper historyHelper;
    private final ApplicationEventPublisher eventPublisher;

    public OrderExpiryJob(
            OrderRepository orderRepository,
            OrderService orderService,
            OrderStatusHistoryHelper historyHelper,
            ApplicationEventPublisher eventPublisher
    ) {
        this.orderRepository = orderRepository;
        this.orderService = orderService;
        this.historyHelper = historyHelper;
        this.eventPublisher = eventPublisher;
    }

    @Scheduled(fixedRate = 300_000)
    @Transactional
    public int cancelExpiredUnpaidVnPayOrders() {
        Instant cutoff = Instant.now().minus(EXPIRY_MINUTES, ChronoUnit.MINUTES);
        List<Order> expiredOrders = orderRepository
                .findByPaymentMethodAndOrderStatusAndPaymentStatusAndCreatedAtBefore(
                        "VNPAY", "PENDING", "UNPAID", cutoff);

        for (Order order : expiredOrders) {
            String oldStatus = order.getOrderStatus();
            order.setOrderStatus("CANCELLED");
            order.setPaymentStatus("FAILED");
            order.setCancelledAt(Instant.now());
            order.setUpdatedAt(Instant.now());
            order.setStatusHistoryJson(historyHelper.appendStep(
                    order.getStatusHistoryJson(),
                    "CANCELLED",
                    "Hủy tự động do quá hạn thanh toán VNPay 15 phút"
            ));
            orderService.restoreStockAndVoucher(order);
            orderRepository.save(order);

            eventPublisher.publishEvent(new DomainEvents.OrderStatusChangedEvent(
                    order.getId(), order.getOrderCode(), order.getStore().getId(),
                    order.getUserId(), oldStatus, "CANCELLED"));
            log.info("Cancelled expired VNPay order #{} and restored inventory/voucher.", order.getOrderCode());
        }
        return expiredOrders.size();
    }
}
