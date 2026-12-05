<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Thanh toán - TechCommerce</title>
</head>
<body>
<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
            <h1 class="text-2xl font-headline font-bold text-on-surface mb-1">Xác nhận đặt hàng</h1>
            <p class="text-xs text-on-surface-variant mb-0">
                Chi nhánh xử lý:
                <span class="font-mono font-semibold text-primary"><c:out value="${checkoutStore.code}"/></span>
                — <span class="font-medium text-on-surface"><c:out value="${checkoutStore.name}"/></span>
                <c:if test="${buyNowMode}">
                    <span class="ml-2 px-2 py-0.5 rounded-full bg-primary-fixed text-primary text-[10px] font-bold">Chế độ Mua ngay</span>
                </c:if>
            </p>
        </div>
        <a href="${pageContext.request.contextPath}/cart" class="text-xs font-semibold text-primary-container hover:underline text-decoration-none">
            ← Quay lại giỏ hàng
        </a>
    </div>

    <c:if test="${not empty errorMessage}">
        <div class="rounded-xl px-4 py-3 bg-error-container text-on-error-container text-xs font-medium">
            <c:out value="${errorMessage}"/>
        </div>
    </c:if>

    <form action="${pageContext.request.contextPath}/checkout/place-order" method="post" class="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        <c:if test="${not empty _csrf}">
            <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
        </c:if>
        <c:if test="${buyNowMode}">
            <input type="hidden" name="buyNowVariantId" value="${buyNowVariantId}"/>
            <input type="hidden" name="buyNowQuantity" value="${buyNowQuantity}"/>
        </c:if>

        <!-- Left column: Fulfillment, Address, Payment -->
        <div class="lg:col-span-7 space-y-6">
            <!-- Fulfillment Type -->
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4">
                <h2 class="text-base font-headline font-bold text-on-surface mb-0">1. Hình thức nhận hàng</h2>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <label class="p-4 rounded-xl border border-outline-variant cursor-pointer flex items-start gap-3 hover:border-primary-container">
                        <input type="radio" name="fulfillmentType" value="DELIVERY" checked class="mt-1 js-fulfillment-radio"/>
                        <div>
                            <div class="text-xs font-headline font-bold text-on-surface">Giao hàng tận nơi</div>
                            <div class="text-[11px] text-on-surface-variant">Giao từ chi nhánh <c:out value="${checkoutStore.name}"/></div>
                        </div>
                    </label>
                    <label class="p-4 rounded-xl border border-outline-variant cursor-pointer flex items-start gap-3 hover:border-primary-container">
                        <input type="radio" name="fulfillmentType" value="PICKUP" class="mt-1 js-fulfillment-radio"/>
                        <div>
                            <div class="text-xs font-headline font-bold text-on-surface">Nhận tại chi nhánh</div>
                            <div class="text-[11px] text-on-surface-variant">Nhận tại quầy sau 15 phút (<c:out value="${checkoutStore.address}"/>)</div>
                        </div>
                    </label>
                </div>
            </div>

            <!-- Recipient / Address Book -->
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4">
                <div class="flex items-center justify-between">
                    <h2 class="text-base font-headline font-bold text-on-surface mb-0">2. Thông tin người nhận</h2>
                    <a href="${pageContext.request.contextPath}/profile" class="text-[11px] font-semibold text-primary-container hover:underline text-decoration-none">
                        Quản lý sổ địa chỉ
                    </a>
                </div>

                <c:if test="${not empty addresses}">
                    <div class="space-y-2">
                        <div class="text-xs font-semibold text-on-surface-variant">Chọn từ sổ địa chỉ đã lưu:</div>
                        <c:forEach var="addr" items="${addresses}">
                            <label class="p-3.5 rounded-xl border border-outline-variant cursor-pointer flex items-start gap-3 hover:border-primary-container">
                                <input type="radio" name="addressId" value="${addr.id}"
                                       ${addr.defaultAddress ? 'checked' : ''}
                                       class="mt-1 js-address-radio"/>
                                <div class="text-xs">
                                    <div class="font-bold text-on-surface">
                                        <c:out value="${addr.recipientName}"/> · <span class="font-mono"><c:out value="${addr.phone}"/></span>
                                        <c:if test="${addr.defaultAddress}">
                                            <span class="ml-1.5 px-2 py-0.5 rounded-full bg-tertiary-fixed/40 text-tertiary text-[10px]">Mặc định</span>
                                        </c:if>
                                    </div>
                                    <div class="text-on-surface-variant">
                                        <c:out value="${addr.addressLine}"/>, <c:out value="${addr.city}"/>
                                    </div>
                                </div>
                            </label>
                        </c:forEach>
                        <label class="p-3.5 rounded-xl border border-outline-variant cursor-pointer flex items-center gap-3 hover:border-primary-container">
                            <input type="radio" name="addressId" value="" class="js-address-radio"/>
                            <span class="text-xs font-semibold text-on-surface">Nhập địa chỉ nhận hàng khác</span>
                        </label>
                    </div>
                </c:if>

                <div id="manual-address-fields" class="grid grid-cols-1 sm:grid-cols-2 gap-3 ${not empty addresses ? 'hidden' : ''}">
                    <div>
                        <label class="block text-xs font-semibold text-on-surface-variant mb-1">Họ tên người nhận</label>
                        <input type="text" name="recipientName" value="<c:out value='${currentUser.fullName}'/>"
                               class="w-full h-10 px-3 rounded-xl border border-outline-variant text-xs"/>
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-on-surface-variant mb-1">Số điện thoại</label>
                        <input type="text" name="recipientPhone" placeholder="09xxxxxxxx"
                               class="w-full h-10 px-3 rounded-xl border border-outline-variant text-xs"/>
                    </div>
                    <div class="sm:col-span-2 js-shipping-address-row">
                        <label class="block text-xs font-semibold text-on-surface-variant mb-1">Địa chỉ giao hàng</label>
                        <input type="text" name="shippingAddress" placeholder="Số nhà, đường, phường/xã, quận/huyện, tỉnh/TP"
                               class="w-full h-10 px-3 rounded-xl border border-outline-variant text-xs"/>
                    </div>
                </div>

                <div>
                    <label class="block text-xs font-semibold text-on-surface-variant mb-1">Ghi chú đơn hàng (tùy chọn)</label>
                    <input type="text" name="note" placeholder="Ví dụ: Giao giờ hành chính..."
                           class="w-full h-10 px-3 rounded-xl border border-outline-variant text-xs"/>
                </div>
            </div>

            <!-- Payment Method -->
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4">
                <h2 class="text-base font-headline font-bold text-on-surface mb-0">3. Phương thức thanh toán</h2>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <label class="p-4 rounded-xl border border-outline-variant cursor-pointer flex items-start gap-3 hover:border-primary-container">
                        <input type="radio" name="paymentMethod" value="COD" checked class="mt-1"/>
                        <div>
                            <div class="text-xs font-headline font-bold text-on-surface">Thanh toán khi nhận hàng (COD)</div>
                            <div class="text-[11px] text-on-surface-variant">Kiểm tra hàng và thanh toán tiền mặt</div>
                        </div>
                    </label>
                    <label class="p-4 rounded-xl border border-outline-variant cursor-pointer flex items-start gap-3 hover:border-primary-container">
                        <input type="radio" name="paymentMethod" value="VNPAY" class="mt-1"/>
                        <div>
                            <div class="text-xs font-headline font-bold text-on-surface">VNPay Sandbox</div>
                            <div class="text-[11px] text-on-surface-variant">Thanh toán trực tuyến qua cổng VNPay</div>
                        </div>
                    </label>
                </div>
            </div>
        </div>

        <!-- Right column: Items & Voucher & Total -->
        <div class="lg:col-span-5">
            <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4 sticky top-24">
                <h2 class="text-base font-headline font-bold text-on-surface mb-0">Đơn hàng của bạn</h2>
                <div class="divide-y divide-surface-container-low max-h-72 overflow-y-auto">
                    <c:forEach var="item" items="${checkoutItems}">
                        <div class="py-3 flex items-center justify-between gap-3">
                            <div class="min-w-0">
                                <div class="text-xs font-headline font-bold text-on-surface truncate"><c:out value="${item.productName}"/></div>
                                <div class="text-[11px] text-on-surface-variant">
                                    <c:out value="${item.variantName}"/> × <span class="font-mono font-semibold"><c:out value="${item.quantity}"/></span>
                                </div>
                            </div>
                            <div class="text-xs font-mono font-bold text-on-surface shrink-0">
                                <fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫
                            </div>
                        </div>
                    </c:forEach>
                </div>

                <!-- Voucher Input -->
                <div class="pt-3 border-t border-surface-container-low space-y-2">
                    <label class="block text-xs font-semibold text-on-surface-variant">Mã giảm giá</label>
                    <div class="flex gap-2">
                        <input type="text" id="voucher-code-input" name="voucherCode" placeholder="Nhập mã (VD: TECH10)"
                               class="flex-1 h-10 px-3 rounded-xl border border-outline-variant text-xs uppercase font-mono"/>
                        <button type="button" id="btn-apply-voucher"
                                class="h-10 px-4 rounded-xl bg-surface-container hover:bg-surface-container-high text-on-surface text-xs font-semibold border-0">
                            Áp dụng
                        </button>
                    </div>
                    <div id="voucher-message" class="text-[11px] hidden"></div>
                </div>

                <div class="pt-3 border-t border-surface-container-low space-y-2 text-xs">
                    <div class="flex items-center justify-between text-on-surface-variant">
                        <span>Tạm tính</span>
                        <span id="checkout-subtotal" data-raw="${checkoutSubtotal}" class="font-mono font-semibold text-on-surface">
                            <fmt:formatNumber value="${checkoutSubtotal}" type="number" groupingUsed="true"/> ₫
                        </span>
                    </div>
                    <div class="flex items-center justify-between text-on-surface-variant">
                        <span>Giảm giá voucher</span>
                        <span id="checkout-discount" class="font-mono font-semibold text-tertiary">-0 ₫</span>
                    </div>
                    <div class="flex items-center justify-between text-sm font-headline font-bold text-on-surface pt-2 border-t border-surface-container-low">
                        <span>Tổng thanh toán</span>
                        <span id="checkout-total" class="text-lg font-mono text-primary">
                            <fmt:formatNumber value="${checkoutSubtotal}" type="number" groupingUsed="true"/> ₫
                        </span>
                    </div>
                </div>

                <button type="submit"
                        class="w-full py-3.5 px-5 rounded-xl bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold shadow-sm border-0">
                    Xác nhận đặt hàng
                </button>
            </div>
        </div>
    </form>
