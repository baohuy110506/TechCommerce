<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Chi tiết đơn #<c:out value="${order.orderCode}"/> - TechCommerce</title>
</head>
<body>
<div class="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
            <a href="${pageContext.request.contextPath}/orders" class="text-xs font-semibold text-primary-container hover:underline text-decoration-none">
                ← Danh sách đơn hàng
            </a>
            <h1 class="text-2xl font-headline font-bold text-on-surface mt-1 mb-0">
                Đơn hàng <span class="font-mono text-primary">#<c:out value="${order.orderCode}"/></span>
            </h1>
        </div>
        <div class="flex flex-wrap items-center gap-2">
            <form action="${pageContext.request.contextPath}/orders/${order.orderCode}/reorder" method="post" class="inline">
                <c:if test="${not empty _csrf}">
                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                </c:if>
                <button type="submit"
                        class="px-4 py-2 rounded-xl bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold border-0">
                    Mua lại
                </button>
            </form>

            <c:if test="${order.orderStatus == 'PENDING'}">
                <form action="${pageContext.request.contextPath}/orders/${order.orderCode}/cancel" method="post" class="inline">
                    <c:if test="${not empty _csrf}">
                        <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                    </c:if>
                    <button type="submit"
                            class="px-4 py-2 rounded-xl bg-error-container hover:bg-error hover:text-on-error text-on-error-container text-xs font-semibold border-0">
                        Hủy đơn hàng
                    </button>
                </form>
            </c:if>

            <c:if test="${order.orderStatus == 'COMPLETED'}">
                <a href="${pageContext.request.contextPath}/returns/request/${order.orderCode}"
                   class="px-4 py-2 rounded-xl bg-surface-container hover:bg-surface-container-high text-on-surface text-xs font-semibold text-decoration-none">
                    Yêu cầu hoàn trả
                </a>
            </c:if>
        </div>
    </div>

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

    <!-- Order Tracking Stepper -->
    <div class="p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-4">
        <div class="flex items-center justify-between">
            <h2 class="text-base font-headline font-bold text-on-surface mb-0">Tiến trình đơn hàng</h2>
            <span class="px-3 py-1 rounded-full text-xs font-bold bg-primary-fixed text-primary">
                <c:out value="${order.orderStatus}"/>
            </span>
        </div>

        <c:choose>
            <c:when test="${order.orderStatus == 'CANCELLED'}">
                <div class="p-4 rounded-xl bg-error-container/50 text-on-error-container text-xs">
                    Đơn hàng đã bị hủy.
                </div>
            </c:when>
            <c:otherwise>
                <div class="grid grid-cols-2 sm:grid-cols-5 gap-3">
                    <c:set var="step4Status" value="${order.fulfillmentType == 'PICKUP' ? 'READY_FOR_PICKUP' : 'SHIPPING'}"/>
                    <c:set var="step4Label" value="${order.fulfillmentType == 'PICKUP' ? 'Sẵn sàng nhận tại quầy' : 'Đang giao hàng'}"/>
                    <c:forEach var="stepCode" items="${['PENDING','CONFIRMED','PROCESSING',step4Status,'COMPLETED']}" varStatus="st">
                        <c:set var="matchedStep" value="${null}"/>
                        <c:forEach var="h" items="${statusHistory}">
                            <c:if test="${h.status == stepCode}">
                                <c:set var="matchedStep" value="${h}"/>
                            </c:if>
                        </c:forEach>
                        <div class="p-3 rounded-xl border ${not empty matchedStep ? 'border-primary-container bg-primary-fixed/20' : 'border-surface-container-high bg-surface-container-low opacity-60'}">
                            <div class="text-[11px] font-mono font-bold text-primary">Bước ${st.index + 1}</div>
                            <div class="text-xs font-headline font-bold text-on-surface mt-0.5">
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
                                <div class="text-[10px] font-mono text-on-surface-variant mt-1 truncate" title="<c:out value='${matchedStep.timestamp}'/>">
                                    <c:out value="${matchedStep.timestamp}"/>
                                </div>
                            </c:if>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>

        <c:if test="${not empty statusHistory}">
            <div class="pt-3 border-t border-surface-container-low space-y-2">
                <div class="text-xs font-semibold text-on-surface-variant">Nhật ký trạng thái:</div>
                <c:forEach var="h" items="${statusHistory}">
                    <div class="flex items-start justify-between gap-3 text-xs">
                        <div>
                            <span class="font-mono font-bold text-primary"><c:out value="${h.status}"/></span>
                            — <span class="text-on-surface"><c:out value="${h.note}"/></span>
                        </div>
                        <span class="font-mono text-[11px] text-on-surface-variant shrink-0"><c:out value="${h.timestamp}"/></span>
                    </div>
                </c:forEach>
            </div>
        </c:if>
    </div>

    <!-- Order Details & Items -->
    <div class="grid grid-cols-1 md:grid-cols-12 gap-6">
        <div class="md:col-span-7 p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-3">
            <h2 class="text-base font-headline font-bold text-on-surface mb-0">Sản phẩm đã đặt</h2>
            <div class="divide-y divide-surface-container-low">
                <c:forEach var="item" items="${order.items}">
                    <div class="py-3 flex items-center justify-between gap-3">
                        <div class="min-w-0">
                            <div class="text-xs font-headline font-bold text-on-surface"><c:out value="${item.productNameSnapshot}"/></div>
                            <div class="text-[11px] text-on-surface-variant">
                                <c:out value="${item.variantNameSnapshot}"/> · SKU: <span class="font-mono"><c:out value="${item.skuSnapshot}"/></span>
                                · SL: <span class="font-mono font-semibold"><c:out value="${item.quantity}"/></span>
                            </div>
                        </div>
                        <div class="text-xs font-mono font-bold text-on-surface shrink-0">
                            <fmt:formatNumber value="${item.lineTotal}" type="number" groupingUsed="true"/> ₫
                        </div>
                    </div>
                </c:forEach>
            </div>
        </div>

        <div class="md:col-span-5 p-6 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high space-y-3 text-xs">
            <h2 class="text-base font-headline font-bold text-on-surface mb-0">Thông tin nhận &amp; Thanh toán</h2>
            <div><span class="text-on-surface-variant">Chi nhánh:</span> <span class="font-semibold"><c:out value="${order.store.name}"/></span></div>
            <div><span class="text-on-surface-variant">Người nhận:</span> <span class="font-semibold"><c:out value="${order.recipientName}"/></span> (<span class="font-mono"><c:out value="${order.recipientPhone}"/></span>)</div>
            <div><span class="text-on-surface-variant">Địa chỉ:</span> <span><c:out value="${order.shippingAddress}"/></span></div>
            <div><span class="text-on-surface-variant">Thanh toán:</span> <span class="font-mono font-semibold"><c:out value="${order.paymentMethod}"/> · <c:out value="${order.paymentStatus}"/></span></div>
            <div class="pt-3 border-t border-surface-container-low space-y-1.5">
                <div class="flex justify-between"><span>Tạm tính</span><span class="font-mono"><fmt:formatNumber value="${order.subtotalAmount}" type="number" groupingUsed="true"/> ₫</span></div>
                <div class="flex justify-between"><span>Giảm giá</span><span class="font-mono text-tertiary">-<fmt:formatNumber value="${order.discountAmount}" type="number" groupingUsed="true"/> ₫</span></div>
                <div class="flex justify-between font-bold text-sm pt-1 border-t border-surface-container-low">
                    <span>Tổng cộng</span>
                    <span class="font-mono text-primary"><fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫</span>
                </div>
            </div>
        </div>
    </div>
</div>
</body>
</html>
