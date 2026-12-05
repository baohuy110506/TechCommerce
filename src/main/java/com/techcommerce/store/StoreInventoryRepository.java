package com.techcommerce.store;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface StoreInventoryRepository extends JpaRepository<StoreInventory, Long> {

    Optional<StoreInventory> findByStoreIdAndVariantId(Long storeId, Long variantId);

    List<StoreInventory> findByStoreIdOrderByVariantIdAsc(Long storeId);

    List<StoreInventory> findByVariantIdOrderByStoreIdAsc(Long variantId);

    @Query("SELECT COALESCE(SUM(si.quantity), 0) FROM StoreInventory si WHERE si.variant.id = :variantId AND si.store.active = true")
    int sumActiveStoresQuantityByVariantId(@Param("variantId") Long variantId);

    @Query("SELECT si FROM StoreInventory si WHERE si.variant.product.id = :productId AND si.store.active = true ORDER BY si.store.id ASC")
    List<StoreInventory> findByProductIdInActiveStores(@Param("productId") Long productId);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query(value = "UPDATE store_inventory SET quantity = quantity - :qty, updated_at = CURRENT_TIMESTAMP WHERE store_id = :storeId AND variant_id = :variantId AND quantity >= :qty", nativeQuery = true)
    int tryDecrementStockAtomically(@Param("storeId") Long storeId, @Param("variantId") Long variantId, @Param("qty") int qty);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query(value = "UPDATE store_inventory SET quantity = quantity + :qty, updated_at = CURRENT_TIMESTAMP WHERE store_id = :storeId AND variant_id = :variantId", nativeQuery = true)
    int incrementStockAtomically(@Param("storeId") Long storeId, @Param("variantId") Long variantId, @Param("qty") int qty);
}