</div>

<script>
(function () {
    const manualBox = document.getElementById('manual-address-fields');
    document.querySelectorAll('.js-address-radio').forEach(function (radio) {
        radio.addEventListener('change', function () {
            if (!manualBox) return;
            if (!this.value) {
                manualBox.classList.remove('hidden');
            } else {
                manualBox.classList.add('hidden');
            }
        });
    });

    const applyBtn = document.getElementById('btn-apply-voucher');
    const codeInput = document.getElementById('voucher-code-input');
    const msgEl = document.getElementById('voucher-message');
    const subtotalEl = document.getElementById('checkout-subtotal');
    const discountEl = document.getElementById('checkout-discount');
    const totalEl = document.getElementById('checkout-total');
    const storeId = '${checkoutStore.id}';
    const contextPath = '${pageContext.request.contextPath}';

    function fmtVnd(num) {
        return new Intl.NumberFormat('vi-VN').format(Math.round(num)) + ' ₫';
    }

    if (applyBtn && codeInput) {
        applyBtn.addEventListener('click', async function () {
            const code = codeInput.value.trim();
            const subtotal = subtotalEl ? subtotalEl.dataset.raw : '0';
            if (!code) return;
            const url = contextPath + '/api/vouchers/preview?code=' + encodeURIComponent(code)
                + '&storeId=' + encodeURIComponent(storeId)
                + '&subtotal=' + encodeURIComponent(subtotal);
            const resp = await fetch(url, { credentials: 'same-origin' });
            const data = await resp.json().catch(() => ({}));
            if (msgEl) {
                msgEl.classList.remove('hidden', 'text-tertiary', 'text-error');
                msgEl.textContent = data.message || 'Không thể kiểm tra mã giảm giá.';
                msgEl.classList.add(data.valid ? 'text-tertiary' : 'text-error');
            }
            if (data.valid) {
                if (discountEl) discountEl.textContent = '-' + fmtVnd(data.discountAmount || 0);
                if (totalEl) totalEl.textContent = fmtVnd(data.finalTotal || subtotal);
            } else {
                if (discountEl) discountEl.textContent = '-0 ₫';
                if (totalEl) totalEl.textContent = fmtVnd(subtotal);
            }
        });
    }
})();
</script>
</body>
</html>
