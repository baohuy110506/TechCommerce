<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Đặt hàng thành công - TechCommerce</title>
</head>
<body>
<div class="max-w-2xl mx-auto px-4 sm:px-6 py-12">
    <div class="p-8 rounded-lg bg-white border border-slate-200 text-center space-y-5">
        <div class="w-14 h-14 rounded-full bg-[#ccfbf1] text-[#0f766e] flex items-center justify-center mx-auto">
            <span class="material-symbols-outlined text-[30px]">check_circle</span>
        </div>
        <div class="space-y-1">
            <h1 class="text-2xl font-headline font-bold text-[#191c1e] mb-0">Đặt hàng thành công</h1>
            <p class="text-xs text-[#424754] mb-0">
                Mã đơn hàng: <span class="font-mono tabular-nums font-bold text-[#3b82f6]">#<c:out value="${order.orderCode}"/></span>
            </p>
        </div>

        <div class="p-4 rounded-lg bg-slate-50 border border-slate-200 text-left text-xs space-y-2">
            <div class="flex justify-between">
                <span class="text-[#424754]">Chi nhánh xử lý</span>
                <span class="font-semibold text-[#191c1e]"><c:out value="${order.store.name}"/></span>
            </div>
            <div class="flex justify-between">
                <span class="text-[#424754]">Hình thức nhận</span>
                <span class="font-semibold text-[#191c1e]">
                    <c:out value="${order.fulfillmentType == 'PICKUP' ? 'Nhận tại chi nhánh' : 'Giao hàng tận nơi'}"/>
                </span>
            </div>
            <div class="flex justify-between">
                <span class="text-[#424754]">Thanh toán</span>
                <span class="font-mono font-semibold text-[#191c1e]"><c:out value="${order.paymentMethod}"/></span>
            </div>
            <div class="flex justify-between pt-2 border-t border-slate-200">
                <span class="font-semibold text-[#191c1e]">Tổng thanh toán</span>
                <span class="font-mono tabular-nums font-bold text-[#3b82f6] text-sm">
                    <fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫
                </span>
            </div>
        </div>

        <div class="flex flex-wrap justify-center gap-3 pt-1">
            <a href="${pageContext.request.contextPath}/orders/${order.orderCode}"
               class="px-5 py-2.5 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold text-decoration-none">
                Theo dõi đơn hàng
            </a>
            <a href="${pageContext.request.contextPath}/products"
               class="px-5 py-2.5 rounded-lg border border-slate-200 bg-white hover:bg-slate-50 text-[#191c1e] text-xs font-label font-semibold text-decoration-none">
                Tiếp tục mua sắm
            </a>
        </div>
    </div>
</div>
</body>
</html>
