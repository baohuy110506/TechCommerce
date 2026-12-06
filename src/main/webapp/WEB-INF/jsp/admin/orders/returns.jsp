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
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-4 border-b border-slate-200">
        <div>
            <h1 class="text-xl font-headline font-bold text-[#191c1e] mb-1">Quản lý yêu cầu hoàn trả</h1>
            <p class="text-xs text-[#424754] mb-0">Duyệt hoặc hoàn tất hoàn trả kèm tùy chọn nhập lại tồn kho chi nhánh.</p>
        </div>
        <form action="${pageContext.request.contextPath}/admin/returns" method="get" class="flex flex-wrap gap-2">
            <c:if test="${currentUser.role == 'ADMIN'}">
                <select name="storeId" class="h-9 px-3 rounded-lg border border-slate-200 text-xs bg-white focus:border-[#3b82f6] focus:outline-none">
                    <option value="">Tất cả chi nhánh</option>
                    <c:forEach var="s" items="${stores}">
                        <option value="${s.id}" ${selectedStoreId == s.id ? 'selected' : ''}><c:out value="${s.code}"/></option>
                    </c:forEach>
                </select>
            </c:if>
            <select name="status" class="h-9 px-3 rounded-lg border border-slate-200 text-xs bg-white focus:border-[#3b82f6] focus:outline-none">
                <option value="">Tất cả trạng thái</option>
                <c:forEach var="st" items="${['REQUESTED','APPROVED','REJECTED','COMPLETED']}">
                    <option value="${st}" ${selectedStatus == st ? 'selected' : ''}><c:out value="${st}"/></option>
                </c:forEach>
            </select>
            <button type="submit" class="h-9 px-4 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold border-0">Lọc</button>
        </form>
    </div>

    <c:if test="${not empty successMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#f0fdfa] border border-[#99f6e4] text-[#0f766e] text-xs font-medium"><c:out value="${successMessage}"/></div>
    </c:if>
    <c:if test="${not empty errorMessage}">
        <div class="rounded-lg px-4 py-3 bg-[#fef2f2] border border-[#fecaca] text-[#ba1a1a] text-xs font-medium"><c:out value="${errorMessage}"/></div>
    </c:if>

    <div class="space-y-3">
        <c:choose>
            <c:when test="${empty returnsPage.content}">
                <div class="p-8 rounded-lg bg-white border border-slate-200 text-center text-xs text-[#424754]">
                    Chưa có yêu cầu hoàn trả nào.
                </div>
            </c:when>
            <c:otherwise>
                <c:forEach var="r" items="${returnsPage.content}">
                    <div class="p-5 rounded-lg bg-white border border-slate-200 space-y-3 text-xs">
                        <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                            <div class="flex flex-wrap items-center gap-2">
                                <span class="font-mono tabular-nums font-bold text-[#3b82f6]">Đơn #<c:out value="${r.order.orderCode}"/></span>
                                <span class="font-mono text-[#424754]">(<c:out value="${r.store.code}"/>)</span>
                                <span class="px-2.5 py-0.5 rounded-full text-[11px] font-label font-semibold
                                    ${r.status == 'COMPLETED' ? 'bg-[#ccfbf1] text-[#0f766e]' : (r.status == 'REJECTED' ? 'bg-[#fef2f2] text-[#ba1a1a]' : 'bg-[#eff6ff] text-[#3b82f6]')}">
                                    <c:out value="${r.status}"/>
                                </span>
                            </div>
                            <div class="font-mono tabular-nums font-bold text-sm text-[#191c1e]">
                                Hoàn: <fmt:formatNumber value="${r.refundAmount}" type="number" groupingUsed="true"/> ₫
                            </div>
                        </div>

                        <div class="text-[#191c1e]"><strong>Lý do:</strong> <c:out value="${r.reason}"/></div>
                        <c:if test="${not empty r.evidenceImageUrl}">
                            <div>
                                <a href="<c:out value='${r.evidenceImageUrl}'/>" target="_blank" class="text-[#3b82f6] font-label font-semibold hover:underline text-decoration-none">
                                    Xem ảnh minh chứng →
                                </a>
                            </div>
                        </c:if>

                        <c:if test="${r.status == 'REQUESTED'}">
                            <form action="${pageContext.request.contextPath}/admin/returns/${r.id}/process" method="post" class="flex flex-wrap items-center gap-2 pt-3 border-t border-slate-200">
                                <c:if test="${not empty _csrf}">
                                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                                </c:if>
                                <input type="text" name="staffNote" placeholder="Ghi chú duyệt / từ chối..." class="flex-1 min-w-[200px] h-9 px-3 rounded-lg border border-slate-200 text-xs focus:border-[#3b82f6] focus:outline-none"/>
                                <button type="submit" name="nextStatus" value="APPROVED" class="px-4 py-2 rounded-lg bg-[#3b82f6] hover:bg-[#2563eb] text-white text-xs font-label font-semibold border-0">Duyệt</button>
                                <button type="submit" name="nextStatus" value="REJECTED" class="px-4 py-2 rounded-lg border border-[#fecaca] bg-[#fef2f2] hover:bg-[#ba1a1a] hover:text-white text-[#ba1a1a] text-xs font-label font-semibold">Từ chối</button>
                            </form>
                        </c:if>

                        <c:if test="${r.status == 'APPROVED'}">
                            <form action="${pageContext.request.contextPath}/admin/returns/${r.id}/process" method="post" class="flex flex-wrap items-center gap-3 pt-3 border-t border-slate-200">
                                <c:if test="${not empty _csrf}">
                                    <input type="hidden" name="${_csrf.parameterName}" value="${_csrf.token}"/>
                                </c:if>
                                <input type="hidden" name="nextStatus" value="COMPLETED"/>
                                <label class="inline-flex items-center gap-1.5 cursor-pointer text-[#191c1e]">
                                    <input type="checkbox" name="restockInventory" value="true" checked/>
                                    <span>Nhập lại tồn kho chi nhánh (hàng nguyên vẹn)</span>
                                </label>
                                <input type="text" name="staffNote" placeholder="Ghi chú hoàn tất..." class="flex-1 min-w-[180px] h-9 px-3 rounded-lg border border-slate-200 text-xs focus:border-[#3b82f6] focus:outline-none"/>
                                <button type="submit" class="px-4 py-2 rounded-lg bg-[#14b8a6] hover:bg-[#0d9488] text-white text-xs font-label font-semibold border-0">Xác nhận đã nhận &amp; Hoàn tiền</button>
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
