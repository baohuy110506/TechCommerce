package com.techcommerce.order;

import com.techcommerce.common.event.DomainEvents;
import com.techcommerce.common.mail.EmailService;
import com.techcommerce.store.Store;
import com.techcommerce.store.StoreRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

import java.text.NumberFormat;
import java.util.Locale;

@Component
public class OrderEmailListener {

    private static final Logger log = LoggerFactory.getLogger(OrderEmailListener.class);

    private final EmailService emailService;
    private final OrderRepository orderRepository;
    private final StoreRepository storeRepository;

    public OrderEmailListener(
            EmailService emailService,
            OrderRepository orderRepository,
            StoreRepository storeRepository
    ) {
        this.emailService = emailService;
        this.orderRepository = orderRepository;
        this.storeRepository = storeRepository;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onOrderCreated(DomainEvents.OrderCreatedEvent event) {
        try {
            Order order = orderRepository.findById(event.orderId()).orElse(null);
            if (order == null || event.customerEmail() == null || event.customerEmail().isBlank()) {
                return;
            }
            String storeName = storeRepository.findById(event.storeId())
                    .map(Store::getName)
                    .orElse("TechCommerce");
            NumberFormat nf = NumberFormat.getInstance(Locale.forLanguageTag("vi-VN"));
            String totalFormatted = nf.format(order.getTotalAmount()) + " ₫";
            emailService.sendOrderConfirmationEmail(
                    event.customerEmail(),
                    event.orderCode(),
                    storeName,
                    totalFormatted
            );
        } catch (Exception ex) {
            log.warn("Failed to process OrderCreatedEvent email for order {}: {}", event.orderCode(), ex.getMessage());
        }
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onReturnRequestChanged(DomainEvents.ReturnRequestEvent event) {
        try {
            if (event.customerEmail() == null || event.customerEmail().isBlank()) {
                return;
            }
            emailService.sendReturnStatusEmail(
                    event.customerEmail(),
                    event.orderCode(),
                    event.status(),
                    ""
            );
        } catch (Exception ex) {
            log.warn("Failed to process ReturnRequestEvent email for order {}: {}", event.orderCode(), ex.getMessage());
        }
    }
}
