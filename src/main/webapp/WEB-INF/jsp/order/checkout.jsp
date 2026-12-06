<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Đặt hàng &amp; Thanh toán - TechCommerce</title>
</head>
<body>
<div class="max-w-7xl mx-auto px-4 sm:px-6 py-8 space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-4 border-b border-slate-200">
        <div>
            <h1 class="text-2xl font-headline font-bold text-[#191c1e] mb-1">Đặt hàng &amp; Thanh toán</h1>
            <p class="text-xs text-[#424754] mb-0">
                Chi nhánh xử lý:
                <span class="font-mono tabular-nums font-semibold text-[#3b82f6]"><c:out value="${checkoutStore.code}"/></span>
                · <span class="font-medium text-[#191c1e]"><c:out value="${checkoutStore.name}"/></span>
                <c:if test="${buyNowMode}">
                    <span class="ml-2 px-2.5 py-0.5 rounded-full bg-[#ccfbf1] text-[#0f766e] text-[11px] font-label font-semibold">Mua ngay</span>
                </c:if>
            </p>
        </div>
        <a href="${pageContext.request.contextPath}/cart" class="text-xs font-label font-semibold text-[#3b82f6] hover:underline text-decoration-none">
            ← Quay lại giỏ hàng
        </a>
    </div>

    <c:if test="${not empty errorMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#fef2f2] border border-[#fecaca] text-[#ba1a1a] text-xs font-medium">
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

        <div class="lg:col-span-7 space-y-5">
            <!-- 1. Fulfillment -->
            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3">
                <h2 class="text-base font-headline font-semibold text-[#191c1e] mb-0">1. Hình thức nhận hàng</h2>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <label class="p-3.5 rounded-lg border border-slate-200 cursor-pointer flex items-start gap-2.5 hover:border-[#3b82f6]">
                        <input type="radio" name="fulfillmentType" value="DELIVERY" checked class="mt-0.5 js-fulfillment-radio"/>
                        <div>
                            <div class="text-xs font-headline font-semibold text-[#191c1e]">Giao hàng tận nơi</div>
                            <div class="text-[11px] text-[#424754]">Xuất kho từ <c:out value="${checkoutStore.code}"/></div>
                        </div>
                    </label>
                    <label class="p-3.5 rounded-lg border border-slate-200 cursor-pointer flex items-start gap-2.5 hover:border-[#3b82f6]">
                        <input type="radio" name="fulfillmentType" value="PICKUP" class="mt-0.5 js-fulfillment-radio"/>
                        <div>
                            <div class="text-xs font-headline font-semibold text-[#191c1e]">Nhận tại chi nhánh</div>
                            <div class="text-[11px] text-[#424754]">Nhận tại quầy sau 15 phút</div>
                        </div>
                    </label>
                </div>
            </div>

            <!-- 2. Address Book -->
            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3">
                <div class="flex items-center justify-between">
                    <h2 class="text-base font-headline font-semibold text-[#191c1e] mb-0">2. Thông tin người nhận</h2>
                    <a href="${pageContext.request.contextPath}/profile" class="text-xs font-label font-semibold text-[#3b82f6] hover:underline text-decoration-none">
                        Sổ địa chỉ
                    </a>
                </div>

                <c:if test="${not empty addresses}">
                    <div class="space-y-2">
                        <c:forEach var="addr" items="${addresses}">
                            <label class="p-3 rounded-lg border border-slate-200 cursor-pointer flex items-start gap-2.5 hover:border-[#3b82f6]">
                                <input type="radio" name="addressId" value="${addr.id}" ${addr.defaultAddress ? 'checked' : ''} class="mt-0.5 js-address-radio"/>
                                <div class="text-xs">
                                    <div class="font-semibold text-[#191c1e]">
                                        <c:out value="${addr.recipientName}"/> · <span class="font-mono tabular-nums"><c:out value="${addr.phone}"/></span>
                                        <c:if test="${addr.defaultAddress}">
                                            <span class="ml-1.5 px-2 py-0.5 rounded-full bg-[#ccfbf1] text-[#0f766e] text-[10px] font-label font-semibold">Mặc định</span>
                                        </c:if>
                                    </div>
                                    <div class="text-[#424754]"><c:out value="${addr.addressLine}"/>, <c:out value="${addr.city}"/></div>
                                </div>
                            </label>
                        </c:forEach>
                        <label class="p-3 rounded-lg border border-slate-200 cursor-pointer flex items-center gap-2.5 hover:border-[#3b82f6]">
                            <input type="radio" name="addressId" value="" class="js-address-radio"/>
                            <span class="text-xs font-semibold text-[#191c1e]">Nhập địa chỉ khác</span>
                        </label>
                    </div>
                </c:if>

                <div id="manual-address-fields" class="grid grid-cols-1 sm:grid-cols-2 gap-3 ${not empty addresses ? 'hidden' : ''}">
                    <div>
                        <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Họ tên người nhận</label>
                        <input type="text" name="recipientName" value="<c:out value='${currentUser.fullName}'/>"
                               class="w-full h-9 px-3 rounded-lg border border-slate-200 text-xs focus:border-[#3b82f6] focus:outline-none"/>
                    </div>
                    <div>
                        <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Số điện thoại</label>
                        <input type="text" name="recipientPhone" placeholder="09xxxxxxxx"
                               class="w-full h-9 px-3 rounded-lg border border-slate-200 text-xs font-mono focus:border-[#3b82f6] focus:outline-none"/>
                    </div>
                    <div class="sm:col-span-2">
                        <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Địa chỉ giao hàng</label>
                        <input type="text" name="shippingAddress" placeholder="Số nhà, đường, quận/huyện, tỉnh/TP"
                               class="w-full h-9 px-3 rounded-lg border border-slate-200 text-xs focus:border-[#3b82f6] focus:outline-none"/>
                    </div>
                </div>

                <div>
                    <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Ghi chú (tùy chọn)</label>
                    <input type="text" name="note" placeholder="Ghi chú giao nhận..."
                           class="w-full h-9 px-3 rounded-lg border border-slate-200 text-xs focus:border-[#3b82f6] focus:outline-none"/>
                </div>
            </div>

            <!-- 3. Payment Method -->
            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3">
                <h2 class="text-base font-headline font-semibold text-[#191c1e] mb-0">3. Phương thức thanh toán</h2>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <label class="p-3.5 rounded-lg border border-slate-200 cursor-pointer flex items-start gap-2.5 hover:border-[#3b82f6]">
                        <input type="radio" name="paymentMethod" value="COD" checked class="mt-0.5"/>
                        <div>
                            <div class="text-xs font-headline font-semibold text-[#191c1e]">Thanh toán khi nhận hàng (COD)</div>
                            <div class="text-[11px] text-[#424754]">Thanh toán tiền mặt</div>
                        </div>
                    </label>
                    <label class="p-3.5 rounded-lg border border-slate-200 cursor-pointer flex items-start gap-2.5 hover:border-[#3b82f6]">
                        <input type="radio" name="paymentMethod" value="VNPAY" class="mt-0.5"/>
                        <div>
                            <div class="text-xs font-headline font-semibold text-[#191c1e]">VNPay Sandbox</div>
                            <div class="text-[11px] text-[#424754]">Thanh toán trực tuyến</div>
                        </div>
                    </label>
                </div>
            </div>
        </div>

        <!-- Right column: Summary & Voucher -->
        <div class="lg:col-span-5">
            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-4 sticky top-20">
                <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Chi tiết đơn hàng</h2>
                <div class="divide-y divide-slate-200 max-h-72 overflow-y-auto">
                    <c:forEach var="item" items="${checkoutItems}">
                        <div class="py-3 flex items-center justify-between gap-3">
                            <div class="min-w-0">
                                <div class="text-xs font-headline font-semibold text-[#191c1e] truncate"><c:out value="${item.productName}"/></div>
                                <div class="text-[11px] text-[#424754]">
                                    <c:out value="${item.variantName}"/> × <span class="font-mono tabular-nums font-semibold"><c:out value="${item.quantity}"/></span>
                                </div>
                            </div>
                            <div class="text-xs font-mono tabular-nums font-semibold text-[#191c1e] shrink-0">
                                <fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫
                            </div>
                        </div>
                    </c:forEach>
                </div>

                <div class="pt-3 border-t border-slate-200 space-y-2">
                    <label class="block text-xs font-label font-semibold text-[#424754]">Mã giảm giá</label>
                    <div class="flex gap-2">
                        <input type="text" id="voucher-code-input" name="voucherCode" placeholder="Nhập mã giảm giá"
                               class="flex-1 h-9 px-3 rounded-lg border border-slate-200 text-xs uppercase font-mono focus:border-[#3b82f6] focus:outline-none"/>
                        <button type="button" id="btn-apply-voucher"
                                class="h-9 px-4 rounded-lg border border-slate-200 bg-slate-50 hover:bg-slate-100 text-[#191c1e] text-xs font-label font-semibold">
                            Áp dụng
                        </button>
                    </div>
                    <div id="voucher-message" class="text-[11px] hidden"></div>
                </div>

                <div class="pt-3 border-t border-slate-200 space-y-2 text-xs">
                    <div class="flex items-center justify-between text-[#424754]">
                        <span>Tạm tính</span>
                        <span id="checkout-subtotal" data-raw="${checkoutSubtotal}" class="font-mono tabular-nums font-semibold text-[#191c1e]">
                            <fmt:formatNumber value="${checkoutSubtotal}" type="number" groupingUsed="true"/> ₫
                        </span>
                    </div>
                    <div class="flex items-center justify-between text-[#424754]">
                        <span>Giảm giá</span>
                        <span id="checkout-discount" class="font-mono tabular-nums font-semibold text-[#0f766e]">-0 ₫</span>
                    </div>
                    <div class="flex items-center justify-between text-sm font-headline font-bold text-[#191c1e] pt-2 border-t border-slate-200">
                        <span>Tổng thanh toán</span>
                        <span id="checkout-total" class="text-lg font-mono tabular-nums text-[#3b82f6]">
                            <fmt:formatNumber value="${checkoutSubtotal}" type="number" groupingUsed="true"/> ₫
                        </span>
                    </div>
                </div>

                <button type="submit"
                        class="w-full py-3 px-5 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold border-0">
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
            manualBox.classList.toggle('hidden', Boolean(this.value));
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
                msgEl.classList.remove('hidden', 'text-[#0f766e]', 'text-[#ba1a1a]');
                msgEl.textContent = data.message || 'Không thể kiểm tra mã giảm giá.';
                msgEl.classList.add(data.valid ? 'text-[#0f766e]' : 'text-[#ba1a1a]');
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
