<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Quản lý đơn hàng - TechCommerce Admin</title>
</head>
<body>
<div class="space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-4 border-b border-slate-200">
        <div>
            <h1 class="text-xl font-headline font-bold text-[#191c1e] mb-1">Quản lý đơn hàng</h1>
            <p class="text-xs text-[#424754] mb-0">
                <c:choose>
                    <c:when test="${currentUser.role == 'STAFF'}">Đơn hàng thuộc chi nhánh bạn phụ trách.</c:when>
                    <c:otherwise>Toàn bộ đơn hàng trên hệ thống TechCommerce.</c:otherwise>
                </c:choose>
            </p>
        </div>

        <form action="${pageContext.request.contextPath}/admin/orders" method="get" class="flex flex-wrap items-center gap-2">
            <c:if test="${currentUser.role == 'ADMIN'}">
                <select name="storeId" class="h-9 px-3 rounded-lg border border-slate-200 text-xs bg-white focus:border-[#3b82f6] focus:outline-none">
                    <option value="">Tất cả chi nhánh</option>
                    <c:forEach var="s" items="${stores}">
                        <option value="${s.id}" ${selectedStoreId == s.id ? 'selected' : ''}><c:out value="${s.code}"/> · <c:out value="${s.name}"/></option>
                    </c:forEach>
                </select>
            </c:if>
            <select name="status" class="h-9 px-3 rounded-lg border border-slate-200 text-xs bg-white focus:border-[#3b82f6] focus:outline-none">
                <option value="">Tất cả trạng thái</option>
                <c:forEach var="st" items="${['PENDING','CONFIRMED','PROCESSING','SHIPPING','READY_FOR_PICKUP','COMPLETED','CANCELLED']}">
                    <option value="${st}" ${selectedStatus == st ? 'selected' : ''}><c:out value="${st}"/></option>
                </c:forEach>
            </select>
            <button type="submit" class="h-9 px-4 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold border-0">Lọc</button>
        </form>
    </div>

    <div class="rounded-lg bg-white border border-slate-200 overflow-hidden">
        <div class="overflow-x-auto">
            <table class="table table-hover align-middle mb-0 text-xs">
                <thead class="bg-slate-50 border-b border-slate-200">
                <tr>
                    <th class="font-label font-semibold text-[#424754]">Mã đơn</th>
                    <th class="font-label font-semibold text-[#424754]">Chi nhánh</th>
                    <th class="font-label font-semibold text-[#424754]">Người nhận</th>
                    <th class="font-label font-semibold text-[#424754]">Hình thức</th>
                    <th class="font-label font-semibold text-[#424754]">Thanh toán</th>
                    <th class="font-label font-semibold text-[#424754]">Trạng thái</th>
                    <th class="text-end font-label font-semibold text-[#424754]">Tổng tiền</th>
                    <th class="text-end font-label font-semibold text-[#424754]">Thao tác</th>
                </tr>
                </thead>
                <tbody>
                <c:choose>
                    <c:when test="${empty ordersPage.content}">
                        <tr><td colspan="8" class="text-center py-8 text-[#424754]">Chưa có đơn hàng nào phù hợp.</td></tr>
                    </c:when>
                    <c:otherwise>
                        <c:forEach var="o" items="${ordersPage.content}">
                            <tr>
                                <td class="font-mono tabular-nums font-bold text-[#3b82f6]">#<c:out value="${o.orderCode}"/></td>
                                <td><span class="font-mono"><c:out value="${o.store.code}"/></span></td>
                                <td>
                                    <div class="font-semibold text-[#191c1e]"><c:out value="${o.recipientName}"/></div>
                                    <div class="font-mono tabular-nums text-[11px] text-[#424754]"><c:out value="${o.recipientPhone}"/></div>
                                </td>
                                <td><c:out value="${o.fulfillmentType}"/></td>
                                <td><span class="font-mono"><c:out value="${o.paymentMethod}"/> · <c:out value="${o.paymentStatus}"/></span></td>
                                <td>
                                    <span class="px-2.5 py-0.5 rounded-full text-[11px] font-label font-semibold
                                        ${o.orderStatus == 'COMPLETED' ? 'bg-[#ccfbf1] text-[#0f766e]' : (o.orderStatus == 'CANCELLED' ? 'bg-[#fef2f2] text-[#ba1a1a]' : 'bg-[#eff6ff] text-[#3b82f6]')}">
                                        <c:out value="${o.orderStatus}"/>
                                    </span>
                                </td>
                                <td class="text-end font-mono tabular-nums font-bold text-[#191c1e]"><fmt:formatNumber value="${o.totalAmount}" type="number" groupingUsed="true"/> ₫</td>
                                <td class="text-end">
                                    <a href="${pageContext.request.contextPath}/admin/orders/${o.id}"
                                       class="px-3 py-1.5 rounded-lg border border-[#3b82f6] text-[#3b82f6] hover:bg-[#eff6ff] text-xs font-label font-semibold text-decoration-none">
                                        Xử lý
                                    </a>
                                </td>
                            </tr>
                        </c:forEach>
                    </c:otherwise>
                </c:choose>
                </tbody>
            </table>
        </div>
    </div>
</div>
</body>
</html>
