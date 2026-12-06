<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Chi tiết đơn #<c:out value="${order.orderCode}"/> - TechCommerce</title>
</head>
<body>
<div class="max-w-5xl mx-auto px-4 sm:px-6 py-8 space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-4 border-b border-slate-200">
        <div>
            <a href="${pageContext.request.contextPath}/orders" class="text-xs font-label font-semibold text-[#3b82f6] hover:underline text-decoration-none">
                ← Danh sách đơn hàng
            </a>
            <h1 class="text-2xl font-headline font-bold text-[#191c1e] mt-1 mb-0">
                Đơn hàng <span class="font-mono tabular-nums text-[#3b82f6]">#<c:out value="${order.orderCode}"/></span>
            </h1>
        </div>
        <div class="flex flex-wrap items-center gap-2">
            <form action="${pageContext.request.contextPath}/orders/${order.orderCode}/reorder" method="post" class="inline">
                <c:if test="${not empty _csrf}">
                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                </c:if>
                <button type="submit"
                        class="px-4 py-2 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold border-0">
                    Mua lại
                </button>
            </form>

            <c:if test="${order.orderStatus == 'PENDING'}">
                <form action="${pageContext.request.contextPath}/orders/${order.orderCode}/cancel" method="post" class="inline">
                    <c:if test="${not empty _csrf}">
                        <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                    </c:if>
                    <button type="submit"
                            class="px-4 py-2 rounded-lg border border-[#fecaca] bg-[#fef2f2] hover:bg-[#ba1a1a] hover:text-white text-[#ba1a1a] text-xs font-label font-semibold">
                        Hủy đơn hàng
                    </button>
                </form>
            </c:if>

            <c:if test="${order.orderStatus == 'COMPLETED'}">
                <a href="${pageContext.request.contextPath}/returns/request/${order.orderCode}"
                   class="px-4 py-2 rounded-lg border border-slate-200 bg-white hover:bg-slate-50 text-[#191c1e] text-xs font-label font-semibold text-decoration-none">
                    Yêu cầu hoàn trả
                </a>
            </c:if>
        </div>
    </div>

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

    <!-- Order Tracking Stepper -->
    <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-4">
        <div class="flex items-center justify-between">
            <h2 class="text-base font-headline font-semibold text-[#191c1e] mb-0">Tiến trình đơn hàng</h2>
            <span class="px-3 py-1 rounded-full text-xs font-label font-semibold
                ${order.orderStatus == 'COMPLETED' ? 'bg-[#ccfbf1] text-[#0f766e]' : (order.orderStatus == 'CANCELLED' ? 'bg-[#fef2f2] text-[#ba1a1a]' : 'bg-[#eff6ff] text-[#3b82f6]')}">
                <c:out value="${order.orderStatus}"/>
            </span>
        </div>

        <c:choose>
            <c:when test="${order.orderStatus == 'CANCELLED'}">
                <div class="p-3.5 rounded-lg bg-[#fef2f2] border border-[#fecaca] text-[#ba1a1a] text-xs">
                    Đơn hàng đã bị hủy.
                </div>
            </c:when>
            <c:otherwise>
                <div class="grid grid-cols-2 sm:grid-cols-5 gap-3">
                    <c:set var="step4Status" value="${order.fulfillmentType == 'PICKUP' ? 'READY_FOR_PICKUP' : 'SHIPPING'}"/>
                    <c:forEach var="stepCode" items="${['PENDING','CONFIRMED','PROCESSING',step4Status,'COMPLETED']}" varStatus="st">
                        <c:set var="matchedStep" value="${null}"/>
                        <c:forEach var="h" items="${statusHistory}">
                            <c:if test="${h.status == stepCode}">
                                <c:set var="matchedStep" value="${h}"/>
                            </c:if>
                        </c:forEach>
                        <div class="p-3 rounded-lg border ${not empty matchedStep ? 'border-[#14b8a6] bg-[#f0fdfa]' : 'border-slate-200 bg-slate-50 opacity-60'}">
                            <div class="text-[11px] font-mono font-semibold ${not empty matchedStep ? 'text-[#0f766e]' : 'text-[#424754]'}">Bước ${st.index + 1}</div>
                            <div class="text-xs font-headline font-semibold text-[#191c1e] mt-0.5">
                                <c:choose>
                                    <c:when test="${stepCode == 'PENDING'}">Chờ xác nhận</c:when>
                                    <c:when test="${stepCode == 'CONFIRMED'}">Đã xác nhận</c:when>
                                    <c:when test="${stepCode == 'PROCESSING'}">Đang chuẩn bị</c:when>
                                    <c:when test="${stepCode == 'SHIPPING'}">Đang giao hàng</c:when>
                                    <c:when test="${stepCode == 'READY_FOR_PICKUP'}">Sẵn sàng nhận</c:when>
                                    <c:otherwise>Hoàn thành</c:otherwise>
                                </c:choose>
                            </div>
                            <c:if test="${not empty matchedStep}">
                                <div class="text-[10px] font-mono tabular-nums text-[#424754] mt-1 truncate" title="<c:out value='${matchedStep.timestamp}'/>">
                                    <c:out value="${matchedStep.timestamp}"/>
                                </div>
                            </c:if>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>

        <c:if test="${not empty statusHistory}">
            <div class="pt-3 border-t border-slate-200 space-y-2">
                <div class="text-xs font-label font-semibold text-[#424754]">Nhật ký trạng thái</div>
                <c:forEach var="h" items="${statusHistory}">
                    <div class="flex items-start justify-between gap-3 text-xs">
                        <div>
                            <span class="font-mono font-bold text-[#3b82f6]"><c:out value="${h.status}"/></span>
                            — <span class="text-[#191c1e]"><c:out value="${h.note}"/></span>
                        </div>
                        <span class="font-mono tabular-nums text-[11px] text-[#424754] shrink-0"><c:out value="${h.timestamp}"/></span>
                    </div>
                </c:forEach>
            </div>
        </c:if>
    </div>

    <div class="grid grid-cols-1 md:grid-cols-12 gap-6">
        <div class="md:col-span-7 p-5 rounded-lg bg-white border border-slate-200 space-y-3">
            <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Sản phẩm đã đặt</h2>
            <div class="divide-y divide-slate-200">
                <c:forEach var="item" items="${order.items}">
                    <div class="py-3 flex items-center justify-between gap-3">
                        <div class="min-w-0">
                            <div class="text-xs font-headline font-semibold text-[#191c1e]"><c:out value="${item.productNameSnapshot}"/></div>
                            <div class="text-[11px] text-[#424754]">
                                <c:out value="${item.variantNameSnapshot}"/> · <span class="font-mono"><c:out value="${item.skuSnapshot}"/></span>
                                · SL: <span class="font-mono tabular-nums font-semibold"><c:out value="${item.quantity}"/></span>
                            </div>
                        </div>
                        <div class="text-xs font-mono tabular-nums font-semibold text-[#191c1e] shrink-0">
                            <fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫
                        </div>
                    </div>
                </c:forEach>
            </div>
        </div>

        <div class="md:col-span-5 p-5 rounded-lg bg-white border border-slate-200 space-y-3 text-xs">
            <h2 class="text-base font-headline font-semibold text-[#191c1e] pb-3 border-b border-slate-200 mb-0">Thông tin nhận &amp; Thanh toán</h2>
            <div><span class="text-[#424754]">Chi nhánh:</span> <span class="font-semibold text-[#191c1e]"><c:out value="${order.store.name}"/></span></div>
            <div><span class="text-[#424754]">Người nhận:</span> <span class="font-semibold text-[#191c1e]"><c:out value="${order.recipientName}"/></span> (<span class="font-mono tabular-nums"><c:out value="${order.recipientPhone}"/></span>)</div>
            <div><span class="text-[#424754]">Địa chỉ:</span> <span class="text-[#191c1e]"><c:out value="${order.shippingAddress}"/></span></div>
            <div><span class="text-[#424754]">Thanh toán:</span> <span class="font-mono font-semibold text-[#191c1e]"><c:out value="${order.paymentMethod}"/> · <c:out value="${order.paymentStatus}"/></span></div>
            <div class="pt-3 border-t border-slate-200 space-y-1.5">
                <div class="flex justify-between text-[#424754]"><span>Tạm tính</span><span class="font-mono tabular-nums text-[#191c1e]"><fmt:formatNumber value="${order.subtotalAmount}" type="number" groupingUsed="true"/> ₫</span></div>
                <div class="flex justify-between text-[#424754]"><span>Giảm giá</span><span class="font-mono tabular-nums text-[#0f766e]">-<fmt:formatNumber value="${order.discountAmount}" type="number" groupingUsed="true"/> ₫</span></div>
                <div class="flex justify-between font-bold text-sm pt-2 border-t border-slate-200 text-[#191c1e]">
                    <span>Tổng cộng</span>
                    <span class="font-mono tabular-nums text-[#3b82f6]"><fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫</span>
                </div>
            </div>
        </div>
    </div>
</div>
</body>
</html>
