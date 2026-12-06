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
    <div class="flex items-center justify-between pb-4 border-b border-slate-200">
        <div>
            <a href="${pageContext.request.contextPath}/admin/orders" class="text-xs font-label font-semibold text-[#3b82f6] hover:underline text-decoration-none">
                ← Quay lại danh sách đơn hàng
            </a>
            <h1 class="text-xl font-headline font-bold text-[#191c1e] mt-1 mb-0">
                Đơn hàng <span class="font-mono tabular-nums text-[#3b82f6]">#<c:out value="${order.orderCode}"/></span>
            </h1>
        </div>
        <span class="px-3 py-1 rounded-full text-xs font-label font-semibold
            ${order.orderStatus == 'COMPLETED' ? 'bg-[#ccfbf1] text-[#0f766e]' : (order.orderStatus == 'CANCELLED' ? 'bg-[#fef2f2] text-[#ba1a1a]' : 'bg-[#eff6ff] text-[#3b82f6]')}">
            <c:out value="${order.orderStatus}"/>
        </span>
    </div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#f0fdfa] border border-[#99f6e4] text-[#0f766e] text-xs font-medium"><c:out value="${successMessage}"/></div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#fef2f2] border border-[#fecaca] text-[#ba1a1a] text-xs font-medium"><c:out value="${errorMessage}"/></div>
    </c:if>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">
        <div class="lg:col-span-7 space-y-5">
            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3">
                <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Sản phẩm</h2>
                <div class="divide-y divide-slate-200">
                    <c:forEach var="item" items="${order.items}">
                        <div class="py-3 flex justify-between text-xs">
                            <div>
                                <div class="font-semibold text-[#191c1e]"><c:out value="${item.productNameSnapshot}"/></div>
                                <div class="text-[#424754]"><c:out value="${item.variantNameSnapshot}"/> × <span class="font-mono tabular-nums"><c:out value="${item.quantity}"/></span></div>
                            </div>
                            <div class="font-mono tabular-nums font-bold text-[#191c1e]"><fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫</div>
                        </div>
                    </c:forEach>
                </div>
            </div>

            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-2 text-xs">
                <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-2 border-b border-slate-200 mb-2">Lịch sử trạng thái</h2>
                <c:forEach var="h" items="${statusHistory}">
                    <div class="flex justify-between gap-2">
                        <span><strong class="font-mono text-[#3b82f6]"><c:out value="${h.status}"/></strong> — <span class="text-[#191c1e]"><c:out value="${h.note}"/></span></span>
                        <span class="font-mono tabular-nums text-[#424754] shrink-0"><c:out value="${h.timestamp}"/></span>
                    </div>
                </c:forEach>
            </div>
        </div>

        <div class="lg:col-span-5 space-y-5">
            <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3 text-xs">
                <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Thông tin giao nhận</h2>
                <div><span class="text-[#424754]">Chi nhánh:</span> <strong class="text-[#191c1e]"><c:out value="${order.store.name}"/></strong></div>
                <div><span class="text-[#424754]">Khách hàng:</span> <strong class="text-[#191c1e]"><c:out value="${order.recipientName}"/></strong> (<span class="font-mono tabular-nums"><c:out value="${order.recipientPhone}"/></span>)</div>
                <div><span class="text-[#424754]">Địa chỉ:</span> <span class="text-[#191c1e]"><c:out value="${order.shippingAddress}"/></span></div>
                <div><span class="text-[#424754]">Thanh toán:</span> <span class="font-mono text-[#191c1e]"><c:out value="${order.paymentMethod}"/> · <c:out value="${order.paymentStatus}"/></span></div>
                <div class="pt-3 border-t border-slate-200 font-bold flex justify-between text-sm text-[#191c1e]">
                    <span>Tổng thanh toán</span>
                    <span class="font-mono tabular-nums text-[#3b82f6]"><fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫</span>
                </div>
            </div>

            <c:if test="${not empty allowedNextStatuses}">
                <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3">
                    <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Cập nhật trạng thái</h2>
                    <form action="${pageContext.request.contextPath}/admin/orders/${order.id}/status" method="post" class="space-y-3">
                        <c:if test="${not empty _csrf}">
                            <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                        </c:if>
                        <div>
                            <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Trạng thái tiếp theo</label>
                            <select name="nextStatus" class="w-full h-9 px-3 rounded-lg border border-slate-200 text-xs bg-white focus:border-[#3b82f6] focus:outline-none">
                                <c:forEach var="ns" items="${allowedNextStatuses}">
                                    <option value="${ns}"><c:out value="${ns}"/></option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-label font-semibold text-[#424754] mb-1">Ghi chú cập nhật</label>
                            <input type="text" name="note" placeholder="Ví dụ: Đã bàn giao cho đơn vị vận chuyển"
                                   class="w-full h-9 px-3 rounded-lg border border-slate-200 text-xs focus:border-[#3b82f6] focus:outline-none"/>
                        </div>
                        <button type="submit" class="w-full py-2.5 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold border-0">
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
