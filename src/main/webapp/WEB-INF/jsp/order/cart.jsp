<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Giỏ hàng - TechCommerce</title>
</head>
<body>
<div class="max-w-7xl mx-auto px-4 sm:px-6 py-8 space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-4 border-b border-slate-200">
        <div>
            <h1 class="text-2xl font-headline font-bold text-[#191c1e] mb-1">Giỏ hàng</h1>
            <p class="text-xs text-[#424754] mb-0">
                Chi nhánh:
                <span class="font-mono tabular-nums font-semibold text-[#3b82f6]"><c:out value="${cart.storeCode}"/></span>
                · <span class="font-medium text-[#191c1e]"><c:out value="${cart.storeName}"/></span>
            </p>
        </div>
        <a href="${pageContext.request.contextPath}/products"
           class="inline-flex items-center gap-1.5 text-xs font-label font-semibold text-[#3b82f6] hover:underline text-decoration-none">
            <span class="material-symbols-outlined text-[16px]">arrow_back</span>
            <span>Tiếp tục mua sắm</span>
        </a>
    </div>

    <div id="cart-feedback" class="hidden rounded-lg px-4 py-3 text-xs font-medium border"></div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#f0fdfa] border border-[#99f6e4] text-[#0f766e] text-xs font-medium">
            <c:out value="${successMessage}"/>
        </div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#fef2f2] border border-[#fecaca] text-[#ba1a1a] text-xs font-medium">
            <c:out value="${errorMessage}"/>
        </div>
    </c:if>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        <!-- Active Cart Items -->
        <div class="lg:col-span-8 space-y-6">
            <div class="bg-white rounded-lg border border-slate-200">
                <div class="px-5 py-4 border-b border-slate-200 flex items-center justify-between">
                    <h2 class="text-base font-headline font-semibold text-[#191c1e] mb-0">
                        Sản phẩm trong giỏ (<span id="cart-total-qty" class="font-mono tabular-nums"><c:out value="${cart.totalQuantity}"/></span>)
                    </h2>
                    <c:if test="${empty currentUser}">
                        <span class="text-xs text-[#424754]">
                            <a href="${pageContext.request.contextPath}/auth/login" class="text-[#3b82f6] font-semibold text-decoration-none hover:underline">Đăng nhập</a>
                            để đồng bộ giỏ hàng
                        </span>
                    </c:if>
                </div>

                <div id="active-cart-list" class="divide-y divide-slate-200">
                    <c:choose>
                        <c:when test="${empty cart.activeItems}">
                            <div class="py-12 px-4 text-center space-y-3">
                                <span class="material-symbols-outlined text-[40px] text-slate-400">shopping_cart</span>
                                <p class="text-sm text-[#424754] mb-0">Giỏ hàng trống tại chi nhánh này.</p>
                                <a href="${pageContext.request.contextPath}/products"
                                   class="inline-flex items-center px-4 py-2 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold text-decoration-none">
                                    Chọn sản phẩm
                                </a>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <c:forEach var="item" items="${cart.activeItems}">
                                <div class="p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4"
                                     data-cart-variant-id="${item.variantId}">
                                    <div class="flex items-center gap-4 min-w-0 flex-1">
                                        <c:choose>
                                            <c:when test="${not empty item.imageUrl}">
                                                <img src="<c:out value='${item.imageUrl}'/>" alt="<c:out value='${item.productName}'/>"
                                                     class="w-16 h-16 rounded-lg object-cover border border-slate-200 bg-slate-50 shrink-0"/>
                                            </c:when>
                                            <c:otherwise>
                                                <div class="w-16 h-16 rounded-lg border border-slate-200 bg-slate-50 flex items-center justify-center text-slate-400 shrink-0">
                                                    <span class="material-symbols-outlined">devices</span>
                                                </div>
                                            </c:otherwise>
                                        </c:choose>
                                        <div class="min-w-0 space-y-0.5">
                                            <a href="${pageContext.request.contextPath}/products/${item.productSlug}"
                                               class="text-sm font-headline font-semibold text-[#191c1e] hover:text-[#3b82f6] text-decoration-none block truncate">
                                                <c:out value="${item.productName}"/>
                                            </a>
                                            <div class="text-xs text-[#424754]">
                                                <c:out value="${item.variantName}"/> · <span class="font-mono tabular-nums"><c:out value="${item.sku}"/></span>
                                            </div>
                                            <div class="text-xs font-mono tabular-nums font-semibold text-[#3b82f6]">
                                                <fmt:formatNumber value="${item.unitPrice}" type="number" groupingUsed="true"/> ₫
                                            </div>
                                            <div class="text-[11px] ${item.inStock ? 'text-[#0f766e]' : 'text-[#ba1a1a] font-semibold'}">
                                                <c:choose>
                                                    <c:when test="${item.availableStock > 0}">
                                                        Tồn kho chi nhánh: <span class="font-mono tabular-nums"><c:out value="${item.availableStock}"/></span>
                                                    </c:when>
                                                    <c:otherwise>Hết hàng tại chi nhánh đang chọn</c:otherwise>
                                                </c:choose>
                                            </div>
                                        </div>
                                    </div>

                                    <div class="flex items-center gap-4 shrink-0">
                                        <div class="inline-flex items-center rounded-lg border border-slate-200 bg-white">
                                            <button type="button"
                                                    class="js-qty-dec w-8 h-8 flex items-center justify-center text-[#191c1e] hover:bg-slate-50 border-0 bg-transparent"
                                                    data-variant-id="${item.variantId}"
                                                    data-next-qty="${item.quantity - 1}">−</button>
                                            <input type="number" min="1" max="${item.availableStock > 0 ? item.availableStock : 1}"
                                                   value="${item.quantity}"
                                                   class="js-qty-input w-11 h-8 text-center text-xs font-mono tabular-nums border-0 bg-transparent focus:outline-none"
                                                   data-variant-id="${item.variantId}"/>
                                            <button type="button"
                                                    class="js-qty-inc w-8 h-8 flex items-center justify-center text-[#191c1e] hover:bg-slate-50 border-0 bg-transparent"
                                                    data-variant-id="${item.variantId}"
                                                    data-next-qty="${item.quantity + 1}">+</button>
                                        </div>

                                        <div class="text-right min-w-[100px]">
                                            <div class="text-sm font-mono tabular-nums font-bold text-[#191c1e] js-line-total">
                                                <fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫
                                            </div>
                                        </div>

                                        <div class="flex flex-col gap-1 items-end">
                                            <c:if test="${not empty currentUser}">
                                                <button type="button"
                                                        class="js-save-later text-[11px] font-label font-semibold text-[#3b82f6] hover:underline border-0 bg-transparent p-0"
                                                        data-variant-id="${item.variantId}">
                                                    Lưu mua sau
                                                </button>
                                            </c:if>
                                            <button type="button"
                                                    class="js-remove-item text-[11px] font-label font-semibold text-[#ba1a1a] hover:underline border-0 bg-transparent p-0"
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

            <!-- Saved for later -->
            <c:if test="${not empty currentUser}">
                <div class="bg-white rounded-lg border border-slate-200">
                    <div class="px-5 py-4 border-b border-slate-200">
                        <h2 class="text-base font-headline font-semibold text-[#191c1e] mb-0">
                            Đã lưu mua sau (<span id="saved-count" class="font-mono tabular-nums"><c:out value="${cart.savedItems.size()}"/></span>)
                        </h2>
                    </div>
                    <div id="saved-cart-list" class="divide-y divide-slate-200">
                        <c:choose>
                            <c:when test="${empty cart.savedItems}">
                                <p class="p-5 text-xs text-[#424754] mb-0">Chưa có sản phẩm nào được lưu mua sau.</p>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="item" items="${cart.savedItems}">
                                    <div class="p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                                        <div class="min-w-0">
                                            <a href="${pageContext.request.contextPath}/products/${item.productSlug}"
                                               class="text-sm font-headline font-semibold text-[#191c1e] hover:text-[#3b82f6] text-decoration-none block truncate">
                                                <c:out value="${item.productName}"/>
                                            </a>
                                            <div class="text-xs text-[#424754]">
                                                <c:out value="${item.variantName}"/> · <span class="font-mono tabular-nums"><fmt:formatNumber value="${item.unitPrice}" type="number" groupingUsed="true"/> ₫</span>
                                            </div>
                                        </div>
                                        <div class="flex items-center gap-3 shrink-0">
                                            <button type="button"
                                                    class="js-move-to-cart px-3 py-1.5 rounded-lg border border-[#3b82f6] text-[#3b82f6] hover:bg-[#eff6ff] bg-white text-xs font-label font-semibold"
                                                    data-variant-id="${item.variantId}">
                                                Chuyển lại vào giỏ
                                            </button>
                                            <button type="button"
                                                    class="js-remove-item text-xs font-label font-semibold text-[#ba1a1a] hover:underline border-0 bg-transparent"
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
            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-4 sticky top-20">
                <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Tóm tắt giỏ hàng</h2>
                <div class="flex items-center justify-between text-xs text-[#424754]">
                    <span>Tạm tính</span>
                    <span id="cart-subtotal" class="text-lg font-mono tabular-nums font-bold text-[#191c1e]">
                        <fmt:formatNumber value="${cart.subtotal}" type="number" groupingUsed="true"/> ₫
                    </span>
                </div>
                <c:choose>
                    <c:when test="${not empty cart.activeItems}">
                        <a href="${pageContext.request.contextPath}/checkout"
                           class="w-full py-3 px-4 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold text-center block text-decoration-none">
                            Tiến hành đặt hàng
                        </a>
                    </c:when>
                    <c:otherwise>
                        <button type="button" disabled
                                class="w-full py-3 px-4 rounded-lg bg-slate-100 text-slate-400 text-xs font-label font-semibold border border-slate-200 cursor-not-allowed">
                            Chưa có sản phẩm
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
