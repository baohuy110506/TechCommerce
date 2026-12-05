package com.techcommerce.order;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface CartItemRepository extends JpaRepository<CartItem, Long> {

    Optional<CartItem> findByUserIdAndStoreIdAndVariantId(Long userId, Long storeId, Long variantId);

    List<CartItem> findByUserIdAndStoreIdAndSavedForLaterOrderByCreatedAtDesc(
            Long userId, Long storeId, boolean savedForLater);

    List<CartItem> findByUserIdAndStoreIdOrderByCreatedAtDesc(Long userId, Long storeId);

    void deleteByUserIdAndStoreIdAndSavedForLater(Long userId, Long storeId, boolean savedForLater);
}
