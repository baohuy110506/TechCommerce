<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title><c:out value="${product.name}"/> - TechCommerce</title>
</head>
<body>
<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-8">
    <!-- Breadcrumb -->
    <nav class="flex flex-wrap items-center gap-2 text-xs text-on-surface-variant" aria-label="Breadcrumb">
        <a href="${pageContext.request.contextPath}/" class="hover:text-primary-container text-decoration-none">Trang chủ</a>
        <span>/</span>
        <a href="${pageContext.request.contextPath}/products?category=${product.category.slug}" class="hover:text-primary-container text-decoration-none">
            <c:out value="${product.category.name}"/>
        </a>
        <span>/</span>
        <a href="${pageContext.request.contextPath}/products?brand=${product.brand.slug}" class="hover:text-primary-container text-decoration-none">
            <c:out value="${product.brand.name}"/>
        </a>
        <span>/</span>
        <span class="font-semibold text-on-surface"><c:out value="${product.name}"/></span>
    </nav>

    <c:if test="${not empty error}">
        <div class="p-3 rounded-xl bg-error-container text-on-error-container text-xs font-medium flex items-center gap-2" role="alert">
            <span class="material-symbols-outlined text-[18px] shrink-0">error</span>
            <span><c:out value="${error}"/></span>
        </div>
    </c:if>
    <c:if test="${not empty message}">
        <div class="p-3 rounded-xl bg-tertiary-fixed/40 text-tertiary text-xs font-medium flex items-center gap-2" role="status">
            <span class="material-symbols-outlined text-[18px] shrink-0">check_circle</span>
            <span><c:out value="${message}"/></span>
        </div>
    </c:if>

    <!-- Main Product Detail Split -->
    <section class="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
        <!-- Left: Product Visual & Highlights -->
        <div class="lg:col-span-5 space-y-4">
            <div class="rounded-2xl bg-surface-container-lowest p-6 shadow-sm border border-surface-container-high flex items-center justify-center min-h-[320px]">
                <c:choose>
                    <c:when test="${not empty selectedVariant and not empty selectedVariant.imageUrl}">
                        <img src="<c:out value='${selectedVariant.imageUrl}'/>" alt="<c:out value='${product.name}'/>"
                             loading="lazy"
                             class="max-h-72 w-auto object-contain rounded-xl"/>
                    </c:when>
                    <c:when test="${not empty product.thumbnailUrl}">
                        <img src="<c:out value='${product.thumbnailUrl}'/>" alt="<c:out value='${product.name}'/>"
                             loading="lazy"
                             class="max-h-72 w-auto object-contain rounded-xl"/>
                    </c:when>
                    <c:otherwise>
                        <span class="material-symbols-outlined text-6xl text-outline">laptop_mac</span>
                    </c:otherwise>
                </c:choose>
            </div>

            <!-- Estimated Pickup / Delivery Card -->
            <div class="p-4 rounded-2xl bg-surface-container-lowest border border-surface-container-high grid grid-cols-3 gap-3 text-center">
                <div class="p-2.5 rounded-xl bg-surface-container-low">
                    <div class="font-mono text-sm font-bold text-primary-container">15 Phút</div>
                    <div class="text-[11px] text-on-surface-variant">Nhận tại showroom</div>
                </div>
                <div class="p-2.5 rounded-xl bg-surface-container-low">
                    <div class="font-mono text-sm font-bold text-tertiary">2 Giờ</div>
                    <div class="text-[11px] text-on-surface-variant">Giao nội thành</div>
                </div>
                <div class="p-2.5 rounded-xl bg-surface-container-low">
                    <div class="font-mono text-sm font-bold text-on-surface">07 Ngày</div>
                    <div class="text-[11px] text-on-surface-variant">Đổi trả lỗi NSX</div>
                </div>
            </div>
        </div>

        <!-- Right: Variant Selection, Price, Low-Stock Alert & Per-Branch Stock Table -->
        <div class="lg:col-span-7 space-y-5">
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4">
                <div class="flex flex-wrap items-center justify-between gap-2">
                    <span class="px-2.5 py-1 rounded-lg bg-primary-fixed text-primary font-mono text-xs font-bold">
                        <c:out value="${product.brand.name}"/>
                    </span>
                    <c:if test="${not empty selectedVariant}">
                        <span class="font-mono text-xs text-on-surface-variant">
                            SKU: <strong class="text-on-surface"><c:out value="${selectedVariant.sku}"/></strong>
                        </span>
                    </c:if>
                </div>

                <h1 class="text-2xl sm:text-3xl font-headline font-bold text-on-surface tracking-tight mb-1">
                    <c:out value="${product.name}"/>
                </h1>
                <p class="text-xs text-on-surface-variant leading-relaxed mb-0">
                    <c:out value="${product.shortDescription}"/>
                </p>

                <!-- Price & Low-stock badge -->
                <div class="flex flex-wrap items-baseline justify-between gap-4 pt-2 border-t border-surface-container">
                    <div>
                        <c:if test="${not empty selectedVariant}">
                            <div class="font-mono text-2xl sm:text-3xl font-bold text-primary-container">
                                <fmt:formatNumber value="${selectedVariant.price}" type="number" groupingUsed="true"/>₫
                            </div>
                            <c:if test="${not empty selectedVariant.originalPrice and selectedVariant.originalPrice > selectedVariant.price}">
                                <div class="font-mono text-xs text-outline line-through">
                                    Giá niêm yết: <fmt:formatNumber value="${selectedVariant.originalPrice}" type="number" groupingUsed="true"/>₫
                                </div>
                            </c:if>
                        </c:if>
                    </div>

                    <div>
                        <c:choose>
                            <c:when test="${currentBranchStock == 0}">
                                <span class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-error-container text-on-error-container text-xs font-semibold">
                                    <span class="material-symbols-outlined text-[16px]">error</span>
                                    <span>Tạm hết hàng tại điểm đang chọn</span>
                                </span>
                            </c:when>
                            <c:when test="${lowStockWarning}">
                                <span class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-amber-100 text-amber-800 text-xs font-bold">
                                    <span class="material-symbols-outlined text-[16px]">local_fire_department</span>
                                    <span>Chỉ còn <c:out value="${currentBranchStock}"/> sản phẩm</span>
                                </span>
                            </c:when>
                            <c:otherwise>
                                <span class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-tertiary-fixed/40 text-tertiary text-xs font-semibold">
                                    <span class="material-symbols-outlined text-[16px]">check_circle</span>
                                    <span>Sẵn hàng (<c:out value="${currentBranchStock}"/> máy)</span>
                                </span>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <!-- Variant Selector Pills -->
                <c:if test="${not empty product.variants and product.variants.size() > 1}">
                    <div class="space-y-2 pt-2">
                        <div class="text-xs font-semibold text-on-surface">Chọn cấu hình / màu sắc (SKU):</div>
                        <div class="flex flex-wrap gap-2">
                            <c:forEach var="v" items="${product.variants}">
                                <c:set var="isSelectedVar" value="${not empty selectedVariant and selectedVariant.id == v.id}"/>
                                <a href="${pageContext.request.contextPath}/products/${product.slug}?variantId=${v.id}"
                                   class="px-3.5 py-2 rounded-xl text-xs font-semibold text-decoration-none transition-all ${isSelectedVar ? 'bg-primary-container text-on-primary shadow-sm' : 'bg-surface-container-low hover:bg-surface-container text-on-surface'}">
                                    <div><c:out value="${v.variantName}"/></div>
                                    <div class="font-mono text-[11px] opacity-85">
                                        <fmt:formatNumber value="${v.price}" type="number" groupingUsed="true"/>₫
                                    </div>
                                </a>
                            </c:forEach>
                        </div>
                    </div>
                </c:if>

                <!-- Action Buttons: Add to Cart / Compare / Wishlist -->
                <div class="flex flex-wrap items-center gap-3 pt-3">
                    <c:if test="${not empty selectedVariant and currentBranchStock > 0}">
                        <form action="${pageContext.request.contextPath}/cart/add" method="post" class="flex-1 min-w-[180px]">
                            <c:if test="${not empty _csrf}">
                                <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                            </c:if>
                            <input type="hidden" name="variantId" value="${selectedVariant.id}"/>
                            <input type="hidden" name="quantity" value="1"/>
                            <button type="submit"
                                    class="w-full py-3 px-5 rounded-xl bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold shadow-sm flex items-center justify-center gap-2 border-0">
                                <span class="material-symbols-outlined text-[18px]">add_shopping_cart</span>
                                <span>Thêm vào giỏ hàng</span>
                            </button>
                        </form>
                        <a href="${pageContext.request.contextPath}/checkout?buyNowVariantId=${selectedVariant.id}&quantity=1"
                           class="flex-1 min-w-[140px] py-3 px-5 rounded-xl bg-tertiary-container hover:bg-tertiary text-on-tertiary text-xs font-semibold shadow-sm flex items-center justify-center gap-2 text-decoration-none">
                            <span class="material-symbols-outlined text-[18px]">bolt</span>
                            <span>Mua ngay</span>
                        </a>
                    </c:if>

                    <form action="${pageContext.request.contextPath}/compare/add" method="post" class="inline">
                        <c:if test="${not empty _csrf}">
                            <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                        </c:if>
                        <input type="hidden" name="productId" value="${product.id}"/>
                        <button type="submit"
                                class="py-3 px-4 rounded-xl bg-surface-container hover:bg-surface-container-high text-on-surface text-xs font-semibold flex items-center gap-1.5 border-0">
                            <span class="material-symbols-outlined text-[18px]">compare_arrows</span>
                            <span>So sánh</span>
                        </button>
                    </form>

                    <form action="${pageContext.request.contextPath}/api/wishlist/toggle" method="post" class="inline">
                        <c:if test="${not empty _csrf}">
                            <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                        </c:if>
                        <input type="hidden" name="productId" value="${product.id}"/>
                        <button type="submit"
                                class="py-3 px-4 rounded-xl bg-surface-container hover:bg-error-container hover:text-on-error-container text-on-surface text-xs font-semibold flex items-center gap-1.5 border-0">
                            <span class="material-symbols-outlined text-[18px]">favorite</span>
                            <span>Yêu thích</span>
                        </button>
                    </form>
                </div>

                <!-- Stock Restock Alert Registration when current branch is out of stock -->
                <c:if test="${not empty selectedVariant and currentBranchStock == 0}">
                    <div class="p-4 rounded-xl bg-surface-container-low border border-surface-container-high space-y-2.5 mt-3">
                        <div class="text-xs font-headline font-bold text-on-surface flex items-center gap-1.5">
                            <span class="material-symbols-outlined text-[18px] text-primary-container">notifications_active</span>
                            <span>Nhận thông báo qua Email ngay khi chi nhánh có hàng trở lại</span>
                        </div>
                        <form action="${pageContext.request.contextPath}/api/stock-alerts" method="post" class="flex flex-col sm:flex-row gap-2">
                            <c:if test="${not empty _csrf}">
                                <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                            </c:if>
                            <input type="hidden" name="variantId" value="${selectedVariant.id}"/>
                            <select name="storeId" required
                                    class="h-9 px-3 text-xs rounded-lg bg-surface-container-lowest text-on-surface border-0">
                                <c:forEach var="entry" items="${branchStockMap}">
                                    <option value="${entry.key.id}" ${not empty currentStore and currentStore.id == entry.key.id ? 'selected' : ''}>
                                        <c:out value="${entry.key.code}"/> · <c:out value="${entry.key.name}"/>
                                    </option>
                                </c:forEach>
                            </select>
                            <input type="email" name="email" required
                                   value="<c:out value='${not empty currentUser ? currentUser.email : ""}'/>"
                                   placeholder="Nhập email nhận thông báo..."
                                   class="flex-1 h-9 px-3 text-xs rounded-lg bg-surface-container-lowest text-on-surface border-0"/>
                            <button type="submit"
                                    class="h-9 px-4 rounded-lg bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold border-0">
                                Đăng ký báo hàng
                            </button>
                        </form>
                    </div>
                </c:if>
            </div>

            <!-- Per-Branch Real-Time Inventory Table & 1-Click Branch Switch -->
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-3">
                <div class="flex items-center justify-between">
                    <h2 class="text-base font-headline font-bold text-on-surface mb-0">
                        Tồn kho thực tế theo từng Chi nhánh (Showroom)
                    </h2>
                    <span class="text-xs font-mono text-on-surface-variant">Nhận tại quầy sau 15 phút</span>
                </div>

                <div class="divide-y divide-surface-container-low">
                    <c:forEach var="entry" items="${branchStockMap}">
                        <c:set var="branch" value="${entry.key}"/>
                        <c:set var="branchQty" value="${entry.value}"/>
                        <c:set var="isBranchActive" value="${not empty currentStore and currentStore.id == branch.id}"/>
                        <div class="py-3 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                            <div>
                                <div class="flex items-center gap-2">
                                    <span class="font-mono text-xs font-bold px-2 py-0.5 rounded bg-primary-fixed text-primary">
                                        <c:out value="${branch.code}"/>
                                    </span>
                                    <span class="text-xs font-headline font-bold text-on-surface">
                                        <c:out value="${branch.name}"/>
                                    </span>
                                    <c:if test="${isBranchActive}">
                                        <span class="px-2 py-0.5 rounded-full bg-tertiary-fixed/40 text-tertiary text-[10px] font-bold">
                                            Đang chọn
                                        </span>
                                    </c:if>
                                </div>
                                <div class="text-[11px] text-on-surface-variant mt-0.5">
                                    <c:out value="${branch.address}"/> · <span class="font-mono"><c:out value="${branch.phone}"/></span>
                                </div>
                            </div>

                            <div class="flex items-center gap-3">
                                <c:choose>
                                    <c:when test="${branchQty == 0}">
                                        <span class="text-xs font-semibold text-error">Tạm hết hàng (0)</span>
                                    </c:when>
                                    <c:when test="${branchQty <= 5}">
                                        <span class="text-xs font-bold text-amber-700">Chỉ còn <c:out value="${branchQty}"/> sản phẩm</span>
                                    </c:when>
                                    <c:otherwise>
                                        <span class="text-xs font-semibold text-tertiary">Còn <c:out value="${branchQty}"/> máy</span>
                                    </c:otherwise>
                                </c:choose>

                                <c:if test="${not isBranchActive}">
                                    <a href="${pageContext.request.contextPath}/stores/select?storeId=${branch.id}"
                                       class="px-3 py-1.5 rounded-lg bg-surface-container hover:bg-primary-container hover:text-on-primary text-on-surface text-xs font-semibold text-decoration-none transition-colors">
                                        Chuyển sang chi nhánh này
                                    </a>
                                </c:if>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </div>
        </div>
    </section>

    <!-- Specs Table & Detailed Description -->
    <section class="grid grid-cols-1 lg:grid-cols-12 gap-8">
        <div class="lg:col-span-5 p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4">
            <h2 class="text-base font-headline font-bold text-on-surface mb-0">Thông số kỹ thuật chi tiết</h2>
            <c:choose>
                <c:when test="${not empty specsMap}">
                    <table class="w-full text-xs">
                        <tbody class="divide-y divide-surface-container-low">
                        <c:forEach var="spec" items="${specsMap}">
                            <tr>
                                <th class="py-2.5 pr-4 text-left font-semibold text-on-surface-variant w-2/5"><c:out value="${spec.key}"/></th>
                                <td class="py-2.5 font-mono text-on-surface"><c:out value="${spec.value}"/></td>
                            </tr>
                        </c:forEach>
                        </tbody>
                    </table>
                </c:when>
                <c:otherwise>
                    <p class="text-xs text-on-surface-variant mb-0">Đang cập nhật bảng thông số kỹ thuật.</p>
                </c:otherwise>
            </c:choose>
        </div>

        <div class="lg:col-span-7 p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-3">
            <h2 class="text-base font-headline font-bold text-on-surface mb-0">Đánh giá &amp; Đặc điểm nổi bật</h2>
            <p class="text-xs sm:text-sm text-on-surface-variant leading-relaxed whitespace-pre-line mb-0">
                <c:out value="${not empty product.description ? product.description : product.shortDescription}"/>
            </p>
        </div>
    </section>

    <!-- Related Products (Same Category, Max 4) -->
    <c:if test="${not empty relatedProducts}">
        <section class="space-y-4 pt-4">
            <h2 class="text-lg font-headline font-bold text-on-surface mb-0">Sản phẩm cùng danh mục</h2>
            <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
                <c:forEach var="rp" items="${relatedProducts}">
                    <a href="${pageContext.request.contextPath}/products/${rp.slug}"
                       class="p-4 rounded-2xl bg-surface-container-lowest border border-surface-container-high hover:shadow-lg transition-all text-decoration-none flex flex-col justify-between">
                        <div>
                            <div class="text-[11px] font-mono text-primary font-semibold mb-1"><c:out value="${rp.brand.name}"/></div>
                            <h3 class="text-sm font-headline font-bold text-on-surface line-clamp-2 mb-2"><c:out value="${rp.name}"/></h3>
                        </div>
                        <c:if test="${not empty rp.defaultVariant}">
                            <div class="font-mono text-sm font-bold text-primary-container">
                                <fmt:formatNumber value="${rp.defaultVariant.price}" type="number" groupingUsed="true"/>₫
                            </div>
                        </c:if>
                    </a>
                </c:forEach>
            </div>
        </section>
    </c:if>

    <!-- Recently Viewed Products -->
    <c:if test="${not empty recentlyViewedProducts}">
        <section class="space-y-4 pt-4 border-t border-surface-container">
            <h2 class="text-lg font-headline font-bold text-on-surface mb-0">Sản phẩm đã xem gần đây</h2>
            <div class="grid grid-cols-2 sm:grid-cols-4 gap-4">
                <c:forEach var="rv" items="${recentlyViewedProducts}">
                    <a href="${pageContext.request.contextPath}/products/${rv.slug}"
                       class="p-3 rounded-xl bg-surface-container-lowest border border-surface-container-high hover:shadow-md transition-all text-decoration-none">
                        <div class="text-xs font-headline font-bold text-on-surface line-clamp-2 mb-1"><c:out value="${rv.name}"/></div>
                        <c:if test="${not empty rv.defaultVariant}">
                            <div class="font-mono text-xs font-bold text-primary-container">
                                <fmt:formatNumber value="${rv.defaultVariant.price}" type="number" groupingUsed="true"/>₫
                            </div>
                        </c:if>
                    </a>
                </c:forEach>
            </div>
        </section>
    </c:if>
</div>
<script src="${pageContext.request.contextPath}/assets/js/search-autocomplete.js"></script>
</body>
</html>
