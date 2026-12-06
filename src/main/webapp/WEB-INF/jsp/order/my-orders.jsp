<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Đơn hàng của tôi - TechCommerce</title>
</head>
<body>
<div class="max-w-7xl mx-auto px-4 sm:px-6 py-8 space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-4 border-b border-slate-200">
        <div>
            <h1 class="text-2xl font-headline font-bold text-[#191c1e] mb-1">Đơn hàng của tôi</h1>
            <p class="text-xs text-[#424754] mb-0">Theo dõi tiến trình, mua lại hoặc gửi yêu cầu đổi trả trong 7 ngày.</p>
        </div>
        <a href="${pageContext.request.contextPath}/products"
           class="px-4 py-2 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold text-decoration-none self-start sm:self-auto">
            Mua sắm thêm
        </a>
    </div>

    <c:choose>
        <c:when test="${empty ordersPage.content}">
            <div class="p-12 rounded-lg bg-white border border-slate-200 text-center space-y-3">
                <span class="material-symbols-outlined text-[40px] text-slate-400">receipt_long</span>
                <p class="text-sm text-[#424754] mb-0">Bạn chưa có đơn hàng nào.</p>
            </div>
        </c:when>
        <c:otherwise>
            <div class="space-y-3">
                <c:forEach var="o" items="${ordersPage.content}">
                    <div class="p-5 rounded-lg bg-white border border-slate-200 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                        <div class="space-y-1.5">
                            <div class="flex flex-wrap items-center gap-2">
                                <span class="font-mono tabular-nums text-sm font-bold text-[#3b82f6]">#<c:out value="${o.orderCode}"/></span>
                                <span class="px-2.5 py-0.5 rounded-full text-[11px] font-label font-semibold
                                    ${o.orderStatus == 'COMPLETED' ? 'bg-[#ccfbf1] text-[#0f766e]' : (o.orderStatus == 'CANCELLED' ? 'bg-[#fef2f2] text-[#ba1a1a]' : 'bg-[#eff6ff] text-[#3b82f6]')}">
                                    <c:out value="${o.orderStatus}"/>
                                </span>
                                <span class="px-2.5 py-0.5 rounded-full text-[11px] font-mono bg-slate-100 text-[#424754]">
                                    <c:out value="${o.paymentMethod}"/> · <c:out value="${o.paymentStatus}"/>
                                </span>
                            </div>
                            <div class="text-xs text-[#424754]">
                                Chi nhánh: <span class="font-mono font-semibold text-[#191c1e]"><c:out value="${o.store.code}"/></span> (<c:out value="${o.store.name}"/>)
                                · <c:out value="${o.fulfillmentType == 'PICKUP' ? 'Nhận tại quầy' : 'Giao tận nơi'}"/>
                                · <span class="font-mono tabular-nums"><c:out value="${o.items.size()}"/></span> sản phẩm
                            </div>
                        </div>

                        <div class="flex items-center gap-4 shrink-0">
                            <div class="text-right">
                                <div class="text-[11px] text-[#424754]">Tổng thanh toán</div>
                                <div class="text-sm font-mono tabular-nums font-bold text-[#191c1e]">
                                    <fmt:formatNumber value="${o.totalAmount}" type="number" groupingUsed="true"/> ₫
                                </div>
                            </div>
                            <a href="${pageContext.request.contextPath}/orders/${o.orderCode}"
                               class="px-4 py-2 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold text-decoration-none">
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
                           class="px-3 py-1.5 rounded-lg text-xs font-mono text-decoration-none border ${p == ordersPage.number ? 'bg-[#3b82f6] border-[#3b82f6] text-white font-bold' : 'bg-white border-slate-200 text-[#191c1e]'}">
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
