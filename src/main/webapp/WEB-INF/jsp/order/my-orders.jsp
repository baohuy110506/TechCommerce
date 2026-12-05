<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Đơn hàng của tôi - TechCommerce</title>
</head>
<body>
<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-6">
    <div class="flex items-center justify-between">
        <div>
            <h1 class="text-2xl font-headline font-bold text-on-surface mb-1">Đơn hàng của tôi</h1>
            <p class="text-xs text-on-surface-variant mb-0">Theo dõi tiến trình giao hàng, mua lại hoặc gửi yêu cầu hoàn trả.</p>
        </div>
        <a href="${pageContext.request.contextPath}/products"
           class="px-4 py-2 rounded-xl bg-primary-container text-on-primary text-xs font-semibold text-decoration-none">
            Mua sắm thêm
        </a>
    </div>

    <c:choose>
        <c:when test="${empty ordersPage.content}">
            <div class="p-10 rounded-2xl bg-surface-container-lowest border border-surface-container-high text-center space-y-3">
                <span class="material-symbols-outlined text-[42px] text-outline">receipt_long</span>
                <p class="text-sm text-on-surface-variant mb-0">Bạn chưa có đơn hàng nào.</p>
            </div>
        </c:when>
        <c:otherwise>
            <div class="space-y-4">
                <c:forEach var="o" items="${ordersPage.content}">
                    <div class="p-5 rounded-2xl bg-surface-container-lowest shadow-sm border border-surface-container-high flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                        <div class="space-y-1">
                            <div class="flex flex-wrap items-center gap-2">
                                <span class="font-mono text-sm font-bold text-primary">#<c:out value="${o.orderCode}"/></span>
                                <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold bg-primary-fixed text-primary">
                                    <c:out value="${o.orderStatus}"/>
                                </span>
                                <span class="px-2.5 py-0.5 rounded-full text-[11px] font-mono bg-surface-container text-on-surface-variant">
                                    <c:out value="${o.paymentMethod}"/> · <c:out value="${o.paymentStatus}"/>
                                </span>
                            </div>
                            <div class="text-xs text-on-surface-variant">
                                Chi nhánh: <span class="font-semibold text-on-surface"><c:out value="${o.store.name}"/></span>
                                · <c:out value="${o.fulfillmentType == 'PICKUP' ? 'Nhận tại quầy' : 'Giao tận nơi'}"/>
                                · <c:out value="${o.items.size()}"/> sản phẩm
                            </div>
                        </div>

                        <div class="flex items-center gap-3 shrink-0">
                            <div class="text-right">
                                <div class="text-[11px] text-on-surface-variant">Tổng thanh toán</div>
                                <div class="text-sm font-mono font-bold text-on-surface">
                                    <fmt:formatNumber value="${o.totalAmount}" type="number" groupingUsed="true"/> ₫
                                </div>
                            </div>
                            <a href="${pageContext.request.contextPath}/orders/${o.orderCode}"
                               class="px-4 py-2 rounded-xl bg-primary-container hover:bg-primary text-on-primary text-xs font-semibold text-decoration-none">
                                Chi tiết
                            </a>
                        </div>
                    </div>
                </c:forEach>
            </div>

            <c:if test="${ordersPage.totalPages > 1}">
                <div class="flex justify-center gap-2 pt-2">
                    <c:forEach begin="0" end="${ordersPage.totalPages - 1}" var="p">
                        <a href="${pageContext.request.contextPath}/orders?page=${p}"
                           class="px-3 py-1.5 rounded-lg text-xs font-mono text-decoration-none ${p == ordersPage.number ? 'bg-primary-container text-on-primary font-bold' : 'bg-surface-container text-on-surface'}">
                            ${p + 1}
                        </a>
                    </c:forEach>
                </div>
            </c:if>
        </c:otherwise>
    </c:choose>
</div>
</body>
</html>
