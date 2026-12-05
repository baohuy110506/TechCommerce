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
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-xl font-headline font-bold text-on-surface mb-1">Quản lý đơn hàng</h1>
            <p class="text-xs text-on-surface-variant mb-0">
                <c:choose>
                    <c:when test="${currentUser.role == 'STAFF'}">Đơn hàng thuộc chi nhánh bạn phụ trách.</c:when>
                    <c:otherwise>Toàn bộ đơn hàng trên hệ thống TechCommerce.</c:otherwise>
                </c:choose>
            </p>
        </div>

        <form action="${pageContext.request.contextPath}/admin/orders" method="get" class="flex flex-wrap items-center gap-2">
            <c:if test="${currentUser.role == 'ADMIN'}">
                <select name="storeId" class="h-9 px-3 rounded-lg border border-outline-variant text-xs bg-surface-container-lowest">
                    <option value="">Tất cả chi nhánh</option>
                    <c:forEach var="s" items="${stores}">
                        <option value="${s.id}" ${selectedStoreId == s.id ? 'selected' : ''}><c:out value="${s.code}"/> · <c:out value="${s.name}"/></option>
                    </c:forEach>
                </select>
            </c:if>
            <select name="status" class="h-9 px-3 rounded-lg border border-outline-variant text-xs bg-surface-container-lowest">
                <option value="">Tất cả trạng thái</option>
                <c:forEach var="st" items="${['PENDING','CONFIRMED','PROCESSING','SHIPPING','READY_FOR_PICKUP','COMPLETED','CANCELLED']}">
                    <option value="${st}" ${selectedStatus == st ? 'selected' : ''}><c:out value="${st}"/></option>
                </c:forEach>
            </select>
            <button type="submit" class="h-9 px-4 rounded-lg bg-primary-container text-on-primary text-xs font-semibold border-0">Lọc</button>
        </form>
    </div>

    <div class="rounded-2xl bg-surface-container-lowest border border-surface-container-high overflow-hidden shadow-sm">
        <div class="overflow-x-auto">
            <table class="table table-hover align-middle mb-0 text-xs">
                <thead class="bg-surface-container-low">
                <tr>
                    <th>Mã đơn</th>
                    <th>Chi nhánh</th>
                    <th>Người nhận</th>
                    <th>Hình thức</th>
                    <th>Thanh toán</th>
                    <th>Trạng thái</th>
                    <th class="text-end">Tổng tiền</th>
                    <th class="text-end">Thao tác</th>
                </tr>
                </thead>
                <tbody>
                <c:choose>
                    <c:when test="${empty ordersPage.content}">
                        <tr><td colspan="8" class="text-center py-8 text-on-surface-variant">Chưa có đơn hàng nào phù hợp.</td></tr>
                    </c:when>
                    <c:otherwise>
                        <c:forEach var="o" items="${ordersPage.content}">
                            <tr>
                                <td class="font-mono font-bold text-primary">#<c:out value="${o.orderCode}"/></td>
                                <td><span class="font-mono"><c:out value="${o.store.code}"/></span></td>
                                <td>
                                    <div class="font-semibold"><c:out value="${o.recipientName}"/></div>
                                    <div class="font-mono text-[11px] text-on-surface-variant"><c:out value="${o.recipientPhone}"/></div>
                                </td>
                                <td><c:out value="${o.fulfillmentType}"/></td>
                                <td><span class="font-mono"><c:out value="${o.paymentMethod}"/> / <c:out value="${o.paymentStatus}"/></span></td>
                                <td><span class="badge bg-primary-subtle text-primary"><c:out value="${o.orderStatus}"/></span></td>
                                <td class="text-end font-mono font-bold"><fmt:formatNumber value="${o.totalAmount}" type="number" groupingUsed="true"/> ₫</td>
                                <td class="text-end">
                                    <a href="${pageContext.request.contextPath}/admin/orders/${o.id}"
                                       class="btn btn-sm btn-outline-primary text-xs">Xử lý</a>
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
