<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Giỏ hàng - TechCommerce</title>
</head>
<body>
<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-8">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-headline font-bold text-on-surface mb-1">Giỏ hàng của bạn</h1>
            <p class="text-xs text-on-surface-variant mb-0">
                Chi nhánh đang chọn:
                <span class="font-mono font-semibold text-primary"><c:out value="${cart.storeCode}"/></span>
                — <span class="font-medium text-on-surface"><c:out value="${cart.storeName}"/></span>
            </p>
        </div>
        <a href="${pageContext.request.contextPath}/products"
           class="inline-flex items-center gap-1.5 text-xs font-semibold text-primary-container hover:underline text-decoration-none">
            <span class="material-symbols-outlined text-[18px]">arrow_back</span>
            <span>Tiếp tục mua sắm</span>
        </a>
    </div>

    <div id="cart-feedback" class="hidden rounded-xl px-4 py-3 text-xs font-medium"></div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-xl px-4 py-3 bg-tertiary-fixed/40 text-tertiary text-xs font-medium">
            <c:out value="${successMessage}"/>
        </div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-xl px-4 py-3 bg-error-container text-on-error-container text-xs font-medium">
            <c:out value="${errorMessage}"/>
        </div>
    </c:if>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        <!-- Active Cart Items -->
        <div class="lg:col-span-8 space-y-4">
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high">
                <div class="flex items-center justify-between pb-4 border-b border-surface-container-low">
                    <h2 class="text-base font-headline font-bold text-on-surface mb-0">
                        Sản phẩm trong giỏ (<span id="cart-total-qty"><c:out value="${cart.totalQuantity}"/></span>)
                    </h2>
                    <c:if test="${empty currentUser}">
                        <span class="text-[11px] text-on-surface-variant">
                            <a href="${pageContext.request.contextPath}/auth/login" class="text-primary-container font-semibold">Đăng nhập</a>
                            để lưu giỏ hàng &amp; đồng bộ tài khoản
                        </span>
                    </c:if>
                </div>

                <div id="active-cart-list" class="divide-y divide-surface-container-low">
                    <c:choose>
                        <c:when test="${empty cart.activeItems}">
                            <div class="py-10 text-center space-y-3">
                                <span class="material-symbols-outlined text-[42px] text-outline">shopping_cart</span>
                                <p class="text-sm text-on-surface-variant mb-0">Giỏ hàng của bạn đang trống tại chi nhánh này.</p>
                                <a href="${pageContext.request.contextPath}/products"
                                   class="inline-flex items-center gap-1.5 px-4 py-2.5 rounded-xl bg-primary-container text-on-primary text-xs font-semibold text-decoration-none">
                                    Khám phá sản phẩm
                                </a>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <c:forEach var="item" items="${cart.activeItems}">
                                <div class="py-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4"
                                     data-cart-variant-id="${item.variantId}">
                                    <div class="flex items-center gap-4 min-w-0 flex-1">
                                        <c:choose>
                                            <c:when test="${not empty item.imageUrl}">
                                                <img src="<c:out value='${item.imageUrl}'/>" alt="<c:out value='${item.productName}'/>"
                                                     class="w-16 h-16 rounded-xl object-cover bg-surface-container-low shrink-0"/>
                                            </c:when>
                                            <c:otherwise>
                                                <div class="w-16 h-16 rounded-xl bg-surface-container-low flex items-center justify-center text-outline shrink-0">
                                                    <span class="material-symbols-outlined">devices</span>
                                                </div>
                                            </c:otherwise>
                                        </c:choose>
                                        <div class="min-w-0">
                                            <a href="${pageContext.request.contextPath}/products/${item.productSlug}"
                                               class="text-sm font-headline font-bold text-on-surface hover:text-primary-container text-decoration-none block truncate">
                                                <c:out value="${item.productName}"/>
                                            </a>
                                            <div class="text-xs text-on-surface-variant">
                                                <c:out value="${item.variantName}"/> · SKU: <span class="font-mono"><c:out value="${item.sku}"/></span>
                                            </div>
                                            <div class="text-xs font-mono font-semibold text-primary mt-1">
                                                <fmt:formatNumber value="${item.unitPrice}" type="number" groupingUsed="true"/> ₫
                                            </div>
                                            <div class="text-[11px] mt-0.5 ${item.inStock ? 'text-tertiary' : 'text-error font-semibold'}">
                                                <c:choose>
                                                    <c:when test="${item.availableStock > 0}">
                                                        Còn <c:out value="${item.availableStock}"/> sản phẩm tại chi nhánh
                                                    </c:when>
                                                    <c:otherwise>Hết hàng tại chi nhánh đang chọn</c:otherwise>
                                                </c:choose>
                                            </div>
                                        </div>
                                    </div>

                                    <div class="flex items-center gap-3 shrink-0">
                                        <div class="inline-flex items-center rounded-lg border border-outline-variant bg-surface-container-lowest">
                                            <button type="button"
                                                    class="js-qty-dec w-8 h-8 flex items-center justify-center text-on-surface hover:bg-surface-container-low border-0 bg-transparent"
                                                    data-variant-id="${item.variantId}"
                                                    data-next-qty="${item.quantity - 1}">-</button>
                                            <input type="number" min="1" max="${item.availableStock > 0 ? item.availableStock : 1}"
                                                   value="${item.quantity}"
                                                   class="js-qty-input w-12 h-8 text-center text-xs font-mono border-0 bg-transparent focus:outline-none"
                                                   data-variant-id="${item.variantId}"/>
                                            <button type="button"
                                                    class="js-qty-inc w-8 h-8 flex items-center justify-center text-on-surface hover:bg-surface-container-low border-0 bg-transparent"
                                                    data-variant-id="${item.variantId}"
                                                    data-next-qty="${item.quantity + 1}">+</button>
                                        </div>

                                        <div class="text-right min-w-[100px]">
                                            <div class="text-sm font-mono font-bold text-on-surface js-line-total">
                                                <fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫
                                            </div>
                                        </div>

                                        <div class="flex flex-col gap-1 items-end">
                                            <c:if test="${not empty currentUser}">
                                                <button type="button"
                                                        class="js-save-later text-[11px] font-semibold text-primary-container hover:underline border-0 bg-transparent p-0"
                                                        data-variant-id="${item.variantId}">
                                                    Lưu mua sau
                                                </button>
                                            </c:if>
                                            <button type="button"
                                                    class="js-remove-item text-[11px] font-semibold text-error hover:underline border-0 bg-transparent p-0"
                                                    data-variant-id="${item.variantId}">
                                                Xóa
                                            </button>
                                        </div>
                                    </div>
                                </div>
                            </c:forEach>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>

            <!-- Saved for later section (for authenticated users) -->
            <c:if test="${not empty currentUser}">
                <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high">
                    <h2 class="text-base font-headline font-bold text-on-surface pb-3 border-b border-surface-container-low mb-0">
                        Đã lưu mua sau (<span id="saved-count"><c:out value="${cart.savedItems.size()}"/></span>)
                    </h2>
                    <div id="saved-cart-list" class="divide-y divide-surface-container-low">
                        <c:choose>
                            <c:when test="${empty cart.savedItems}">
                                <p class="py-4 text-xs text-on-surface-variant mb-0">Chưa có sản phẩm nào được lưu mua sau.</p>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="item" items="${cart.savedItems}">
                                    <div class="py-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                                        <div class="min-w-0">
                                            <a href="${pageContext.request.contextPath}/products/${item.productSlug}"
                                               class="text-sm font-headline font-bold text-on-surface hover:text-primary-container text-decoration-none block truncate">
                                                <c:out value="${item.productName}"/>
                                            </a>
                                            <div class="text-xs text-on-surface-variant">
                                                <c:out value="${item.variantName}"/> · <span class="font-mono"><fmt:formatNumber value="${item.unitPrice}" type="number" groupingUsed="true"/> ₫</span>
                                            </div>
                                        </div>
                                        <div class="flex items-center gap-3 shrink-0">
                                            <button type="button"
                                                    class="js-move-to-cart px-3 py-1.5 rounded-lg bg-primary-fixed text-primary text-xs font-semibold border-0"
                                                    data-variant-id="${item.variantId}">
                                                Chuyển lại vào giỏ
                                            </button>
                                            <button type="button"
                                                    class="js-remove-item text-xs font-semibold text-error hover:underline border-0 bg-transparent"
                                                    data-variant-id="${item.variantId}">
                                                Xóa
                                            </button>
                                        </div>
                                    </div>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>
            </c:if>
        </div>

        <!-- Order Summary -->
        <div class="lg:col-span-4">
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4 sticky top-24">
                <h2 class="text-base font-headline font-bold text-on-surface mb-0">Tóm tắt đơn hàng</h2>
                <div class="flex items-center justify-between text-xs text-on-surface-variant">
                    <span>Tạm tính (chỉ tính sản phẩm trong giỏ)</span>
                    <span id="cart-subtotal" class="text-base font-mono font-bold text-on-surface">
                        <fmt:formatNumber value="${cart.subtotal}" type="number" groupingUsed="true"/> ₫
                    </span>
                </div>
                <p class="text-[11px] text-on-surface-variant mb-0">
                    Mã giảm giá và hình thức nhận hàng (Giao tận nơi / Nhận tại chi nhánh) sẽ được chọn ở bước Thanh toán.
                </p>
                <c:choose>
                    <c:when test="${not empty cart.activeItems}">
                        <a href="${pageContext.request.contextPath}/checkout"
                           class="w-full py-3 px-4 rounded-xl bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold text-center block text-decoration-none shadow-sm">
                            Tiến hành đặt hàng
                        </a>
                    </c:when>
                    <c:otherwise>
                        <button type="button" disabled
                                class="w-full py-3 px-4 rounded-xl bg-surface-container text-outline text-xs font-semibold border-0 cursor-not-allowed">
                            Chưa có sản phẩm để thanh toán
                        </button>
                    </c:otherwise>
                </c:choose>
            </div>
        </div>
    </div>
</div>
<script src="${pageContext.request.contextPath}/assets/js/cart.js?v=1.0"></script>
</body>
</html>
