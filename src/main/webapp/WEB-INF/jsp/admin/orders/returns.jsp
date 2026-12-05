<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <title>Quản lý hoàn trả hàng - TechCommerce Admin</title>
</head>
<body>
<div class="space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-xl font-headline font-bold text-on-surface mb-1">Quản lý yêu cầu hoàn trả</h1>
            <p class="text-xs text-on-surface-variant mb-0">Duyệt hoặc hoàn tất hoàn trả kèm tùy chọn nhập lại tồn kho chi nhánh.</p>
        </div>
        <form action="${pageContext.request.contextPath}/admin/returns" method="get" class="flex flex-wrap gap-2">
            <c:if test="${currentUser.role == 'ADMIN'}">
                <select name="storeId" class="h-9 px-3 rounded-lg border border-outline-variant text-xs bg-surface-container-lowest">
                    <option value="">Tất cả chi nhánh</option>
                    <c:forEach var="s" items="${stores}">
                        <option value="${s.id}" ${selectedStoreId == s.id ? 'selected' : ''}><c:out value="${s.code}"/></option>
                    </c:forEach>
                </select>
            </c:if>
            <select name="status" class="h-9 px-3 rounded-lg border border-outline-variant text-xs bg-surface-container-lowest">
                <option value="">Tất cả trạng thái</option>
                <c:forEach var="st" items="${['REQUESTED','APPROVED','REJECTED','COMPLETED']}">
                    <option value="${st}" ${selectedStatus == st ? 'selected' : ''}><c:out value="${st}"/></option>
                </c:forEach>
            </select>
            <button type="submit" class="h-9 px-4 rounded-lg bg-primary-container text-on-primary text-xs font-semibold border-0">Lọc</button>
        </form>
    </div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-xl px-4 py-3 bg-tertiary-fixed/40 text-tertiary text-xs font-medium"><c:out value="${successMessage}"/></div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-xl px-4 py-3 bg-error-container text-on-error-container text-xs font-medium"><c:out value="${errorMessage}"/></div>
    </c:if>

    <div class="space-y-4">
        <c:choose>
            <c:when test="${empty returnsPage.content}">
                <div class="p-8 rounded-2xl bg-surface-container-lowest border border-surface-container-high text-center text-xs text-on-surface-variant">
                    Chưa có yêu cầu hoàn trả nào.
                </div>
            </c:when>
            <c:otherwise>
                <c:forEach var="r" items="${returnsPage.content}">
                    <div class="p-5 rounded-2xl bg-surface-container-lowest border border-surface-container-high shadow-sm space-y-3 text-xs">
                        <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                            <div class="flex flex-wrap items-center gap-2">
                                <span class="font-mono font-bold text-primary">Đơn #<c:out value="${r.order.orderCode}"/></span>
                                <span class="font-mono text-on-surface-variant">(<c:out value="${r.store.code}"/>)</span>
                                <span class="badge bg-primary-subtle text-primary"><c:out value="${r.status}"/></span>
                            </div>
                            <div class="font-mono font-bold text-sm">
                                Hoàn: <fmt:formatNumber value="${r.refundAmount}" type="number" groupingUsed="true"/> ₫
                            </div>
                        </div>

                        <div><strong>Lý do:</strong> <c:out value="${r.reason}"/></div>
                        <c:if test="${not empty r.evidenceImageUrl}">
                            <div>
                                <a href="<c:out value='${r.evidenceImageUrl}'/>" target="_blank" class="text-primary-container underline">
                                    Xem ảnh minh chứng
                                </a>
                            </div>
                        </c:if>

                        <c:if test="${r.status == 'REQUESTED'}">
                            <form action="${pageContext.request.contextPath}/admin/returns/${r.id}/process" method="post" class="flex flex-wrap items-center gap-2 pt-2 border-t border-surface-container-low">
                                <c:if test="${not empty _csrf}">
                                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                                </c:if>
                                <input type="text" name="staffNote" placeholder="Ghi chú duyệt / từ chối..." class="flex-1 min-w-[200px] h-9 px-3 rounded-lg border border-outline-variant text-xs"/>
                                <button type="submit" name="nextStatus" value="APPROVED" class="btn btn-sm btn-primary text-xs">Duyệt</button>
                                <button type="submit" name="nextStatus" value="REJECTED" class="btn btn-sm btn-outline-danger text-xs">Từ chối</button>
                            </form>
                        </c:if>

                        <c:if test="${r.status == 'APPROVED'}">
                            <form action="${pageContext.request.contextPath}/admin/returns/${r.id}/process" method="post" class="flex flex-wrap items-center gap-3 pt-2 border-t border-surface-container-low">
                                <c:if test="${not empty _csrf}">
                                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                                </c:if>
                                <input type="hidden" name="nextStatus" value="COMPLETED"/>
                                <label class="inline-flex items-center gap-1.5 cursor-pointer">
                                    <input type="checkbox" name="restockInventory" value="true" checked/>
                                    <span>Nhập lại tồn kho chi nhánh (hàng nguyên vẹn)</span>
                                </label>
                                <input type="text" name="staffNote" placeholder="Ghi chú hoàn tất..." class="flex-1 min-w-[180px] h-9 px-3 rounded-lg border border-outline-variant text-xs"/>
                                <button type="submit" class="btn btn-sm btn-success text-xs">Xác nhận đã nhận &amp; Hoàn tiền</button>
                            </form>
                        </c:if>
                    </div>
                </c:forEach>
            </c:otherwise>
        </c:choose>
    </div>
</div>
</body>
</html>
