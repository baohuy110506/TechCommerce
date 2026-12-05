<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Đặt hàng thành công - TechCommerce</title>
</head>
<body>
<div class="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
    <div class="p-8 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high text-center space-y-5">
        <div class="w-16 h-16 rounded-full bg-tertiary-fixed/40 text-tertiary flex items-center justify-center mx-auto">
            <span class="material-symbols-outlined text-[34px]">check_circle</span>
        </div>
        <h1 class="text-2xl font-headline font-bold text-on-surface mb-0">Đặt hàng thành công!</h1>
        <p class="text-xs text-on-surface-variant mb-0">
            Mã đơn hàng của bạn là <span class="font-mono font-bold text-primary">#<c:out value="${order.orderCode}"/></span>.
            Email xác nhận đã được gửi tới hộp thư của bạn.
        </p>

        <div class="p-4 rounded-xl bg-surface-container-low text-left text-xs space-y-2">
            <div class="flex justify-between">
                <span class="text-on-surface-variant">Chi nhánh xử lý:</span>
                <span class="font-semibold text-on-surface"><c:out value="${order.store.name}"/></span>
            </div>
            <div class="flex justify-between">
                <span class="text-on-surface-variant">Hình thức nhận:</span>
                <span class="font-semibold text-on-surface">
                    <c:out value="${order.fulfillmentType == 'PICKUP' ? 'Nhận tại chi nhánh' : 'Giao hàng tận nơi'}"/>
                </span>
            </div>
            <div class="flex justify-between">
                <span class="text-on-surface-variant">Phương thức thanh toán:</span>
                <span class="font-mono font-semibold text-on-surface"><c:out value="${order.paymentMethod}"/></span>
            </div>
            <div class="flex justify-between pt-2 border-t border-surface-container-high">
                <span class="font-bold text-on-surface">Tổng thanh toán:</span>
                <span class="font-mono font-bold text-primary text-sm">
                    <fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫
                </span>
            </div>
        </div>

        <div class="flex flex-wrap justify-center gap-3 pt-2">
            <a href="${pageContext.request.contextPath}/orders/${order.orderCode}"
               class="px-5 py-2.5 rounded-xl bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold text-decoration-none">
                Theo dõi đơn hàng
            </a>
            <a href="${pageContext.request.contextPath}/products"
               class="px-5 py-2.5 rounded-xl bg-surface-container hover:bg-surface-container-high text-on-surface text-xs font-semibold text-decoration-none">
                Tiếp tục mua sắm
            </a>
        </div>
    </div>
</div>
</body>
</html>
