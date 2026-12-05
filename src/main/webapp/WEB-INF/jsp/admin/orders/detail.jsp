<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Xử lý đơn #<c:out value="${order.orderCode}"/> - TechCommerce Admin</title>
</head>
<body>
<div class="space-y-6">
    <div class="flex items-center justify-between">
        <div>
            <a href="${pageContext.request.contextPath}/admin/orders" class="text-xs font-semibold text-primary-container hover:underline text-decoration-none">
                ← Quay lại danh sách đơn hàng
            </a>
            <h1 class="text-xl font-headline font-bold text-on-surface mt-1 mb-0">
                Đơn hàng <span class="font-mono text-primary">#<c:out value="${order.orderCode}"/></span>
            </h1>
        </div>
        <span class="px-3 py-1 rounded-full bg-primary-fixed text-primary text-xs font-bold">
            <c:out value="${order.orderStatus}"/>
        </span>
    </div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-xl px-4 py-3 bg-tertiary-fixed/40 text-tertiary text-xs font-medium"><c:out value="${successMessage}"/></div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-xl px-4 py-3 bg-error-container text-on-error-container text-xs font-medium"><c:out value="${errorMessage}"/></div>
    </c:if>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">
        <div class="lg:col-span-7 space-y-6">
            <div class="p-6 rounded-2xl bg-surface-container-lowest border border-surface-container-high space-y-3">
                <h2 class="text-base font-headline font-bold text-on-surface mb-0">Sản phẩm</h2>
                <div class="divide-y divide-surface-container-low">
                    <c:forEach var="item" items="${order.items}">
                        <div class="py-3 flex justify-between text-xs">
                            <div>
                                <div class="font-bold"><c:out value="${item.productNameSnapshot}"/></div>
                                <div class="text-on-surface-variant"><c:out value="${item.variantNameSnapshot}"/> × <c:out value="${item.quantity}"/></div>
                            </div>
                            <div class="font-mono font-bold"><fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫</div>
                        </div>
                    </c:forEach>
                </div>
            </div>

            <div class="p-6 rounded-2xl bg-surface-container-lowest border border-surface-container-high space-y-2 text-xs">
                <h2 class="text-base font-headline font-bold text-on-surface mb-2">Lịch sử trạng thái</h2>
                <c:forEach var="h" items="${statusHistory}">
                    <div class="flex justify-between gap-2">
                        <span><strong class="font-mono text-primary"><c:out value="${h.status}"/></strong> — <c:out value="${h.note}"/></span>
                        <span class="font-mono text-on-surface-variant"><c:out value="${h.timestamp}"/></span>
                    </div>
                </c:forEach>
            </div>
        </div>

        <div class="lg:col-span-5 space-y-6">
            <div class="p-6 rounded-2xl bg-surface-container-lowest border border-surface-container-high space-y-3 text-xs">
                <h2 class="text-base font-headline font-bold text-on-surface mb-0">Thông tin giao nhận</h2>
                <div>Chi nhánh: <strong><c:out value="${order.store.name}"/></strong></div>
                <div>Khách hàng: <strong><c:out value="${order.recipientName}"/></strong> (<c:out value="${order.recipientPhone}"/>)</div>
                <div>Địa chỉ: <c:out value="${order.shippingAddress}"/></div>
                <div>Thanh toán: <span class="font-mono"><c:out value="${order.paymentMethod}"/> / <c:out value="${order.paymentStatus}"/></span></div>
                <div class="pt-2 border-t border-surface-container-low font-bold flex justify-between text-sm">
                    <span>Tổng thanh toán:</span>
                    <span class="font-mono text-primary"><fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫</span>
                </div>
            </div>

            <c:if test="${not empty allowedNextStatuses}">
                <div class="p-6 rounded-2xl bg-surface-container-lowest border border-surface-container-high space-y-3">
                    <h2 class="text-base font-headline font-bold text-on-surface mb-0">Cập nhật trạng thái</h2>
                    <form action="${pageContext.request.contextPath}/admin/orders/${order.id}/status" method="post" class="space-y-3">
                        <c:if test="${not empty _csrf}">
                            <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                        </c:if>
                        <div>
                            <label class="block text-xs font-semibold text-on-surface-variant mb-1">Trạng thái tiếp theo</label>
                            <select name="nextStatus" class="w-full h-10 px-3 rounded-xl border border-outline-variant text-xs">
                                <c:forEach var="ns" items="${allowedNextStatuses}">
                                    <option value="${ns}"><c:out value="${ns}"/></option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-semibold text-on-surface-variant mb-1">Ghi chú cập nhật</label>
                            <input type="text" name="note" placeholder="Ví dụ: Đã bàn giao cho đơn vị vận chuyển"
                                   class="w-full h-10 px-3 rounded-xl border border-outline-variant text-xs"/>
                        </div>
                        <button type="submit" class="w-full py-2.5 rounded-xl bg-primary-container text-on-primary text-xs font-semibold border-0">
                            Cập nhật trạng thái
                        </button>
                    </form>
                </div>
            </c:if>
        </div>
    </div>
</div>
</body>
</html>
